defmodule Cake.Documents.ParsedDocuments do
  @moduledoc """
  The ParsedDocuments context.
  """
  @moduledoc trace: ["SPEC-0219"]

  import Ecto.Query, warn: false

  alias Cake.Documents.ParsedDocument
  alias Cake.Repo

  @doc """
  Returns the list of parsed documents.
  """
  @doc trace: ["SPEC-2271"]
  @spec list_parsed_documents() :: [ParsedDocument.t()]
  def list_parsed_documents do
    Repo.all(ParsedDocument)
  end

  @doc """
  Updates a parsed document.
  """
  @doc trace: ["SPEC-0299", "SPEC-0302", "SPEC-2117"]
  @spec update_parsed_document(ParsedDocument.t(), map()) ::
          {:ok, ParsedDocument.t()} | {:error, Ecto.Changeset.t()}
  def update_parsed_document(%ParsedDocument{} = parsed_document, attrs) do
    parsed_document
    |> ParsedDocument.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Inserts a batch of parsed-doc attrs concurrently (unlinked tasks under
  `Cake.TaskSupervisor`, ten at a time, 5 s each) through
  `create_parsed_doc!/1`, returning a stream of the inserted rows. An insert
  that crashes or times out raises a `RuntimeError` in the caller as the
  stream is consumed, naming the doc as `package@version` and carrying the
  exit reason; the inserts already streamed stay committed. Accepts the list
  wrapped as `{:ok, list}`. Nothing in `lib/` calls it today, only its own test: the
  parse stage emits bare attrs, and the pipeline persists them one at a
  time.
  """
  @doc trace: ["SPEC-2116"]
  @spec create_parsed_docs!({:ok, [map()]}) :: Enumerable.t()
  def create_parsed_docs!({:ok, parsed_docs_list}) do
    Cake.TaskSupervisor
    |> Task.Supervisor.async_stream_nolink(parsed_docs_list, &create_parsed_doc!/1,
      max_concurrency: 10,
      timeout: 5_000,
      on_timeout: :kill_task,
      zip_input_on_exit: true
    )
    |> Stream.map(fn
      {:ok, doc} ->
        doc

      {:exit, {attrs, reason}} ->
        raise "create_parsed_doc!/1 did not finish for " <>
                "#{attrs[:package]}@#{attrs[:version]}: " <> Exception.format_exit(reason)
    end)
  end

  @doc """
  Inserts one `ParsedDocument` from attrs, raising on an invalid changeset.
  Query logging is off: this runs once per function clause the parse stage
  emits.
  """
  @doc trace: ["SPEC-0030", "SPEC-0216", "SPEC-0217"]
  @spec create_parsed_doc!(map()) :: ParsedDocument.t()
  def create_parsed_doc!(attrs) do
    %ParsedDocument{}
    |> ParsedDocument.changeset(attrs)
    |> Cake.Repo.insert!(log: false, on_replace: :replace_all)
  end

  @doc """
  Applies attrs to an existing `ParsedDocument` and updates it, raising on an
  invalid changeset. Query logging is off, as for `create_parsed_doc!/1`.
  """
  @doc trace_exempt: :needs_spec
  @spec update_parsed_doc!(ParsedDocument.t(), map()) :: ParsedDocument.t()
  def update_parsed_doc!(%ParsedDocument{} = parsed_document, attrs) do
    parsed_document
    |> ParsedDocument.changeset(attrs)
    |> Repo.update!(log: false)
  end

  @doc """
  Returns true if a parsed document with the given natural key already exists.
  """
  @doc trace: ["SPEC-0219", "SPEC-2280", "SPEC-2281"]
  @spec parsed_doc_exists?(String.t(), String.t(), String.t(), String.t()) :: boolean()
  def parsed_doc_exists?(source, version, package, title) do
    ParsedDocument.base_query()
    |> ParsedDocument.by_source(source)
    |> ParsedDocument.by_version(version)
    |> where([p], p.package == ^package and p.title == ^title)
    |> Repo.exists?()
  end

  @doc "All parsed documents for a `language` and `version`."
  @doc trace_exempt: :needs_spec
  @spec by_language_and_version(String.t(), String.t()) :: [ParsedDocument.t()]
  def by_language_and_version(language, version) do
    ParsedDocument.base_query()
    |> ParsedDocument.by_language(language)
    |> ParsedDocument.by_version(version)
    |> Repo.all(log: false)
  end

  @doc "All parsed documents for a `source` (for example `\"hexdocs\"`) and `version`."
  @doc trace_exempt: :needs_spec
  @spec by_source_and_version(String.t(), String.t()) :: [ParsedDocument.t()]
  def by_source_and_version(source, version) do
    ParsedDocument.base_query()
    |> ParsedDocument.by_source(source)
    |> ParsedDocument.by_version(version)
    |> Repo.all(log: false)
  end

  @doc """
  Hydrates `ParsedDocument` records from a list of search hits.

  Used by the `Cake.GDS` `load_from_hits/1` callback on `ParsedDocument`.
  Preserves hit order so downstream ranking is respected.
  """
  @doc trace: ["SPEC-2110", "SPEC-2568"]
  @spec load_from_hits([Cake.Search.Hit.t()]) :: [ParsedDocument.t()]
  def load_from_hits(hits) when is_list(hits) do
    ids = Enum.map(hits, fn hit -> hit.id end)

    docs_by_id =
      ParsedDocument
      |> where([d], d.id in ^ids)
      |> Repo.all()
      |> Map.new(&{&1.id, &1})

    Enum.flat_map(ids, fn id ->
      case Map.get(docs_by_id, id) do
        nil -> []
        doc -> [doc]
      end
    end)
  end
end
