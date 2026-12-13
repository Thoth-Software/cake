defmodule CakeWeb.ChatLive.QuestionForm do
  @moduledoc """
  Embedded-schema form backing the chat question input. Validates that a
  question and a mode (`:auto` or `:manual`) are present.
  """
  @moduledoc trace: ["SPEC-0165", "SPEC-0563"]

  use Cake.Schema

  import Ecto.Changeset

  @typedoc "The chat input: the question text and the turn mode (`:auto` or `:manual`)."
  @type t :: %__MODULE__{
          question: String.t() | nil,
          mode: :auto | :manual | nil
        }

  @primary_key false
  embedded_schema do
    field :question, :string
    field :mode, Ecto.Enum, values: [:auto, :manual]
  end

  @doc """
  Casts a question submission, requires `:question` and `:mode` (`:auto` or
  `:manual`), checks the question is non-empty, and then strips NUL bytes —
  in that order, so a question made only of NUL bytes passes validation and
  comes out as `""`.
  """
  @doc trace: ["SPEC-2835", "SPEC-2836"]
  @spec changeset(map()) :: Ecto.Changeset.t()
  def changeset(attrs) do
    %__MODULE__{}
    |> cast(attrs, [:question, :mode])
    |> validate_required([:question, :mode])
    |> validate_length(:question, min: 1)
    |> sanitize_text_fields()
  end
end
