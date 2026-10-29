import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :less_ui, LessUi.Repo,
  database: Path.expand("../less_ui_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :less_ui, LessUiWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "y7y6QNN9I+VW2yQiGssRQxOpzeQRm3beWHHFdlElrEAXoFPVBJ4M3G1sk6+YInZ4",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

# Use the fake CLI in tests so no real vector index is needed, and point
# PDF_ROOT at a fixture directory for path-validation tests.
config :less_ui,
  search_cmd: Path.expand("../priv/fake_cli.sh", __DIR__) <> " --query",
  search_timeout_ms: 2_000,
  pdf_root: Path.expand("../test/fixtures/pdfs", __DIR__)
