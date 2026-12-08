defmodule Cake.Documents.Hexdocs do
  @moduledoc """
  The Hexdocs context.
  """
  @moduledoc trace: ["SPEC-0063", "SPEC-0220", "SPEC-0316"]

  import Ecto.Query, warn: false
  alias Cake.Repo

  alias Cake.Documents.Hexdocs.Hexdoc

  @doc """
  Returns all hexdocs from the passed Elixir version.
  """
  @doc trace_exempt: :needs_spec
  @spec hexdocs_by_version(String.t()) :: [Hexdoc.t()]
  def hexdocs_by_version(version) do
    Hexdoc.base_query()
    |> Hexdoc.by_version(version)
    |> Repo.all()
  end

  @doc """
  Returns whether a hexdoc already exists for the given `module` and `version`.

  The `(module, version)` pair is the natural dedup key for a raw hexdoc row.
  Backed by `Repo.exists?/1`, so it is tolerant of pre-existing duplicates
  (there is no unique constraint on the pair) and never raises on a match.
  """
  @doc trace: ["SPEC-0220", "SPEC-2075", "SPEC-2216"]
  @spec hexdoc_exists?(String.t(), String.t()) :: boolean()
  def hexdoc_exists?(module, version) do
    Hexdoc.base_query()
    |> Hexdoc.by_module(module)
    |> Hexdoc.by_version(version)
    |> Repo.exists?()
  end

  @doc """
  Creates a hexdoc.

  ## Examples

      iex> create_hexdoc(%{field: value})
      {:ok, %Hexdoc{}}

      iex> create_hexdoc(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-2210", "SPEC-2211"]
  @spec create_hexdoc(map()) :: {:ok, Hexdoc.t()} | {:error, Ecto.Changeset.t()}
  def create_hexdoc(attrs \\ %{}) do
    %Hexdoc{}
    |> Hexdoc.changeset(attrs)
    |> Repo.insert(log: false)
  end
end
