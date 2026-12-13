defmodule Cake.Books.Pipeline do
  @moduledoc """
  Behaviour for ingesting books.

  Note that, unlike the pipeline at Cake.Documents.Pipeline, this module assumes that the files are already persisted. We're looking ahead to a situation where customers already have their pdfs, epubs, or other books already persisted somewhere, *as binary data*.

  Bear in mind, however, that the ParsedBook schema contains everything but the actual content, so each ParsedBook is *also* persisted as a record in postgres.

  ## Usage

  `ingest/4` takes the embedding service, the format pipeline implementing
  this behaviour, the embedding model, and the storage keys of the files to
  ingest (each key is resolved by the format pipeline's `load_binary/1`,
  which reads through the configured `Cake.Books.Adapters` adapter):

      Cake.Books.Pipeline.ingest(
        :openai,
        Cake.Books.Pdf.Pipeline,
        "text-embedding-ada-002",
        ["books/getting-started.pdf"]
      )

  `ingest_with_sweep/5` runs the same pipeline, then retries the item-level
  failures that run recorded via `Cake.Pipelines.sweep/3`.

  ## Stage functions

  `persist_books_and_chunks/2,3` and `munge_persisted_stream/1` are public
  so tests can drive a single stage directly. `load_all_binaries/3`,
  `parse_all_binaries/3` and `embed_all_chunks/4` are stages of `ingest/4`
  as well, and public though nothing outside this module calls them, its
  tests included. All five are `@doc false`: not part of the API, and free
  to change with `ingest/4`.
  """
  @moduledoc trace: ["SPEC-0014", "SPEC-0015", "SPEC-0028"]

  import Ecto.Query, only: [from: 2]

  alias Cake.Books
  alias Cake.Books.Chunk
  alias Cake.Books.ParsedBook
  alias Cake.Books.Persistence
  alias Cake.Pipelines
  alias Cake.Repo
  alias Cake.Search.Backend

  require Logger

  @doc "Loads the file binary for a storage key, returning the key paired with the binary."
  @callback load_binary(String.t()) :: {:ok, {String.t(), binary()}} | {:error, any()}

  @doc """
  Parses a loaded `{key, binary}` into a bare `{ParsedBook, [Chunk]}` pair.

  Failure contract: raise. The orchestrator's `parse_all_binaries/3`
  rescues the exception into a per-item error tuple. Do NOT return
  `{:error, reason}` — every return value is wrapped `{:ok, _}` and
  treated as a successfully parsed book.
  """
  @callback parse({String.t(), binary()}) :: {ParsedBook.t(), [Chunk.t()]}

  @doc "The source format this pipeline handles (e.g. `:pdf`)."
  @callback format() :: atom()

  @doc """
  Human-readable message for a completed run. It becomes the run summary's
  `message`, which the upload page shows; nothing logs it.
  """
  @callback success_message() :: String.t()

  @typedoc """
  Reasons `validate_paths/1` rejects a run: no keys at all, or keys that are
  not non-blank, NUL-free, valid UTF-8 strings (every invalid key is listed
  unchanged, in input order).
  """
  @type path_error :: :no_paths | {:invalid_paths, [term()]}

  @typedoc "Errors from `load_binary/1` implementations. New format pipelines add their shapes here."
  @type load_error :: {String.t(), String.t()}

  @typedoc """
  Errors from single-chunk embedding, persistence, or indexing during retry.

  Each variant tags the failing chunk's ID so the error is traceable.
  `{:embedding_model_mismatch, chunk_id, stored_models, requested}` is a
  retry refused because the chunk or a sibling in its book carries a vector
  from a model other than the requested one (see `retry/4`); `nil` among
  `stored_models` is a vector whose model was never recorded.
  """
  @type embed_index_error ::
          {:embed_failed, String.t(), String.t()}
          | {:embedding_model_mismatch, String.t(), [String.t() | nil], String.t()}
          | {:chunk_update_failed, String.t(), Ecto.Changeset.t()}
          | {:search_backend_index, String.t(), term()}

  @typedoc """
  All reasons that `retry/4` can fail with.

  Composed from subsystem error types: `load_error()` for file reads,
  `Persistence.persist_error()` for transaction failures, and
  `embed_index_error()` for the embed-and-index tail.
  """
  @type retry_error ::
          {:no_input_identifier, String.t()}
          | {:chunk_not_found, String.t()}
          | load_error()
          | Persistence.persist_error()
          | embed_index_error()

  @doc """
  Runs the full ingestion pipeline over the given storage keys: load each
  binary, parse it into a ParsedBook plus Chunks, persist them, embed each
  chunk (its section title prepended to the text), update embedding
  statuses, and index into the search backend.

  The run's `Pipelines.Context` uses the embedding model as its version
  (Books has no source version), so `FailedIngest` rows record which model
  a failure belongs to; counting and sweeping are scoped by the context's
  `run_id`.

  A book's `embedding_status` moves to `:processing` as its chunks start
  to embed, and its final value is written only after they have been
  through both the embed stage and the index stage: `:completed` when
  every chunk was embedded *and* accepted by the index, `:failed`
  otherwise. So `:completed` means ingested, and it is the one status that
  makes a later `file_hash` hit a duplicate, and only when every chunk was
  embedded under this run's `embedding_model` (each chunk records the model
  beside its vector): such a book is logged and
  dropped after the persist step, never re-embedded or re-indexed, and
  counted in neither `indexed` nor `failed`. Any other book behind the hash
  — `:pending`, `:processing` (an interrupted run leaves it there; nothing
  proves another run still owns it), `:failed`, or `:completed` under
  another model — is resumed instead: vectors from other models are
  cleared, its existing chunks are embedded and indexed again and its final status is
  rewritten from the result, so re-ingesting the same bytes repairs a book
  whose earlier run did not finish, or moves a book to a new model.

  `validate_paths/1` runs first, eagerly: an invalid key list is
  pipeline-fatal and short-circuits to `Pipelines.handle_ingest_error/2`,
  returning `{:error, {:validate_paths, reason}}` before anything is loaded.
  Item-level failures are persisted to `FailedIngest` via
  `Pipelines.detuple_with_logging/3`; the return is the honest summary from
  `Pipelines.finalize_ingest/3` — `{:ok, summary}`, or
  `{:error, {:no_items_ingested, summary}}` when nothing made it through.
  """
  @doc trace: ["SPEC-0030", "SPEC-0222", "SPEC-0233"]
  @spec ingest(atom(), atom(), String.t(), [String.t()]) ::
          {:ok, Pipelines.ingest_summary()}
          | {:error, {:no_items_ingested, Pipelines.ingest_summary()}}
          | {:error, {:validate_paths, path_error()}}
  def ingest(embedding_service, format_pipeline, embedding_model, paths) do
    ctx = Pipelines.build_context(__MODULE__, format_pipeline, embedding_model)
    do_ingest(ctx, embedding_service, format_pipeline, embedding_model, paths)
  end

  defp do_ingest(ctx, embedding_service, format_pipeline, embedding_model, paths) do
    with {:ok, valid_paths} <- validate_paths(paths),
         {:ok, binary_stream} <- load_all_binaries(valid_paths, format_pipeline, ctx),
         {:ok, books_and_chunks_stream} <-
           parse_all_binaries(format_pipeline, binary_stream, ctx),
         {:ok, persisted_books_and_chunks} <-
           persist_books_and_chunks(books_and_chunks_stream, ctx),
         {:ok, embedded_books} <-
           embed_all_chunks(persisted_books_and_chunks, embedding_service, embedding_model, ctx) do
      embedded_books
      |> index_books_and_update_statuses(ctx)
      |> Pipelines.finalize_ingest(ctx, format_pipeline.success_message())
    else
      error -> Pipelines.handle_ingest_error(error, ctx)
    end
  end

  @doc """
  Runs the ingestion pipeline, then sweeps up the item-level failures that
  run recorded (never another run's). Returns the original ingest result.
  Sweep results are logged.

  Options:
    - :max_sweeps — maximum number of retry passes (default: 2)
  """
  @doc trace: ["SPEC-0111", "SPEC-0222", "SPEC-0998"]
  @spec ingest_with_sweep(atom(), atom(), String.t(), [String.t()], [{:max_sweeps, integer()}]) ::
          {:ok, Pipelines.ingest_summary()}
          | {:error, {:no_items_ingested, Pipelines.ingest_summary()}}
          | {:error, {:validate_paths, path_error()}}
  def ingest_with_sweep(embedding_service, format_pipeline, embedding_model, paths, opts \\ []) do
    ctx = Pipelines.build_context(__MODULE__, format_pipeline, embedding_model)
    result = do_ingest(ctx, embedding_service, format_pipeline, embedding_model, paths)

    retry_fn = fn failure ->
      retry(failure, format_pipeline, embedding_service, embedding_model)
    end

    {resolved, remaining} = Pipelines.sweep(ctx, retry_fn, opts)

    if resolved > 0 or remaining > 0 do
      Logger.info("[books.sweep] Resolved #{resolved}, remaining #{remaining}")
    end

    result
  end

  @doc """
  Retries a single failed ingest item. Dispatches based on the step that failed:
  early failures re-run from the file, embed/index failures resume from the
  persisted chunk. A file that turns out to be a duplicate of an already
  ingested book resolves the failure without embedding or indexing anything.

  A chunk-step retry (`"books.embed"`, `"search_backend.index"`) never writes
  a vector under a model other than the one its book already carries:
  before embedding a chunk it reads the `embedding_model`
  of that chunk and its siblings, and if any is set to another model, or
  holds a vector with no recorded model (a row embedded before the column
  existed), it refuses with `{:error, {:embedding_model_mismatch, chunk_id,
  stored_models, embedding_model}}`, embedding nothing and leaving the
  failure row in place. Refusing rather than re-embedding is deliberate: a
  retry repairs one item of a run, and re-embedding that item under a new
  model is exactly how a book ends up half one model and half another.
  Moving a book to a new model is a re-ingest of its bytes, which
  `Persistence` resumes as a whole (clearing the old vectors first).

  A file-step retry (`"books.load_binary"`, `"books.parse"`,
  `"books.persist"`) is that re-ingest. It loads and parses the file again
  and persists it through `Persistence.persist_books_and_chunks/2`. If the
  bytes are a book that exists but is not complete under `embedding_model`,
  `Persistence` resumes the whole book and clears every vector another
  model produced, before the check above runs. So a file-step retry called
  with another model re-embeds the book under that model, and the book is
  never mixed, because the other model's vectors are already gone.

  A file-step retry is not the run's own ingest of that file in two
  respects. It embeds chunk by chunk and stops at the first one that fails,
  leaving the rest unembedded and recording no row per chunk. And it never
  writes the book's `embedding_status`: only `ingest/4`'s stages do.

  Within `ingest_with_sweep/5` the sweep's model is the run's own, so the
  check only refuses a retry called with a model the book was not embedded
  under.
  """
  @doc trace: ["SPEC-0301", "SPEC-0308", "SPEC-0310"]
  @spec retry(Cake.FailedIngests.FailedIngest.t(), atom(), atom(), String.t()) ::
          {:ok, :retried} | {:error, retry_error()}
  def retry(
        %Cake.FailedIngests.FailedIngest{step: step} = failure,
        format_pipeline,
        embedding_service,
        embedding_model
      )
      when step in ["books.load_binary", "books.parse", "books.persist"] do
    retry_from_file(failure, format_pipeline, embedding_service, embedding_model)
  end

  def retry(
        %Cake.FailedIngests.FailedIngest{step: step} = failure,
        _format_pipeline,
        embedding_service,
        embedding_model
      )
      when step in ["books.embed", "search_backend.index"] do
    retry_from_chunk(failure, embedding_service, embedding_model)
  end

  @doc """
  Checks the storage keys for a run before anything is loaded. This is the
  pipeline's eager, run-level fallible step: an empty list or any blank,
  non-string, non-UTF-8, or NUL-containing key fails the whole run, since it signals a caller bug rather
  than a bad book.
  """
  @doc trace: ["SPEC-0327", "SPEC-0328", "SPEC-0331"]
  @spec validate_paths([term()]) :: {:ok, [String.t()]} | {:error, :validate_paths, path_error()}
  def validate_paths([]), do: {:error, :validate_paths, :no_paths}

  def validate_paths(paths) when is_list(paths) do
    case Enum.reject(paths, &valid_path?/1) do
      [] -> {:ok, paths}
      invalid_paths -> {:error, :validate_paths, {:invalid_paths, invalid_paths}}
    end
  end

  # A storage key is an identifier, so an unstorable key is rejected rather
  # than sanitized: any rewrite would point at a different object. Postgres
  # text columns reject invalid UTF-8 outright and cannot hold NUL; NUL is
  # valid UTF-8, but `Cake.Schema.sanitize_text_fields/2` (the helper behind
  # each schema's injected `sanitize_text_fields/1`) would strip it from
  # `ParsedBook.source_file_path` and `FailedIngest.input_identifier`, so a
  # retry would load a different key than the one that failed.
  defp valid_path?(path) do
    is_binary(path) and String.valid?(path) and not String.contains?(path, <<0>>) and
      String.trim(path) != ""
  end

  @doc false
  @doc trace: ["SPEC-0030", "SPEC-0111", "SPEC-0222"]
  @spec load_all_binaries([String.t()], atom(), Pipelines.Context.t()) :: {:ok, Enumerable.t()}
  def load_all_binaries(paths, format_pipeline, ctx) do
    binary_stream =
      paths
      |> Stream.map(fn path ->
        format_pipeline.load_binary(path)
      end)
      |> Pipelines.detuple_with_logging("books.load_binary", ctx)

    {:ok, binary_stream}
  end

  @doc false
  @doc trace: ["SPEC-0030", "SPEC-0111", "SPEC-0222"]
  @spec parse_all_binaries(atom(), Enumerable.t(), Pipelines.Context.t()) :: {:ok, Enumerable.t()}
  def parse_all_binaries(format_pipeline, binary_stream, ctx) do
    books_and_chunks_stream =
      binary_stream
      |> Stream.map(fn binary ->
        try do
          {:ok, format_pipeline.parse(binary)}
        rescue
          e ->
            path =
              case binary do
                {p, _} when is_binary(p) -> p
                _ -> "unknown"
              end

            {:error, {path, Exception.message(e)}}
        end
      end)
      |> Pipelines.detuple_with_logging("books.parse", ctx)

    {:ok, books_and_chunks_stream}
  end

  @doc false
  @doc trace: ["SPEC-1768", "SPEC-1769"]
  @spec persist_books_and_chunks(Enumerable.t(), Pipelines.Context.t(), keyword()) ::
          {:ok, Enumerable.t()}
  def persist_books_and_chunks(books_and_chunks_stream, ctx, opts \\ []) do
    max_concurrency =
      Keyword.get(opts, :max_concurrency, System.schedulers_online())

    timeout = Keyword.get(opts, :timeout, :infinity)

    persisted_stream =
      Cake.TaskSupervisor
      |> Task.Supervisor.async_stream_nolink(
        books_and_chunks_stream,
        # A Books run's context version is its embedding model (ingest/4).
        &Persistence.persist_books_and_chunks(&1, ctx.version),
        max_concurrency: max_concurrency,
        timeout: timeout,
        on_timeout: :kill_task,
        ordered: false,
        zip_input_on_exit: true
      )
      |> Stream.map(&munge_persisted_stream/1)
      |> Stream.reject(&skip_duplicate?/1)
      |> Pipelines.detuple_with_logging("books.persist", ctx)

    {:ok, persisted_stream}
  end

  @doc false
  @doc trace: ["SPEC-1758", "SPEC-1759", "SPEC-1760"]
  @spec munge_persisted_stream({:ok, term()} | {:exit, term()}) ::
          {:ok, {ParsedBook.t(), [Chunk.t()]}} | {:duplicate, ParsedBook.t()} | {:error, any()}
  def munge_persisted_stream(persisted_books_and_chunks) do
    case persisted_books_and_chunks do
      {:ok, {:ok, persisted}} ->
        {:ok, persisted}

      {:ok, {:duplicate, %ParsedBook{} = existing}} ->
        {:duplicate, existing}

      {:ok, {:error, {path, reason}}} ->
        {:error, {path, inspect(reason)}}

      {:ok, {:error, reason}} ->
        {:error, reason}

      {:exit, {{%ParsedBook{source_file_path: path}, _chunks}, reason}} ->
        {:error, {path, inspect(reason)}}

      {:exit, {_input, reason}} ->
        {:error, {nil, inspect(reason)}}
    end
  end

  # A duplicate is neither an item that made it through nor a failure: the
  # book is already ingested, so it is dropped here, before the detuple step
  # would record it as a failure, and never reaches the embed or index stages.
  defp skip_duplicate?({:duplicate, %ParsedBook{} = existing}) do
    Logger.info(
      "[books.persist] Skipping duplicate of already-ingested book " <>
        "#{existing.title} (#{existing.file_hash}): not re-embedded or re-indexed"
    )

    true
  end

  defp skip_duplicate?(_result), do: false

  @doc false
  @doc trace: ["SPEC-0030", "SPEC-0111", "SPEC-0222"]
  @spec embed_all_chunks(Enumerable.t(), atom(), String.t(), Pipelines.Context.t()) ::
          {:ok, Enumerable.t()}
  def embed_all_chunks(persisted_stream, embedding_service, embedding_model, ctx) do
    embeddings_module = Application.get_env(:cake, :embeddings_module, Cake.Embeddings)

    embedded_stream =
      Stream.map(persisted_stream, fn {book, chunks} ->
        {:ok, book} = Books.update_parsed_book(book, %{embedding_status: :processing})

        embedded_chunks =
          Cake.TaskSupervisor
          |> Task.Supervisor.async_stream_nolink(
            chunks,
            fn %Chunk{text: text, section_title: section_title} = chunk ->
              result =
                embeddings_module.embed(
                  embedding_service,
                  %{input: "#{section_title}\n\n#{text}"},
                  embedding_model
                )

              {chunk, result}
            end,
            max_concurrency: 5,
            timeout: 5_000,
            on_timeout: :kill_task,
            zip_input_on_exit: true
          )
          |> Stream.flat_map(&handle_embed_result(&1, embedding_model, ctx))
          |> Enum.to_list()

        {book, length(chunks), embedded_chunks}
      end)

    {:ok, embedded_stream}
  end

  @doc """
  Indexes each book's embedded chunks into the Books collection through
  `Pipelines.add_to_search_backend/3` (index failures are recorded there
  under `"search_backend.index"`), then writes the book's `embedding_status`
  from the outcome: `:completed` only when every one of the book's chunks
  was both embedded and accepted by the index, `:failed` otherwise. This is
  the book's final status write of the run (`embed_all_chunks/4` set
  `:processing` when embedding began), placed after the index stage on
  purpose — it is the durable record `Persistence` reads to decide whether
  a later `file_hash` hit is a duplicate or a book to resume. Emits one
  element per indexed chunk: `:indexed`, or the chunk itself when the
  search backend is skipped.
  """
  @doc trace: ["SPEC-0030", "SPEC-0111", "SPEC-0222"]
  @spec index_books_and_update_statuses(Enumerable.t(), Pipelines.Context.t()) :: Enumerable.t()
  def index_books_and_update_statuses(embedded_books_stream, %Pipelines.Context{} = ctx) do
    collection = ParsedBook.collection_name()

    Stream.flat_map(embedded_books_stream, fn {book, expected_count, embedded_chunks} ->
      indexed_chunks =
        embedded_chunks
        |> Pipelines.add_to_search_backend(collection, ctx)
        |> Enum.to_list()

      status = if length(indexed_chunks) == expected_count, do: :completed, else: :failed
      _ = Books.update_parsed_book(book, %{embedding_status: status})
      indexed_chunks
    end)
  end

  # The model is written in the same update as the vector it produced.
  defp handle_embed_result({:ok, {chunk, {:ok, %{attrs: attrs}}}}, embedding_model, ctx) do
    case Books.update_chunk(chunk, Map.put(attrs, :embedding_model, embedding_model)) do
      {:ok, updated_chunk} ->
        [updated_chunk]

      {:error, reason} ->
        _ = Pipelines.log_and_persist_failure(ctx, "books.embed", {chunk.id, inspect(reason)})
        []
    end
  end

  defp handle_embed_result({:ok, {chunk, {:error, error}}}, _embedding_model, ctx) do
    _ = Pipelines.log_and_persist_failure(ctx, "books.embed", {chunk.id, inspect(error)})
    []
  end

  # A task the stream killed on timeout, or one that crashed: the chunk it
  # was embedding is recorded either way (zip_input_on_exit).
  defp handle_embed_result({:exit, {%Chunk{} = chunk, reason}}, _embedding_model, ctx) do
    _ = Pipelines.log_and_persist_failure(ctx, "books.embed", {chunk.id, inspect(reason)})
    []
  end

  defp handle_embed_result({:exit, reason}, _embedding_model, ctx) do
    _ = Pipelines.log_and_persist_failure(ctx, "books.embed", {nil, inspect(reason)})
    []
  end

  defp retry_from_file(failure, format_pipeline, embedding_service, embedding_model) do
    path = failure.input_identifier

    if is_nil(path) do
      {:error, {:no_input_identifier, failure.id}}
    else
      with {:ok, binary} <- format_pipeline.load_binary(path),
           {parsed_book, chunks} <- try_parse(format_pipeline, binary),
           {:ok, {_persisted_book, persisted_chunks}} <-
             persist_unless_duplicate({parsed_book, chunks}, embedding_model),
           :ok <- embed_and_index_chunks(persisted_chunks, embedding_service, embedding_model) do
        _ = Cake.FailedIngests.delete_failed_ingest(failure)
        {:ok, :retried}
      end
    end
  end

  # A retried file whose bytes are already ingested has nothing left to do:
  # the existing book stands, with no chunks to embed or index.
  defp persist_unless_duplicate(book_and_chunks, embedding_model) do
    case Persistence.persist_books_and_chunks(book_and_chunks, embedding_model) do
      {:duplicate, %ParsedBook{} = existing} ->
        Logger.info(
          "[books.retry] Duplicate of already-ingested book #{existing.title} " <>
            "(#{existing.file_hash}): resolved without re-embedding or re-indexing"
        )

        {:ok, {existing, []}}

      other ->
        other
    end
  end

  defp try_parse(format_pipeline, binary) do
    format_pipeline.parse(binary)
  rescue
    e -> {:error, {:parse_failed, Exception.message(e)}}
  end

  defp retry_from_chunk(%{input_identifier: nil} = failure, _embedding_service, _embedding_model) do
    {:error, {:no_input_identifier, failure.id}}
  end

  defp retry_from_chunk(failure, embedding_service, embedding_model) do
    case Repo.get(Chunk, failure.input_identifier) do
      nil ->
        {:error, {:chunk_not_found, failure.input_identifier}}

      chunk ->
        with :ok <- embed_and_index_chunks([chunk], embedding_service, embedding_model) do
          _ = Cake.FailedIngests.delete_failed_ingest(failure)
          {:ok, :retried}
        end
    end
  end

  defp embed_and_index_chunks(chunks, embedding_service, embedding_model) do
    embeddings_module = Application.get_env(:cake, :embeddings_module, Cake.Embeddings)

    Enum.reduce_while(chunks, :ok, fn chunk, :ok ->
      case embed_single_chunk(chunk, embeddings_module, embedding_service, embedding_model) do
        :ok -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
  end

  defp embed_single_chunk(chunk, embeddings_module, embedding_service, embedding_model) do
    case same_model_as_book(chunk, embedding_model) do
      :ok -> embed_and_update_chunk(chunk, embeddings_module, embedding_service, embedding_model)
      {:error, _mismatch} = refused -> refused
    end
  end

  defp embed_and_update_chunk(chunk, embeddings_module, embedding_service, embedding_model) do
    input = %{input: "#{chunk.section_title}\n\n#{chunk.text}"}

    case embeddings_module.embed(embedding_service, input, embedding_model) do
      {:ok, %{attrs: attrs}} ->
        case Books.update_chunk(chunk, Map.put(attrs, :embedding_model, embedding_model)) do
          {:ok, updated} -> index_single_chunk(updated)
          {:error, reason} -> {:error, {:chunk_update_failed, chunk.id, reason}}
        end

      {:error, reason} ->
        {:error, {:embed_failed, chunk.id, reason}}
    end
  end

  # The retry refusal (see retry/4): the models, other than the requested
  # one, that this chunk or any sibling in its book was embedded under. A
  # vector with no recorded model (a row embedded before #284) counts as
  # another model, reported as nil: nothing says it is the requested one.
  # Only a chunk with neither vector nor model is no evidence either way.
  defp same_model_as_book(%Chunk{id: chunk_id, parsed_book_id: book_id}, embedding_model) do
    other_models =
      Repo.all(
        from c in Chunk,
          where: c.parsed_book_id == ^book_id,
          where:
            (not is_nil(c.embedding_model) and c.embedding_model != ^embedding_model) or
              (is_nil(c.embedding_model) and not is_nil(c.embedding)),
          distinct: true,
          order_by: c.embedding_model,
          select: c.embedding_model
      )

    case other_models do
      [] -> :ok
      models -> {:error, {:embedding_model_mismatch, chunk_id, models, embedding_model}}
    end
  end

  defp index_single_chunk(chunk) do
    if Application.get_env(:cake, :skip_search_backend, false) do
      :ok
    else
      case Backend.backend().index_document(ParsedBook.collection_name(), chunk, chunk.id) do
        :ok -> :ok
        {:error, error} -> {:error, {:search_backend_index, chunk.id, error}}
      end
    end
  end
end
