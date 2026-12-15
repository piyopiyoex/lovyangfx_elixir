# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.DirectFramebufferTest do
  use ExUnit.Case, async: false

  @moduletag :native
  @moduletag tmp_dir: true
  @width 320
  @height 241
  @stride 1304
  @size @stride * 244
  @offset @stride + 8
  @rgb565_stride 648
  @rgb565_offset 0
  @sentinel <<0xA5, 0xA5, 0xA5, 0xA5>>

  # Initialization can draw black pixels through Panel_fb's own drawing path.
  # Seed the mapped regular file after initialization, without truncating it,
  # so the tests measure only writes performed by the operation under test.
  @seed_framebuffer """
  :ok = LovyanGFX.init(width: 320, height: 241, framebuffer: path)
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

  @render_low_depth_palette """
  [path, depth] = System.argv()
  #{@seed_framebuffer}
  depth = String.to_integer(depth)

  # Seed a blue visible-area background directly in the fixture file. Avoid
  # Panel_fb.fillScreen here: upstream fill writes ignore fb x/y offsets.
  {:ok, fd} = :file.open(path, [:read, :write, :raw, :binary])
  blue_row = :binary.copy(<<255, 0, 0, 255>>, 140)
  for y <- 0..39 do
    :ok = :file.pwrite(fd, #{@offset} + y * #{@stride}, blue_row)
  end
  :ok = :file.close(fd)

  :ok = LovyanGFX.render([
    {:create_sprite, :palette, 48, 24, depth},
    {:target, :palette},
    {:fill_screen, :black},
    {:fill_rect, 12, 0, 24, 24, :white},
    {:target, :screen},
    {:push_sprite, :palette, 4, 5},
    {:create_sprite, :composed, 48, 24, 16},
    {:target, :composed},
    {:fill_screen, :blue},
    {:push_sprite, :palette, 0, 0},
    {:target, :screen},
    {:push_sprite, :composed, 60, 5},
    {:delete_sprite, :composed},
    {:delete_sprite, :palette}
  ])
  """

  @render_rgb565 """
  [path, swap, rotation] = System.argv()
  :ok = LovyanGFX.init(width: 320, height: 241, framebuffer: path, swap_bytes: swap == "true")
  {:ok, fd} = :file.open(path, [:read, :write, :raw, :binary])
  :ok = :file.pwrite(fd, 0, :binary.copy(<<0xA5>>, 1304 * 244))
  :ok = :file.close(fd)

  :ok = LovyanGFX.set_rotation(String.to_integer(rotation))
  w = LovyanGFX.width()
  h = LovyanGFX.height()
  pixels = LovyanGFX.Color.pixels_le([0xF800, 0x07E0, 0x001F, 0, 0xFFFF, 0xFFE0])
  :ok = LovyanGFX.render([
    {:push_rgb565, 4, 5, 3, 2, pixels},
    {:push_rgb565, -1, -1, 3, 2, pixels},
    {:push_rgb565, w - 1, h - 1, 3, 2, pixels},
    {:push_rgb565, -10, 0, 3, 2, pixels}
  ])
  """

  @render_affine """
  [path, mode] = System.argv()
  :ok = LovyanGFX.init(width: 320, height: 241, framebuffer: path)
  {:ok, fd} = :file.open(path, [:read, :write, :raw, :binary])
  :ok = :file.pwrite(fd, 0, :binary.copy(<<0xA5>>, 1304 * 244))
  :ok = :file.close(fd)
  :ok = LovyanGFX.render([
    {:create_sprite, 1, 20, 10, 16}, {:target, 1},
    {:fill_rect, 0, 0, 10, 10, :red},
    {:fill_rect, 10, 0, 10, 10, :green}, {:set_pivot, 10, 5},
    {:create_sprite, 2, 320, 241, 16}, {:target, 2},
    {:fill_screen, :blue}, {:target, :screen}, {:push_sprite, 2, 0, 0}
  ])
  target = if mode == "sprite", do: 2, else: :screen
  :ok = LovyanGFX.render([
    {:target, target},
    {:push_rotate_zoom, 1, 60, 60, 0, 2.0, 2.0},
    {:push_rotate_zoom, 1, 150, 60, 90, 2.0, 2.0},
    {:push_rotate_zoom, 1, 220, 60, 90, 2.0, 2.0, :red},
    {:push_rotate_zoom, 1, 1, 1, 0, 2.0, 2.0},
    {:push_sprite, 1, 4, 120, :red}
  ])
  if mode == "sprite" do
    :ok = LovyanGFX.render([{:target, :screen}, {:push_sprite, 2, 0, 0}])
  end
  :ok = LovyanGFX.close()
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

  @render_moving_icons_rgb565 """
  [path, first, second] = System.argv()
  alias LovyanGFX.Examples.MovingIcons
  :ok = LovyanGFX.init(width: 320, height: 241, framebuffer: path)
  {:ok, fd} = :file.open(path, [:read, :write, :raw, :binary])
  :ok = :file.pwrite(fd, 0, :binary.copy(<<0xA5>>, #{@rgb565_stride} * 244))
  :ok = :file.close(fd)
  :ok = MovingIcons.start(width: 320, height: 241, framebuffer: path)
  visible = fn frame ->
    for y <- 0..240, into: <<>> do
      binary_part(frame, #{@rgb565_offset} + y * #{@rgb565_stride}, 320 * 2)
    end
  end
  seed = :binary.copy(<<0xA5>>, 320 * 241 * 2)
  deadline = System.monotonic_time(:millisecond) + 10_000
  wait = fn wait ->
    frame = File.read!(path)
    cond do
      visible.(frame) != seed -> frame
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

  test "1/2/4/8-bit palette sprites render to and compose into a direct BGRA32 framebuffer",
       ctx do
    for depth <- [1, 2, 4, 8] do
      run_native(ctx, @render_low_depth_palette, [ctx.path, to_string(depth)])
      frame = File.read!(ctx.path)
      pixel = fn x, y -> binary_part(frame, @offset + y * @stride + x * 4, 4) end

      assert pixel.(4, 5) == <<0, 0, 0, 255>>
      assert pixel.(16, 5) == <<255, 255, 255, 255>>
      assert pixel.(40, 5) == <<0, 0, 0, 255>>
      assert pixel.(52, 5) == <<255, 0, 0, 255>>
      assert pixel.(60, 5) == <<0, 0, 0, 255>>
      assert pixel.(72, 5) == <<255, 255, 255, 255>>
      assert pixel.(96, 5) == <<0, 0, 0, 255>>
      assert pixel.(108, 5) == <<255, 0, 0, 255>>
      assert_padding_untouched(frame)
    end
  end

  test "LE RGB565 image preserves BGRA colors, clipping, offsets and stride", ctx do
    for swap <- [false, true] do
      run_native(ctx, @render_rgb565, [ctx.path, to_string(swap), "0"])
      assert_palette_frame(File.read!(ctx.path))
    end
  end

  test "LE RGB565 images preserve BGRA colors and clipping at every nonzero rotation", ctx do
    for rotation <- 1..7 do
      run_native(ctx, @render_rgb565, [ctx.path, "false", to_string(rotation)])
      assert_palette_frame(File.read!(ctx.path), rotation)
    end
  end

  test "affine and keyed sprite transfers preserve BGRA colors and untouched pixels", ctx do
    run_native(ctx, @render_affine, [ctx.path, "sprite"])
    reference = File.read!(ctx.path)
    run_native(ctx, @render_affine, [ctx.path, "screen"])
    frame = File.read!(ctx.path)

    assert frame == reference
    pixel = fn x, y -> binary_part(frame, @offset + y * @stride + x * 4, 4) end
    assert pixel.(50, 60) == <<0, 0, 255, 255>>
    assert pixel.(70, 60) == <<0, 255, 0, 255>>
    assert pixel.(150, 50) == <<0, 0, 255, 255>>
    assert pixel.(150, 70) == <<0, 255, 0, 255>>
    assert pixel.(220, 50) == <<255, 0, 0, 255>>
    assert pixel.(220, 70) == <<0, 255, 0, 255>>
    assert pixel.(8, 125) == <<255, 0, 0, 255>>
    assert pixel.(18, 125) == <<0, 255, 0, 255>>
    assert_padding_untouched(frame)
  end

  defp assert_palette_frame(frame, rotation \\ 0) do
    {w, h} = if rem(rotation, 2) == 0, do: {@width, @height}, else: {@height, @width}

    pixels = %{
      {4, 5} => <<0, 0, 255, 255>>,
      {5, 5} => <<0, 255, 0, 255>>,
      {6, 5} => <<255, 0, 0, 255>>,
      {4, 6} => <<0, 0, 0, 255>>,
      {5, 6} => <<255, 255, 255, 255>>,
      {6, 6} => <<0, 255, 255, 255>>,
      {0, 0} => <<255, 255, 255, 255>>,
      {1, 0} => <<0, 255, 255, 255>>,
      {w - 1, h - 1} => <<0, 0, 255, 255>>
    }

    pixels =
      Map.new(pixels, fn {{x, y}, color} ->
        point =
          case rotation do
            0 -> {x, y}
            1 -> {@width - 1 - y, x}
            2 -> {@width - 1 - x, @height - 1 - y}
            3 -> {y, @height - 1 - x}
            4 -> {x, @height - 1 - y}
            5 -> {y, x}
            6 -> {@width - 1 - x, y}
            7 -> {@width - 1 - y, @height - 1 - x}
          end

        {point, color}
      end)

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

  test "MovingIcons writes RGB565 colors directly to a 16-bit framebuffer", ctx do
    first = Path.join(ctx.tmp_dir, "rgb565-first")
    second = Path.join(ctx.tmp_dir, "rgb565-second")
    run_native(ctx, @render_moving_icons_rgb565, [ctx.path, first, second], "16rgb565")
    frame = File.read!(second)
    assert frame != File.read!(first)

    pixels =
      for <<pixel::little-unsigned-integer-size(16) <- visible_rgb565_pixels(frame)>> do
        {div(pixel, 2048), rem(div(pixel, 32), 64), rem(pixel, 32)}
      end

    assert Enum.count(pixels, &(&1 == {0, 0, 0})) > 100
    red = Enum.count(pixels, fn {r, g, b} -> r >= 24 and g <= 12 and b <= 6 end)
    yellow = Enum.count(pixels, fn {r, g, b} -> r >= 24 and g >= 40 and b <= 6 end)
    blue = Enum.count(pixels, fn {r, g, b} -> b >= 22 and r < 16 and g < 44 end)
    total = length(pixels)

    assert red * 100 > total * 2.5
    assert yellow * 100 > total * 3.2
    assert blue * 100 > total * 8
    assert_rgb565_padding_untouched(frame)
  end

  defp visible_pixels(frame) do
    for y <- 0..(@height - 1), into: <<>> do
      binary_part(frame, @offset + y * @stride, @width * 4)
    end
  end

  defp visible_rgb565_pixels(frame) do
    for y <- 0..(@height - 1), into: <<>> do
      binary_part(frame, @rgb565_offset + y * @rgb565_stride, @width * 2)
    end
  end

  defp assert_rgb565_padding_untouched(frame) do
    for y <- 0..243 do
      row = binary_part(frame, y * @rgb565_stride, @rgb565_stride)

      if y in 0..(@height - 1) do
        assert binary_part(row, @width * 2, @rgb565_stride - @width * 2) ==
                 :binary.copy(<<0xA5>>, @rgb565_stride - @width * 2)
      else
        assert row == :binary.copy(<<0xA5>>, @rgb565_stride)
      end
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

  defp run_native(ctx, code, args, framebuffer_layout \\ "32") do
    ebin = LovyanGFX |> :code.which() |> List.to_string() |> Path.dirname()

    {output, status} =
      System.cmd("elixir", ["-pa", ebin, "-e", code, "--" | args],
        env: [
          {"LD_PRELOAD", ctx.shim},
          {"LOVYANGFX_TEST_FRAMEBUFFER", ctx.path},
          {"LOVYANGFX_TEST_FRAMEBUFFER_LAYOUT", framebuffer_layout}
        ],
        stderr_to_stdout: true
      )

    assert status == 0, output
  end
end
