defmodule Cake.Accounts.UserNotifier do
  @moduledoc """
  Builds and delivers the transactional account emails (confirmation
  instructions, password reset, and email-update instructions) via `Cake.Mailer`.
  """
  @moduledoc trace: ["SPEC-1604", "SPEC-1621", "SPEC-1625"]

  import Swoosh.Email

  alias Cake.Mailer

  # Delivers the email using the application mailer.
  defp deliver(recipient, subject, body) do
    email =
      new()
      |> to(recipient)
      |> from({"Cake", "contact@example.com"})
      |> subject(subject)
      |> text_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  @doc """
  Deliver instructions to confirm account.
  """
  @doc trace: ["SPEC-1621"]
  @spec deliver_confirmation_instructions(%Cake.Accounts.User{}, String.t()) ::
          {:ok, Swoosh.Email.t()}
  def deliver_confirmation_instructions(user, url) do
    deliver(user.email, "Confirmation instructions", """

    ==============================

    Hi #{user.email},

    You can confirm your account by visiting the URL below:

    #{url}

    If you didn't create an account with us, please ignore this.

    ==============================
    """)
  end

  @doc """
  Deliver instructions to reset a user password.
  """
  @doc trace: ["SPEC-1625"]
  @spec deliver_reset_password_instructions(%Cake.Accounts.User{}, String.t()) ::
          {:ok, Swoosh.Email.t()}
  def deliver_reset_password_instructions(user, url) do
    deliver(user.email, "Reset password instructions", """

    ==============================

    Hi #{user.email},

    You can reset your password by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    ==============================
    """)
  end

  @doc """
  Deliver instructions to update a user email.
  """
  @doc trace: ["SPEC-1604"]
  @spec deliver_update_email_instructions(%Cake.Accounts.User{}, String.t()) ::
          {:ok, Swoosh.Email.t()}
  def deliver_update_email_instructions(user, url) do
    deliver(user.email, "Update email instructions", """

    ==============================

    Hi #{user.email},

    You can change your email by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    ==============================
    """)
  end
end
