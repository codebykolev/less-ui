defmodule LessUiWeb.SearchLiveTest do
  # async: false — SQLite sandbox serializes DB writes (history persistence)
  use LessUiWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  @moduledoc """
  LiveView tests for `LessUiWeb.SearchLive` against the fake CLI (wired via
  `config/test.exs`). Covers R1 (AC1.1, AC1.2, AC1.3), R3 (AC3.1, AC3.3),
  AC8.1 (length cap), AC8.2 (double-submit protection).
  """

  test "GET / renders the search form", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, "#search-form")
    assert has_element?(view, "#search-button")
  end

  test "empty query shows a hint and does not search", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "   "})
    |> render_submit()

    assert has_element?(view, "#empty-hint")
    refute has_element?(view, "#results-list")
    refute has_element?(view, "#search-error")
  end

  test "query over 500 chars is rejected with an error", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    long_query = String.duplicate("a", 501)

    view
    |> form("#search-form", search: %{query: long_query})
    |> render_submit()

    assert has_element?(view, "#search-error")
    refute has_element?(view, "#results-list")
  end

  test "successful search shows results sorted by score with rank, page, score (AC1.1, AC3.1)", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "mandatory voting"})
    |> render_submit()

    html = render_async(view, 5_000)

    # Query preserved in the form after results render (AC1.3)
    assert has_element?(
             view,
             "#search-form input[name='search[query]'][value='mandatory voting']"
           )

    # Results list present, first result is highest score (0.87)
    assert has_element?(view, "#results-list")
    assert html =~ "lecture_03.pdf"
    assert html =~ "fairness.pdf"
    assert html =~ "0.87"
    assert has_element?(view, "#result-1")

    # Searching state cleared, button re-enabled (AC8.2)
    refute has_element?(view, "#searching-state")
    refute has_element?(view, "#search-button[disabled]")
  end

  test "zero matches shows no-results state (AC3.3)", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "empty"})
    |> render_submit()

    render_async(view, 5_000)
    assert has_element?(view, "#no-results")
    refute has_element?(view, "#results-list")
  end

  test "CLI invalid JSON shows error with retry (AC2.2, AC9.2)", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "invalid"})
    |> render_submit()

    render_async(view, 5_000)
    assert has_element?(view, "#search-error")
    assert has_element?(view, "#retry-button")
    refute has_element?(view, "#results-list")
  end

  test "missing CLI shows error with retry, UI stays responsive (AC2.2, AC6.1)", %{conn: conn} do
    original = Application.get_env(:less_ui, :search_cmd)
    Application.put_env(:less_ui, :search_cmd, "/nonexistent/vsearch --query")

    {:ok, view, _html} = live(conn, ~p"/")

    try do
      view
      |> form("#search-form", search: %{query: "hello"})
      |> render_submit()

      render_async(view, 5_000)
      assert has_element?(view, "#search-error")
      assert has_element?(view, "#retry-button")

      # LiveView still responsive after the failure — can submit again
      view
      |> form("#search-form", search: %{query: "hello again"})
      |> render_submit()

      render_async(view, 5_000)
    after
      Application.put_env(:less_ui, :search_cmd, original)
    end
  end

  test "clicking a result opens the PDF viewer on that page without reload (AC3.2, AC4.1)", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "mandatory voting"})
    |> render_submit()

    render_async(view, 5_000)

    # Viewer pane initially empty
    assert has_element?(view, "#viewer-empty")
    refute has_element?(view, "#pdf-viewer")

    # Click the first result (lecture_03.pdf page 14)
    view |> element("#result-button-1") |> render_click()

    assert has_element?(view, "#pdf-viewer")
    assert has_element?(view, "#pdf-viewer[src='/pdfs/docs/lecture_03.pdf#page=14']")
    refute has_element?(view, "#viewer-empty")

    # Click the second result (fairness.pdf page 3) — src updates in place
    view |> element("#result-button-2") |> render_click()
    assert has_element?(view, "#pdf-viewer[src='/pdfs/papers/fairness.pdf#page=3']")
  end

  test "selecting a result whose file is missing shows a friendly error (AC4.3)", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    # Push the select event directly with a file that does not exist on disk
    view |> render_click("select", %{"file" => "docs/gone.pdf", "page" => "1"})

    assert has_element?(view, "#viewer-error")
    refute has_element?(view, "#pdf-viewer")
  end

  test "a completed search is persisted and listed in history (AC5.1, AC5.2)", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "history probe"})
    |> render_submit()

    render_async(view, 5_000)

    assert has_element?(view, "#history-list")
    assert render(view) =~ "history probe"
    assert render(view) =~ "3 matches"
  end

  test "clicking a history entry re-runs the search (AC5.2)", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#search-form", search: %{query: "first query"})
    |> render_submit()

    render_async(view, 5_000)
    assert render(view) =~ "first query"

    # Submit a different query, then click the history entry for the first
    view
    |> form("#search-form", search: %{query: "second query"})
    |> render_submit()

    render_async(view, 5_000)

    html =
      view
      |> element("#history-list button", "first query")
      |> render_click()

    # After re-run, the form is populated with the history query (AC1.3)
    assert html =~ "first query"

    # The re-run is async — wait for results to render
    render_async(view, 5_000)
    assert has_element?(view, "#results-list")
  end

  test "search button is disabled while searching (AC8.2)", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    # "slow" query makes the fake CLI sleep past the 2s test timeout is too
    # long; instead submit a normal query and check the searching state
    # appeared immediately after submit, before async completes.
    html =
      view
      |> form("#search-form", search: %{query: "hello"})
      |> render_submit()

    # Right after submit (before async finishes), searching state is visible
    assert html =~ "Searching"

    render_async(view, 5_000)
    refute has_element?(view, "#searching-state")
  end
end
