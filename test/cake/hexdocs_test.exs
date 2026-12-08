defmodule Cake.HexdocsTest do
  use Cake.DataCase

  alias Cake.Documents.Hexdocs

  describe "hexdocs" do
    alias Cake.Documents.Hexdocs.Hexdoc

    import Cake.HexdocsFixtures

    @invalid_attrs %{module: nil, version: nil, core: nil, url: nil, content: nil}

    test "create_hexdoc/1 with valid data creates a hexdoc" do
      valid_attrs = %{
        module: "some module",
        version: "some version",
        core: true,
        url: "some url",
        content: "some content"
      }

      assert {:ok, %Hexdoc{} = hexdoc} = Hexdocs.create_hexdoc(valid_attrs)
      assert hexdoc.module == "some module"
      assert hexdoc.version == "some version"
      assert hexdoc.core == true
      assert hexdoc.url == "some url"
      assert hexdoc.content == "some content"
    end

    test "create_hexdoc/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Hexdocs.create_hexdoc(@invalid_attrs)
    end
  end

  describe "hexdoc_exists?/2" do
    import Cake.HexdocsFixtures

    test "returns true when a hexdoc with that module and version exists" do
      hexdoc_fixture(%{module: "Enum", version: "1.18.3"})
      assert Hexdocs.hexdoc_exists?("Enum", "1.18.3")
    end

    test "returns false when no hexdoc matches" do
      refute Hexdocs.hexdoc_exists?("Enum", "1.18.3")
    end

    test "returns false when the module matches but the version differs" do
      hexdoc_fixture(%{module: "Enum", version: "1.17.0"})
      refute Hexdocs.hexdoc_exists?("Enum", "1.18.3")
    end

    test "returns false when the version matches but the module differs" do
      hexdoc_fixture(%{module: "Map", version: "1.18.3"})
      refute Hexdocs.hexdoc_exists?("Enum", "1.18.3")
    end

    test "tolerates pre-existing duplicates of the same key (the point of dupe detection)" do
      hexdoc_fixture(%{module: "Enum", version: "1.18.3"})
      hexdoc_fixture(%{module: "Enum", version: "1.18.3"})
      assert Hexdocs.hexdoc_exists?("Enum", "1.18.3")
    end
  end
end
