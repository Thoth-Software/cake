defmodule Mix.Tasks.Cake.TraceTest do
  use ExUnit.Case, async: true

  alias Cake.TraceFixtures.BadCallbackExemption
  alias Cake.TraceFixtures.Protocol
  alias Cake.TraceFixtures.Traced
  alias Cake.TraceFixtures.Untraced
  alias Mix.Tasks.Cake.Trace

  @fragments %{
    "SPEC-0001" => :current,
    "SPEC-0002" => :planned,
    "SPEC-0003" => :retired,
    "SPEC-0004" => :rejected
  }

  defp verdicts(modules), do: modules |> Trace.check(@fragments) |> Map.new()

  describe "parse_fragments/1" do
    test "reads each row's ID and status and skips every other line" do
      register = """
      # Spec fragments

      | ID | Status | Source | Quote |
      |---|---|---|---|
      | SPEC-0001 | current | `README.md:1` | one |
      | SPEC-0002 | planned | `README.md:2` | two |

      Prose between tables. | SPEC-0005 | current | is not a row.

      | SPEC-0003 | retired | `gone.md:3` | three |
      | SPEC-0004 | rejected | `x.pdf:4` | four |
      """

      assert Trace.parse_fragments(register) == {:ok, @fragments}
    end

    test "rejects an ID that appears in two rows" do
      register = """
      | SPEC-0001 | current | `a:1` | one |
      | SPEC-0001 | retired | `a:2` | two |
      """

      assert Trace.parse_fragments(register) == {:error, {:duplicate_ids, ["SPEC-0001"]}}
    end

    test "rejects a status other than current, planned, retired and rejected" do
      assert Trace.parse_fragments("| SPEC-0001 | draft | `a:1` | one |\n") ==
               {:error, {:unknown_status, "SPEC-0001", "draft"}}
    end

    test "rejects a blank status, and one with punctuation, rather than skipping the row" do
      assert Trace.parse_fragments("| SPEC-0001 |  | `a:1` | one |\n") ==
               {:error, {:unknown_status, "SPEC-0001", ""}}

      assert Trace.parse_fragments("| SPEC-0001 | current. | `a:1` | one |\n") ==
               {:error, {:unknown_status, "SPEC-0001", "current."}}
    end

    test "parses the repository's own register, where SPEC-1327 is rejected" do
      assert {:ok, fragments} = Trace.parse_fragments(File.read!("docs/spec/fragments.md"))
      assert fragments["SPEC-0001"] == :current
      assert fragments["SPEC-1327"] == :rejected
    end
  end

  describe "check/2 on a module that passes" do
    test "traces the module and every function written in source with a current or planned ID" do
      verdicts = verdicts([Traced])

      assert verdicts[Traced] == :traced
      assert verdicts[{Traced, :current, 0}] == :traced
      assert verdicts[{Traced, :planned, 0}] == :traced
      assert verdicts[{Traced, :hidden, 0}] == :traced
      assert verdicts[{Traced, :delegated, 1}] == :traced
    end

    test "exempts a framework callback, a generated function and an item marked as scaffolding or needing spec" do
      verdicts = verdicts([Traced])

      assert verdicts[{Traced, :init, 1}] == {:exempt, :framework_callback}
      assert verdicts[{Traced, :child_spec, 1}] == {:exempt, :generated}
      assert verdicts[{Traced, :__struct__, 0}] == {:exempt, :generated}
      assert verdicts[{Traced, :scaffold, 0}] == {:exempt, :scaffolding}
      assert verdicts[{Traced, :pending, 0}] == {:exempt, :needs_spec}
    end

    test "fails nothing" do
      assert [] = for({item, {:fail, _}} <- Trace.check([Traced], @fragments), do: item)
    end

    test "exempts a protocol implementation that @derive generated" do
      derived = Jason.Encoder.Cake.TraceFixtures.Traced

      assert verdicts([derived])[derived] == {:exempt, :derived_impl}
    end
  end

  describe "check/2 on a module that fails" do
    test "fails a module with no module trace" do
      assert verdicts([Untraced])[Untraced] == {:fail, [:untraced]}
    end

    test "fails a function with no trace, or an empty one" do
      verdicts = verdicts([Untraced])

      assert verdicts[{Untraced, :untraced, 0}] == {:fail, [:untraced]}
      assert verdicts[{Untraced, :empty, 0}] == {:fail, [:untraced]}
    end

    test "fails an ID the register does not have, and a retired or rejected one" do
      verdicts = verdicts([Untraced])

      assert verdicts[{Untraced, :unknown, 0}] == {:fail, [{:unknown_id, "SPEC-9999"}]}
      assert verdicts[{Untraced, :retired, 0}] == {:fail, [{:inactive_id, "SPEC-0003", :retired}]}

      assert verdicts[{Untraced, :rejected, 0}] ==
               {:fail, [{:inactive_id, "SPEC-0004", :rejected}]}
    end

    test "fails a trace that is not a list of IDs, and an exemption outside the approved ones" do
      verdicts = verdicts([Untraced])

      assert verdicts[{Untraced, :malformed, 0}] == {:fail, [{:bad_trace, "SPEC-0001"}]}
      assert verdicts[{Untraced, :bad_exemption, 0}] == {:fail, [{:bad_exemption, :because}]}
    end

    test "checks the IDs an exempt item names" do
      assert verdicts([Untraced])[{Untraced, :exempt_with_unknown_id, 0}] ==
               {:fail, [{:unknown_id, "SPEC-9999"}]}
    end

    test "does not exempt the callback of a behaviour defined in Cake itself" do
      assert verdicts([Untraced])[{Untraced, :handle, 1}] == {:fail, [:untraced]}
    end

    test "treats a function a protocol declares as written in source, though Elixir marks it generated" do
      verdicts = verdicts([Protocol])

      assert verdicts[{Protocol, :traced, 1}] == :traced
      assert verdicts[{Protocol, :untraced, 1}] == {:fail, [:untraced]}
      assert verdicts[{Protocol, :impl_for, 1}] == {:exempt, :generated}
    end

    test "fails an operator, and a function defined with call syntax, written in source with no trace" do
      verdicts = verdicts([Untraced])

      assert verdicts[{Untraced, :<~>, 2}] == {:fail, [:untraced]}
      assert verdicts[{Untraced, :call_syntax, 0}] == {:fail, [:untraced]}
    end

    test "fails an exemption outside the approved ones on a framework callback too" do
      verdicts = verdicts([BadCallbackExemption])

      assert verdicts[{BadCallbackExemption, :init, 1}] == {:fail, [{:bad_exemption, :because}]}
      assert verdicts[{BadCallbackExemption, :call, 2}] == {:exempt, :framework_callback}
    end

    test "fails a hand-written protocol implementation with no module trace, and exempts its callback" do
      impl = String.Chars.Cake.TraceFixtures.Untraced
      verdicts = verdicts([impl])

      assert verdicts[impl] == {:fail, [:untraced]}
      assert verdicts[{impl, :to_string, 1}] == {:exempt, :framework_callback}
    end
  end

  describe "summarize/1" do
    test "counts modules and functions as traced, exempt or failing" do
      summary = [Traced, Untraced] |> Trace.check(@fragments) |> Trace.summarize()

      assert summary.modules == %{traced: 1, exempt: 0, failing: 1}
      assert summary.functions.traced == 4
      assert summary.functions.failing == 11
      assert summary.functions.exempt >= 5
    end
  end

  describe "render/1" do
    test "prints one table row per failure and the counts" do
      output = [Traced, Untraced] |> Trace.check(@fragments) |> Trace.render()

      assert output =~ "| `Cake.TraceFixtures.Untraced` | no trace |"
      assert output =~ "| `Cake.TraceFixtures.Untraced.untraced/0` | no trace |"
      assert output =~ "| `Cake.TraceFixtures.Untraced.unknown/0` | unknown ID SPEC-9999 |"
      assert output =~ "| `Cake.TraceFixtures.Untraced.retired/0` | SPEC-0003 is retired |"
      assert output =~ "Modules: 1 traced, 0 exempt, 1 failing"
      refute output =~ "Cake.TraceFixtures.Traced.current/0"
    end

    test "prints only the counts when nothing fails" do
      output = [Traced] |> Trace.check(@fragments) |> Trace.render()

      refute output =~ "| Item | Problem |"
      assert output =~ "Modules: 1 traced, 0 exempt, 0 failing"
    end
  end

  describe "check_quotes/2" do
    @describetag :tmp_dir

    defp write!(root, path, text) do
      full = Path.join(root, path)
      File.mkdir_p!(Path.dirname(full))
      File.write!(full, text)
    end

    test "passes a quote that is anywhere in its file, whatever line it cites, and one that runs across lines",
         %{tmp_dir: root} do
      write!(root, "docs/a.md", "# A\n\nThe register is the\n  single source of truth.\n")

      register = """
      | SPEC-0001 | current | constraint |  | `docs/a.md:3` | The register is |
      | SPEC-0002 | planned | constraint |  | `docs/a.md:1` | is the single source of truth. |
      | SPEC-0003 | current | constraint |  | `docs/a.md:90-99` | # A |
      """

      assert Trace.check_quotes(register, root) == %{failures: [], unchecked: []}
    end

    test "accepts a source cell that names a file and no line", %{tmp_dir: root} do
      write!(root, "a.md", "first line\n")
      register = "| SPEC-0001 | current | constraint |  | `a.md` | first line |\n"

      assert Trace.check_quotes(register, root) == %{failures: [], unchecked: []}
    end

    test "ignores differences in whitespace and reads an escaped pipe in a quote as a pipe",
         %{tmp_dir: root} do
      write!(root, "a.md", "| a | b |   c\td\n")

      register = "| SPEC-0001 | current | constraint |  | `a.md:1` | a \\| b \\| c d | note |\n"

      assert Trace.check_quotes(register, root) == %{failures: [], unchecked: []}
    end

    test "fails a quote that is nowhere in its file", %{tmp_dir: root} do
      write!(root, "a.md", "first line\nsecond line\n")
      register = "| SPEC-0001 | current | constraint |  | `a.md:1` | third line |\n"

      assert Trace.check_quotes(register, root).failures ==
               [{"SPEC-0001", {:quote_not_found, "a.md"}}]
    end

    test "fails a source that does not exist", %{tmp_dir: root} do
      register = "| SPEC-0001 | current | constraint |  | `gone.md:1` | anything |\n"

      assert Trace.check_quotes(register, root).failures ==
               [{"SPEC-0001", {:no_source, "gone.md"}}]
    end

    test "fails a row whose source is not a file in backquotes", %{tmp_dir: root} do
      register = "| SPEC-0001 | current | constraint |  | somewhere | a quote |\n"

      assert Trace.check_quotes(register, root).failures == [{"SPEC-0001", :no_anchor}]
    end

    test "fails a row too short to have a source and a quote, rather than crashing", %{
      tmp_dir: root
    } do
      register = "| SPEC-0001 | current | constraint |\n"

      assert Trace.check_quotes(register, root).failures == [{"SPEC-0001", :no_anchor}]
    end

    test "fails an empty quote, and one of only whitespace, which every file would contain", %{
      tmp_dir: root
    } do
      write!(root, "a.md", "some text\n")

      register = """
      | SPEC-0001 | current | constraint |  | `a.md:1` |  |
      | SPEC-0002 | planned | constraint |  | `a.md:1` |  \t  | note |
      """

      assert Trace.check_quotes(register, root).failures == [
               {"SPEC-0001", {:empty_quote, "a.md"}},
               {"SPEC-0002", {:empty_quote, "a.md"}}
             ]
    end

    test "skips retired and rejected fragments, whose sources no longer say it", %{tmp_dir: root} do
      register = """
      | SPEC-0001 | retired | constraint |  | `gone.md:1` | anything |
      | SPEC-0002 | rejected | constraint |  | `gone.md:2` | anything |
      """

      assert Trace.check_quotes(register, root) == %{failures: [], unchecked: []}
    end

    test "does not check a PDF source, and lists it as unchecked", %{tmp_dir: root} do
      register = "| SPEC-0001 | current | constraint |  | `overview.pdf:12` | anything |\n"

      assert Trace.check_quotes(register, root) == %{failures: [], unchecked: ["SPEC-0001"]}
    end
  end

  describe "render_quotes/1" do
    test "prints one row per failing fragment and the counts" do
      output =
        Trace.render_quotes(%{
          failures: [
            {"SPEC-0001", {:quote_not_found, "a.md"}},
            {"SPEC-0002", {:no_source, "gone.md"}},
            {"SPEC-0003", :no_anchor},
            {"SPEC-0004", {:empty_quote, "b.md"}}
          ],
          unchecked: ["SPEC-0005"]
        })

      assert output =~ "| SPEC-0001 | `a.md` | quote not found in the file |"
      assert output =~ "| SPEC-0002 | `gone.md` | no such file |"
      assert output =~ "| SPEC-0003 | - | no source file in backquotes |"
      assert output =~ "| SPEC-0004 | `b.md` | empty quote |"
      assert output =~ "Quotes: 4 not found at their source, 1 not checked (PDF source)"
    end

    test "prints only the counts when every quote is found" do
      output = Trace.render_quotes(%{failures: [], unchecked: []})

      refute output =~ "| Fragment |"
      assert output =~ "Quotes: 0 not found at their source, 0 not checked (PDF source)"
    end
  end
end
