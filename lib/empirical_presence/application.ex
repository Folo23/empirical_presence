defmodule EmpiricalPresence.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      EmpiricalPresenceWeb.Telemetry,
      {DNSCluster,
       query:
         Application.get_env(:empirical_presence, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: EmpiricalPresence.PubSub},
      EmpiricalPresence.ColorStoringGenserver,
      EmpiricalPresenceWeb.DemoRoomPresence,
      # Start a worker by calling: EmpiricalPresence.Worker.start_link(arg)
      # {EmpiricalPresence.Worker, arg},
      # Start to serve requests, typically the last entry
      EmpiricalPresenceWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: EmpiricalPresence.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    EmpiricalPresenceWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
