defmodule Cake.Search.Deployment do
  @moduledoc """
  Search deployment process — the Snap cluster that connects to OpenSearch.

  Manages lifecycle: starts the connection and creates the collections that
  do not exist yet (`create_missing_collections/1`). It does not decide when:
  at boot that is `Cake.Search.CollectionSetup`, the next child in the
  supervision tree, which retries until the cluster answers. Named
  `Deployment` for the running search engine instance it represents. The
  name is backend-neutral; the module is not: it is a Snap cluster, and it
  lists and creates the collections by calling
  `Cake.Search.Backend.OpenSearch` directly.
  """
  @moduledoc trace: ["SPEC-0036", "SPEC-0052", "SPEC-0124"]

  use Snap.Cluster, otp_app: :cake

  alias Cake.Search.Backend.OpenSearch

  require Logger

  @doc """
  `Snap.Cluster` init hook: puts `Cake.Search.HTTPClient` in front of the
  configured HTTP client adapter, so every request this cluster makes is
  classified by its status line (a 5xx or a 429 is a transport-class error).
  Doing it here rather than in the config files covers every config the
  cluster is ever started with, a test's replacement included.
  """
  @doc trace: ["SPEC-0390", "SPEC-2576", "SPEC-2577"]
  @spec init(keyword()) :: {:ok, keyword()}
  def init(config), do: {:ok, Cake.Search.HTTPClient.wrap(config)}

  @doc """
  Creates every collection in `collections` that the deployment does not
  have yet, leaving existing ones untouched: one pass, no retry. Each entry
  is `{name_module, mapping_schema}` as in `collections/0`.

  A collection the pass did not create itself (one that already existed, or
  one another application created meanwhile) has its `embedding` mapping
  checked against the declared one. A mismatch raises, once the pass has
  been through every collection, naming each one that is wrong: such an
  index was created by an indexing request, with an inferred mapping.

  A pass has two ways to fail, and they are reported differently on purpose:

    * the cluster is **not reachable yet** (a failed connection, or a 5xx
      or 429 from the node or from a proxy in front of it, which
      `Cake.Search.HTTPClient` reports in the same class): the pass stops and
      returns `{:error, {step, error}}`, `step` naming what it was doing
      (`"listing collections"`, `"creating collection 'docs'"`,
      `"checking collection 'docs'"`). Running
      the pass again later is safe: it lists again and creates only what is
      still missing.
    * the cluster **refuses** the request (any other response, such as a
      rejected mapping): the pass raises. Trying again would get the same
      answer.
  """
  @doc trace: ["SPEC-0381", "SPEC-0384", "SPEC-0385"]
  @spec create_missing_collections([{module(), module()}]) ::
          :ok | {:error, {String.t(), Snap.HTTPClient.Error.t()}}
  def create_missing_collections(collections) when is_list(collections) do
    case OpenSearch.list_collections() do
      {:ok, existing} ->
        collections
        |> Enum.reduce_while([], fn {name_module, mapping_schema}, foreign ->
          name = name_module.collection_name()

          case create_collection_if_missing(existing, name, mapping_schema) do
            :ok -> {:cont, foreign}
            {:foreign, message} -> {:cont, [message | foreign]}
            {:error, _unreachable} = error -> {:halt, error}
          end
        end)
        |> finish_pass()

      {:error, error} ->
        unreachable_or_raise(error, "listing collections")
    end
  end

  # A collection with a mapping Cake did not build fails the pass, but only
  # once every other collection has been created or checked: stopping at the
  # first would leave the missing ones to be created by the next indexing
  # request, with an inferred mapping of their own.
  defp finish_pass({:error, _unreachable} = error), do: error
  defp finish_pass([]), do: :ok

  defp finish_pass(foreign) do
    raise Enum.join(Enum.reverse(foreign), " ") <>
            " An indexing request that reached the cluster before a collection existed makes " <>
            "OpenSearch create it with an inferred mapping. Delete the index and restart the " <>
            "application to have it created properly."
  end

  @doc """
  `create_missing_collections/1` for a caller that wants one pass or a
  crash: raises when the cluster cannot be reached as well as when it
  refuses. Callers with their own list (integration tests, for one) pass it
  here and never touch the `:search_collections` config.
  """
  @doc trace: ["SPEC-0388", "SPEC-0983", "SPEC-2540"]
  @spec create_collections_unless_exist(pid(), [{module(), module()}]) :: :ok
  def create_collections_unless_exist(pid, collections)
      when is_pid(pid) and is_list(collections) do
    case create_missing_collections(collections) do
      :ok -> :ok
      {:error, {step, error}} -> raise "Transport-layer error #{step}: #{describe_error(error)}"
    end
  end

  @doc """
  The collections to ensure at boot, read from `:search_collections` config.

  Each entry is `{name_module, mapping_schema}`: `name_module.collection_name/0`
  supplies the collection name and `mapping_schema` supplies the index mapping.
  Keeping this list in config (rather than naming the GDS modules here) keeps
  the search layer from depending on the ingestion contexts.
  """
  @doc trace: ["SPEC-0381", "SPEC-0396", "SPEC-2501"]
  @spec collections() :: [{module(), module()}]
  def collections do
    Application.get_env(:cake, :search_collections, [])
  end

  defp create_collection_if_missing(existing, name, schema) do
    if name in existing do
      Logger.info("Collection '#{name}' already exists")
      check_mapping(name, schema)
    else
      Logger.info("Creating collection '#{name}'...")
      mapping = OpenSearch.build_mapping(schema)

      case OpenSearch.create_collection(name, mapping) do
        :ok ->
          Logger.info("Successfully created collection '#{name}'")

        # Another application sharing the node created it between this
        # pass's list and its create: the collection is there.
        {:error, %Snap.ResponseError{type: "resource_already_exists_exception"}} ->
          Logger.info("Collection '#{name}' was created meanwhile")
          check_mapping(name, schema)

        {:error, error} ->
          unreachable_or_raise(error, "creating collection '#{name}'")
      end
    end
  end

  # A collection this pass did not create may not be one Cake built: an
  # indexing request that reaches the node before the collection exists
  # makes OpenSearch create the index itself, with an inferred mapping in
  # which `embedding` is a float field, and vector search on it can never
  # work. The mapping of an index cannot be changed in place, so that is a
  # failure a person has to resolve; `finish_pass/1` raises it.
  defp check_mapping(name, schema) do
    declared = OpenSearch.build_mapping(schema).mappings.properties

    with %{embedding: %{type: type}} <- declared,
         {:ok, response} <- Snap.Indexes.get_mapping(__MODULE__, name) do
      case embedding_type(response) do
        ^type -> :ok
        found -> {:foreign, foreign_mapping_message(name, type, found)}
      end
    else
      {:error, error} -> unreachable_or_raise(error, "checking collection '#{name}'")
      _no_embedding_field -> :ok
    end
  end

  # The response is keyed by the (namespaced) index name; it has one key.
  defp embedding_type(response) do
    response
    |> Map.values()
    |> List.first(%{})
    |> get_in(["mappings", "properties", "embedding", "type"])
  end

  defp foreign_mapping_message(name, declared, found) do
    "Existing collection '#{name}' was not built by Cake: its `embedding` field should be " <>
      "#{declared} and is #{found || "absent"}."
  end

  # Not reachable yet (a failed connection, or a 5xx or 429 that
  # `Cake.Search.HTTPClient` put in the same class by its status line) is
  # returned; anything else is the cluster's refusal and raises.
  defp unreachable_or_raise(error, step) do
    case error do
      %Snap.HTTPClient.Error{} -> {:error, {step, error}}
      _refusal -> raise refusal_message(error, step)
    end
  end

  defp refusal_message(%Snap.ResponseError{status: status, message: message}, step) do
    "Application error #{step}: Status #{status}, Message: #{message}"
  end

  # A response Snap could not read as JSON: a `Jason.DecodeError` for a 2xx
  # body, a `Snap.HTTPError` for any other status. (No clause names
  # `Snap.HTTPError`: Snap's specs leave it out of the errors it returns, so
  # dialyzer would call the clause unreachable.)
  defp refusal_message(error, step) do
    "Application layer error #{step} (cannot parse JSON): #{Exception.message(error)}"
  end

  defp describe_error(%Snap.HTTPClient.Error{reason: reason, origin: origin}) do
    "Reason #{reason}, Origin: #{inspect(origin)}"
  end
end
