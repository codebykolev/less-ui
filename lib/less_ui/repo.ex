defmodule LessUi.Repo do
  use Ecto.Repo,
    otp_app: :less_ui,
    adapter: Ecto.Adapters.SQLite3
end
