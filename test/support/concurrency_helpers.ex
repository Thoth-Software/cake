defmodule Cake.ConcurrencyHelpers do
  @moduledoc """
  Fixes one interleaving of two requests on real connections, the same on
  every run, without sleeping.

  The SQL sandbox gives a test one connection, on which nothing can race.
  So a test that races requests runs each database call through `unboxed/1`,
  outside the sandbox, on a connection of its own, and commits. Such a test
  module is `async: false` (no sandboxed test is running to see the
  committed rows), and deletes what it made, first anything a killed run
  left behind: `Cake.AccountsConcurrencyPropertyTest`'s moduledoc has the
  rest.

  The interleaving: `change_and_hold/2` makes a first change and keeps its
  transaction open; the second request is started in a task of its own;
  `await_blocked_or_done/2` returns once the database reports a session
  waiting on a lock; and only then is the first change sent `:commit`. A
  test that holds a transaction open uses three connections at once (the
  held one, the second request, and the poll that watches for the wait).

  One thing cannot be driven that way: a deadlock, which needs each of two
  requests to be waiting on the other, and so needs the second request to
  go on while the test is still waiting for the first. `deadlock_with/3`
  does that, watching for the wait from a task of its own; its doc says
  how, and `Cake.AccountsConcurrencyPropertyTest` is where it is used.
  """

  import ExUnit.Assertions

  alias Cake.Repo
  alias Ecto.Adapters.SQL.Sandbox

  @doc """
  Runs `fun` outside the SQL sandbox, on a connection of its own, where
  what it writes is committed.
  """
  @spec unboxed((-> result)) :: result when result: term()
  def unboxed(fun), do: Sandbox.unboxed_run(Repo, fun)

  @doc """
  Makes `change` in a transaction that stays open until it is sent
  `:commit`, and sends `test` `:change_uncommitted` once the change is made.

  `change` answers `{:ok, changed}`; the task answers
  `{:ok, changed}` once it has committed.
  """
  @spec change_and_hold((-> {:ok, term()}), pid()) :: Task.t()
  def change_and_hold(change, test) when is_function(change, 0) and is_pid(test) do
    Task.async(fn ->
      unboxed(fn ->
        Repo.transaction(fn ->
          {:ok, changed} = change.()
          send(test, :change_uncommitted)

          receive do
            :commit -> changed
          end
        end)
      end)
    end)
  end

  @doc """
  Makes `takes` in a transaction, tells `test`, and makes `then_takes` in
  that same transaction once a session is waiting on a lock; the
  transaction commits as soon as `then_takes` answers.

  It closes a deadlock cycle around the request under test, which the test
  starts after `:first_claim_held` arrives: that request waits for what
  `takes` claimed, and `then_takes` waits for something the request holds.
  Neither can go on, and Postgres ends the one that has waited longest,
  which is the request under test: its `deadlock_timeout` (a second, the
  default) expires first. That is the loser of such a race in the wild.

  The wait is watched for by a task of its own, since this transaction's
  connection is the one holding the first claim; with the request under
  test, a test that uses this needs three connections. `takes` answers
  `{:ok, taken}`; the task answers what the transaction does.
  """
  @spec deadlock_with((-> {:ok, term()}), (-> result), pid()) :: Task.t()
        when result: term()
  def deadlock_with(takes, then_takes, test)
      when is_function(takes, 0) and is_function(then_takes, 0) and is_pid(test) do
    Task.async(fn ->
      unboxed(fn ->
        Repo.transaction(fn ->
          {:ok, _taken} = takes.()
          send(test, :first_claim_held)
          :blocked = Task.await(Task.async(&await_a_blocked_session/0), 15_000)
          then_takes.()
        end)
      end)
    end)
  end

  @doc """
  Returns `:blocked` once a session is waiting on a lock, and fails the test
  if `task` answers first.

  It does not say which session waits, or on which lock: a request that
  decided on what it could see and then waits to write is `:blocked` too.
  What the request answers, and what the database holds afterwards, are what
  each test goes by.
  """
  @spec await_blocked_or_done(Task.t(), non_neg_integer()) :: :blocked
  def await_blocked_or_done(%Task{} = task, polls_left \\ 20_000) do
    cond do
      sessions_waiting_on_a_lock() > 0 -> :blocked
      Task.yield(task, 0) != nil -> flunk("the request answered while the first change was open")
      polls_left == 0 -> flunk("the request neither answered nor waited on a lock")
      true -> await_blocked_or_done(task, polls_left - 1)
    end
  end

  @doc """
  Returns `:blocked` once a session is waiting on a lock, for a waiter that
  has no task to watch.

  It is for the second half of a request that cannot be driven by a message
  from the test, because the test is waiting on the first half: the
  deadlock device in `Cake.AccountsConcurrencyPropertyTest` runs it in a
  watcher of its own, so that the transaction it belongs to goes on only
  once the request it is to deadlock with is waiting. As in
  `await_blocked_or_done/2`, it does not say which session waits, or on
  which lock.
  """
  @spec await_a_blocked_session(non_neg_integer()) :: :blocked
  def await_a_blocked_session(polls_left \\ 20_000) do
    cond do
      sessions_waiting_on_a_lock() > 0 -> :blocked
      polls_left == 0 -> flunk("no session waited on a lock")
      true -> await_a_blocked_session(polls_left - 1)
    end
  end

  defp sessions_waiting_on_a_lock do
    %{rows: [[count]]} =
      unboxed(fn ->
        Repo.query!("""
        SELECT count(*) FROM pg_stat_activity
        WHERE datname = current_database() AND wait_event_type = 'Lock'
        """)
      end)

    count
  end
end
