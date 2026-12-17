defmodule Cake.MixProject do
  use Mix.Project

  def project do
    [
      app: :cake,
      version: "0.1.0",
      elixir: "~> 1.15",
      elixirc_paths: elixirc_paths(Mix.env()),
      compilers: compilers(Mix.env()),
      start_permanent: Mix.env() == :prod,
      listeners: [Phoenix.CodeReloader],
      aliases: aliases(),
      deps: deps(),
      dialyzer: dialyzer(),
      docs: docs(),
      test_coverage: [tool: ExCoveralls]
    ]
  end

  defp docs do
    [
      name: "Cake",
      source_url: "https://github.com/Thoth-Software/cake",
      # `filename:` because a page's name defaults to the file's basename, and
      # `search` is ExDoc's own search page.
      extras: [
        "README.md",
        "docs/architecture/ingestion.md": [filename: "architecture-ingestion"],
        "docs/architecture/search.md": [filename: "architecture-search"],
        "docs/architecture/conversation.md": [filename: "architecture-conversation"],
        "docs/architecture/web.md": [filename: "architecture-web"],
        "docs/architecture/inventories.md": [filename: "architecture-inventories"],
        "docs/architecture/deployment.md": [filename: "architecture-deployment"],
        "docs/runbooks/first-admin.md": [filename: "runbook-first-admin"]
      ],
      groups_for_extras: [
        Architecture: ~r"^docs/architecture/",
        Runbooks: ~r"^docs/runbooks/"
      ],
      main: "readme",
      groups_for_modules: [
        Kernel: [
          Cake,
          Cake.Repo,
          Cake.Schema,
          Cake.Mailer,
          Cake.GDS,
          Cake.Citable,
          Cake.Promptable,
          Cake.Citations,
          Cake.FailedIngests,
          Cake.ParseBooks,
          Cake.Release
        ],
        Ingestion: [~r/^Cake\.(Books|Documents|Pipelines)/],
        Retrieval: [~r/^Cake\.(Search|Embeddings)/],
        Conversation: [~r/^Cake\.(Conversation|Prompt|Generation|Responses|Candidates)/],
        Accounts: [~r/^Cake\.Accounts/],
        Jobs: [~r/^Cake\.Jobs/],
        Web: [~r/^CakeWeb/]
      ]
    ]
  end

  def cli do
    [
      preferred_envs: [
        coveralls: :test,
        "coveralls.detail": :test,
        "coveralls.html": :test,
        "coveralls.json": :test
      ]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {Cake.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # The boundary compiler enforces module boundaries on application code. It is
  # excluded in :test because test files and support modules deliberately cross
  # boundaries; enforcement runs in :dev/:prod (CI runs a dev-env compile).
  defp compilers(:test), do: Mix.compilers()
  defp compilers(_), do: [:boundary] ++ Mix.compilers()

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      {:bcrypt_elixir, "~> 3.0"},
      {:phoenix, "~> 1.8"},
      {:phoenix_ecto, "~> 4.5"},
      {:ecto_sql, "~> 3.10"},
      {:postgrex, ">= 0.0.0"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_view, "~> 1.0.0"},
      {:floki, ">= 0.30.0"},
      {:phoenix_live_dashboard, "~> 0.8.3"},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.5", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.1.1",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},
      # daisyUI, as `mix phx.new` takes it since Phoenix 1.8.16: a Tailwind
      # plugin read from deps/ by `assets/css/app.css`. No Node involved.
      {:daisyui,
       github: "saadeghi/daisyui",
       tag: "v5.5.20",
       sparse: "packages/bundle",
       app: false,
       compile: false,
       depth: 1},
      {:swoosh, "~> 1.5"},
      {:finch, "~> 0.17"},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:gettext, "~> 0.26"},
      {:jason, "~> 1.2"},
      {:ex_json_schema, "~> 0.10"},
      {:dns_cluster, "~> 0.1.1"},
      {:bandit, "~> 1.5"},
      {:req, "~> 0.6.3"},
      {:snap, "~> 0.12.1"},
      {:mox, "~> 1.2.0", only: :test},
      {:credo, "~> 1.7", only: [:dev, :test]},
      {:credo_naming, "~> 2.1", only: [:dev, :test], runtime: false},
      {:jump_credo_checks, "~> 0.4.0", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false},
      {:sobelow, "~> 0.13", only: [:dev, :test], runtime: false},
      {:boundary, "~> 0.10", runtime: false},
      {:ex_doc, "~> 0.36", only: :dev, runtime: false},
      {:oban, "~> 2.0"},
      {:rustler, "~> 0.37.1"},
      {:periscope, "~> 0.7.0"},
      {:mix_test_watch, "~> 1.0", only: :dev, runtime: false},
      {:stream_data, "~> 1.1", only: [:dev, :test]},
      {:ex_machina, "~> 2.8", only: :test},
      {:excoveralls, "~> 0.18", only: :test},
      {:ex_aws, "~> 2.5"},
      {:ex_aws_s3, "~> 2.5"},
      {:configparser_ex, "~> 5.0", optional: true}
    ]
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "ecto.setup", "assets.setup", "assets.build"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test --warnings-as-errors"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["tailwind cake", "esbuild cake"],
      "assets.deploy": [
        "tailwind cake --minify",
        "esbuild cake --minify",
        "phx.digest"
      ],
      quality: [
        "compile --warnings-as-errors",
        "credo --strict",
        "dialyzer",
        "deps.unlock --check-unused"
      ],
      "quality.fast": [
        "compile --warnings-as-errors",
        "credo --strict",
        "deps.unlock --check-unused"
      ]
      # `mix precommit` and `mix hooks.install` are Mix tasks
      # (lib/mix/tasks/precommit.ex, lib/mix/tasks/hooks.install.ex). No aliases
      # here — an alias of the same name would shadow the task. `precommit` in
      # particular cannot be an alias: it runs the test step in the test env
      # and the compile/format/credo steps in the dev env, one child `mix`
      # process each (see the task's moduledoc).
    ]
  end

  defp dialyzer do
    [
      plt_local_path: "priv/plts",
      plt_core_path: "priv/plts",
      plt_add_apps: [:mix, :ex_unit],
      flags: [
        :unmatched_returns,
        :error_handling,
        :no_opaque
      ],
      ignore_warnings: ".dialyzer_ignore.exs"
    ]
  end
end
