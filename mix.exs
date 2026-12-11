# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.MixProject do
  use Mix.Project

  @app :lovyangfx_elixir
  @version "0.1.0"
  @source_url "https://github.com/piyopiyoex/lovyangfx_elixir"

  def project do
    [
      app: @app,
      version: @version,
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      compilers: [:elixir_make] ++ Mix.compilers(),
      make_targets: ["all"],
      make_clean: ["clean"],
      deps: deps(),
      package: package(),
      description: description(),
      homepage_url: @source_url,
      source_url: @source_url,
      docs: docs()
    ]
  end

  def cli do
    [
      preferred_targets: [run: :host, test: :host]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:elixir_make, "~> 0.8", runtime: false},
      {:ex_doc, "~> 0.40", only: [:dev, :docs], runtime: false},
      {:mox, "~> 1.1", only: :test}
    ]
  end

  defp description do
    "Elixir/NIF wrapper for LovyanGFX framebuffer rendering."
  end

  defp package do
    [
      files: [
        "lib",
        "config",
        "c_src/icons.cpp",
        "c_src/lovyangfx_nif.cpp",
        "priv/.gitkeep",
        "Makefile",
        "LICENSES",
        "NOTICE",
        "REUSE.toml",
        "README.md",
        "CHANGELOG.md",
        "docs/api-guide.md",
        "docs/reference.md",
        "docs/font-coverage.md",
        "docs/font-coverage.txt",
        "docs/visual-extended.md",
        "mix.exs",
        ".formatter.exs",
        "tools/update_lovyangfx"
      ],
      licenses: [
        "Apache-2.0",
        "BSD-2-Clause",
        "CC-BY-4.0",
        "CC0-1.0"
      ],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      extras: [
        "README.md",
        "CHANGELOG.md",
        "docs/api-guide.md",
        "docs/reference.md",
        "docs/font-coverage.md",
        "docs/font-coverage.txt",
        "docs/visual-extended.md"
      ]
    ]
  end
end
