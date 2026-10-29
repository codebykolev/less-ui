defmodule LessUi.HistoryTest do
  # async: false — SQLite sandbox serializes writes
  use LessUi.DataCase, async: false

  alias LessUi.History
  alias LessUi.SearchLog

  @moduledoc """
  Tests `LessUi.History` (R5): recording searches, listing the most recent
  first, and the table cap (AC5.1, AC5.2, AC6.2).
  """

  describe "record/3 (AC5.1)" do
    test "persists query, match count, and ok status" do
      assert {:ok, %SearchLog{} = log} = History.record("mandatory voting", 3, "ok")
      assert log.query == "mandatory voting"
      assert log.match_count == 3
      assert log.status == "ok"
      assert %DateTime{} = log.inserted_at
    end

    test "persists errors with match_count 0 and error status" do
      assert {:ok, log} = History.record("boom", 0, "error")
      assert log.status == "error"
      assert log.match_count == 0
    end

    test "rejects queries over 500 chars" do
      assert {:error, changeset} = History.record(String.duplicate("a", 501), 0, "ok")
      assert %{query: [_ | _]} = errors_on(changeset)
    end
  end

  describe "recent/1 (AC5.2)" do
    test "returns most recent first, limited to 20 by default" do
      for i <- 1..25 do
        History.record("query #{i}", i, "ok")
        # ensure distinct inserted_at ordering
        Process.sleep(5)
      end

      history = History.recent()
      assert length(history) == 20
      assert Enum.at(history, 0).query == "query 25"
      assert Enum.at(history, 19).query == "query 6"
    end

    test "respects a custom limit" do
      for i <- 1..5, do: History.record("q#{i}", 1, "ok")
      assert length(History.recent(3)) == 3
    end
  end

  describe "prune/0 (AC6.2)" do
    test "keeps at most 500 rows" do
      for i <- 1..505 do
        History.record("cap #{i}", 0, "ok")
      end

      assert Repo.aggregate(SearchLog, :count) <= 500
    end
  end
end
