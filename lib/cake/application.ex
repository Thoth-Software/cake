defmodule Cake.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false
  @moduledoc trace: ["SPEC-0043", "SPEC-0044", "SPEC-0134"]

  use Boundary, top_level?: true, deps: [Cake, CakeWeb, Cake.Search]
  use Application

  @impl Application
  @spec start(Application.start_type(), term()) :: {:ok, pid()} | {:error, term()}
  def start(_type, _args) do
    children = [
      CakeWeb.Telemetry,
      Cake.Repo,
      {Oban, Application.fetch_env!(:cake, Oban)},
      {DNSCluster, query: Application.get_env(:cake, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Cake.PubSub},
      # Start the Finch HTTP client for sending emails
      {Finch, name: Cake.Finch},
      {Cake.Search.Deployment, name: Cake.Search.Deployment},
      # Creates the search collections once the cluster answers, then exits
      Cake.Search.CollectionSetup,
      {Task.Supervisor, name: Cake.TaskSupervisor},
      {DynamicSupervisor, name: Cake.ConversationSupervisor, strategy: :one_for_one},
      # Start to serve requests, typically the last entry
      CakeWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, max_restarts: 5, name: Cake.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl Application
  @spec config_change(keyword(), keyword(), [atom()]) :: :ok
  def config_change(changed, _new, removed) do
    CakeWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
