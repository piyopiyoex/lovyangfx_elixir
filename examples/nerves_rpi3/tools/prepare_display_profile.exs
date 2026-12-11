# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

Code.require_file("display_profile.exs", __DIR__)

case {System.argv(), System.get_env("MIX_TARGET", "rpi3")} do
  {["rpi_7inch"], "rpi3"} ->
    DisplayProfile.prepare!("rpi_7inch", Path.expand("..", __DIR__), :rpi3)

  {["rpi_7inch"], "rpi4"} ->
    DisplayProfile.prepare!("rpi_7inch", Path.expand("..", __DIR__), :rpi4)

  _ ->
    IO.puts(
      :stderr,
      "Usage: MIX_TARGET=rpi3|rpi4 elixir tools/prepare_display_profile.exs rpi_7inch"
    )

    System.halt(1)
end
