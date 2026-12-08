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

  An exception the wrapped adapter raises is returned the same way, as
  `{:error, %Snap.HTTPClient.Error{reason: :adapter_raised}}` with the
  exception in `origin`, and an exit as `reason: :adapter_exited` with the
  exit described by a `RuntimeError` in `origin`.

  Every `Cake.Search.Backend.OpenSearch` call goes through it, so a search
  or an index request against an unavailable cluster returns that
  transport-class error too.

  The wrapped adapter is the `:adapter` option, and its own options sit
  beside it:
  `{Cake.Search.HTTPClient, adapter: Snap.HTTPClient.Adapters.Finch, pool_size: 5}`.
  """
  @moduledoc trace: ["SPEC-0342", "SPEC-0384", "SPEC-0390"]

  @behaviour Snap.HTTPClient

  alias Snap.HTTPClient.Error
  alias Snap.HTTPClient.Response

  @default_adapter Snap.HTTPClient.Adapters.Finch

  @doc """
  Puts this adapter in front of the `:http_client_adapter` of a cluster
  config (Snap's default when there is none). A config that already names
  it is returned unchanged.

  The wrapped adapter's own options stay beside `:adapter`, in this
  adapter's options: Snap's adapters read theirs from the options of
  whatever `:http_client_adapter` names (the Finch adapter does so on every
  request, for `:accept_encoding`), so nesting them would hide them.
  """
  @doc trace: ["SPEC-0390"]
  @spec wrap(keyword()) :: keyword()
  def wrap(config) when is_list(config) do
    case Keyword.get(config, :http_client_adapter, @default_adapter) do
      {__MODULE__, _opts} ->
        config

      {adapter, adapter_opts} ->
        Keyword.put(
          config,
          :http_client_adapter,
          {__MODULE__, [adapter: adapter] ++ adapter_opts}
        )

      adapter ->
        Keyword.put(config, :http_client_adapter, {__MODULE__, adapter: adapter})
    end
  end

  @impl Snap.HTTPClient
  @spec child_spec(keyword()) :: Snap.HTTPClient.child_spec() | :skip
  def child_spec(config) do
    # Snap has already appended this adapter's options, the wrapped
    # adapter's among them, to `config`.
    wrapped(config).child_spec(config)
  end

  @impl Snap.HTTPClient
  @spec request(
          module(),
          atom(),
          Snap.HTTPClient.url(),
          Snap.HTTPClient.headers(),
          Snap.HTTPClient.body(),
          keyword()
        ) :: {:ok, Response.t()} | {:error, Error.t()}
  def request(cluster, method, url, headers, body, opts) do
    adapter = wrapped(cluster.config())

    case adapter.request(cluster, method, url, headers, body, opts) do
      {:ok, %Response{status: status} = response} when status in 500..599 or status == 429 ->
        {:error, Error.new(:unavailable, Snap.HTTPError.exception_from_response(response))}

      result ->
        result
    end
  rescue
    # An adapter may raise where it could return an error: Finch does when
    # no pooled connection frees up in time, which is what a node that
    # accepts connections and then hangs looks like. The request failed
    # either way, so it is reported the way every other failure is.
    exception -> {:error, Error.new(:adapter_raised, exception)}
  catch
    # Finch also exits in the caller, when its pool goes away during a
    # checkout. The exit is kept as an exception so that the error has a
    # message like any other.
    :exit, reason ->
      message = "the HTTP client exited: " <> Exception.format_exit(reason)
      {:error, Error.new(:adapter_exited, %RuntimeError{message: message})}
  end

  defp wrapped(config) do
    {__MODULE__, opts} = Keyword.fetch!(config, :http_client_adapter)
    Keyword.fetch!(opts, :adapter)
  end
end
