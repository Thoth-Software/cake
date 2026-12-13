defmodule Cake.Embeddings do
  @moduledoc """
  Calls out to an external API to get embeddings (OpenAI today).

  Implements `Cake.Embeddings.Behaviour`, so tests substitute a Mox mock.
  The input text is embedded verbatim — callers own any preprocessing
  (the ingestion pipelines prepend a title to the text; query-time callers
  embed the question as-is). Different APIs may require or return data
  having different shapes, so each provider would get an `embed/3` clause
  of its own. There is one today, for OpenAI.
  """
  @moduledoc trace: ["SPEC-0033", "SPEC-0037", "SPEC-0040"]

  @behaviour Cake.Embeddings.Behaviour

  use Boundary, top_level?: true, deps: [Cake], exports: [Behaviour]

  @doc """
  Embeds `params.input` with the given provider and model.

  Returns `{:ok, result}` where `result` carries the provider's token
  `usage`, the optional `params.struct` passthrough, and the embedding
  vector under `attrs.embedding` — or `{:error, message}` on a transport
  or API failure.
  """
  @doc trace: ["SPEC-0171", "SPEC-0404", "SPEC-1039"]
  @impl Cake.Embeddings.Behaviour
  @spec embed(atom(), map(), String.t()) ::
          {:ok, Cake.Embeddings.Behaviour.embedding_result()} | {:error, String.t()}
  def embed(:openai, %{input: input} = params, model) do
    config = Application.get_env(:cake, __MODULE__, [])
    api_key = Keyword.fetch!(config, :openai_key)
    url = Keyword.fetch!(config, :base_url)
    # `:req_options` lets tests inject a `Req.Test` plug; empty in prod.
    req_options = Keyword.get(config, :req_options, [])

    # Later on, there should probably be multiple function heads of "embed", but
    # extract the following to its own re-used handle_response function.
    case Req.post(
           [
             url: url,
             json: %{model: model, input: input},
             auth: {:bearer, api_key}
           ] ++ req_options
         ) do
      {:ok,
       %Req.Response{
         status: 200,
         body: %{"data" => data, "usage" => usage}
       }} ->
        # Usage here refers to token usage. We really ought to store this in the
        # DB, maybe along with timestamps, service, embedding model used, and
        # then the actual embedding. All that implies an Embedding struct with
        # its own table. This, in turn, requires that we make embeddings into an
        # association instead of a field on the ParsedDocument struct.
        embedding =
          data
          |> Enum.find(fn item -> is_map(item) end)
          |> Map.get("embedding")

        attrs = %{embedding: embedding}

        {:ok, %{usage: usage, struct: Map.get(params, :struct), attrs: attrs}}

      {:ok, %Req.Response{status: code}} ->
        {:error, "#{__MODULE__}  Transport layer error: #{code}"}

      {:error, %{reason: reason}} ->
        {:error, "#{__MODULE__}  Application layer error: #{reason}"}
    end
  end
end

# SAMPLE OPENAI REQUEST
# curl https://api.openai.com/v1/embeddings \
#   -H "Authorization: Bearer $OPENAI_API_KEY" \
#   -H "Content-Type: application/json" \
#   -d '{
#     "input": "The food was delicious and the waiter...",
#     "model": "text-embedding-ada-002",
#     "encoding_format": "float"
#   }'

# SAMPLE OPENAI RESPONSE
# {
#   "object": "list",
#   "data": [
#     {
#       "object": "embedding",
#       "embedding": [
#         0.0023064255,
#         -0.009327292,
#         .... (1536 floats total for ada-002)
#         -0.0028842222,
#       ],
#       "index": 0
#     }
#   ],
#   "model": "text-embedding-ada-002",
#   "usage": {
#     "prompt_tokens": 8,
#     "total_tokens": 8
#   }
# }
