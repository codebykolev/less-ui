defmodule LessUi.Search.CliProvider do
  @moduledoc """
  `LessUi.Search.Provider` implementation that runs the configured search
  CLI as an OS process.

  Safety properties (R2 acceptance criteria):

  - **AC2.4** — the query is passed as an argv list element, never through a
    shell, so shell metacharacters in the query are inert.
  - **AC2.3** — the CLI process is killed after `search_timeout_ms`
    (default 15 s) and `{:error, :timeout}` is returned. Implemented with a
    `Port` + timer because `System.cmd/3` has no `:timeout` option; closing
    the port kills the OS process.
  - **AC2.2** — non-zero exit or invalid JSON yields `{:error, reason}`,
    never a crash.
  - Every `file` path in the response is validated against `PDF_ROOT`
    (AC4.2) before it is returned.
  """

  @behaviour LessUi.Search.Provider

  alias LessUi.Search.Match

  require Logger

  @impl true
  def search(query) do
    [executable | base_args] = search_cmd() |> String.split(" ", trim: true)
    args = base_args ++ [query, "--json"]

    run_cli(executable, args, search_timeout_ms(), pdf_root())
  end

  defp run_cli(executable, args, timeout, pdf_root) do
    port =
      try do
        Port.open(
          {:spawn_executable, String.to_charlist(executable)},
          [
            :binary,
            :exit_status,
            :stderr_to_stdout,
            {:args, Enum.map(args, &String.to_charlist/1)}
          ]
        )
      rescue
        ErlangError -> nil
      end

    if is_nil(port) do
      Logger.error("Search CLI executable not found: #{executable}")
      {:error, :cli_not_found}
    else
      run_port(port, timeout, pdf_root)
    end
  end

  defp run_port(port, timeout, pdf_root) do
    timer = Process.send_after(self(), :cli_timeout, timeout)

    result = collect_cli_output(port, timer, pdf_root, <<>>)

    Process.cancel_timer(timer)
    result
  end

  defp collect_cli_output(port, timer, pdf_root, acc) do
    receive do
      {^port, {:data, chunk}} ->
        collect_cli_output(port, timer, pdf_root, acc <> chunk)

      {^port, {:exit_status, 0}} ->
        parse_output(acc, pdf_root)

      {^port, {:exit_status, _non_zero}} ->
        {:error, :cli_failed}

      :cli_timeout ->
        Port.close(port)
        {:error, :timeout}
    end
  end

  defp parse_output(output, pdf_root) do
    with {:ok, decoded} <- safe_json_decode(output),
         {:ok, raw_matches} when is_list(raw_matches) <- fetch_matches(decoded),
         {:ok, matches} <- build_matches(raw_matches, pdf_root) do
      {:ok, Enum.take(matches, 10)}
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_json}
    end
  end

  defp safe_json_decode(output) do
    case JSON.decode(output) do
      {:ok, decoded} -> {:ok, decoded}
      {:error, _} -> {:error, :invalid_json}
    end
  end

  defp fetch_matches(%{"matches" => matches}), do: {:ok, matches}
  defp fetch_matches(_), do: {:error, :invalid_json}

  defp build_matches(raw_matches, pdf_root) do
    Enum.reduce_while(raw_matches, {:ok, []}, fn raw, {:ok, acc} ->
      with {:ok, match} <- Match.from_cli_map(raw),
           :ok <- validate_path(match.file, pdf_root) do
        {:cont, {:ok, [match | acc]}}
      else
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
    |> case do
      {:ok, matches} -> {:ok, Enum.reverse(matches)}
      other -> other
    end
  end

  @doc """
  Validates that `file` (relative to `PDF_ROOT`) resolves to a path inside
  `PDF_ROOT`. Rejects absolute paths, `..` traversal, and empty segments.
  """
  @spec validate_path(String.t(), String.t()) :: :ok | {:error, :path_traversal}
  def validate_path(file, pdf_root) do
    root = Path.expand(pdf_root)

    cond do
      file == "" or is_nil(file) ->
        {:error, :path_traversal}

      Path.type(file) == :absolute ->
        {:error, :path_traversal}

      true ->
        candidate = Path.expand(Path.join(root, file))

        if String.starts_with?(candidate, root <> "/") do
          :ok
        else
          Logger.warning("Rejected path outside PDF_ROOT: #{file}")
          {:error, :path_traversal}
        end
    end
  end

  defp search_cmd, do: Application.get_env(:less_ui, :search_cmd, "vsearch --query")
  defp search_timeout_ms, do: Application.get_env(:less_ui, :search_timeout_ms, 15_000)
  defp pdf_root, do: Application.fetch_env!(:less_ui, :pdf_root)
end
