defmodule Cake.Search.HTTPClientPropertyTest do
  @moduledoc """
  Properties of `Cake.Search.HTTPClient`'s classification (#363): it depends
  on the status line alone, never on the body.
  """

  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Cake.Search.Deployment
  alias Cake.Search.HTTPClientStub
  alias Snap.HTTPClient.Response

  # Bodies of every kind a node or a proxy sends: OpenSearch's error shape
  # with and without its status field, other JSON, and text that is not JSON.
  defp body do
    one_of([
      constant(""),
      # Text that is not JSON. (JSON that is not an object, such as `1` or
      # `[]`, is left out: for a non-2xx status Snap raises on it instead of
      # returning an error, with or without this adapter.)
      map(string(:printable), &("~" <> &1)),
      map(integer(100..599), fn status ->
        Jason.encode!(%{
          "error" => %{"type" => "some_exception", "reason" => "x"},
          "status" => status
        })
      end),
      constant(~s({"error":"no healthy upstream"})),
      constant(~s({"message":"Bad Gateway"})),
      constant("<html><body>error</body></html>")
    ])
  end

  defp respond_with(status, body) do
    HTTPClientStub.put_responder(fn _method, _url, _headers, _body ->
      {:ok, %Response{status: status, body: body, headers: []}}
    end)
  end

  property "a 5xx or a 429 is unavailable whatever its body says" do
    check all(
            status <- one_of([integer(500..599), constant(429)]),
            body <- body()
          ) do
      respond_with(status, body)

      assert {:error, %Snap.HTTPClient.Error{reason: :unavailable, origin: origin}} =
               Deployment.get("/")

      assert %Snap.HTTPError{status: ^status, body: ^body} = origin
    end
  end

  property "no other 4xx is ever a transport-class error, whatever its body says" do
    check all(
            status <- filter(integer(400..499), &(&1 != 429)),
            body <- body()
          ) do
      respond_with(status, body)

      assert {:error, error} = Deployment.get("/")
      refute is_struct(error, Snap.HTTPClient.Error)
    end
  end
end
