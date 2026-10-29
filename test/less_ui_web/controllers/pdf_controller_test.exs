defmodule LessUiWeb.PdfControllerTest do
  use LessUiWeb.ConnCase, async: true

  @moduledoc """
  Tests `GET /pdfs/*path` (R4): serves files inside `PDF_ROOT` only,
  honors single Range requests, and 404s everything else.
  """

  describe "GET /pdfs/*path" do
    test "serves a PDF inside PDF_ROOT with 200 and application/pdf", %{conn: conn} do
      conn = get(conn, ~p"/pdfs/docs/lecture_03.pdf")
      assert conn.status == 200
      assert response_content_type(conn, :pdf)
      assert get_resp_header(conn, "accept-ranges") == ["bytes"]
      assert conn.resp_body =~ "%PDF-1.4"
      # Distinct content proves we served the right file
      assert conn.resp_body =~ "LECTURE_03 unique marker"
    end

    test "serves a nested PDF path with its own distinct content", %{conn: conn} do
      conn = get(conn, ~p"/pdfs/papers/fairness.pdf")
      assert conn.status == 200
      assert response_content_type(conn, :pdf)
      assert conn.resp_body =~ "FAIRNESS unique marker"
      refute conn.resp_body =~ "LECTURE_03"
    end

    @traversal_paths [
      "/pdfs/../../etc/passwd",
      "/pdfs/../outside.pdf",
      "/pdfs/..%2F..%2Fetc%2Fpasswd",
      "/pdfs/%2e%2e%2f%2e%2e%2fetc%2fpasswd",
      "/pdfs//etc/passwd"
    ]

    test "path traversal attempts return 404", %{conn: conn} do
      for path <- @traversal_paths do
        conn = get(conn, path)
        assert conn.status == 404, "expected 404 for #{path}"
      end
    end

    test "missing file inside PDF_ROOT returns 404", %{conn: conn} do
      conn = get(conn, ~p"/pdfs/docs/does_not_exist.pdf")
      assert conn.status == 404
    end

    test "single Range request returns 206 with the requested bytes (AC4.4)", %{conn: conn} do
      full = get(conn, ~p"/pdfs/docs/lecture_03.pdf")
      size = byte_size(full.resp_body)

      conn =
        conn
        |> recycle()
        |> put_req_header("range", "bytes=0-9")
        |> get(~p"/pdfs/docs/lecture_03.pdf")

      assert conn.status == 206
      assert get_resp_header(conn, "content-range") == ["bytes 0-9/#{size}"]
      assert byte_size(conn.resp_body) == 10
      assert binary_part(full.resp_body, 0, 10) == conn.resp_body
    end

    test "open-ended Range request returns bytes from start to EOF", %{conn: conn} do
      full = get(conn, ~p"/pdfs/docs/lecture_03.pdf")
      size = byte_size(full.resp_body)

      conn =
        conn
        |> recycle()
        |> put_req_header("range", "bytes=10-")
        |> get(~p"/pdfs/docs/lecture_03.pdf")

      assert conn.status == 206
      assert get_resp_header(conn, "content-range") == ["bytes 10-#{size - 1}/#{size}"]
      assert conn.resp_body == binary_part(full.resp_body, 10, size - 10)
    end

    test "unsatisfiable Range returns 416", %{conn: conn} do
      conn =
        conn
        |> put_req_header("range", "bytes=999999-")
        |> get(~p"/pdfs/docs/lecture_03.pdf")

      assert conn.status == 416
    end
  end

  describe "PdfController.parse_range/2" do
    alias LessUiWeb.PdfController, as: Controller

    test "parses start-end" do
      assert Controller.parse_range("bytes=0-99", 1000) == {:ok, 0, 99}
    end

    test "clamps end to size-1" do
      assert Controller.parse_range("bytes=0-9999", 100) == {:ok, 0, 99}
    end

    test "parses open-ended start-" do
      assert Controller.parse_range("bytes=50-", 100) == {:ok, 50, 99}
    end

    test "parses suffix -N" do
      assert Controller.parse_range("bytes=-10", 100) == {:ok, 90, 99}
    end

    test "rejects invalid ranges" do
      assert Controller.parse_range("bytes=abc-def", 100) == :error
      assert Controller.parse_range("items=0-10", 100) == :error
      assert Controller.parse_range("bytes=100-", 100) == :error
      assert Controller.parse_range("bytes=-0", 100) == :error
    end
  end
end
