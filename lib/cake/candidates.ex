defmodule Cake.Candidates do
  @moduledoc """
  Domain-level grouping for the manual-selection UI.

  Consumes the `Cake.Search.Result` structs that `Cake.Conversation`
  broadcasts as candidates (everything above the search boundary speaks
  `Result`), groups them by document, and expands a document selection back
  into chunk ids for `Cake.Conversation.select_docs/2`.

  Document ids are strings, as `Cake.Citable`'s `source_ref` and `id` both
  are, so they round-trip cleanly through the HTML selection form, which
  always hands ids back as strings.
  """
  @moduledoc trace: ["SPEC-0130", "SPEC-0132", "SPEC-0184"]

  use Boundary, top_level?: true, deps: [Cake, Cake.Search], exports: []

  alias Cake.Citable
  alias Cake.Search.Result

  @typedoc """
  The document a candidate belongs to: its `Cake.Citable` `source_ref`, or its
  `id` when it has none.
  """
  @type doc_id :: String.t()

  @typedoc """
  Candidates grouped by document, in first-seen document order, each group in
  result order.
  """
  @type grouped :: [{doc_id(), [Result.t()]}]

  @doc """
  Groups results by document — the Citable `source_ref`, falling back to
  `id` — preserving first-seen document order and within-document result
  order.
  """
  @doc trace: ["SPEC-1125", "SPEC-1429", "SPEC-1441"]
  @spec group_by_document([Result.t()]) :: grouped()
  def group_by_document(results) when is_list(results) do
    results
    |> Enum.reduce([], fn %Result{} = result, acc ->
      doc_id = doc_id_for(result)

      case List.keyfind(acc, doc_id, 0) do
        nil -> [{doc_id, [result]} | acc]
        {^doc_id, existing} -> List.keyreplace(acc, doc_id, 0, {doc_id, [result | existing]})
      end
    end)
    |> Enum.map(fn {doc_id, results} -> {doc_id, Enum.reverse(results)} end)
    |> Enum.reverse()
  end

  @spec doc_id_for(Result.t()) :: doc_id()
  defp doc_id_for(%Result{retrieval_unit: unit}) do
    meta = Citable.metadata(unit)
    meta.source_ref || meta.id
  end

  @doc """
  Display metadata for one document's result group: a title (the first
  result's `:book_title` extra, or its label), a preview (the first result's,
  cut to 100 characters), and a page label from the group's distinct
  `:page_number` extras: `nil` for none, `"PDF page N"` for one page however
  many results are on it, and `"PDF pages MIN-MAX"` for more.

  `results` must not be empty: the title and the preview are the first
  result's.
  """
  @doc trace: ["SPEC-1127", "SPEC-1869", "SPEC-1870"]
  @spec document_metadata([Result.t(), ...]) :: %{
          title: String.t() | nil,
          preview: String.t(),
          page_label: String.t() | nil
        }
  def document_metadata(results) when is_list(results) do
    %Result{retrieval_unit: first} = hd(results)
    meta = Citable.metadata(first)

    page_numbers =
      results
      |> Enum.map(fn %Result{retrieval_unit: unit} ->
        Citable.metadata(unit).extras[:page_number]
      end)
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()
      |> Enum.sort()

    page_label =
      case page_numbers do
        [] -> nil
        [p] -> "PDF page #{p}"
        pages -> "PDF pages #{List.first(pages)}-#{List.last(pages)}"
      end

    %{
      title: meta.extras[:book_title] || meta.label,
      preview: String.slice(meta.preview, 0, 100),
      page_label: page_label
    }
  end

  @doc "Expands selected document ids into the chunk ids of every result in those groups."
  @doc trace: ["SPEC-1126", "SPEC-1433", "SPEC-1866"]
  @spec expand_to_chunk_ids([doc_id()], grouped()) :: [String.t()]
  def expand_to_chunk_ids(selected_doc_ids, grouped) do
    lookup = Map.new(grouped)

    Enum.flat_map(selected_doc_ids, fn doc_id ->
      lookup
      |> Map.get(doc_id, [])
      |> Enum.map(fn %Result{retrieval_unit: unit} -> Citable.metadata(unit).id end)
    end)
  end

  @doc "All chunk ids across every group."
  @doc trace: ["SPEC-0562", "SPEC-1126", "SPEC-1432"]
  @spec all_chunk_ids(grouped()) :: [String.t()]
  def all_chunk_ids(grouped) do
    Enum.flat_map(grouped, fn {_doc_id, results} ->
      Enum.map(results, fn %Result{retrieval_unit: unit} -> Citable.metadata(unit).id end)
    end)
  end
end
