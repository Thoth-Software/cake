defmodule Cake.Jobs.DocumentIngestionJob do
  @moduledoc """
  Generic Oban job for ingesting documentation from any source.

  This job runs the complete pipeline for downloading, parsing, embedding,
  and indexing documentation from any source that implements the
  `Cake.Documents.Pipeline` behaviour.

  ## Enqueueing

  To enqueue a job:

      DocumentIngestionJob.enqueue(%{
        source_pipeline: "Cake.Documents.Hexdocs.Pipeline",
        embedding_service: :openai,
        version: %{major: 1, minor: 18, patch: 3},
        embedding_model: "text-embedding-ada-002"
      })

  Or use the convenience function with a version tuple:

      DocumentIngestionJob.enqueue_for_version(
        Cake.Documents.Hexdocs.Pipeline,
        :openai,
        {1, 18, 3},
        "text-embedding-ada-002"
      )

  ## Adding New Document Sources

  To add a new document source:

  1. Create a module under `Cake.Documents.YourSource.Pipeline`
  2. Implement the `@behaviour Cake.Documents.Pipeline` callbacks
  3. Enqueue a job with your pipeline module

  Example with a hypothetical Clojure docs source:

      DocumentIngestionJob.enqueue_for_version(
        Cake.Documents.Clojuredocs.Pipeline,
        :openai,
        {1, 11, 1},
        "text-embedding-ada-002"
      )
  """
  @moduledoc trace: ["SPEC-0284", "SPEC-1000"]

  use Oban.Worker,
    queue: :default,
    max_attempts: 3

  alias Cake.Documents.Pipeline

  require Logger

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, term()}
  def perform(%Oban.Job{args: args}) do
    %{
      "source_pipeline" => source_pipeline_string,
      "embedding_service" => embedding_service,
      "version" => version,
      "embedding_model" => embedding_model
    } = args

    source_pipeline = String.to_existing_atom("Elixir.#{source_pipeline_string}")
    embedding_service_atom = String.to_existing_atom(embedding_service)
    version_tuple = {version["major"], version["minor"], version["patch"]}

    Logger.info(
      "Starting document ingestion with #{source_pipeline_string} " <>
        "for version #{inspect(version_tuple)} " <>
        "using #{embedding_service} with model #{embedding_model}"
    )

    case Pipeline.ingest(
           embedding_service_atom,
           source_pipeline,
           version_tuple,
           embedding_model
         ) do
      {:ok, %{message: message, indexed: indexed, failed: failed}} ->
        Logger.info("#{message} (indexed: #{indexed}, failed: #{failed})")
        :ok

      {:error, reason} = error ->
        Logger.error("Document ingestion failed: #{inspect(reason)}")
        error
    end
  end

  @doc """
  Enqueues a new document ingestion job with the given parameters.

  ## Parameters

    * `args` - Map with keys:
      * `:source_pipeline` - Module (atom) or string name of the pipeline module
      * `:embedding_service` - Atom for the embedding service (e.g., :openai)
      * `:version` - Map with `:major`, `:minor`, and `:patch` keys
      * `:embedding_model` - String for the embedding model name

  ## Examples

      iex> DocumentIngestionJob.enqueue(%{
      ...>   source_pipeline: Cake.Documents.Hexdocs.Pipeline,
      ...>   embedding_service: :openai,
      ...>   version: %{major: 1, minor: 18, patch: 3},
      ...>   embedding_model: "text-embedding-ada-002"
      ...> })
      {:ok, %Oban.Job{}}

      iex> DocumentIngestionJob.enqueue(%{
      ...>   source_pipeline: "Cake.Documents.Hexdocs.Pipeline",
      ...>   embedding_service: :openai,
      ...>   version: %{major: 1, minor: 18, patch: 3},
      ...>   embedding_model: "text-embedding-ada-002"
      ...> })
      {:ok, %Oban.Job{}}
  """
  @doc trace: ["SPEC-2223", "SPEC-2224", "SPEC-2225"]
  @spec enqueue(map()) :: {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def enqueue(%{source_pipeline: source_pipeline} = args) when is_atom(source_pipeline) do
    args
    |> Map.put(:source_pipeline, module_to_string(source_pipeline))
    |> enqueue()
  end

  def enqueue(args) do
    args
    |> stringify_keys()
    |> new()
    |> Oban.insert()
  end

  @doc """
  Convenience function to enqueue a job with a version tuple.

  ## Parameters

    * `source_pipeline` - Module atom implementing `Cake.Documents.Pipeline` behaviour
    * `embedding_service` - Atom for the embedding service (e.g., :openai)
    * `version` - Tuple of `{major, minor, patch}` integers
    * `embedding_model` - String for the embedding model name

  ## Examples

      iex> alias Cake.Documents.Hexdocs.Pipeline, as: HexdocsPipeline
      iex> DocumentIngestionJob.enqueue_for_version(
      ...>   HexdocsPipeline,
      ...>   :openai,
      ...>   {1, 18, 3},
      ...>   "text-embedding-ada-002"
      ...> )
      {:ok, %Oban.Job{}}
  """
  @doc trace: ["SPEC-0284", "SPEC-2226", "SPEC-2227"]
  @spec enqueue_for_version(atom(), atom(), {integer(), integer(), integer()}, String.t()) ::
          {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def enqueue_for_version(
        source_pipeline,
        embedding_service,
        {major, minor, patch},
        embedding_model
      )
      when is_atom(source_pipeline) and is_atom(embedding_service) and
             is_integer(major) and is_integer(minor) and is_integer(patch) and
             is_binary(embedding_model) do
    enqueue(%{
      source_pipeline: module_to_string(source_pipeline),
      embedding_service: Atom.to_string(embedding_service),
      version: %{major: major, minor: minor, patch: patch},
      embedding_model: embedding_model
    })
  end

  # Converts a module atom to a string without the "Elixir." prefix
  defp module_to_string(module) when is_atom(module) do
    module
    |> Atom.to_string()
    |> String.replace_prefix("Elixir.", "")
  end

  # Recursively converts all atom keys and atom values to strings for Oban job args
  defp stringify_keys(map) when is_map(map) do
    map
    |> Enum.map(fn {k, v} ->
      key = if is_atom(k), do: Atom.to_string(k), else: k
      value = stringify_keys(v)
      {key, value}
    end)
    |> Map.new()
  end

  defp stringify_keys(list) when is_list(list) do
    Enum.map(list, &stringify_keys/1)
  end

  defp stringify_keys(value)
       when is_atom(value) and not is_nil(value) and not is_boolean(value) do
    Atom.to_string(value)
  end

  defp stringify_keys(value), do: value
end
