defmodule CakeWeb.UserFormsConcurrencyTest do
  @moduledoc """
  LiveView pages raced against a request that changes what they are
  working from: the two pages that make a login, each against a request
  for the username and the email it is claiming (#435), and the settings
  page's email form against a change of the password it was accepted
  under (#432).

  `CakeWeb.Admin.UserLive.Form` (`:new`) and `CakeWeb.UserRegistrationLive`
  both end in an insert of a users row, which takes the username index
  entry and then the email one. A request that takes those two the other
  way round deadlocks with it, and Postgres ends one of the two with
  `40P01`. What that costs each page is what this module is about: the
  admin form rescues a save that raises and says "That could not be
  saved.", for what would have been "has already been taken" a moment
  either way; the registration page has no rescue, so the page itself goes
  down with the visitor's account unmade.

  The settings page's email form is a plainer race, and needs no deadlock.
  `Cake.Accounts.apply_user_email/3` accepts the form while the stored
  password is still the one the page read, and
  `deliver_user_update_email_instructions/3` then stores the link's token
  under the user's row. A password change held open across that window
  blocks the store; once it commits, the store finds a hash that is not
  the one checked, writes nothing and mails nothing. Without the row
  (#432), the token went in after the change had deleted the user's
  tokens, and the link outlived the change that should have ended it.

  Both login pages must answer as they answer for a username someone else
  took first, whichever way the race went. `Cake.AccountsConcurrencyPropertyTest`
  pins the same for the context functions, and its "Two requests that each
  claim a username and an email" section says how the cycle is forced; this
  module drives the pages over it with the same
  `Cake.ConcurrencyHelpers.deadlock_with/3`.

  A race needs real connections, so the SQL sandbox is in `:auto` mode for
  these tests rather than `:manual`: the page's save runs in the
  LiveView's own process, which would otherwise have no connection at all,
  and every process takes one of its own and commits. The module is
  `async: false` (no sandboxed test is running to see the committed rows)
  and deletes what it made, first anything a killed run left behind.
  """

  use ExUnit.Case, async: false
  use CakeWeb, :verified_routes

  import Cake.ConcurrencyHelpers
  import Ecto.Query
  import Phoenix.ConnTest
  import Phoenix.LiveViewTest
  import Swoosh.TestAssertions

  alias Cake.Accounts
  alias Cake.Accounts.User
  alias Cake.Accounts.UserToken
  alias Cake.Repo
  alias Ecto.Adapters.SQL.Sandbox

  @endpoint CakeWeb.Endpoint

  @username_prefix "form-racer-"
  @password "hello world!"

  # The username and the email both pages claim, and the request that takes
  # them in the other order claims.
  @taken_username "#{@username_prefix}taken"
  @taken_email "#{@username_prefix}taken@race.example"

  @taken "has already been taken"
  @not_saved "That could not be saved."

  defp racers, do: from(u in User, where: like(u.username, ^"#{@username_prefix}%"))
  defp delete_racers, do: unboxed(fn -> Repo.delete_all(racers()) end)

  setup do
    Sandbox.mode(Repo, :auto)
    on_exit(fn -> Sandbox.mode(Repo, :manual) end)

    delete_racers()
    on_exit(&delete_racers/0)
  end

  defp creation(username, email),
    do: %{username: username, email: email, password: @password, role: :member}

  # The other request: it takes the email the page is about to take, waits
  # until the page's insert is blocked on it, and then takes the username
  # that insert is holding.
  defp other_request(test) do
    other =
      deadlock_with(
        fn -> Accounts.create_user(creation("#{@username_prefix}holder", @taken_email)) end,
        fn ->
          Accounts.create_user(creation(@taken_username, "#{@username_prefix}other@race.example"))
        end,
        test
      )

    assert_receive :first_claim_held
    other
  end

  defp log_in(conn, %User{} = user) do
    {:ok, token} = unboxed(fn -> Accounts.generate_user_session_token(user) end)

    conn
    |> Phoenix.ConnTest.init_test_session(%{})
    |> Plug.Conn.put_session(:user_token, token)
  end

  test "the admin panel's new-login form, deadlocked with a request for the same username, says the username is taken" do
    admin =
      unboxed(fn ->
        {:ok, admin} =
          Accounts.create_user(%{
            username: "#{@username_prefix}admin",
            email: "#{@username_prefix}admin@race.example",
            password: @password,
            role: :admin
          })

        admin
      end)

    {:ok, form_page, _html} = live(log_in(build_conn(), admin), ~p"/admin/users/new")
    other = other_request(self())

    saved =
      form_page
      |> form("#user-form",
        user: %{
          username: @taken_username,
          email: @taken_email,
          password: @password,
          role: "member"
        }
      )
      |> render_submit()

    assert saved =~ @taken
    refute saved =~ @not_saved

    assert {:ok, {:ok, %User{}}} = Task.await(other, 20_000)

    assert unboxed(fn -> Repo.get_by!(User, username: @taken_username) end).email ==
             "#{@username_prefix}other@race.example"
  end

  test "the registration page, deadlocked with a request for the same username, says the username is taken" do
    {:ok, page, _html} = live(build_conn(), ~p"/users/register")
    other = other_request(self())

    registered =
      page
      |> form("#registration_form",
        user: %{username: @taken_username, email: @taken_email, password: @password}
      )
      |> render_submit()

    assert registered =~ @taken

    assert {:ok, {:ok, %User{}}} = Task.await(other, 20_000)

    assert unboxed(fn -> Repo.get_by!(User, username: @taken_username) end).email ==
             "#{@username_prefix}other@race.example"
  end

  test "the settings page's email form, racing a password change, mails no link and sends the page away" do
    user =
      unboxed(fn ->
        {:ok, user} =
          Accounts.create_user(
            creation("#{@username_prefix}settings", "#{@username_prefix}settings@race.example")
          )

        user
      end)

    {:ok, page, _html} = live(log_in(build_conn(), user), ~p"/users/settings")

    change =
      change_and_hold(
        fn ->
          Accounts.update_user_password(user, @password, %{password: "the password set elsewhere"})
        end,
        self()
      )

    assert_receive :change_uncommitted

    # The submit blocks in this process, on the row the change holds, so
    # the commit has to come from somewhere else.
    releaser =
      Task.async(fn ->
        assert await_a_blocked_session() == :blocked
        send(change.pid, :commit)
      end)

    page
    |> form("#email_form", %{
      "current_password" => @password,
      "user" => %{"email" => "#{@username_prefix}taken-over@race.example"}
    })
    |> render_submit()

    # `send/2` answers with the message it sent.
    assert Task.await(releaser, 20_000) == :commit
    assert {:ok, %User{}} = Task.await(change, 20_000)

    assert assert_redirect(page, ~p"/users/log_in") ==
             %{"error" => "Your session has ended. Log in again to go on."}

    assert_no_email_sent()
    refute unboxed(fn -> Repo.exists?(from t in UserToken, where: t.user_id == ^user.id) end)
    assert unboxed(fn -> Repo.get!(User, user.id) end).email == user.email
  end
end
