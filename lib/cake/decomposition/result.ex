defmodule Cake.Decomposition.Result do
  @moduledoc """
  The outcome of decomposing a question.

  `sub_questions` is a dependency DAG: each entry pairs a sub-question with
  the positional indices of the sub-questions whose answers it depends on.
  A flat decomposition is the degenerate case where every entry has
  `depends_on: []`.

  `strategy` records how the question was handled:

    - `:none` — atomic; `sub_questions` is empty.
    - `:flat` — decomposed into independent sub-questions (no entry has
      dependencies).
    - `:sequential` — at least one sub-question depends on another's
      answer; resolution must follow a topological order (the tier-3
      least-to-most loop, #230).
    - `:self_ask` — the model discovers its own follow-up questions at
      resolution time (the tier-4 self-ask interleaving loop, #231), so
      `sub_questions` and `question_index` are empty. `new/2` never
      derives this strategy — it only appears on a `Result` a strategy
      module constructs with it explicitly.
    - `:ircot` — the model interleaves retrieval with chain-of-thought
      reasoning, emitting a retrieval query per reasoning step at
      resolution time (the tier-5 IRCoT loop, #232), so `sub_questions`
      and `question_index` are empty. Like `:self_ask`, `new/2` never
      derives it — it only appears on a `Result` a strategy module
      constructs with it explicitly.

  `question_index` maps each sub-question's positional index to its entry,
  so a downstream `Cake.Search.Provenance` can reference a sub-question by
  index rather than by re-scanning the list. For an atomic result it is
  empty.

  `new/2` validates the dependency graph: every `depends_on` index must
  name another entry, and the graph must be acyclic. Invalid graphs raise
  `ArgumentError` — a decomposition that cannot be resolved is a
  programming (or upstream parsing) error, not a runtime condition to
  limp past.
  """
  @moduledoc trace: ["SPEC-0164", "SPEC-0173", "SPEC-0181"]

  @typedoc """
  How a question was decomposed: `:none` (atomic), `:flat`, `:sequential`,
  `:self_ask` or `:ircot`; the moduledoc describes each.
  """
  @type strategy :: :none | :flat | :sequential | :self_ask | :ircot

  @typedoc """
  One node of the sub-question DAG: the sub-question's text and the
  positional indices of the entries whose answers it depends on.
  """
  @type entry :: %{question: String.t(), depends_on: [non_neg_integer()]}

  @typedoc "A decomposition outcome. Build it with `new/2`, which validates the sub-question DAG."
  @type t :: %__MODULE__{
          original_question: String.t(),
          strategy: strategy(),
          sub_questions: [entry()],
          question_index: %{non_neg_integer() => entry()}
        }

  @enforce_keys [:original_question]
  defstruct [
    :original_question,
    strategy: :none,
    sub_questions: [],
    question_index: %{}
  ]

  @doc """
  Build a `Result` from a question and its sub-questions.

  Sub-questions may be given as plain strings — each normalizes to a
  dependency-free `t:entry/0` — or as entry maps, mixed freely. With no
  sub-questions the result is atomic (`strategy: :none`). With
  dependency-free entries it is `strategy: :flat`; if any entry carries a
  dependency it is `strategy: :sequential`.

  Raises `ArgumentError` if any entry is malformed, any `depends_on` index
  is not the index of another entry, or the dependency graph contains a
  cycle.
  """
  @doc trace: ["SPEC-0181", "SPEC-0516", "SPEC-0517"]
  @spec new(String.t(), [String.t() | entry()]) :: t()
  def new(original_question, sub_questions \\ [])

  def new(original_question, []) when is_binary(original_question) do
    %__MODULE__{original_question: original_question, strategy: :none}
  end

  def new(original_question, sub_questions)
      when is_binary(original_question) and is_list(sub_questions) do
    entries = Enum.map(sub_questions, &normalize_entry/1)
    validate_dependencies!(entries)

    %__MODULE__{
      original_question: original_question,
      strategy: derive_strategy(entries),
      sub_questions: entries,
      question_index: build_index(entries)
    }
  end

  defp normalize_entry(question) when is_binary(question) do
    %{question: question, depends_on: []}
  end

  defp normalize_entry(%{question: question, depends_on: depends_on})
       when is_binary(question) and is_list(depends_on) do
    %{question: question, depends_on: depends_on}
  end

  defp normalize_entry(other) do
    raise ArgumentError,
          "sub-question must be a string or a %{question: String.t(), depends_on: [index]} " <>
            "map, got: #{inspect(other)}"
  end

  @doc """
  Resolution order for the sub-question DAG: every entry appears exactly
  once, each after all of its dependencies, and at every step the
  smallest ready index resolves next — including indices a just-resolved
  entry unlocked — so a flat decomposition resolves in positional order.
  An atomic result yields `[]`.

  Total for any `Result` built by `new/2`, which rejects cyclic graphs;
  raises `ArgumentError` on a hand-rolled struct whose graph cycles.
  """
  @doc trace: ["SPEC-0181", "SPEC-0517", "SPEC-1118"]
  @spec topological_order(t()) :: [{non_neg_integer(), entry()}]
  def topological_order(%__MODULE__{question_index: question_index}) do
    question_index
    |> Map.new(fn {index, %{depends_on: deps}} -> {index, MapSet.new(deps)} end)
    |> peel_in_order([])
    |> Enum.map(fn index -> {index, Map.fetch!(question_index, index)} end)
  end

  # One entry per iteration, not a batch: resolving an entry can unlock a
  # lower index, and the ascending tie-break must consider it before any
  # higher index that was already ready.
  defp peel_in_order(deps_by_index, order) when map_size(deps_by_index) == 0 do
    Enum.reverse(order)
  end

  defp peel_in_order(deps_by_index, order) do
    ready =
      deps_by_index
      |> Enum.filter(fn {_index, deps} -> MapSet.size(deps) == 0 end)
      |> Enum.map(fn {index, _deps} -> index end)

    if ready == [] do
      raise ArgumentError, "sub-question dependencies form a cycle"
    end

    next = Enum.min(ready)

    deps_by_index
    |> Map.delete(next)
    |> Map.new(fn {index, deps} -> {index, MapSet.delete(deps, next)} end)
    |> peel_in_order([next | order])
  end

  defp derive_strategy(entries) do
    if Enum.all?(entries, &(&1.depends_on == [])), do: :flat, else: :sequential
  end

  defp validate_dependencies!(entries) do
    count = length(entries)

    entries
    |> Enum.with_index()
    |> Enum.each(fn {%{depends_on: deps}, index} ->
      Enum.each(deps, fn dep ->
        if not is_integer(dep) or dep < 0 or dep >= count or dep == index do
          raise ArgumentError,
                "sub-question #{index} has invalid dependency #{inspect(dep)} " <>
                  "(expected the index of another of the #{count} entries)"
        end
      end)
    end)

    if not acyclic?(entries) do
      raise ArgumentError, "sub-question dependencies form a cycle"
    end
  end

  # Kahn-style: repeatedly peel entries whose dependencies are all
  # resolved; a non-empty residue that can't be peeled is a cycle.
  defp acyclic?(entries) do
    entries
    |> Enum.with_index()
    |> Map.new(fn {%{depends_on: deps}, index} -> {index, MapSet.new(deps)} end)
    |> peel_resolvable()
  end

  defp peel_resolvable(deps_by_index) when map_size(deps_by_index) == 0, do: true

  defp peel_resolvable(deps_by_index) do
    {ready, blocked} =
      Enum.split_with(deps_by_index, fn {_index, deps} -> MapSet.size(deps) == 0 end)

    case ready do
      [] ->
        false

      _ ->
        ready_set = MapSet.new(ready, fn {index, _deps} -> index end)

        blocked
        |> Map.new(fn {index, deps} -> {index, MapSet.difference(deps, ready_set)} end)
        |> peel_resolvable()
    end
  end

  defp build_index(entries) do
    entries
    |> Enum.with_index()
    |> Map.new(fn {entry, index} -> {index, entry} end)
  end
end
