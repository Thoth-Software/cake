defmodule Cake.Search.HTTPClientTest do
  @moduledoc """
  `Cake.Search.HTTPClient`, the adapter `Cake.Search.Deployment` puts in
  front of whichever `Snap.HTTPClient` adapter is configured (#363). Driven
  through `Deployment.get/1`, so each case goes through Snap's own response
  parsing after the adapter has had its say.
  """

  use ExUnit.Case, async: true

  alias Cake.Search.Deployment
  alias Cake.Search.HTTPClientStub
  alias Snap.HTTPClient.Response

  defp respond_with(status, body, content_type \\ "application/json") do
    HTTPClientStub.put_responder(fn _method, _url, _headers, _body ->
      {:ok, %Response{status: status, body: body, headers: [{"content-type", content_type}]}}
    end)
  end

  describe "the Deployment's configuration" do
    test "wraps the configured adapter, whatever it is" do
      assert {Cake.Search.HTTPClient, adapter: HTTPClientStub} =
               Keyword.fetch!(Deployment.config(), :http_client_adapter)
    end

    test "init/1 wraps Snap's default adapter when none is configured, and wraps only once" do
      assert {:ok, config} = Deployment.init(url: "http://localhost:9200")

      assert {Cake.Search.HTTPClient, adapter: Snap.HTTPClient.Adapters.Finch} =
               Keyword.fetch!(config, :http_client_adapter)

      assert {:ok, ^config} = Deployment.init(config)
    end

    test "init/1 keeps the wrapped adapter's own options where that adapter looks for them" do
      # Snap's Finch adapter reads its options (`accept_encoding` at request
      # time, the pool options at start) from the options of whatever
      # `:http_client_adapter` names, so they have to sit beside `:adapter`.
      finch = {Snap.HTTPClient.Adapters.Finch, accept_encoding: false, pool_size: 3}

      assert {:ok, config} =
               Deployment.init(url: "http://localhost:9200", http_client_adapter: finch)

      assert {Cake.Search.HTTPClient, opts} = Keyword.fetch!(config, :http_client_adapter)
      assert Keyword.fetch!(opts, :adapter) == Snap.HTTPClient.Adapters.Finch
      assert Keyword.fetch!(opts, :accept_encoding) == false
      assert Keyword.fetch!(opts, :pool_size) == 3
    end
  end

  describe "an exception from the wrapped adapter" do
    test "comes back as a transport-class error carrying the exception, not as a raise" do
      HTTPClientStub.put_responder(fn _method, _url, _headers, _body ->
        raise "Finch was unable to provide a connection within the timeout"
      end)

      assert {:error, %Snap.HTTPClient.Error{reason: :adapter_raised, origin: origin} = error} =
               Deployment.get("/")

      assert %RuntimeError{} = origin
      assert Exception.message(error) =~ "Finch was unable to provide a connection"
    end
  end

  describe "an exit from the wrapped adapter" do
    # Finch exits, in the calling process, when its pool goes away during a
    # checkout.
    test "comes back as a transport-class error that says what the exit was" do
      HTTPClientStub.put_responder(fn _method, _url, _headers, _body -> exit(:pool_down) end)

      assert {:error, %Snap.HTTPClient.Error{reason: :adapter_exited} = error} =
               Deployment.get("/")

      assert Exception.message(error) =~ "pool_down"
    end
  end

  describe "a response that says the cluster is not available" do
    test "a 503 with OpenSearch's JSON error becomes a transport-class error carrying the status and body" do
      body =
        Jason.encode!(%{
          "error" => %{"type" => "cluster_block_exception", "reason" => "not recovered"},
          "status" => 503
        })

      respond_with(503, body)

      assert {:error, %Snap.HTTPClient.Error{reason: :unavailable, origin: origin}} =
               Deployment.get("/")

      assert %Snap.HTTPError{status: 503, body: ^body} = origin
    end

    test "a 503 whose JSON has no status field is classified by the status line all the same" do
      respond_with(503, ~s({"error":"no healthy upstream"}))

      assert {:error, %Snap.HTTPClient.Error{reason: :unavailable, origin: origin}} =
               Deployment.get("/")

      assert %Snap.HTTPError{status: 503} = origin
    end

    test "a 502 with an HTML body, as a proxy sends" do
      respond_with(502, "<html><body>502 Bad Gateway</body></html>", "text/html")

      assert {:error, %Snap.HTTPClient.Error{reason: :unavailable, origin: origin}} =
               Deployment.get("/")

      assert %Snap.HTTPError{status: 502} = origin
    end

    test "a 429: the cluster is there but will not take the request now" do
      respond_with(
        429,
        ~s({"error":{"type":"rejected_execution_exception","reason":"busy"},"status":429})
      )

      assert {:error, %Snap.HTTPClient.Error{reason: :unavailable, origin: origin}} =
               Deployment.get("/")

      assert %Snap.HTTPError{status: 429} = origin
    end

    test "its message names the status" do
      respond_with(503, "")

      assert {:error, error} = Deployment.get("/")
      assert Exception.message(error) == "HTTP status 503"
    end
  end

  describe "every other response is left to Snap" do
    test "a 2xx is decoded" do
      respond_with(200, ~s({"tagline":"The OpenSearch Project"}))

      assert {:ok, %{"tagline" => "The OpenSearch Project"}} = Deployment.get("/")
    end

    test "a 400 is the cluster's refusal: a Snap.ResponseError" do
      respond_with(
        400,
        ~s({"error":{"type":"mapper_parsing_exception","reason":"bad"},"status":400})
      )

      assert {:error, %Snap.ResponseError{status: 400, type: "mapper_parsing_exception"}} =
               Deployment.get("/")
    end

    test "a 4xx whose body is not JSON is a refusal too: a Snap.HTTPError, not a transport error" do
      respond_with(404, "not here", "text/plain")

      assert {:error, %Snap.HTTPError{status: 404}} = Deployment.get("/")
    end

    test "a transport error from the wrapped adapter passes through unchanged" do
      HTTPClientStub.put_responder(fn _method, _url, _headers, _body ->
        {:error, Snap.HTTPClient.Error.new(:econnrefused, :http_client_test)}
      end)

      assert {:error, %Snap.HTTPClient.Error{reason: :econnrefused, origin: :http_client_test}} =
               Deployment.get("/")
    end
  end
end
