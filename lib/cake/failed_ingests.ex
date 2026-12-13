defmodule Cake.FailedIngests do
  @moduledoc """
  The FailedIngests context.
  """
  @moduledoc trace: ["SPEC-0117"]

  import Ecto.Query, warn: false
  alias Cake.Repo

  alias Cake.FailedIngests.FailedIngest

  @doc """
  Returns the list of failed_ingests.

  ## Examples

      iex> list_failed_ingests()
      [%FailedIngest{}, ...]

  """
  @doc trace: ["SPEC-2144"]
  @spec list_failed_ingests() :: [FailedIngest.t()]
  def list_failed_ingests do
    Repo.all(FailedIngest)
  end

  @doc """
  Returns all non-fatal FailedIngest records recorded by one ingest run.
  """
  @doc trace: ["SPEC-0143", "SPEC-0238", "SPEC-0240"]
  @spec list_failed_ingests_for_run(Ecto.UUID.t()) :: [FailedIngest.t()]
  def list_failed_ingests_for_run(run_id) do
    Repo.all(
      from f in FailedIngest,
        where: f.run_id == ^run_id,
        where: f.pipeline_fatal == false
    )
  end

  @doc """
  Gets a single failed_ingest.

  Raises `Ecto.NoResultsError` if the Failed ingest does not exist, and
  `Ecto.Query.CastError` if `id` is not a UUID.

  ## Examples

      iex> get_failed_ingest!("7c2b0f6e-5d4a-4c1b-9f3e-2a1b0c9d8e7f")
      %FailedIngest{}

      iex> get_failed_ingest!("00000000-0000-0000-0000-000000000000")
      ** (Ecto.NoResultsError)

  """
  @doc trace: ["SPEC-2145"]
  @spec get_failed_ingest!(binary()) :: FailedIngest.t()
  def get_failed_ingest!(id), do: Repo.get!(FailedIngest, id)

  @doc """
  Creates a failed_ingest.

  ## Examples

      iex> create_failed_ingest(%{field: value})
      {:ok, %FailedIngest{}}

      iex> create_failed_ingest(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-2146", "SPEC-2147", "SPEC-2148"]
  @spec create_failed_ingest(map()) :: {:ok, FailedIngest.t()} | {:error, Ecto.Changeset.t()}
  def create_failed_ingest(attrs \\ %{}) do
    %FailedIngest{}
    |> FailedIngest.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a failed_ingest.

  ## Examples

      iex> update_failed_ingest(failed_ingest, %{field: new_value})
      {:ok, %FailedIngest{}}

      iex> update_failed_ingest(failed_ingest, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-2150", "SPEC-2151"]
  @spec update_failed_ingest(FailedIngest.t(), map()) ::
          {:ok, FailedIngest.t()} | {:error, Ecto.Changeset.t()}
  def update_failed_ingest(%FailedIngest{} = failed_ingest, attrs) do
    failed_ingest
    |> FailedIngest.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a failed_ingest.

  ## Examples

      iex> delete_failed_ingest(failed_ingest)
      {:ok, %FailedIngest{}}

      iex> delete_failed_ingest(failed_ingest)
      {:error, %Ecto.Changeset{}}

  """
  @doc trace: ["SPEC-2152"]
  @spec delete_failed_ingest(FailedIngest.t()) ::
          {:ok, FailedIngest.t()} | {:error, Ecto.Changeset.t()}
  def delete_failed_ingest(%FailedIngest{} = failed_ingest) do
    Repo.delete(failed_ingest)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking failed_ingest changes.

  ## Examples

      iex> change_failed_ingest(failed_ingest)
      %Ecto.Changeset{data: %FailedIngest{}}

  """
  @doc trace: ["SPEC-2153"]
  @spec change_failed_ingest(FailedIngest.t(), map()) :: Ecto.Changeset.t()
  def change_failed_ingest(%FailedIngest{} = failed_ingest, attrs \\ %{}) do
    FailedIngest.changeset(failed_ingest, attrs)
  end
end
