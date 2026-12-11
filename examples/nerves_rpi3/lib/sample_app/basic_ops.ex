# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.BasicOps do
  @moduledoc "Direct drawing and an animated RGB565 sprite on one 800 x 480 screen."

  @sprite :quickstart_basic_ops
  @interval 150
  @button {548, 424, 228, 40}
  @sprite_area {24, 340, 752, 76}
  @colors [:red, :green, :blue, :cyan, :magenta, :yellow, :white, :black]

  def interval, do: @interval
  def button, do: @button

  def button_hit?(x, y) do
    {left, top, width, height} = @button
    x >= left and x < left + width and y >= top and y < top + height
  end

  def create do
    {_, _, width, height} = @sprite_area
    LovyanGFX.render([{:create_sprite, @sprite, width, height, 16}])
  end

  def delete, do: LovyanGFX.render([{:target, :screen}, {:delete_sprite, @sprite}])
  def draw_static, do: LovyanGFX.render(static_commands())
  def draw(frame), do: LovyanGFX.render(commands(frame))

  @doc "Static direct drawing: color, geometry, text, orientation and navigation."
  def static_commands do
    {bx, by, bw, bh} = @button

    [
      {:target, :screen},
      {:fill_screen, :black},
      {:set_text_size, 1},
      {:set_text_datum, :top_left},
      {:set_text_padding, 0},
      {:draw_rect, 0, 0, 800, 480, :white},
      {:fill_rect, 0, 0, 12, 12, :red},
      {:fill_rect, 788, 0, 12, 12, :green},
      {:fill_rect, 0, 468, 12, 12, :blue},
      {:fill_rect, 788, 468, 12, 12, :yellow},
      {:set_text_color, :cyan},
      {:draw_string, "LovyanGFX BasicOps", 24, 16, :font4},
      {:set_text_color, :light_gray},
      {:draw_string, "Nerves / Elixir - public drawing API", 24, 48, :font2},
      {:set_text_datum, :top_right},
      {:draw_string, "800 x 480", 776, 20, :font2},
      {:set_text_datum, :top_left},
      {:draw_rect, 24, 76, 752, 94, :dark_gray},
      {:draw_string, "DIRECT RGB565", 36, 82, :font2}
    ] ++
      palette(36, 104, 91, 86, 40) ++
      [
        {:draw_rect, 24, 180, 368, 148, :dark_gray},
        {:draw_rect, 404, 180, 372, 148, :dark_gray},
        {:set_text_color, :light_gray},
        {:draw_string, "GEOMETRY", 36, 186, :font2},
        {:draw_string, "TEXT / FONTS", 416, 186, :font2},
        {:draw_rect, 40, 215, 48, 40, :yellow},
        {:fill_rect, 102, 215, 48, 40, :green},
        {:draw_round_rect, 164, 215, 48, 40, 9, :orange},
        {:fill_round_rect, 226, 215, 48, 40, 9, :purple},
        {:draw_circle, 303, 235, 18, :white},
        {:fill_circle, 355, 235, 18, :magenta},
        {:draw_triangle, 40, 310, 64, 270, 88, 310, :cyan},
        {:fill_triangle, 102, 310, 126, 270, 150, 310, :darkgreen},
        {:draw_line, 164, 270, 226, 310, :orange},
        {:draw_line, 164, 310, 226, 270, :orange},
        {:draw_fast_hline, 240, 280, 40, :white},
        {:draw_fast_vline, 260, 270, 40, :white}
      ] ++
      Enum.map(0..8, fn i -> {:draw_pixel, 290 + i * 9, 286 + rem(i, 2) * 8, :white} end) ++
      [
        {:set_text_color, :white},
        {:draw_string, "Hello, Nerves!", 416, 212, :font4},
        {:set_text_color, :cyan},
        {:draw_string, "こんにちは、世界！", 416, 248, :japan_gothic_24},
        {:set_text_color, :light_gray},
        {:draw_string, "Small text", 416, 282, :font2},
        {:set_text_size, 2},
        {:draw_string, "2x", 530, 282, :font0},
        {:set_text_size, 1},
        {:set_text_datum, :top_right},
        {:set_text_color, :yellow},
        {:draw_string, "Right aligned", 764, 302, :font2},
        {:set_text_datum, :top_left},
        {:set_text_color, :light_gray},
        {:draw_string, "LovyanGFX 1.3.1", 24, 428, :font2},
        {:draw_string, "Tap anywhere in MovingIcons to return", 24, 448, :font2},
        {:fill_round_rect, bx, by, bw, bh, 6, :darkgreen},
        {:draw_round_rect, bx, by, bw, bh, 6, :cyan},
        {:set_text_color, :white},
        {:set_text_datum, :middle_center},
        {:draw_string, "MovingIcons >", bx + div(bw, 2), by + div(bh, 2), :font4},
        {:set_text_datum, :top_left}
      ]
  end

  @doc "Build the changing sprite band; the direct-drawing panels stay untouched."
  def commands(frame) when is_integer(frame) and frame >= 0 do
    {x, y, width, height} = @sprite_area
    progress = 1 + rem(frame * 9, 333)
    dot_x = 414 + rem(frame * 9, 321)

    [
      {:target, @sprite},
      {:fill_screen, :black},
      {:set_text_size, 1},
      {:set_text_datum, :top_left},
      {:set_text_padding, 0},
      {:draw_rect, 0, 0, width, height, :dark_gray},
      {:set_text_color, :light_gray},
      {:draw_string, "SPRITE RGB565", 12, 4, :font2},
      {:draw_string, "Frame #{rem(frame, 100_000)}", 630, 4, :font2}
    ] ++
      palette(12, 24, 91, 86, 15) ++
      [
        {:draw_round_rect, 12, 47, 344, 20, 4, :white},
        {:fill_rect, 16, 51, progress, 12, :cyan},
        {:draw_line, 404, 57, 740, 57, :dark_gray},
        {:fill_circle, dot_x, 57, 8, :yellow},
        {:target, :screen},
        {:push_sprite, @sprite, x, y}
      ]
  end

  defp palette(x, y, step, width, height) do
    @colors
    |> Enum.with_index()
    |> Enum.flat_map(fn {color, index} ->
      left = x + index * step

      [
        {:fill_rect, left, y, width, height, color},
        {:draw_rect, left, y, width, height, :dark_gray}
      ]
    end)
  end
end
