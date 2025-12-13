defmodule PresenceDemoWeb.DemoRoom do
  alias PresenceDemoWeb.DemoRoomPresence
  use PresenceDemoWeb, :live_view

  @sample_names ~w(Nico Isabella Aileen Jeremy Josue Kylan Bella
  Miya Sidney Kailey Kayleigh Frances)

  @sample_devices ~w(Browser Phone Tablet Refrigerator)

  @colors ~w(red orange yellow lime cyan blue violet fuchsia rose)
  # Color names for Tailscale to find
  # bg-red-700
  # bg-orange-700
  # bg-yellow-700
  # bg-lime-700
  # bg-cyan-700
  # bg-blue-700
  # bg-violet-700
  # bg-fuchsia-700
  # bg-rose-700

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
        %{}
      )
      |> assign(:room_id, params["room_id"])
      |> assign(:name, params["name"])
      |> assign(:colors, @colors)
      |> assign(:device_types, @sample_devices)
      |> assign(:presence_data, %{
        color: "red",
        metas: [%{phx_ref: "asdkjf", device_type: "Browser"}]
      })

    socket =
      if connected?(socket) do
        DemoRoomPresence.track(self(), room_id, params["name"], %{
          device_type: Enum.random(@sample_devices)
        })

        presence_data = DemoRoomPresence.list(room_id)

        assign(
          socket,
          :others,
          Map.delete(presence_data, params["name"])
        )
        |> assign(:colors, @colors)
        |> assign(:device_types, @sample_devices)
        |> assign(:presence_data, presence_data[params["name"]])
      else
        socket
      end

    {:ok, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.theme_toggle />
    <div class="flex h-dvh justify-center items-center">
      <div class="card card-md w-96 bg-base-200">
        <div class="card-body p-3">
          <h2 class="card-title border-b-1">You</h2>
          <div class="flex justify-between">
            <.color_menu colors={@colors} />
            <.device_menu device_types={@device_types} />
          </div>
          <.connection_card username={@name} presence_data={@presence_data} />
          <h2 class="card-title border-b-1">Others</h2>
          <ul :for={{other_username, other_presence_data} <- @others}>
            <li>
              <.connection_card
                username={other_username}
                presence_data={other_presence_data}
              />
            </li>
          </ul>
        </div>
      </div>
    </div>
    """
  end

  @impl true
  def handle_event("device_selected", %{"device" => device}, socket) do
    DemoRoomPresence.update(
      self(),
      socket.assigns.room_id,
      socket.assigns.name,
      fn meta -> Map.put(meta, :device_type, device) end
    )

    {:noreply, socket}
  end

  @impl true
  def handle_event("color_selected", %{"color" => color}, socket) do
    PresenceDemo.ColorStoringGenserver.set_color(socket.assigns.name, color)

    {:noreply, socket}
  end
end
