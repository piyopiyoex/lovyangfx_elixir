# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.SpriteCompositionFramebufferTest do
  use ExUnit.Case, async: false

  @moduletag :native
  @moduletag tmp_dir: true

  @render_frame """
  [path] = System.argv()
  :ok = LovyanGFX.init(width: 3, height: 2, framebuffer: path, framebuffer_mode: :buffered_rgb565)
  :ok = LovyanGFX.render([
    {:fill_screen, :black},
    {:create_sprite, 1, 2, 1, 16},
    {:create_sprite, "1", 2, 1, 16},
    {:target, 1},
    {:fill_screen, :black},
    {:draw_pixel, 0, 0, :red},
    {:set_pivot, 0, 0},
    {:target, "1"},
    {:fill_screen, :blue},
    {:push_sprite, 1, 0, 0, :black}
  ], display: false)

  # The target must reset to screen for this separate call.
  :ok = LovyanGFX.render([{:push_sprite, "1", 0, 0}, {:push_sprite, 1, 2, 1}])
  # The second transfer clips at the right edge; the other pixel must be unchanged.
  frame = File.read!(path)

  {:error, {:sprite_not_found, 254}} = LovyanGFX.render([
    {:draw_pixel, 2, 0, :green}, {:target, 254}
  ])
  # Failed render must not automatically publish the buffered frame.
  ^frame = File.read!(path)

  {:error, {:sprite_already_exists, 1}} = LovyanGFX.render([{:create_sprite, 1, 1, 1}])
  {:error, {:sprite_in_use, 1}} = LovyanGFX.render([{:target, 1}, {:delete_sprite, 1}])
  {:error, {:invalid_sprite_transfer, 1}} = LovyanGFX.render([{:target, 1}, {:push_sprite, 1, 0, 0}])
  :ok = LovyanGFX.close()
  """

  test "composes sprites on the selected target, clips and presents only successful batches", %{
    tmp_dir: tmp_dir
  } do
    shim = Path.join(tmp_dir, "framebuffer_ioctl.so")
    source = Path.expand("../support/framebuffer_ioctl.c", __DIR__)
    {output, status} = System.cmd("cc", ["-shared", "-fPIC", source, "-ldl", "-o", shim])
    assert status == 0, output

    path = Path.join(tmp_dir, "framebuffer")
    ebin = LovyanGFX |> :code.which() |> List.to_string() |> Path.dirname()
    padding = fn count -> :binary.copy(<<0xA5>>, count) end
    File.write!(path, padding.(44))

    {output, status} =
      System.cmd("elixir", ["-pa", ebin, "-e", @render_frame, "--", path],
        env: [{"LD_PRELOAD", shim}, {"LOVYANGFX_TEST_FRAMEBUFFER", path}],
        stderr_to_stdout: true
      )

    assert status == 0, output

    # Same offsets, stride and default byte order as BufferedFramebufferTest.
    assert File.read!(path) ==
             padding.(13) <>
               <<0xF800::big-16, 0x001F::big-16, 0::big-16>> <>
               padding.(5) <> <<0::big-16, 0::big-16, 0xF800::big-16>> <> padding.(14)
  end
end
