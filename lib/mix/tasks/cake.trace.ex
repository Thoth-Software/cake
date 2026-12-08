defmodule Mix.Tasks.Cake.Trace do
  @shortdoc "Checks that every module and public function in lib/ traces to a spec fragment"

  @moduledoc """
  Checks that every module under `lib/`, and every public function written in
  its source, names the spec fragments it implements, and that every ID it
  names is a current or planned fragment in `docs/spec/fragments.md`:

      mix cake.trace
      mix cake.trace --reanchor

  With `--reanchor`, it first moves the `path:line` of each fragment whose
  quote has moved to exactly one other place in the same file
  (`reanchor/2`), writes the register, and prints the moves and the
  fragments it could not place; then it checks as usual.

  An item names its fragments in its doc metadata, which `Code.fetch_docs/1`
  returns from the compiled module:

      @moduledoc trace: ["SPEC-0033", "SPEC-0034"]
      @doc trace: ["SPEC-0362"]

  Both work beside `@doc false` and `@moduledoc false`. The register's side
  is checked too: each current or planned fragment's quote must still be on
  the lines its `path:line` cites (`check_quotes/2`). The task compiles,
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
  @anchor ~r/\A`([^`]+):(\d+)(?:-(\d+))?`\z/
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

  @typedoc """
  Why a fragment's quote was not found at its source: the row has no
  `` `path:line` `` source, the file does not exist, the file has no such
  line, or the cited lines do not contain the quote.
  """
  @type quote_problem ::
          :no_anchor
          | {:no_source, Path.t()}
          | {:no_line, Path.t(), pos_integer()}
          | {:quote_not_found, Path.t(), pos_integer(), pos_integer()}

  @typedoc """
  Why `reanchor/2` left a fragment as it was: any quote problem, or a quote
  that more than one run of lines holds (the first line of each).
  """
  @type reanchor_problem :: quote_problem() | {:ambiguous, Path.t(), [pos_integer(), ...]}

  @typedoc "What `reanchor/2` did: each move as ID, old and new `path:line`, and the fragments it left."
  @type reanchor_report :: %{
          moved: [{String.t(), String.t(), String.t()}],
          unresolved: [{String.t(), reanchor_problem()}]
        }

  @typedoc "The quote check's result: the failing fragments, and the IDs it could not check (PDF sources)."
  @type quote_report :: %{
          failures: [{String.t(), quote_problem()}],
          unchecked: [String.t()]
        }

  @impl Mix.Task
  @spec run([binary()]) :: :ok
  def run(args) do
    {opts, _rest} = OptionParser.parse!(args, strict: [reanchor: :boolean])
    Mix.Task.run("compile")
    run_check!(@register, File.cwd!(), lib_modules(), opts)
  end

  @doc """
  The body of `mix cake.trace`: checks `modules` against the register at
  `register_path`, and the register's quotes against the sources under
  `root`, prints the report, and returns `:ok`, or raises `Mix.Error` when
  anything fails or the register is invalid.

  With `reanchor: true` in `opts`, it first rewrites the register with
  `reanchor/2` and prints what moved.
  """
  @doc trace: ["SPEC-3173", "SPEC-3174", "SPEC-3176"]
  @spec run_check!(Path.t(), Path.t(), [module()], keyword()) :: :ok
  def run_check!(register_path, root, modules, opts)
      when is_binary(register_path) and is_binary(root) and is_list(modules) and is_list(opts) do
    if Keyword.get(opts, :reanchor, false), do: reanchor_register!(register_path, root)
    text = File.read!(register_path)

    fragments =
      case parse_fragments(text) do
        {:ok, fragments} ->
          fragments

        {:error, reason} ->
          Mix.raise("#{register_path} is not a valid register: #{inspect(reason)}")
      end

    results = check(modules, fragments)
    quotes = check_quotes(text, root)
    Mix.shell().info(render(results) <> "\n\n" <> render_quotes(quotes))

    case {summarize(results), quotes} do
      {%{modules: %{failing: 0}, functions: %{failing: 0}}, %{failures: []}} -> :ok
      _ -> Mix.raise("mix cake.trace failed: see the tables above")
    end
  end

  defp reanchor_register!(register_path, root) do
    {text, report} = reanchor(File.read!(register_path), root)
    File.write!(register_path, text)
    Mix.shell().info(render_reanchor(report) <> "\n")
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

  @doc """
  Checks that each current or planned fragment in the register `text` quotes
  its source: the lines its `` `path:line` `` (or `` `path:first-last` ``)
  cites, read from under `root` and joined with spaces, contain the quote,
  with every run of whitespace on either side read as one space and `\\|`
  in the quote read as `|`.

  Retired and rejected fragments are skipped, because their sources no
  longer say what they quote. A fragment whose source is a PDF is listed as
  unchecked: its line numbers are those of `pdftotext`, which the check does
  not run.
  """
  @doc trace: ["SPEC-3151", "SPEC-3152", "SPEC-3154"]
  @spec check_quotes(String.t(), Path.t()) :: quote_report()
  def check_quotes(text, root) when is_binary(text) and is_binary(root) do
    {failures, unchecked, _cache} =
      text
      |> String.split("\n")
      |> Enum.filter(&active_row?/1)
      |> Enum.reduce({[], [], %{}}, &collect_row(&1, &2, root))

    %{failures: Enum.reverse(failures), unchecked: Enum.reverse(unchecked)}
  end

  @doc """
  Renders a quote report for the terminal: a Markdown table with one row per
  failing fragment (omitted when none fails), then the counts.
  """
  @doc trace: ["SPEC-3161", "SPEC-3162"]
  @spec render_quotes(quote_report()) :: String.t()
  def render_quotes(%{failures: failures, unchecked: unchecked})
      when is_list(failures) and is_list(unchecked) do
    counts =
      "Quotes: #{length(failures)} not found at their source, " <>
        "#{length(unchecked)} not checked (PDF source)"

    case failures do
      [] ->
        counts

      failures ->
        rows =
          for {id, problem} <- failures do
            "| #{id} | `#{quote_location(problem)}` | #{describe_quote_problem(problem)} |"
          end

        Enum.join(["| Fragment | Source | Problem |", "|---|---|---|" | rows], "\n") <>
          "\n\n" <> counts
    end
  end

  @doc """
  Moves the `` `path:line` `` of each current or planned fragment in the
  register `text` whose quote is no longer on its cited lines, when exactly
  one run of the same number of lines in the same file, read from under
  `root`, holds the quote. Only the source cell of the row changes.

  Returns the new register text and a report of the moves and of the
  fragments left as they were: a quote on several runs of lines
  (`{:ambiguous, path, first_lines}`), on none, or in a file that does not
  exist. Those need a person: pick the line, or retire the fragment.
  """
  @doc trace: ["SPEC-3165", "SPEC-3166", "SPEC-3167"]
  @spec reanchor(String.t(), Path.t()) :: {String.t(), reanchor_report()}
  def reanchor(text, root) when is_binary(text) and is_binary(root) do
    {lines, {moved, unresolved, _cache}} =
      text
      |> String.split("\n")
      |> Enum.map_reduce({[], [], %{}}, &reanchor_line(&1, &2, root))

    {Enum.join(lines, "\n"), %{moved: Enum.reverse(moved), unresolved: Enum.reverse(unresolved)}}
  end

  @doc """
  Renders a reanchor report for the terminal: the moves, then the fragments
  left for a person with what to do about each, then the counts.
  """
  @doc trace: ["SPEC-3171"]
  @spec render_reanchor(reanchor_report()) :: String.t()
  def render_reanchor(%{moved: moved, unresolved: unresolved})
      when is_list(moved) and is_list(unresolved) do
    moves =
      for {id, from, to} <- moved, do: "| #{id} | `#{from}` → `#{to}` |"

    left =
      for {id, problem} <- unresolved do
        "| #{id} | `#{reanchor_location(problem)}` | #{describe_reanchor_problem(problem)} |"
      end

    [
      table(["| Fragment | Moved |", "|---|---|"], moves),
      table(["| Fragment | Source | Problem |", "|---|---|---|"], left),
      "Reanchored: #{length(moved)} moved, #{length(unresolved)} left for you"
    ]
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n\n")
  end

  defp table(_header, []), do: ""
  defp table(header, rows), do: Enum.join(header ++ rows, "\n")

  defp reanchor_line(line, acc, root) do
    if active_row?(line), do: reanchor_row(line, acc, root), else: {line, acc}
  end

  defp reanchor_row(line, {moved, unresolved, cache}, root) do
    {id, new_line, result, cache} = place(line, root, cache)
    {new_line, record(result, id, {moved, unresolved, cache})}
  end

  # Where a row's anchor should point: kept, moved, or left for a person.
  defp place(line, root, cache) do
    {id, outcome, checked} = check_row(line, root, cache)

    case outcome do
      {:fail, problem} when elem(problem, 0) in [:quote_not_found, :no_line] ->
        relocate(id, line, problem, root, checked)

      {:fail, problem} ->
        {id, line, {:left, problem}, checked}

      _ok_or_unchecked ->
        {id, line, :kept, checked}
    end
  end

  defp record(:kept, _id, acc), do: acc

  defp record({:moved, from, to}, id, {moved, left, cache}),
    do: {[{id, from, to} | moved], left, cache}

  defp record({:left, problem}, id, {moved, left, cache}),
    do: {moved, [{id, problem} | left], cache}

  defp relocate(id, line, problem, root, cache) do
    {_id, anchor} = parse_row(line)
    {source, cache} = read_source(Path.join(root, anchor.path), cache)

    case quote_starts(source, anchor) do
      [start] ->
        {from, to} = moved_locations(anchor, start)
        new_line = String.replace(line, "`#{from}`", "`#{to}`", global: false)
        {id, new_line, {:moved, from, to}, cache}

      [] ->
        {id, line, {:left, problem}, cache}

      starts ->
        {id, line, {:left, {:ambiguous, anchor.path, starts}}, cache}
    end
  end

  # The first line of each run of lines, as long as the cited one, that holds the quote.
  defp quote_starts(source, %{first: first, last: last, quote: quote}) do
    span = last - first

    for start <- 1..(tuple_size(source) - span)//1,
        holds_quote?(source, start, start + span, quote),
        do: start
  end

  defp moved_locations(%{path: path, first: first, last: last}, start),
    do: {location(path, first, last), location(path, start, start + last - first)}

  defp location(path, line, line), do: "#{path}:#{line}"
  defp location(path, first, last), do: "#{path}:#{first}-#{last}"

  defp reanchor_location({:ambiguous, path, _starts}), do: path
  defp reanchor_location(problem), do: quote_location(problem)

  defp describe_reanchor_problem({:ambiguous, _path, starts}),
    do: "quote on lines #{Enum.join(starts, ", ")}: pick one by hand"

  defp describe_reanchor_problem({:quote_not_found, _, _, _}),
    do: "quote not found: retire the fragment or fix its quote"

  defp describe_reanchor_problem({:no_line, _, line}),
    do:
      "the file has no line #{line}, and no other line holds the quote: retire the fragment or fix its quote"

  defp describe_reanchor_problem({:no_source, _}),
    do: "no such file: fix the path or retire the fragment"

  defp describe_reanchor_problem(:no_anchor), do: "no `path:line` source: add one"

  defp collect_row(line, {failures, unchecked, cache}, root) do
    {id, outcome, cache} = check_row(line, root, cache)

    case outcome do
      :ok -> {failures, unchecked, cache}
      :unchecked -> {failures, [id | unchecked], cache}
      {:fail, problem} -> {[{id, problem} | failures], unchecked, cache}
    end
  end

  defp active_row?(line) do
    case Regex.run(@row, line, capture: :all_but_first) do
      [_id, status] -> status in ["current", "planned"]
      nil -> false
    end
  end

  defp check_row(line, root, cache) do
    case parse_row(line) do
      {id, nil} ->
        {id, {:fail, :no_anchor}, cache}

      {id, anchor} ->
        if String.ends_with?(anchor.path, ".pdf") do
          {id, :unchecked, cache}
        else
          {source, cache} = read_source(Path.join(root, anchor.path), cache)
          {id, quote_outcome(source, anchor), cache}
        end
    end
  end

  # The row's ID and its anchor: the cited path and lines, and the quote.
  defp parse_row(line) do
    [_, id, _status, _kind, _flags, source, quote | _] = Regex.split(~r/(?<!\\)\|/, line)

    case Regex.run(@anchor, String.trim(source), capture: :all_but_first) do
      nil ->
        {String.trim(id), nil}

      [path, first | last] ->
        first = String.to_integer(first)
        last = if last in [[], [""]], do: first, else: String.to_integer(hd(last))
        {String.trim(id), %{path: path, first: first, last: last, quote: unescape(quote)}}
    end
  end

  defp read_source(full, cache) do
    case Map.fetch(cache, full) do
      {:ok, source} ->
        {source, cache}

      :error ->
        source =
          case File.read(full) do
            {:ok, text} -> text |> String.split("\n") |> List.to_tuple()
            {:error, _} -> nil
          end

        {source, Map.put(cache, full, source)}
    end
  end

  defp quote_outcome(nil, %{path: path}), do: {:fail, {:no_source, path}}

  defp quote_outcome(lines, %{path: path, last: last}) when last > tuple_size(lines),
    do: {:fail, {:no_line, path, last}}

  defp quote_outcome(lines, %{path: path, first: first, last: last, quote: quote}) do
    if holds_quote?(lines, first, last, quote),
      do: :ok,
      else: {:fail, {:quote_not_found, path, first, last}}
  end

  defp holds_quote?(lines, first, last, quote) do
    cited = Enum.map_join(first..last//1, " ", &elem(lines, &1 - 1))
    String.contains?(squeeze(cited), squeeze(quote))
  end

  defp unescape(cell), do: cell |> String.trim() |> String.replace("\\|", "|")

  defp squeeze(text), do: text |> String.split() |> Enum.join(" ")

  defp quote_location(:no_anchor), do: "-"
  defp quote_location({:no_source, path}), do: path
  defp quote_location({:no_line, path, line}), do: "#{path}:#{line}"
  defp quote_location({:quote_not_found, path, first, last}), do: location(path, first, last)

  defp describe_quote_problem(:no_anchor), do: "no `path:line` source"
  defp describe_quote_problem({:no_source, _}), do: "no such file"
  defp describe_quote_problem({:no_line, _, line}), do: "the file has no line #{line}"
  defp describe_quote_problem({:quote_not_found, _, _, _}), do: "quote not found"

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
