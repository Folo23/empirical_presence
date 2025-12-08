defmodule PresenceDemoWeb.PageController do
  use PresenceDemoWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
