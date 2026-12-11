defmodule Cake.Responses.Result do
  @moduledoc """
  The structured value returned by `c:Cake.Responses.Behaviour.process/3`.

  Each field has a clear owner in the pipeline:

    * `raw_text` — populated on construction; never modified.
    * `final_text` — the display text after citation renumbering, marker
      rewriting, and whitespace cleanup.
    * `chunk_map` — integer index → `Cake.Citable.metadata()`. Built from
      `indexed_chunks` at the top of the pipeline.
    * `citations` — one record per cited retrieval unit (deduplicated by
      `Cake.Citable` `:id`), in order of first appearance, with both
      old_index (what the LLM wrote) and new_index (what the user sees,
      `1..K` with no gaps).
    * `media` — image items selected for display. `select_media` is
      currently a stub, so this is always empty today.
    * `actions` — download buttons, external links, etc. Currently one
      `:download` action per unique citation `source_ref`. The chat gives a
      source chip its download arrow when one matches the chip's `source_ref`.
    * `assigns` — passthrough map for tenant-specific or view-specific
      data that doesn't fit the typed fields.
    * `warnings` — non-fatal issues, structured as `{atom, term}` tuples
      for pattern-matchability. The chat reports them under the answer: the
      hallucinated citations by their count, any other kind in general terms.
  """
  @moduledoc trace: ["SPEC-0155", "SPEC-0454", "SPEC-0455"]

  @typedoc """
  One surviving citation: the index the model wrote (`old_index`), the
  renumbered index the user sees (`new_index`), and the `Cake.Citable` metadata
  it resolves to. When the model cites one unit under several indices,
  `old_index` is the index of the marker that appears first.
  """
  @type citation :: %{
          old_index: pos_integer(),
          new_index: pos_integer(),
          id: String.t(),
          label: String.t(),
          preview: String.t(),
          source_ref: String.t() | nil,
          extras: map()
        }

  @typedoc """
  An image selected for display beside the citation it belongs to. Media
  selection is a stub, so none are produced today.
  """
  @type media_item :: %{
          required(:kind) => :image,
          required(:url) => String.t(),
          required(:alt) => String.t(),
          required(:citation_index) => pos_integer()
        }

  @typedoc "A UI action derived from the citations, such as a download of a cited `source_ref`."
  @type action :: %{
          required(:kind) => :download | :external_link,
          required(:label) => String.t(),
          required(:source_ref) => String.t()
        }

  @typedoc """
  A non-fatal issue: `{:hallucinated_citation, n}` for an `[n]` marker that
  resolved to no chunk (`n` can be `0`, which no chunk map has), or another
  `{atom, term}`.
  """
  @type warning :: {:hallucinated_citation, non_neg_integer()} | {atom(), term()}

  @typedoc "The structured response; the moduledoc gives each field's owner."
  @type t :: %__MODULE__{
          raw_text: String.t(),
          final_text: String.t() | nil,
          chunk_map: map(),
          citations: [citation()],
          media: [media_item()],
          actions: [action()],
          assigns: map(),
          warnings: [warning()]
        }

  defstruct raw_text: nil,
            final_text: nil,
            chunk_map: %{},
            citations: [],
            media: [],
            actions: [],
            assigns: %{},
            warnings: []
end
