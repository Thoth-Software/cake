defmodule Mix.Tasks.Cake.Trace do
  @shortdoc "Checks that every module and public function in lib/ traces to a spec fragment"

  @moduledoc """
  Checks that every module under `lib/`, and every public function written in
  its source, names the spec fragments it implements, and that every ID it
  names is a current or planned fragment in `docs/spec/fragments.md`:

      mix cake.trace

  An item names its fragments in its doc metadata, which `Code.fetch_docs/1`
  returns from the compiled module:

      @moduledoc trace: ["SPEC-0033", "SPEC-0034"]
      @doc trace: ["SPEC-0362"]

  Both work beside `@doc false` and `@moduledoc false`. The task compiles,
  loads every `:cake` module whose source is under `lib/`, prints a table of
  failures and the counts, and exits non-zero (a `Mix.Error`) on any failure.

  ## Exemptions

  An exempt item needs no trace, but any ID it names is still checked.

    * **Generated** (`:generated`): a function no `def`, `defmacro` or
      `defdelegate` line of its own name defines, such as what `use GenServer`,
      `use Ecto.Schema` or Cake's own `use Cake.Schema` generates. The macro
      that generates it is written in source and needs a trace.
    * **Framework callback** (`:framework_callback`): an implementation of a
      callback of a behaviour or protocol outside the `:cake` application,
      such as `GenServer`, `Phoenix.LiveView` or `Mix.Task`. Callbacks of
      Cake's own behaviours and protocols need a trace.
    * **Derived protocol implementation** (`:derived_impl`): a protocol
      implementation none of whose functions is written in source, as
      `@derive` and Ecto's `redact:` make.
    * **Marked at the item**, with `@doc trace_exempt: reason` or
      `@moduledoc trace_exempt: reason`, where `reason` is `:scaffolding`
      (code a Phoenix generator wrote) or `:needs_spec` (public code waiting
      for a fragment; the README lists it). Any other reason fails.
  """
  @moduledoc trace: ["SPEC-3124", "SPEC-3128", "SPEC-3130"]

  use Boundary, top_level?: true, deps: []
  use Mix.Task

  @register "docs/spec/fragments.md"
  @row ~r/^\| (SPEC-\d{4}) \| (\w+) \|/m
  @id ~r/\ASPEC-\d{4}\z/
  @statuses %{
    "current" => :current,
    "planned" => :planned,
    "retired" => :retired,
    "rejected" => :rejected
  }
  @active [:current, :planned]
  @marked [:scaffolding, :needs_spec]

  @typedoc "A fragment's status in the register; code may trace only to `:current` or `:planned`."
  @type status :: :current | :planned | :retired | :rejected

  @typedoc "The register: each fragment ID (`\"SPEC-nnnn\"`) and its status."
  @type fragments :: %{String.t() => status()}

  @typedoc "What the check looks at: a module, or one of its public functions or macros."
  @type item :: module() | {module(), atom(), arity()}

  @typedoc "Why an item needs no trace."
  @type exemption ::
          :generated | :framework_callback | :derived_impl | :scaffolding | :needs_spec

  @typedoc "One reason an item fails."
  @type problem ::
          :untraced
          | :no_docs
          | {:unknown_id, String.t()}
          | {:inactive_id, String.t(), :retired | :rejected}
          | {:bad_trace, term()}
          | {:bad_exemption, term()}

  @typedoc "The check's verdict on one item."
  @type verdict :: :traced | {:exempt, exemption()} | {:fail, [problem(), ...]}

  @typedoc "How many items of one kind are traced, exempt and failing."
  @type tally :: %{
          traced: non_neg_integer(),
          exempt: non_neg_integer(),
          failing: non_neg_integer()
        }

  @typedoc "The counts for modules and for functions."
  @type summary :: %{modules: tally(), functions: tally()}

  @impl Mix.Task
  @spec run([binary()]) :: :ok
  def run(_args) do
    Mix.Task.run("compile")

    fragments =
      case parse_fragments(File.read!(@register)) do
        {:ok, fragments} -> fragments
        {:error, reason} -> Mix.raise("#{@register} is not a valid register: #{inspect(reason)}")
      end

    results = check(lib_modules(), fragments)
    Mix.shell().info(render(results))

    case summarize(results) do
      %{modules: %{failing: 0}, functions: %{failing: 0}} -> :ok
      _ -> Mix.raise("mix cake.trace failed: see the table above")
    end
  end

  @doc """
  Reads the register's rows (`| SPEC-nnnn | status | ...`, one per line) into
  a map of ID to status, ignoring every other line.

  Returns `{:error, {:duplicate_ids, ids}}` when an ID has more than one row,
  and `{:error, {:unknown_status, id, status}}` for a status other than
  current, planned, retired and rejected.
  """
  @doc trace: ["SPEC-3125", "SPEC-3126", "SPEC-3131"]
  @spec parse_fragments(String.t()) ::
          {:ok, fragments()}
          | {:error, {:duplicate_ids, [String.t()]} | {:unknown_status, String.t(), String.t()}}
  def parse_fragments(text) when is_binary(text) do
    rows = Regex.scan(@row, text, capture: :all_but_first)

    with :ok <- unique_ids(rows) do
      Enum.reduce_while(rows, {:ok, %{}}, fn [id, status], {:ok, acc} ->
        case Map.fetch(@statuses, status) do
          {:ok, atom} -> {:cont, {:ok, Map.put(acc, id, atom)}}
          :error -> {:halt, {:error, {:unknown_status, id, status}}}
        end
      end)
    end
  end

  @doc """
  Gives a verdict on each module in `modules` and on each of its public
  functions and macros, against the register `fragments`. The module comes
  first, then its functions in docs order.
  """
  @doc trace: ["SPEC-3127", "SPEC-3128", "SPEC-3135"]
  @spec check([module()], fragments()) :: [{item(), verdict()}]
  def check(modules, fragments) when is_list(modules) and is_map(fragments) do
    Enum.flat_map(modules, &check_module(&1, fragments))
  end

  @doc "Counts the modules and the functions in `results` that are traced, exempt and failing."
  @doc trace: ["SPEC-3146"]
  @spec summarize([{item(), verdict()}]) :: summary()
  def summarize(results) when is_list(results) do
    zero = %{traced: 0, exempt: 0, failing: 0}

    Enum.reduce(results, %{modules: zero, functions: zero}, fn {item, verdict}, acc ->
      kind = if is_atom(item), do: :modules, else: :functions
      update_in(acc, [kind, bucket(verdict)], &(&1 + 1))
    end)
  end

  @doc """
  Renders `results` for the terminal: a Markdown table with one row per
  failure (omitted when nothing fails), then the counts.
  """
  @doc trace: ["SPEC-3147", "SPEC-3148"]
  @spec render([{item(), verdict()}]) :: String.t()
  def render(results) when is_list(results) do
    rows =
      for {item, {:fail, problems}} <- results, problem <- problems do
        "| `#{describe(item)}` | #{describe_problem(problem)} |"
      end

    %{modules: m, functions: f} = summarize(results)
    waiting = Enum.count(results, &match?({_, {:exempt, :needs_spec}}, &1))

    counts = """
    Modules: #{m.traced} traced, #{m.exempt} exempt, #{m.failing} failing
    Functions: #{f.traced} traced, #{f.exempt} exempt, #{f.failing} failing
    Exempt until their spec is written (trace_exempt: :needs_spec): #{waiting}\
    """

    case rows do
      [] -> counts
      rows -> Enum.join(["| Item | Problem |", "|---|---|" | rows], "\n") <> "\n\n" <> counts
    end
  end

  defp unique_ids(rows) do
    case rows |> Enum.frequencies_by(&hd/1) |> Enum.filter(fn {_, n} -> n > 1 end) do
      [] -> :ok
      repeated -> {:error, {:duplicate_ids, repeated |> Enum.map(&elem(&1, 0)) |> Enum.sort()}}
    end
  end

  defp lib_modules do
    case Application.load(:cake) do
      :ok -> :ok
      {:error, {:already_loaded, :cake}} -> :ok
    end

    lib = Path.expand("lib") <> "/"

    for module <- Application.spec(:cake, :modules),
        String.starts_with?(source_path(module), lib),
        do: module
  end

  defp source_path(module) do
    case Code.fetch_docs(module) do
      {:docs_v1, _, _, _, _, %{source_path: path}, _} -> List.to_string(path)
      _ -> ""
    end
  end

  defp check_module(module, fragments) do
    case Code.fetch_docs(module) do
      {:docs_v1, _, _, _, _, meta, entries} ->
        Code.ensure_loaded!(module)
        functions = check_functions(module, meta, entries, fragments)
        [{module, verdict(meta, module_rule(module, functions), fragments)} | functions]

      _ ->
        [{module, {:fail, [:no_docs]}}]
    end
  end

  defp check_functions(module, meta, entries, fragments) do
    lines = read_lines(meta)
    callbacks = framework_callbacks(module)

    for {{kind, name, arity}, _, _, _, fmeta} <- entries, kind in [:function, :macro] do
      rule = function_rule(name, arity, fmeta, lines, callbacks)
      {{module, name, arity}, verdict(fmeta, rule, fragments)}
    end
  end

  defp module_rule(module, functions) do
    derived? =
      function_exported?(module, :__impl__, 1) and
        Enum.all?(functions, &match?({_, {:exempt, :generated}}, &1))

    if derived?, do: :derived_impl
  end

  defp function_rule(name, arity, meta, lines, callbacks) do
    cond do
      not written?(name, meta, lines) -> :generated
      MapSet.member?(callbacks, {name, arity}) -> :framework_callback
      true -> nil
    end
  end

  # An exemption by rule wins; otherwise the item's own `trace_exempt`, if
  # approved. Any IDs the item names are checked either way.
  defp verdict(meta, rule, fragments) do
    {exemption, marked_problems} = exemption(rule, Map.fetch(meta, :trace_exempt))

    problems =
      marked_problems ++
        trace_problems(Map.get(meta, :trace), exemption, marked_problems, fragments)

    cond do
      problems != [] -> {:fail, problems}
      exemption -> {:exempt, exemption}
      true -> :traced
    end
  end

  defp exemption(rule, _marked) when rule != nil, do: {rule, []}
  defp exemption(nil, {:ok, reason}) when reason in @marked, do: {reason, []}
  defp exemption(nil, {:ok, reason}), do: {nil, [{:bad_exemption, reason}]}
  defp exemption(nil, :error), do: {nil, []}

  defp trace_problems(trace, exemption, marked_problems, _fragments) when trace in [nil, []] do
    if exemption || marked_problems != [], do: [], else: [:untraced]
  end

  defp trace_problems(trace, _exemption, _marked, fragments) do
    if is_list(trace) and Enum.all?(trace, &(is_binary(&1) and &1 =~ @id)) do
      Enum.flat_map(trace, &id_problems(&1, fragments))
    else
      [{:bad_trace, trace}]
    end
  end

  defp id_problems(id, fragments) do
    case Map.fetch(fragments, id) do
      {:ok, status} when status in @active -> []
      {:ok, status} -> [{:inactive_id, id, status}]
      :error -> [{:unknown_id, id}]
    end
  end

  defp read_lines(%{source_path: path}) do
    case File.read(List.to_string(path)) do
      {:ok, source} -> source |> String.split("\n") |> List.to_tuple()
      {:error, _} -> {}
    end
  end

  defp read_lines(_meta), do: {}

  # Written in source when one of the function's source locations is a
  # `def`, `defmacro` or `defdelegate` line of its own name. A macro that
  # generates a function locates it at the `use` (or `schema`, `@derive`)
  # line, or marks it `generated: true`.
  defp written?(name, meta, lines) do
    pattern =
      ~r/^\s*(?:def|defmacro|defdelegate)\s+#{Regex.escape(Atom.to_string(name))}(?:[\s(,]|$)/

    meta
    |> Map.get(:source_annos, [])
    |> Enum.any?(fn anno ->
      case anno_line(anno) do
        line when is_integer(line) and line >= 1 and line <= tuple_size(lines) ->
          Regex.match?(pattern, elem(lines, line - 1))

        _ ->
          false
      end
    end)
  end

  defp anno_line({line, _column}), do: line
  defp anno_line(line) when is_integer(line), do: line
  defp anno_line(_generated), do: nil

  defp framework_callbacks(module) do
    behaviours = :attributes |> module.module_info() |> Keyword.get_values(:behaviour)

    for behaviour <- List.flatten(behaviours),
        :application.get_application(behaviour) != {:ok, :cake},
        Code.ensure_loaded?(behaviour),
        function_exported?(behaviour, :behaviour_info, 1),
        callback <- behaviour.behaviour_info(:callbacks),
        into: MapSet.new(),
        do: callback
  end

  defp bucket(:traced), do: :traced
  defp bucket({:exempt, _}), do: :exempt
  defp bucket({:fail, _}), do: :failing

  defp describe({module, name, arity}), do: "#{inspect(module)}.#{name}/#{arity}"
  defp describe(module), do: inspect(module)

  defp describe_problem(:untraced), do: "no trace"
  defp describe_problem(:no_docs), do: "no docs chunk to read"
  defp describe_problem({:unknown_id, id}), do: "unknown ID #{id}"
  defp describe_problem({:inactive_id, id, status}), do: "#{id} is #{status}"

  defp describe_problem({:bad_trace, trace}),
    do: "trace is not a list of SPEC-nnnn IDs: `#{inspect(trace)}`"

  defp describe_problem({:bad_exemption, reason}),
    do: "trace_exempt `#{inspect(reason)}` is not :scaffolding or :needs_spec"
end
