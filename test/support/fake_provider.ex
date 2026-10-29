defmodule LessUi.Search.FakeProvider do
  @moduledoc """
  Test double for `LessUi.Search.Provider`. Behavior is driven by the query:

  - `"slow:" <> rest` — sleeps 50 ms, then behaves like `rest`
  - `"error"` — returns `{:error, :cli_failed}`
  - anything else — returns two canned matches

  Used by `LessUi.Search.ServerTest` (set via `:search_provider` config).
  """

  @behaviour LessUi.Search.Provider

  alias LessUi.Search.Match

  @impl true
  def search("slow:" <> rest) do
    Process.sleep(50)
    search(rest)
  end

  def search("error"), do: {:error, :cli_failed}

  def search(_query) do
    {:ok,
     [
       %Match{score: 0.9, file: "a.pdf", page: 1, document_name: "a.pdf"},
       %Match{score: 0.5, file: "b.pdf", page: 2, document_name: "b.pdf"}
     ]}
  end
end
