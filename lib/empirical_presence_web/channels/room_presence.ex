defmodule EmpiricalPresenceWeb.DemoRoomPresence do
  @moduledoc """
  Provides presence tracking to channels and processes.

  See the [`Phoenix.Presence`](https://hexdocs.pm/phoenix/Phoenix.Presence.html)
  docs for more details.
  """
  use Phoenix.Presence,
    otp_app: :empirical_presence,
    pubsub_server: EmpiricalPresence.PubSub

  alias EmpiricalPresence.ColorStoringGenserver

  def init(_opts), do: {:ok, %{}}

  def fetch(_topic, presences) do
    presences
    |> Enum.map(fn {id, data} ->
      {id, Map.put(data, :color, ColorStoringGenserver.get_color(id))}
    end)
    |> Map.new()
  end

  def handle_metas(topic, %{joins: joins, leaves: leaves}, presences, state) do
    if not Enum.empty?(leaves) do
      Phoenix.PubSub.local_broadcast(
        EmpiricalPresence.PubSub,
        "presence:#{topic}",
        {__MODULE__, {:removes, leaves}}
      )
    end

    if not Enum.empty?(joins) do
      Phoenix.PubSub.local_broadcast(
        EmpiricalPresence.PubSub,
        "presence:#{topic}",
        {__MODULE__, {:joins, joins}}
      )
    end

    for {presence_id, _data} <- leaves,
        not Map.has_key?(presences, presence_id) do
      Phoenix.PubSub.local_broadcast(
        EmpiricalPresence.PubSub,
        "presence:#{topic}",
        {__MODULE__, {:left, presence_id}}
      )
    end

    {:ok, state}
  end

  def subscribe_and_track(topic, name, metas) do
    Phoenix.PubSub.subscribe(EmpiricalPresence.PubSub, "presence:#{topic}")

    track(self(), topic, name, metas)
  end

  def update_metas(topic, name, meta_updates) do
    update(self(), topic, name, fn current_meta ->
      Map.merge(current_meta, meta_updates)
    end)
  end
end
