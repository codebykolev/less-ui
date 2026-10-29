defmodule LessUi.Search.MatchTest do
  use ExUnit.Case, async: true

  alias LessUi.Search.Match

  describe "from_cli_map/1" do
    test "builds a Match from a valid raw map" do
      raw = %{"score" => 0.87, "file" => "docs/lecture_03.pdf", "page" => 14}

      assert {:ok,
              %Match{
                score: 0.87,
                file: "docs/lecture_03.pdf",
                page: 14,
                document_name: "lecture_03.pdf"
              }} =
               Match.from_cli_map(raw)
    end

    test "accepts integer score and coerces to float" do
      raw = %{"score" => 1, "file" => "a.pdf", "page" => 1}
      assert {:ok, %Match{score: 1.0}} = Match.from_cli_map(raw)
    end

    @invalid [
      %{"file" => "a.pdf", "page" => 1},
      %{"score" => 0.5, "page" => 1},
      %{"score" => 0.5, "file" => "a.pdf"},
      %{"score" => "high", "file" => "a.pdf", "page" => 1},
      %{"score" => 0.5, "file" => "a.pdf", "page" => 0},
      %{"score" => 0.5, "file" => "a.pdf", "page" => -1},
      %{"score" => 0.5, "file" => "a.pdf", "page" => "3"},
      %{}
    ]

    test "rejects invalid raw maps" do
      for raw <- @invalid do
        assert {:error, :invalid_match} = Match.from_cli_map(raw)
      end
    end
  end
end
