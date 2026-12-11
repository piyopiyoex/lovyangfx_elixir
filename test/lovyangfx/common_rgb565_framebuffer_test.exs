# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.CommonRgb565FramebufferTest do
  use ExUnit.Case, async: false

  @moduletag :native
  @moduletag tmp_dir: true

  @render_frame """
  [path, swap] = System.argv()
  :ok = LovyanGFX.init(width: 3, height: 2, framebuffer: path,
                        framebuffer_mode: :buffered_rgb565, swap_bytes: swap == "true")

  pixels = LovyanGFX.Color.pixels_le([0xF800, 0x07E0])
  :ok = LovyanGFX.render([
    {:fill_screen, :blue},
    {:create_sprite, 254, 2, 1},
    {:target, 254},
    {:push_rgb565, 0, 0, 2, 1, pixels},
    {:set_pivot, 0, 0},
    {:target, :screen},
    {:push_sprite, 254, 0, 0, :red},
    {:push_rgb565, -1, 1, 2, 1, pixels},
    {:delete_sprite, 254}
  ])

  {:error, {:sprite_not_found, 254}} = LovyanGFX.render([{:target, 254}])
  :ok = LovyanGFX.close()
  """

  test "LE RGB565 images and nonblack transparency are independent of framebuffer byte order", %{
    tmp_dir: tmp_dir
  } do
    shim = Path.join(tmp_dir, "framebuffer_ioctl.so")
    source = Path.expand("../support/framebuffer_ioctl.c", __DIR__)
    {output, status} = System.cmd("cc", ["-shared", "-fPIC", source, "-ldl", "-o", shim])
    assert status == 0, output

    path = Path.join(tmp_dir, "framebuffer")
    ebin = LovyanGFX |> :code.which() |> List.to_string() |> Path.dirname()
    padding = fn count -> :binary.copy(<<0xA5>>, count) end

    for swap <- [false, true] do
      File.write!(path, padding.(44))

      {output, status} =
        System.cmd("elixir", ["-pa", ebin, "-e", @render_frame, "--", path, to_string(swap)],
          env: [{"LD_PRELOAD", shim}, {"LOVYANGFX_TEST_FRAMEBUFFER", path}],
          stderr_to_stdout: true
        )

      assert status == 0, output

      <<first::binary-size(6), second::binary-size(6)>> =
        Enum.map_join([0x001F, 0x07E0, 0x001F, 0x07E0, 0x001F, 0x001F], fn pixel ->
          if swap, do: <<pixel::little-16>>, else: <<pixel::big-16>>
        end)

      assert File.read!(path) == padding.(13) <> first <> padding.(5) <> second <> padding.(14)
    end
  end
end
