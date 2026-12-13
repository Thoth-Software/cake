defmodule Cake.Books.ParsedBook do
  @moduledoc """
  All data on a book besides the actual text, which is held in chunks.

  :metadata holds format-specific extras, e.g. PDF metadata dict, EPUB spine
  info, etc. This is better than adding a separate nullable field for every
  attribute under the sun.

  Justifications for non-obvious fields:
    :language is ISO language code, e.g. "en", "es", "fr", etc.
    :file_size is in bytes.
    :source_file_path is an object storage key (e.g. S3 key) or other path.
    :source_format is the format string the pipeline implementation writes
      ("pdf"). It names the download and feeds the by_format/2 query helper.
      Nothing matches on it: the chunking strategy is the pipeline module.
    :file_hash is for deduplication
    :total_pages is the document's page count, including pages whose text
      could not be extracted (those are logged as skipped, not dropped from
      the count, so a chunk's :page_number never exceeds it).
    :embedding_status is the book's ingestion state, written by
      Cake.Books.Pipeline: :pending once persisted, :processing while its
      chunks embed, then — after the index stage — :completed when every
      chunk was embedded and accepted by the search index, :failed
      otherwise. :completed is the only state that makes a later upload of
      the same bytes a duplicate; every other state is resumed.

  Justifications for validate_required:
    :source_file_path,      # Always have this - where the file lives
    :source_format,         # Always know the format
    :file_hash,             # Always compute for deduplication
    :file_size,             # Always available from file system
    :title,                 # Should extract this at minimum
    :word_count,            # Counted when the book is parsed
    :parsed_at,             # Set when parsing completes
    :embedding_status       # Has a default, but good to require

  Query helpers (`base_query/0` and the `by_*`, `published_*` and `parsed_*`
  composers) are `@doc false`: building blocks for the `Cake.Books` context
  modules, not part of the API.
  """
  @moduledoc trace: ["SPEC-0007", "SPEC-0012", "SPEC-0015"]

  use Cake.Schema
  use Cake.GDS

  import Ecto.Changeset
  import Ecto.Query

  # Cake.GDS callbacks

  @doc trace: ["SPEC-1683"]
  @impl Cake.GDS
  @spec collection_name() :: String.t()
  def collection_name, do: "chunks_of_books"

  @doc trace: ["SPEC-1684"]
  @impl Cake.GDS
  @spec search_fields() :: [String.t()]
  def search_fields, do: ["section_title^2", "text"]

  @doc trace: ["SPEC-0230", "SPEC-1685", "SPEC-2565"]
  @impl Cake.GDS
  @spec load_from_hits([Cake.Search.Hit.t()]) :: [struct()]
  defdelegate load_from_hits(hits), to: Cake.Books.Retrieval, as: :chunks_for_hits

  @doc trace: ["SPEC-0230", "SPEC-1686", "SPEC-1687"]
  @impl Cake.GDS
  @spec expand_with_neighbors([struct()], non_neg_integer()) :: [struct()]
  defdelegate expand_with_neighbors(chunks, offset), to: Cake.Books.Retrieval

  schema "parsed_books" do
    field :title, :string
    field :metadata, :map
    field :language, :string
    field :file_size, :integer
    field :source_file_path, :string
    field :authors, {:array, :string}
    field :source_format, :string
    field :file_hash, :string
    field :isbn, :string
    field :publisher, :string
    field :publication_date, :date
    field :total_pages, :integer
    field :word_count, :integer
    field :table_of_contents, :map
    field :parsed_at, :utc_datetime

    has_many :chunks, Cake.Books.Chunk

    field :embedding_status, Ecto.Enum,
      values: [:pending, :processing, :completed, :failed],
      default: :pending

    timestamps(type: :utc_datetime)
  end

  @typedoc """
  A persisted book row: book-level metadata for one stored binary, deduplicated
  by `file_hash` (see the moduledoc for `embedding_status`).
  """
  @type t :: %__MODULE__{
          __meta__: Ecto.Schema.Metadata.t(),
          id: Ecto.UUID.t() | nil,
          title: String.t(),
          metadata: map() | nil,
          language: String.t() | nil,
          file_size: integer(),
          source_file_path: String.t(),
          authors: [String.t()] | nil,
          source_format: String.t(),
          file_hash: String.t(),
          isbn: String.t() | nil,
          publisher: String.t() | nil,
          publication_date: Date.t() | nil,
          total_pages: integer() | nil,
          word_count: integer(),
          table_of_contents: map() | nil,
          parsed_at: DateTime.t(),
          embedding_status: :pending | :processing | :completed | :failed,
          chunks: [Cake.Books.Chunk.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @doc false
  @doc trace: ["SPEC-1688", "SPEC-1689", "SPEC-1690"]
  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(parsed_book, attrs) do
    parsed_book
    |> cast(attrs, [
      :source_file_path,
      :source_format,
      :file_hash,
      :file_size,
      :title,
      :authors,
      :isbn,
      :publisher,
      :publication_date,
      :language,
      :total_pages,
      :word_count,
      :table_of_contents,
      :metadata,
      :parsed_at,
      :embedding_status
    ])
    |> validate_required([
      :source_file_path,
      :source_format,
      :file_hash,
      :file_size,
      :title,
      :word_count,
      :parsed_at,
      :embedding_status
    ])
    |> unique_constraint(:file_hash)
    |> sanitize_text_fields()
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1691"]
  @spec base_query() :: Ecto.Query.t()
  def base_query(), do: from(c in __MODULE__)

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1692", "SPEC-1693"]
  @spec by_title(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_title(query, title) do
    from b in query, where: b.title == ^title
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1694", "SPEC-1708"]
  @spec by_language(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_language(query, language) do
    from b in query, where: b.language == ^language
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1695"]
  @spec by_file_path(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_file_path(query, file_path) do
    from b in query, where: b.source_file_path == ^file_path
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1696", "SPEC-1697"]
  @spec by_author(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_author(query, author) do
    from b in query, where: ^author in b.authors
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1698", "SPEC-1708"]
  @spec by_format(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_format(query, format) do
    from b in query, where: b.source_format == ^format
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1699"]
  @spec by_isbn(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_isbn(query, isbn) do
    from b in query, where: b.isbn == ^isbn
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1700"]
  @spec by_publisher(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_publisher(query, publisher) do
    from b in query, where: b.publisher == ^publisher
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1701"]
  @spec published_on(Ecto.Query.t(), Date.t()) :: Ecto.Query.t()
  def published_on(query, publication_date) do
    from b in query, where: b.publication_date == ^publication_date
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1702", "SPEC-1703"]
  @spec published_before(Ecto.Query.t(), Date.t()) :: Ecto.Query.t()
  def published_before(query, date) do
    from b in query, where: b.publication_date < ^date
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1704"]
  @spec published_after(Ecto.Query.t(), Date.t()) :: Ecto.Query.t()
  def published_after(query, date) do
    from b in query, where: b.publication_date > ^date
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1705"]
  @spec parsed_on(Ecto.Query.t(), DateTime.t()) :: Ecto.Query.t()
  def parsed_on(query, date) do
    from b in query, where: b.parsed_at == ^date
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1706"]
  @spec parsed_before(Ecto.Query.t(), DateTime.t()) :: Ecto.Query.t()
  def parsed_before(query, date) do
    from b in query, where: b.parsed_at < ^date
  end

  @doc false
  @doc trace: ["SPEC-0263", "SPEC-1707"]
  @spec parsed_after(Ecto.Query.t(), DateTime.t()) :: Ecto.Query.t()
  def parsed_after(query, date) do
    from b in query, where: b.parsed_at > ^date
  end
end
