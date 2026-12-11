# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.Application do
  use Application

  @impl true
  def start(_type, _args) do
    children =
      case Application.get_env(:sample_app, :touch, false) do
        false -> [SampleApp]
        opts when is_list(opts) -> [SampleApp, {SampleApp.Touch, opts}]
      end

    Supervisor.start_link(children, strategy: :one_for_one, name: SampleApp.Supervisor)
  end
end
