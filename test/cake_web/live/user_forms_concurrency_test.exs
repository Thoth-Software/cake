defmodule CakeWeb.UserFormsConcurrencyTest do
  @moduledoc """
  The two pages that make a login, each racing a request for the username
  and the email it is claiming (#435).

  `CakeWeb.Admin.UserLive.Form` (`:new`) and `CakeWeb.UserRegistrationLive`
  both end in an insert of a users row, which takes the username index
  entry and then the email one. A request that takes those two the other
  way round deadlocks with it, and Postgres ends one of the two with
  `40P01`. What that costs each page is what this module is about: the
  admin form rescues a save that raises and says "That could not be
  saved.", for what would have been "has already been taken" a moment
  either way; the registration page has no rescue, so the page itself goes
  down with the visitor's account unmade.

  Both pages must answer as they answer for a username someone else took
  first, whichever way the race went. `Cake.AccountsConcurrencyPropertyTest`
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

  alias Cake.Accounts
  alias Cake.Accounts.User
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
end
