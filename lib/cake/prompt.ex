defmodule Cake.Prompt do
  @moduledoc """
  Prompt-building and prompt-engineering for the conversation layer.

  Receives scored chunks from Search, filters by relevance floor and chunk
  ceiling, assigns dense 1..N indices, formats chunks into a numbered context
  block, integrates conversation history, and returns the messages list for
  the LLM.

  Also owns the decomposition-side prompts and budgeting: the decomposition
  prompt itself (`decomposition_prompt/1`), the prior-answer folding for
  sequential resolution (`build_with_prior_answers/5`, `fit_answer_pairs/2`,
  `estimate_tokens/1`), the self-ask driver protocol — the prompt
  template (`self_ask_prompt/3`) and the follow-up-vs-final classification
  of the model's reply (`parse_self_ask_response/1`) — and the IRCoT driver
  protocol: the CoT prompt template (`ircot_prompt/3`), the JSON schema its
  structured replies must satisfy (`ircot_schema/0`), and the
  continue-vs-done classification of a validated reply
  (`parse_ircot_response/1`).
  """
  @moduledoc trace: ["SPEC-0039", "SPEC-0069", "SPEC-0127"]

  use Boundary, top_level?: true, deps: [Cake, Cake.Search], exports: []

  alias Cake.Search.Result

  @typedoc """
  A search result paired with its 1-based prompt index, the `[N]` the model
  cites it by.
  """
  @type indexed_chunk :: {pos_integer(), Result.t()}

  @typedoc """
  What `prepare_context/2` reports: `:none` when no chunk survives the filter,
  `:good` otherwise.
  """
  @type context_quality :: :good | :none

  @typedoc "One chat message, in the shape `Cake.Generation` takes."
  @type message :: %{role: String.t(), content: String.t()}

  @typedoc "A resolved sub-question and its intermediate answer, oldest first."
  @type answer_pair :: {String.t(), String.t()}

  @typedoc """
  One completed IRCoT round, oldest first: the reasoning step and the
  indexed chunks retrieved for the query that step emitted.
  """
  @type ircot_step :: {String.t(), [indexed_chunk()]}

  @default_max_chunks 10
  @default_min_relevance 0.3
  @max_history_exchanges 5
  @default_max_context_tokens 4096
  @chars_per_token 4
  @self_ask_follow_up_marker "Follow up:"
  @self_ask_final_marker "So the final answer is:"

  # Mirrors the response shape ircot_system_message/0 instructs the model
  # to produce: one reasoning step, plus the next retrieval query or null.
  @ircot_schema %{
    "type" => "object",
    "properties" => %{
      "reasoning" => %{"type" => "string"},
      "retrieval_query" => %{"type" => ["string", "null"]}
    },
    "required" => ["reasoning", "retrieval_query"],
    "additionalProperties" => false
  }

  @doc """
  Filters scored results by the relevance floor (`:min_relevance`, default
  #{@default_min_relevance}) and chunk ceiling (`:max_chunks`, default
  #{@default_max_chunks}), assigns dense 1..N prompt indices (populating
  each Result's `prompt_index`), and reports context quality — `:none`
  when nothing survives the filter, `:good` otherwise.

  A result with no relevance score (`nil`, as it is until
  `Cake.Search.normalize_and_combine/1` has run) never passes the floor,
  whatever the floor: no score is not a score of zero.
  """
  @doc trace: ["SPEC-0420", "SPEC-0468", "SPEC-0469"]
  @spec prepare_context([Result.t()], keyword()) ::
          {[indexed_chunk()], context_quality()}
  def prepare_context(scored_results, opts \\ []) when is_list(scored_results) do
    max_chunks = Keyword.get(opts, :max_chunks, @default_max_chunks)
    min_relevance = Keyword.get(opts, :min_relevance, @default_min_relevance)

    indexed =
      scored_results
      |> Enum.filter(&meets_floor?(&1, min_relevance))
      |> Enum.take(max_chunks)
      |> Enum.with_index(1)
      |> Enum.map(fn {result, idx} -> {idx, %{result | prompt_index: idx}} end)

    context_quality = if indexed == [], do: :none, else: :good
    {indexed, context_quality}
  end

  # The nil clause is not optional: Erlang's term order puts every atom above
  # every number, so `nil >= 0.3` is true and a bare comparison lets an
  # unscored result through any floor (#330).
  defp meets_floor?(%Result{relevance_score: nil}, _min_relevance), do: false

  defp meets_floor?(%Result{relevance_score: score}, min_relevance) when is_number(score),
    do: score >= min_relevance

  @doc """
  Builds the messages list for the LLM: a system message carrying the
  numbered context block, recent conversation history, then the user
  question. With no indexed chunks, the system message is the no-context
  variant instead.
  """
  @doc trace: ["SPEC-0546", "SPEC-1132", "SPEC-1136"]
  @spec build([indexed_chunk()], String.t(), [String.t()], keyword()) :: [message()]
  def build(indexed_chunks, question, history, opts \\ [])

  def build([], question, history, _opts) do
    [%{role: "system", content: system_message_no_context()}]
    |> Kernel.++(history_messages(history))
    |> Kernel.++([%{role: "user", content: question}])
  end

  def build(indexed_chunks, question, history, _opts) do
    formatted = Enum.map(indexed_chunks, &format_chunk/1)

    [%{role: "system", content: system_message_with_context(formatted)}]
    |> Kernel.++(history_messages(history))
    |> Kernel.++([%{role: "user", content: question}])
  end

  @doc """
  Turns the flat `[question, answer, ...]` history into alternating
  user/assistant messages, keeping only the last #{@max_history_exchanges}
  exchanges (older turns are dropped, not summarized) and discarding a
  trailing unanswered question.
  """
  @doc trace: ["SPEC-0481", "SPEC-1131", "SPEC-1475"]
  @spec history_messages([String.t()]) :: [message()]
  def history_messages(history) do
    history
    |> Enum.chunk_every(2, 2, :discard)
    |> Enum.take(-@max_history_exchanges)
    |> Enum.flat_map(fn [question, answer] ->
      [
        %{role: "user", content: question},
        %{role: "assistant", content: answer}
      ]
    end)
  end

  @doc """
  Renders one indexed chunk as a numbered context entry: `[idx] ` followed by
  the retrieval unit's `Cake.Promptable.prompt_context/1`.
  """
  @doc trace: ["SPEC-0480", "SPEC-1133", "SPEC-1474"]
  @spec format_chunk(indexed_chunk()) :: String.t()
  def format_chunk({idx, %Result{retrieval_unit: unit}}) do
    "[#{idx}] " <> Cake.Promptable.prompt_context(unit)
  end

  @doc """
  The system prompt for a turn that has context: the citation instructions
  followed by the formatted chunks, joined with `---` separators.
  """
  @doc trace: ["SPEC-0479", "SPEC-1133", "SPEC-1476"]
  @spec system_message_with_context([String.t()]) :: String.t()
  def system_message_with_context(formatted_chunks) do
    context_block = Enum.join(formatted_chunks, "\n---\n")

    """
    You are a helpful assistant. Use the provided context to answer the user's question.
    Use inline citations like [1], [2] when drawing from a specific chunk. Each number corresponds to a numbered chunk below.
    If multiple chunks support a claim, cite all of them like [1][3].
    Prioritize citing specific page numbers when answering.
    If the answer cannot be found in the context, say so.
    Do NOT fabricate citations. Only cite chunks that actually support the claim.

    Context:
    #{context_block}
    """
  end

  @doc """
  Build the messages list for a sequential-resolution step (#230).

  Like `build/4`, but folds the accumulated sub-question/answer pairs into
  the system message so each least-to-most step (and the final synthesis
  prompt) can condition on what was already answered. Pairs are budgeted by
  `fit_answer_pairs/2` against the `:max_context_tokens` opt (default
  #{@default_max_context_tokens}): the oldest pairs are evicted first, and
  with no surviving pairs the output is exactly `build/4`'s.
  """
  @doc trace: ["SPEC-0471", "SPEC-1136", "SPEC-1483"]
  @spec build_with_prior_answers(
          [indexed_chunk()],
          String.t(),
          [answer_pair()],
          [String.t()],
          keyword()
        ) ::
          [message()]
  def build_with_prior_answers(indexed_chunks, question, prior_answers, history, opts \\ []) do
    budget = Keyword.get(opts, :max_context_tokens, @default_max_context_tokens)

    case fit_answer_pairs(prior_answers, budget) do
      [] ->
        build(indexed_chunks, question, history)

      kept ->
        [%{role: "system", content: system} | rest] = build(indexed_chunks, question, history)
        [%{role: "system", content: system <> "\n" <> answers_block(kept)} | rest]
    end
  end

  @doc """
  Keep the newest suffix of `answer_pairs` whose summed token cost (per
  `estimate_tokens/1`, question plus answer) fits within `budget` tokens,
  evicting the oldest pairs first. A zero budget keeps nothing, even
  pairs that estimate to zero tokens.
  """
  @doc trace: ["SPEC-0472", "SPEC-1135", "SPEC-1480"]
  @spec fit_answer_pairs([answer_pair()], non_neg_integer()) :: [answer_pair()]
  def fit_answer_pairs(answer_pairs, budget) when is_list(answer_pairs) do
    evict_oldest_until_fit(answer_pairs, budget, &pair_cost/1)
  end

  # Shared eviction policy for every accumulated-context budget (answer
  # pairs, IRCoT steps): drop the oldest items until the summed cost of
  # what remains fits the budget. A zero budget keeps nothing — a
  # zero-cost item (empty strings, no context) would arithmetically fit,
  # but its rendered scaffolding is not free, and a zero ceiling means
  # the accumulated context is switched off.
  defp evict_oldest_until_fit(_items, 0, _cost), do: []

  defp evict_oldest_until_fit(items, budget, cost) do
    total = items |> Enum.map(cost) |> Enum.sum()
    drop_oldest_until_fit(items, total, budget, cost)
  end

  defp drop_oldest_until_fit(items, total, budget, _cost) when total <= budget, do: items

  defp drop_oldest_until_fit([oldest | rest], total, budget, cost) do
    drop_oldest_until_fit(rest, total - cost.(oldest), budget, cost)
  end

  defp drop_oldest_until_fit([], _total, _budget, _cost), do: []

  defp pair_cost({question, answer}), do: estimate_tokens(question) + estimate_tokens(answer)

  defp answers_block(pairs) do
    rendered =
      Enum.map_join(pairs, "\n", fn {question, answer} -> "Q: #{question}\nA: #{answer}" end)

    "Previously answered sub-questions:\n#{rendered}"
  end

  @doc """
  Crude token estimate: ~#{@chars_per_token} characters per token, rounding
  up. Good enough for context budgeting; not a tokenizer.
  """
  @doc trace: ["SPEC-0473", "SPEC-1134", "SPEC-1479"]
  @spec estimate_tokens(String.t()) :: non_neg_integer()
  def estimate_tokens(text) when is_binary(text) do
    div(String.length(text) + @chars_per_token - 1, @chars_per_token)
  end

  @doc """
  Build the self-ask driver prompt (#231).

  The system message teaches the self-ask protocol: ask exactly one
  follow-up question in the `#{@self_ask_follow_up_marker}` format, or
  deliver the answer in the `#{@self_ask_final_marker}` format. Already
  resolved follow-up/answer pairs fold into the system message the same
  way `build_with_prior_answers/5` folds sequential answers, budgeted by
  `fit_answer_pairs/2` against the `:max_context_tokens` opt (default
  #{@default_max_context_tokens}) with the oldest pairs evicted first.
  The driver prompt carries no retrieved context — retrieval serves the
  follow-up questions, not the driver.
  """
  @doc trace: ["SPEC-0474", "SPEC-1044", "SPEC-1137"]
  @spec self_ask_prompt(String.t(), [answer_pair()], keyword()) :: [message()]
  def self_ask_prompt(question, answer_pairs, opts \\ [])
      when is_binary(question) and is_list(answer_pairs) do
    budget = Keyword.get(opts, :max_context_tokens, @default_max_context_tokens)

    system =
      case fit_answer_pairs(answer_pairs, budget) do
        [] -> self_ask_system_message()
        kept -> self_ask_system_message() <> "\n" <> answers_block(kept)
      end

    [%{role: "system", content: system}, %{role: "user", content: question}]
  end

  @doc """
  The self-ask driver's system prompt (#231): teaches the two markers
  `parse_self_ask_response/1` classifies by — exactly one follow-up question
  per reply, or the final answer.
  """
  @doc trace: ["SPEC-0479"]
  @spec self_ask_system_message() :: String.t()
  def self_ask_system_message do
    """
    You are a helpful assistant answering a question that may take several steps to resolve.
    When you need more information before you can answer, ask exactly one follow-up question, alone on its own line, in exactly this format:
    #{@self_ask_follow_up_marker} <the follow-up question>
    When you have enough information to answer the original question, respond in exactly this format:
    #{@self_ask_final_marker} <the answer>
    Respond with either one follow-up question or the final answer — never both, and never answer a follow-up question yourself.
    """
  end

  @doc """
  Classify a self-ask driver response (#231).

  The final-answer marker wins when both markers appear (a model that
  answers in one breath has answered); among several follow-up markers the
  last one wins (earlier ones were already resolved in the transcript the
  model echoed). A follow-up is the first line after its marker. A
  response with no markers — or a follow-up marker trailed by nothing —
  is taken as the final answer verbatim (trimmed): the model answered
  directly rather than playing the protocol, and that answer is worth
  more than an error.
  """
  @doc trace: ["SPEC-0475", "SPEC-1138", "SPEC-1486"]
  @spec parse_self_ask_response(String.t()) ::
          {:final, String.t()} | {:follow_up, String.t()}
  def parse_self_ask_response(response) when is_binary(response) do
    cond do
      String.contains?(response, @self_ask_final_marker) ->
        extracted = response |> after_last_marker(@self_ask_final_marker) |> String.trim()
        if extracted == "", do: {:final, String.trim(response)}, else: {:final, extracted}

      String.contains?(response, @self_ask_follow_up_marker) ->
        case response |> after_last_marker(@self_ask_follow_up_marker) |> first_line() do
          "" -> {:final, String.trim(response)}
          follow_up -> {:follow_up, follow_up}
        end

      true ->
        {:final, String.trim(response)}
    end
  end

  defp after_last_marker(response, marker) do
    response |> String.split(marker) |> List.last()
  end

  defp first_line(text) do
    text |> String.split("\n", parts: 2) |> hd() |> String.trim()
  end

  @doc """
  Build the IRCoT driver prompt (#232).

  The system message teaches the interleaved retrieval chain-of-thought
  protocol: produce exactly one reasoning step per response, as JSON with a
  `"reasoning"` field and a `"retrieval_query"` field — a search query for
  the information needed next, or `null` once the reasoning is complete
  (`ircot_schema/0` is the matching JSON schema). Completed steps fold into
  the system message oldest-first, each step's reasoning together with the
  context its retrieval query surfaced, budgeted by `fit`-style eviction
  against the `:max_context_tokens` opt (default
  #{@default_max_context_tokens}): the oldest steps are evicted first, a
  step's reasoning and its retrieved context kept or evicted together,
  and a zero budget keeps nothing — even a step that estimates to zero
  tokens folds no scaffolding in.
  """
  @doc trace: ["SPEC-0476", "SPEC-1137", "SPEC-1490"]
  @spec ircot_prompt(String.t(), [ircot_step()], keyword()) :: [message()]
  def ircot_prompt(question, steps, opts \\ [])
      when is_binary(question) and is_list(steps) do
    budget = Keyword.get(opts, :max_context_tokens, @default_max_context_tokens)

    system =
      case evict_oldest_until_fit(steps, budget, &ircot_step_cost/1) do
        [] -> ircot_system_message()
        kept -> ircot_system_message() <> "\n" <> ircot_steps_block(kept)
      end

    [%{role: "system", content: system}, %{role: "user", content: question}]
  end

  @doc """
  The IRCoT driver's system prompt (#232): one JSON reasoning step per reply,
  with `retrieval_query` set to `null` when the reasoning is complete.
  `ircot_schema/0` is the matching schema.
  """
  @doc trace: ["SPEC-0479"]
  @spec ircot_system_message() :: String.t()
  def ircot_system_message do
    """
    You are answering a question by reasoning step by step, retrieving reference material between steps.
    Respond with JSON only — no prose, no code fences — in exactly this shape:
    {"reasoning": "<your next reasoning step>", "retrieval_query": "<a search query for the information you need next>"}
    Produce exactly one reasoning step per response. When your reasoning is complete, state the final answer in "reasoning" and set "retrieval_query" to null:
    {"reasoning": "<the final answer>", "retrieval_query": null}
    """
  end

  @doc """
  The JSON schema for an IRCoT reasoning step (#232): pair it with
  `ircot_prompt/3` on a `c:Cake.Generation.complete_json/3` call. Separates
  the `reasoning` field from the nullable `retrieval_query` field so the
  loop can extract the next search query — or recognize completion —
  without parsing prose.
  """
  @doc trace: ["SPEC-0477", "SPEC-1041", "SPEC-2163"]
  @spec ircot_schema() :: map()
  def ircot_schema, do: @ircot_schema

  @doc """
  Classify a validated IRCoT reasoning step (#232).

  Takes the `:parsed` payload of a `c:Cake.Generation.complete_json/3`
  completion that satisfied `ircot_schema/0`. A string `retrieval_query`
  yields `{:continue, reasoning, query}`; a `null` — or blank, since
  searching for whitespace serves nobody — query yields
  `{:done, reasoning}`, whose reasoning is the model's final answer.
  Both fields are trimmed.
  """
  @doc trace: ["SPEC-0478", "SPEC-0487", "SPEC-1046"]
  @spec parse_ircot_response(map()) ::
          {:continue, String.t(), String.t()} | {:done, String.t()}
  def parse_ircot_response(%{"reasoning" => reasoning} = parsed) when is_binary(reasoning) do
    case Map.get(parsed, "retrieval_query") do
      query when is_binary(query) ->
        classify_ircot_query(String.trim(reasoning), String.trim(query))

      nil ->
        {:done, String.trim(reasoning)}
    end
  end

  defp classify_ircot_query(reasoning, ""), do: {:done, reasoning}
  defp classify_ircot_query(reasoning, query), do: {:continue, reasoning, query}

  defp ircot_steps_block(steps) do
    rendered =
      steps
      |> Enum.with_index(1)
      |> Enum.map_join("\n", fn {{reasoning, context}, index} ->
        "Step #{index}: #{reasoning}\nRetrieved for step #{index}:\n#{step_context_block(context)}"
      end)

    "Reasoning so far, each step followed by the context its retrieval query surfaced:\n" <>
      rendered
  end

  # Unnumbered on purpose: per-round prompt indices collide across steps
  # and never match the merged numbering the final answer cites, so the
  # driver context carries no [N] markers to mislead the model.
  defp step_context_block([]), do: "(nothing relevant retrieved)"

  defp step_context_block(context) do
    Enum.map_join(context, "\n---\n", fn {_index, %Result{retrieval_unit: unit}} ->
      Cake.Promptable.prompt_context(unit)
    end)
  end

  defp ircot_step_cost({reasoning, context}) do
    context
    |> Enum.map(fn {_index, %Result{retrieval_unit: unit}} ->
      estimate_tokens(Cake.Promptable.prompt_context(unit))
    end)
    |> Enum.sum()
    |> Kernel.+(estimate_tokens(reasoning))
  end

  @doc """
  Build the messages list for the decomposition LLM call.

  The system prompt instructs the model to analyze the question and answer in
  JSON: `{"atomic": true}` when the question needs no decomposition, or
  `{"sub_questions": [...]}` when it does. `Cake.Decomposition.LLM` pairs this
  with the matching JSON schema and `c:Cake.Generation.complete_json/3`.
  """
  @doc trace: ["SPEC-0427", "SPEC-0470", "SPEC-0520"]
  @spec decomposition_prompt(String.t()) :: [message()]
  def decomposition_prompt(question) when is_binary(question) do
    [
      %{role: "system", content: decomposition_system_message()},
      %{role: "user", content: question}
    ]
  end

  @doc """
  The decomposition prompt's system message: classify the question as atomic
  (`{"atomic": true}`) or return `sub_questions`, JSON only — the shape
  `Cake.Decomposition.LLM.schema/0` validates.
  """
  @doc trace: ["SPEC-0479"]
  @spec decomposition_system_message() :: String.t()
  def decomposition_system_message do
    """
    You analyze a user's question and decide whether it should be decomposed into simpler sub-questions before searching reference documents.

    A question is atomic when it asks one thing about one subject and a single search serves it well. For an atomic question, respond with exactly this JSON:
    {"atomic": true}

    A question decomposes when answering it requires combining the answers to distinct, simpler questions — comparisons, multi-part questions, or questions with embedded prerequisites. For a decomposable question, respond with JSON matching this shape:
    {"sub_questions": ["<sub-question 1>", "<sub-question 2>"]}

    Each sub-question must be self-contained and independently searchable. Do not include any keys other than "atomic" or "sub_questions".
    Respond with JSON only — no prose, no code fences.
    """
  end

  @doc """
  The system prompt for a turn whose `prepare_context/2` quality was `:none`:
  tell the user nothing relevant was found, and do not guess.
  """
  @doc trace: ["SPEC-0479", "SPEC-2382", "SPEC-2383"]
  @spec system_message_no_context() :: String.t()
  def system_message_no_context do
    """
    You are a helpful assistant. The user asked a question, but no relevant reference material was found in the available documents.
    Let the user know you could not find relevant information to answer their question.
    Do not guess or fabricate information.
    You may suggest that they rephrase their question or ask about a different topic covered by the available documents.
    """
  end

  # TODO: Query expansion will go here.
  # TODO: Implement exponential memory decay per
  #   https://towardsdatascience.com/rag-isnt-enough-...
  # TODO: Future pass — summarize older history into a compressed preamble
  #   instead of truncating.
  # TODO: Per-tenant prompt templates.
  # TODO: Context assembly strategies (chunk ordering, interleaving, truncation
  #   by token count rather than chunk count).
end
