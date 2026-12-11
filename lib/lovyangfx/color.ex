# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Color do
  @moduledoc """
  RGB565 色の正規化と変換を行います。

  裸の整数は RGB565 として扱います。transparent は色キーであり、
  アルファ透過を表すものではありません。
  """

  import Bitwise

  @named_colors %{
    black: 0x0000,
    navy: 0x000F,
    dark_green: 0x03E0,
    dark_cyan: 0x03EF,
    maroon: 0x7800,
    purple: 0x780F,
    olive: 0x7BE0,
    light_grey: 0xD69A,
    light_gray: 0xD69A,
    dark_grey: 0x7BEF,
    dark_gray: 0x7BEF,
    blue: 0x001F,
    green: 0x07E0,
    cyan: 0x07FF,
    red: 0xF800,
    magenta: 0xF81F,
    yellow: 0xFFE0,
    white: 0xFFFF,
    orange: 0xFDA0,
    green_yellow: 0xB7E0,
    pink: 0xFE19,
    brown: 0x9A60,
    gold: 0xFEA0,
    silver: 0xC618,
    sky_blue: 0x867D,
    violet: 0x915C,
    grey: 0x8410,
    gray: 0x8410,
    transparent: 0x0120
  }

  @legacy_names %{
    tft_black: :black,
    tft_white: :white,
    tft_red: :red,
    tft_green: :green,
    tft_blue: :blue,
    tft_yellow: :yellow,
    tft_cyan: :cyan,
    tft_magenta: :magenta,
    tft_orange: :orange,
    tft_purple: :purple,
    tft_navy: :navy,
    darkgreen: :dark_green,
    tft_darkgreen: :dark_green
  }

  defguardp channel(value) when is_integer(value) and value in 0..255
  defguardp rgb565_value(value) when is_integer(value) and value in 0..0xFFFF
  defguardp rgb888_value(value) when is_integer(value) and value in 0..0xFFFFFF

  @doc "名前付き色に対応する RGB565 値を返します。"
  def named_rgb565(name) when is_atom(name) do
    case Map.fetch(@named_colors, Map.get(@legacy_names, name, name)) do
      {:ok, color} -> {:ok, color}
      :error -> {:error, {:unknown_color_name, name}}
    end
  end

  def named_rgb565(name), do: {:error, {:unknown_color_name, name}}

  @doc "表示色を RGB565 へ正規化します。"
  def normalize(name) when is_atom(name) do
    case named_rgb565(name) do
      {:ok, color} -> {:ok, color}
      {:error, _} -> {:error, {:invalid_color, name}}
    end
  end

  def normalize(color) when rgb565_value(color), do: {:ok, color}
  def normalize({:rgb565, color}) when rgb565_value(color), do: {:ok, color}

  def normalize({:rgb888, color}) when rgb888_value(color),
    do: {:ok, color24to16(color)}

  def normalize({format, r, g, b})
      when format in [:rgb, :rgb565, :rgb888] and channel(r) and channel(g) and channel(b),
      do: {:ok, color565(r, g, b)}

  def normalize(color), do: {:error, {:invalid_color, color}}

  @doc "RGB 各成分を RGB565 へ変換します。"
  def color565(r, g, b) when channel(r) and channel(g) and channel(b) do
    (r &&& 0xF8) <<< 8 ||| (g &&& 0xFC) <<< 3 ||| b >>> 3
  end

  @doc "RGB 各成分を RGB888 へ変換します。"
  def color888(r, g, b) when channel(r) and channel(g) and channel(b) do
    r <<< 16 ||| g <<< 8 ||| b
  end

  @doc false
  @deprecated "Use color565/3 instead"
  def rgb565(r, g, b), do: color565(r, g, b)

  @doc "RGB565 を RGB888 へ変換します。"
  def color16to24(color) when rgb565_value(color) do
    r5 = color >>> 11 &&& 0x1F
    g6 = color >>> 5 &&& 0x3F
    b5 = color &&& 0x1F

    color888(r5 <<< 3 ||| r5 >>> 2, g6 <<< 2 ||| g6 >>> 4, b5 <<< 3 ||| b5 >>> 2)
  end

  @doc "RGB888 を RGB565 へ変換します。"
  def color24to16(color) when rgb888_value(color) do
    color565(color >>> 16 &&& 0xFF, color >>> 8 &&& 0xFF, color &&& 0xFF)
  end

  @doc "RGB565 値のバイト順を入れ替えます。"
  def swap565(color) when rgb565_value(color) do
    (color &&& 0xFF) <<< 8 ||| color >>> 8
  end

  def swap565(r, g, b) when channel(r) and channel(g) and channel(b),
    do: swap565(color565(r, g, b))

  @doc "RGB565 値をリトルエンディアン16ビット語へ符号化します。"
  def rgb565_le(color) when rgb565_value(color), do: <<color::16-little>>

  @doc "RGB565 値の一覧をリトルエンディアンのバイナリーへ符号化します。"
  def pixels_le(colors) when is_list(colors) do
    colors |> Enum.map(&rgb565_le/1) |> IO.iodata_to_binary()
  end

  def black, do: Map.fetch!(@named_colors, :black)
  def navy, do: Map.fetch!(@named_colors, :navy)
  def dark_green, do: Map.fetch!(@named_colors, :dark_green)
  def dark_cyan, do: Map.fetch!(@named_colors, :dark_cyan)
  def maroon, do: Map.fetch!(@named_colors, :maroon)
  def purple, do: Map.fetch!(@named_colors, :purple)
  def olive, do: Map.fetch!(@named_colors, :olive)
  def light_grey, do: Map.fetch!(@named_colors, :light_grey)
  def light_gray, do: Map.fetch!(@named_colors, :light_gray)
  def dark_grey, do: Map.fetch!(@named_colors, :dark_grey)
  def dark_gray, do: Map.fetch!(@named_colors, :dark_gray)
  def blue, do: Map.fetch!(@named_colors, :blue)
  def green, do: Map.fetch!(@named_colors, :green)
  def cyan, do: Map.fetch!(@named_colors, :cyan)
  def red, do: Map.fetch!(@named_colors, :red)
  def magenta, do: Map.fetch!(@named_colors, :magenta)
  def yellow, do: Map.fetch!(@named_colors, :yellow)
  def white, do: Map.fetch!(@named_colors, :white)
  def orange, do: Map.fetch!(@named_colors, :orange)
  def green_yellow, do: Map.fetch!(@named_colors, :green_yellow)
  def pink, do: Map.fetch!(@named_colors, :pink)
  def brown, do: Map.fetch!(@named_colors, :brown)
  def gold, do: Map.fetch!(@named_colors, :gold)
  def silver, do: Map.fetch!(@named_colors, :silver)
  def sky_blue, do: Map.fetch!(@named_colors, :sky_blue)
  def violet, do: Map.fetch!(@named_colors, :violet)
  def grey, do: Map.fetch!(@named_colors, :grey)
  def gray, do: Map.fetch!(@named_colors, :gray)
  def transparent, do: Map.fetch!(@named_colors, :transparent)
end
