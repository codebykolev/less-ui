# ADR-0002 — Use the browser's native PDF viewer instead of PDF.js

**Status:** Accepted · **Date:** 2026-10-17 · **Supersedes:** none

## Context
Results must render a specific PDF page (`#page=N`) in the browser. The audience is one
desktop user on localhost. Browsers ship capable viewers: Chrome (PDFium) and Firefox
(pdf.js-based) render inline and honor `#page=N` fragments in `<iframe src>`.

## Options
1. **PDF.js** — consistent cross-browser rendering and programmatic control (toolbar,
   highlighting), at the cost of a heavy JS bundle, setup, and maintenance.
2. **Native `<iframe src="file.pdf#page=N">`** — zero JavaScript, zero extra bytes, one line
   of HEEx; rendering differs per browser; mobile embedding is unreliable (Android Chrome
   may prompt a download; iOS Safari can go blank).
3. **A commercial viewer SDK** — far beyond need for a local tool.

## Decision
Use the native browser viewer via `<iframe ...#page=N>`. Do not add PDF.js as a dependency
in v1.

## Consequences
- No custom JS in the viewer pane; LiveView patches the `src` attribute directly.
- Cross-browser UI differences (toolbars, chrome) are accepted; no toolbar customization.
- Mobile is explicitly out of scope (already a spec non-goal).
- **Fallback path documented:** if the primary browser fails to render inline, swap the
  iframe for a PDF.js embed in the same LiveView pane — an isolated change behind the
  result-click handler, not an architectural change.
