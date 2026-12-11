# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Compatibility.ColorAndDatumTest do
  use ExUnit.Case, async: true

  alias LovyanGFX.{Color, TextDatum}

  # LovyanGFX 1.3.0 / 1.3.1: src/lgfx/v1/misc/enum.hpp
  @colors [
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
  ]

  @datums [
    :top_left,
    :top_center,
    :top_right,
    :middle_left,
    :middle_center,
    :middle_right,
    :bottom_left,
    :bottom_center,
    :bottom_right,
    :baseline_left,
    :baseline_center,
    :baseline_right
  ]

  test "named RGB565 colors agree with the pinned upstream header" do
    for {name, value} <- @colors do
      assert Color.named_rgb565(name) == {:ok, value}
      assert Color.normalize(name) == {:ok, value}
      assert apply(Color, name, []) == value
    end
  end

  test "normalization treats bare integers as RGB565" do
    assert Color.normalize(0x1234) == {:ok, 0x1234}
    assert Color.normalize({:rgb565, 0x1234}) == {:ok, 0x1234}
    assert Color.normalize({:rgb888, 0xFF8000}) == {:ok, 0xFC00}

    for format <- [:rgb, :rgb565, :rgb888] do
      assert Color.normalize({format, 255, 128, 0}) == {:ok, 0xFC00}
    end

    for invalid <- [:unknown, -1, 65_536, {:rgb, 256, 0, 0}, {:rgb888, 0x1000000}] do
      assert Color.normalize(invalid) == {:error, {:invalid_color, invalid}}
    end
  end

  test "color conversion and byte order" do
    assert Color.color565(255, 128, 0) == 0xFC00
    assert Color.color888(255, 128, 0) == 0xFF8000
    assert Color.color16to24(0xF800) == 0xFF0000
    assert Color.color24to16(0xFF8000) == 0xFC00
    assert Color.swap565(0x1234) == 0x3412
    assert Color.swap565(255, 0, 0) == 0x00F8
    assert Color.rgb565_le(0x1234) == <<0x34, 0x12>>
    assert Color.pixels_le([0xF800, 0x07E0, 0x001F]) == <<0, 248, 224, 7, 31, 0>>
    assert Color.pixels_le([]) == <<>>
  end

  test "12 canonical datums and British spelling aliases" do
    for datum <- @datums do
      assert TextDatum.normalize(datum) == {:ok, datum}
    end

    for {alias_name, canonical} <- [
          top_centre: :top_center,
          middle_centre: :middle_center,
          bottom_centre: :bottom_center,
          baseline_centre: :baseline_center
        ] do
      assert TextDatum.normalize(alias_name) == {:ok, canonical}
    end

    for invalid <- [:unknown, :mc, :center, 5, "top_left"] do
      assert TextDatum.normalize(invalid) == {:error, {:invalid_text_datum, invalid}}
    end
  end
end
