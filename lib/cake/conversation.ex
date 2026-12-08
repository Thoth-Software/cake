defmodule Cake.Conversation do
  @moduledoc """
  Conversation orchestrator: the sole module that composes the turn pipeline.

  ## State machine

      :idle --{:autoask, q}-->       :generating        --> :idle
      :idle --{:manualask, q}-->     :retrieving        --> :awaiting_selection
      :retrieving --retrieval error or task crash--> :idle
      :awaiting_selection --{:select, ids}--> :generating --> :idle
      :awaiting_selection --{:select, unknown ids}--> :idle
      :generating --{:autoask, q}--> :generating (question queued)

  Every slow stage — retrieval for a manual turn, and generation for any
  turn — runs in a task under `Cake.TaskSupervisor`, never inside a
  GenServer callback: `autoask/2` is a cast and `manualask/2` and
  `select_docs/2` reply `:ok` as soon as the task is started, so a slow
  embedder or model can never time out the caller. Results reach the
  caller by broadcast. An `:autoask` that arrives while `:generating`
  does not crash: the question is stored in `queued_question` (a later
  one overwrites an earlier one) and replayed as a fresh turn when the
  current turn completes. Every other invalid transition crashes the
  GenServer (no defensive clauses; the UI is expected to prevent invalid
  messages).

  ## Pipelines

  - `run_turn/2` — full auto-mode pipeline (decompose → search → select →
    prompt → generate → cite), dispatching to the sequential pipeline when
    the decomposition strategy is `:sequential`.
  - `run_sequential_turn/3` — least-to-most back-half: resolve each
    sub-question in topological order (search → prompt with accumulated
    prior answers → intermediate answer), then synthesize the final answer
    over the merged context plus the accumulated answers.
  - `run_self_ask_turn/3` — self-ask back-half: drive the model with the
    original question, resolving each follow-up it asks (search → prompt
    with accumulated prior answers → intermediate answer) until it emits
    the final-answer marker or the iteration cap is exhausted.
  - `run_ircot_turn/3` — IRCoT back-half: drive the model to reason step
    by step as schema-constrained JSON, resolving each retrieval query it
    emits (embed+search, results injected into the next step's prompt)
    until it signals completion or the iteration cap is exhausted.
  - `run_manual_turn/4` — manual-mode back-half (prompt → generate →
    cite) over the chunks `apply_selection/2` indexed from the user's
    picks; `select_docs/2` applies the selection synchronously so unknown
    ids are rejected before any task starts.

  Stages are `@doc false` public functions: public so tests can drive
  them directly, not part of the API.

  ## Query decomposition

  Opt-in via the `:decomposition` opt (a module implementing
  `Cake.Decomposition`; default `nil` — no decomposition). When set, an
  autoask turn that begins before any turn has completed
  (`search_results` still `nil`) has its question decomposed before
  searching. `search_results` is written only when a whole turn succeeds,
  so a turn that retrieved and then failed leaves it `nil`, and the next
  autoask turn searches and decomposes again. A completed turn whose
  retrieval found nothing (`[]`) is cached and suppresses decomposition
  like any other cached result. An atomic result
  searches the original question exactly as before, while a decomposed one
  runs one embed+search per sub-question and merges the deduplicated
  results into a single context. Each merged result's
  `Cake.Search.Provenance` is stamped with `decomposed: true`, the
  `original_query`, and its `sub_question_index`.

  A `:sequential` decomposition (entries with `depends_on` edges) instead
  resolves least-to-most: sub-questions run one at a time in topological
  order, each prompt carrying the accumulated prior question/answer pairs,
  budgeted by the `:max_context_tokens` opt (default from
  `config :cake, :decomposition_max_context_tokens, 4096`) with the oldest
  pairs evicted first. The final answer is generated over the merged,
  deduplicated context plus the surviving accumulated answers. Any
  intermediate search or generation error fails the whole turn.

  A `:self_ask` decomposition (a `Result` a strategy module marks with
  that strategy; it carries no upfront sub-questions) hands control to the
  model: `Cake.Prompt.self_ask_prompt/3` drives it with the original
  question, each "Follow up:" it emits is resolved like a discovered
  sub-question (embed+search, intermediate answer over the retrieved
  context, pair folded into the next driver prompt, `Provenance`
  stamped with the follow-up's zero-based round index), and the turn ends
  when the model emits "So the final answer is:" — or, after
  `:max_self_ask_iterations` rounds (default from
  `config :cake, :max_self_ask_iterations, 5`), by synthesizing a final
  answer over the merged context plus the accumulated pairs, exactly like
  the sequential ending. The same `:max_context_tokens` budget applies.
  Any intermediate search or generation error fails the whole turn.

  An `:ircot` decomposition (also marked explicitly by a strategy module;
  it carries no upfront sub-questions) interleaves retrieval with
  chain-of-thought reasoning: each round, `Cake.Prompt.ircot_prompt/3`
  drives the model to produce one reasoning step as schema-constrained
  JSON (`c:Cake.Generation.complete_json/3` with
  `Cake.Prompt.ircot_schema/0`, separating `reasoning` from
  `retrieval_query`). A round's retrieval query is embedded and searched,
  its results are injected as context for the next step (`Provenance`
  stamped with the zero-based reasoning-step index), and the loop ends
  when the model sets `"retrieval_query"` to null — the terminating
  step's reasoning is then the final answer — or after
  `:max_ircot_iterations` rounds (default from
  `config :cake, :max_ircot_iterations, 5`), when the final answer is
  synthesized over the merged, deduplicated context (the reasoning chain
  steered retrieval; the retrieved context is what the answer must cite,
  so the synthesis prompt is the standard context prompt). The
  `:max_context_tokens` budget applies to the accumulated steps in each
  driver prompt. Any intermediate search or generation error fails the
  whole turn.

  For `:flat` decompositions, sub-question searches fan out concurrently under `Cake.TaskSupervisor`,
  capped by `config :cake, :max_sub_search_concurrency` (default 4; set to
  1 to force sequential fan-out in constrained environments). Each
  sub-search must finish within `config :cake, :sub_search_timeout`
  (default 30s). Failure handling is all-or-nothing: any sub-search error,
  timeout (`:sub_search_timeout`), or crash
  (`{:sub_search_crashed, reason}`) fails the whole turn, reporting the
  lowest-index failure — there is no partial context.

  ## Dependencies

  Embeddings, generation, responses, and (optionally) decomposition modules
  are passed as opts at `start_link/1`/`start/1` time to support Mox-based
  testing. Search is not injected: `Cake.Search` is called directly, and
  test substitution happens one layer down, via the `:search_backend`
  config.

  ## Broadcasts

  See `Cake.Conversation.Events` for event shapes emitted on the
  `"conversation:\#{id}"` topic.
  """
  @moduledoc trace: ["SPEC-0038", "SPEC-0040", "SPEC-0041"]

  use Boundary,
    top_level?: true,
    deps: [
      Cake,
      Cake.Decomposition,
      Cake.Embeddings,
      Cake.Generation,
      Cake.Prompt,
      Cake.Responses,
      Cake.Search
    ],
    exports: [Events]

  use GenServer

  alias Cake.Conversation.Events
  alias Cake.Conversation.State
  alias Cake.Search.Result

  require Logger

  @default_max_sub_search_concurrency 4
  @default_sub_search_timeout :timer.seconds(30)
  @default_max_context_tokens 4096
  @default_max_self_ask_iterations 5
  @default_max_ircot_iterations 5

  @doc trace: ["SPEC-0466", "SPEC-1957"]
  @spec child_spec(map()) :: Supervisor.child_spec()
  def child_spec(opts) do
    %{
      id: __MODULE__,
      start: {__MODULE__, :start_link, [opts]},
      restart: :temporary
    }
  end

  @doc """
  Starts a linked Conversation GenServer.

  `opts` is a map. `:id` and `:gds` are required and validated before the
  process spawns; `:embedder`, `:response_model`, and `:provider` are
  required by state construction in `init/1`. Collaborator modules
  (`:embeddings`, `:generation`, `:responses`, `:decomposition`),
  `:max_context_tokens`, `:max_self_ask_iterations`, and
  `:max_ircot_iterations` are optional and default in `init/1`.

  `:owner` (optional) is the pid whose lifetime bounds the conversation:
  `init/1` monitors it and the GenServer stops with `:normal` when it
  exits — terminating any retrieval or generation task still in flight —
  so a conversation started for a LiveView goes away with that LiveView
  instead of living for the node's lifetime. Without an owner the
  conversation runs until stopped explicitly.
  """
  @doc trace: ["SPEC-0108", "SPEC-1942", "SPEC-1943"]
  @spec start_link(map()) :: GenServer.on_start()
  def start_link(opts) when is_map(opts) do
    with {:ok, _id} <- fetch_required(opts, :id),
         {:ok, _gds} <- fetch_required(opts, :gds) do
      GenServer.start_link(__MODULE__, opts)
    end
  end

  @doc """
  Starts a Conversation under the `Cake.ConversationSupervisor`
  DynamicSupervisor. Takes the same opts as `start_link/1`, with the same
  pre-spawn validation of `:id` and `:gds`.
  """
  @doc trace: ["SPEC-0056", "SPEC-0108", "SPEC-0435"]
  @spec start(map()) :: DynamicSupervisor.on_start_child()
  def start(opts) when is_map(opts) do
    with {:ok, _id} <- fetch_required(opts, :id),
         {:ok, _gds} <- fetch_required(opts, :gds) do
      DynamicSupervisor.start_child(Cake.ConversationSupervisor, {__MODULE__, opts})
    end
  end

  @impl GenServer
  @spec init(map()) :: {:ok, State.t()}
  def init(opts) do
    {:ok, monitor_owner(build_state(opts), Map.get(opts, :owner))}
  end

  defp monitor_owner(%State{} = s, nil), do: s

  defp monitor_owner(%State{} = s, owner) when is_pid(owner) do
    %{s | owner_ref: Process.monitor(owner)}
  end

  defp fetch_required(opts, key) do
    case Map.fetch(opts, key) do
      {:ok, nil} -> {:error, %KeyError{key: key, term: opts}}
      {:ok, value} -> {:ok, value}
      :error -> {:error, %KeyError{key: key, term: opts}}
    end
  end

  defp build_state(opts) do
    %State{
      id: opts.id,
      embedder: opts.embedder,
      response_model: opts.response_model,
      provider: opts.provider,
      embeddings: Map.get(opts, :embeddings, Cake.Embeddings),
      responses: Map.get(opts, :responses, Cake.Responses),
      generation: Map.get(opts, :generation, Cake.Generation.OpenAI),
      decomposition: Map.get(opts, :decomposition),
      max_context_tokens:
        Map.get(
          opts,
          :max_context_tokens,
          Application.get_env(
            :cake,
            :decomposition_max_context_tokens,
            @default_max_context_tokens
          )
        ),
      max_self_ask_iterations:
        Map.get(
          opts,
          :max_self_ask_iterations,
          Application.get_env(
            :cake,
            :max_self_ask_iterations,
            @default_max_self_ask_iterations
          )
        ),
      max_ircot_iterations:
        Map.get(
          opts,
          :max_ircot_iterations,
          Application.get_env(
            :cake,
            :max_ircot_iterations,
            @default_max_ircot_iterations
          )
        ),
      gds: opts.gds
    }
  end

  @doc """
  Runs a full auto-mode turn for `question`. Asynchronous cast — the
  response, citations, and errors arrive via PubSub (see
  `Cake.Conversation.Events`). While `:generating`, the question is queued
  (a later one overwrites an earlier one) and replayed when the turn
  completes; an autoask during `:awaiting_selection` is an invalid
  transition and crashes the server.
  """
  @doc trace: ["SPEC-0441", "SPEC-0447", "SPEC-0452"]
  @spec autoask(pid(), String.t()) :: :ok
  def autoask(pid, question), do: GenServer.cast(pid, {:autoask, question})

  @impl GenServer
  @spec handle_cast(term(), State.t()) :: {:noreply, State.t()}
  def handle_cast({:autoask, question}, %State{state: :idle} = s) do
    {:noreply, spawn_turn(question, s)}
  end

  @impl GenServer
  def handle_cast({:autoask, question}, %State{state: :generating} = s) do
    {:noreply, %{s | queued_question: question}}
  end

  # The task result is dispatched on the state that started the task: a
  # `:retrieving` task returns candidates, a `:generating` one a completed
  # turn.
  @impl GenServer
  @spec handle_info(term(), State.t()) :: {:noreply, State.t()} | {:stop, :normal, State.t()}
  def handle_info({ref, result}, %State{turn_ref: ref, state: :retrieving} = s)
      when is_reference(ref) do
    Process.demonitor(ref, [:flush])
    {:noreply, complete_retrieval(result, %{s | turn_ref: nil, turn_pid: nil})}
  end

  @impl GenServer
  def handle_info({ref, result}, %State{turn_ref: ref} = s) when is_reference(ref) do
    Process.demonitor(ref, [:flush])

    new_state =
      case result do
        {:ok, {%Cake.Responses.Result{} = processed, returned_state}} ->
          _ = emit_response(s, processed)
          finished = %{s | state: :idle, turn_ref: nil, turn_pid: nil, pending: nil}
          apply_turn_result(finished, returned_state)

        {:error, error} ->
          _ = emit_error(s, error)

          %{
            s
            | state: :idle,
              turn_ref: nil,
              turn_pid: nil,
              pending: nil,
              errors: [error | s.errors]
          }
      end

    maybe_replay_queue(new_state)
  end

  # The owner's exit ends the conversation; a :temporary child, so the
  # DynamicSupervisor does not restart it.
  @impl GenServer
  def handle_info({:DOWN, ref, :process, _owner, _reason}, %State{owner_ref: ref} = s) do
    {:stop, :normal, s}
  end

  @impl GenServer
  def handle_info({:DOWN, ref, :process, _pid, reason}, %State{turn_ref: ref} = s) do
    _ = emit_error(s, reason)

    new_state = %{
      s
      | state: :idle,
        turn_ref: nil,
        turn_pid: nil,
        pending: nil,
        errors: [reason | s.errors]
    }

    maybe_replay_queue(new_state)
  end

  # Runs on every `{:stop, _, _}` return (the owner's exit included). The
  # in-flight task is unlinked, so it would otherwise keep calling the
  # embedder or model for a conversation that is gone. (The task itself
  # never broadcasts: only the GenServer's callbacks do.)
  @impl GenServer
  @spec terminate(term(), State.t()) :: :ok
  def terminate(_reason, %State{turn_pid: nil}), do: :ok

  def terminate(_reason, %State{turn_pid: pid}) when is_pid(pid) do
    _ = Task.Supervisor.terminate_child(Cake.TaskSupervisor, pid)
    :ok
  end

  defp complete_retrieval({:ok, candidates}, %State{pending: pending} = s) do
    _ = broadcast(s, {:candidates_ready, candidates})
    _ = broadcast(s, {:state_change, :awaiting_selection})
    %{s | state: :awaiting_selection, pending: %{pending | candidates: candidates}}
  end

  defp complete_retrieval({:error, error}, %State{} = s) do
    _ = emit_error(s, error)
    %{s | state: :idle, pending: nil, errors: [error | s.errors]}
  end

  # --- Manual mode ---

  @doc """
  Manual-mode turn, first half: starts retrieving candidate results for
  the user to pick from and replies `:ok` at once. Retrieval runs in a
  task while the conversation is `:retrieving`; the candidates arrive as a
  `{:candidates_ready, candidates}` broadcast followed by
  `{:state_change, :awaiting_selection}`, and a retrieval failure as
  `{:error, reason}` followed by `{:state_change, :idle}` (see
  `Cake.Conversation.Events`). Generation proceeds once `select_docs/2`
  supplies the ids of the chosen candidates. Only valid while `:idle`.
  """
  @doc trace: ["SPEC-0442", "SPEC-0447", "SPEC-0530"]
  @spec manualask(pid(), String.t()) :: :ok
  def manualask(pid, question) do
    GenServer.call(pid, {:manualask, question})
  end

  @doc """
  Manual-mode turn, second half: supplies the chosen candidate ids for a
  pending `manualask/2` and kicks off generation over those chunks.

  The ids are the `Cake.Citable` `metadata/1` `:id`s of the offered
  candidates (chunk ids, for books) — not the document ids the web layer
  displays. `CakeWeb.ChatLive` groups candidates by document and expands a
  document selection back into candidate ids via
  `Cake.Candidates.expand_to_chunk_ids/2` before calling this. Ids not
  among the offered candidates are rejected synchronously with
  `{:error, {:unknown_candidate_ids, ids}}` and the conversation returns
  to `:idle`. A valid selection replies `:ok` at once and runs generation
  in a task while the conversation is `:generating`; the answer arrives
  as a `{:response_ready, _}` broadcast, a generation failure as
  `{:error, reason}`, each followed by `{:state_change, :idle}`.
  """
  @doc trace: ["SPEC-0443", "SPEC-0445", "SPEC-0459"]
  @spec select_docs(pid(), [String.t()]) ::
          :ok | {:error, {:unknown_candidate_ids, [String.t()]}}
  def select_docs(pid, candidate_ids) do
    GenServer.call(pid, {:select, candidate_ids})
  end

  # --- Auto-mode turn pipeline ---

  defp run_turn(question, %State{} = s) do
    with {:ok, decomposition} <- maybe_decompose(question, s) do
      run_turn_for(decomposition, question, s)
    end
  end

  # Decomposition runs until a turn has completed. search_results is
  # written only when a whole turn succeeds (update_state/5), so a list —
  # even [] — means the question flows through the standard chain (and
  # its reuse clause), and nil means no turn has completed yet. A turn
  # that retrieved and then failed leaves nil, so the next auto turn
  # decomposes again (#255).
  defp maybe_decompose(_question, %State{search_results: results}) when is_list(results) do
    {:ok, nil}
  end

  defp maybe_decompose(_question, %State{decomposition: nil}), do: {:ok, nil}

  defp maybe_decompose(question, %State{} = s), do: s.decomposition.decompose(question, [])

  defp run_turn_for(
         %Cake.Decomposition.Result{strategy: :sequential} = decomposition,
         question,
         s
       ) do
    run_sequential_turn(question, decomposition, s)
  end

  defp run_turn_for(%Cake.Decomposition.Result{strategy: :self_ask} = decomposition, question, s) do
    run_self_ask_turn(question, decomposition, s)
  end

  defp run_turn_for(%Cake.Decomposition.Result{strategy: :ircot} = decomposition, question, s) do
    run_ircot_turn(question, decomposition, s)
  end

  defp run_turn_for(decomposition, question, %State{} = s) do
    with {:ok, scored_results} <- resolve_context(decomposition, question, s),
         {:ok, indexed_chunks} <- select(scored_results),
         {:ok, messages} <- build_prompt(indexed_chunks, question, s.message_history),
         {:ok, response} <- generate(messages, s),
         {:ok, result} <- process_response(response, indexed_chunks, s) do
      finalize_turn(s, scored_results, question, response, result)
    end
  end

  defp resolve_context(nil, question, %State{} = s), do: resolve_search_results(question, s)

  defp resolve_context(%Cake.Decomposition.Result{} = decomposition, _question, %State{} = s) do
    search_decomposed(decomposition, s)
  end

  # --- Manual-mode turn pipeline ---

  defp run_manual_turn(question, candidates, indexed_chunks, %State{} = s) do
    with {:ok, messages} <- build_prompt(indexed_chunks, question, s.message_history),
         {:ok, response} <- generate(messages, s),
         {:ok, result} <- process_response(response, indexed_chunks, s) do
      finalize_turn(s, candidates, question, response, result)
    end
  end

  defp finalize_turn(%State{} = s, scored_results, question, response, result) do
    new_state = update_state(s, scored_results, question, response, result)
    {:ok, {result, new_state}}
  end

  # --- Stage 0: resolve search results (search on first turn, reuse on subsequent) ---

  # A completed turn's retrieval is reused — [] included, so a first turn
  # that found nothing is not retried on later turns (#255). Only the nil
  # sentinel (no turn has completed) searches.
  #
  # Decomposition dispatch lives upstream in maybe_decompose/2 and
  # resolve_context/3; this stage only reuses cached results or runs the
  # plain single search.
  @doc false
  @doc trace: ["SPEC-1978", "SPEC-1979", "SPEC-1980"]
  @spec resolve_search_results(String.t(), State.t()) ::
          {:ok, [Result.t()]}
          | {:error, String.t() | Cake.Search.Backend.search_error()}
  def resolve_search_results(_question, %State{search_results: results}) when is_list(results) do
    {:ok, results}
  end

  def resolve_search_results(question, %State{search_results: nil} = s) do
    embed_and_search(question, s)
  end

  # An atomic decomposition takes the same single-search path as no
  # decomposition at all; a decomposed one searches every sub-question
  # concurrently, all-or-nothing: any sub-search error or timeout fails the
  # turn, reporting the lowest-index failure.
  defp search_decomposed(%Cake.Decomposition.Result{sub_questions: []} = decomposition, s) do
    embed_and_search(decomposition.original_question, s)
  end

  defp search_decomposed(%Cake.Decomposition.Result{} = decomposition, s) do
    with {:ok, groups} <- search_sub_questions(decomposition, s) do
      {:ok, merge_decomposed_results(groups)}
    end
  end

  # Fan-out reuses the shared Cake.TaskSupervisor (the turn task's home). If
  # decomposition ever climbs above ~5 sub-questions per turn, give
  # sub-search fan-out a dedicated Task.Supervisor so it can't starve turn
  # tasks.
  defp search_sub_questions(decomposition, s) do
    result =
      Cake.TaskSupervisor
      |> Task.Supervisor.async_stream_nolink(
        Enum.sort_by(decomposition.question_index, fn {index, _entry} -> index end),
        fn {index, entry} ->
          with {:ok, results} <- embed_and_search(entry.question, s) do
            {:ok, stamp_decomposition(results, decomposition, index)}
          end
        end,
        ordered: true,
        max_concurrency: max_sub_search_concurrency(),
        timeout: sub_search_timeout(),
        on_timeout: :kill_task
      )
      |> Enum.reduce_while({:ok, []}, &collect_sub_search/2)

    with {:ok, groups} <- result, do: {:ok, Enum.reverse(groups)}
  end

  # `ordered: true` yields task outcomes in question_index order, so the
  # first non-ok outcome is the lowest-index failure; halting also shuts
  # down the still-running sibling tasks.
  defp collect_sub_search({:ok, {:ok, group}}, {:ok, groups}),
    do: {:cont, {:ok, [group | groups]}}

  defp collect_sub_search({:ok, {:error, _} = error}, _acc), do: {:halt, error}
  defp collect_sub_search({:exit, :timeout}, _acc), do: {:halt, {:error, :sub_search_timeout}}

  defp collect_sub_search({:exit, reason}, _acc),
    do: {:halt, {:error, {:sub_search_crashed, reason}}}

  defp max_sub_search_concurrency do
    Application.get_env(:cake, :max_sub_search_concurrency, @default_max_sub_search_concurrency)
  end

  # JC-1 fixed the production ceiling at 30s; the config read exists so
  # tests can shrink it to trigger the timeout path deterministically.
  defp sub_search_timeout do
    Application.get_env(:cake, :sub_search_timeout, @default_sub_search_timeout)
  end

  defp stamp_decomposition([], _decomposition, _index), do: []

  # Results from one search call share a single Provenance by reference (see
  # Cake.Search.Provenance), so stamp one updated copy and share it across
  # the group rather than allocating a copy per result.
  defp stamp_decomposition(
         [%Result{provenance: provenance} | _] = results,
         decomposition,
         index
       ) do
    updated_provenance = %{
      provenance
      | decomposed: true,
        original_query: decomposition.original_question,
        sub_question_index: index
    }

    Enum.map(results, &%{&1 | provenance: updated_provenance})
  end

  @doc false
  @doc trace: ["SPEC-1936", "SPEC-1937", "SPEC-1938"]
  @spec merge_decomposed_results([[Result.t()]]) :: [Result.t()]
  def merge_decomposed_results(groups) when is_list(groups) do
    groups
    |> List.flatten()
    |> Enum.group_by(fn %Result{retrieval_unit: unit} -> Cake.Citable.metadata(unit).id end)
    |> Enum.map(fn {_id, duplicates} -> Enum.max_by(duplicates, & &1.relevance_score) end)
    |> Cake.Search.sort_by_relevance()
  end

  # --- Sequential (least-to-most) turn pipeline ---

  # Resolve sub-questions in topological order, each step conditioning on
  # the accumulated prior answers, then synthesize the final answer over
  # the merged, deduplicated context plus those answers. Inherently serial
  # — the concurrent fan-out applies only to the flat strategy.
  defp run_sequential_turn(question, %Cake.Decomposition.Result{} = decomposition, %State{} = s) do
    with {:ok, {answer_pairs, groups}} <- resolve_sub_questions(decomposition, s),
         merged = merge_decomposed_results(groups),
         {:ok, indexed_chunks} <- select(merged),
         messages = final_synthesis_prompt(indexed_chunks, question, answer_pairs, s),
         {:ok, response} <- generate(messages, s),
         {:ok, result} <- process_response(response, indexed_chunks, s) do
      finalize_turn(s, merged, question, response, result)
    end
  end

  # Accumulators build newest-first; normalize_sub_question_groups flips
  # both back to resolution order (prompts want prior answers oldest-first).
  defp resolve_sub_questions(decomposition, %State{} = s) do
    decomposition
    |> Cake.Decomposition.Result.topological_order()
    |> Enum.reduce_while({:ok, {[], []}}, fn {index, entry}, {:ok, {answers_rev, groups}} ->
      prior_answers = Enum.reverse(answers_rev)

      case resolve_sub_question(entry.question, index, decomposition, prior_answers, s) do
        {:ok, {answer, stamped}} ->
          {:cont, {:ok, {[{entry.question, answer} | answers_rev], [stamped | groups]}}}

        {:error, _} = error ->
          {:halt, error}
      end
    end)
    |> normalize_sub_question_groups()
  end

  defp normalize_sub_question_groups({:ok, {answers_rev, groups}}) do
    {:ok, {Enum.reverse(answers_rev), Enum.reverse(groups)}}
  end

  defp normalize_sub_question_groups({:error, _} = error), do: error

  # Shared by the sequential and self-ask loops: a sub-question is a
  # sub-question whether the decomposition named it upfront or the model
  # discovered it as a follow-up mid-resolution.
  defp resolve_sub_question(sub_question, index, decomposition, prior_answers, %State{} = s)
       when is_binary(sub_question) do
    with {:ok, results} <- embed_and_search(sub_question, s),
         stamped = stamp_decomposition(results, decomposition, index),
         {:ok, indexed_chunks} <- select(stamped),
         messages =
           Cake.Prompt.build_with_prior_answers(indexed_chunks, sub_question, prior_answers, [],
             max_context_tokens: s.max_context_tokens
           ),
         {:ok, answer} <- generate(messages, s) do
      {:ok, {strip_citation_markers(answer), stamped}}
    end
  end

  # An intermediate answer's [N] markers cite that step's local chunk
  # numbering; threaded forward verbatim they would collide with later
  # prompts' numbering and could leak into final citation resolution.
  defp strip_citation_markers(answer) do
    String.replace(answer, ~r/\s*\[\d+\]/, "")
  end

  # Shared by the sequential and self-ask (cap-exhaustion) endings: the
  # original question over the merged context plus the surviving
  # accumulated answers.
  defp final_synthesis_prompt(indexed_chunks, question, answer_pairs, %State{} = s) do
    Cake.Prompt.build_with_prior_answers(
      indexed_chunks,
      question,
      answer_pairs,
      Enum.reverse(s.message_history),
      max_context_tokens: s.max_context_tokens
    )
  end

  # --- Self-ask (interleaving) turn pipeline ---

  # Drive the model with the original question until it emits the
  # final-answer marker or the iteration cap is exhausted. Each follow-up
  # the model asks resolves like a discovered sub-question — embed+search,
  # intermediate answer over the retrieved context conditioned on the
  # prior pairs — and the pair folds into the next driver prompt. On the
  # marker path the extracted answer is the final text; on cap exhaustion
  # the final answer is synthesized over the merged context plus the
  # accumulated pairs, exactly like the sequential ending. Any
  # intermediate search or generation error fails the whole turn.
  defp run_self_ask_turn(question, %Cake.Decomposition.Result{} = decomposition, %State{} = s) do
    with {:ok, {conclusion, answer_pairs, groups}} <- self_ask_loop(question, decomposition, s),
         merged = merge_decomposed_results(groups),
         {:ok, indexed_chunks} <- select(merged),
         {:ok, response} <-
           conclude_self_ask(conclusion, indexed_chunks, question, answer_pairs, s),
         {:ok, result} <- process_response(response, indexed_chunks, s) do
      finalize_turn(s, merged, question, response, result)
    end
  end

  defp self_ask_loop(question, decomposition, %State{} = s) do
    self_ask_round(question, decomposition, s, {[], []}, 0)
  end

  # Accumulators build newest-first and flip back to resolution order on
  # termination (prompts want prior pairs oldest-first). `round` is both
  # the follow-up count so far and the next follow-up's provenance index.
  defp self_ask_round(
         _question,
         _decomposition,
         %State{max_self_ask_iterations: cap},
         {answers_rev, groups_rev},
         round
       )
       when round >= cap do
    {:ok, {:cap_exhausted, Enum.reverse(answers_rev), Enum.reverse(groups_rev)}}
  end

  defp self_ask_round(
         question,
         decomposition,
         %State{} = s,
         {answers_rev, groups_rev} = acc,
         round
       ) do
    prior_answers = Enum.reverse(answers_rev)

    case self_ask_drive(question, prior_answers, s) do
      {:ok, {:final, answer}} ->
        {:ok, {{:final, answer}, prior_answers, Enum.reverse(groups_rev)}}

      {:ok, {:follow_up, follow_up}} ->
        resolve_follow_up(question, decomposition, s, acc, round, follow_up)

      {:error, _} = error ->
        error
    end
  end

  defp resolve_follow_up(question, decomposition, s, {answers_rev, groups_rev}, round, follow_up) do
    prior_answers = Enum.reverse(answers_rev)

    with {:ok, {answer, stamped}} <-
           resolve_sub_question(follow_up, round, decomposition, prior_answers, s) do
      self_ask_round(
        question,
        decomposition,
        s,
        {[{follow_up, answer} | answers_rev], [stamped | groups_rev]},
        round + 1
      )
    end
  end

  # One driver generation, classified. A final answer's [N] markers are
  # stale references to intermediate steps' local numbering, so they are
  # stripped here — citation resolution over the merged numbering must
  # find none rather than false matches.
  defp self_ask_drive(question, prior_answers, %State{} = s) do
    messages =
      Cake.Prompt.self_ask_prompt(question, prior_answers,
        max_context_tokens: s.max_context_tokens
      )

    with {:ok, driver_response} <- generate(messages, s) do
      case Cake.Prompt.parse_self_ask_response(driver_response) do
        {:final, answer} -> {:ok, {:final, strip_citation_markers(answer)}}
        {:follow_up, follow_up} -> {:ok, {:follow_up, follow_up}}
      end
    end
  end

  # Marker path: the extracted answer (markers already stripped in
  # self_ask_drive/3) is the final text. Cap path: one last generation
  # over the merged context plus the accumulated pairs, whose markers do
  # cite the merged numbering.
  defp conclude_self_ask({:final, answer}, _indexed_chunks, _question, _answer_pairs, %State{}) do
    {:ok, answer}
  end

  defp conclude_self_ask(:cap_exhausted, indexed_chunks, question, answer_pairs, %State{} = s) do
    indexed_chunks
    |> final_synthesis_prompt(question, answer_pairs, s)
    |> generate(s)
  end

  # --- IRCoT (interleaved retrieval chain-of-thought) turn pipeline ---

  # Drive the model to reason step by step until it signals completion
  # ("retrieval_query": null) or the iteration cap is exhausted. Each
  # round is one schema-constrained JSON generation; a round's retrieval
  # query is embedded and searched, and the results are injected as
  # context for the next step's driver prompt. On the completion path the
  # terminating step's reasoning is the final text; on cap exhaustion the
  # final answer is synthesized over the merged context. Any intermediate
  # search or generation error fails the whole turn.
  defp run_ircot_turn(question, %Cake.Decomposition.Result{} = decomposition, %State{} = s) do
    with {:ok, {conclusion, groups}} <- ircot_loop(question, decomposition, s),
         merged = merge_decomposed_results(groups),
         {:ok, indexed_chunks} <- select(merged),
         {:ok, response} <- conclude_ircot(conclusion, indexed_chunks, question, s),
         {:ok, result} <- process_response(response, indexed_chunks, s) do
      finalize_turn(s, merged, question, response, result)
    end
  end

  defp ircot_loop(question, decomposition, %State{} = s) do
    ircot_round(question, decomposition, s, {[], []}, 0)
  end

  # Accumulators build newest-first and flip back to resolution order on
  # termination (the driver prompt wants prior steps oldest-first).
  # `round` is both the completed-retrieval count so far and the next
  # retrieval's provenance index.
  defp ircot_round(
         _question,
         _decomposition,
         %State{max_ircot_iterations: cap},
         {_steps_rev, groups_rev},
         round
       )
       when round >= cap do
    {:ok, {:cap_exhausted, Enum.reverse(groups_rev)}}
  end

  defp ircot_round(question, decomposition, %State{} = s, {steps_rev, groups_rev} = acc, round) do
    case ircot_reason(question, Enum.reverse(steps_rev), s) do
      {:ok, {:done, reasoning}} ->
        {:ok, {{:final, strip_citation_markers(reasoning)}, Enum.reverse(groups_rev)}}

      {:ok, {:continue, reasoning, query}} ->
        retrieve_for_step(question, decomposition, s, acc, round, {reasoning, query})

      {:error, _} = error ->
        error
    end
  end

  # One reasoning step: the driver prompt over the accumulated steps,
  # generated as JSON against the reasoning/retrieval_query schema and
  # classified by Prompt.
  defp ircot_reason(question, steps, %State{} = s) do
    messages =
      Cake.Prompt.ircot_prompt(question, steps, max_context_tokens: s.max_context_tokens)

    case s.generation.complete_json(messages, s.response_model,
           schema: Cake.Prompt.ircot_schema()
         ) do
      {:ok, %{parsed: parsed}} -> {:ok, Cake.Prompt.parse_ircot_response(parsed)}
      {:error, _} = error -> error
    end
  end

  defp retrieve_for_step(
         question,
         decomposition,
         s,
         {steps_rev, groups_rev},
         round,
         {reasoning, query}
       ) do
    with {:ok, results} <- embed_and_search(query, s),
         stamped = stamp_decomposition(results, decomposition, round),
         {:ok, indexed} <- select(stamped) do
      ircot_round(
        question,
        decomposition,
        s,
        {[{reasoning, indexed} | steps_rev], [stamped | groups_rev]},
        round + 1
      )
    end
  end

  # Completion path: the terminating step's reasoning (stale [N] markers
  # already stripped in ircot_round/5 — driver context is unnumbered, so
  # any marker is hallucinated) is the final text. Cap path: one plain
  # synthesis generation over the merged context, whose markers do cite
  # the merged numbering.
  defp conclude_ircot({:final, answer}, _indexed_chunks, _question, %State{}) do
    {:ok, answer}
  end

  defp conclude_ircot(:cap_exhausted, indexed_chunks, question, %State{} = s) do
    with {:ok, messages} <- build_prompt(indexed_chunks, question, s.message_history) do
      generate(messages, s)
    end
  end

  # --- Stage 1a: apply_selection (manual mode) ---

  @doc false
  @doc trace: ["SPEC-1932", "SPEC-1933", "SPEC-1934"]
  @spec apply_selection([Result.t()], [String.t()]) ::
          {:ok, [Cake.Prompt.indexed_chunk()]}
          | {:error, {:unknown_candidate_ids, [String.t()]}}
  def apply_selection(candidates, candidate_ids) when is_list(candidates) do
    available_ids =
      MapSet.new(candidates, fn %Result{retrieval_unit: unit} ->
        Cake.Citable.metadata(unit).id
      end)

    requested = MapSet.new(candidate_ids)
    unknown = MapSet.difference(requested, available_ids)

    if MapSet.size(unknown) > 0 do
      {:error, {:unknown_candidate_ids, MapSet.to_list(unknown)}}
    else
      {:ok, index_selected(candidates, candidate_ids)}
    end
  end

  defp index_selected(candidates, candidate_ids) do
    candidates
    |> Enum.filter(fn %Result{retrieval_unit: unit} ->
      Cake.Citable.metadata(unit).id in candidate_ids
    end)
    |> Enum.with_index(1)
    |> Enum.map(fn {result, idx} -> {idx, result} end)
  end

  # --- Stage 1b: select (auto mode) ---

  @doc false
  @doc trace: ["SPEC-1982", "SPEC-1983", "SPEC-1984"]
  @spec select([Result.t()]) :: {:ok, [Cake.Prompt.indexed_chunk()]}
  def select(scored_results) when is_list(scored_results) do
    {indexed_chunks, _context_quality} = Cake.Prompt.prepare_context(scored_results)
    {:ok, indexed_chunks}
  end

  # --- Stage 2: prompt ---

  @doc false
  @doc trace: ["SPEC-1985", "SPEC-1986"]
  @spec build_prompt([Cake.Prompt.indexed_chunk()], String.t(), [String.t()]) ::
          {:ok, [Cake.Prompt.message()]}
  def build_prompt(indexed_chunks, question, history) do
    {:ok, Cake.Prompt.build(indexed_chunks, question, Enum.reverse(history))}
  end

  # --- Stage 3: generate ---

  @doc false
  @doc trace: ["SPEC-1987", "SPEC-1988"]
  @spec generate([Cake.Prompt.message()], State.t()) ::
          {:ok, String.t()} | {:error, Cake.Generation.error_reason()}
  def generate(messages, %State{} = s) do
    case s.generation.complete(messages, s.response_model, []) do
      {:ok, %{text: response, usage: _usage}} -> {:ok, response}
      {:error, _} = error -> error
    end
  end

  # --- Stage 4: process response (cite) ---

  @doc false
  @doc trace: ["SPEC-1989"]
  @spec process_response(String.t(), [Cake.Prompt.indexed_chunk()], State.t()) ::
          {:ok, Cake.Responses.Result.t()}
  def process_response(response, indexed_chunks, %State{} = s) do
    # Matched here, inside the turn's task: the broadcast is built from the
    # struct's fields in a GenServer callback, where a collaborator that
    # returned something else would take the conversation down with it.
    %Cake.Responses.Result{} = result = s.responses.process(response, indexed_chunks, [])
    {:ok, result}
  end

  # --- State update ---

  defp update_state(%State{} = s, scored_results, question, response, result) do
    # On a first turn message_history is [], so the prepend is uniform:
    # no first-turn branch, and an empty first retrieval cannot make a
    # later turn rebuild history as if it were the first (#255).
    history = [response, question | s.message_history]

    %{
      s
      | search_results: scored_results,
        message_history: history,
        chunk_map: result.chunk_map,
        citations: result.citations
    }
  end

  # --- Search internals ---

  defp embed_and_search(question, %State{} = s) do
    with {:ok, %{attrs: %{embedding: embedding}}} <-
           s.embeddings.embed(s.provider, %{input: question}, s.embedder),
         {:ok, raw_results} <-
           Cake.Search.search_chunks_with_context(
             :hybrid,
             question,
             embedding,
             Cake.Search.default_expand_offset(),
             gds: s.gds,
             embedding_model: s.embedder
           ) do
      scored_results =
        raw_results
        |> Cake.Search.score_results(embedding)
        |> Cake.Search.normalize_and_combine()
        |> Cake.Search.sort_by_relevance()

      Logger.debug(
        "Scored #{length(scored_results)} results. " <>
          "Relevance range: #{inspect(score_range(scored_results))}"
      )

      {:ok, scored_results}
    end
  end

  defp score_range(scored_results) do
    scores = Enum.map(scored_results, & &1.relevance_score)
    {Enum.min(scores, fn -> 0.0 end), Enum.max(scores, fn -> 0.0 end)}
  end

  # --- Manual-mode handlers ---

  @impl GenServer
  @spec handle_call(term(), GenServer.from(), State.t()) :: {:reply, term(), State.t()}
  def handle_call({:manualask, question}, _from, %State{state: :idle} = s) do
    _ = broadcast(s, {:state_change, :retrieving})
    task = start_task(fn -> embed_and_search(question, s) end)

    new_state = %{
      s
      | state: :retrieving,
        turn_ref: task.ref,
        turn_pid: task.pid,
        pending: %{question: question, candidates: nil}
    }

    {:reply, :ok, new_state}
  end

  @impl GenServer
  def handle_call({:select, candidate_ids}, _from, %State{state: :awaiting_selection} = s) do
    %{question: question, candidates: candidates} = s.pending

    case apply_selection(candidates, candidate_ids) do
      {:ok, indexed_chunks} ->
        _ = broadcast(s, {:state_change, :generating})
        task = start_task(fn -> run_manual_turn(question, candidates, indexed_chunks, s) end)
        {:reply, :ok, %{s | state: :generating, turn_ref: task.ref, turn_pid: task.pid}}

      {:error, error} ->
        _ = emit_error(s, error)
        {:reply, {:error, error}, %{s | state: :idle, pending: nil, errors: [error | s.errors]}}
    end
  end

  # --- Read-only accessors ---

  @impl GenServer
  def handle_call(:search_results, {from, _}, %State{search_results: chunks} = s)
      when is_list(chunks) do
    Logger.debug(
      "search_results requested by #{inspect(from)}, returning #{length(chunks)} chunks"
    )

    {:reply, chunks, s}
  end

  # The nil sentinel is internal state; the read API always replies with a
  # list, so never-retrieved reads as [] just like a retrieval that found
  # nothing.
  @impl GenServer
  def handle_call(:search_results, {_from, _}, %State{search_results: nil} = s) do
    Logger.debug("search_results requested but no retrieval has completed yet")
    {:reply, [], s}
  end

  @impl GenServer
  def handle_call(:chunk_map, _from, %State{chunk_map: chunk_map} = s) do
    {:reply, chunk_map, s}
  end

  @impl GenServer
  def handle_call(:citations, _from, %State{citations: citations} = s) do
    {:reply, citations, s}
  end

  @impl GenServer
  def handle_call(:inspect, _from, %State{} = s) do
    {:reply, s, s}
  end

  defp spawn_turn(question, %State{} = s) do
    _ = broadcast(s, {:state_change, :generating})
    task = start_task(fn -> run_turn(question, s) end)
    %{s | state: :generating, turn_ref: task.ref, turn_pid: task.pid}
  end

  # Slow work never runs inside a callback. The task is unlinked so a
  # crash reaches handle_info/2 as :DOWN and is reported as a turn error
  # instead of taking the conversation down.
  defp start_task(fun) when is_function(fun, 0) do
    Task.Supervisor.async_nolink(Cake.TaskSupervisor, fun)
  end

  defp apply_turn_result(%State{} = current, %State{} = returned) do
    %{
      current
      | search_results: returned.search_results,
        message_history: returned.message_history,
        chunk_map: returned.chunk_map,
        citations: returned.citations
    }
  end

  defp maybe_replay_queue(%State{queued_question: nil} = s) do
    {:noreply, s}
  end

  defp maybe_replay_queue(%State{queued_question: question} = s) do
    {:noreply, spawn_turn(question, %{s | queued_question: nil})}
  end

  # The page is handed what `Cake.Responses` made of the answer: its text,
  # its citations, the actions derived from them and the warnings.
  defp emit_response(%State{} = s, %Cake.Responses.Result{} = result) do
    payload = %{
      response: result.final_text,
      citations: result.citations,
      actions: result.actions,
      warnings: result.warnings
    }

    _ = broadcast(s, {:response_ready, payload})
    broadcast(s, {:state_change, :idle})
  end

  defp emit_error(%State{} = s, error) do
    _ = broadcast(s, {:error, error})
    broadcast(s, {:state_change, :idle})
  end

  defp broadcast(%State{id: id}, event) do
    Phoenix.PubSub.broadcast(Cake.PubSub, Events.topic(id), event)
  end
end
