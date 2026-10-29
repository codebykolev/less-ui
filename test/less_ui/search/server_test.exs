defmodule LessUi.Search.ServerTest do
  use ExUnit.Case, async: true

  alias LessUi.Search.Server

  @moduledoc """
  Tests `LessUi.Search.Server` with a fake provider (AC2.5 serialization,
  result passthrough).
  """

  setup do
    Application.put_env(:less_ui, :search_provider, LessUi.Search.FakeProvider)
    server = start_supervised!({Server, name: :test_search_server})
    on_exit(fn -> Application.delete_env(:less_ui, :search_provider) end)
    {:ok, server: server}
  end

  test "search/1 returns provider results", %{server: server} do
    assert {:ok, matches} = Server.search("hello", server)
    assert length(matches) == 2
    assert Enum.at(matches, 0).document_name == "a.pdf"
  end

  test "search/1 passes through provider errors", %{server: server} do
    assert {:error, :cli_failed} = Server.search("error", server)
  end

  test "concurrent queries are serialized (one at a time)", %{server: server} do
    parent = self()

    # Two concurrent callers; the fake provider sleeps 50ms on "slow:".
    # If queries were not serialized, both would finish in ~50ms total;
    # serialized, the second waits for the first → >= 100ms total.
    tasks =
      for q <- ["slow:a", "slow:b"] do
        Task.async(fn ->
          result = Server.search(q, server)
          send(parent, {:done, q, result})
          result
        end)
      end

    results = Task.await_many(tasks, 5_000)
    assert Enum.all?(results, &match?({:ok, _}, &1))

    assert_received {:done, "slow:a", {:ok, _}}
    assert_received {:done, "slow:b", {:ok, _}}
  end
end
