defmodule Cake.TraceFixtures.Behaviour do
  @moduledoc """
  A behaviour of Cake's own, for `Mix.Tasks.Cake.TraceTest`: a callback of a
  behaviour inside the `:cake` app is not a framework callback, so the trace
  check still wants a trace on its implementation.
  """

  @doc "A callback the failing fixture implements without a trace."
  @callback handle(term()) :: :ok
end

defmodule Cake.TraceFixtures.Traced do
  @moduledoc """
  A module `mix cake.trace` passes: every public item is traced to a current
  or planned fragment, or falls in an approved exemption.

  `use GenServer` generates `child_spec/1` (exempt as generated), `init/1` is
  a framework callback, and `@derive Jason.Encoder` generates a protocol
  implementation no source line defines (exempt as derived).
  """
  @moduledoc trace: ["SPEC-0001"]

  use GenServer

  @derive Jason.Encoder
  defstruct [:field]

  @typedoc "The fixture struct, there to derive `Jason.Encoder` from."
  @type t :: %__MODULE__{field: term()}

  @doc "Traced to a current fragment."
  @doc trace: ["SPEC-0001"]
  @spec current() :: :ok
  def current, do: :ok

  @doc "Traced to a planned fragment."
  @doc trace: ["SPEC-0002", "SPEC-0001"]
  @spec planned() :: :ok
  def planned, do: :ok

  @doc false
  @doc trace: ["SPEC-0001"]
  @spec hidden() :: :ok
  def hidden, do: :ok

  @doc "A delegate is written in source like a `def`, so it needs a trace too."
  @doc trace: ["SPEC-0001"]
  @spec delegated(term()) :: String.t()
  defdelegate delegated(term), to: Kernel, as: :inspect

  @doc "Exempt as generator scaffolding."
  @doc trace_exempt: :scaffolding
  @spec scaffold() :: :ok
  def scaffold, do: :ok

  @doc "Exempt until its spec is written."
  @doc trace_exempt: :needs_spec
  @spec pending() :: :ok
  def pending, do: :ok

  @impl GenServer
  @spec init(term()) :: {:ok, term()}
  def init(state), do: {:ok, state}
end

defmodule Cake.TraceFixtures.Untraced do
  @moduledoc """
  A module `mix cake.trace` fails: no module trace, and one public function for
  each way an item can fail the check.
  """

  @behaviour Cake.TraceFixtures.Behaviour

  @doc "No trace and no exemption."
  @spec untraced() :: :ok
  def untraced, do: :ok

  @doc "An empty trace is no trace."
  @doc trace: []
  @spec empty() :: :ok
  def empty, do: :ok

  @doc "Names an ID the register does not have."
  @doc trace: ["SPEC-9999"]
  @spec unknown() :: :ok
  def unknown, do: :ok

  @doc "Names a retired fragment."
  @doc trace: ["SPEC-0003"]
  @spec retired() :: :ok
  def retired, do: :ok

  @doc "Names a rejected fragment, next to a current one."
  @doc trace: ["SPEC-0001", "SPEC-0004"]
  @spec rejected() :: :ok
  def rejected, do: :ok

  @doc "A trace that is not a list of IDs."
  @doc trace: "SPEC-0001"
  @spec malformed() :: :ok
  def malformed, do: :ok

  @doc "An exemption outside the approved ones."
  @doc trace_exempt: :because
  @spec bad_exemption() :: :ok
  def bad_exemption, do: :ok

  @doc "Exempt, but the IDs it names are still checked."
  @doc trace_exempt: :needs_spec
  @doc trace: ["SPEC-9999"]
  @spec exempt_with_unknown_id() :: :ok
  def exempt_with_unknown_id, do: :ok

  @impl Cake.TraceFixtures.Behaviour
  @spec handle(term()) :: :ok
  def handle(_term), do: :ok
end

defimpl String.Chars, for: Cake.TraceFixtures.Untraced do
  # Hand-written, so not exempt as derived: the module needs a trace.
  @spec to_string(term()) :: String.t()
  def to_string(_fixture), do: "untraced"
end
