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
      archives: [nerves_bootstrap: "~> 1.17"],
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: [
        sample_app: [
          overwrite: true,
          cookie: "sample_app_cookie",
          include_erts: &Nerves.erts/0,
          steps: [&Nerves.init_release/1, :assemble],
          strip_beams: Mix.env() == :prod or [keep: ["Docs"]]
        ]
      ]
    ]
  end

  def application do
    [mod: {SampleApp.Application, []}, extra_applications: [:logger, :runtime_tools]]
  end

  def cli do
    [preferred_targets: [run: :host, test: :host]]
  end

  defp deps do
    [
      {:lovyangfx_elixir, path: "../.."},
      {:nerves, "~> 2.0.0-pre.14", runtime: false},
      {:nerves_pack, "~> 0.7.0", targets: [:rpi3, :rpi4]},
      {:logger_backends, "~> 1.0", targets: [:rpi3, :rpi4]},
      {:nerves_motd, "~> 0.1.18", targets: [:rpi3, :rpi4]},
      {:input_event, "~> 1.4", targets: [:rpi3, :rpi4]},
      {:toolshed, "~> 0.3", targets: [:rpi3, :rpi4]},
      {:vintage_net, "~> 0.13", targets: [:rpi3, :rpi4]},
      {:vintage_net_wifi, "~> 0.12.5", targets: [:rpi3, :rpi4]},
      {:nerves_system_rpi3,
       github: "piyopiyoex/nerves_system_rpi3_dsi_media",
       tag: "v2.2.5-dsi-media.0",
       runtime: false,
       targets: :rpi3},
      {:nerves_system_rpi4,
       github: "piyopiyoex/nerves_system_rpi4_dsi_media",
       tag: "v2.2.5-dsi-media.0",
       runtime: false,
       targets: :rpi4}
    ]
  end
end
