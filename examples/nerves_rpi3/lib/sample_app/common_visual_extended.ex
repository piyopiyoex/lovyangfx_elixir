# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.CommonVisualExtended do
  @moduledoc """
  回転・色深度・変形を確認するための描画命令列です。専用画面と未使用 ID 1、2 を使用します。
  """

  @depths [1, 2, 4, 8, 16, 24]
  @pages for(r <- 0..7, do: {:rotation, r}) ++
           for(d <- @depths, do: {:depth, d}) ++ [:transform]
  @pixels for _row <- 1..16,
              color <- [0xF800, 0x07E0, 0x001F],
              _col <- 1..16,
              into: <<>>,
              do: <<color::little-16>>

  def pages, do: @pages
  def rotation({:rotation, r}) when r in 0..7, do: r
  def rotation({:depth, d}) when d in @depths, do: 0
  def rotation(:transform), do: 0

  def commands(page, w, h)
      when page in @pages and is_integer(w) and w in 320..32767 and
             is_integer(h) and h in 240..32767 do
    {:ok, page_commands(page, w, h)}
  end

  def commands(page, w, h) when page in @pages,
    do: {:error, {:unsupported_display_size, {w, h}}}

  def commands(page, _w, _h), do: {:error, {:unknown_visual_page, page}}

  defp header(title) do
    [
      {:fill_screen, :black},
      {:set_font, :ascii},
      {:set_text_datum, :top_left},
      {:set_text_color, :white},
      {:set_text_size, 2},
      {:draw_string, title, 24, 24},
      {:set_text_size, 1}
    ]
  end

  defp page_commands({:rotation, r}, w, h) do
    x = div(w - 48, 2)

    header("R#{r} #{w}x#{h}") ++
      [
        {:draw_rect, 0, 0, w, h, :white},
        {:fill_rect, 0, 0, 16, 16, :red},
        {:fill_rect, w - 16, 0, 16, 16, :green},
        {:fill_rect, 0, h - 16, 16, 16, :blue},
        {:fill_rect, w - 16, h - 16, 16, 16, :yellow},
        {:draw_string, "TL RED", 24, 5},
        {:draw_string, "TR GREEN", w - 76, 5},
        {:draw_string, "BL BLUE", 24, h - 13},
        {:draw_string, "BR YELLOW", w - 80, h - 13},
        {:draw_line, div(w, 2), 58, div(w, 2), 90, :white},
        {:draw_line, div(w, 2), 58, div(w, 2) - 8, 68, :white},
        {:draw_line, div(w, 2), 58, div(w, 2) + 8, 68, :white},
        {:draw_string, "RECT / RAW / SPRITE", 24, 98},
        {:fill_rect, x, 112, 16, 16, :red},
        {:fill_rect, x + 16, 112, 16, 16, :green},
        {:fill_rect, x + 32, 112, 16, 16, :blue},
        {:push_rgb565, x, 136, 48, 16, @pixels},
        {:create_sprite, 1, 48, 16, 16},
        {:target, 1},
        {:push_rgb565, 0, 0, 48, 16, @pixels},
        {:target, :screen},
        {:push_sprite, 1, x, 160},
        {:delete_sprite, 1},
        {:push_rgb565, -16, 190, 48, 16, @pixels},
        {:push_rgb565, w - 32, 190, 48, 16, @pixels},
        {:draw_string, "GB", 4, 210},
        {:draw_string, "RG", w - 24, 210}
      ]
  end

  defp page_commands({:depth, d}, _w, _h) do
    colors =
      if d in [16, 24],
        do: [{:red, 0}, {:green, 12}, {:blue, 24}, {:white, 36}],
        else: [{:black, 0}, {:white, 12}, {:white, 24}, {:black, 36}]

    stripes = for {color, x} <- colors, do: {:fill_rect, x, 0, 12, 24, color}

    header("D#{d} SPRITE") ++
      [
        {:draw_string, "DIRECT / COMPOSE / RECREATE", 24, 54},
        {:fill_rect, 24, 76, 264, 100, :blue},
        {:create_sprite, 1, 48, 24, d},
        {:target, 1}
      ] ++
      stripes ++
      [
        {:target, :screen},
        {:push_sprite, 1, 40, 92},
        {:create_sprite, 2, 48, 24, 16},
        {:target, 2},
        {:fill_screen, :blue},
        {:push_sprite, 1, 0, 0},
        {:target, :screen},
        {:push_sprite, 2, 120, 92},
        {:delete_sprite, 2},
        {:delete_sprite, 1},
        {:create_sprite, 1, 48, 24, d},
        {:target, 1},
        {:fill_screen, :white},
        {:fill_rect, 0, 0, 24, 24, :black},
        {:target, :screen},
        {:push_sprite, 1, 200, 92},
        {:delete_sprite, 1},
        {:draw_string, "DIRECT", 40, 128},
        {:draw_string, "COMPOSE", 120, 128},
        {:draw_string, "RECREATE", 200, 128}
      ]
  end

  defp page_commands(:transform, _w, _h) do
    header("T TRANSPARENCY") ++
      [
        {:fill_rect, 24, 60, 264, 160, :blue},
        {:create_sprite, 1, 40, 24, 16},
        {:target, 1},
        {:fill_screen, :black},
        {:fill_rect, 0, 0, 12, 24, :red},
        {:fill_rect, 28, 0, 12, 24, :green},
        {:set_pivot, 20, 12},
        {:target, :screen},
        {:push_sprite, 1, 40, 78, :black},
        {:push_sprite, 1, 176, 78, :red},
        {:draw_string, "BLACK KEY", 32, 108},
        {:draw_string, "RED KEY", 168, 108},
        {:push_rotate_zoom, 1, 80, 166, 45, 1.5, 0.75, :black},
        {:push_rotate_zoom, 1, 224, 166, -45, 0.75, 1.5, :red},
        {:draw_string, "+45 1.5/.75", 32, 204},
        {:draw_string, "-45 .75/1.5", 168, 204},
        {:delete_sprite, 1}
      ]
  end
end
