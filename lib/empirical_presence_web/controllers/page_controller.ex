defmodule EmpiricalPresenceWeb.PageController do
  use EmpiricalPresenceWeb, :controller

  def home(conn, _params) do
    redirect(conn, to: ~p"/room/#{random_room_string()}")
  end

  defp random_room_string() do
    Stream.repeatedly(fn -> Enum.random(?a..?z) end)
    |> Enum.take(10)
    |> List.to_string()
  end
end
