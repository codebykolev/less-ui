defmodule LessUiWeb.PageController do
  use LessUiWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
