# ADR-0001 — Keep Ecto + SQLite for search history despite being more than needed

**Status:** Accepted · **Date:** 2026-10-17 · **Supersedes:** none

## Context
Search history is one table, a few hundred rows at most, a single writer, and one query
("latest 20"). Strictly, this needs ~30 lines of Elixir (GenServer + ETS + periodic JSONL
flush), not a database layer. The project's stated goals include learning Elixir/Phoenix.

## Options
1. **GenServer + ETS + JSONL flush** — minimal deps, minimal machinery, but teaches little
   beyond GenServers, and persistence becomes hand-rolled code we own.
2. **Ecto + SQLite (`ecto_sqlite3`)** — more than needed: Repo, migrations, connection pool.
   Ecto is also the most transferable skill in the Elixir ecosystem.

## Decision
Keep Ecto + SQLite, explicitly as a **learning-goal trade-off**, not a technical necessity.

## Consequences
- Boilerplate and migration ceremony for a trivial table — accepted.
- The SQLite adapter does not support async tests with `Ecto.Adapters.SQL.Sandbox`
  (single write transaction) — DB-touching test modules run `async: false`.
- Any future relational data (saved results, annotations) becomes cheap to add.
- Revisit only if compile/startup time or test speed becomes annoying.
