defmodule Cake.Jobs do
  @moduledoc """
  Oban background jobs.

  This module is the `Boundary` anchor for the `Cake.Jobs.*` namespace.
  """
  @moduledoc trace: ["SPEC-0032", "SPEC-0133", "SPEC-1113"]

  use Boundary, top_level?: true, deps: [Cake, Cake.Documents], exports: []
end
