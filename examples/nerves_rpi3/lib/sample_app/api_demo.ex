# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.ApiDemo do
  @moduledoc """
  LovyanGFX の描画 API を確認する静止画デモです。

  初期化済みの専用デモ画面で、未使用のスプライト ID 1、2 を使用します。
  """

  @width 200
  @height 144
  # 60 x 12 の赤・緑・青。実行時の画像生成やバイト順設定に依存しない。
  @pixels for _row <- 1..12,
              color <- [0xF800, 0x07E0, 0x001F],
              _col <- 1..20,
              into: <<>>,
              do: <<color::little-16>>

  @doc "画面中央に描画 API のデモを配置します。"
  def commands(width, height)
      when is_integer(width) and width in @width..32767 and is_integer(height) and
             height in @height..32767 do
    x = div(width - @width, 2)
    y = div(height - @height, 2)

    {:ok,
     [
       {:fill_screen, :black},
       {:draw_rect, x, y, @width, @height, :white},
       {:set_font, :ascii},
       {:set_text_color, :white},
       {:set_text_size, 2},
       {:set_text_datum, :top_center},
       {:draw_string, "API DEMO", x + 100, y + 8},
       {:fill_rect, x + 16, y + 32, 48, 18, :red},
       {:fill_rect, x + 76, y + 32, 48, 18, :green},
       {:fill_rect, x + 136, y + 32, 48, 18, :blue},
       {:set_text_size, 1},
       {:set_text_datum, :top_left},
       {:draw_string, "RGB565", x + 16, y + 57},
       {:push_rgb565, x + 70, y + 56, 60, 12, @pixels},
       {:create_sprite, 1, 32, 24},
       {:target, 1},
       {:fill_screen, :red},
       {:fill_circle, 16, 12, 8, :green},
       {:set_pivot, 16, 12},
       {:create_sprite, 2, 48, 32},
       {:target, 2},
       {:fill_screen, :blue},
       {:push_sprite, 1, 8, 4, :red},
       {:target, :screen},
       {:push_sprite, 2, x + 26, y + 84},
       {:push_rotate_zoom, 1, x + 150, y + 100, 90, 1.5, 1.5},
       {:delete_sprite, 1},
       {:delete_sprite, 2},
       {:set_font, :ascii},
       {:set_text_size, 1},
       {:set_text_color, :white},
       {:set_text_datum, :top_center},
       {:draw_string, "KEY", x + 50, y + 128},
       {:draw_string, "ROTATE", x + 150, y + 128}
     ]}
  end

  def commands(width, height), do: {:error, {:unsupported_display_size, {width, height}}}
end
