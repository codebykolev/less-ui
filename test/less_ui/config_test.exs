defmodule LessUi.ConfigTest do
  use ExUnit.Case, async: true

  @moduledoc """
  Verifies the LESS app runtime configuration (walking skeleton step 2):
  `pdf_root`, `search_cmd`, and `search_timeout_ms` are always present.
  Defaults live in `config/config.exs`; `config/test.exs` overrides them
  to point at the fake CLI and fixture PDFs.
  """

  test "pdf_root is configured as an absolute path" do
    pdf_root = Application.fetch_env!(:less_ui, :pdf_root)
    assert is_binary(pdf_root)
    assert Path.absname(pdf_root) == pdf_root
  end

  test "search_cmd is configured as a non-empty string" do
    search_cmd = Application.fetch_env!(:less_ui, :search_cmd)
    assert is_binary(search_cmd)
    assert search_cmd != ""
  end

  test "search_timeout_ms is configured as a positive integer" do
    timeout = Application.fetch_env!(:less_ui, :search_timeout_ms)
    assert is_integer(timeout)
    assert timeout > 0
  end

  test "test env uses the fake CLI and fixture pdf root" do
    assert Application.get_env(:less_ui, :search_cmd) =~ "fake_cli.sh"
    assert Application.get_env(:less_ui, :pdf_root) =~ "test/fixtures/pdfs"
    assert Application.get_env(:less_ui, :search_timeout_ms) == 2_000
  end
end
