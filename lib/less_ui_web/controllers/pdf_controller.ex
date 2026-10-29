defmodule LessUiWeb.PdfController do
  @moduledoc """
  Serves PDF files from the configured `PDF_ROOT` at `/pdfs/*path`.

  Security: every request path is validated against `PDF_ROOT`
  (`LessUi.PdfPaths`) — traversal attempts like `../../etc/passwd`
  resolve outside the root and get a 404 (AC4.2). Missing files also
  404 (AC4.3 shows a friendly UI message instead of a blank iframe).

  Performance: single `Range: bytes=start-end` requests are answered
  with `206 Partial Content` and only the requested byte range (AC4.4),
  so the browser's native PDF viewer fetches just what it needs.
  """

  use LessUiWeb, :controller

  alias LessUi.PdfPaths

  def show(conn, %{"path" => path_segments}) do
    path = Enum.join(path_segments, "/")
    pdf_root = Application.fetch_env!(:less_ui, :pdf_root)

    with {:ok, absolute} <- PdfPaths.resolve(path, pdf_root),
         true <- File.regular?(absolute) do
      serve_pdf(conn, absolute)
    else
      _ -> send_not_found(conn)
    end
  end

  defp serve_pdf(conn, absolute) do
    case get_req_header(conn, "range") do
      [range_header] -> serve_range(conn, absolute, range_header)
      _ -> send_whole_file(conn, absolute)
    end
  end

  defp send_whole_file(conn, absolute) do
    size = File.stat!(absolute).size

    conn
    |> put_resp_content_type("application/pdf")
    |> put_resp_header("accept-ranges", "bytes")
    |> put_resp_header("content-length", Integer.to_string(size))
    |> send_file(200, absolute)
  end

  defp serve_range(conn, absolute, range_header) do
    size = File.stat!(absolute).size

    with {:ok, start, stop} <- parse_range(range_header, size) do
      length = stop - start + 1

      conn
      |> put_resp_content_type("application/pdf")
      |> put_resp_header("accept-ranges", "bytes")
      |> put_resp_header("content-range", "bytes #{start}-#{stop}/#{size}")
      |> put_resp_header("content-length", Integer.to_string(length))
      |> send_file(206, absolute, start, length)
    else
      :error ->
        conn
        |> put_resp_header("content-range", "bytes */#{size}")
        |> send_resp(416, "")
    end
  end

  @doc """
  Parses a single `Range: bytes=start-end` header against `size`.
  Supports `start-end`, `start-` (open-ended), and `-suffix` (last N bytes).
  Returns `{:ok, start, stop}` with inclusive bounds, or `:error`.
  """
  @spec parse_range(String.t(), non_neg_integer()) ::
          {:ok, non_neg_integer(), non_neg_integer()} | :error
  def parse_range("bytes=" <> spec, size) when size > 0 do
    case String.split(spec, "-", parts: 2) do
      [start_s, ""] ->
        with {start, _} <- Integer.parse(start_s),
             true <- start >= 0 and start < size do
          {:ok, start, size - 1}
        else
          _ -> :error
        end

      ["", suffix_s] ->
        with {suffix, _} <- Integer.parse(suffix_s),
             true <- suffix > 0 do
          start = max(size - suffix, 0)
          {:ok, start, size - 1}
        else
          _ -> :error
        end

      [start_s, stop_s] ->
        with {start, _} <- Integer.parse(start_s),
             {stop, _} <- Integer.parse(stop_s),
             true <- start >= 0 and stop >= start and start < size do
          {:ok, start, min(stop, size - 1)}
        else
          _ -> :error
        end

      _ ->
        :error
    end
  end

  def parse_range(_, _), do: :error

  defp send_not_found(conn) do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(404, "Not found")
  end
end
