defmodule SampleApp.MixProject do
  use Mix.Project

  def project do
    [
      app: :sample_app,
      version: "0.1.0",
      elixir: "~> 1.17",
      archives: [nerves_bootstrap: "~> 1.11"],
      deps: deps(),
      releases: [
        sample_app: [
          include_erts: &Nerves.erts/0,
          steps: [&Nerves.init_release/1, :assemble]
        ]
      ]
    ]
  end

  def application do
    [mod: {SampleApp.Application, []}, extra_applications: [:logger]]
  end

  defp deps do
    [
      {:lovyangfx_elixir, path: "../.."},
      {:nerves, "~> 1.11", runtime: false, targets: :rpi3},
      {:nerves_pack, "~> 0.7.0", targets: :rpi3},
      {:nerves_system_rpi3,
       github: "piyopiyoex/nerves_system_rpi3_dsi_media",
       ref: "37b59492bf6b531288265883e27b6877e222f22d",
       runtime: false,
       targets: :rpi3}
    ]
  end
end
