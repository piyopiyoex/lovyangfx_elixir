# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.Application do
  use Application

  @impl true
  def start(_type, _args) do
    setup_wifi()

    children =
      case Application.get_env(:sample_app, :touch, false) do
        false -> [SampleApp]
        opts when is_list(opts) -> [SampleApp, {SampleApp.Touch, opts}]
      end

    Supervisor.start_link(children, strategy: :one_for_one, name: SampleApp.Supervisor)
  end

  if Mix.target() == :host do
    defp setup_wifi, do: :ok
  else
    defp setup_wifi do
      kv = Nerves.Runtime.KV.get_all()

      if true?(kv["wifi_force"]) or not wlan0_configured?() do
        ssid = kv["wifi_ssid"]
        passphrase = kv["wifi_passphrase"]

        if !empty?(ssid) do
          _ = VintageNetWiFi.quick_configure(ssid, passphrase)
          :ok
        end
      end
    end

    defp wlan0_configured? do
      VintageNet.get_configuration("wlan0") |> VintageNetWiFi.network_configured?()
    catch
      _, _ -> false
    end

    defp true?(""), do: false
    defp true?(nil), do: false
    defp true?("false"), do: false
    defp true?("FALSE"), do: false
    defp true?(_), do: true

    defp empty?(""), do: true
    defp empty?(nil), do: true
    defp empty?(_), do: false
  end
end
