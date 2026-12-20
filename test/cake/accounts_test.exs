defmodule Cake.AccountsTest do
  use Cake.DataCase

  import Cake.AccountsFixtures
  import Swoosh.TestAssertions

  alias Cake.Accounts
  alias Cake.Accounts.User
  alias Cake.Accounts.UserToken

  @username_character_error "can only contain letters a-z, digits, underscores, dots and hyphens"

  # The column itself, under the changesets: the row goes in through
  # `Repo.insert_all/2` on the bare table. What the table holds and refuses
  # for any username or email is in `accounts/user_property_test.exs`.
  describe "the users table" do
    test "requires a username" do
      now = NaiveDateTime.truncate(NaiveDateTime.utc_now(), :second)

      row = %{
        id: Ecto.UUID.bingenerate(),
        email: unique_user_email(),
        hashed_password: "x",
        inserted_at: now,
        updated_at: now
      }

      assert_raise Postgrex.Error, ~r/null value in column "username"/, fn ->
        Repo.insert_all("users", [row])
      end
    end

    test "requires an email" do
      now = NaiveDateTime.truncate(NaiveDateTime.utc_now(), :second)

      row = %{
        id: Ecto.UUID.bingenerate(),
        username: unique_user_username(),
        hashed_password: "x",
        inserted_at: now,
        updated_at: now
      }

      assert_raise Postgrex.Error, ~r/null value in column "email"/, fn ->
        Repo.insert_all("users", [row])
      end
    end

    # The default is the column's own, not only the schema's: a row that
    # names no role (one written before the column existed, or by hand) is
    # a member.
    test "gives a row with no role the member role" do
      now = NaiveDateTime.truncate(NaiveDateTime.utc_now(), :second)

      row = %{
        id: Ecto.UUID.bingenerate(),
        username: unique_user_username(),
        email: unique_user_email(),
        hashed_password: "x",
        inserted_at: now,
        updated_at: now
      }

      assert {1, nil} = Repo.insert_all("users", [row])
      assert Repo.all(from(u in "users", select: u.role)) == ["member"]
    end
  end

  describe "get_user_by_email/1" do
    test "does not return the user if the email does not exist" do
      refute Accounts.get_user_by_email("unknown@example.com")
    end

    test "returns the user if the email exists" do
      %{id: id} = user = user_fixture()
      assert %User{id: ^id} = Accounts.get_user_by_email(user.email)
    end
  end

  describe "get_user_by_email_and_password/2" do
    test "does not return the user if the email does not exist" do
      refute Accounts.get_user_by_email_and_password("unknown@example.com", "hello world!")
    end

    test "does not return the user if the password is not valid" do
      user = user_fixture()
      refute Accounts.get_user_by_email_and_password(user.email, "invalid")
    end

    test "returns the user if the email and password are valid" do
      %{id: id} = user = user_fixture()

      assert %User{id: ^id} =
               Accounts.get_user_by_email_and_password(user.email, valid_user_password())
    end
  end

  describe "get_user_by_username_and_password/2" do
    test "does not return the user if the username does not exist" do
      refute Accounts.get_user_by_username_and_password("nobody.by-that_name", "hello world!")
    end

    test "does not return the user if the password is not valid" do
      user = user_fixture()
      refute Accounts.get_user_by_username_and_password(user.username, "invalid")
    end

    test "returns the user if the username and password are valid" do
      %{id: id} = user = user_fixture()

      assert %User{id: ^id} =
               Accounts.get_user_by_username_and_password(user.username, valid_user_password())
    end

    test "does not take the user's email in place of the username" do
      user = user_fixture()
      refute Accounts.get_user_by_username_and_password(user.email, valid_user_password())
    end
  end

  describe "get_user!/1" do
    test "raises if id is invalid" do
      assert_raise Ecto.NoResultsError, fn ->
        Accounts.get_user!("00000000-0000-0000-0000-000000000000")
      end
    end

    test "returns the user with the given id" do
      %{id: id} = user = user_fixture()
      assert %User{id: ^id} = Accounts.get_user!(user.id)
    end
  end

  describe "get_user/1" do
    test "returns the user with the given id" do
      user = user_fixture()
      assert Accounts.get_user(user.id) == Accounts.get_user!(user.id)
    end

    test "returns nil for an id no user has, and for what is not an id at all" do
      assert Accounts.get_user(Ecto.UUID.generate()) == nil
      assert Accounts.get_user("not-an-id") == nil
      assert Accounts.get_user(nil) == nil
    end
  end

  describe "register_user/1" do
    test "requires a username, an email and a password" do
      {:error, changeset} = Accounts.register_user(%{})

      assert %{
               username: ["can't be blank"],
               email: ["can't be blank"],
               password: ["can't be blank"]
             } = errors_on(changeset)
    end

    test "validates the username when given" do
      {:error, too_short} = Accounts.register_user(%{username: "ab"})
      assert errors_on(too_short).username == ["should be at least 3 character(s)"]

      {:error, too_long} = Accounts.register_user(%{username: String.duplicate("a", 33)})
      assert errors_on(too_long).username == ["should be at most 32 character(s)"]

      {:error, bad_character} = Accounts.register_user(%{username: "not valid"})

      assert errors_on(bad_character).username == [@username_character_error]
    end

    # Known hazards for a character-set rule: an email, a `$` anchor (which a
    # trailing newline passes), the non-ASCII characters that case-fold to
    # ASCII letters (the Kelvin sign, the long s), and a name of nothing but
    # whitespace, which `cast/4` takes for blank by default (found by the
    # property test). The general case, and uniqueness whatever the letter
    # case, are properties in `accounts/user_property_test.exs`.
    test "refuses a username with a character outside the set" do
      for username <- [
            "someone@example.com",
            "member\n",
            " member",
            "\u212Aelvin",
            "mi\u017Fter",
            "\n",
            "   "
          ] do
        {:error, changeset} = Accounts.register_user(valid_user_attributes(username: username))

        assert @username_character_error in errors_on(changeset).username
      end
    end

    # #340: a NUL byte passes the email validation today, because the changeset
    # validates first and strips NUL bytes afterwards. A username must not
    # repeat that: the NUL byte is an error, not something to strip and accept.
    test "refuses a username with a NUL byte, and inserts nothing" do
      for username <- ["mem\0ber", "\0member", "member\0"] do
        {:error, changeset} = Accounts.register_user(valid_user_attributes(username: username))

        assert @username_character_error in errors_on(changeset).username
      end

      assert Repo.all(User) == []
    end

    # Every user has an email: none given, nil and blank are all refused.
    test "refuses a user with no email, and inserts nothing" do
      attrs = %{username: unique_user_username(), password: valid_user_password()}

      for without_email <- [attrs, Map.put(attrs, :email, nil), Map.put(attrs, :email, "")] do
        {:error, changeset} = Accounts.register_user(without_email)
        assert errors_on(changeset).email == ["can't be blank"]
      end

      assert Repo.all(User) == []
    end

    test "registers a member" do
      {:ok, user} = Accounts.register_user(valid_user_attributes())
      assert user.role == :member
      assert Repo.get!(User, user.id).role == :member
    end

    # Registration is the public page: whatever a visitor posts, they do not
    # choose their role.
    test "ignores a role in the attributes, as an atom key or a string key" do
      {:ok, by_atom} = Accounts.register_user(valid_user_attributes(role: :admin))
      assert Repo.get!(User, by_atom.id).role == :member

      attrs = Map.new(valid_user_attributes(), fn {key, value} -> {to_string(key), value} end)
      {:ok, by_string} = Accounts.register_user(Map.put(attrs, "role", "admin"))
      assert Repo.get!(User, by_string.id).role == :member
    end

    test "validates email and password when given" do
      {:error, changeset} = Accounts.register_user(%{email: "not valid", password: "not valid"})

      assert %{
               email: ["must have the @ sign and no spaces"],
               password: ["should be at least 12 character(s)"]
             } = errors_on(changeset)
    end

    test "validates maximum values for email and password for security" do
      too_long = String.duplicate("db", 100)
      {:error, changeset} = Accounts.register_user(%{email: too_long, password: too_long})
      assert "should be at most 160 character(s)" in errors_on(changeset).email
      assert "should be at most 72 character(s)" in errors_on(changeset).password
    end

    test "validates email uniqueness" do
      %{email: email} = user_fixture()
      {:error, changeset} = Accounts.register_user(%{email: email})
      assert "has already been taken" in errors_on(changeset).email

      # Now try with the upper cased email too, to check that email case is ignored.
      {:error, upcased_changeset} = Accounts.register_user(%{email: String.upcase(email)})
      assert "has already been taken" in errors_on(upcased_changeset).email
    end

    test "registers users with a hashed password" do
      email = unique_user_email()
      username = unique_user_username()

      {:ok, user} =
        Accounts.register_user(valid_user_attributes(email: email, username: username))

      assert user.email == email
      assert user.username == username
      assert user.hashed_password =~ ~r/^\$2[aby]\$/
      assert is_nil(user.confirmed_at)
      assert is_nil(user.password)
    end
  end

  describe "create_user/1" do
    # The first admin is made on a machine that may send no mail, and an
    # admin who makes a login vouches for it: a created user is confirmed
    # from the start, and is sent nothing.
    test "creates an admin who is confirmed, and so can log in at once" do
      username = unique_user_username()
      email = unique_user_email()

      {:ok, user} =
        Accounts.create_user(%{
          username: username,
          email: email,
          password: valid_user_password(),
          role: :admin
        })

      assert user.role == :admin
      assert user.username == username
      assert user.email == email
      assert %DateTime{} = user.confirmed_at
      assert is_nil(user.password)
      assert user.hashed_password =~ ~r/^\$2[aby]\$/

      stored = Repo.get!(User, user.id)
      assert stored.confirmed_at == user.confirmed_at
      assert Repo.all(UserToken) == []

      found = Accounts.get_user_by_username_and_password(username, valid_user_password())
      assert found.id == user.id
      assert found.role == :admin
    end

    test "requires an email, as registration does, and inserts nothing without one" do
      attrs = %{username: unique_user_username(), password: valid_user_password(), role: :admin}

      for without_email <- [attrs, Map.put(attrs, :email, nil), Map.put(attrs, :email, "")] do
        {:error, changeset} = Accounts.create_user(without_email)
        assert errors_on(changeset).email == ["can't be blank"]
      end

      assert Repo.all(User) == []
    end

    test "creates a member when the role says so" do
      {:ok, user} = Accounts.create_user(valid_user_attributes(role: :member))
      assert Repo.get!(User, user.id).role == :member
    end

    # Unlike registration, which always makes a member, the caller here has
    # to say which role it means: none given, nil and blank are all refused.
    test "requires a role, and inserts nothing without one" do
      attrs = %{username: unique_user_username(), password: valid_user_password()}

      for without_role <- [attrs, Map.put(attrs, :role, nil), Map.put(attrs, :role, "")] do
        {:error, changeset} = Accounts.create_user(without_role)
        assert errors_on(changeset).role == ["can't be blank"]
      end

      assert Repo.all(User) == []
    end

    test "takes the role as a string, as a form or a shell sends it" do
      {:ok, user} =
        Accounts.create_user(%{
          "username" => unique_user_username(),
          "email" => unique_user_email(),
          "password" => valid_user_password(),
          "role" => "admin"
        })

      assert Repo.get!(User, user.id).role == :admin
    end

    test "requires a username, an email and a password" do
      {:error, changeset} = Accounts.create_user(%{role: :admin})
      errors = errors_on(changeset)

      assert %{
               username: ["can't be blank"],
               email: ["can't be blank"],
               password: ["can't be blank"]
             } = errors

      refute Map.has_key?(errors, :role)
    end

    test "holds the username and the password to the rules registration holds them to" do
      {:error, changeset} =
        Accounts.create_user(%{username: "not valid", password: "too short", role: :admin})

      assert %{
               username: [@username_character_error],
               password: ["should be at least 12 character(s)"]
             } = errors_on(changeset)
    end

    test "refuses a taken username, whatever its letter case" do
      username = "Taken.Admin-#{System.unique_integer([:positive])}"
      admin_fixture(username: username)

      {:error, changeset} =
        Accounts.create_user(
          valid_user_attributes(username: String.upcase(username), role: :admin)
        )

      assert "has already been taken" in errors_on(changeset).username
    end

    test "refuses a role that is neither member nor admin, and inserts nothing" do
      {:error, changeset} = Accounts.create_user(valid_user_attributes(role: :owner))

      assert errors_on(changeset).role == ["is invalid"]
      assert Repo.all(User) == []
    end
  end

  # Log-in waits on confirmation, and mail may have nowhere to go, so an
  # admin can confirm a user by hand, and take the confirmation back. The
  # first argument is who is doing it: an admin, or `:operator` for the
  # command line and the seed, where nobody is logged in.
  describe "set_user_confirmed/3" do
    setup do
      %{admin: admin_fixture()}
    end

    test "confirms a user who has not followed the mailed link, and drops the link", %{
      admin: admin
    } do
      user = unconfirmed_user_fixture()
      extract_user_token(&Accounts.deliver_user_confirmation_instructions(user, &1))

      assert {:ok, %User{confirmed_at: %DateTime{}} = confirmed} =
               Accounts.set_user_confirmed(admin, user, true)

      assert Repo.get!(User, user.id).confirmed_at == confirmed.confirmed_at
      assert Repo.all(UserToken.by_user_and_contexts_query(user, ["confirm"])) == []
    end

    test "takes the confirmation back", %{admin: admin} do
      user = user_fixture()

      assert {:ok, %User{confirmed_at: nil}} = Accounts.set_user_confirmed(admin, user, false)
      assert is_nil(Repo.get!(User, user.id).confirmed_at)
    end

    test "leaves a user who is already as asked as they are", %{admin: admin} do
      confirmed = user_fixture()
      assert {:ok, same} = Accounts.set_user_confirmed(admin, confirmed, true)
      assert same.confirmed_at == confirmed.confirmed_at

      unconfirmed = unconfirmed_user_fixture()

      assert {:ok, %User{confirmed_at: nil}} =
               Accounts.set_user_confirmed(admin, unconfirmed, false)
    end

    # An unconfirmed user cannot log in: nobody takes their own confirmation
    # back, whoever else is an admin. It goes by who the two users are, not
    # by the structs passed in.
    test "refuses to take the confirmation back from oneself", %{admin: admin} do
      _another_admin = admin_fixture()

      assert Accounts.set_user_confirmed(admin, admin, false) == {:error, :own_account}

      assert Accounts.set_user_confirmed(admin, Repo.get!(User, admin.id), false) ==
               {:error, :own_account}

      assert Repo.get!(User, admin.id).confirmed_at
    end

    test "lets a user confirm themselves again, which changes nothing", %{admin: admin} do
      assert {:ok, same} = Accounts.set_user_confirmed(admin, admin, true)
      assert same.confirmed_at == admin.confirmed_at
    end

    # An admin may take it back from another, the only other one included,
    # while they stay confirmed themselves: a confirmed admin remains.
    test "lets a confirmed admin take the confirmation back from the only other admin", %{
      admin: admin
    } do
      other = admin_fixture()

      assert {:ok, %User{confirmed_at: nil}} = Accounts.set_user_confirmed(admin, other, false)
      assert Repo.get!(User, admin.id).confirmed_at
    end

    # #405. A user who is not confirmed cannot log in, so an admin who is not
    # confirmed is no admin to anyone locked out. One admin takes back the
    # other's confirmation; the other keeps the sessions they have (#401) and
    # asks the same in return, with a struct that still says they are
    # confirmed. Were it allowed, both would be admins and neither could log
    # in again.
    test "refuses to take the confirmation back from the last confirmed admin, and changes nothing",
         %{admin: admin} do
      other = admin_fixture()
      {:ok, _unconfirmed} = Accounts.set_user_confirmed(admin, other, false)

      assert Accounts.set_user_confirmed(other, admin, false) ==
               {:error, :last_confirmed_admin}

      assert Repo.get!(User, admin.id) == admin
    end

    # Only a confirmed admin counts as another: not a confirmed member, and
    # not an admin who is not confirmed.
    test "refuses it whoever else there is, short of another confirmed admin", %{admin: admin} do
      actor = unconfirmed_admin_fixture()
      user_fixture()

      assert Accounts.set_user_confirmed(actor, admin, false) == {:error, :last_confirmed_admin}
      assert Repo.get!(User, admin.id).confirmed_at
    end

    # The struct says a member; the database says the last confirmed admin.
    test "goes by the role in the database, not the role on the struct it is given", %{
      admin: admin
    } do
      other = admin_fixture()
      {:ok, _unconfirmed} = Accounts.set_user_confirmed(admin, other, false)
      stale = %{admin | role: :member}

      assert Accounts.set_user_confirmed(other, stale, false) == {:error, :last_confirmed_admin}
      assert Repo.get!(User, admin.id).confirmed_at
    end

    # Nobody is logged in at the command line or in the seed, so there is no
    # "oneself" to protect. The rule is about what the database is left
    # with, not about who asks, so the operator is held to it too (#405):
    # the command line's way out of a lockout is to confirm, which nothing
    # refuses.
    test "lets the operator confirm anyone, and take it back from anyone but the last confirmed admin",
         %{admin: admin} do
      user = unconfirmed_user_fixture()

      assert {:ok, %User{confirmed_at: %DateTime{}}} =
               Accounts.set_user_confirmed(:operator, user, true)

      assert {:ok, %User{confirmed_at: nil}} = Accounts.set_user_confirmed(:operator, user, false)

      assert Accounts.set_user_confirmed(:operator, admin, false) ==
               {:error, :last_confirmed_admin}

      other = admin_fixture()

      assert {:ok, %User{confirmed_at: nil}} =
               Accounts.set_user_confirmed(:operator, admin, false)

      assert Repo.get!(User, other.id).confirmed_at
    end

    # A database where no admin is confirmed: one from before the rule, or
    # one changed behind the context's back. The rule has nothing left to
    # keep there, and must not stand in the way of the recovery.
    test "where no admin is confirmed, the operator confirms one, and taking back what is not there is still no change",
         %{admin: admin} do
      Repo.update_all(User, set: [confirmed_at: nil])

      assert {:ok, %User{confirmed_at: nil}} =
               Accounts.set_user_confirmed(:operator, admin, false)

      assert {:ok, %User{confirmed_at: %DateTime{}}} =
               Accounts.set_user_confirmed(:operator, admin, true)

      assert Repo.get!(User, admin.id).confirmed_at
    end
  end

  # #405. The last-admin rule (#373) counted admins by role. An admin who is
  # not confirmed cannot log in, so the three functions that take an admin
  # away are also refused when the admin they would take is confirmed and no
  # other confirmed admin would remain: `{:error, :last_confirmed_admin}`.
  # Taking away the only admin there is stays `{:error, :last_admin}`, in
  # the describes for each function.
  describe "the last confirmed admin" do
    for {name, take_away} <- [
          {"update_user_role/2", quote(do: &Accounts.update_user_role(&1, :member))},
          {"update_user/2", quote(do: &Accounts.update_user(&1, %{role: :member}))},
          {"delete_user/1", quote(do: &Accounts.delete_user/1)}
        ] do
      test "#{name} refuses to take away the last confirmed admin while only unconfirmed admins would remain, and changes nothing" do
        admin = admin_fixture()
        unconfirmed_admin_fixture()
        user_fixture()

        assert unquote(take_away).(admin) == {:error, :last_confirmed_admin}
        assert Repo.get!(User, admin.id) == admin
      end

      test "#{name} goes by the confirmation in the database, not the one on the struct it is given" do
        admin = admin_fixture()
        unconfirmed_admin_fixture()
        stale = %{admin | confirmed_at: nil}

        assert unquote(take_away).(stale) == {:error, :last_confirmed_admin}
        assert Repo.get!(User, admin.id) == admin
      end

      # An unconfirmed admin is not what keeps the panel reachable, so
      # taking one away is held only to the rule that an admin remains.
      test "#{name} takes away an unconfirmed admin while another admin remains, confirmed or not" do
        [first, second] = [unconfirmed_admin_fixture(), unconfirmed_admin_fixture()]

        assert {:ok, %User{}} = unquote(take_away).(first)
        assert Repo.get!(User, second.id).role == :admin

        admin_fixture()
        third = unconfirmed_admin_fixture()

        assert {:ok, %User{}} = unquote(take_away).(third)
      end

      test "#{name} refuses to take away the only admin there is when they are unconfirmed, as the last admin" do
        only = unconfirmed_admin_fixture()
        user_fixture()

        assert unquote(take_away).(only) == {:error, :last_admin}
        assert Repo.get!(User, only.id).role == :admin
      end
    end
  end

  describe "update_user_role/2" do
    test "promotes a member" do
      member = user_fixture()

      assert {:ok, promoted} = Accounts.update_user_role(member, :admin)
      assert promoted.id == member.id
      assert promoted.role == :admin
      assert Repo.get!(User, member.id).role == :admin
    end

    test "demotes an admin while another admin remains" do
      admin = admin_fixture()
      other = admin_fixture()

      assert {:ok, demoted} = Accounts.update_user_role(admin, :member)
      assert demoted.role == :member
      assert Repo.get!(User, admin.id).role == :member
      assert Repo.get!(User, other.id).role == :admin
    end

    test "refuses to demote the last admin, and changes nothing" do
      admin = admin_fixture()
      user_fixture()

      assert Accounts.update_user_role(admin, :member) == {:error, :last_admin}
      assert Repo.get!(User, admin.id).role == :admin
    end

    test "leaves the last admin an admin when asked to make them one again" do
      admin = admin_fixture()

      assert {:ok, same} = Accounts.update_user_role(admin, :admin)
      assert same.role == :admin
    end

    # The struct says member; the database says this is the last admin.
    test "goes by the role in the database, not the role on the struct it is given" do
      admin = admin_fixture()
      stale = %{admin | role: :member}

      assert Accounts.update_user_role(stale, :member) == {:error, :last_admin}
      assert Repo.get!(User, admin.id).role == :admin
    end

    test "refuses a role that is neither member nor admin, and changes nothing" do
      member = user_fixture()

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user_role(member, :owner)
      assert errors_on(changeset).role == ["is invalid"]
      assert Repo.get!(User, member.id).role == :member
    end
  end

  describe "delete_user/1" do
    test "deletes a member" do
      member = user_fixture()

      assert {:ok, deleted} = Accounts.delete_user(member)
      assert deleted.id == member.id
      refute Repo.get(User, member.id)
    end

    test "deletes an admin while another admin remains" do
      admin = admin_fixture()
      other = admin_fixture()

      assert {:ok, _deleted} = Accounts.delete_user(admin)
      refute Repo.get(User, admin.id)
      assert Repo.get!(User, other.id).role == :admin
    end

    test "refuses to delete the last admin, and deletes nothing" do
      admin = admin_fixture()
      user_fixture()

      assert Accounts.delete_user(admin) == {:error, :last_admin}
      assert Repo.get!(User, admin.id).role == :admin
    end

    test "goes by the role in the database, not the role on the struct it is given" do
      admin = admin_fixture()
      stale = %{admin | role: :member}

      assert Accounts.delete_user(stale) == {:error, :last_admin}
      assert Repo.get(User, admin.id)
    end

    test "ends the deleted user's sessions" do
      member = user_fixture()
      {:ok, token} = Accounts.generate_user_session_token(member)
      assert Accounts.get_user_by_session_token(token)

      assert {:ok, _deleted} = Accounts.delete_user(member)
      refute Accounts.get_user_by_session_token(token)
      refute Repo.get_by(UserToken, user_id: member.id)
    end
  end

  describe "change_user_registration/2" do
    test "returns a changeset" do
      assert %Ecto.Changeset{} = changeset = Accounts.change_user_registration(%User{})
      assert Enum.sort(changeset.required) == [:email, :password, :username]
    end

    test "allows fields to be set" do
      username = unique_user_username()
      email = unique_user_email()
      password = valid_user_password()

      changeset =
        Accounts.change_user_registration(
          %User{},
          valid_user_attributes(username: username, email: email, password: password)
        )

      assert changeset.valid?
      assert get_change(changeset, :username) == username
      assert get_change(changeset, :email) == email
      assert get_change(changeset, :password) == password
      assert is_nil(get_change(changeset, :hashed_password))
    end
  end

  describe "change_user_email/2" do
    test "returns a user changeset" do
      assert %Ecto.Changeset{} = changeset = Accounts.change_user_email(%User{})
      assert changeset.required == [:email]
    end
  end

  describe "apply_user_email/3" do
    setup do
      %{user: user_fixture()}
    end

    test "requires email to change", %{user: user} do
      {:error, changeset} = Accounts.apply_user_email(user, valid_user_password(), %{})
      assert %{email: ["did not change"]} = errors_on(changeset)
    end

    test "validates email", %{user: user} do
      {:error, changeset} =
        Accounts.apply_user_email(user, valid_user_password(), %{email: "not valid"})

      assert %{email: ["must have the @ sign and no spaces"]} = errors_on(changeset)
    end

    test "validates maximum value for email for security", %{user: user} do
      too_long = String.duplicate("db", 100)

      {:error, changeset} =
        Accounts.apply_user_email(user, valid_user_password(), %{email: too_long})

      assert "should be at most 160 character(s)" in errors_on(changeset).email
    end

    test "validates email uniqueness", %{user: user} do
      %{email: email} = user_fixture()
      password = valid_user_password()

      {:error, changeset} = Accounts.apply_user_email(user, password, %{email: email})

      assert "has already been taken" in errors_on(changeset).email
    end

    test "validates current password", %{user: user} do
      {:error, changeset} =
        Accounts.apply_user_email(user, "invalid", %{email: unique_user_email()})

      assert %{current_password: ["is not valid"]} = errors_on(changeset)
    end

    # #432: the current password is checked against the struct handed in,
    # which a page read when it opened. A change since then leaves that
    # check going by a hash the database no longer holds, and the old
    # password must not mail a link to a new address.
    test "refuses a current password that is no longer the stored one", %{user: user} do
      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password set elsewhere"
        })

      {:error, changeset} =
        Accounts.apply_user_email(user, valid_user_password(), %{email: unique_user_email()})

      assert %{current_password: ["is not valid"]} = errors_on(changeset)
    end

    test "is :gone for a user who no longer exists", %{user: user} do
      Repo.delete!(user)

      assert Accounts.apply_user_email(user, valid_user_password(), %{
               email: unique_user_email()
             }) == {:error, :gone}
    end

    test "applies the email without persisting it", %{user: user} do
      email = unique_user_email()
      {:ok, user} = Accounts.apply_user_email(user, valid_user_password(), %{email: email})
      assert user.email == email
      assert Accounts.get_user!(user.id).email != email
    end
  end

  describe "deliver_user_update_email_instructions/3" do
    setup do
      %{user: user_fixture()}
    end

    test "sends token through notification", %{user: user} do
      encoded_token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(user, "current@example.com", url)
        end)

      {:ok, token} = Base.url_decode64(encoded_token, padding: false)
      assert user_token = Repo.get_by(UserToken, token: :crypto.hash(:sha256, token))
      assert user_token.user_id == user.id
      assert user_token.sent_to == user.email
      assert user_token.context == "change:current@example.com"
    end

    # #432. The link's token is the last of a user's that was written
    # without their row: a password change deletes every token they have,
    # and one stored just after that delete would outlive it. A password
    # change moves neither the address the link is issued from nor whose
    # the token is, so `update_user_email/2`'s own rechecks let it
    # through; the store is where it has to be stopped.
    test "is :stale where the password changed since the user was read, and stores nothing", %{
      user: user
    } do
      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password set elsewhere"
        })

      answer =
        Accounts.deliver_user_update_email_instructions(
          %{user | email: unique_user_email()},
          user.email,
          &"http://example.com/#{&1}"
        )

      assert answer == {:error, :stale}
      refute Repo.get_by(UserToken, user_id: user.id)
      assert_no_email_sent()
    end

    # The sequence the settings page performs, with the change landing in
    # the window between its two calls: the form is accepted while the
    # hash is still current, and the link is stored after the change has
    # deleted the user's tokens.
    test "mails no link that would outlive a password change made between the two calls", %{
      user: user
    } do
      taken = "attacker@evil.example"
      {:ok, applied} = Accounts.apply_user_email(user, valid_user_password(), %{email: taken})

      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password set elsewhere"
        })

      answer =
        Accounts.deliver_user_update_email_instructions(
          applied,
          user.email,
          &"http://example.com/#{&1}"
        )

      assert answer == {:error, :stale}
      refute Repo.get_by(UserToken, user_id: user.id)
      assert_no_email_sent()
      assert Accounts.get_user!(user.id).email == user.email
    end
  end

  describe "update_user_email/2" do
    setup do
      # Not yet confirmed, so the first test can see the change confirm them.
      user = unconfirmed_user_fixture()
      email = unique_user_email()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(%{user | email: email}, user.email, url)
        end)

      %{user: user, token: token, email: email}
    end

    test "updates the email with a valid token", %{user: user, token: token, email: email} do
      assert Accounts.update_user_email(user, token) == :ok
      changed_user = Repo.get!(User, user.id)
      assert changed_user.email != user.email
      assert changed_user.email == email
      assert changed_user.confirmed_at
      assert changed_user.confirmed_at != user.confirmed_at
      refute Repo.get_by(UserToken, user_id: user.id)
    end

    test "does not update email with invalid token", %{user: user} do
      assert Accounts.update_user_email(user, "oops") == :error
      assert Repo.get!(User, user.id).email == user.email
      assert Repo.get_by(UserToken, user_id: user.id)
    end

    test "does not update email if user email changed", %{user: user, token: token} do
      assert Accounts.update_user_email(%{user | email: "current@example.com"}, token) == :error
      assert Repo.get!(User, user.id).email == user.email
      assert Repo.get_by(UserToken, user_id: user.id)
    end

    test "does not update email if token expired", %{user: user, token: token} do
      {1, nil} = Repo.update_all(UserToken, set: [inserted_at: ~N[2020-01-01 00:00:00]])
      assert Accounts.update_user_email(user, token) == :error
      assert Repo.get!(User, user.id).email == user.email
      assert Repo.get_by(UserToken, user_id: user.id)
    end

    # A link's token is looked up by its own value and the address the
    # change was asked from, and that address can since have moved to
    # another login: an address is unique at any one time, not for ever. So
    # a token says whose it is, and only that user's own link changes their
    # address. Without the check, whoever holds a link issued for an
    # address they once had could change the login that has it now, to an
    # address of their choosing, and have it confirmed.
    test "does not update email with a token issued to another user", %{email: email} do
      moved_on = unconfirmed_user_fixture()
      had_the_address = moved_on.email

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(
            %{moved_on | email: email},
            had_the_address,
            url
          )
        end)

      {:ok, _moved} = Accounts.update_user(moved_on, %{email: unique_user_email()})
      has_it_now = unconfirmed_user_fixture(%{email: had_the_address})

      assert Accounts.update_user_email(has_it_now, token) == :error
      assert Repo.get!(User, has_it_now.id).email == had_the_address
      assert is_nil(Repo.get!(User, has_it_now.id).confirmed_at)
    end
  end

  describe "change_user_password/2" do
    test "returns a user changeset" do
      assert %Ecto.Changeset{} = changeset = Accounts.change_user_password(%User{})
      assert changeset.required == [:password]
    end

    test "allows fields to be set" do
      changeset =
        Accounts.change_user_password(%User{}, %{
          "password" => "new valid password"
        })

      assert changeset.valid?
      assert get_change(changeset, :password) == "new valid password"
      assert is_nil(get_change(changeset, :hashed_password))
    end
  end

  describe "update_user_password/3" do
    setup do
      %{user: user_fixture()}
    end

    test "validates password", %{user: user} do
      {:error, changeset} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "not valid",
          password_confirmation: "another"
        })

      assert %{
               password: ["should be at least 12 character(s)"],
               password_confirmation: ["does not match password"]
             } = errors_on(changeset)
    end

    test "validates maximum values for password for security", %{user: user} do
      too_long = String.duplicate("db", 100)

      {:error, changeset} =
        Accounts.update_user_password(user, valid_user_password(), %{password: too_long})

      assert "should be at most 72 character(s)" in errors_on(changeset).password
    end

    test "validates current password", %{user: user} do
      {:error, changeset} =
        Accounts.update_user_password(user, "invalid", %{password: valid_user_password()})

      assert %{current_password: ["is not valid"]} = errors_on(changeset)
    end

    test "updates the password", %{user: user} do
      {:ok, user} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "new valid password"
        })

      assert is_nil(user.password)
      assert Accounts.get_user_by_email_and_password(user.email, "new valid password")
    end

    # #432: the same stale check, on the form that sets the password. A
    # user who changes their password because someone else knows the old
    # one has not locked them out while that someone holds a page read
    # before the change: the old password, there, still sets a new one.
    test "refuses a current password that is no longer the stored one", %{user: user} do
      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password set elsewhere"
        })

      {:error, changeset} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password a stale page would set"
        })

      assert %{current_password: ["is not valid"]} = errors_on(changeset)
      assert Accounts.get_user_by_email_and_password(user.email, "the password set elsewhere")

      refute Accounts.get_user_by_email_and_password(
               user.email,
               "the password a stale page would set"
             )
    end

    # The stored hash is the check, so a change that set the very same
    # password still leaves a page that predates it stale: a new salt
    # gives a different hash, and the page is as out of date either way.
    test "refuses a stale struct even where the password was set to the same string", %{
      user: user
    } do
      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: valid_user_password()
        })

      {:error, changeset} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "a third valid password"
        })

      assert %{current_password: ["is not valid"]} = errors_on(changeset)
    end

    # Both refusals are the same one, so they are not said twice.
    test "says the current password is not valid once where it is both wrong and stale", %{
      user: user
    } do
      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password set elsewhere"
        })

      {:error, changeset} =
        Accounts.update_user_password(user, "not the password either", %{
          password: "a third valid password"
        })

      assert errors_on(changeset).current_password == ["is not valid"]
    end

    test "accepts the password again once the user is read afresh", %{user: user} do
      {:ok, _changed} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "the password set elsewhere"
        })

      refreshed = Accounts.get_user!(user.id)

      assert {:ok, %User{}} =
               Accounts.update_user_password(refreshed, "the password set elsewhere", %{
                 password: "a third valid password"
               })
    end

    test "deletes all tokens for the given user", %{user: user} do
      {:ok, _token} = Accounts.generate_user_session_token(user)

      {:ok, _} =
        Accounts.update_user_password(user, valid_user_password(), %{
          password: "new valid password"
        })

      refute Repo.get_by(UserToken, user_id: user.id)
    end
  end

  describe "generate_user_session_token/1" do
    setup do
      %{user: user_fixture()}
    end

    # Storing a token can fail: the user can be gone by then (#427, in "a
    # user deleted before the call"). So the token comes in `{:ok, token}`.
    test "generates a token", %{user: user} do
      assert {:ok, token} = Accounts.generate_user_session_token(user)
      assert user_token = Repo.get_by(UserToken, token: token)
      assert user_token.context == "session"

      # Creating the same token for another user should fail
      assert_raise Ecto.ConstraintError, fn ->
        Repo.insert!(%UserToken{
          token: user_token.token,
          user_id: user_fixture().id,
          context: "session"
        })
      end
    end
  end

  describe "get_user_by_session_token/1" do
    setup do
      user = user_fixture()
      {:ok, token} = Accounts.generate_user_session_token(user)
      %{user: user, token: token}
    end

    test "returns user by token", %{user: user, token: token} do
      assert session_user = Accounts.get_user_by_session_token(token)
      assert session_user.id == user.id
    end

    test "does not return user for invalid token" do
      refute Accounts.get_user_by_session_token("oops")
    end

    test "does not return user for expired token", %{token: token} do
      {1, nil} = Repo.update_all(UserToken, set: [inserted_at: ~N[2020-01-01 00:00:00]])
      refute Accounts.get_user_by_session_token(token)
    end
  end

  describe "delete_user_session_token/1" do
    test "deletes the token" do
      user = user_fixture()
      {:ok, token} = Accounts.generate_user_session_token(user)
      assert Accounts.delete_user_session_token(token) == :ok
      refute Accounts.get_user_by_session_token(token)
    end
  end

  describe "deliver_user_confirmation_instructions/2" do
    setup do
      %{user: unconfirmed_user_fixture()}
    end

    test "sends token through notification", %{user: user} do
      encoded_token =
        extract_user_token(fn url ->
          Accounts.deliver_user_confirmation_instructions(user, url)
        end)

      {:ok, token} = Base.url_decode64(encoded_token, padding: false)
      assert user_token = Repo.get_by(UserToken, token: :crypto.hash(:sha256, token))
      assert user_token.user_id == user.id
      assert user_token.sent_to == user.email
      assert user_token.context == "confirm"
    end
  end

  describe "confirm_user/1" do
    setup do
      user = unconfirmed_user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_confirmation_instructions(user, url)
        end)

      %{user: user, token: token}
    end

    test "confirms the email with a valid token", %{user: user, token: token} do
      assert {:ok, confirmed_user} = Accounts.confirm_user(token)
      assert confirmed_user.confirmed_at
      assert confirmed_user.confirmed_at != user.confirmed_at
      assert Repo.get!(User, user.id).confirmed_at
      refute Repo.get_by(UserToken, user_id: user.id)
    end

    test "does not confirm with invalid token", %{user: user} do
      assert Accounts.confirm_user("oops") == :error
      refute Repo.get!(User, user.id).confirmed_at
      assert Repo.get_by(UserToken, user_id: user.id)
    end

    test "does not confirm email if token expired", %{user: user, token: token} do
      {1, nil} = Repo.update_all(UserToken, set: [inserted_at: ~N[2020-01-01 00:00:00]])
      assert Accounts.confirm_user(token) == :error
      refute Repo.get!(User, user.id).confirmed_at
      assert Repo.get_by(UserToken, user_id: user.id)
    end
  end

  describe "deliver_user_reset_password_instructions/2" do
    setup do
      %{user: user_fixture()}
    end

    test "sends token through notification", %{user: user} do
      encoded_token =
        extract_user_token(fn url ->
          Accounts.deliver_user_reset_password_instructions(user, url)
        end)

      {:ok, token} = Base.url_decode64(encoded_token, padding: false)
      assert user_token = Repo.get_by(UserToken, token: :crypto.hash(:sha256, token))
      assert user_token.user_id == user.id
      assert user_token.sent_to == user.email
      assert user_token.context == "reset_password"
    end
  end

  describe "get_user_by_reset_password_token/1" do
    setup do
      user = user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_reset_password_instructions(user, url)
        end)

      %{user: user, token: token}
    end

    test "returns the user with valid token", %{user: %{id: id}, token: token} do
      assert %User{id: ^id} = Accounts.get_user_by_reset_password_token(token)
      assert Repo.get_by(UserToken, user_id: id)
    end

    test "does not return the user with invalid token", %{user: user} do
      refute Accounts.get_user_by_reset_password_token("oops")
      assert Repo.get_by(UserToken, user_id: user.id)
    end

    test "does not return the user if token expired", %{user: user, token: token} do
      {1, nil} = Repo.update_all(UserToken, set: [inserted_at: ~N[2020-01-01 00:00:00]])
      refute Accounts.get_user_by_reset_password_token(token)
      assert Repo.get_by(UserToken, user_id: user.id)
    end
  end

  describe "reset_user_password/3" do
    setup do
      user = user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_reset_password_instructions(user, url)
        end)

      %{user: user, token: token}
    end

    test "sets the password and deletes every token the user has", %{user: user, token: token} do
      {:ok, _session} = Accounts.generate_user_session_token(user)

      {:ok, reset} = Accounts.reset_user_password(user, token, %{password: "new valid password"})

      assert is_nil(reset.password)
      assert Accounts.get_user_by_email_and_password(user.email, "new valid password")
      refute Repo.get_by(UserToken, user_id: user.id)
    end

    test "validates the password, and leaves the link good", %{user: user, token: token} do
      {:error, changeset} =
        Accounts.reset_user_password(user, token, %{
          password: "not valid",
          password_confirmation: "another"
        })

      assert %{
               password: ["should be at least 12 character(s)"],
               password_confirmation: ["does not match password"]
             } = errors_on(changeset)

      assert Repo.get_by(UserToken, user_id: user.id)
    end

    test "refuses a token that is not even one to look up", %{user: user} do
      assert Accounts.reset_user_password(user, "not a token", %{
               password: "new valid password"
             }) == {:error, :stale}

      refute Accounts.get_user_by_email_and_password(user.email, "new valid password")
    end

    test "refuses a token that is one to look up and matches nothing", %{user: user} do
      assert Accounts.reset_user_password(user, "oops", %{password: "new valid password"}) ==
               {:error, :stale}

      refute Accounts.get_user_by_email_and_password(user.email, "new valid password")
    end

    test "refuses a link whose token has gone, as a second submit of one form does",
         %{user: user, token: token} do
      {:ok, _reset} = Accounts.reset_user_password(user, token, %{password: "new valid password"})

      assert Accounts.reset_user_password(user, token, %{password: "a third long password"}) ==
               {:error, :stale}

      assert Accounts.get_user_by_email_and_password(user.email, "new valid password")
    end

    test "refuses a link for an address the user no longer has", %{user: user, token: token} do
      {:ok, _changed} = Accounts.update_user(user, %{email: "moved-#{user.email}"})

      assert Accounts.reset_user_password(user, token, %{password: "new valid password"}) ==
               {:error, :stale}
    end
  end

  describe "set_user_password/2" do
    setup do
      %{user: user_fixture()}
    end

    test "validates password", %{user: user} do
      {:error, changeset} =
        Accounts.set_user_password(user, %{
          password: "not valid",
          password_confirmation: "another"
        })

      assert %{
               password: ["should be at least 12 character(s)"],
               password_confirmation: ["does not match password"]
             } = errors_on(changeset)
    end

    test "validates maximum values for password for security", %{user: user} do
      too_long = String.duplicate("db", 100)
      {:error, changeset} = Accounts.set_user_password(user, %{password: too_long})
      assert "should be at most 72 character(s)" in errors_on(changeset).password
    end

    test "updates the password", %{user: user} do
      {:ok, updated_user} = Accounts.set_user_password(user, %{password: "new valid password"})
      assert is_nil(updated_user.password)
      assert Accounts.get_user_by_email_and_password(user.email, "new valid password")
    end

    test "deletes all tokens for the given user", %{user: user} do
      {:ok, _token} = Accounts.generate_user_session_token(user)
      {:ok, _} = Accounts.set_user_password(user, %{password: "new valid password"})
      refute Repo.get_by(UserToken, user_id: user.id)
    end
  end

  # #427. Each of these reads a user, or is handed one that a page read
  # earlier, and then writes them, or writes a row that refers to them. A
  # user deleted before the write is answered as one who no longer exists,
  # never with the exception of a write that found nothing (an
  # `Ecto.StaleEntryError` for an update, an `Ecto.ConstraintError` for a
  # token's reference to the user):
  #
  #   * a link is no longer good: `:error`, as for a link that never was;
  #   * a change, or a token, has nobody to be for: `{:error, :gone}`;
  #   * confirming by hand raises `Ecto.NoResultsError`, as the admin
  #     panel's other changes to a login do (`update_user/2`,
  #     `delete_user/1`), and its page rescues.
  #
  # The same deletion committing while the call waits on the user is in
  # `Cake.AccountsConcurrencyPropertyTest`, and for three of the rows here
  # that is the test that pins the change, since they answered this way
  # before it. For the two link functions (`confirm_user/1`,
  # `update_user_email/2`) the link's token goes with the user, so the link
  # is refused when it is looked up, as it always was. Confirming by hand
  # always raised `Ecto.NoResultsError` for a user gone before its read.
  # Their rows are kept so that the table says what every function
  # answers. Likewise the last two
  # lines of each test hold whatever the function did, since a deletion
  # takes the user's tokens with it: they say what the database is left
  # with, not what the function left.
  describe "a user deleted before the call" do
    for {name, request, gone} <- [
          {"set_user_confirmed/3, confirming",
           quote(do: fn user -> fn -> Accounts.set_user_confirmed(:operator, user, true) end end),
           {:raised, Ecto.NoResultsError}},
          {"confirm_user/1",
           quote do
             fn user ->
               token =
                 extract_user_token(&Accounts.deliver_user_confirmation_instructions(user, &1))

               fn -> Accounts.confirm_user(token) end
             end
           end, :error},
          {"update_user_email/2",
           quote do
             fn user ->
               token =
                 extract_user_token(
                   &Accounts.deliver_user_update_email_instructions(
                     %{user | email: unique_user_email()},
                     user.email,
                     &1
                   )
                 )

               fn -> Accounts.update_user_email(user, token) end
             end
           end, :error},
          {"update_user_password/3",
           quote do
             fn user ->
               fn ->
                 Accounts.update_user_password(user, valid_user_password(), %{
                   password: "new valid password"
                 })
               end
             end
           end, {:error, :gone}},
          {"set_user_password/2",
           quote do
             fn user ->
               fn -> Accounts.set_user_password(user, %{password: "new valid password"}) end
             end
           end, {:error, :gone}},
          {"generate_user_session_token/1",
           quote(do: fn user -> fn -> Accounts.generate_user_session_token(user) end end),
           {:error, :gone}},
          {"deliver_user_confirmation_instructions/2",
           quote do
             fn user ->
               fn -> Accounts.deliver_user_confirmation_instructions(user, &"/#{&1}") end
             end
           end, {:error, :gone}},
          {"deliver_user_update_email_instructions/3",
           quote do
             fn user ->
               fn ->
                 Accounts.deliver_user_update_email_instructions(
                   %{user | email: unique_user_email()},
                   user.email,
                   &"/#{&1}"
                 )
               end
             end
           end, {:error, :gone}},
          {"deliver_user_reset_password_instructions/2",
           quote do
             fn user ->
               fn -> Accounts.deliver_user_reset_password_instructions(user, &"/#{&1}") end
             end
           end, {:error, :gone}}
        ] do
      test "#{name} answers as for a user who no longer exists, and leaves nothing behind" do
        # Unconfirmed, so that a confirmation and its instructions have
        # something to do. A link's token is made while the user exists.
        user = unconfirmed_user_fixture()
        request = unquote(request).(user)
        {:ok, _deleted} = Accounts.delete_user(user)

        assert answer(request) == unquote(Macro.escape(gone))
        refute Repo.get(User, user.id)
        refute Repo.get_by(UserToken, user_id: user.id)
      end
    end
  end

  # What a request answers, or the exception it raised, so that one table can
  # give either as the answer it expects.
  defp answer(request) do
    request.()
  rescue
    exception -> {:raised, exception.__struct__}
  end

  describe "inspect/2 for the User module" do
    test "does not include password" do
      refute inspect(%User{password: "123456"}) =~ "password: \"123456\""
    end
  end

  # The admin panel's functions (#376). `get_user!/1`, `create_user/1` and
  # `delete_user/1` have their own describes above, from before the panel.
  describe "list_users/0" do
    test "returns every user, ordered by username whatever its letter case" do
      Repo.delete_all(User)

      for username <- ["bob", "Carol", "alice"] do
        user_fixture(username: username)
      end

      assert Enum.map(Accounts.list_users(), & &1.username) == ["alice", "bob", "Carol"]
    end

    test "returns users as get_user!/1 does" do
      Repo.delete_all(User)
      user = user_fixture()

      assert Accounts.list_users() == [Accounts.get_user!(user.id)]
    end
  end

  describe "update_user/2" do
    test "changes the username, the email and the role" do
      user = user_fixture()
      username = unique_user_username()
      email = unique_user_email()

      assert {:ok, %User{} = updated} =
               Accounts.update_user(user, %{username: username, email: email, role: :admin})

      assert updated.username == username
      assert updated.email == email
      assert updated.role == :admin
      assert Accounts.get_user!(user.id) == updated
    end

    test "takes the attributes a form sends: string keys and a role as a string" do
      user = user_fixture()
      username = unique_user_username()

      assert {:ok, updated} =
               Accounts.update_user(user, %{"username" => username, "role" => "admin"})

      assert {updated.username, updated.role} == {username, :admin}
    end

    test "changes nothing else: a password or a confirmation among the attributes is ignored" do
      user = unconfirmed_user_fixture()

      assert {:ok, updated} =
               Accounts.update_user(user, %{
                 role: :admin,
                 password: "another long password",
                 confirmed_at: DateTime.utc_now(:second)
               })

      assert updated.confirmed_at == nil
      assert updated.hashed_password == user.hashed_password
      assert Accounts.get_user_by_username_and_password(user.username, valid_user_password())
      refute Accounts.get_user_by_username_and_password(user.username, "another long password")
    end

    test "holds the username to the rules registration holds it to, and changes nothing when it breaks one" do
      user = user_fixture()

      assert {:error, %Ecto.Changeset{} = changeset} =
               Accounts.update_user(user, %{username: "no spaces", role: :admin})

      assert errors_on(changeset).username == [@username_character_error]
      assert Accounts.get_user!(user.id) == user

      assert {:error, changeset} = Accounts.update_user(user, %{username: nil, role: nil})
      assert %{username: ["can't be blank"], role: ["can't be blank"]} = errors_on(changeset)
    end

    test "refuses a username another user has, whatever its letter case" do
      taken = user_fixture()
      user = user_fixture()

      assert {:error, changeset} =
               Accounts.update_user(user, %{username: String.upcase(taken.username)})

      assert errors_on(changeset).username == ["has already been taken"]
    end

    test "keeps a user's own username, in another letter case too" do
      user = user_fixture()

      assert {:ok, updated} =
               Accounts.update_user(user, %{username: String.upcase(user.username)})

      assert updated.username == String.upcase(user.username)
    end

    test "holds the email to the rules registration holds it to, and refuses one another user has" do
      taken = user_fixture()
      user = user_fixture()

      assert {:error, changeset} =
               Accounts.update_user(user, %{email: String.upcase(taken.email)})

      assert errors_on(changeset).email == ["has already been taken"]

      assert {:error, changeset} = Accounts.update_user(user, %{email: "no-at-sign"})
      assert errors_on(changeset).email == ["must have the @ sign and no spaces"]

      assert {:error, changeset} = Accounts.update_user(user, %{email: nil})
      assert errors_on(changeset).email == ["can't be blank"]

      assert Accounts.get_user!(user.id).email == user.email
    end

    # The admin vouches for the address, as for a login they create.
    test "leaves the confirmation as it was when the email changes" do
      confirmed = user_fixture()
      unconfirmed = unconfirmed_user_fixture()

      assert {:ok, %User{confirmed_at: %DateTime{}}} =
               Accounts.update_user(confirmed, %{email: unique_user_email()})

      assert {:ok, %User{confirmed_at: nil}} =
               Accounts.update_user(unconfirmed, %{email: unique_user_email()})
    end

    test "refuses a role that is neither member nor admin" do
      user = user_fixture()

      assert {:error, changeset} = Accounts.update_user(user, %{role: :owner})
      assert errors_on(changeset).role == ["is invalid"]
    end

    # The last-admin rule (#373) holds whichever function changes the role.
    test "refuses to demote the last admin, and changes nothing, the username included" do
      admin = admin_fixture()
      user_fixture()

      assert Accounts.update_user(admin, %{username: unique_user_username(), role: :member}) ==
               {:error, :last_admin}

      assert Accounts.get_user!(admin.id) == admin
    end

    test "renames the last admin, who stays an admin" do
      admin = admin_fixture()
      username = unique_user_username()

      assert {:ok, renamed} = Accounts.update_user(admin, %{username: username})
      assert {renamed.username, renamed.role} == {username, :admin}
    end

    test "demotes an admin while another admin remains" do
      admin = admin_fixture()
      admin_fixture()

      assert {:ok, demoted} = Accounts.update_user(admin, %{role: :member})
      assert demoted.role == :member
    end

    test "goes by the role in the database, not the role on the struct it is given" do
      admin = admin_fixture()
      stale = %{admin | role: :member}

      assert Accounts.update_user(stale, %{role: :member}) == {:error, :last_admin}
      assert Accounts.get_user!(admin.id).role == :admin
    end
  end

  describe "change_user/2" do
    test "returns a changeset for the username, the email and the role, and nothing else" do
      user = user_fixture()
      username = unique_user_username()

      assert %Ecto.Changeset{} = changeset = Accounts.change_user(user)
      assert changeset.changes == %{}

      email = unique_user_email()

      changeset =
        Accounts.change_user(user, %{
          username: username,
          email: email,
          role: :admin,
          password: "another long password"
        })

      assert changeset.valid?
      assert changeset.changes == %{username: username, email: email, role: :admin}
    end

    test "validates as update_user/2 does, without asking the database whether the username or the email is taken" do
      taken = user_fixture()
      user = user_fixture()

      assert errors_on(Accounts.change_user(user, %{username: "x"})).username ==
               ["should be at least 3 character(s)"]

      assert errors_on(Accounts.change_user(user, %{email: "no-at-sign"})).email ==
               ["must have the @ sign and no spaces"]

      assert Accounts.change_user(user, %{username: taken.username, email: taken.email}).valid?
    end
  end

  describe "change_user_creation/2" do
    test "returns a changeset for a new login: username, email, password and role" do
      assert %Ecto.Changeset{} = changeset = Accounts.change_user_creation(%User{})
      assert Enum.sort(changeset.required) == [:email, :password, :role, :username]
    end

    test "validates as create_user/1 does, without hashing the password or asking whether the username is taken" do
      taken = user_fixture()

      changeset =
        Accounts.change_user_creation(%User{}, %{
          username: taken.username,
          email: taken.email,
          password: valid_user_password(),
          role: :member
        })

      assert changeset.valid?
      assert get_change(changeset, :password) == valid_user_password()
      assert is_nil(get_change(changeset, :hashed_password))

      invalid = Accounts.change_user_creation(%User{}, %{username: "x", password: "short"})

      assert %{
               username: ["should be at least 3 character(s)"],
               email: ["can't be blank"],
               password: ["should be at least 12 character(s)"],
               role: ["can't be blank"]
             } = errors_on(invalid)
    end
  end
end
