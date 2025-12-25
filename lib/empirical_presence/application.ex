defmodule PresenceDemo.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      PresenceDemoWeb.Telemetry,
      {DNSCluster,
       query: Application.get_env(:presence_demo, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: PresenceDemo.PubSub},
      PresenceDemo.ColorStoringGenserver,
      PresenceDemoWeb.DemoRoomPresence,
      # Start a worker by calling: PresenceDemo.Worker.start_link(arg)
      # {PresenceDemo.Worker, arg},
      # Start to serve requests, typically the last entry
      PresenceDemoWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: PresenceDemo.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    PresenceDemoWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
