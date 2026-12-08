defmodule Mix.Tasks.Cake.TracePropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Mix.Tasks.Cake.Trace

  @statuses [:current, :planned, :retired, :rejected]

  defp register do
    gen all(
          ids <- uniq_list_of(integer(1..9999), max_length: 50),
          statuses <- list_of(member_of(@statuses), length: length(ids))
        ) do
      ids
      |> Enum.map(&("SPEC-" <> String.pad_leading(Integer.to_string(&1), 4, "0")))
      |> Enum.zip(statuses)
      |> Map.new()
    end
  end

  defp render(fragments) do
    rows =
      for {id, status} <- fragments do
        "| #{id} | #{status} | `docs/x.md:1` | a quote with | pipes \\| in it |"
      end

    Enum.join(
      ["# Register", "", "| ID | Status | Source | Quote |", "|---|---|---|---|" | rows],
      "\n"
    )
  end

  property "a register of unique IDs renders and parses back to the same ID-to-status map" do
    check all(fragments <- register()) do
      assert Trace.parse_fragments(render(fragments)) == {:ok, fragments}
    end
  end

  property "a register that repeats any ID is refused, naming the repeated ID" do
    check all(
            fragments <- register(),
            fragments != %{},
            id <- member_of(Map.keys(fragments)),
            status <- member_of(@statuses)
          ) do
      text = render(fragments) <> "\n| #{id} | #{status} | `docs/y.md:2` | again |"

      assert Trace.parse_fragments(text) == {:error, {:duplicate_ids, [id]}}
    end
  end
end
