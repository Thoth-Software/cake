defmodule CakeWeb.PageHTML do
  @moduledoc """
  This module contains pages rendered by PageController.

  See the `page_html` directory for all templates available.
  """
  @moduledoc trace_exempt: :scaffolding
  use CakeWeb, :html

  embed_templates "page_html/*"
end
