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

  defp register!(root, first_quote) do
    path = Path.join(root, "fragments.md")

    File.write!(path, """
    | ID | Status | Kind | Flags | Source | Quote |
    |---|---|---|---|---|---|
    | SPEC-0001 | current | constraint |  | `spec.md:2` | #{first_quote} |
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

  describe "run_check!/3" do
    test "returns :ok and prints the counts when every module and quote passes", %{tmp_dir: root} do
      assert Trace.run_check!(register!(root, "the first claim"), root, [Traced]) == :ok
      assert printed() =~ "Modules: 1 traced, 0 exempt, 0 failing"
    end

    test "raises Mix.Error, after printing the failures, when a module fails", %{tmp_dir: root} do
      assert_raise Mix.Error, fn ->
        Trace.run_check!(register!(root, "the first claim"), root, [Untraced])
      end

      assert printed() =~ "| `Cake.TraceFixtures.Untraced.untraced/0` | no trace |"
    end

    test "raises Mix.Error when a quote is no longer in its file", %{tmp_dir: root} do
      assert_raise Mix.Error, fn ->
        Trace.run_check!(register!(root, "the third claim"), root, [Traced])
      end

      assert printed() =~ "| SPEC-0001 | `spec.md` | quote not found in the file |"
    end

    test "raises Mix.Error for a register that repeats an ID", %{tmp_dir: root} do
      register = register!(root, "the first claim")

      File.write!(
        register,
        File.read!(register) <> "| SPEC-0001 | current | x |  | `spec.md:2` | again |\n"
      )

      assert_raise Mix.Error, ~r/not a valid register/, fn ->
        Trace.run_check!(register, root, [Traced])
      end
    end
  end

  describe "lib_modules/2" do
    test "keeps a module whose source is under the directory even when it was compiled without docs, so check/2 can fail it",
         %{tmp_dir: root} do
      lib = Path.join(root, "lib")
      docs = Code.get_compiler_option(:docs)
      Code.put_compiler_option(:docs, false)

      [{no_docs, _}] =
        try do
          Code.compile_string(
            "defmodule Cake.TraceFixtures.NoDocs do\n  def f, do: 1\nend\n",
            Path.join(lib, "no_docs.ex")
          )
        after
          Code.put_compiler_option(:docs, docs)
        end

      on_exit(fn ->
        :code.purge(no_docs)
        :code.delete(no_docs)
      end)

      assert Trace.lib_modules([no_docs, Traced], lib) == [no_docs]
      assert Trace.check([no_docs], %{}) == [{no_docs, {:fail, [:no_docs]}}]
    end
  end
end
