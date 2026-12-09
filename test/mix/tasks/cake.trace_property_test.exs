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

  describe "check_quotes/2" do
    @describetag :tmp_dir

    defp source_lines do
      list_of(string(:alphanumeric, min_length: 1, max_length: 40), min_length: 1, max_length: 20)
    end

    property "any run of words cut from a line of the source passes, whichever line it cites, however its spaces are laid out",
             %{tmp_dir: root} do
      check all(
              lines <- source_lines(),
              index <- integer(0..(length(lines) - 1)),
              cited <- integer(1..40),
              words <-
                list_of(string(:alphanumeric, min_length: 1, max_length: 8),
                  min_length: 1,
                  max_length: 6
                ),
              pad <- member_of([" ", "  ", "\t"])
            ) do
        line = Enum.join(words, pad)
        source = lines |> List.replace_at(index, "before " <> line <> " after") |> Enum.join("\n")
        File.write!(Path.join(root, "src.md"), source)

        register =
          "| SPEC-0001 | current | constraint |  | `src.md:#{cited}` | #{Enum.join(words, " ")} |\n"

        assert Trace.check_quotes(register, root) == %{failures: [], unchecked: []}
      end
    end

    property "a quote that is nowhere in the source fails, whichever line it cites",
             %{tmp_dir: root} do
      check all(lines <- source_lines(), cited <- integer(1..40)) do
        File.write!(Path.join(root, "src.md"), Enum.join(lines, "\n"))

        register =
          "| SPEC-0001 | current | constraint |  | `src.md:#{cited}` | not-in-the-source |\n"

        assert Trace.check_quotes(register, root).failures ==
                 [{"SPEC-0001", {:quote_not_found, "src.md"}}]
      end
    end
  end
end
