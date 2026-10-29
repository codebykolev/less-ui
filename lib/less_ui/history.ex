defmodule LessUi.History do
  @moduledoc """
  Query layer for search history (R5): persisting searches and listing the
  most recent ones. Backed by the `search_logs` table on SQLite.

  DB-touching, so tests using this module must run `async: false` (the
  SQLite adapter serializes writes).
  """

  import Ecto.Query, warn: false

  alias LessUi.Repo
  alias LessUi.SearchLog

  @history_limit 20
  @table_cap 500

  @doc """
  Persists a search: query, match count, and status (`"ok"` | `"error"`).
  Returns `{:ok, %SearchLog{}}` or `{:error, changeset}`.
  """
  @spec record(String.t(), non_neg_integer(), String.t()) ::
          {:ok, SearchLog.t()} | {:error, Ecto.Changeset.t()}
  def record(query, match_count, status) do
    attrs = %{query: query, match_count: match_count, status: status}

    with {:ok, log} <- SearchLog.changeset(%SearchLog{}, attrs) |> Repo.insert() do
      prune()
      {:ok, log}
    end
  end

  @doc """
  Returns the most recent `limit` searches (default 20), newest first.
  """
  @spec recent(non_neg_integer()) :: [SearchLog.t()]
  def recent(limit \\ @history_limit) do
    SearchLog
    |> order_by([s], desc: s.inserted_at, desc: fragment("rowid"))
    |> limit(^limit)
    |> Repo.all()
  end

  @doc """
  Deletes all but the most recent `@table_cap` (500) rows, keeping memory
  bounded over long uptimes (AC6.2). Deletes by "not in the newest 500 ids"
  rather than timestamp comparison, so rows sharing a timestamp are safe.
  """
  @spec prune() :: :ok
  def prune do
    keep_ids =
      SearchLog
      |> order_by([s], desc: s.inserted_at, desc: fragment("rowid"))
      |> limit(^@table_cap)
      |> select([s], s.id)
      |> Repo.all()

    SearchLog
    |> where([s], s.id not in ^keep_ids)
    |> Repo.delete_all()

    :ok
  end
end
