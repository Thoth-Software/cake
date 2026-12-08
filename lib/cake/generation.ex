defmodule Cake.Generation do
  @moduledoc """
  Behaviour contract for LLM text generation services.

  The real implementation is `Cake.Generation.OpenAI`.
  `Cake.Generation.Anthropic` is a placeholder that answers every call with
  an error. In tests: `Cake.Generation.Mock` (Mox).

  Callers receive the implementation module as an injected argument — the
  same collaborator-module pattern `Cake.Conversation` uses for its
  `embeddings`, `responses`, and `decomposition` opts.

  Implementations are responsible for:
    - HTTP transport to the LLM provider
    - Timeout and transport-layer retry policy
    - Normalizing provider-specific response shapes to `t:completion/0`
    - Translating provider-specific errors into `t:error_reason/0`

  ## TODO: LLM-specific failure modes to address post-demo

    - Truncated responses (`finish_reason: :length`): expose to caller,
      consider automatic continuation prompting.
    - Content filter refusals: currently surfaced as
      `{:error, {:content_filtered, _}}`; decide on user-facing messaging
      strategy in Conversation.
    - Empty completions: surfaced as `{:error, {:empty_response, _}}`;
      Conversation should treat as "no answer available" not a system error.
    - Rate-limit backoff: Conversation could implement exponential backoff
      on `{:error, {:rate_limited, _}}` instead of failing immediately.
  """
  @moduledoc trace: ["SPEC-0001", "SPEC-0039", "SPEC-0070"]

  use Boundary, top_level?: true, deps: [Cake], exports: [OpenAI]

  @typedoc """
  One chat message: a `role` (`"system"`, `"user"` or `"assistant"`) and its
  `content`.
  """
  @type message :: %{role: String.t(), content: String.t()}

  @typedoc "The ordered message list a completion is requested for."
  @type messages :: [message()]

  @typedoc """
  A provider model name, such as `"gpt-4o-mini"`.
  """
  @type model :: String.t()

  @typedoc "Token counts for one completion, normalized across providers."
  @type usage :: %{
          input_tokens: non_neg_integer(),
          output_tokens: non_neg_integer(),
          total_tokens: non_neg_integer()
        }

  @typedoc """
  A successful completion.

  `:finish_reason` is normalized across providers:
    - `:stop` — model produced end-of-turn naturally
    - `:length` — hit max_tokens, response may be truncated
    - `:content_filter` — provider safety filter intervened
    - `:tool_use` — model requested a tool call (not currently used)
  """
  @type completion :: %{
          text: String.t(),
          finish_reason: :stop | :length | :content_filter | :tool_use,
          usage: usage(),
          model: model()
        }

  @typedoc """
  A successful JSON-mode completion.

  Extends `t:completion/0` with `:parsed` — the decoded JSON payload, already
  validated against the caller-supplied schema.
  """
  @type json_completion :: %{
          text: String.t(),
          finish_reason: :stop | :length | :content_filter | :tool_use,
          usage: usage(),
          model: model(),
          parsed: map()
        }

  @typedoc """
  Normalized error reasons. Keeps the error space small and
  pattern-matchable so callers can decide handling without inspecting
  provider-specific error strings.
  """
  @type error_reason ::
          {:transport, term()}
          | {:timeout, non_neg_integer()}
          | {:rate_limited, retry_after :: non_neg_integer() | nil}
          | {:auth, String.t()}
          | {:http, status :: pos_integer(), body :: term()}
          | {:malformed_response, description :: String.t(), body :: term()}
          | {:malformed_json, description :: String.t(), body :: term()}
          | {:empty_response, body :: term()}
          | {:content_filtered, reason :: term()}
          | {:provider_error, String.t()}

  @typedoc """
  Options for `c:complete/3`: the per-request `:timeout` in milliseconds,
  transport `:max_retries`, and sampling `:temperature`.
  """
  @type complete_opts :: [
          timeout: non_neg_integer(),
          max_retries: non_neg_integer(),
          temperature: float()
        ]

  @typedoc """
  Options for `c:complete_json/3`. Requires `:schema` — a JSON Schema map
  describing the expected response shape.
  """
  @type json_opts :: [
          schema: map(),
          timeout: non_neg_integer(),
          max_retries: non_neg_integer(),
          temperature: float()
        ]

  @doc """
  Send a messages list to the LLM and return the completed response.

  Implementations SHOULD handle transport-layer retries internally (transient
  network failures, 5xx responses) and SHOULD NOT retry on content-filter,
  auth, or malformed-response errors.
  """
  @callback complete(messages(), model(), complete_opts()) ::
              {:ok, completion()} | {:error, error_reason()}

  @doc """
  Send a messages list to the LLM in JSON mode and return the decoded,
  schema-validated response.

  `opts` must include a `:schema` key — a JSON Schema map describing the
  expected response shape. The implementation requests JSON output from the
  provider, decodes the response, and validates it against the schema. A
  response that is not valid JSON, or that is valid JSON but does not satisfy
  the schema, is returned as `{:error, {:malformed_json, description, body}}`.

  Transport, HTTP, auth, and content errors follow the same `t:error_reason/0`
  taxonomy as `c:complete/3`.
  """
  @callback complete_json(messages(), model(), json_opts()) ::
              {:ok, json_completion()} | {:error, error_reason()}
end
