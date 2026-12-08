defmodule Cake.Documents.Pipeline do
  @moduledoc """
  Behaviour for document ingestion pipelines. These are understood to be programming language documentation with the structure that such docs normally have, e.g. Clojuredocs, Hexdocs, etc.

  Modules implementing this pipeline live under the Cake.Documents namespace as `Cake.Documents.<Source>.Pipeline` (e.g. `Cake.Documents.Hexdocs.Pipeline`). Modules are abstractions over data types; in this case, the data type is "documents from a particular source". We want to do more-or-less the same thing with all our technical documents: turn them into embeddings and store 'em in OpenSearch with some metadata. However, each body of documents has its own source format to parse (Hexdocs parses Elixir source files, not HTML) and may be acquired uniquely. So we have a situation where we want to take a lot of heterogeneous data and feed it all through the same pipeline and get the same result. The natural move here is to use a behaviour to abstract away those details and expose callbacks for all the things that have to be made bespoke for each doc source. Breaking these tasks apart into separate functions (the callbacks and `batch_embed/5` are public; the generic persist stage is private) allows for greater observability and easier debugging. Yes, we certainly COULD write a lot of this as ponderous hundred-liners, but I prefer things to be more modular.

  (Functional programming analect: The Master had a chain made, with hundreds of smaller links rather than a few dozen big ones. When asked why, he said, "When it breaks, I will know precisely where.")

  `ingest/4` sequences the callbacks into a stream pipeline — the sketch
  below is high-level (`ingest/4` unwraps result tuples and threads the
  stream and context between steps; see the function for exact arities):

      download(ctx)                 # callback: fetch the raw source, return file paths
      |> persist_raw_docs(ctx)      # callback: save the raw data (our source of truth)
      |> parse(ctx)                 # callback: raw docs -> ParsedDocument attrs
      |> persist_parsed_docs(ctx)   # generic: insert ParsedDocument records
      |> batch_embed(...)           # generic: embed title-prepended text per document
      |> Pipelines.add_to_search_backend(...)  # generic: index into the search collection

  Each transformation step is decoupled from storage. This enables streaming, chunking, observability, and intermediate debugging.

  The default embedding model, right now, is "text-embedding-ada-002":

      Cake.Documents.Pipeline.ingest(:openai, Cake.Documents.Hexdocs.Pipeline, {1, 18, 3}, "text-embedding-ada-002")

  `batch_embed/5`, a stage of `ingest/4`, and
  `unwrap_persisted_doc_result/1`, a step of its persist stage, are public
  so tests can drive them directly. They are `@doc false`: not part of the
  API.
  """
  @moduledoc trace: ["SPEC-0014", "SPEC-0015", "SPEC-0029"]

  import Ecto.Query, only: [from: 2]

  alias Cake.Documents.ParsedDocument
  alias Cake.Documents.ParsedDocuments
  alias Cake.Pipelines
  alias Cake.Pipelines.Context
  alias Cake.Repo
  alias Cake.Search.Backend

  require Logger

  @typedoc """
  A source release as `{major, minor, patch}`. `ingest/4` joins it into the run
  context's `"major.minor.patch"` version string.
  """
  @type version :: {integer(), integer(), integer()}

  @doc "Fetches the raw source for the versioned run, returning the file paths to ingest."
  @callback download(Context.t()) :: {:ok, [String.t()]} | {:error, :download, any()}

  @doc """
  Persists the raw source files as the re-parseable source of truth.
  Fallible per-item work happens in result tuples that the implementation
  detuples via `Pipelines.detuple_with_logging/3` before returning: the
  returned stream carries the bare successfully-persisted values.
  """
  @callback persist_raw_docs([String.t()], Context.t()) :: Enumerable.t()

  @doc """
  Parses raw docs into ParsedDocument attrs. Consumes the bare values from
  `persist_raw_docs/2`; failures are detupled, logged, and persisted inside
  the implementation via `Pipelines.detuple_with_logging/3`, so the
  returned stream carries bare parsed attrs.
  """
  @callback parse(Enumerable.t(), Context.t()) :: Enumerable.t()

  @doc "Human-readable message logged when a run completes."
  @callback success_message(Context.t()) :: String.t()

  @doc "Optional: retries a single failed item from its persisted raw doc."
  @callback retry_from_raw(input_identifier :: String.t(), String.t()) ::
              {:ok, [map()]} | {:error, retry_from_raw_error()}

  @optional_callbacks [retry_from_raw: 2]

  @typedoc "Errors from `retry_from_raw/2` implementations. New source pipelines add their shapes here."
  @type retry_from_raw_error :: {:raw_doc_not_found, String.t()}

  @typedoc """
  Errors from single-document embedding, persistence, or indexing during retry.

  Unlike `t:Cake.Books.Pipeline.embed_index_error/0`, document errors are not
  tagged with a chunk ID — each document is its own unit. The exception is
  `{:embedding_model_mismatch, id, stored_models, requested}`, a retry
  refused because the document or another in its corpus carries a vector
  from a model other than the requested one (see `retry/4`); `nil` among
  `stored_models` is a vector whose model was never recorded. `id` is the
  document's id, or for a `"docs.persist"` row (refused before any
  document is created) the row's `input_identifier`.
  """
  @type embed_index_error ::
          String.t()
          | {:embedding_model_mismatch, String.t(), [String.t() | nil], String.t()}
          | Ecto.Changeset.t()
          | {:search_backend_index, Backend.search_error()}

  @typedoc """
  All reasons that `retry/4` can fail with.

  Composed from subsystem error types: `retry_from_raw_error()` for source
  re-parsing, `embed_index_error()` for the embed-and-index tail, and
  `{String.t(), String.t()}` for persistence failures in `safe_create_parsed_docs`.
  `{:unsupported_step, step}` is the answer for a row recorded under a step
  `retry/4` has no strategy for (a source pipeline's own `"docs.persist_raw"`
  or `"docs.parse"`): the sweep logs it and counts the row as remaining.
  `{:no_input_identifier, failure_id}` is the answer for any row with no
  `input_identifier` to resume from — a `"docs.embed"` row recorded from a
  provider error, for one (a `"docs.persist"` row always carries
  `package@version`, a task exit included) — likewise left for the sweep to
  count as remaining.
  """
  @type retry_error ::
          {:retry_not_implemented, module()}
          | {:unsupported_step, String.t()}
          | {:no_input_identifier, String.t()}
          | {:document_not_found, String.t()}
          | retry_from_raw_error()
          | {String.t(), String.t()}
          | embed_index_error()

  @doc """
  Runs the full ingestion pipeline for a source and version: download,
  persist raw docs, parse, persist ParsedDocuments, embed (each document's
  title prepended to its text), and index into the search backend.

  Item-level failures are persisted to `FailedIngest` via
  `Pipelines.detuple_with_logging/3`; pipeline-fatal errors short-circuit
  to `Pipelines.handle_ingest_error/2`. Returns the honest run summary
  from `Pipelines.finalize_ingest/3`.
  """
  @doc trace: ["SPEC-0030", "SPEC-0216", "SPEC-0234"]
  @spec ingest(atom(), atom(), version(), String.t()) ::
          {:ok, Pipelines.ingest_summary()} | {:error, any()}
  def ingest(embedding_service, source_pipeline, version_tuple, embedding_model) do
    ctx = Pipelines.build_context(__MODULE__, source_pipeline, version_tuple)
    do_ingest(ctx, embedding_service, source_pipeline, embedding_model)
  end

  defp do_ingest(ctx, embedding_service, source_pipeline, embedding_model) do
    with {:ok, file_paths} <- source_pipeline.download(ctx),
         raw_docs_stream <- source_pipeline.persist_raw_docs(file_paths, ctx),
         parsed_docs_attrs_stream <- source_pipeline.parse(raw_docs_stream, ctx),
         persisted_parsed_docs_stream <- persist_parsed_docs(parsed_docs_attrs_stream, ctx),
         docs_with_embeddings_stream <-
           batch_embed(
             persisted_parsed_docs_stream,
             embedding_service,
             source_pipeline,
             embedding_model,
             ctx
           ),
         indexed_docs_stream <-
           Pipelines.add_to_search_backend(
             docs_with_embeddings_stream,
             ParsedDocument.collection_name(),
             ctx
           ) do
      Pipelines.finalize_ingest(indexed_docs_stream, ctx, source_pipeline.success_message(ctx))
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
  @doc trace: ["SPEC-0217"]
  @spec ingest_with_sweep(atom(), atom(), {integer(), integer(), integer()}, String.t(), [
          {:max_sweeps, integer()}
        ]) :: {:ok, Pipelines.ingest_summary()} | {:error, any()}
  def ingest_with_sweep(
        embedding_service,
        source_pipeline,
        version_tuple,
        embedding_model,
        opts \\ []
      ) do
    ctx = Pipelines.build_context(__MODULE__, source_pipeline, version_tuple)
    result = do_ingest(ctx, embedding_service, source_pipeline, embedding_model)

    retry_fn = fn failure ->
      retry(failure, source_pipeline, embedding_service, embedding_model)
    end

    {resolved, remaining} = Pipelines.sweep(ctx, retry_fn, opts)

    if resolved > 0 or remaining > 0 do
      Logger.info("[docs.sweep] Resolved #{resolved}, remaining #{remaining}")
    end

    result
  end

  @doc """
  Retries a single failed ingest item. Dispatches based on the step that failed:
  persist failures re-run from the raw source doc; embed/index failures resume
  from the existing ParsedDocument. A row with no `input_identifier` is
  answered with `{:error, {:no_input_identifier, failure_id}}` before any
  dispatch, whatever its step. Any other step — the ones a source pipeline
  records inside its own `persist_raw_docs/2` and `parse/2` — is answered
  with `{:error, {:unsupported_step, step}}`. Neither crashes, so
  `Pipelines.sweep/3` counts the row as remaining and moves on.

  A retry never writes a vector under a model other than its corpus's (the
  documents sharing its `source` and `version`): before embedding a
  document it reads the `embedding_model` of that document and the rest of
  its corpus, and if any is set to another model, or holds a vector with no
  recorded model (a row embedded before the column existed), it refuses with
  `{:error, {:embedding_model_mismatch, doc_id, stored_models,
  embedding_model}}`, embedding nothing and leaving the failure row for
  the sweep to count as remaining. It refuses rather than re-embedding
  because a retry repairs one item of a run, and re-embedding that item
  under a new model is exactly how a corpus ends up split between two
  models; moving a corpus to a new model is a re-ingest, not a retry. A
  `"docs.persist"` retry checks every corpus its re-parsed attrs belong to
  before inserting any of them, so a refusal leaves no rows behind.
  """
  @doc trace: ["SPEC-0299", "SPEC-0302", "SPEC-0304"]
  @spec retry(Cake.FailedIngests.FailedIngest.t(), atom(), atom(), String.t()) ::
          {:ok, :retried} | {:error, retry_error()}
  def retry(
        %Cake.FailedIngests.FailedIngest{input_identifier: nil} = failure,
        _source_pipeline,
        _embedding_service,
        _embedding_model
      ) do
    {:error, {:no_input_identifier, failure.id}}
  end

  def retry(
        %Cake.FailedIngests.FailedIngest{step: "docs.persist"} = failure,
        source_pipeline,
        embedding_service,
        embedding_model
      ) do
    retry_persist_failure(failure, source_pipeline, embedding_service, embedding_model)
  end

  def retry(
        %Cake.FailedIngests.FailedIngest{step: step} = failure,
        _source_pipeline,
        embedding_service,
        embedding_model
      )
      when step in ["docs.embed", "docs.embed_persist", "search_backend.index"] do
    retry_embed_failure(failure, embedding_service, embedding_model)
  end

  def retry(
        %Cake.FailedIngests.FailedIngest{step: step},
        _source_pipeline,
        _embedding_service,
        _embedding_model
      ) do
    {:error, {:unsupported_step, step}}
  end

  # TODO: give `ctx` a custom type the Dialyzer can check instead of `map()`.
  @doc false
  @doc trace: ["SPEC-2117", "SPEC-2118", "SPEC-2127"]
  @spec batch_embed(Enumerable.t(), atom(), atom(), String.t(), map()) :: Enumerable.t()
  def batch_embed(
        persisted_parsed_docs_stream,
        embedding_service,
        _source_pipeline,
        embedding_model,
        ctx
      ) do
    embeddings_module = embeddings_module()

    embed_inputs_stream =
      Stream.map(persisted_parsed_docs_stream, fn %ParsedDocument{text: text, title: title} = doc ->
        %{input: "#{title}\n\n#{text}", struct: doc}
      end)

    embeddings_stream =
      Cake.TaskSupervisor
      |> Task.Supervisor.async_stream_nolink(
        embed_inputs_stream,
        &embeddings_module.embed(embedding_service, &1, embedding_model),
        max_concurrency: 5,
        timeout: 5_000,
        on_timeout: :kill_task,
        zip_input_on_exit: true
      )
      |> Stream.map(&unwrap_embed_result/1)
      |> Pipelines.detuple_with_logging("docs.embed", ctx)

    Cake.TaskSupervisor
    |> Task.Supervisor.async_stream_nolink(
      embeddings_stream,
      &persist_embedding(&1, embedding_model),
      max_concurrency: 5,
      timeout: 5_000,
      on_timeout: :kill_task,
      zip_input_on_exit: true
    )
    |> Stream.map(&unwrap_persist_result/1)
    |> Pipelines.detuple_with_logging("docs.embed_persist", ctx)
  end

  defp embeddings_module do
    Application.get_env(:cake, :embeddings_module, Cake.Embeddings)
  end

  # Collapses the async_stream_nolink wrapper into a single {:ok, _} | {:error, _}
  # result so detuple_with_logging can actually filter embed failures (an inner
  # {:error, _} would otherwise match the outer {:ok, _} and leak through). The
  # {:exit, _} shape is a task the stream killed on timeout or one that crashed;
  # zip_input_on_exit pairs either with the document it was embedding.
  defp unwrap_embed_result({:ok, {:ok, %{struct: _, attrs: _} = embedding}}), do: {:ok, embedding}
  defp unwrap_embed_result({:ok, {:error, reason}}), do: {:error, {nil, inspect(reason)}}

  defp unwrap_embed_result({:exit, {input, reason}}),
    do: {:error, {input.struct.id, inspect(reason)}}

  defp unwrap_embed_result({:exit, reason}), do: {:error, {nil, inspect(reason)}}

  # The model is written in the same update as the vector it produced.
  defp persist_embedding(%{struct: struct, attrs: attrs}, embedding_model) do
    case ParsedDocuments.update_parsed_document(struct, with_model(attrs, embedding_model)) do
      {:ok, updated} -> {:ok, updated}
      {:error, reason} -> {:error, {struct.id, inspect(reason)}}
    end
  end

  defp unwrap_persist_result({:ok, result}), do: result

  defp unwrap_persist_result({:exit, {%{struct: %ParsedDocument{id: id}}, reason}}),
    do: {:error, {id, inspect(reason)}}

  defp persist_parsed_docs(parsed_doc_stream, ctx) do
    new_parsed_doc_stream =
      Stream.reject(parsed_doc_stream, fn attrs ->
        ParsedDocuments.parsed_doc_exists?(
          attrs[:source],
          attrs[:version],
          attrs[:package],
          attrs[:title]
        )
      end)

    Cake.TaskSupervisor
    |> Task.Supervisor.async_stream_nolink(
      new_parsed_doc_stream,
      fn attrs ->
        try do
          {:ok, ParsedDocuments.create_parsed_doc!(attrs)}
        rescue
          e -> {:error, {parsed_doc_identifier(attrs), Exception.message(e)}}
        end
      end,
      max_concurrency: 5,
      timeout: :infinity,
      zip_input_on_exit: true
    )
    |> Stream.map(&unwrap_persisted_doc_result/1)
    |> Pipelines.detuple_with_logging("docs.persist", ctx)
  end

  # The identifier a docs.persist failure is recorded under, and the one
  # retry_persist_failure/4 hands back to the source pipeline's retry_from_raw/2.
  defp parsed_doc_identifier(attrs), do: "#{attrs[:package]}@#{attrs[:version]}"

  @doc false
  @doc trace: ["SPEC-2119", "SPEC-2120"]
  @spec unwrap_persisted_doc_result(
          {:ok, {:ok, ParsedDocument.t()} | {:error, {String.t(), String.t()}}}
          | {:exit, {map(), term()}}
        ) :: {:ok, ParsedDocument.t()} | {:error, {String.t(), String.t()}}
  def unwrap_persisted_doc_result({:ok, result}), do: result

  # A persist task that exited without an exception (the task body rescues
  # those itself); zip_input_on_exit pairs the exit with the attrs it was
  # inserting, so the row carries the same identifier the rescue path writes.
  def unwrap_persisted_doc_result({:exit, {attrs, reason}}),
    do: {:error, {parsed_doc_identifier(attrs), inspect(reason)}}

  defp retry_persist_failure(failure, source_pipeline, embedding_service, embedding_model) do
    if function_exported?(source_pipeline, :retry_from_raw, 2) do
      with {:ok, parsed_attrs_list} <-
             source_pipeline.retry_from_raw(failure.input_identifier, failure.version),
           :ok <-
             same_model_as_corpora(parsed_attrs_list, failure.input_identifier, embedding_model),
           {:ok, persisted_docs} <-
             safe_create_parsed_docs(parsed_attrs_list, failure.input_identifier),
           :ok <- embed_and_index(persisted_docs, embedding_service, embedding_model) do
        _ = Cake.FailedIngests.delete_failed_ingest(failure)
        {:ok, :retried}
      end
    else
      {:error, {:retry_not_implemented, source_pipeline}}
    end
  end

  defp safe_create_parsed_docs(attrs_list, identifier) do
    {:ok, Enum.map(attrs_list, &ParsedDocuments.create_parsed_doc!/1)}
  rescue
    e -> {:error, {identifier, Exception.message(e)}}
  end

  defp retry_embed_failure(failure, embedding_service, embedding_model) do
    case Repo.get(ParsedDocument, failure.input_identifier) do
      nil ->
        {:error, {:document_not_found, failure.input_identifier}}

      doc ->
        with :ok <- embed_and_index([doc], embedding_service, embedding_model) do
          _ = Cake.FailedIngests.delete_failed_ingest(failure)
          {:ok, :retried}
        end
    end
  end

  defp embed_and_index(docs, embedding_service, embedding_model) do
    embeddings_module = embeddings_module()

    Enum.reduce_while(docs, :ok, fn doc, :ok ->
      embed_input = %{input: "#{doc.title}\n\n#{doc.text}", struct: doc}

      with :ok <- same_model_as_corpus(doc, embedding_model),
           {:ok, %{struct: struct, attrs: attrs}} <-
             embeddings_module.embed(embedding_service, embed_input, embedding_model),
           {:ok, updated} <-
             ParsedDocuments.update_parsed_document(struct, with_model(attrs, embedding_model)),
           :ok <- index_single(updated) do
        {:cont, :ok}
      else
        error -> {:halt, error}
      end
    end)
  end

  # A provider answer that is not a map is passed through untouched, so the
  # changeset rejects it as it did before the model was recorded.
  defp with_model(attrs, embedding_model) when is_map(attrs),
    do: Map.put(attrs, :embedding_model, embedding_model)

  defp with_model(attrs, _embedding_model), do: attrs

  # The retry refusal (see retry/4): the models, other than the requested
  # one, that this document or any other in its corpus was embedded under.
  # A vector with no recorded model (a row embedded before #284) counts as
  # another model, reported as nil; a document with neither is no evidence.
  defp same_model_as_corpus(%ParsedDocument{} = doc, embedding_model) do
    check_corpus_model(doc.source, doc.version, doc.id, embedding_model)
  end

  # The same check for a docs.persist retry, before its attrs are inserted:
  # every corpus the re-parsed attrs belong to must be free of other models.
  defp same_model_as_corpora(attrs_list, identifier, embedding_model) do
    attrs_list
    |> Enum.map(&{&1[:source], &1[:version]})
    |> Enum.uniq()
    |> Enum.reduce_while(:ok, fn {source, version}, :ok ->
      case check_corpus_model(source, version, identifier, embedding_model) do
        :ok -> {:cont, :ok}
        refused -> {:halt, refused}
      end
    end)
  end

  # Attrs missing a source or version name no corpus; the insert's changeset
  # rejects them, as it did before this check.
  defp check_corpus_model(source, version, _id, _embedding_model)
       when is_nil(source) or is_nil(version),
       do: :ok

  defp check_corpus_model(source, version, id, embedding_model) do
    other_models =
      Repo.all(
        from d in ParsedDocument,
          where: d.source == ^source and d.version == ^version,
          where:
            (not is_nil(d.embedding_model) and d.embedding_model != ^embedding_model) or
              (is_nil(d.embedding_model) and not is_nil(d.embedding)),
          distinct: true,
          order_by: d.embedding_model,
          select: d.embedding_model
      )

    case other_models do
      [] -> :ok
      models -> {:error, {:embedding_model_mismatch, id, models, embedding_model}}
    end
  end

  defp index_single(doc) do
    if Application.get_env(:cake, :skip_search_backend, false) do
      :ok
    else
      case Backend.backend().index_document(ParsedDocument.collection_name(), doc, doc.id) do
        :ok -> :ok
        {:error, error} -> {:error, {:search_backend_index, error}}
      end
    end
  end
end
