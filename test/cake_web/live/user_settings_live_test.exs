defmodule CakeWeb.UserSettingsLiveTest do
  use CakeWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Cake.AccountsFixtures
  import Swoosh.TestAssertions

  alias Cake.Accounts
  alias Cake.Repo

  # What a user's open pages are told when an admin deletes them
  # (`CakeWeb.UserAuth.end_live_sessions/1`).
  @session_ended "Your session has ended. Log in again to go on."

  describe "Settings page" do
    test "renders settings page", %{conn: conn} do
      {:ok, _lv, html} =
        conn
        |> log_in_user(user_fixture())
        |> live(~p"/users/settings")

      assert html =~ "Change email"
      assert html =~ "Change password"
    end

    # Changing a username is an admin's action (#376), so the page shows it
    # and has no field for it. The hidden input is the password form's, for
    # the log-in that follows a password change.
    test "shows the username, with no field to change it", %{conn: conn} do
      user = user_fixture()
      {:ok, lv, _html} = conn |> log_in_user(user) |> live(~p"/users/settings")

      assert has_element?(lv, "#settings-username", user.username)
      refute has_element?(lv, ~s|input[name="user[username]"]:not([type="hidden"])|)
    end

    test "offers a user who has an email both forms", %{conn: conn} do
      {:ok, lv, _html} = conn |> log_in_user(user_fixture()) |> live(~p"/users/settings")

      assert has_element?(lv, "#email_form")
      assert has_element?(lv, "#password_form")
      assert has_element?(lv, "#settings-subtitle", "email address and password")
    end

    test "redirects if user is not logged in", %{conn: conn} do
      assert {:error, redirect} = live(conn, ~p"/users/settings")

      assert {:redirect, %{to: path, flash: flash}} = redirect
      assert path == ~p"/users/log_in"
      assert %{"error" => "You must log in to access this page."} = flash
    end
  end

  describe "update email form" do
    setup %{conn: conn} do
      password = valid_user_password()
      user = user_fixture(%{password: password})
      %{conn: log_in_user(conn, user), user: user, password: password}
    end

    test "updates the user email", %{conn: conn, password: password, user: user} do
      new_email = unique_user_email()

      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      result =
        lv
        |> form("#email_form", %{
          "current_password" => password,
          "user" => %{"email" => new_email}
        })
        |> render_submit()

      assert result =~ "A link to confirm your email"
      assert Accounts.get_user_by_email(user.email)
    end

    test "renders errors with invalid data (phx-change)", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      result =
        lv
        |> element("#email_form")
        |> render_change(%{
          "action" => "update_email",
          "current_password" => "invalid",
          "user" => %{"email" => "with spaces"}
        })

      assert result =~ "Change email"
      assert result =~ "must have the @ sign and no spaces"
    end

    test "renders errors with invalid data (phx-submit)", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      result =
        lv
        |> form("#email_form", %{
          "current_password" => "invalid",
          "user" => %{"email" => user.email}
        })
        |> render_submit()

      assert result =~ "Change email"
      assert result =~ "did not change"
      assert result =~ "is not valid"
    end
  end

  # #427. A user deleted while the page is open is sent where the deletion
  # sends their open pages, a moment later: to the log-in page, told that
  # their session has ended. Deleted here behind the context's back, so that
  # no such message gets there first. The same goes for the password form.
  describe "the email form, for a user deleted while the page is open" do
    setup %{conn: conn} do
      user = user_fixture()
      %{conn: log_in_user(conn, user), user: user}
    end

    test "sends them to the log-in page, and mails nothing", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")
      Repo.delete!(user)

      lv
      |> form("#email_form", %{
        "current_password" => valid_user_password(),
        "user" => %{"email" => unique_user_email()}
      })
      |> render_submit()

      assert assert_redirect(lv, ~p"/users/log_in") == %{"error" => @session_ended}
      assert_no_email_sent()
    end
  end

  # #432. A password change does not close the user's other pages by
  # itself, and each holds the user as it read them. Both forms check the
  # current password against that struct, so the old password has to be
  # refused once it is no longer the stored one.
  describe "the forms, for a user whose password changed while the page is open" do
    setup %{conn: conn} do
      password = valid_user_password()
      user = user_fixture(%{password: password})
      %{conn: log_in_user(conn, user), user: user, password: password}
    end

    test "the password form refuses the old password and changes nothing", %{
      conn: conn,
      user: user,
      password: password
    } do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      {:ok, _changed} =
        Accounts.update_user_password(user, password, %{password: "the password set elsewhere"})

      result =
        lv
        |> form("#password_form", %{
          "current_password" => password,
          "user" => %{
            "password" => "the password a stale page would set",
            "password_confirmation" => "the password a stale page would set"
          }
        })
        |> render_submit()

      assert result =~ "is not valid"
      assert Accounts.get_user_by_email_and_password(user.email, "the password set elsewhere")

      refute Accounts.get_user_by_email_and_password(
               user.email,
               "the password a stale page would set"
             )
    end

    test "the email form refuses the old password and mails nothing", %{
      conn: conn,
      user: user,
      password: password
    } do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      {:ok, _changed} =
        Accounts.update_user_password(user, password, %{password: "the password set elsewhere"})

      result =
        lv
        |> form("#email_form", %{
          "current_password" => password,
          "user" => %{"email" => unique_user_email()}
        })
        |> render_submit()

      assert result =~ "is not valid"
      assert_no_email_sent()
    end
  end

  describe "update password form" do
    setup %{conn: conn} do
      password = valid_user_password()
      user = user_fixture(%{password: password})
      %{conn: log_in_user(conn, user), user: user, password: password}
    end

    test "updates the user password", %{conn: conn, user: user, password: password} do
      new_password = valid_user_password()

      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      form =
        form(lv, "#password_form", %{
          "current_password" => password,
          "user" => %{
            "username" => user.username,
            "password" => new_password,
            "password_confirmation" => new_password
          }
        })

      render_submit(form)

      new_password_conn = follow_trigger_action(form, conn)

      assert redirected_to(new_password_conn) == ~p"/users/settings"

      assert get_session(new_password_conn, :user_token) != get_session(conn, :user_token)

      assert Phoenix.Flash.get(new_password_conn.assigns.flash, :info) =~
               "Password updated successfully"

      assert Accounts.get_user_by_email_and_password(user.email, new_password)
    end

    # #432: an admin setting a password sends the user's open pages away,
    # and a password the user sets themselves now does the same — except
    # for the page that set it, which has to stay long enough to post the
    # form to the log-in action ("updates the user password", above).
    test "sends the user's other open pages away, and not its own", %{
      conn: conn,
      user: user,
      password: password
    } do
      {:ok, elsewhere, _html} = live(conn, ~p"/users/settings")
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      lv
      |> form("#password_form", %{
        "current_password" => password,
        "user" => %{
          "username" => user.username,
          "password" => "the password this page sets",
          "password_confirmation" => "the password this page sets"
        }
      })
      |> render_submit()

      assert assert_redirect(elsewhere, ~p"/users/log_in") == %{"error" => @session_ended}
      refute_redirected(lv, ~p"/users/log_in")
    end

    test "renders errors with invalid data (phx-change)", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      result =
        lv
        |> element("#password_form")
        |> render_change(%{
          "current_password" => "invalid",
          "user" => %{
            "password" => "too short",
            "password_confirmation" => "does not match"
          }
        })

      assert result =~ "Change password"
      assert result =~ "should be at least 12 character(s)"
      assert result =~ "does not match password"
    end

    test "renders errors with invalid data (phx-submit)", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      result =
        lv
        |> form("#password_form", %{
          "current_password" => "invalid",
          "user" => %{
            "password" => "too short",
            "password_confirmation" => "does not match"
          }
        })
        |> render_submit()

      assert result =~ "Change password"
      assert result =~ "should be at least 12 character(s)"
      assert result =~ "does not match password"
      assert result =~ "is not valid"
    end

    # #427, as for the email form above.
    test "sends a user deleted while the page is open to the log-in page", %{
      conn: conn,
      user: user,
      password: password
    } do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")
      Repo.delete!(user)

      lv
      |> form("#password_form", %{
        "current_password" => password,
        "user" => %{
          "password" => "new valid password",
          "password_confirmation" => "new valid password"
        }
      })
      |> render_submit()

      assert assert_redirect(lv, ~p"/users/log_in") == %{"error" => @session_ended}
    end
  end

  describe "confirm email" do
    setup %{conn: conn} do
      user = user_fixture()
      email = unique_user_email()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(%{user | email: email}, user.email, url)
        end)

      %{conn: log_in_user(conn, user), token: token, email: email, user: user}
    end

    test "updates the user email once", %{conn: conn, user: user, token: token, email: email} do
      {:error, redirect} = live(conn, ~p"/users/settings/confirm_email/#{token}")

      assert {:live_redirect, %{to: path, flash: flash}} = redirect
      assert path == ~p"/users/settings"
      assert %{"info" => message} = flash
      assert message == "Email changed successfully."
      refute Accounts.get_user_by_email(user.email)
      assert Accounts.get_user_by_email(email)

      # use confirm token again
      {:error, second_redirect} = live(conn, ~p"/users/settings/confirm_email/#{token}")
      assert {:live_redirect, %{to: path, flash: flash}} = second_redirect
      assert path == ~p"/users/settings"
      assert %{"error" => message} = flash
      assert message == "Email change link is invalid or it has expired."
    end

    test "does not update email with invalid token", %{conn: conn, user: user} do
      {:error, redirect} = live(conn, ~p"/users/settings/confirm_email/oops")
      assert {:live_redirect, %{to: path, flash: flash}} = redirect
      assert path == ~p"/users/settings"
      assert %{"error" => message} = flash
      assert message == "Email change link is invalid or it has expired."
      assert Accounts.get_user_by_email(user.email)
    end

    test "redirects if user is not logged in", %{token: token} do
      conn = build_conn()
      {:error, redirect} = live(conn, ~p"/users/settings/confirm_email/#{token}")
      assert {:redirect, %{to: path, flash: flash}} = redirect
      assert path == ~p"/users/log_in"
      assert %{"error" => message} = flash
      assert message == "You must log in to access this page."
    end
  end
end
