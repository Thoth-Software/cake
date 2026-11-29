defmodule Cake.Search.HTTPClient do
  @moduledoc """
  The `Snap.HTTPClient` adapter `Cake.Search.Deployment` puts in front of
  the configured one (`Cake.Search.Deployment.init/1`), to classify a
  response by its status line before Snap parses the body.

  Snap reports a non-2xx response by what its body says: a JSON body becomes
  a `Snap.ResponseError` whose `status` is the body's own `"status"` field,
  nil when the body has none, and the HTTP status is dropped. So a 503 from
  a proxy, or from a node that words its errors differently, cannot be told
  from a refusal after the fact. This adapter sees the status first:

    * **500-599 and 429** mean the cluster is not available for the request
      (down, starting, overloaded). The response becomes
      `{:error, %Snap.HTTPClient.Error{reason: :unavailable}}`, the same
      class as a failed connection, with the response kept as a
      `Snap.HTTPError` in `origin` (status, body, headers).
    * **every other response** goes to Snap untouched: a 2xx is decoded,
      and any other status is the cluster's own answer to the request.

  Every `Cake.Search.Backend.OpenSearch` call goes through it, so a search
  or an index request against an unavailable cluster returns that
  transport-class error too.

  The wrapped adapter is this adapter's one option:
  `{Cake.Search.HTTPClient, adapter: Snap.HTTPClient.Adapters.Finch}`.
  """

  @behaviour Snap.HTTPClient

  alias Snap.HTTPClient.Error
  alias Snap.HTTPClient.Response

  @default_adapter Snap.HTTPClient.Adapters.Finch

  @doc """
  Puts this adapter in front of the `:http_client_adapter` of a cluster
  config (Snap's default when there is none). A config that already names
  it is returned unchanged.
  """
  @spec wrap(keyword()) :: keyword()
  def wrap(config) when is_list(config) do
    case Keyword.get(config, :http_client_adapter, @default_adapter) do
      {__MODULE__, _opts} -> config
      adapter -> Keyword.put(config, :http_client_adapter, {__MODULE__, adapter: adapter})
    end
  end

  @impl Snap.HTTPClient
  @spec child_spec(keyword()) :: Snap.HTTPClient.child_spec() | :skip
  def child_spec(config) do
    {adapter, adapter_config} = wrapped(config)
    adapter.child_spec(config ++ adapter_config)
  end

  @impl Snap.HTTPClient
  @spec request(
          module(),
          Snap.HTTPClient.method(),
          Snap.HTTPClient.url(),
          Snap.HTTPClient.headers(),
          Snap.HTTPClient.body(),
          keyword()
        ) :: {:ok, Response.t()} | {:error, Error.t()}
  def request(cluster, method, url, headers, body, opts) do
    {adapter, _adapter_config} = wrapped(cluster.config())

    case adapter.request(cluster, method, url, headers, body, opts) do
      {:ok, %Response{status: status} = response} when status in 500..599 or status == 429 ->
        {:error, Error.new(:unavailable, Snap.HTTPError.exception_from_response(response))}

      result ->
        result
    end
  end

  # The adapter this one wraps, in Snap's `{adapter, adapter_config}` form.
  defp wrapped(config) do
    {__MODULE__, opts} = Keyword.fetch!(config, :http_client_adapter)

    case Keyword.fetch!(opts, :adapter) do
      {adapter, adapter_config} -> {adapter, adapter_config}
      adapter -> {adapter, []}
    end
  end
end
