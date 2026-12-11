defmodule Cake.Documents.ParsedDocument do
  @moduledoc """
  Schema for parsed documentation chunks, used to generate embedding vectors
  and store searchable metadata in the search backend.

  Fields are tagged to indicate how they're used downstream:
  - `embedding_input`: part of what is embedded (`:title`, which the pipeline
    prepends to `:text`)
  - `text`: the body, embedded after the title and indexed for full-text
    keyword search
  - `metadata: <key>`: included in search backend metadata under the given key

  `:embedding` contains the vector generated from the title-prepended `:text`
  value used by the ingestion pipeline. It is a semantic representation and
  is not expected to decode back to the original text. `:embedding_model`
  names the model that produced it, written in the same update as the
  vector (#284); `nil` means unembedded, or embedded before the column
  existed.

  Query helpers (`base_query/0`, `by_language/2`, `by_source/2`,
  `by_version/2`) are `@doc false`: building blocks for
  `Cake.Documents.ParsedDocuments`, not part of the API.
  """
  @moduledoc trace: ["SPEC-0008", "SPEC-0011", "SPEC-0013"]

  use Cake.Schema
  use Cake.GDS

  import Ecto.Changeset

  # Cake.GDS callbacks

  @doc trace: ["SPEC-2108"]
  @impl Cake.GDS
  @spec collection_name() :: String.t()
  def collection_name, do: "docs"

  @doc trace: ["SPEC-2109"]
  @impl Cake.GDS
  @spec search_fields() :: [String.t()]
  def search_fields, do: ["title^3", "text"]

  @doc trace: ["SPEC-2110", "SPEC-2568"]
  @impl Cake.GDS
  @spec load_from_hits([Cake.Search.Hit.t()]) :: [struct()]
  defdelegate load_from_hits(hits), to: Cake.Documents.ParsedDocuments

  # expand_with_neighbors/2 inherited from `use Cake.GDS` default (identity).
  # ParsedDocument has no ordering concept.

  @derive {Jason.Encoder, except: [:__meta__]}
  schema "parsed_documents" do
    # metadata: source
    # Where it came from (hexdocs, javadocs, mozilladocs)
    field :source, :string

    # metadata: version
    # version of the language (if core) or package (if not)
    field :version, :string

    # metadata: package
    # Name of the package, which can have different names in different languages.
    # In Elixir, these are modules. In Ruby, they're gems. And so on.
    field :package, :string

    # metadata: language
    # Elixir, Python, Java, Clojure, etc
    field :language, :string

    # embedding_input + metadata
    # Name of the function/class/method/etc
    field :title, :string

    # metadata: url
    # url to the original doc
    field :url, :string

    # embedding
    # vector representation of the text
    field :embedding, {:array, :float}

    # the model that produced :embedding (nil until embedded)
    field :embedding_model, :string

    # text
    # the actual text
    field :text, :string

    # metadata: core
    # is this package part of the core language/standard library?
    field :core, :boolean, default: true

    timestamps()
  end

  @typedoc """
  A persisted documentation entry: its `title` and `text`, its provenance
  (`source`, `version`, `package`, `language`), and its embedding and the
  model that produced it, both `nil` until the embed stage writes them.
  """
  @type t :: %__MODULE__{
          __meta__: Ecto.Schema.Metadata.t(),
          id: Ecto.UUID.t() | nil,
          source: String.t(),
          version: String.t(),
          package: String.t(),
          language: String.t() | nil,
          title: String.t() | nil,
          url: String.t(),
          embedding: [float()] | nil,
          embedding_model: String.t() | nil,
          text: String.t(),
          core: boolean(),
          inserted_at: NaiveDateTime.t() | nil,
          updated_at: NaiveDateTime.t() | nil
        }

  @doc false
  @doc trace: ["SPEC-3120"]
  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(parsed_doc, attrs \\ %{}) do
    parsed_doc
    |> cast(attrs, [
      :source,
      :version,
      :package,
      :language,
      :title,
      :url,
      :embedding,
      :embedding_model,
      :text,
      :core
    ])
    |> validate_required([
      :source,
      :version,
      :package,
      :url,
      :text
    ])
    |> sanitize_text_fields()
  end

  @doc false
  @doc trace: ["SPEC-0219", "SPEC-2280"]
  @spec base_query() :: Ecto.Query.t()
  def base_query(), do: from(p in __MODULE__)

  @doc false
  @doc trace: ["SPEC-0219", "SPEC-2280"]
  @spec by_version(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_version(query, version) do
    from h in query,
      where: h.version == ^version
  end

  @doc false
  @doc trace_exempt: :needs_spec
  @spec by_language(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_language(query, language) do
    from h in query,
      where: h.language == ^language
  end

  @doc false
  @doc trace: ["SPEC-0248"]
  @spec by_source(Ecto.Query.t(), String.t()) :: Ecto.Query.t()
  def by_source(query, source) do
    from h in query,
      where: h.source == ^source
  end
end

defimpl Cake.Promptable, for: Cake.Documents.ParsedDocument do
  @moduledoc trace: ["SPEC-0276", "SPEC-1264"]
  @doc trace: ["SPEC-0276", "SPEC-1264"]
  @spec prompt_context(Cake.Documents.ParsedDocument.t()) :: String.t()
  def prompt_context(doc) do
    "Package: #{doc.package} | Function: #{doc.title}\n" <>
      "URL: #{doc.url}\n\n" <>
      doc.text
  end
end

defimpl Cake.Citable, for: Cake.Documents.ParsedDocument do
  @moduledoc trace: ["SPEC-1276"]
  @preview_length 200

  @doc trace: ["SPEC-1276"]
  @spec metadata(Cake.Documents.ParsedDocument.t()) :: Cake.Citable.metadata()
  def metadata(doc) do
    %{
      id: doc.id,
      label: "#{doc.package} — #{doc.title}",
      source_ref: doc.url,
      preview: String.slice(doc.text, 0, @preview_length),
      extras: %{
        package: doc.package,
        title: doc.title,
        version: doc.version,
        language: doc.language,
        source: doc.source
      }
    }
  end
end
