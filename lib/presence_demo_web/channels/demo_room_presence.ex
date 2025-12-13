defmodule PresenceDemoWeb.DemoRoomPresence do
  @moduledoc """
  Provides presence tracking to channels and processes.

  See the [`Phoenix.Presence`](https://hexdocs.pm/phoenix/Phoenix.Presence.html)
  docs for more details.
  """
  use Phoenix.Presence,
    otp_app: :presence_demo,
    pubsub_server: PresenceDemo.PubSub

  alias PresenceDemo.ColorStoringGenserver

  def init(_opts), do: {:ok, %{}}

  def fetch(_topic, presences) do
    presences
    |> Enum.map(fn {id, data} ->
      {id, Map.put(data, :color, ColorStoringGenserver.get_color(id))}
    end)
    |> Map.new()
  end

  def handle_metas(_topic, _diff, _presences, state) do
    {:ok, state}
  end
end
