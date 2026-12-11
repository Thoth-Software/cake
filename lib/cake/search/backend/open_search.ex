defmodule Cake.Search.Backend.OpenSearch do
  @moduledoc """
  OpenSearch implementation of the `Cake.Search.Backend` behaviour.

  Wraps the Snap library for all OpenSearch communication. Snap is not
  confined to this module, though: `Cake.Search.Deployment` is the Snap
  cluster, and the behaviour's `t:Cake.Search.Backend.search_error/0` is
  a union of two Snap error types and `Jason.DecodeError`.

  Owns the translation of `%Cake.Search.Query{}` into the OpenSearch
  bool-query DSL via `to_query_map/1`.
  """
  @moduledoc trace: ["SPEC-0002", "SPEC-0011", "SPEC-0034"]

  @behaviour Cake.Search.Backend

  alias Cake.Search.Hit
  alias Cake.Search.Query

  @deployment Cake.Search.Deployment

  @doc trace: ["SPEC-0174", "SPEC-2502", "SPEC-2503"]
  @impl Cake.Search.Backend
  @spec search(Query.t()) :: {:ok, [Hit.t()]} | {:error, Cake.Search.Backend.search_error()}
  def search(%Query{} = query) do
    case Snap.Search.search(@deployment, query.index, to_query_map(query)) do
      {:ok, %{hits: hits}} -> {:ok, Enum.map(hits, &snap_hit_to_hit/1)}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc trace: ["SPEC-0174", "SPEC-0344", "SPEC-2504"]
  @impl Cake.Search.Backend
  @spec index_document(String.t(), map(), String.t()) ::
          :ok | {:error, Cake.Search.Backend.search_error()}
  def index_document(collection, document, id) do
    case Snap.Document.update(
           @deployment,
           collection,
           %{doc: document, doc_as_upsert: true},
           id
         ) do
      {:ok, %{"_id" => _}} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @doc trace: ["SPEC-0174"]
  @impl Cake.Search.Backend
  @spec delete_document(String.t(), String.t()) ::
          :ok | {:error, Cake.Search.Backend.search_error()}
  def delete_document(collection, id) do
    case Snap.Document.delete(@deployment, collection, id) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @doc trace: ["SPEC-0174"]
  @impl Cake.Search.Backend
  @spec create_collection(String.t(), map()) :: :ok | {:error, Cake.Search.Backend.search_error()}
  def create_collection(collection, mapping) do
    case Snap.Indexes.create(@deployment, collection, mapping) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @doc trace: ["SPEC-0174"]
  @impl Cake.Search.Backend
  @spec list_collections() :: {:ok, [String.t()]} | {:error, Cake.Search.Backend.search_error()}
  def list_collections do
    Snap.Indexes.list(@deployment)
  end

  @doc """
  Converts a `%Query{}` into the nested map that OpenSearch expects.

  Clause lists are reversed to preserve insertion order (builders prepend).
  `min_score` is omitted when nil.
  """
  @doc trace: ["SPEC-0187", "SPEC-0376", "SPEC-1144"]
  @spec to_query_map(Query.t()) :: map()
  def to_query_map(%Query{} = query) do
    base = %{
      size: query.size,
      query: %{
        bool: %{
          must: Enum.reverse(query.must),
          should: Enum.reverse(query.should),
          filter: Enum.reverse(query.filter)
        }
      }
    }

    if is_nil(query.min_score) do
      base
    else
      Map.put(base, :min_score, query.min_score)
    end
  end

  @doc """
  Builds the OpenSearch mapping for a collection based on an Ecto schema.
  """
  @doc trace: ["SPEC-0192", "SPEC-0381", "SPEC-0382"]
  @spec build_mapping(module()) :: map()
  def build_mapping(schema) do
    embedding = %{
      type: "knn_vector",
      dimension: Application.get_env(:cake, :default_embedding_dimension, 1536),
      method: %{
        name: "hnsw",
        space_type: "cosinesimil",
        engine: "faiss",
        parameters: %{
          ef_construction: 512,
          m: 16
        }
      }
    }

    text_properties =
      Enum.reduce(schema.__schema__(:fields), %{}, fn field, acc ->
        case field do
          :text -> Map.merge(%{text: %{type: "text"}}, acc)
          :embedding -> Map.merge(%{embedding: embedding}, acc)
          keyword -> Map.merge(%{keyword => %{type: "keyword"}}, acc)
        end
      end)

    %{
      settings: %{
        "index.knn" => true,
        "index.refresh_interval" => "30s",
        "index.merge.policy.max_merge_at_once" => 2
      },
      mappings: %{properties: text_properties}
    }
  end

  @spec snap_hit_to_hit(Snap.Hit.t()) :: Hit.t()
  defp snap_hit_to_hit(%Snap.Hit{} = snap_hit) do
    %Hit{
      id: snap_hit.source["id"],
      score: snap_hit.score,
      source: snap_hit.source
    }
  end
end
