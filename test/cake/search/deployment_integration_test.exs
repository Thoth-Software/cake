defmodule Cake.Search.DeploymentIntegrationTest do
  @moduledoc """
  `Cake.Search.Deployment.create_collections_unless_exist/2` against a real
  node (#245): the boot path that creates every configured collection. The
  tests hand the function an explicit collection list naming the test's own
  collection, so they never touch `:search_collections`, which the
  application's own `Cake.Search.CollectionSetup` child reads. The last
  test runs that child's body against the node with the same explicit list.

  `async: false`: the stand-in name module reads its name from application
  config.
  """

  use Cake.SearchIntegrationCase, async: false

  alias Cake.Search.Backend.OpenSearch
  alias Cake.Search.CollectionSetup
  alias Cake.Search.Deployment

  defmodule BootCollection do
    @moduledoc false
    # Stand-in `name_module` for a `:search_collections` entry: the name
    # comes from config so each test can point it at its own collection.
    @spec collection_name() :: String.t()
    def collection_name, do: Application.fetch_env!(:cake, {__MODULE__, :name})
  end

  setup %{collection: collection} do
    Application.put_env(:cake, {BootCollection, :name}, collection)
    on_exit(fn -> Application.delete_env(:cake, {BootCollection, :name}) end)
    :ok
  end

  defp deployment_pid, do: Process.whereis(Deployment)

  @collections [{BootCollection, Cake.Books.Chunk}]

  describe "create_collections_unless_exist/2" do
    test "creates a listed collection that is missing, with its schema's mapping",
         %{collection: collection} do
      assert :ok = Deployment.create_collections_unless_exist(deployment_pid(), @collections)

      assert {:ok, listed} = OpenSearch.list_collections()
      assert collection in listed
      assert server_mapping!(collection)["embedding"]["type"] == "knn_vector"
    end

    test "is idempotent: a re-run leaves an existing collection alone", %{collection: collection} do
      assert :ok = Deployment.create_collections_unless_exist(deployment_pid(), @collections)
      assert :ok = Deployment.create_collections_unless_exist(deployment_pid(), @collections)

      assert {:ok, listed} = OpenSearch.list_collections()
      assert Enum.count(listed, &(&1 == collection)) == 1
    end

    test "leaves the configured :search_collections untouched" do
      before = Deployment.collections()

      assert :ok = Deployment.create_collections_unless_exist(deployment_pid(), @collections)

      assert Deployment.collections() == before
    end
  end

  describe "Cake.Search.CollectionSetup against a real node" do
    test "creates a listed collection that is missing, in one pass",
         %{collection: collection} do
      # The task's body, run in the test process: it returns once a pass has
      # completed, and the node is up, so the first one does.
      assert :ok = CollectionSetup.run(initial_ms: 1, max_ms: 1, collections: @collections)

      assert {:ok, listed} = OpenSearch.list_collections()
      assert collection in listed
      assert server_mapping!(collection)["embedding"]["type"] == "knn_vector"
    end

    test "several applications booting at once all complete, and the collection exists once",
         %{collection: collection} do
      results =
        1..4
        |> Enum.map(fn _n ->
          Task.async(fn ->
            CollectionSetup.run(initial_ms: 1, max_ms: 1, collections: @collections)
          end)
        end)
        |> Task.await_many()

      assert results == [:ok, :ok, :ok, :ok]

      assert {:ok, listed} = OpenSearch.list_collections()
      assert Enum.count(listed, &(&1 == collection)) == 1
    end

    test "refuses a collection an indexing request created on its own",
         %{collection: collection} do
      # No collection yet: the node creates the index for this request, with
      # a mapping it infers.
      assert :ok = OpenSearch.index_document(collection, %{id: "1", embedding: [0.5, 0.5]}, "1")
      refute server_mapping!(collection)["embedding"]["type"] == "knn_vector"

      assert_raise RuntimeError, ~r/knn_vector/, fn ->
        CollectionSetup.run(initial_ms: 1, max_ms: 1, collections: @collections)
      end
    end
  end
end
