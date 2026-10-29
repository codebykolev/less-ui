defmodule LessUi.Search.Server do
  @moduledoc """
  GenServer that serializes all search queries through one process.

  Because a GenServer handles one message at a time, at most one CLI
  process runs at any moment; additional queries queue in the mailbox
  (AC2.5, ADR-0003). If the server crashes, the supervision tree restarts
  it and the web UI stays responsive (AC6.1).

  The provider module is configurable (`:search_provider`, default
  `LessUi.Search.CliProvider`) so tests can inject a fake.
  """

  use GenServer

  alias LessUi.Search.CliProvider
  alias LessUi.Search.Match

  @doc """
  Starts the server, linked to the caller.
  """
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: Keyword.get(opts, :name, __MODULE__))
  end

  @doc """
  Runs `query` through the configured provider, serialized with any other
  in-flight searches. Returns `{:ok, [Match.t()]} | {:error, reason}`.
  """
  @spec search(String.t()) :: {:ok, [Match.t()]} | {:error, atom()}
  def search(query, server \\ __MODULE__) do
    GenServer.call(server, {:search, query}, :infinity)
  end

  @impl true
  def init(_opts) do
    {:ok, %{provider: provider_module()}}
  end

  @impl true
  def handle_call({:search, query}, _from, state) do
    result = state.provider.search(query)
    {:reply, result, state}
  end

  defp provider_module do
    Application.get_env(:less_ui, :search_provider, CliProvider)
  end
end
