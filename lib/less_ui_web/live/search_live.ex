defmodule LessUiWeb.SearchLive do
  @moduledoc """
  Home page LiveView: search form, searching state, and results list.

  Covers R1 (search input), AC2.5 (queries serialized through
  `LessUi.Search.Server`), AC8.1 (500-char cap), AC8.2 (double-submit
  protection via disabled button), and R3 (results display).
  """

  use LessUiWeb, :live_view

  alias LessUi.Search.Server

  @max_query_length 500

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:form, to_form(%{"query" => ""}, as: :search))
     |> assign(:searching, false)
     |> assign(:matches, nil)
     |> assign(:error, nil)
     |> assign(:empty_hint, false)
     |> assign(:last_query, nil)}
  end

  @impl true
  def handle_event("retry", _params, socket) do
    query = socket.assigns.last_query || ""
    handle_event("search", %{"search" => %{"query" => query}}, socket)
  end

  @impl true
  def handle_event("search", %{"search" => %{"query" => query}}, socket) do
    query = String.trim(query)

    cond do
      query == "" ->
        {:noreply, assign(socket, :empty_hint, true)}

      String.length(query) > @max_query_length ->
        {:noreply,
         socket
         |> assign(:error, "Query is too long (max #{@max_query_length} characters).")
         |> assign(:empty_hint, false)}

      true ->
        socket =
          socket
          |> assign(:searching, true)
          |> assign(:matches, nil)
          |> assign(:error, nil)
          |> assign(:empty_hint, false)
          |> assign(:last_query, query)
          |> assign(:form, to_form(%{"query" => query}, as: :search))
          |> start_async(:search, fn -> Server.search(query) end)

        {:noreply, socket}
    end
  end

  @impl true
  def handle_async(:search, {:ok, result}, socket) do
    case result do
      {:ok, []} ->
        {:noreply, finish_search(socket, matches: [], error: nil)}

      {:ok, matches} ->
        sorted = Enum.sort_by(matches, & &1.score, :desc)
        {:noreply, finish_search(socket, matches: sorted, error: nil)}

      {:error, reason} ->
        {:noreply, finish_search(socket, matches: nil, error: error_message(reason))}
    end
  end

  def handle_async(:search, {:exit, reason}, socket) do
    {:noreply, finish_search(socket, matches: nil, error: "Search failed: #{inspect(reason)}")}
  end

  defp finish_search(socket, opts) do
    socket
    |> assign(:searching, false)
    |> assign(:matches, Keyword.get(opts, :matches))
    |> assign(:error, Keyword.get(opts, :error))
  end

  defp error_message(:timeout), do: "Search timed out. Please try again."

  defp error_message(:cli_not_found),
    do: "Search tool is not installed or not found. Please try again."

  defp error_message(:cli_failed), do: "Search tool failed. Please try again."
  defp error_message(:invalid_json), do: "Search tool returned invalid data. Please try again."
  defp error_message(:path_traversal), do: "Search returned an invalid file path."
  defp error_message(other), do: "Search failed (#{other}). Please try again."

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-3xl">
        <h1 class="text-2xl font-bold mb-1">Semantic PDF Search</h1>
        <p class="text-base-content/70 mb-6">
          Search your PDF collection with natural language and jump to the matching page.
        </p>

        <.form for={@form} id="search-form" phx-submit="search" class="flex gap-2">
          <.input
            field={@form[:query]}
            type="text"
            placeholder="e.g. the argument against mandatory voting"
            class="input flex-1"
            autocomplete="off"
            phx-debounce="300"
          />
          <button
            type="submit"
            id="search-button"
            class="btn btn-primary"
            disabled={@searching}
          >
            <%= if @searching do %>
              <span class="loading loading-spinner loading-sm"></span> Searching…
            <% else %>
              Search
            <% end %>
          </button>
        </.form>

        <%= if @empty_hint do %>
          <p id="empty-hint" class="text-sm text-warning mt-2">Enter a query to search.</p>
        <% end %>

        <%= if @error do %>
          <div id="search-error" class="alert alert-error mt-4" role="alert">
            <.icon name="hero-exclamation-triangle" class="size-5" />
            <span>{@error}</span>
            <button id="retry-button" class="btn btn-sm btn-ghost" phx-click="retry">
              Retry
            </button>
          </div>
        <% end %>

        <%= if @searching do %>
          <div id="searching-state" class="mt-6 text-base-content/60 flex items-center gap-2">
            <span class="loading loading-spinner loading-md"></span> Searching your PDFs…
          </div>
        <% end %>

        <%= if @matches != nil and not @searching do %>
          <%= if @matches == [] do %>
            <div id="no-results" class="mt-6 alert alert-info">
              <.icon name="hero-magnifying-glass" class="size-5" />
              <span>No results found. Try rephrasing your query.</span>
            </div>
          <% else %>
            <ol id="results-list" class="mt-6 space-y-2">
              <%= for {match, rank} <- Enum.with_index(@matches, 1) do %>
                <li
                  id={"result-#{rank}"}
                  class="flex items-center justify-between rounded-lg border border-base-300 px-4 py-3 hover:bg-base-200 transition"
                >
                  <div class="flex items-center gap-3">
                    <span class="badge badge-primary badge-sm">#{rank}</span>
                    <span class="font-medium">{match.document_name}</span>
                    <span class="text-sm text-base-content/60">page {match.page}</span>
                  </div>
                  <span class="text-sm font-mono text-base-content/70">
                    {Float.round(match.score, 3)}
                  </span>
                </li>
              <% end %>
            </ol>
          <% end %>
        <% end %>
      </div>
    </Layouts.app>
    """
  end
end
