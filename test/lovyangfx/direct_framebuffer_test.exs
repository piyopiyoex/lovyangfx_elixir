defmodule LovyanGFX.DirectFramebufferTest do
  use ExUnit.Case, async: false

  @moduletag :native
  @moduletag tmp_dir: true
  @width 320
  @height 241
  @stride 1304
  @size @stride * 244
  @offset @stride + 8
  @sentinel <<0xA5, 0xA5, 0xA5, 0xA5>>

  # Initialization can draw black pixels through Panel_fb's own drawing path.
  # Seed the mapped regular file after initialization, without truncating it,
  # so the tests measure only writes performed by the operation under test.
  @seed_framebuffer """
  :ok = LovyanGFX.start(width: 320, height: 241, framebuffer: path)
  {:ok, fd} = :file.open(path, [:read, :write, :raw, :binary])
  :ok = :file.pwrite(fd, 0, :binary.copy(<<0xA5>>, 1304 * 244))
  :ok = :file.close(fd)
  """

  # Run the actual NIF in a separate VM (native display initialization is global).
  @render_sprite """
  [path] = System.argv()
  #{@seed_framebuffer}
  :ok = LovyanGFX.render([
    {:create_sprite, :palette, 3, 2, 16}, {:target, :palette},
    {:draw_pixel, 0, 0, :red}, {:draw_pixel, 1, 0, :green}, {:draw_pixel, 2, 0, :blue},
    {:draw_pixel, 0, 1, :black}, {:draw_pixel, 1, 1, :white}, {:draw_pixel, 2, 1, :yellow},
    {:target, :screen}, {:push_sprite, :palette, 4, 5},
    {:push_sprite, :palette, -1, -1}, {:push_sprite, :palette, 319, 240},
    {:push_sprite, :palette, -10, 0}, {:delete_sprite, :palette}
  ])
  """

  @render_rgb565 """
  [path, swap] = System.argv()
  :ok = LovyanGFX.init(width: 320, height: 241, framebuffer: path, swap_bytes: swap == "true")
  {:ok, fd} = :file.open(path, [:read, :write, :raw, :binary])
  :ok = :file.pwrite(fd, 0, :binary.copy(<<0xA5>>, 1304 * 244))
  :ok = :file.close(fd)

  pixels = LovyanGFX.Color.pixels_le([0xF800, 0x07E0, 0x001F, 0, 0xFFFF, 0xFFE0])
  :ok = LovyanGFX.render([
    {:push_rgb565, 4, 5, 3, 2, pixels},
    {:push_rgb565, -1, -1, 3, 2, pixels},
    {:push_rgb565, 319, 240, 3, 2, pixels},
    {:push_rgb565, -10, 0, 3, 2, pixels}
  ])
  """

  @render_moving_icons """
  [path, first, second] = System.argv()
  alias LovyanGFX.Examples.MovingIcons
  #{@seed_framebuffer}
  :ok = MovingIcons.start(width: 320, height: 241, framebuffer: path)
  # Wait for a complete frame, not merely a successful thread creation.
  deadline = System.monotonic_time(:millisecond) + 10_000
  wait = fn wait ->
    frame = File.read!(path)
    # The last visible pixel is written after the final (partial) band.
    offset = 241 * 1304 + (2 + 319) * 4 + 3
    cond do
      :binary.at(frame, offset) == 255 -> frame
      System.monotonic_time(:millisecond) >= deadline -> raise "animation did not render"
      true ->
        Process.sleep(25)
        wait.(wait)
    end
  end
  File.write!(first, wait.(wait))
  Process.sleep(150)
  :ok = MovingIcons.stop()
  File.write!(second, File.read!(path))
  """

  setup %{tmp_dir: dir} do
    shim = Path.join(dir, "framebuffer_ioctl.so")
    source = Path.expand("../support/framebuffer_ioctl.c", __DIR__)
    {output, status} = System.cmd("cc", ["-shared", "-fPIC", source, "-ldl", "-o", shim])
    assert status == 0, output

    path = Path.join(dir, "framebuffer")
    File.write!(path, :binary.copy(<<0>>, @size))
    %{shim: shim, path: path}
  end

  test "opaque RGB565 sprite preserves BGRA colors, clipping, offsets and stride", ctx do
    run_native(ctx, @render_sprite, [ctx.path])
    assert_palette_frame(File.read!(ctx.path))
  end

  test "LE RGB565 image preserves BGRA colors, clipping, offsets and stride", ctx do
    for swap <- [false, true] do
      run_native(ctx, @render_rgb565, [ctx.path, to_string(swap)])
      assert_palette_frame(File.read!(ctx.path))
    end
  end

  defp assert_palette_frame(frame) do
    pixels = %{
      {4, 5} => <<0, 0, 255, 255>>,
      {5, 5} => <<0, 255, 0, 255>>,
      {6, 5} => <<255, 0, 0, 255>>,
      {4, 6} => <<0, 0, 0, 255>>,
      {5, 6} => <<255, 255, 255, 255>>,
      {6, 6} => <<0, 255, 255, 255>>,
      {0, 0} => <<255, 255, 255, 255>>,
      {1, 0} => <<0, 255, 255, 255>>,
      {319, 240} => <<0, 0, 255, 255>>
    }

    expected =
      for offset <- 0..(@size - 1)//4, into: <<>> do
        x = div(rem(offset, @stride), 4) - 2
        y = div(offset, @stride) - 1

        if x >= 0 and x < @width and y >= 0 and y < @height do
          Map.get(pixels, {x, y}, @sentinel)
        else
          @sentinel
        end
      end

    assert frame == expected
  end

  test "MovingIcons renders changing frames with black background and colored icons", ctx do
    first = Path.join(ctx.tmp_dir, "first")
    second = Path.join(ctx.tmp_dir, "second")
    run_native(ctx, @render_moving_icons, [ctx.path, first, second])
    frame = File.read!(second)
    assert frame != File.read!(first)

    pixels = for <<b, g, r, a <- visible_pixels(frame)>>, do: {r, g, b, a}
    assert Enum.all?(pixels, fn {_, _, _, a} -> a == 255 end)
    assert Enum.count(pixels, &(&1 == {0, 0, 0, 255})) > 100
    assert Enum.any?(pixels, fn {r, g, b, _} -> r > 160 and g < 100 and b < 100 end)
    assert Enum.any?(pixels, fn {r, g, b, _} -> r > 160 and g > 120 and b < 100 end)
    assert Enum.any?(pixels, fn {r, g, b, _} -> b > 160 and r < 130 and g < 200 end)
    assert_padding_untouched(frame)

    if dir = System.get_env("LOVYANGFX_TEST_CAPTURE_DIR") do
      File.mkdir_p!(dir)
      rgb = for {r, g, b, _} <- pixels, into: <<>>, do: <<r, g, b>>
      File.write!(Path.join(dir, "movingicons.ppm"), ["P6\n320 241\n255\n", rgb])
    end
  end

  defp visible_pixels(frame) do
    for y <- 0..(@height - 1), into: <<>> do
      binary_part(frame, @offset + y * @stride, @width * 4)
    end
  end

  defp assert_padding_untouched(frame) do
    for y <- 0..243 do
      row = binary_part(frame, y * @stride, @stride)

      if y in 1..@height do
        assert binary_part(row, 0, 8) == :binary.copy(@sentinel, 2)
        assert binary_part(row, 8 + @width * 4, 16) == :binary.copy(@sentinel, 4)
      else
        assert row == :binary.copy(@sentinel, div(@stride, 4))
      end
    end
  end

  defp run_native(ctx, code, args) do
    ebin = LovyanGFX |> :code.which() |> List.to_string() |> Path.dirname()

    {output, status} =
      System.cmd("elixir", ["-pa", ebin, "-e", code, "--" | args],
        env: [
          {"LD_PRELOAD", ctx.shim},
          {"LOVYANGFX_TEST_FRAMEBUFFER", ctx.path},
          {"LOVYANGFX_TEST_FRAMEBUFFER_LAYOUT", "32"}
        ],
        stderr_to_stdout: true
      )

    assert status == 0, output
  end
end
