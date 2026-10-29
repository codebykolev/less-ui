defmodule LessUiWeb.Router do
  use LessUiWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {LessUiWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", LessUiWeb do
    pipe_through :browser

    live "/", SearchLive
    get "/pdfs/*path", PdfController, :show
  end

  # Other scopes may use custom stacks.
  # scope "/api", LessUiWeb do
  #   pipe_through :api
  # end
end
