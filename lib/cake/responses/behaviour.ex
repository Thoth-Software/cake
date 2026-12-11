defmodule Cake.Responses.Behaviour do
  @moduledoc """
  Contract for post-generation processing of LLM responses.

  Implementations take the raw LLM text, the indexed chunks that provided
  retrieval context, and opts, and return a `Cake.Responses.Result` struct
  containing the final display text, resolved citations, media, actions,
  and any additional assigns for the frontend.

  The return type is `Result.t()`, not a tagged tuple. The pipeline does
  not have operational failure modes — degenerate inputs produce degenerate
  but valid Results. Warnings (e.g., hallucinated citations the LLM
  invented) surface in `Result.warnings` rather than short-circuiting.
  """
  @moduledoc trace: ["SPEC-0175", "SPEC-0501"]

  alias Cake.Responses.Result

  @typedoc """
  The prompt-indexed search results the answer was generated over, numbered as
  the prompt numbered them.
  """
  @type indexed_chunks :: [{pos_integer(), Cake.Search.Result.t()}]

  @doc """
  Runs post-generation processing over the raw LLM text and the indexed
  chunks — resolve and renumber citations, rewrite markers, select media,
  extract actions, format — returning the structured
  `Cake.Responses.Result`.
  """
  @callback process(
              raw_text :: String.t(),
              indexed_chunks :: indexed_chunks(),
              opts :: keyword()
            ) :: Result.t()
end
