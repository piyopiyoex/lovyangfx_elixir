# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

import Config

config :sample_app, display: [width: 800, height: 480, framebuffer: "/dev/fb0"]

case Mix.target() do
  :host ->
    import_config "host.exs"

  target when target in [:rpi3, :rpi4] ->
    Application.start(:nerves_bootstrap)
    import_config "target.exs"

  target ->
    raise "Unsupported MIX_TARGET: #{inspect(target)} (use host, rpi3 or rpi4)"
end
