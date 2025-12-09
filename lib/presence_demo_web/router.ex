defmodule PresenceDemoWeb.Router do
  use PresenceDemoWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {PresenceDemoWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", PresenceDemoWeb do
    pipe_through :browser

    get "/", PageController, :home

    live "/room/:room_id", DemoRoom
  end

  # Other scopes may use custom stacks.
  # scope "/api", PresenceDemoWeb do
  #   pipe_through :api
  # end
end
