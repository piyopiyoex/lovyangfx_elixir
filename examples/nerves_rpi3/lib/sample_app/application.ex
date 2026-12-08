defmodule SampleApp.Application do
  use Application

  @impl true
  def start(_type, _args) do
    child = Supervisor.child_spec({Task, &SampleApp.draw/0}, restart: :temporary)
    Supervisor.start_link([child], strategy: :one_for_one)
  end
end
