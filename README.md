# LessUi

A lightweight local web app that lets you search your PDF collection
semantically — and jump straight to the matching page.

> **Context:** Built following the md-File Flow (spec-driven
> development): `docs/spec.md` decides WHAT, `AGENTS.md` enforces HOW,
> ADRs remember WHY.

- **Spec:** [docs/spec.md](docs/spec.md)
- **Decisions:** [docs/adr/](docs/adr/)

---
## Quick start

* Run `mix setup` to install and setup dependencies
* (Optional) Set environment variables:
  * `PDF_ROOT` — directory containing your PDFs (default: `./pdfs`)
  * `SEARCH_CMD` — vector-search CLI command (default: `vsearch --query`)
  * `SEARCH_TIMEOUT_MS` — CLI timeout in ms (default: `15000`)
* Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

Ready to run in production? Please [check our deployment guides](https://phoenix.hexdocs.pm/deployment.html).

## Learn more

* Official website: https://www.phoenixframework.org/
* Guides: https://phoenix.hexdocs.pm/overview.html
* Docs: https://phoenix.hexdocs.pm
* Forum: https://elixirforum.com/c/phoenix-forum
* Source: https://github.com/phoenixframework/phoenix
