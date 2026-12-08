defmodule CakeWeb.PageController do
  @moduledoc """
  Serves `/`. A visitor gets the home page: the product's name, a line on
  what it does and a link to the log-in page. A logged-in user is
  redirected to `/chat`.
  """
  @moduledoc trace: ["SPEC-0625", "SPEC-0698", "SPEC-0699"]

  use CakeWeb, :controller

  @doc trace: ["SPEC-0625", "SPEC-0701"]
  @spec home(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def home(conn, _params) do
    if conn.assigns.current_user do
      redirect(conn, to: ~p"/chat")
    else
      render(conn, :home)
    end
  end
end
