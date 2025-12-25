defmodule EmpiricalPresence.ColorStoringGenserver do
  use GenServer

  @colors ~w(red orange yellow lime cyan blue violet fuchsia rose)

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  def get_color(name) do
    GenServer.call(__MODULE__, {:get_color, name})
  end

  def set_color(name, color) do
    GenServer.call(__MODULE__, {:set_color, name, color})
  end

  def init(initial_state) do
    {:ok, initial_state}
  end

  def handle_call({:get_color, name}, _from, state) do
    {color, new_state} =
      Map.get_and_update(state, name, fn
        nil ->
          random_color = Enum.random(@colors)

          {random_color, random_color}

        color ->
          {color, color}
      end)

    {:reply, color, new_state}
  end

  def handle_call({:set_color, name, color}, _from, state) do
    {:reply, :ok, Map.put(state, name, color)}
  end
end
