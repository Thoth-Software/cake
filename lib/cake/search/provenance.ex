defmodule Cake.Search.Provenance do
  @moduledoc """
  Search conditions under which a result was discovered.

  Constructed once per search call and shared (by reference) across all
  `Search.Result` structs from that call. Denormalized onto each result
  because query decomposition and multi-index search merge results from
  heterogeneous searches into a single list — set-level grouping doesn't
  survive the merge.

  For a decomposed search, `sub_question_index` is the sub-question's
  positional key in `Cake.Decomposition.Result`'s `question_index`, so a
  result traces back to a specific sub-question by index rather than by
  string matching. That is as far as the trace goes today: `Cake.Conversation`
  stamps the fields and nothing in `lib/` reads them, a citation carries
  no provenance, and when several sub-questions surface the same unit the
  merge keeps the highest-scoring hit and only its index. For a `:self_ask` or `:ircot` resolution the model
  discovers its questions at run time — `question_index` is empty — so
  the index instead counts rounds in discovery order, zero-based:
  follow-up rounds for self-ask, reasoning/retrieval rounds for IRCoT.

  `embedding_model` is the model the query vector was embedded under, as
  the caller passed it to `Cake.Search.search_chunks_with_context/5`
  (`nil` for a search that embedded nothing). The model a *stored* vector
  came from is per record, so it lives on the retrieval unit
  (`Cake.Books.Chunk` and `Cake.Documents.ParsedDocument` both carry
  `embedding_model`); comparing the two says whether a result's vector
  score compared like with like.
  """
  @moduledoc trace: ["SPEC-0124", "SPEC-0153", "SPEC-0154"]

  @typedoc """
  The search conditions a `Cake.Search.Result` was found under; the moduledoc
  describes the decomposition fields.
  """
  @type t :: %__MODULE__{
          search_type: :keyword | :vector | :hybrid,
          query_text: String.t(),
          decomposed: boolean(),
          original_query: String.t() | nil,
          sub_question_index: non_neg_integer() | nil,
          embedding_model: String.t() | nil
        }

  @enforce_keys [:search_type, :query_text]
  defstruct [
    :search_type,
    :query_text,
    :embedding_model,
    decomposed: false,
    original_query: nil,
    sub_question_index: nil
  ]
end
