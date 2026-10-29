defmodule LessUi.Search.Provider do
  @moduledoc """
  Behaviour for search providers.

  The CLI tool is wrapped behind this single callback so it can be mocked
  in tests and swapped later (e.g. for an HTTP-based provider). See R2 in
  `docs/spec.md`.
  """

  alias LessUi.Search.Match

  @doc """
  Runs a semantic search for `query`.

  Returns `{:ok, [%Match{}]}` on success (up to 10 matches) or
  `{:error, reason}` on any failure — non-zero exit, invalid JSON,
  timeout, invalid match data. Never raises.
  """
  @callback search(query :: String.t()) :: {:ok, [Match.t()]} | {:error, atom()}
end
