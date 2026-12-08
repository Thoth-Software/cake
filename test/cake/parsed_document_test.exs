defmodule Cake.ParsedDocumentTest do
  use Cake.DataCase

  alias Cake.Documents.ParsedDocuments

  describe "parsed_documents" do
    alias Cake.Documents.ParsedDocument

    import Cake.ParsedDocumentFixtures

    @invalid_attrs %{source: nil, version: nil, package: nil, url: nil}

    test "list_parsed_documents/0 returns all parsed_documents" do
      parsed_documents = parsed_documents_fixture()
      assert ParsedDocuments.list_parsed_documents() == [parsed_documents]
    end

    test "ParsedDocument.changeset/2 without text returns an error changeset" do
      # text is the embedded content; persisting a textless doc would let the
      # pipeline "embed" nothing. It must be required.
      attrs = %{
        title: "t",
        package: "p",
        version: "v",
        url: "u",
        source: "s",
        core: true
      }

      changeset = ParsedDocument.changeset(%ParsedDocument{}, attrs)
      refute changeset.valid?
      assert %{text: ["can't be blank"]} = errors_on(changeset)
    end

    test "update_parsed_documents/2 with valid data updates the parsed_documents" do
      parsed_documents = parsed_documents_fixture()

      update_attrs = %{
        title: "some updated title",
        package: "some updated package",
        version: "some updated version",
        core: false,
        url: "some updated url",
        text: "some updated text"
      }

      assert {:ok, %ParsedDocument{} = parsed_documents} =
               ParsedDocuments.update_parsed_document(parsed_documents, update_attrs)

      assert parsed_documents.title == "some updated title"
      assert parsed_documents.package == "some updated package"
      assert parsed_documents.version == "some updated version"
      assert parsed_documents.core == false
      assert parsed_documents.url == "some updated url"
      assert parsed_documents.text == "some updated text"
    end

    test "update_parsed_documents/2 with invalid data returns error changeset" do
      parsed_documents = parsed_documents_fixture()

      assert {:error, %Ecto.Changeset{}} =
               ParsedDocuments.update_parsed_document(parsed_documents, @invalid_attrs)

      assert parsed_documents == Repo.get!(ParsedDocument, parsed_documents.id)
    end
  end

  describe "parsed_doc_exists?/4" do
    import Cake.ParsedDocumentFixtures

    test "returns false when no matching record exists" do
      refute ParsedDocuments.parsed_doc_exists?("hexdocs", "1.18.0", "Enum", "Enum.map/2")
    end

    test "returns true when a record with the same natural key exists" do
      parsed_documents_fixture(%{
        source: "hexdocs",
        version: "1.18.0",
        package: "Enum",
        title: "Enum.map/2"
      })

      assert ParsedDocuments.parsed_doc_exists?("hexdocs", "1.18.0", "Enum", "Enum.map/2")
    end

    test "returns false when source differs" do
      parsed_documents_fixture(%{
        source: "hexdocs",
        version: "1.18.0",
        package: "Enum",
        title: "Enum.map/2"
      })

      refute ParsedDocuments.parsed_doc_exists?("javadocs", "1.18.0", "Enum", "Enum.map/2")
    end

    test "returns false when version differs" do
      parsed_documents_fixture(%{
        source: "hexdocs",
        version: "1.18.0",
        package: "Enum",
        title: "Enum.map/2"
      })

      refute ParsedDocuments.parsed_doc_exists?("hexdocs", "1.19.0", "Enum", "Enum.map/2")
    end

    test "returns false when package differs" do
      parsed_documents_fixture(%{
        source: "hexdocs",
        version: "1.18.0",
        package: "Enum",
        title: "Enum.map/2"
      })

      refute ParsedDocuments.parsed_doc_exists?("hexdocs", "1.18.0", "Stream", "Enum.map/2")
    end

    test "returns false when title differs" do
      parsed_documents_fixture(%{
        source: "hexdocs",
        version: "1.18.0",
        package: "Enum",
        title: "Enum.map/2"
      })

      refute ParsedDocuments.parsed_doc_exists?("hexdocs", "1.18.0", "Enum", "Enum.reduce/3")
    end
  end
end
