defmodule LessUi.ConfigTest do
  use ExUnit.Case, async: true

  @moduledoc """
  Verifies the LESS app runtime configuration (walking skeleton step 2):
  `pdf_root`, `search_cmd`, and `search_timeout_ms` are present with
  sensible defaults and are overridable via environment variables.
  """

  describe "default configuration" do
    test "pdf_root defaults to ./pdfs and is an absolute path" do
      pdf_root = Application.get_env(:less_ui, :pdf_root)
      assert is_binary(pdf_root)
      assert Path.absname(pdf_root) == pdf_root
      assert String.ends_with?(pdf_root, "pdfs")
    end

    test "search_cmd defaults to vsearch --query" do
      assert Application.get_env(:less_ui, :search_cmd) == "vsearch --query"
    end

    test "search_timeout_ms defaults to 15000" do
      assert Application.get_env(:less_ui, :search_timeout_ms) == 15_000
    end
  end
end
