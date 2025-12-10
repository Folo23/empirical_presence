defmodule PresenceDemoWeb.DemoRoom do
  alias PresenceDemoWeb.DemoRoomPresence
  use PresenceDemoWeb, :live_view

  @sample_names ~w(Nico
Isabella
Aileen
Jeremy
Josue
Kylan
Bella
Miya
Sidney
Kailey
Kayleigh
Frances)

  @impl true
  def mount(params = %{"room_id" => room_id}, _session, socket) do
    socket =
      if Map.has_key?(params, "name") do
        assign(socket, :name, params["name"])
      else
        random_integer_string = Enum.random(1..100) |> Integer.to_string()
        name_w_number = Enum.random(@sample_names) <> random_integer_string

        push_navigate(
          socket,
          to: ~p"/room/#{params["room_id"]}?name=#{name_w_number}"
        )
      end
      |> assign(
        :others,
        DemoRoomPresence.list(room_id)
        |> Map.delete(params["name"])
        |> Enum.map(fn {name, %{metas: metas}} -> {name, length(metas)} end)
      )

    if connected?(socket) do
      DemoRoomPresence.track(self(), room_id, params["name"], %{})
    end

    {:ok, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.theme_toggle />
    <div class="flex h-dvh justify-center items-center">
      <div class="card card-md w-96 bg-base-200">
        <div class="card-body">
          <h2 class="card-title border-b-1">You</h2>
          <span>{@name}</span>
          <h2 class="card-title border-b-1">Others</h2>
          <ul :for={{other, metas} <- @others}>
            <li>{other} | {metas}</li>
          </ul>
        </div>
      </div>
    </div>
    """
  end
end
