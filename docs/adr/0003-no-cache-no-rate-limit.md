# ADR-0003 — No result cache and no rate limiting in v1

**Status:** Accepted · **Date:** 2026-10-17 · **Supersedes:** none

## Context
The v0.1 spec specified a 5-minute TTL result cache (AC6.2) and a per-IP rate limit
(default 10 searches/min, AC8.2). The app is single-user, localhost, and the CLI is
invoked at most a few times a minute by one person. Both features were multi-user thinking
cargo-culted into a local tool.

## Options
1. **Keep cache + rate limit** — defends against load that cannot occur here.
2. **Cut both** — rely on simpler mechanisms that address the actual risks.

## Decision
Cut both from v1. The real risks are covered by:
- **Query serialization** (AC2.5): one GenServer runs at most one CLI process at a time;
  extra clicks queue behind it — a hard bound on CLI load, and free back-pressure.
- **Double-submit protection** (AC8.2): the search button is disabled while a search is in
  flight — prevents accidental CLI flooding, without rate-limit machinery.

## Consequences
- Repeated identical queries re-invoke the CLI; costs nothing at this scale.
- Revisit triggers (either feature, not both): observed CLI latency making repeats painful
  → add an ETS TTL cache; app ever exposed beyond localhost → add rate limiting.
- The serialization GenServer stays regardless — it also gives the timeout/kill handling
  (AC2.3) one place to live.
