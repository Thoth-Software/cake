defmodule Cake.Accounts do
  @moduledoc """
  The Accounts context.
  """
  @moduledoc trace: ["SPEC-0042", "SPEC-0131", "SPEC-0132"]

  use Boundary, top_level?: true, deps: [Cake], exports: [User]

  import Ecto.Query, warn: false
  alias Cake.Repo

  alias Cake.Accounts.User
  alias Cake.Accounts.UserNotifier
  alias Cake.Accounts.UserToken

  ## Database getters

  @doc """
  Gets a user by email.

  ## Examples

      iex> get_user_by_email("foo@example.com")
      %User{}

      iex> get_user_by_email("unknown@example.com")
      nil

  """
  @doc trace: ["SPEC-0780", "SPEC-0781", "SPEC-1536"]
  @spec get_user_by_email(String.t()) :: User.t() | nil
  def get_user_by_email(email) when is_binary(email) do
    Repo.get_by(User, email: email)
  end

  @doc """
  Gets a user by email and password.

  ## Examples

      iex> get_user_by_email_and_password("foo@example.com", "correct_password")
      %User{}

      iex> get_user_by_email_and_password("foo@example.com", "invalid_password")
      nil

  """
  @doc trace: ["SPEC-1538", "SPEC-1539", "SPEC-1540"]
  @spec get_user_by_email_and_password(String.t(), String.t()) :: User.t() | nil
  def get_user_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    user = Repo.get_by(User, email: email)
    if User.valid_password?(user, password), do: user
  end

  @doc """
  Gets a user by username and password, for logging in.

  The username matches whatever its letter case. An unknown username and a
  wrong password both return `nil`, and both pay for a password check
  (`Cake.Accounts.User.valid_password?/2`), so neither the answer nor the
  time it takes says which half was wrong.

  A username Postgres cannot take as text (one with a NUL byte, or invalid
  UTF-8) is an unknown username: it returns `nil` without a query, where the
  query would raise.

  ## Examples

      iex> get_user_by_username_and_password("caleb", "correct_password")
      %User{}

      iex> get_user_by_username_and_password("CALEB", "correct_password")
      %User{}

      iex> get_user_by_username_and_password("caleb", "invalid_password")
      nil

  """
  @doc trace: ["SPEC-1541", "SPEC-1542", "SPEC-1543"]
  @spec get_user_by_username_and_password(String.t(), String.t()) :: User.t() | nil
  def get_user_by_username_and_password(username, password)
      when is_binary(username) and is_binary(password) do
    user = if text_parameter?(username), do: Repo.get_by(User, username: username)
    if User.valid_password?(user, password), do: user
  end

  # Postgres refuses a text parameter that holds a NUL byte or is not valid
  # UTF-8, with an encoding error (22021) rather than an empty result.
  defp text_parameter?(value), do: String.valid?(value) and not String.contains?(value, <<0>>)

  @doc """
  Gets a single user.

  Raises `Ecto.NoResultsError` if the User does not exist, and
  `Ecto.Query.CastError` if `id` is not a UUID.

  ## Examples

      iex> get_user!("7c2b0f6e-5d4a-4c1b-9f3e-2a1b0c9d8e7f")
      %User{}

      iex> get_user!("00000000-0000-0000-0000-000000000000")
      ** (Ecto.NoResultsError)

  """
  @doc trace: ["SPEC-1545", "SPEC-1546", "SPEC-1636"]
  @spec get_user!(binary()) :: User.t()
  def get_user!(id), do: Repo.get!(User, id)

  @doc """
  Gets a single user, or `nil`.

  `nil` is the answer for an id no user has and for a value that is not an
  id at all, so it can be handed what a request carried. It is for a caller
  that has something to say when the user is gone: the admin panel, when a
  login is deleted while a page still shows it.

  ## Examples

      iex> get_user("3f5242a5-dd9a-44ca-8316-7ecb66b4d10f")
      %User{}

      iex> get_user("not-an-id")
      nil

  """
  @doc trace: ["SPEC-1547", "SPEC-1548"]
  @spec get_user(term()) :: User.t() | nil
  def get_user(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> Repo.get(User, uuid)
      :error -> nil
    end
  end

  @doc """
  Returns every user, ordered by username whatever its letter case.

  It is the admin panel's list, and it is not paged: a Cake has as many
  users as an admin has made logins for.

  ## Examples

      iex> list_users()
      [%User{}, ...]

  """
  @doc trace: ["SPEC-1635", "SPEC-1636"]
  @spec list_users() :: [User.t()]
  def list_users do
    Repo.all(from u in User, order_by: [asc: u.username, asc: u.id])
  end

  ## User registration

  @doc """
  Registers a user.

  A username or an email that another request took a moment ago is
  `{:error, changeset}`, with "has already been taken" on the field. That
  is the answer even when the two requests were left waiting on each other
  and Postgres ended this one: it is made again, once (see `delete_user/1`,
  "Concurrency").

  ## Examples

      iex> register_user(%{field: value})
      {:ok, %User{}}

      iex> register_user(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-1515", "SPEC-1549", "SPEC-1550"]
  @spec register_user(map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def register_user(attrs) do
    changeset = User.registration_changeset(%User{role: :member}, attrs)

    retrying_a_deadlock_once(fn -> Repo.insert(changeset) end)
  end

  @doc """
  Creates a user with a role.

  This is how the first admin is made, since every admin screen needs an
  admin, and how an admin makes logins for others. Unlike `register_user/1`,
  which is the public page and always makes a member, the caller says which
  role it means: `:role` is required, as `:member` or `:admin` (or the same
  as strings).

  The username, email and password are held to the rules registration holds
  them to. The user is confirmed from the start and is sent nothing, so they
  can log in at once: log-in waits on confirmation, and where the first
  admin is made there may be no mail to confirm by.

  In a release, call it through `bin/cake rpc`; in dev, through `mix run -e`.
  Never pass the password on the command line, where it is left in the shell
  history and shown in the process list. With `mix run -e` it can come from
  the environment. Through `rpc` it has to come from standard input: the
  expression is evaluated on the running node, which does not have the
  environment of the shell that ran `rpc`. `docs/runbooks/first-admin.md` has
  both commands.

  A username or an email that another request took a moment ago is
  `{:error, changeset}`, as it is for `register_user/1`, whether or not
  the two requests were left waiting on each other.

  ## Examples

      iex> create_user(%{username: "caleb", email: "caleb@example.com", password: "a long password", role: :admin})
      {:ok, %User{}}

      iex> create_user(%{username: "caleb", email: "caleb@example.com", password: "a long password"})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-0617", "SPEC-0673", "SPEC-0738"]
  @spec create_user(map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def create_user(attrs) do
    changeset = User.creation_changeset(%User{}, attrs)

    retrying_a_deadlock_once(fn -> Repo.insert(changeset) end)
  end

  # Two requests that each claim a username and an email can be left
  # waiting on each other, and Postgres ends one of them (#435). Neither
  # chooses the order it takes the two in: an insert writes its index
  # entries in the order the indexes were made, the username first, while
  # an update writes the new row version first — which is what claims the
  # email the old version holds — and only then the index entries. So an
  # insert can hold the username and wait for the email while a rename of
  # the user who holds that email holds the email and waits for the
  # username. Neither can go on, and the one Postgres ends raises
  # `Postgrex.Error` with `40P01`, where the two not overlapping would have
  # been a plain "has already been taken".
  #
  # The one that was ended runs again. The other has committed by then (it
  # is what let this one go), so the second attempt sees the value taken
  # and says so, which is the answer a moment either way would have given.
  # A second deadlock is not a lost race but something else, and raises,
  # as every deadlock elsewhere in this module does.
  #
  # `claim` is the whole of what has to run again: the statement, or the
  # transaction around it, since a deadlock rolls that transaction back.
  # It is not the changeset, which is built once: an insert's changeset
  # asked the database about the username and the email before the winner
  # committed, so what refuses the second attempt is the unique index,
  # through the `unique_constraint/3` the changeset carries. Both say "has
  # already been taken", and building it again would hash the password a
  # second time.
  defp retrying_a_deadlock_once(claim) when is_function(claim, 0) do
    claim.()
  rescue
    error in Postgrex.Error ->
      if deadlock?(error), do: claim.(), else: reraise(error, __STACKTRACE__)
  end

  defp deadlock?(%Postgrex.Error{postgres: %{code: :deadlock_detected}}), do: true
  defp deadlock?(%Postgrex.Error{}), do: false

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking the creation of a user with a
  role, for the admin panel's form.

  It validates as `create_user/1` does, except that it does not hash the
  password and does not ask the database whether the username or the email
  is taken: it runs on every keystroke.

  ## Examples

      iex> change_user_creation(%User{})
      %Ecto.Changeset{data: %User{}}

  """
  @doc trace: ["SPEC-1652", "SPEC-1653"]
  @spec change_user_creation(User.t(), map()) :: Ecto.Changeset.t()
  def change_user_creation(%User{} = user, attrs \\ %{}) do
    User.creation_changeset(user, attrs,
      hash_password: false,
      validate_email: false,
      validate_username: false
    )
  end

  ## Confirming by hand

  @doc """
  Confirms a user's email by hand, or takes the confirmation back.

  A user cannot log in until their email is confirmed. They confirm it by
  following the mailed link (`confirm_user/1`); this is for when that is
  not possible or not wanted: mail may have nowhere to go, or an admin
  wants a user to prove the address again.

  `actor` is who is doing it: the admin, or `:operator` at the command line
  and in the seed, where nobody is logged in. Nobody takes their own
  confirmation back, since they could not log in again: that is
  `{:error, :own_account}`, and nothing changes. It goes by the two users'
  ids. Whether `actor` may do this at all is not decided here: the admin
  routes are what keep a member out.

  There is always a confirmed admin, once there is one, since an admin who
  is not confirmed cannot log in to the admin panel. Taking back the
  confirmation of the last one is refused with
  `{:error, :last_confirmed_admin}`, and nothing changes. That is so whoever
  asks, `:operator` included: the rule is about what the database is left
  with. It goes by the role and the confirmation in the database, and is
  safe when requests race: it is decided under the lock that a demotion and
  a deletion are decided under (see `delete_user/1`), so two admins cannot
  each take back the other's.

  Confirming is never refused here, and does not take that lock: it can
  only add a confirmed admin. So it is the way out, from the command line,
  for a database where no admin is confirmed (`docs/runbooks/first-admin.md`
  has the command, under "When no admin can log in").

  Confirming also drops the user's pending confirmation links. A user who
  is already as asked is returned as they are. Taking a confirmation back
  does not end the sessions the user already has (#401).

  The answer is the user as the database has them once the change is made.
  Their role is the one they have now: a demotion that committed after the
  struct passed in was read shows in it.

  Raises `Ecto.NoResultsError` if the user no longer exists, whenever they
  went. Confirming or taking back, the user is read with their row locked,
  in the transaction that changes them, so a deletion cannot come between
  the read and the write (see `delete_user/1`, "Concurrency").

  ## Examples

      iex> set_user_confirmed(admin, unconfirmed_user, true)
      {:ok, %User{}}

      iex> set_user_confirmed(admin, admin, false)
      {:error, :own_account}

      iex> set_user_confirmed(:operator, user, false)
      {:ok, %User{confirmed_at: nil}}

      iex> set_user_confirmed(:operator, the_only_confirmed_admin, false)
      {:error, :last_confirmed_admin}

  """
  @doc trace: ["SPEC-0613", "SPEC-0675", "SPEC-0676"]
  @spec set_user_confirmed(User.t() | :operator, User.t(), boolean()) ::
          {:ok, User.t()} | {:error, :own_account | :last_confirmed_admin}
  def set_user_confirmed(%User{id: id}, %User{id: id}, false), do: {:error, :own_account}

  def set_user_confirmed(actor, %User{id: id}, true)
      when is_struct(actor, User) or actor == :operator do
    Repo.transaction(fn ->
      case Repo.get!(users_for_change(), id) do
        %User{confirmed_at: nil} = current -> keep_or_roll_back(confirm(current))
        %User{confirmed_at: %DateTime{}} = current -> current
      end
    end)
  end

  def set_user_confirmed(actor, %User{} = user, false)
      when is_struct(actor, User) or actor == :operator do
    under_last_admin_rule(user, fn
      %User{confirmed_at: nil} = current ->
        {:ok, current}

      %User{confirmed_at: %DateTime{}} = current ->
        with :ok <- may_lose_confirmation(current) do
          Repo.update(Ecto.Changeset.change(current, confirmed_at: nil))
        end
    end)
  end

  ## Roles, the last admin and the last confirmed admin

  @doc """
  Changes a user's username, email and role, as an admin does from the panel.

  Nothing else is changed: a password or a confirmation among the attributes
  is ignored. (An admin sets a password with `set_user_password/2`, which
  also ends the user's sessions, and a confirmation with
  `set_user_confirmed/3`.) A changed email leaves the user confirmed or not,
  as they were: the admin vouches for the address they type, as for a login
  they create.

  The role is changed under the rule `update_user_role/2` keeps, in the same
  way: demoting the last admin is refused with `{:error, :last_admin}`, and
  demoting the last confirmed admin with `{:error, :last_confirmed_admin}`,
  and then nothing changes, the username included. The decision goes by the
  role and the confirmation in the database, and is safe when requests race
  (see `delete_user/1`).

  A username or an email that breaks a rule or is already taken, a missing
  email, or a role that is neither `:member` nor `:admin`, is
  `{:error, changeset}`. So is one that another request took a moment ago,
  even when the two were left waiting on each other and Postgres ended this
  one: the change is made again, once (see `delete_user/1`, "Concurrency").

  Raises `Ecto.NoResultsError` if the user no longer exists.

  ## Examples

      iex> update_user(user, %{username: "caleb", email: "caleb@example.com", role: :admin})
      {:ok, %User{}}

      iex> update_user(the_only_admin, %{role: :member})
      {:error, :last_admin}

      iex> update_user(user, %{username: "taken"})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-0618", "SPEC-0726", "SPEC-1637"]
  @spec update_user(User.t(), map()) ::
          {:ok, User.t()}
          | {:error, :last_admin | :last_confirmed_admin | Ecto.Changeset.t()}
  def update_user(%User{} = user, attrs) do
    retrying_a_deadlock_once(fn ->
      under_last_admin_rule(user, fn current ->
        changeset = User.update_changeset(current, attrs)

        with :ok <- may_make(changeset), do: Repo.update(changeset)
      end)
    end)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking the changes `update_user/2`
  makes, for the admin panel's form.

  It validates as `update_user/2` does, except that it does not ask the
  database whether the username or the email is taken, and knows nothing of
  the last-admin rule: those are decided when the change is made.

  ## Examples

      iex> change_user(user)
      %Ecto.Changeset{data: %User{}}

  """
  @doc trace: ["SPEC-1650", "SPEC-1651"]
  @spec change_user(User.t(), map()) :: Ecto.Changeset.t()
  def change_user(%User{} = user, attrs \\ %{}) do
    User.update_changeset(user, attrs, validate_username: false, validate_email: false)
  end

  @doc """
  Changes a user's role.

  There is always at least one admin: demoting the last one is refused with
  `{:error, :last_admin}`, and nothing changes.

  There is also always a confirmed admin, once there is one: an admin who
  is not confirmed cannot log in, so they are no admin to fall back on.
  Demoting a confirmed admin while every other admin is unconfirmed is
  refused with `{:error, :last_confirmed_admin}`, and nothing changes. An
  admin who is not confirmed is not what that rule keeps, so they can be
  demoted while any other admin remains.

  Every other change is allowed, a promotion included. A role that is
  neither `:member` nor `:admin` is `{:error, changeset}`.

  The decision goes by the user's role and confirmation in the database,
  read inside the same transaction as the change, not by those on the struct
  passed in. It is safe when requests race: see `delete_user/1` for how.

  A change that would not be allowed if it came second may be allowed if it
  comes first: asked to promote one user and demote the only admin at the
  same instant, either both happen or the demotion is refused, depending on
  which is decided first.

  Raises `Ecto.NoResultsError` if the user no longer exists.

  ## Examples

      iex> update_user_role(member, :admin)
      {:ok, %User{}}

      iex> update_user_role(the_only_admin, :member)
      {:error, :last_admin}

      iex> update_user_role(the_only_confirmed_admin, :member)
      {:error, :last_confirmed_admin}

  """
  @doc trace: ["SPEC-0726", "SPEC-0782", "SPEC-1584"]
  @spec update_user_role(User.t(), atom() | String.t()) ::
          {:ok, User.t()}
          | {:error, :last_admin | :last_confirmed_admin | Ecto.Changeset.t()}
  def update_user_role(%User{} = user, role) do
    under_last_admin_rule(user, fn current ->
      changeset = User.role_changeset(current, %{role: role})

      with :ok <- may_make(changeset), do: Repo.update(changeset)
    end)
  end

  # Whether the rule allows the change in `changeset`. Only a demotion is
  # its business: a valid change to a role other than admin. An invalid one
  # steps nowhere: it is refused as invalid, by `Repo.update/1`.
  defp may_make(%Ecto.Changeset{valid?: valid?, data: %User{} = current} = changeset) do
    if valid? and Ecto.Changeset.get_field(changeset, :role) != :admin,
      do: may_stop_being_admin(current),
      else: :ok
  end

  @doc """
  Deletes a user, and with them their sessions and other tokens.

  There is always at least one admin, and always a confirmed one once there
  is one: deleting the last admin is refused with `{:error, :last_admin}`,
  and deleting a confirmed admin while every other admin is unconfirmed with
  `{:error, :last_confirmed_admin}`, and nothing is deleted. As in
  `update_user_role/2`, the decision goes by the role and the confirmation
  in the database.

  ## Concurrency

  Two requests can each see two admins and each remove one; or one can
  demote a user whose promotion, still uncommitted when it looked, made
  them the only admin; or two admins can each take back the other's
  confirmation. All come from deciding on what was true a moment ago. So
  this function, `update_user_role/2`, `update_user/2` and the taking back
  of a confirmation (`set_user_confirmed/3`) are decided one at a time: each
  takes the same transaction-level advisory lock before it reads anything,
  and holds it until it commits or rolls back. Whatever it then reads
  (whether another admin exists, whether another confirmed one does) cannot
  be changed under it by another call to any of the four.

  It is one lock for all users, not a lock on rows, so two calls cannot wait
  on each other in a circle, and a call does not hold up anything else that
  touches another user: logging in, registering, changing a password.

  `create_user/1` does not take the lock, and neither does confirming a
  user: by hand, by the mailed link, or by the link mailed to a changed
  email address (`update_user_email/2`). Each can only add a confirmed admin,
  never remove one. For another user, the worst a race with one does is
  refuse a change that would have been allowed a moment later. For the user
  the change is about, a confirmation matters more: read as unconfirmed,
  they could be confirmed before the change is written, and the only
  confirmed admin demoted or deleted. So each of the four also locks the
  user's own row when it reads them, after the advisory lock: a confirmation
  in flight is waited for and seen, and a later one waits its turn.

  A deletion can also come while something else is being done for the user
  it deletes, by a caller that read them a moment ago or a page that read
  them when it opened. None of what follows takes the advisory lock, and
  none of it fails on a write that finds nothing to write. What writes the
  user reads them first with their row locked, in the same transaction, so
  the deletion waits for the change or the change for the deletion: a
  confirmation (by hand, or by `confirm_user/1`), a changed email
  (`update_user_email/2`), a new password (`update_user_password/3`,
  `set_user_password/2`, `reset_user_password/3`). What stores a token for
  the user has its reference to them refused: a session at log-in
  (`generate_user_session_token/1`), a mailed link (the three `deliver_*`
  functions). Each answers as it does for a user who was deleted before the
  call, which its own documentation gives: for confirming by hand, that is
  to raise `Ecto.NoResultsError`.

  A change that ends a user's links or sessions can be overtaken by one of
  them already under way. A new password deletes every token the user has,
  and an admin's edit of the email leaves the links mailed to the old
  address asking for an address that is no longer theirs. But a link was
  read before the row was locked and not looked at again, and a session was
  stored without taking the row at all, so either could be honoured after
  the change that should have ended it (#434). Each now reads again under
  the row. `confirm_user/1`, `update_user_email/2` and
  `reset_user_password/3` look the link's token up a second time inside the
  transaction that holds the lock, where no other change to that user is
  half-made: a link that has gone, or that no longer matches the user, is
  refused there. `generate_user_session_token/1` and
  `deliver_user_update_email_instructions/3` take the row before they
  write their token, and write it only while the stored password is still
  the one the caller checked: a log-in checks it to let the user in, and
  the settings page checks it to issue the link (`apply_user_email/3`).
  One of the two is second either way: a token written before the change
  goes with the user's other tokens, and one that would be written after
  it is refused. A reset or confirmation link is issued against the
  address rather than a password, so a password change has no claim on
  one asked for after it.

  One thing no lock here keeps apart is two requests that each claim a
  username and an email, since neither chooses the order it claims them
  in. A login being created takes the username index entry and then the
  email one, the order the indexes were made in. A change to a user writes
  the new row version first, which is what claims the email the old
  version holds, and only then the index entries. So a login being created
  for a free username and a just-taken email can hold the username and
  wait for the email while a rename of the user who holds that email holds
  the email and waits for the username. Neither can go on, and Postgres
  ends one of the two.

  The one it ends is made again, once: `create_user/1`, `register_user/1`,
  `update_user/2` and `update_user_email/2` each do that, the two that
  work in a transaction by running the whole of it again. The other
  request has committed by then — that is what let this one go — so the
  second attempt finds the username or the email taken and answers as it
  would have had the two not overlapped. It costs the loser the wait
  before Postgres looks for the deadlock, a second by default. A second
  deadlock is not a lost race but something else, and raises, as every
  deadlock elsewhere in this module does.

  All of this relies on two things, both true of every caller there is. The
  database runs at READ COMMITTED, Postgres's default: at REPEATABLE READ a
  call would decide on what was true before it waited for the lock, and the
  rule would not hold. And a call is not made inside a transaction of the
  caller's: one that had already read would decide the same stale way, one
  that confirmed a user and then removed another could deadlock with a
  removal of the first, and a refusal would roll the caller's transaction
  back, which then answers `{:error, :rollback}` and not the reason.

  Raises `Ecto.NoResultsError` if the user no longer exists.

  ## Examples

      iex> delete_user(member)
      {:ok, %User{}}

      iex> delete_user(the_only_admin)
      {:error, :last_admin}

      iex> delete_user(the_only_confirmed_admin)
      {:error, :last_confirmed_admin}

  """
  @doc trace: ["SPEC-0687", "SPEC-0726", "SPEC-0822"]
  @spec delete_user(User.t()) ::
          {:ok, User.t()} | {:error, :last_admin | :last_confirmed_admin}
  def delete_user(%User{} = user) do
    under_last_admin_rule(user, fn current ->
      with :ok <- may_stop_being_admin(current), do: Repo.delete(current)
    end)
  end

  # The advisory lock taken by every change that can take an admin, or a
  # confirmed admin, away: a change of role, a deletion, a confirmation
  # taken back. Any number will do, as long as nothing else in the database
  # uses it; this one is derived from a name so that it says what it is
  # for. The name is from when role changes were all it covered.
  @role_changes_lock :erlang.phash2("cake:accounts:role_changes")

  # Runs `change` in a transaction that holds the role-changes lock, so that
  # it is the only such change in flight. `change` gets the user as the
  # database has them now, and answers `{:ok, user}` to keep what it did or
  # `{:error, reason}` to roll it back. What it asks of the rule
  # (`may_stop_being_admin/1`, `may_lose_confirmation/1`) it has to ask in
  # here, where the answer cannot change under it.
  #
  # The lock comes first, before anything is read: a statement run after it
  # is granted sees every such change that committed while this call waited.
  # That is so at READ COMMITTED, which Postgres defaults to and `Cake.Repo`
  # runs at, where each statement sees what had committed when it began. At
  # REPEATABLE READ a transaction's view is fixed by its first statement,
  # here the one that waits for the lock, and the rule would decide on what
  # was true before it waited. So would a caller's own transaction that had
  # read anything before calling in. Nothing does either.
  #
  # The user is then read with their row locked, because one change that
  # matters takes no part in the lock: a confirmation. A confirmation of
  # this user still in flight is waited for, and seen; one that comes later
  # waits for this change. Without it, a user read as unconfirmed could be
  # confirmed before the change is written, and the only confirmed admin
  # demoted or deleted.
  #
  # `FOR NO KEY UPDATE` is the lock a change of role or of confirmation
  # takes anyway, and it holds up nothing that only refers to the user, as
  # a mailed link does when its token is stored. A log-in storing a session
  # takes this same lock since #434, so a change of role does hold one up,
  # for as long as the change runs. A rename, a changed email and a
  # deletion take the stronger lock when they write, as they did before the
  # row was locked here, and wait then for anyone storing a session for the
  # user.
  #
  # Nothing that locks a user's row takes the advisory lock afterwards, so
  # the two cannot wait on each other. And everything else that writes both
  # a user and their tokens writes the user first, so none can hold what a
  # deletion or a rename waits for while waiting for the row. A transaction
  # that stored a token for a user and then updated that user would: it
  # would deadlock with a deletion or a rename of them.
  defp under_last_admin_rule(%User{id: id}, change) do
    Repo.transaction(fn ->
      _ = Repo.query!("SELECT pg_advisory_xact_lock($1)", [@role_changes_lock])

      keep_or_roll_back(change.(Repo.get!(users_for_change(), id)))
    end)
  end

  # Runs `change` in a transaction, on the user as the database has them
  # now, with their row locked: for a change to one user that the rule has
  # no say in, and so takes no part in its lock. A confirmation by the
  # mailed link, a new password and a changed email are such changes. As
  # under the rule, `change` answers `{:ok, user}` to keep what it did or
  # `{:error, reason}` to roll it back. A user who no longer exists is
  # `{:error, :gone}`, and `change` is not run.
  #
  # Such a change is asked for with a user who was read earlier: by a page
  # when it opened, or from a link's token a moment ago. A deletion can
  # commit between that read and the write, and a write that finds no row
  # to write raises. With the row locked there is no in between: the
  # deletion waits for this change, or this change waits for the deletion
  # and finds the user gone.
  #
  # The lock is the one the rule's changes read the user under, for the
  # reasons given there. And as there, it is taken before any of the user's
  # tokens is touched.
  defp with_user_locked(%User{id: id}, change) do
    Repo.transaction(fn ->
      case Repo.get(users_for_change(), id) do
        %User{} = current -> keep_or_roll_back(change.(current))
        nil -> Repo.rollback(:gone)
      end
    end)
  end

  # Users as a change reads them: with their rows locked until the
  # transaction ends. `under_last_admin_rule/2` says why with this lock.
  defp users_for_change, do: lock(User, "FOR NO KEY UPDATE")

  # Inside a transaction: keeps what a change did and answers with its
  # user, or rolls the transaction back with the change's reason.
  defp keep_or_roll_back({:ok, user}), do: user
  defp keep_or_roll_back({:error, reason}), do: Repo.rollback(reason)

  # Whether `user` may be demoted or deleted: not when that leaves no admin,
  # and not when it leaves no confirmed admin where there was one. A member
  # is no admin to lose.
  defp may_stop_being_admin(%User{role: :admin, id: id} = user) do
    cond do
      not other_admin?(id) -> {:error, :last_admin}
      last_confirmed_admin?(user) -> {:error, :last_confirmed_admin}
      true -> :ok
    end
  end

  defp may_stop_being_admin(%User{}), do: :ok

  # Whether `user`'s confirmation may be taken back: they stay an admin, so
  # only the second half of the rule is asked.
  defp may_lose_confirmation(%User{} = user) do
    if last_confirmed_admin?(user), do: {:error, :last_confirmed_admin}, else: :ok
  end

  # An admin who is not confirmed is not what keeps the panel reachable, so
  # they are never the last confirmed admin, whoever else there is.
  defp last_confirmed_admin?(%User{role: :admin, confirmed_at: %DateTime{}, id: id}) do
    not other_confirmed_admin?(id)
  end

  defp last_confirmed_admin?(%User{}), do: false

  defp other_admin?(id) do
    Repo.exists?(from u in User, where: u.role == :admin and u.id != ^id)
  end

  defp other_confirmed_admin?(id) do
    Repo.exists?(
      from u in User,
        where: u.role == :admin and u.id != ^id and not is_nil(u.confirmed_at)
    )
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking user changes.

  ## Examples

      iex> change_user_registration(user)
      %Ecto.Changeset{data: %User{}}

  """
  @doc trace: ["SPEC-1595", "SPEC-1596"]
  @spec change_user_registration(User.t(), map()) :: Ecto.Changeset.t()
  def change_user_registration(%User{} = user, attrs \\ %{}) do
    User.registration_changeset(user, attrs,
      hash_password: false,
      validate_email: false,
      validate_username: false
    )
  end

  ## Settings

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the user email.

  ## Examples

      iex> change_user_email(user)
      %Ecto.Changeset{data: %User{}}

  """
  @doc trace: ["SPEC-1597"]
  @spec change_user_email(User.t(), map()) :: Ecto.Changeset.t()
  def change_user_email(user, attrs \\ %{}) do
    User.email_changeset(user, attrs, validate_email: false)
  end

  @doc """
  Emulates that the email will change without actually changing
  it in the database.

  `password` has to be the user's current password, and `user` the user
  as the database holds them: the check goes by the hash the struct
  carries, so a caller holding a user they read earlier — a settings page
  read when it opened — would be checking against a password that has
  since been changed. The stored hash is read here and has to still be
  that one; where it is not, the answer is the one a wrong password
  gets, and no link is mailed (see `update_user_password/3`, which the
  same page calls, and `delete_user/1`, "Concurrency").

  A user who no longer exists is `{:error, :gone}`.

  ## Examples

      iex> apply_user_email(user, "valid password", %{email: ...})
      {:ok, %User{}}

      iex> apply_user_email(user, "invalid password", %{email: ...})
      {:error, %Ecto.Changeset{}}

      iex> apply_user_email(user_read_before_a_password_change, "the old password", %{email: ...})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-1598", "SPEC-1599", "SPEC-1600"]
  @spec apply_user_email(User.t(), String.t(), map()) ::
          {:ok, User.t()} | {:error, :gone | Ecto.Changeset.t()}
  def apply_user_email(%User{hashed_password: checked} = user, password, attrs) do
    changeset =
      user
      |> User.email_changeset(attrs)
      |> User.validate_current_password(password)

    case Repo.get(User, user.id) do
      %User{hashed_password: ^checked} -> Ecto.Changeset.apply_action(changeset, :update)
      %User{} -> no_longer_the_current_password(changeset)
      nil -> {:error, :gone}
    end
  end

  @doc """
  Updates the user email using the given token.

  If the token matches, the user email is updated and the token is deleted.
  The confirmed_at date is also updated to the current time.

  A token that does not match is `:error`. So is a user who no longer
  exists, whether they were deleted before the call or while it was under
  way (see `delete_user/1`, "Concurrency"): the link is no longer good. So
  is a link that was good when its token was read and is not when the
  change is made, because a password change in the same instant deleted it
  or an admin gave the user another address, which would leave this link
  changing one that is no longer theirs (the same section). An
  address another request took a moment ago is `:error` as well, there
  being no changeset to carry the refusal, and that is the answer even
  when the two requests were left waiting on each other and Postgres ended
  this one: the change is made again, once (the same section).
  """
  @doc trace: ["SPEC-1605", "SPEC-1606", "SPEC-1607"]
  @spec update_user_email(User.t(), String.t()) :: :ok | :error
  def update_user_email(user, token) do
    context = "change:#{user.email}"

    with {:ok, query} <- UserToken.verify_change_email_token_query(token, context),
         %UserToken{} <- Repo.one(query),
         {:ok, _changed} <-
           retrying_a_deadlock_once(fn ->
             with_user_locked(user, &change_email_if_still_good(&1, query, context))
           end) do
      :ok
    else
      _ -> :error
    end
  end

  # The link again, under the user's row: it has to be this user's own, the
  # address it was issued from has to be the one they have now, and its
  # token has to still be there. Between the read above and this one, a
  # password change can have deleted the token, and an admin can have typed
  # another address for the user — which would leave this link changing an
  # address that is no longer theirs, to one nobody has proved is. Any of
  # the three is `:stale`, and the caller answers `:error`, as it does for
  # a link that was never good.
  #
  # Whose the token is has to be checked because a link is looked up by its
  # own value and the address the change was asked from, and an address is
  # unique at any one time, not for ever: the login that had it can have
  # moved on and another taken it. Without this, whoever holds a link
  # issued for an address they once had could change the login that has it
  # now, to an address of their choosing, and have it confirmed.
  defp change_email_if_still_good(%User{id: id} = current, query, context) do
    with true <- context == "change:#{current.email}",
         %UserToken{user_id: ^id, sent_to: email} <- Repo.one(query) do
      change_email(current, email, context)
    else
      _ -> {:error, :stale}
    end
  end

  # Changes and confirms the email of a user read with their row locked, and
  # uses up the links mailed for a change from the old address.
  defp change_email(%User{} = current, email, context) do
    changeset =
      current
      |> User.email_changeset(%{email: email})
      |> User.confirm_changeset()

    with {:ok, changed} <- Repo.update(changeset) do
      _ = Repo.delete_all(UserToken.by_user_and_contexts_query(current, [context]))
      {:ok, changed}
    end
  end

  @doc ~S"""
  Delivers the update email instructions to the given user.

  The link's token is stored first, under the user's row and only while
  their stored password is still the one `user` carries. The link is
  issued against a current password (`apply_user_email/3`), and a change
  of it in the instant between that check and this one ends every token
  the user has; a link stored just after would outlive it, and
  `update_user_email/2` would honour it, a password change moving neither
  the address a link is issued from nor whose the token is. That is
  `{:error, :stale}`.

  A user who no longer exists is `{:error, :gone}`. Either way nothing is
  stored and nothing is mailed.

  ## Examples

      iex> deliver_user_update_email_instructions(user, current_email, &url(~p"/users/settings/confirm_email/#{&1}"))
      {:ok, %Swoosh.Email{}}

      iex> deliver_user_update_email_instructions(deleted_user, current_email, &url(~p"/users/settings/confirm_email/#{&1}"))
      {:error, :gone}

  """
  @doc trace: ["SPEC-1604"]
  @spec deliver_user_update_email_instructions(User.t(), String.t(), (String.t() -> String.t())) ::
          {:ok, map()} | {:error, :gone | :stale}
  def deliver_user_update_email_instructions(%User{} = user, current_email, update_email_url_fun)
      when is_function(update_email_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "change:#{current_email}")

    with :ok <- store_token_as_checked(user, user_token) do
      UserNotifier.deliver_update_email_instructions(user, update_email_url_fun.(encoded_token))
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the user password.

  ## Examples

      iex> change_user_password(user)
      %Ecto.Changeset{data: %User{}}

  """
  @doc trace: ["SPEC-1609", "SPEC-1610"]
  @spec change_user_password(User.t(), map()) :: Ecto.Changeset.t()
  def change_user_password(user, attrs \\ %{}) do
    User.password_changeset(user, attrs, hash_password: false)
  end

  @doc """
  Updates the user password, and deletes the user's sessions and other
  tokens with it.

  `password` has to be the user's current password, and `user` the user
  as the database holds them. The check goes by the hash the struct
  carries, which a page read when it opened, so it is made good under
  the user's row: the new password is written only while the stored hash
  is still the one checked against. A password that was the current one
  when the caller read the user and is not now is `{:error, changeset}`
  with `current_password: "is not valid"`, the answer a wrong password
  gets, and nothing is written — otherwise a page left open across a
  password change would set a new one with the old, and a user who
  changed their password because someone else knew it would not have
  locked them out. A change that set the very same password still makes
  a page that predates it stale: the salt, and so the hash, is new.

  An admin setting a password checks none, and overrides whatever is
  stored: that is `set_user_password/2`.

  A user who no longer exists is `{:error, :gone}`, whether they were
  deleted before the call or while it was under way (see `delete_user/1`,
  "Concurrency").

  ## Examples

      iex> update_user_password(user, "valid password", %{password: ...})
      {:ok, %User{}}

      iex> update_user_password(user, "invalid password", %{password: ...})
      {:error, %Ecto.Changeset{}}

      iex> update_user_password(deleted_user, "valid password", %{password: ...})
      {:error, :gone}

  """
  @doc trace: ["SPEC-1611", "SPEC-1612", "SPEC-1613"]
  @spec update_user_password(User.t(), String.t(), map()) ::
          {:ok, User.t()} | {:error, :gone | Ecto.Changeset.t()}
  def update_user_password(user, password, attrs) do
    changeset =
      user
      |> User.password_changeset(attrs)
      |> User.validate_current_password(password)

    case set_password_as_checked(user, changeset) do
      {:error, :stale} -> no_longer_the_current_password(changeset)
      kept_or_refused -> kept_or_refused
    end
  end

  # `set_password/2`, for the caller who checked a current password first.
  # That check went by the hash on the user they were handed, which a page
  # read when it opened, so the lock is where it is settled: the password
  # is written only if the stored hash is still the one that was checked
  # against, and otherwise the write does not happen (#432).
  defp set_password_as_checked(%User{hashed_password: checked} = user, changeset) do
    with_user_locked(user, fn
      %User{hashed_password: ^checked} -> write_password(user, changeset)
      %User{} -> {:error, :stale}
    end)
  end

  # The password given was the stored one when the caller read the user and
  # is not now, so the check they made proves nothing. The answer is the one
  # anybody gets for a password that is not the current one, and not twice
  # over where that check had already said so.
  defp no_longer_the_current_password(%Ecto.Changeset{} = changeset) do
    changeset
    |> refuse_current_password()
    |> Ecto.Changeset.apply_action(:update)
  end

  defp refuse_current_password(%Ecto.Changeset{} = changeset) do
    case Keyword.fetch(changeset.errors, :current_password) do
      {:ok, _already_refused} -> changeset
      :error -> Ecto.Changeset.add_error(changeset, :current_password, "is not valid")
    end
  end

  # Stores the password a changeset holds, already hashed, and deletes the
  # user's sessions and other tokens with it: what the old password opened.
  # A session, or an email-change link, being written at that very moment
  # takes the same row (`store_token_as_checked/2`), so it is waited for
  # and deleted with the rest, or refused once this commits: none outlives
  # the change.
  #
  # The changeset is made, and the password hashed, before the transaction
  # opens: hashing is slow on purpose, and the user's row stays locked for
  # as long as the transaction does. So what is written is a change to the
  # user as the caller handed them in, and the lock is there only so that
  # the row cannot go before it is written.
  defp set_password(%User{} = user, %Ecto.Changeset{} = changeset) do
    with_user_locked(user, fn %User{} -> write_password(user, changeset) end)
  end

  # The write itself, in a transaction that already holds the user's row:
  # the password, and then every token the old one opened.
  defp write_password(%User{} = user, %Ecto.Changeset{} = changeset) do
    with {:ok, changed} <- Repo.update(changeset) do
      _ = Repo.delete_all(UserToken.by_user_and_contexts_query(user, :all))
      {:ok, changed}
    end
  end

  ## Session

  @doc """
  Generates a session token for the user, and stores it.

  A user who no longer exists is `{:error, :gone}`, and nothing is stored.
  They can have been deleted since the caller read them, as a log-in reads
  them to check the password, or while the token waited on their deletion.

  `user` is the user whose password the caller checked, and their stored
  password has to still be that one: a password changed in the same
  instant is `{:error, :stale}`, and no session is stored, since a session
  the old password opened must not outlive it (see `delete_user/1`,
  "Concurrency"). A caller holding a user they read earlier for some other
  reason gets the same answer, and should read them again.

  ## Examples

      iex> generate_user_session_token(user)
      {:ok, token}

      iex> generate_user_session_token(deleted_user)
      {:error, :gone}

      iex> generate_user_session_token(user_whose_password_just_changed)
      {:error, :stale}

  """
  @doc trace: ["SPEC-1616"]
  @spec generate_user_session_token(User.t()) :: {:ok, binary()} | {:error, :gone | :stale}
  def generate_user_session_token(user) do
    {token, user_token} = UserToken.build_session_token(user)

    with :ok <- store_token_as_checked(user, user_token), do: {:ok, token}
  end

  # Stores a token for a user whose stored password has to still be the one
  # the caller checked, under their row. Nothing else orders the two: the
  # reference a token makes to a user takes a lock a password change does
  # not hold, and the change's `delete_all` cannot see a row that is not
  # committed yet, so without the row here a token written in that instant
  # outlives the change that should have ended it (#434, #432). With it,
  # one of the two goes first: a token written before the change is deleted
  # with the rest, and one that would be written after it finds a hash that
  # is not the one checked, which is `{:error, :stale}` and writes nothing.
  #
  # Every token issued against a current password goes through here: the
  # session a log-in stores once it has checked one, and the link the
  # settings page mails to change an email. A reset or confirmation link
  # is issued against the address instead, and a password change has no
  # claim on one asked for after it.
  defp store_token_as_checked(%User{hashed_password: checked} = user, %UserToken{} = user_token) do
    locked =
      with_user_locked(user, fn
        %User{hashed_password: ^checked} = current ->
          with :ok <- store_token(user_token), do: {:ok, current}

        %User{} ->
          {:error, :stale}
      end)

    with {:ok, %User{}} <- locked, do: :ok
  end

  # Stores a token for a user, who can be gone by now: deleted since the
  # caller read them, or while this waited on their deletion. The token's
  # reference to them then finds nobody, and that is `{:error, :gone}`.
  defp store_token(%UserToken{} = user_token) do
    changeset =
      user_token
      |> Ecto.Changeset.change()
      |> Ecto.Changeset.foreign_key_constraint(:user_id)

    case Repo.insert(changeset) do
      {:ok, %UserToken{}} -> :ok
      {:error, %Ecto.Changeset{}} -> {:error, :gone}
    end
  end

  @doc """
  Gets the user with the given signed token.
  """
  @doc trace: ["SPEC-1617", "SPEC-1618", "SPEC-1619"]
  @spec get_user_by_session_token(binary()) :: User.t() | nil
  def get_user_by_session_token(token) do
    {:ok, query} = UserToken.verify_session_token_query(token)
    Repo.one(query)
  end

  @doc """
  Deletes the session token.
  """
  @doc trace: ["SPEC-1620"]
  @spec delete_user_session_token(binary()) :: :ok
  def delete_user_session_token(token) do
    Repo.delete_all(UserToken.by_token_and_context_query(token, "session"))
    :ok
  end

  ## Confirmation

  @doc ~S"""
  Delivers the confirmation email instructions to the given user.

  A user whose struct says they are confirmed is sent nothing:
  `{:error, :already_confirmed}`. Otherwise the link's token is stored
  first. A user who no longer exists is `{:error, :gone}`: nothing is
  stored and nothing is mailed.

  ## Examples

      iex> deliver_user_confirmation_instructions(user, &url(~p"/users/confirm/#{&1}"))
      {:ok, %Swoosh.Email{}}

      iex> deliver_user_confirmation_instructions(confirmed_user, &url(~p"/users/confirm/#{&1}"))
      {:error, :already_confirmed}

      iex> deliver_user_confirmation_instructions(deleted_user, &url(~p"/users/confirm/#{&1}"))
      {:error, :gone}

  """
  @doc trace: ["SPEC-1621"]
  @spec deliver_user_confirmation_instructions(User.t(), (String.t() -> String.t())) ::
          {:ok, map()} | {:error, :already_confirmed | :gone}
  def deliver_user_confirmation_instructions(%User{} = user, confirmation_url_fun)
      when is_function(confirmation_url_fun, 1) do
    if user.confirmed_at do
      {:error, :already_confirmed}
    else
      {encoded_token, user_token} = UserToken.build_email_token(user, "confirm")

      with :ok <- store_token(user_token) do
        UserNotifier.deliver_confirmation_instructions(user, confirmation_url_fun.(encoded_token))
      end
    end
  end

  @doc """
  Confirms a user by the given token.

  If the token matches, the user account is marked as confirmed
  and the token is deleted. The answer is the user as the database has
  them once confirmed: their role is the one they have now.

  A token that does not match is `:error`. So is a user who no longer
  exists, whether they were deleted before the call or while it was under
  way (see `delete_user/1`, "Concurrency"): the link is no longer good.

  The link has to still be good when the confirmation is written, not only
  when the token is read: a password change or another confirmation in the
  same instant deletes it, and an admin can give the user an address it was
  not sent to. Either is `:error`, and nothing is confirmed (the same
  section).
  """
  @doc trace: ["SPEC-1622", "SPEC-1623", "SPEC-1624"]
  @spec confirm_user(binary()) :: {:ok, User.t()} | :error
  def confirm_user(token) do
    with {:ok, query} <- UserToken.verify_email_token_query(token, "confirm"),
         %User{} = user <- Repo.one(query),
         {:ok, confirmed} <- with_user_locked(user, &confirm_if_still_good(&1, query)) do
      {:ok, confirmed}
    else
      _ -> :error
    end
  end

  # The link again, under the user's row. `query` finds the user only while
  # the token is there and was sent to the address they have, so running it
  # a second time answers both of the ways this link can have stopped being
  # good while the call waited: a password change or another confirmation
  # deleted the token, or an admin changed the address it was sent to.
  defp confirm_if_still_good(%User{} = current, query) do
    case Repo.one(query) do
      %User{} -> confirm(current)
      nil -> {:error, :stale}
    end
  end

  # Confirms a user read with their row locked, in the transaction that
  # holds the lock, and drops their pending confirmation links. It answers
  # with the user as the database then has them: their role is the one they
  # have now, whatever it was when the caller read them.
  defp confirm(%User{} = current) do
    with {:ok, confirmed} <- Repo.update(User.confirm_changeset(current)) do
      _ = Repo.delete_all(UserToken.by_user_and_contexts_query(current, ["confirm"]))
      {:ok, confirmed}
    end
  end

  ## Reset password

  @doc ~S"""
  Delivers the reset password email to the given user.

  The link's token is stored first. A user who no longer exists is
  `{:error, :gone}`: nothing is stored and nothing is mailed.

  ## Examples

      iex> deliver_user_reset_password_instructions(user, &url(~p"/users/reset_password/#{&1}"))
      {:ok, %Swoosh.Email{}}

      iex> deliver_user_reset_password_instructions(deleted_user, &url(~p"/users/reset_password/#{&1}"))
      {:error, :gone}

  """
  @doc trace: ["SPEC-1625"]
  @spec deliver_user_reset_password_instructions(User.t(), (String.t() -> String.t())) ::
          {:ok, map()} | {:error, :gone}
  def deliver_user_reset_password_instructions(%User{} = user, reset_password_url_fun)
      when is_function(reset_password_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "reset_password")

    with :ok <- store_token(user_token) do
      UserNotifier.deliver_reset_password_instructions(
        user,
        reset_password_url_fun.(encoded_token)
      )
    end
  end

  @doc """
  Gets the user by reset password token.

  ## Examples

      iex> get_user_by_reset_password_token("validtoken")
      %User{}

      iex> get_user_by_reset_password_token("invalidtoken")
      nil

  """
  @doc trace: ["SPEC-1626", "SPEC-1627", "SPEC-1628"]
  @spec get_user_by_reset_password_token(binary()) :: User.t() | nil
  def get_user_by_reset_password_token(token) do
    with {:ok, query} <- UserToken.verify_email_token_query(token, "reset_password"),
         %User{} = user <- Repo.one(query) do
      user
    else
      _ -> nil
    end
  end

  @doc """
  Sets a user's password, and deletes their sessions and other tokens with
  it.

  This is the admin panel's way, where there is no link to check: the admin
  types the password. A user changes their own with
  `update_user_password/3`, and follows a mailed link with
  `reset_user_password/3`.

  A user who no longer exists is `{:error, :gone}`, whether they were
  deleted before the call or while it was under way (see `delete_user/1`,
  "Concurrency").

  ## Examples

      iex> set_user_password(user, %{password: "new long password", password_confirmation: "new long password"})
      {:ok, %User{}}

      iex> set_user_password(user, %{password: "valid", password_confirmation: "not the same"})
      {:error, %Ecto.Changeset{}}

      iex> set_user_password(deleted_user, %{password: "new long password"})
      {:error, :gone}

  """
  @doc trace: ["SPEC-3199", "SPEC-0820", "SPEC-1629"]
  @spec set_user_password(User.t(), map()) ::
          {:ok, User.t()} | {:error, :gone | Ecto.Changeset.t()}
  def set_user_password(user, attrs) do
    set_password(user, User.password_changeset(user, attrs))
  end

  @doc """
  Resets the user password by the mailed link, and deletes the user's
  sessions and other tokens with it.

  `token` is the link's, as the page that opened it was given it. It is
  checked again here, under the user's row: a link that another change has
  ended by the time the form is submitted is `{:error, :stale}`, the answer
  a link that was never good gets when the page opens.

  A user who no longer exists is `{:error, :gone}`, whether they were
  deleted before the call or while it was under way (see `delete_user/1`,
  "Concurrency").

  ## Examples

      iex> reset_user_password(user, token, %{password: "new long password", password_confirmation: "new long password"})
      {:ok, %User{}}

      iex> reset_user_password(user, token, %{password: "valid", password_confirmation: "not the same"})
      {:error, %Ecto.Changeset{}}

      iex> reset_user_password(user, used_token, %{password: "new long password"})
      {:error, :stale}

  """
  @doc trace: ["SPEC-3200"]
  @spec reset_user_password(User.t(), binary(), map()) ::
          {:ok, User.t()} | {:error, :gone | :stale | Ecto.Changeset.t()}
  def reset_user_password(user, token, attrs) do
    changeset = User.password_changeset(user, attrs)

    case UserToken.verify_email_token_query(token, "reset_password") do
      {:ok, query} -> set_password_under_link(user, query, changeset)
      :error -> {:error, :stale}
    end
  end

  # The link again, under the user's row, before the password it asks for
  # is written. The page read it when it opened and writes when the form is
  # submitted, and in between another change can have ended it: a password
  # change or reset deletes every token the user has. `query` finds the
  # user only while the token is there, so a link that has been used up, or
  # ended by another change, is `{:error, :stale}` — the answer the page
  # gives for a link it would not accept when it opened.
  defp set_password_under_link(%User{} = user, query, %Ecto.Changeset{} = changeset) do
    with_user_locked(user, fn %User{id: id} ->
      case Repo.one(query) do
        %User{id: ^id} -> write_password(user, changeset)
        _ -> {:error, :stale}
      end
    end)
  end
end
