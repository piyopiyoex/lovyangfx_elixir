# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.MixProject do
  use Mix.Project

  def project do
    [
      app: :sample_app,
      version: "0.1.0",
      elixir: "~> 1.17",
      archives: [nerves_bootstrap: "~> 1.11"],
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: [
        sample_app: [
          overwrite: true,
          cookie: "sample_app_cookie",
          include_erts: &Nerves.Release.erts/0,
          steps: [&Nerves.Release.init/1, :assemble]
        ]
      ]
    ]
  end

  def application do
    [mod: {SampleApp.Application, []}, extra_applications: [:logger]]
  end

  def cli do
    [preferred_targets: [run: :host, test: :host]]
  end

  defp deps do
    [
      {:lovyangfx_elixir, path: "../.."},
      {:nerves, "~> 1.11", runtime: false, targets: [:rpi3, :rpi4]},
      {:shoehorn, "~> 0.9.1", targets: [:rpi3, :rpi4]},
      {:nerves_pack, "~> 0.7.0", targets: [:rpi3, :rpi4]},
      {:logger_backends, "~> 1.0", targets: [:rpi3, :rpi4]},
      {:nerves_motd, "~> 0.1.18", targets: [:rpi3, :rpi4]},
      {:input_event, "~> 1.4", targets: [:rpi3, :rpi4]},
      {:toolshed, "~> 0.3", targets: [:rpi3, :rpi4]},
      {:nerves_system_rpi3,
       github: "piyopiyoex/nerves_system_rpi3_dsi_media",
       ref: "37b59492bf6b531288265883e27b6877e222f22d",
       runtime: false,
       targets: :rpi3},
      {:nerves_system_rpi4,
       github: "piyopiyoex/nerves_system_rpi4_dsi_media",
       ref: "d84a00d6e074e954a6dcb2c07202d4aa4ecf7aa5",
       runtime: false,
       targets: :rpi4}
    ]
  end
end
