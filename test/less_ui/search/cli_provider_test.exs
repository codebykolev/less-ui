defmodule LessUi.Search.CliProviderTest do
  use ExUnit.Case, async: true

  alias LessUi.Search.CliProvider
  alias LessUi.Search.Match

  @moduledoc """
  Tests `LessUi.Search.CliProvider` against `priv/fake_cli.sh` (wired via
  `search_cmd` in `config/test.exs`). Covers R2 acceptance criteria:
  AC2.1 (parse matches), AC2.2 (non-zero exit / invalid JSON),
  AC2.3 (timeout), AC2.4 (shell metacharacters are inert),
  and AC4.2 (path traversal in returned `file` is rejected).
  """

  describe "search/1 happy path (AC2.1)" do
    test "parses valid JSON into Match structs" do
      assert {:ok, matches} = CliProvider.search("anything")
      assert length(matches) == 3

      assert %Match{
               score: 0.87,
               file: "docs/lecture_03.pdf",
               page: 14,
               document_name: "lecture_03.pdf"
             } =
               Enum.at(matches, 0)

      assert %Match{
               score: 0.81,
               file: "papers/fairness.pdf",
               page: 3,
               document_name: "fairness.pdf"
             } =
               Enum.at(matches, 1)
    end

    test "empty matches list returns {:ok, []}" do
      assert {:ok, []} = CliProvider.search("empty")
    end
  end

  describe "search/1 error handling (AC2.2)" do
    test "invalid JSON returns {:error, :invalid_json}" do
      assert {:error, :invalid_json} = CliProvider.search("invalid")
    end

    test "non-zero exit returns {:error, :cli_failed}" do
      assert {:error, :cli_failed} = CliProvider.search("fail")
    end

    test "missing executable returns {:error, :cli_not_found} instead of crashing (AC6.1)" do
      original = Application.get_env(:less_ui, :search_cmd)
      Application.put_env(:less_ui, :search_cmd, "/nonexistent/vsearch --query")

      try do
        assert {:error, :cli_not_found} = CliProvider.search("hello")
      after
        Application.put_env(:less_ui, :search_cmd, original)
      end
    end
  end

  describe "search/1 timeout (AC2.3)" do
    @tag :slow
    test "slow CLI is killed and returns {:error, :timeout}" do
      assert {:error, :timeout} = CliProvider.search("slow")
    end
  end

  describe "search/1 shell injection safety (AC2.4)" do
    @metachars [
      "hello; rm -rf /",
      "$(whoami)",
      "`id`",
      "foo && echo pwned",
      "line1\nline2",
      "quote\"inside",
      "back\\slash"
    ]

    test "metacharacter queries are passed as inert argv, not through a shell" do
      # The fake CLI echoes canned matches for any non-special query, proving
      # the query reached the process as a single argument without shell
      # interpretation (a shell would have executed the metacharacters and
      # produced different output or a non-zero exit).
      for query <- @metachars do
        assert {:ok, matches} = CliProvider.search(query)
        assert is_list(matches)
      end
    end
  end

  describe "path validation (AC4.2)" do
    test "traversal path in CLI response is rejected" do
      assert {:error, :path_traversal} = CliProvider.search("traversal")
    end

    @traversal_paths [
      "../../etc/passwd",
      "../outside.pdf",
      "/etc/passwd",
      "docs/../../../etc/passwd",
      "..",
      ""
    ]

    test "validate_path/2 rejects paths outside PDF_ROOT" do
      pdf_root = Application.fetch_env!(:less_ui, :pdf_root)

      for path <- @traversal_paths do
        assert {:error, :path_traversal} = CliProvider.validate_path(path, pdf_root),
               "expected #{inspect(path)} to be rejected"
      end
    end

    test "validate_path/2 accepts paths inside PDF_ROOT" do
      pdf_root = Application.fetch_env!(:less_ui, :pdf_root)

      assert :ok = CliProvider.validate_path("docs/lecture_03.pdf", pdf_root)
      assert :ok = CliProvider.validate_path("papers/fairness.pdf", pdf_root)
    end
  end
end
