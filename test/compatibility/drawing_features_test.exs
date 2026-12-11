# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Compatibility.DrawingFeaturesTest do
  use ExUnit.Case, async: false

  alias LovyanGFX.{Color, NullBackend}

  setup do
    previous = Application.get_env(:lovyangfx_elixir, :backend)
    Application.put_env(:lovyangfx_elixir, :backend, NullBackend)
    NullBackend.reset()

    on_exit(fn ->
      NullBackend.reset()

      if previous do
        Application.put_env(:lovyangfx_elixir, :backend, previous)
      else
        Application.delete_env(:lovyangfx_elixir, :backend)
      end
    end)

    :ok = LovyanGFX.init()
    :ok
  end

  test "rejects invalid sprite lifecycle, image payloads and text scales before drawing" do
    for id <- [:screen, 0, 255] do
      assert LovyanGFX.render([{:create_sprite, id, 2, 2}]) ==
               {:error, {:invalid_target, id}}

      assert LovyanGFX.render([{:delete_sprite, id}]) == {:error, {:invalid_target, id}}
    end

    assert LovyanGFX.render([{:target, 1}, {:delete_sprite, 1}]) ==
             {:error, {:sprite_in_use, 1}}

    for command <- [
          {:create_sprite, 1, 0, 2},
          {:create_sprite, 1, 32768, 2},
          {:create_sprite, 1, 2, 2, 3},
          {:push_rgb565, 0, 0, 2, 1, <<0, 0>>},
          {:push_rgb565, 32768, 0, 1, 1, <<0, 0>>},
          {:set_text_size, 0},
          {:set_text_size, 64},
          {:set_text_size, 2, 0.0001}
        ] do
      assert LovyanGFX.render([command]) == {:error, {:invalid_command, command}}
    end

    assert LovyanGFX.render([{:set_font, :unknown}]) == {:error, {:invalid_font, :unknown}}
  end

  test "numeric sprite defaults to RGB565 and font switching preserves target text state" do
    assert :ok =
             LovyanGFX.render(
               [
                 {:set_text_size, 2, 3},
                 {:set_text_color, :white, :black},
                 {:set_text_datum, :middle_center},
                 {:set_cursor, 7, 8},
                 {:set_font, :jp},
                 {:create_sprite, 254, 2, 1},
                 {:target, 254},
                 {:set_text_size, 4, 5},
                 {:set_font, :jp},
                 {:set_font, :ascii},
                 {:push_rgb565, 0, 0, 2, 1, Color.pixels_le([0xF800, 0x07E0])},
                 {:target, :screen},
                 {:set_font, :ascii}
               ],
               display: false
             )

    state = NullBackend.state()
    assert state.sprites[{:id, 254}].depth == 16
    assert state.sprites[{:id, 254}].text_style == %{font: :ascii, size: {4, 5}}

    assert state.text_style == %{
             font: :ascii,
             size: {2, 3},
             colors: {0xFFFF, 0},
             datum: :middle_center,
             cursor: {7, 8}
           }

    assert :ok = LovyanGFX.render([{:delete_sprite, 254}], display: false)
    assert state.presentations == 0
    assert NullBackend.state().sprites == %{}
  end

  test "common primitive and text input ranges are enforced before drawing" do
    before = NullBackend.state()

    for command <- [
          {:draw_pixel, nil, 0, :red},
          {:draw_pixel, -32769, 0, :red},
          {:draw_line, 0, 0, 32768, 0, :red},
          {:draw_fast_hline, 0, 0, 0, :red},
          {:draw_fast_vline, 0, 0, 65536, :red},
          {:draw_rect, 0, 0, -1, 1, :red},
          {:fill_rect, 0, 0, 1, 65536, :red},
          {:draw_round_rect, 0, 0, 1, 1, 0, :red},
          {:fill_round_rect, 0, 0, 1, 1, 65536, :red},
          {:draw_circle, 0, 0, 0, :red},
          {:fill_circle, 0, 0, -1, :red},
          {:draw_triangle, 0, 0, 1, 1, 32768, 0, :red},
          {:fill_triangle, 0, 0, 1, 1, 0, -32769, :red},
          {:set_cursor, 32768, 0},
          {:draw_string, "A", 0, -32769},
          {:draw_string, "", 0, 0},
          {:draw_string, <<65, 0, 66>>, 0, 0},
          {:draw_string, :binary.copy("A", 65536), 0, 0},
          {:print, <<65, 0, 66>>},
          {:println, :binary.copy("A", 65536)}
        ] do
      assert LovyanGFX.render([{:fill_screen, :black}, command]) ==
               {:error, {:invalid_command, command}}

      assert NullBackend.state() == before
    end

    # Host normalization only: no oversized physical drawing is attempted.
    commands = [
      {:draw_pixel, -32768, 32767, :red},
      {:draw_line, -32768, 0, 32767, 0, :red},
      {:draw_fast_hline, 0, 0, 1, :red},
      {:draw_fast_vline, 0, 0, 65535, :red},
      {:fill_rect, 0, 0, 65535, 1, :red},
      {:draw_round_rect, 0, 0, 1, 1, 1, :red},
      {:fill_circle, 0, 0, 1, :red},
      {:set_cursor, -32768, 32767},
      {:draw_string, :binary.copy("A", 65535), 0, 0},
      {:print, ""},
      {:println, ""}
    ]

    assert {:ok, _} = LovyanGFX.Command.normalize(commands)
  end

  test "common sprite transforms enforce ranges before native execution" do
    before = NullBackend.state()

    for command <- [
          {:set_pivot, -32769, 0},
          {:set_pivot, 0, 32768},
          {:set_pivot, 0.5, 0},
          {:push_rotate_zoom, 1, 32768, 0, 0, 1},
          {:push_rotate_zoom, 1, 0, -32769, 0, 1},
          {:push_rotate_zoom, 1, 0.5, 0, 0, 1},
          {:push_rotate_zoom, 1, 0, 0, nil, 1},
          {:push_rotate_zoom, 1, 0, 0, -360.1, 1},
          {:push_rotate_zoom, 1, 0, 0, 360.1, 1, 1},
          {:push_rotate_zoom, 1, 0, 0, 0, 0},
          {:push_rotate_zoom, 1, 0, 0, 0, -1},
          {:push_rotate_zoom, 1, 0, 0, 0, 1.0e-50},
          {:push_rotate_zoom, 1, 0, 0, 0, 1.0e40},
          {:push_rotate_zoom, 1, 0, 0, 0, 0.0009},
          {:push_rotate_zoom, 1, 0, 0, 0, 64, 1},
          {:push_rotate_zoom, 1, 0, 0, 0, 1, 64, :red},
          {:push_rotate_zoom, 1, 0, 0, 0, 1, nil, :red}
        ] do
      assert LovyanGFX.render([{:fill_screen, :black}, command]) ==
               {:error, {:invalid_command, command}}

      assert NullBackend.state() == before
    end

    # Normalize only: avoid sending extreme sizes to native drawing.
    commands = [
      {:set_pivot, -32768, 32767},
      {:push_rotate_zoom, 1, -32768, 32767, -360, 1 / 1024},
      {:push_rotate_zoom, 1, 0, 0, 360, 65535 / 1024, 1.1},
      {:push_rotate_zoom, 1, 0, 0, 12.345, 1.2345, 2.3456, :red}
    ]

    assert {:ok,
            [
              {:set_pivot, -32768, 32767},
              {:push_rotate_zoom, 1, -32768, 32767, -360, lo, lo_y},
              {:push_rotate_zoom, 1, 0, 0, 360, hi, 1.1},
              {:push_rotate_zoom, 1, 0, 0, 12.345, 1.2345, 2.3456, 0xF800}
            ]} = LovyanGFX.Command.normalize(commands)

    assert lo == 1 / 1024
    assert lo_y == lo
    assert hi == 65535 / 1024
    assert NullBackend.state() == before

    # Named sprites retain the platform-specific legacy range.
    assert {:ok, [{:push_rotate_zoom, :legacy, 0, 0, 720, 100, 100}]} =
             LovyanGFX.Command.normalize([{:push_rotate_zoom, :legacy, 0, 0, 720, 100}])
  end
end
