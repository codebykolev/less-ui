defmodule LessUi do
  @moduledoc """
  LessUi keeps the contexts that define your domain
  and business logic.

  Contexts are also responsible for managing your data, regardless
  if it comes from the database, an external API or others.
  """

  @doc """
  Returns the IP the HTTP server binds to (AC8.3): loopback by default,
  all interfaces only when `PHX_BIND_ALL=1` — this is a single-user local
  tool, so exposure must be explicit.
  """
  @spec bind_ip(String.t() | nil) :: :inet.ip_address()
  def bind_ip(phx_bind_all) do
    if phx_bind_all == "1", do: {0, 0, 0, 0}, else: {127, 0, 0, 1}
  end
end
