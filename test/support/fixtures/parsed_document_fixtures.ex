defmodule Cake.ParsedDocumentFixtures do
  @moduledoc """
  This module defines test helpers for creating
  `Cake.Documents.ParsedDocument` entities.
  """

  @doc """
  Generate a parsed_documents.
  """
  @spec parsed_documents_fixture(map()) :: Cake.Documents.ParsedDocument.t()
  def parsed_documents_fixture(attrs \\ %{}) do
    {:ok, parsed_documents} =
      attrs
      |> Enum.into(%{
        text: "some text",
        core: true,
        title: "some title",
        package: "some package",
        url: "some url",
        version: "some version",
        source: "some source"
      })
      |> then(&Cake.Documents.ParsedDocument.changeset(%Cake.Documents.ParsedDocument{}, &1))
      |> Cake.Repo.insert()

    parsed_documents
  end
end
