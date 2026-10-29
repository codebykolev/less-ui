defmodule LessUi.PdfPaths do
  @moduledoc """
  Shared path safety: resolves a PDF-relative path against the configured
  `PDF_ROOT` and guarantees the result stays inside it.

  Used by both the CLI adapter (validating `file` fields in CLI responses)
  and the PDF-serving controller (validating URL paths) — AC4.2.
  """

  require Logger

  @doc """
  Validates that `file` (relative to `pdf_root`) resolves to a path inside
  `pdf_root`. Rejects absolute paths, `..` traversal, and empty segments.
  """
  @spec validate(String.t(), String.t()) :: :ok | {:error, :path_traversal}
  def validate(file, pdf_root) do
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

  @doc """
  Resolves `file` against `pdf_root`, returning `{:ok, absolute_path}` if the
  path is inside the root, or `{:error, :path_traversal}` otherwise.
  """
  @spec resolve(String.t(), String.t()) :: {:ok, String.t()} | {:error, :path_traversal}
  def resolve(file, pdf_root) do
    with :ok <- validate(file, pdf_root) do
      {:ok, Path.expand(Path.join(Path.expand(pdf_root), file))}
    end
  end
end
