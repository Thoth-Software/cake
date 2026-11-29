defmodule Cake.Search.CollectionSetupTest do
  @moduledoc """
  The boot-time collection creation child (#363), over
  `Cake.Search.HTTPClientStub`.
  """

  use ExUnit.Case, async: true

  import ExUnit.CaptureLog

  alias Cake.Search.CollectionSetup
  alias Cake.Search.Deployment
  alias Cake.Search.HTTPClientStub

  # Each test starts the child itself, linked to the test process (trapping
  # exits as a supervisor does) rather than under a supervisor: the task then
  # finds the test's stub responder through `$callers`
  # (`Cake.Search.HTTPClientStub`). The responder reports every request to
  # the test, so a test synchronizes on those messages and on the task's
  # exit signal: nothing sleeps. The retry interval is injected through the
  # child's `:initial_ms` and `:max_ms` options.
  @retry [initial_ms: 1, max_ms: 4]

  @collections [
    {Cake.Documents.ParsedDocument, Cake.Documents.ParsedDocument},
    {Cake.Books.ParsedBook, Cake.Books.Chunk}
  ]

  @docs_path "/docs"
  @chunks_path "/chunks_of_books"

  defp transport_error(reason),
    do: {:error, Snap.HTTPClient.Error.new(reason, :collection_setup_test)}

  # `GET /_cat/indices?format=json` answers with a JSON array.
  defp listing(names) do
    {:ok,
     %Snap.HTTPClient.Response{
       status: 200,
       body: Jason.encode!(Enum.map(names, &%{"index" => &1})),
       headers: [{"content-type", "application/json"}]
     }}
  end

  @docs_mapping_path "/docs/_mapping"
  @chunks_mapping_path "/chunks_of_books/_mapping"
  @both_checked [{:get, @docs_mapping_path}, {:get, @chunks_mapping_path}]

  # `GET /<index>/_mapping`: keyed by the index, with the type of its
  # `embedding` field. "knn_vector" is what Cake's own mapping declares;
  # "float" is what OpenSearch infers when an indexing request creates the
  # index on its own.
  defp mapping(name, embedding_type \\ "knn_vector") do
    HTTPClientStub.json_response(200, %{
      name => %{
        "mappings" => %{
          "properties" => %{
            "text" => %{"type" => "text"},
            "embedding" => %{"type" => embedding_type}
          }
        }
      }
    })
  end

  defp created(name) do
    HTTPClientStub.json_response(200, %{
      "acknowledged" => true,
      "shards_acknowledged" => true,
      "index" => name
    })
  end

  # What a proxy sends when the node behind it is down: no JSON.
  defp bad_gateway do
    {:ok,
     %Snap.HTTPClient.Response{
       status: 502,
       body: "<html><body>502 Bad Gateway</body></html>",
       headers: [{"content-type", "text/html"}]
     }}
  end

  defp unavailable_with_body(body) do
    {:ok, %Snap.HTTPClient.Response{status: 503, body: body, headers: []}}
  end

  defp refused(status, type, reason) do
    HTTPClientStub.json_response(status, %{
      "error" => %{"type" => type, "reason" => reason},
      "status" => status
    })
  end

  # Serves the boot task's requests from `script`, a function of the request
  # and of how many requests came before it, and reports each one to the test.
  defp script_cluster(script) when is_function(script, 3) do
    test_pid = self()
    seen = :counters.new(1, [])

    HTTPClientStub.put_responder(fn method, url, _headers, _body ->
      path = URI.parse(url).path
      nth = :counters.get(seen, 1)
      :counters.add(seen, 1, 1)
      send(test_pid, {:request, method, path})

      try do
        script.(method, path, nth)
      rescue
        # A request the script has no clause for. `Cake.Search.HTTPClient`
        # turns whatever a responder raises into an error the child retries,
        # so the test is told directly (`requests/0` refuses to go on).
        error in FunctionClauseError ->
          send(test_pid, {:unscripted, method, path, nth})
          reraise error, __STACKTRACE__
      end
    end)
  end

  # Starts the child as a supervisor would and returns the task.
  #
  # The collection list is passed in, never read from `:search_collections`:
  # that config is global, and another async test replaces it for a moment.
  defp boot(opts) do
    Process.flag(:trap_exit, true)
    assert {:ok, task} = CollectionSetup.start_link([collections: @collections] ++ opts)
    task
  end

  defp requests(acc \\ []) do
    refute_received {:unscripted, _method, _path, _nth}

    receive do
      {:request, method, path} -> requests([{method, path} | acc])
    after
      0 -> Enum.reverse(acc)
    end
  end

  # The `{attempt, delay_ms}` pairs of the retry warnings that name `reason`.
  # The filter keeps out the application's own child, whose one attempt
  # against the stub's `:no_responder` is logged in every unit run.
  defp retries_logged(log, reason) do
    ~r/not reachable \(attempt (\d+)\): #{reason}[^\n]*?; retrying collection creation in (\d+) ms/
    |> Regex.scan(log, capture: :all_but_first)
    |> Enum.map(fn [attempt, delay] -> {String.to_integer(attempt), String.to_integer(delay)} end)
  end

  describe "when the cluster answers at once" do
    test "creates what is missing without waiting, and the task exits normally" do
      script_cluster(fn
        :get, "/_cat/indices", _nth -> listing([])
        :put, @docs_path, _nth -> created("docs")
        :put, @chunks_path, _nth -> created("chunks_of_books")
      end)

      # No retry options: the default interval never comes into play.
      task = boot([])

      assert_receive {:EXIT, ^task, :normal}

      assert requests() == [
               {:get, "/_cat/indices"},
               {:put, @docs_path},
               {:put, @chunks_path}
             ]
    end
  end

  describe "when the cluster is unreachable" do
    test "retries with a bounded backoff until the cluster answers, then creates only what is missing, once" do
      deployment = Process.whereis(Deployment)

      # Five transport failures, then the cluster answers: `docs` is there
      # already, `chunks_of_books` is not.
      script_cluster(fn
        :get, "/_cat/indices", nth when nth < 5 -> transport_error(:econnrefused)
        :get, "/_cat/indices", _nth -> listing(["docs"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :put, @chunks_path, _nth -> created("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)

          # A normal exit after the last request: the task lived through
          # every failure and stopped only when the work was done.
          assert_receive {:EXIT, ^task, :normal}
        end)

      # Six lists (five refused connections, one answer); then the existing
      # collection's mapping is checked and the missing one created.
      assert {lists, rest} = Enum.split(requests(), 6)
      assert lists == List.duplicate({:get, "/_cat/indices"}, 6)
      assert rest == [{:get, @docs_mapping_path}, {:put, @chunks_path}]

      # Every failed attempt is logged with its reason; the delay doubles
      # from :initial_ms and stops growing at :max_ms.
      assert retries_logged(log, :econnrefused) == [{1, 1}, {2, 2}, {3, 4}, {4, 4}, {5, 4}]

      assert Process.whereis(Deployment) == deployment
      assert Process.alive?(deployment)
    end

    test "a transport failure while creating is retried too: the next pass lists again and creates only what is still missing" do
      # The node goes away between the two creates of the first pass.
      script_cluster(fn
        :get, "/_cat/indices", 0 -> listing([])
        :put, @docs_path, 1 -> created("docs")
        :put, @chunks_path, 2 -> transport_error(:closed)
        :get, "/_cat/indices", 3 -> listing(["docs"])
        :get, @docs_mapping_path, 4 -> mapping("docs")
        :put, @chunks_path, 5 -> created("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert requests() == [
               {:get, "/_cat/indices"},
               {:put, @docs_path},
               {:put, @chunks_path},
               {:get, "/_cat/indices"},
               {:get, @docs_mapping_path},
               {:put, @chunks_path}
             ]

      assert retries_logged(log, :closed) == [{1, 1}]
    end

    test "a 5xx is not reachable yet either: retried, whether or not the body is JSON" do
      # A proxy answering for a node that is down, then the node still
      # starting, then the node.
      script_cluster(fn
        :get, "/_cat/indices", 0 -> bad_gateway()
        :get, "/_cat/indices", 1 -> refused(503, "cluster_block_exception", "not recovered")
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      # Nothing was missing, so nothing is created: both are only checked.
      assert requests() ==
               List.duplicate({:get, "/_cat/indices"}, 3) ++ @both_checked

      assert retries_logged(log, "HTTP status 502") == [{1, 1}]
      assert retries_logged(log, "HTTP status 503") == [{2, 2}]
      assert log =~ "cluster_block_exception"
    end
  end

  describe "when the cluster is unavailable" do
    test "a 5xx whose JSON carries no status field, and a 429, are retried like any 5xx" do
      script_cluster(fn
        :get, "/_cat/indices", 0 -> HTTPClientStub.json_response(503, %{"error" => "no upstream"})
        :get, "/_cat/indices", 1 -> refused(429, "rejected_execution_exception", "busy")
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert requests() ==
               List.duplicate({:get, "/_cat/indices"}, 3) ++ @both_checked

      assert retries_logged(log, "HTTP status 503") == [{1, 1}]
      assert retries_logged(log, "HTTP status 429") == [{2, 2}]
    end
  end

  describe "when another application creates a collection first" do
    # Several applications share one search node and can boot together: each
    # lists, sees the collection missing, and creates it. The node answers
    # all but one with a 400 `resource_already_exists_exception`, which is
    # not a refusal: the collection is there.
    test "an already-exists answer counts as created, and the pass goes on to the next collection" do
      script_cluster(fn
        :get, "/_cat/indices", _nth ->
          listing([])

        :put, @docs_path, _nth ->
          refused(400, "resource_already_exists_exception", "index [docs/abc] already exists")

        # Created by someone else, so its mapping is checked like any
        # collection this pass did not create.
        :get, @docs_mapping_path, _nth ->
          mapping("docs")

        :put, @chunks_path, _nth ->
          created("chunks_of_books")
      end)

      task = boot(@retry)

      assert_receive {:EXIT, ^task, :normal}

      assert requests() == [
               {:get, "/_cat/indices"},
               {:put, @docs_path},
               {:get, @docs_mapping_path},
               {:put, @chunks_path}
             ]
    end
  end

  describe "when a collection exists with a mapping Cake did not build" do
    # An indexing request that reaches the node before the collection exists
    # makes OpenSearch create the index itself, with an inferred mapping:
    # `embedding` becomes a float field and vector search on it can never
    # work. That can happen in the gap between the node coming up and the
    # next retry. The data cannot be fixed in place, so the pass says so.
    # It says so last: every other collection is still created or checked
    # first, or the next indexing request would make the node create those
    # on its own as well.
    test "fails loudly naming the collection, after creating the collections that are missing" do
      script_cluster(fn
        :get, "/_cat/indices", _nth -> listing(["docs"])
        :get, @docs_mapping_path, _nth -> mapping("docs", "float")
        :put, @chunks_path, _nth -> created("chunks_of_books")
      end)

      capture_log(fn ->
        task = boot(@retry)

        assert_receive {:EXIT, ^task, {%RuntimeError{message: message}, _stacktrace}}
        assert message =~ "collection 'docs'"
        assert message =~ "knn_vector"
        assert message =~ "float"
        refute message =~ "chunks_of_books"
      end)

      # The pass went on past the bad collection, and nothing is retried.
      assert requests() == [
               {:get, "/_cat/indices"},
               {:get, @docs_mapping_path},
               {:put, @chunks_path}
             ]
    end

    test "names every collection that is wrong, in one failure" do
      script_cluster(fn
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs", "float")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books", "float")
      end)

      capture_log(fn ->
        task = boot(@retry)

        assert_receive {:EXIT, ^task, {%RuntimeError{message: message}, _stacktrace}}
        assert message =~ "collection 'docs'"
        assert message =~ "collection 'chunks_of_books'"
      end)

      assert requests() == [{:get, "/_cat/indices"}] ++ @both_checked
    end

    test "a collection another application has just created is checked the same way" do
      script_cluster(fn
        :get, "/_cat/indices", _nth ->
          listing([])

        :put, @docs_path, _nth ->
          refused(400, "resource_already_exists_exception", "index [docs/abc] already exists")

        :get, @docs_mapping_path, _nth ->
          mapping("docs", "float")

        :put, @chunks_path, _nth ->
          created("chunks_of_books")
      end)

      capture_log(fn ->
        task = boot(@retry)

        assert_receive {:EXIT, ^task, {%RuntimeError{message: message}, _stacktrace}}
        assert message =~ "collection 'docs'"
      end)

      assert requests() == [
               {:get, "/_cat/indices"},
               {:put, @docs_path},
               {:get, @docs_mapping_path},
               {:put, @chunks_path}
             ]
    end

    test "an unavailable cluster while checking is retried, not a failure" do
      script_cluster(fn
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, 1 -> transport_error(:closed)
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert retries_logged(log, :closed) == [{1, 1}]
    end
  end

  describe "when the HTTP client itself raises" do
    # Finch raises, rather than returning an error, when no pooled connection
    # frees up in time: a node that accepts connections and then hangs.
    test "the request is an error like any failed connection: logged and retried" do
      script_cluster(fn
        :get, "/_cat/indices", 0 ->
          raise "Finch was unable to provide a connection within the timeout"

        :get, "/_cat/indices", _nth ->
          listing(["docs", "chunks_of_books"])

        :get, @docs_mapping_path, _nth ->
          mapping("docs")

        :get, @chunks_mapping_path, _nth ->
          mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert retries_logged(log, "Finch was unable to provide a connection") == [{1, 1}]
    end
  end

  describe "when the HTTP client itself exits" do
    test "the request is an error like any failed connection: logged and retried" do
      script_cluster(fn
        :get, "/_cat/indices", 0 -> exit(:pool_down)
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert [{1, 1}] = retries_logged(log, "[^\\n]*pool_down")
    end
  end

  describe "the retry warning" do
    # The warning quotes the start of what an unavailable cluster said. That
    # text comes from outside, so it must never cost the log line itself.
    test "stays on one line when the response body has line breaks" do
      script_cluster(fn
        :get, "/_cat/indices", 0 -> unavailable_with_body("upstream\nconnect\r\nerror")
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      # retries_logged/2 matches within a single line.
      assert retries_logged(log, "HTTP status 503 \\(upstream connect error\\)") == [{1, 1}]
    end

    test "carries no control character or Unicode line separator from the response body" do
      # Escape sequences, a line and a paragraph separator, NUL, backspace,
      # and format characters: a right-to-left override and a zero-width
      # space.
      body = "a\e[2J\e[31mRED b\u2028c\u0085d\0e\bf \u202Edesrever\u202C z\u200Bw"

      script_cluster(fn
        :get, "/_cat/indices", 0 -> unavailable_with_body(body)
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert [warning] =
               log |> String.split("\n") |> Enum.filter(&(&1 =~ "HTTP status 503"))

      # Only the line's own text is examined: the console formatter may
      # colour the line around it.
      [_prefix, text] = String.split(warning, "HTTP status 503", parts: 2)
      [quoted, _rest] = String.split(text, " while listing collections", parts: 2)

      refute quoted =~ ~r/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]/u
      assert quoted =~ "RED"
    end

    test "is bounded in bytes, however few characters the response body is made of" do
      # Two graphemes, a hundred kilobytes: one letter under 50 000
      # combining accents.
      body = "a" <> String.duplicate("\u0301", 50_000) <> "b"

      script_cluster(fn
        :get, "/_cat/indices", 0 -> unavailable_with_body(body)
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert [warning] =
               log |> String.split("\n") |> Enum.filter(&(&1 =~ "HTTP status 503"))

      assert byte_size(warning) < 2_000
      assert String.valid?(warning)
    end

    test "is still written when the HTTP client raises with a message that is not text" do
      script_cluster(fn
        :get, "/_cat/indices", 0 -> raise <<"bad ", 255, 254, " msg">>
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert [{1, 1}] = retries_logged(log, "")
      assert String.valid?(log)
      refute log =~ "FORMATTER ERROR"
    end

    test "is still written when the response body is not text" do
      script_cluster(fn
        :get, "/_cat/indices", 0 -> unavailable_with_body(<<31, 139, 8, 0, 255, 254, 0>>)
        :get, "/_cat/indices", _nth -> listing(["docs", "chunks_of_books"])
        :get, @docs_mapping_path, _nth -> mapping("docs")
        :get, @chunks_mapping_path, _nth -> mapping("chunks_of_books")
      end)

      log =
        capture_log(fn ->
          task = boot(@retry)
          assert_receive {:EXIT, ^task, :normal}
        end)

      assert retries_logged(log, "HTTP status 503") == [{1, 1}]
      assert String.valid?(log)
    end
  end

  describe "start_link/1 options" do
    test "refuses a delay that is not a positive integer, before any task starts" do
      for bad <- [
            [initial_ms: 0],
            [max_ms: 0],
            [initial_ms: -1],
            [max_ms: 1.5],
            [initial_ms: nil]
          ] do
        assert_raise ArgumentError, ~r/positive integer/, fn ->
          CollectionSetup.start_link(bad)
        end
      end
    end
  end

  describe "when the cluster refuses" do
    test "a rejected mapping fails loudly: the task raises, and nothing is retried" do
      deployment = Process.whereis(Deployment)

      script_cluster(fn
        :get, "/_cat/indices", _nth ->
          listing([])

        :put, @docs_path, _nth ->
          refused(400, "mapper_parsing_exception", "unknown parameter [engine]")
      end)

      capture_log(fn ->
        task = boot(@retry)

        assert_receive {:EXIT, ^task, {%RuntimeError{message: message}, _stacktrace}}
        assert message =~ "Application error creating collection 'docs'"
        assert message =~ "Status 400"
      end)

      # The pass stops at the refusal: one list, one create, no second try.
      assert requests() == [{:get, "/_cat/indices"}, {:put, @docs_path}]

      assert Process.whereis(Deployment) == deployment
      assert Process.alive?(deployment)
    end

    test "a rejected list fails loudly too: the task raises, and nothing is retried" do
      script_cluster(fn :get, "/_cat/indices", _nth ->
        refused(403, "security_exception", "no permissions for [indices:monitor/stats]")
      end)

      capture_log(fn ->
        task = boot(@retry)

        assert_receive {:EXIT, ^task, {%RuntimeError{message: message}, _stacktrace}}
        assert message =~ "Application error listing collections"
        assert message =~ "Status 403"
      end)

      assert requests() == [{:get, "/_cat/indices"}]
    end
  end

  describe "under the application" do
    test "is a temporary child of Cake.Supervisor, started right after the Deployment" do
      # which_children/1 lists the newest child first.
      ids =
        Cake.Supervisor
        |> Supervisor.which_children()
        |> Enum.map(fn {id, _pid, _type, _modules} -> id end)
        |> Enum.reverse()

      assert [Deployment, CollectionSetup] ==
               Enum.filter(ids, &(&1 in [Deployment, CollectionSetup]))

      deployment_index = Enum.find_index(ids, &(&1 == Deployment))
      assert Enum.at(ids, deployment_index + 1) == CollectionSetup

      # Temporary: a refusal is reported once and never takes the application
      # down through the supervisor's restart limit.
      assert %{restart: :temporary} = CollectionSetup.child_spec([])
    end
  end
end
