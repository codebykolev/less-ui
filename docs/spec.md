# Spec — LLM Empowered Semantic Search (LESS) Web App (UI)

**Version:** 0.4 · **Date:** 2026-10-17 · **Status:** Proposed

> This file is the WHAT: source of truth the agent builds from and the review yardstick.
> Decision rationale for contested choices: `docs/adr/` (ADR-0001 … 0003).
> Deltas to this document: change log at the end. Body is current truth — edit freely.

---

## 1. Idea

A lightweight local web application that lets a user search a local collection of PDFs using
**semantic (vector-based) search**, powered by an existing command-line tool, and immediately
jump to the exact page of the PDF that matched.

Unlike plain full-text search, queries like *"the argument against mandatory voting"* can
surface pages discussing *"compulsory ballot participation"* — conceptually similar wording,
ranked by similarity score. The web app is a thin, reliable, easy-to-use layer: it captures
the query, delegates to the CLI tool, renders the ranked results, and displays the matching
PDF page inline in the browser.

**Core loop:** type query → see ranked matches (score, file, page) → click → view that exact
PDF page, rendered in the browser.

---

## 2. Use Cases
| Use case | Flow |
|---|---------|
| UC-1 | Semantic search across a local PDF library | User enters a natural-language query; system returns the top 10 matches ranked by score, each showing file name, page number, and score. |
| UC-2 | View the matching PDF page | User clicks a result; the browser renders the specific PDF page (not just the document start), with surrounding pages scrollable. |
| UC-3 | Reuse a past search | User sees previous searches (query, timestamp, match count); clicking one re-runs it instantly. |
| UC-4 | Handle a failed or slow search | CLI error/timeout/invalid JSON → clear error message with retry; the UI never hangs or crashes. |
| UC-5 | Understand why a result matched | User compares scores across results and opens the top few pages side by side to judge relevance. |

---

## 3. Requirements & Acceptance Criteria

### R1 — Search input (must)
Single search box on the home page at `/`.
- **AC1.1** — Given the home page, when a non-empty query is submitted, then a "searching"
  state (disabled button + spinner) appears within 200 ms and the query is sent to the backend.
- **AC1.2** — Given an empty query, when submitted, then nothing is sent and a hint is shown.
- **AC1.3** — Given any query, when results render, then the query text is preserved on the
  page (reload keeps context).

### R2 — CLI integration via adapter (must)
The CLI tool is wrapped behind a single Elixir behaviour (`SearchProvider`) so it can be
mocked in tests and swapped later.
- **AC2.1** — Given a query, when the CLI returns valid JSON `{"matches": [{"score", "file",
  "page"}, ...]}` (up to 10), then each match is parsed into `%Match{score, file, page,
  document_name}`.
- **AC2.2** — Given a CLI non-zero exit or invalid JSON, then the backend returns
  `{:error, reason}` (no crash, no raw stack trace in UI).
- **AC2.3** — Given a CLI run longer than a configurable timeout (default 15 s), then the
  CLI process is killed and a timeout error surfaced.
- **AC2.4** — Given any query string (quotes, semicolons, `$`, backticks), the query is
  passed as a **process argument, never through a shell** — shell injection is impossible.
- **AC2.5** — Given a search in flight, when another query is submitted, then it is queued
  behind the first (queries are serialized through one GenServer; the UI shows a busy state),
  so at most one CLI process runs at a time. *(ADR-0003)*

### R3 — Results display (must)
- **AC3.1** — Given 10 matches, results are sorted by score descending; each entry shows
  rank, document name, page number, and score.
- **AC3.2** — Given a result click, the PDF viewer opens on that page **without a full page
  reload** (LiveView update).
- **AC3.3** — Given zero matches, an explicit "no results" state is shown with a suggestion
  to rephrase.

### R4 — PDF page rendering in browser (must)
- **AC4.1** — Given a result click, the browser's **native** PDF viewer renders the page via
  an `<iframe src="...#page=N">` fragment, pre-scrolled to that page — zero custom JavaScript.
  *(ADR-0002; PDF.js documented there as fallback, not part of v1.)*
- **AC4.2** — Given a PDF request, only files inside the configured PDF root can be served
  (path traversal like `../../etc/passwd` → 404).
- **AC4.3** — Given a missing/corrupted PDF, a friendly error is shown instead of a blank pane.
- **AC4.4** — Given a large PDF, it is served with range-request support so the viewer fetches
  only what it needs.

### R5 — Search history (must)
Persisted with Ecto + SQLite. *(ADR-0001)*
- **AC5.1** — On results (or error), the query + timestamp + match count is persisted.
- **AC5.2** — The last 20 searches are listed, most recent first; clicking one re-runs it.
- **AC5.3** — History survives app restarts (SQLite).

### R6 — Reliability (must)
- **AC6.1** — Any CLI-layer failure is contained; the supervision tree recovers and the web
  UI stays responsive.
- **AC6.2** — Memory stays bounded over a day of use (no leaked CLI processes/ports; the
  history table is capped at the most recent N rows, e.g. 500).
- Query-result caching is **deferred** — *(ADR-0003)*.

### R7 — Performance (should)
- **AC7.1** — UI update latency after CLI response < 300 ms.
- **AC7.2** — Scales to ~200 PDFs of up to 50 MB with range requests honored.

### R8 — Basic security without auth (must)
- **AC8.1** — Query length capped (default 500 chars); oversized queries rejected with a
  clear message.
- **AC8.2** — Double-submit protection: the search button is disabled while a search is in
  flight, so the CLI cannot be flooded by repeat clicks. *(ADR-0003)*
- **AC8.3** — Binds to `localhost` by default; `0.0.0.0` only if explicitly configured.
- **AC8.4** — Phoenix security defaults stay on: CSRF protection, security headers, no
  secrets in client-rendered HTML.

### R9 — Usability (must)
- **AC9.1** — The whole flow (query → results → page view) works on one screen, no
  navigation away.
- **AC9.2** — All long-running states show visible feedback; errors always offer retry.
- **AC9.3** — Keyboard friendly: Enter submits, results and history are clickable.

---

## 4. Non-Goals (v1)

- **No authentication / multi-user** — single local user by design.
- **No PDF ingestion, OCR, or index management** — the CLI tool owns indexing and vectors.
- **No full-text/regex search** — semantic search only.
- **No PDF upload/storage through the UI** — the collection is a configured directory.
- **No result annotations, saving, or sharing.**
- **No cloud deployment or horizontal scaling** — one machine.
- **No snippet/highlight extraction inside the page** — we jump to the right page; v1.
- **No native mobile app** — desktop-responsive web UI; mobile PDF embedding is unreliable
  and out of scope.
- **No custom JavaScript beyond what LiveView ships** — the native browser viewer is used.

---

## 5. Tech Stack
 | Choice | Why (one line) |
 |--------|----------------|
 | **Elixir** | Fault-tolerant BEAM + first-class process orchestration makes wrapping and supervising an external CLI tool trivial and robust. |
 | **Phoenix 1.8 + LiveView 1.x** | De-facto 2026 baseline; interactive search UI (loading states, history, viewer pane) with no client-side JS. |
 | **Tailwind CSS** | Ships with Phoenix generators by default — a default, not a decision. |
 | **Ecto + SQLite (`ecto_sqlite3`)** | Zero-ops persistent storage for search history; kept partly as an explicit learning goal — *(ADR-0001)*. |
 | **Stdlib `JSON`** (Elixir ≥ 1.18) | Built-in JSON decoding for the CLI response — Jason is not a direct dependency (Phoenix still uses it transitively). |
 | **Native browser PDF viewer** (`<iframe ...#page=N>`) | Every desktop browser renders PDFs inline and honors page fragments; zero JS, zero bytes — *(ADR-0002)*. PDF.js documented as fallback only. |
 | **The existing vector-search CLI** | Already solves indexing + semantic matching; we only invoke it and render its JSON. |
 | **ExUnit + `Phoenix.LiveViewTest`** | Stdlib testing with first-class LiveView assertions; no browser in the test loop. |

**CLI adapter contract.** Configurable command, e.g. `SEARCH_CMD="vsearch --query"`, invoked
as `vsearch --query "<user query>" --json` (query as an argv entry, never via a shell),
printing to stdout:

```json
{
  "matches": [
    {"score": 0.87, "file": "docs/lecture_03.pdf", "page": 14},
    {"score": 0.81, "file": "papers/fairness.pdf", "page": 3}
  ]
}
```

`file` is relative to the configured `PDF_ROOT`. The adapter validates every returned path
against `PDF_ROOT` before it is displayed or served.

---

## 6. Walking Skeleton

The thinnest end-to-end slice that proves the architecture — target: **one evening of work**.

1. `mix phx.new pdf_search --no-mailer --no-dashboard --live` — bare Phoenix + LiveView app.
2. Config: `PDF_ROOT` and `SEARCH_CMD` via `runtime.exs` / environment.
3. `PdfSearch.Search.Provider` — Elixir behaviour with one callback:
   `search(query) :: {:ok, [match]} | {:error, reason}`.
4. `PdfSearch.Search.CliProvider` — implements it with `System.cmd/3`: args list, 15 s
   timeout, kill on timeout, guarded `JSON.decode/1`, per-path validation against `PDF_ROOT`.
5. Fake CLI script (`priv/fake_cli.sh`) printing canned JSON — skeleton and tests work
   without a real index.
6. One LiveView (`SearchLive`) at `/`: form → "searching…" state → results list
   (rank, file, page, score). Queries run through a `Search.Server` GenServer
   (serialization + timeout handling).
7. Result click → second pane embeds `<iframe src="/pdfs/<file>#page=<n>">`; serve PDFs from
   `PDF_ROOT` and verify page-jumping works in your primary browser.
8. Persist history: `SearchLog` Ecto schema (query, inserted_at, match_count) on SQLite;
   last 20 under the search box, click to re-run.
9. Manual end-to-end check: fake CLI → search → results → click → correct page renders →
   restart app → history still there.

**Resulting architecture:**

```
┌─────────────── Browser ───────────────┐
│  SearchLive (query, history, results) │
│         │ LiveView WebSocket          │
│         ▼                             │
│  Phoenix ── Search.Provider behaviour │
│              └─ CliProvider ──spawn──► CLI tool (vector search)
│              └─ static serving ◄── PDF files in PDF_ROOT
│  Ecto/SQLite ◄─ search history        │
│  <iframe ...#page=N> renders the page │
└───────────────────────────────────────┘
```

Build order after the skeleton: swap in the real CLI → history cap + polish results UI →
PDF loading states → harden (busy handling, edge cases) → (optional) ETS result cache
(revisit per ADR-0003).

---

## 7. Testing (ExUnit)

- **ExUnit** is part of the Elixir standard library — zero extra dependencies; run with
  `mix test`; Phoenix generates the test scaffolding from day one.
- `use ExUnit.Case, async: true` runs test modules in parallel; parameterized tests are
  supported since Elixir 1.18.
- **`Phoenix.LiveViewTest`** mounts the view in a connected state and lets you assert on
  rendered updates (`render/1`, `element/3`, `has_element?/2`) — no browser needed.
- What to test here:
  - `CliProvider` against the fake CLI: happy path, invalid JSON, non-zero exit, timeout,
    shell-metacharacter queries, path traversal in returned `file` paths (parameterized
    tests shine here).
  - `Search.Server` GenServer: serialization of concurrent queries, timeout error shape.
  - `SearchLive` flow via LiveViewTest: search → results → history click → re-run.
  - `SearchLog` persistence across a restart.
- Note: the SQLite Ecto adapter does not support async tests with `Ecto.Adapters.SQL.Sandbox`
  (one write transaction at a time) — DB-touching test modules run `async: false`.
- Optional higher-level layer: the `phoenix_test` Hex package for pipeable feature tests
  (`fill_in` → `submit` → assert) across LiveView and static pages.

---

## 8. Change Log

Deltas to this document only. One line per revision; rationale in `docs/adr/` where contested;
implementation progress lives in git history, never here.
 | Date | Version | Change |
 |------|---------|--------|
 | 2026-10-17 | 0.1 | Initial spec: idea, use cases, requirements with acceptance criteria, non-goals, Elixir/Phoenix stack decision, walking skeleton. |
 | 2026-10-17 | 0.2 | Dependency audit: dropped Jason (stdlib `JSON`), replaced PDF.js with native `#page=N` iframes (PDF.js as documented fallback only, ADR-0002), kept Ecto + SQLite as explicit learning-goal trade-off (ADR-0001), removed cache/rate-limit as YAGNI — serialized GenServer queries + double-submit protection instead (ADR-0003); added Testing (ExUnit) section. |
 | 2026-10-17 | 0.3 | Restructured: change log moved to separate `docs/CHANGELOG.md`, rationale extracted to ADRs with back-references. No content changes. |
 | 2026-10-17 | 0.4 | Restructure reverted per project flow: change log restored to end of `spec.md`, separate `docs/CHANGELOG.md` dropped. ADRs (0001–0003) and back-references kept. First implementation-ready version. |
