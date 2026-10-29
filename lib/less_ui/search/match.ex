defmodule LessUi.Search.Match do
  @moduledoc """
  A single search result returned by the CLI: a score, the PDF file
  (relative to the configured `PDF_ROOT`), and the 1-based page number.

  `document_name` is the file's basename, shown in the UI instead of the
  full relative path.
  """

  @type t :: %__MODULE__{
          score: float(),
          file: String.t(),
          page: pos_integer(),
          document_name: String.t()
        }

  defstruct [:score, :file, :page, :document_name]

  @doc """
  Builds a `%Match{}` from a raw CLI map (`%{"score" => _, "file" => _, "page" => _}`).

  Returns `{:ok, match}` or `{:error, reason}` if a field is missing or
  has the wrong type.
  """
  @spec from_cli_map(map()) :: {:ok, t()} | {:error, atom()}
  def from_cli_map(%{"score" => score, "file" => file, "page" => page})
      when is_number(score) and is_binary(file) and is_integer(page) and page > 0 do
    {:ok,
     %__MODULE__{score: score * 1.0, file: file, page: page, document_name: Path.basename(file)}}
  end

  def from_cli_map(_), do: {:error, :invalid_match}
end
