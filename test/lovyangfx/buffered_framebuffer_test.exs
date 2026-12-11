# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.BufferedFramebufferTest do
  use ExUnit.Case, async: false

  @moduletag :native
  @moduletag tmp_dir: true

  # Run each configuration in a fresh VM because the native display is initialized once.
  @render_frame """
  [path, swap, rotation] = System.argv()
  opts = [width: 3, height: 2, framebuffer: path, framebuffer_mode: :buffered_rgb565,
          swap_bytes: swap == "true"]
  opts = if rotation == "default", do: opts, else: opts ++ [output_rotation: String.to_integer(rotation)]

  :ok = LovyanGFX.start(opts)
  3 = LovyanGFX.width()
  2 = LovyanGFX.height()
  0 = LovyanGFX.rotation()

  :ok = LovyanGFX.render([
    {:draw_pixel, 0, 0, 0xF800}, {:draw_pixel, 1, 0, 0x07E0}, {:draw_pixel, 2, 0, 0x001F},
    {:draw_pixel, 0, 1, 0x1234}, {:draw_pixel, 1, 1, 0xABCD}, {:draw_pixel, 2, 1, 0x5678}
  ])

  frame = File.read!(path)
  :ok = LovyanGFX.render([{:set_rotation, 2}])
  2 = LovyanGFX.rotation()
  ^frame = File.read!(path)

  :ok = LovyanGFX.render([{:set_rotation, 1}])
  1 = LovyanGFX.rotation()
  2 = LovyanGFX.width()
  3 = LovyanGFX.height()
  ^frame = File.read!(path)
  """

  test "presents RGB565 bytes at the framebuffer offsets without overwriting padding", %{
    tmp_dir: tmp_dir
  } do
    shim = Path.join(tmp_dir, "framebuffer_ioctl.so")
    source = Path.expand("../support/framebuffer_ioctl.c", __DIR__)
    {output, status} = System.cmd("cc", ["-shared", "-fPIC", source, "-ldl", "-o", shim])
    assert status == 0, output

    path = Path.join(tmp_dir, "framebuffer")
    ebin = LovyanGFX |> :code.which() |> List.to_string() |> Path.dirname()
    padding = fn count -> :binary.copy(<<0xA5>>, count) end

    for rotation <- ["default", "0", "180"], swap_bytes <- [false, true] do
      File.write!(path, padding.(44))

      {output, status} =
        System.cmd(
          "elixir",
          ["-pa", ebin, "-e", @render_frame, "--", path, to_string(swap_bytes), rotation],
          env: [{"LD_PRELOAD", shim}, {"LOVYANGFX_TEST_FRAMEBUFFER", path}],
          stderr_to_stdout: true
        )

      assert status == 0, output

      pixels = [0xF800, 0x07E0, 0x001F, 0x1234, 0xABCD, 0x5678]
      pixels = if rotation == "180", do: Enum.reverse(pixels), else: pixels

      <<first_row::binary-size(6), second_row::binary-size(6)>> =
        Enum.map_join(pixels, fn pixel ->
          if swap_bytes, do: <<pixel::little-16>>, else: <<pixel::big-16>>
        end)

      # The 3x2 image starts at (1, 1) in a 44-byte, 11-byte-stride mapping.
      expected = padding.(13) <> first_row <> padding.(5) <> second_row <> padding.(14)

      assert File.read!(path) == expected,
             "unexpected framebuffer bytes with rotation #{rotation} and swap_bytes #{swap_bytes}"
    end
  end
end
