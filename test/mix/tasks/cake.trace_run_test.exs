defmodule Mix.Tasks.Cake.TraceRunTest do
  # Not async: the tests swap the global Mix shell for `Mix.Shell.Process`
  # to capture what the task prints.
  use ExUnit.Case, async: false

  alias Cake.TraceFixtures.Traced
  alias Cake.TraceFixtures.Untraced
  alias Mix.Tasks.Cake.Trace

  @moduletag :tmp_dir

  setup %{tmp_dir: root} do
    shell = Mix.shell()
    Mix.shell(Mix.Shell.Process)
    on_exit(fn -> Mix.shell(shell) end)

    File.write!(Path.join(root, "spec.md"), "# Spec\nthe first claim\nthe second claim\n")
    :ok
  end

  defp register!(root, first_line) do
    path = Path.join(root, "fragments.md")

    File.write!(path, """
    | ID | Status | Kind | Flags | Source | Quote |
    |---|---|---|---|---|---|
    | SPEC-0001 | current | constraint |  | `spec.md:#{first_line}` | the first claim |
    | SPEC-0002 | planned | constraint |  | `spec.md:3` | the second claim |
    | SPEC-0003 | retired | constraint |  | `gone.md:1` | gone |
    | SPEC-0004 | rejected | constraint |  | `gone.md:2` | overruled |
    """)

    path
  end

  defp printed do
    receive do
      {:mix_shell, :info, [text]} -> text
    after
      0 -> flunk("the task printed nothing")
    end
  end

  describe "run_check!/4" do
    test "returns :ok and prints the counts when every module and quote passes", %{tmp_dir: root} do
      assert Trace.run_check!(register!(root, 2), root, [Traced], []) == :ok
      assert printed() =~ "Modules: 1 traced, 0 exempt, 0 failing"
    end

    test "raises Mix.Error, after printing the failures, when a module fails", %{tmp_dir: root} do
      assert_raise Mix.Error, fn -> Trace.run_check!(register!(root, 2), root, [Untraced], []) end
      assert printed() =~ "| `Cake.TraceFixtures.Untraced.untraced/0` | no trace |"
    end

    test "raises Mix.Error when a quote is no longer on its cited line", %{tmp_dir: root} do
      assert_raise Mix.Error, fn -> Trace.run_check!(register!(root, 1), root, [Traced], []) end
      assert printed() =~ "| SPEC-0001 | `spec.md:1` | quote not found |"
    end

    test "with reanchor: true, rewrites the register before checking it", %{tmp_dir: root} do
      register = register!(root, 1)

      assert Trace.run_check!(register, root, [Traced], reanchor: true) == :ok
      assert File.read!(register) =~ "| SPEC-0001 | current | constraint |  | `spec.md:2` |"
      assert printed() =~ "| SPEC-0001 | `spec.md:1` → `spec.md:2` |"
    end

    test "raises Mix.Error for a register that repeats an ID", %{tmp_dir: root} do
      register = register!(root, 2)

      File.write!(
        register,
        File.read!(register) <> "| SPEC-0001 | current | x |  | `spec.md:2` | again |\n"
      )

      assert_raise Mix.Error, ~r/not a valid register/, fn ->
        Trace.run_check!(register, root, [Traced], [])
      end
    end
  end
end
