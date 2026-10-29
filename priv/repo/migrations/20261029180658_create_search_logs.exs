defmodule LessUi.Repo.Migrations.CreateSearchLogs do
  use Ecto.Migration

  def change do
    create table(:search_logs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :query, :string, null: false
      add :match_count, :integer, null: false, default: 0
      add :status, :string, null: false, default: "ok"
      timestamps(type: :utc_datetime_usec)
    end

    create index(:search_logs, [:inserted_at])
  end
end
