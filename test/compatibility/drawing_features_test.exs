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
end
