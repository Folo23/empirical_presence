defmodule EmpiricalPresenceWeb.Room do
  alias EmpiricalPresenceWeb.RoomPresence
  use EmpiricalPresenceWeb, :live_view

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
        RoomPresence.subscribe_and_track(room_id, params["name"], %{
          device_type: Enum.random(@sample_devices)
        })

        presence_data = RoomPresence.list(room_id)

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
    <div class="h-dvh flex flex-col p-3">
      <div class="flex justify-between">
        <div class="flex gap-2">
          <.link
            class="btn"
            target="_blank"
            navigate={~p"/room/#{@room_id}?name=#{@name}"}
          >
            New tab with same user
          </.link>
          <.link class="btn" target="_blank" navigate={~p"/room/#{@room_id}"}>
            New tab with different user
          </.link>
          <.link class="btn" target="_blank" navigate={~p"/"}>
            New tab with different user in a different room
          </.link>
        </div>
        <Layouts.theme_toggle />
      </div>
      <div class="flex h-full justify-center items-center">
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
    </div>
    """
  end

  @impl true
  def handle_event("device_selected", %{"device" => device}, socket) do
    RoomPresence.update_metas(
      socket.assigns.room_id,
      socket.assigns.name,
      %{device_type: device}
    )

    {:noreply, socket}
  end

  @impl true
  def handle_event("color_selected", %{"color" => color}, socket) do
    EmpiricalPresence.ColorStoringGenserver.set_color(
      socket.assigns.name,
      color
    )

    {:noreply, socket}
  end

  @impl true
  def handle_info(
        {EmpiricalPresenceWeb.RoomPresence, {:removes, removed_presences}},
        socket
      ) do
    {current_removes, other_removes} =
      Map.split(removed_presences, [socket.assigns.name])

    new_presence_data =
      if not Enum.empty?(current_removes) do
        to_remove =
          current_removes[socket.assigns.name].metas
          |> Enum.map(& &1.phx_ref)
          |> MapSet.new()

        Map.update(socket.assigns.presence_data, :metas, nil, fn metas ->
          Enum.reject(metas, &MapSet.member?(to_remove, &1.phx_ref))
        end)
      else
        socket.assigns.presence_data
      end

    new_others =
      Enum.map(socket.assigns.others, fn {other_id, other_data} ->
        if Map.has_key?(other_removes, other_id) do
          phx_refs_to_remove =
            other_removes[other_id].metas
            |> Enum.map(& &1.phx_ref)
            |> MapSet.new()

          new_metas =
            Enum.reject(
              other_data.metas,
              &MapSet.member?(phx_refs_to_remove, &1.phx_ref)
            )

          {other_id, %{other_data | metas: new_metas}}
        else
          {other_id, other_data}
        end
      end)
      |> Map.new()

    {:noreply,
     assign(socket, :presence_data, new_presence_data)
     |> assign(:others, new_others)}
  end

  @impl true
  def handle_info(
        {EmpiricalPresenceWeb.RoomPresence, {:joins, joined_presences}},
        socket
      ) do
    {current_joins, other_joins} =
      Map.split(joined_presences, [socket.assigns.name])

    new_presence =
      if not Enum.empty?(current_joins) do
        Map.merge(
          socket.assigns.presence_data,
          current_joins[socket.assigns.name],
          fn
            :metas, old_metas, new_metas ->
              (old_metas ++ new_metas) |> Enum.dedup()

            _key, _old_value, new_value ->
              new_value
          end
        )
      else
        socket.assigns.presence_data
      end

    new_others =
      if not Enum.empty?(other_joins) do
        Map.merge(socket.assigns.others, other_joins, fn
          :metas, old_metas, new_metas ->
            old_metas ++ new_metas

          _key, _old_value, new_value ->
            new_value
        end)
      else
        socket.assigns.others
      end

    {:noreply,
     assign(socket, :presence_data, new_presence) |> assign(:others, new_others)}
  end

  @impl true
  def handle_info(
        {EmpiricalPresenceWeb.RoomPresence, {:left, departed_presence_id}},
        socket
      ) do
    {:noreply,
     update(socket, :others, fn other_presences ->
       Map.delete(other_presences, departed_presence_id)
     end)}
  end
end
