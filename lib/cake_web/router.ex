defmodule CakeWeb.Router do
  @moduledoc """
  The routes, and who may open each. Every scope goes through the `:browser`
  pipeline, which loads the current user.

  The LiveViews are in five `live_session`s. Four are guarded twice, by a
  `CakeWeb.UserAuth` plug on the request and by its `on_mount` hook on the
  LiveView mount: `:authenticated_app` (chat, documents, search, upload)
  and `:require_authenticated_user` (account settings) need a logged-in
  user, `:admin` (everything under `/admin`) needs an admin, and
  `:redirect_if_user_is_authenticated` (register, log in, the two
  password-reset pages) turns a logged-in user away. The fifth,
  `:current_user` (the two confirmation pages), is open to everyone: its
  hook loads the user and turns nobody away.

  Outside them, `/` and the log-out are open to everyone, the book download
  needs a logged-in user, and the log-in POST turns one away.
  `/dev/dashboard` and `/dev/mailbox` are routed only where `:dev_routes`
  is set, as `config/dev.exs` does.
  """
  @moduledoc trace: ["SPEC-0042", "SPEC-0190", "SPEC-0625"]

  use CakeWeb, :router

  import CakeWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {CakeWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", CakeWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  scope "/", CakeWeb do
    pipe_through [:browser, :require_authenticated_user]

    get "/books/download/*file_path", BooksController, :download

    live_session :authenticated_app,
      on_mount: [{CakeWeb.UserAuth, :ensure_authenticated}] do
      live "/chat", ChatLive
      live "/documents", ParsedBookLive.Index, :index
      live "/documents/:id", ParsedBookLive.Show, :show
      live "/search", SearchLive
      live "/upload", UploadLive
    end
  end

  # The admin area. The plug guards the request and the hook guards the
  # LiveView mount; each reads the user's role from the database, so a
  # demotion takes effect on the user's next navigation.
  scope "/admin", CakeWeb do
    pipe_through [:browser, :require_admin]

    live_session :admin,
      on_mount: [{CakeWeb.UserAuth, :ensure_admin}] do
      live "/", AdminLive, :index

      live "/users", Admin.UserLive.Index, :index
      live "/users/new", Admin.UserLive.Form, :new
      live "/users/:id", Admin.UserLive.Show, :show
      live "/users/:id/edit", Admin.UserLive.Form, :edit
      live "/users/:id/password", Admin.UserLive.Form, :password
    end
  end

  # Other scopes may use custom stacks.
  # scope "/api", CakeWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:cake, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: CakeWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", CakeWeb do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    live_session :redirect_if_user_is_authenticated,
      on_mount: [{CakeWeb.UserAuth, :redirect_if_user_is_authenticated}] do
      live "/users/register", UserRegistrationLive, :new
      live "/users/log_in", UserLoginLive, :new
      live "/users/reset_password", UserForgotPasswordLive, :new
      live "/users/reset_password/:token", UserResetPasswordLive, :edit
    end

    post "/users/log_in", UserSessionController, :create
  end

  scope "/", CakeWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{CakeWeb.UserAuth, :ensure_authenticated}] do
      live "/users/settings", UserSettingsLive, :edit
      live "/users/settings/confirm_email/:token", UserSettingsLive, :confirm_email
    end
  end

  scope "/", CakeWeb do
    pipe_through [:browser]

    delete "/users/log_out", UserSessionController, :delete

    live_session :current_user,
      on_mount: [{CakeWeb.UserAuth, :mount_current_user}] do
      live "/users/confirm/:token", UserConfirmationLive, :edit
      live "/users/confirm", UserConfirmationInstructionsLive, :new
    end
  end
end
