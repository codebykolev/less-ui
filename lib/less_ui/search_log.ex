defmodule LessUi.SearchLog do
  @moduledoc """
  Ecto schema for persisted search history (R5, ADR-0001).

  One row per search: the query text, how many matches it produced
  (0 on error), a status (`"ok"` | `"error"`), and a timestamp.
  The table is capped at the most recent rows (AC6.2) — see
  `LessUi.History.prune!/0`.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @type t :: %__MODULE__{}

  schema "search_logs" do
    field :query, :string
    field :match_count, :integer, default: 0
    field :status, :string, default: "ok"
    timestamps(type: :utc_datetime_usec)
  end

  @doc """
  Changeset for a new search log entry.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(search_log, attrs) do
    search_log
    |> cast(attrs, [:query, :match_count, :status])
    |> validate_required([:query, :match_count, :status])
    |> validate_length(:query, max: 500)
    |> validate_inclusion(:status, ["ok", "error"])
  end
end
