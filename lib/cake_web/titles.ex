defmodule CakeWeb.Titles do
  @moduledoc """
  How a document's title is displayed: one cleanup, used by the chat, the
  documents list and a document's page.

  A title comes from the parser as it found it in the file. `display/1`
  removes what is never meant to be seen and corrects nothing else: a title
  the parser got wrong is shown wrong (#86). The documents pages show a
  stored title with it.

  `display_citation_label/1` is the same cleanup for a citation's label,
  with its page spelled out. The chat uses it for citations and, as it did
  before this module existed, for candidate titles too. It rewrites every
  ", p. N" it finds, so a title that itself mentions a page reads
  differently in the chat than on the documents pages. The search screen
  uses neither and shows the stored title as it is.
  """
  @moduledoc trace: ["SPEC-0596", "SPEC-0598", "SPEC-0599"]

  # What a document is called when it has no title that can be shown.
  @untitled "Untitled"

  @doc """
  Returns `title` as a screen shows it.

  Control characters (C0, DEL and C1) and the Unicode replacement character
  are removed, Word's "Microsoft Word - " prefix is dropped, and the ends
  are trimmed.
  Nothing else is touched: a title that mentions a page ("Style Guide,
  p. 2 errata") keeps its wording. A missing title
  is "Untitled", and so is one with nothing left in it that can be seen
  (nothing at all, or only spaces and zero-width or bidi marks): a title
  is a link and a heading, and an empty one could be neither clicked nor
  read.

  ## Examples

      iex> CakeWeb.Titles.display("Microsoft Word - Annual Report ")
      "Annual Report"

      iex> CakeWeb.Titles.display(nil)
      "Untitled"

      iex> CakeWeb.Titles.display("\uFFFD")
      "Untitled"
  """
  @doc trace: ["SPEC-0598", "SPEC-3049", "SPEC-3050"]
  @spec display(String.t() | nil) :: String.t()
  def display(title) when is_binary(title) do
    title
    |> String.replace(~r/[\p{Cc}\x{fffd}]+/u, "")
    |> String.replace(~r/^Microsoft Word - /, "")
    |> String.trim()
    |> untitled_if_empty()
  end

  def display(nil), do: @untitled

  @doc """
  Returns a citation's label as the chat shows it.

  A citation's label is a document's title followed by ", p. N", put
  together by the citation and not stored anywhere. It is cleaned as
  `display/1` cleans a title, and its page is spelled out: ", p. N" reads
  ", PDF page N". A label gets this, and in the chat so does a candidate's
  stored title; everywhere else a stored title is shown with `display/1`,
  which leaves a ", p. N" of its own alone.

  ## Examples

      iex> CakeWeb.Titles.display_citation_label("Annual Report, p. 12")
      "Annual Report, PDF page 12"

      iex> CakeWeb.Titles.display_citation_label(nil)
      "Untitled"
  """
  @doc trace: ["SPEC-0598", "SPEC-3052", "SPEC-3062"]
  @spec display_citation_label(String.t() | nil) :: String.t()
  def display_citation_label(label) do
    label
    |> display()
    |> String.replace(~r/, p\. (\d+)/, ", PDF page \\1")
  end

  # A title that is empty, or holds only characters that show nothing
  # (spaces, zero-width and bidi marks), looks empty: it is untitled. Those
  # marks are left alone inside a title that has something to show, where a
  # zero-width joiner or non-joiner is part of the spelling.
  defp untitled_if_empty(shown) do
    if shown =~ ~r/[^\p{Cf}\p{Z}\s]/u, do: shown, else: @untitled
  end
end
