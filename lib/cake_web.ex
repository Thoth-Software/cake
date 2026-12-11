defmodule CakeWeb do
  @moduledoc """
  The entrypoint for defining your web interface, such
  as controllers, components, channels, and so on.

  This can be used in your application as:

      use CakeWeb, :controller
      use CakeWeb, :html

  The definitions below will be executed for every controller,
  component, etc, so keep them short and clean, focused
  on imports, uses and aliases.

  Do NOT define functions inside the quoted expressions
  below. Instead, define additional modules and import
  those modules here.
  """
  @moduledoc trace: ["SPEC-0002", "SPEC-0003", "SPEC-0041"]

  use Boundary,
    deps: [
      Cake,
      Cake.Accounts,
      Cake.Books,
      Cake.Candidates,
      Cake.Conversation,
      Cake.Embeddings,
      Cake.Search
    ],
    exports: [Endpoint, Telemetry]

  @doc trace: ["SPEC-0074"]
  @spec static_paths() :: [String.t()]
  def static_paths, do: ~w(assets fonts images robots.txt)

  @doc trace_exempt: :scaffolding
  @spec router() :: Macro.t()
  def router do
    quote do
      use Phoenix.Router, helpers: false

      # Import common connection and controller functions to use in pipelines
      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  @doc trace_exempt: :scaffolding
  @spec channel() :: Macro.t()
  def channel do
    quote do
      use Phoenix.Channel
    end
  end

  @doc trace_exempt: :scaffolding
  @spec controller() :: Macro.t()
  def controller do
    quote do
      use Phoenix.Controller, formats: [:html, :json]

      use Gettext, backend: CakeWeb.Gettext

      import Plug.Conn

      unquote(verified_routes())
    end
  end

  @doc trace_exempt: :scaffolding
  @spec live_view() :: Macro.t()
  def live_view do
    quote do
      use Phoenix.LiveView

      unquote(html_helpers())
    end
  end

  @doc trace_exempt: :scaffolding
  @spec live_component() :: Macro.t()
  def live_component do
    quote do
      use Phoenix.LiveComponent

      unquote(html_helpers())
    end
  end

  @doc trace_exempt: :scaffolding
  @spec html() :: Macro.t()
  def html do
    quote do
      use Phoenix.Component

      # Import convenience functions from controllers
      import Phoenix.Controller,
        only: [get_csrf_token: 0, view_module: 1, view_template: 1]

      # Include general helpers for rendering HTML
      unquote(html_helpers())
    end
  end

  defp html_helpers do
    quote do
      # Translation
      use Gettext, backend: CakeWeb.Gettext

      # HTML escaping functionality
      import Phoenix.HTML
      # Core UI components
      import CakeWeb.CoreComponents

      # Common modules used in templates
      alias CakeWeb.Layouts
      alias Phoenix.LiveView.JS

      # Routes generation with the ~p sigil
      unquote(verified_routes())
    end
  end

  @doc trace_exempt: :scaffolding
  @spec verified_routes() :: Macro.t()
  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: CakeWeb.Endpoint,
        router: CakeWeb.Router,
        statics: CakeWeb.static_paths()
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/live_view/etc.
  """
  @doc trace_exempt: :scaffolding
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
