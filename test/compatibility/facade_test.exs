# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Compatibility.FacadeTest do
  use ExUnit.Case, async: false

  alias LovyanGFX.NullBackend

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
  end

  test "common facade rejects invalid options and command input before native execution" do
    assert LovyanGFX.init(%{}) == {:error, {:invalid_options, %{}}}
    assert LovyanGFX.render(:invalid) == {:error, {:invalid_commands, :invalid}}

    assert LovyanGFX.render([], display: :invalid) ==
             {:error, {:invalid_options, [display: :invalid]}}

    assert LovyanGFX.render([], unknown: true) == {:error, {:invalid_options, [unknown: true]}}
    assert LovyanGFX.render([{:fill_screen, :unknown}]) == {:error, {:invalid_color, :unknown}}
    assert LovyanGFX.render([{:set_text_datum, 5}]) == {:error, {:invalid_text_datum, 5}}

    assert LovyanGFX.render([{:unknown_command}]) ==
             {:error, {:invalid_command, {:unknown_command}}}

    assert LovyanGFX.set_rotation(8) == {:error, {:invalid_rotation, 8}}
    assert LovyanGFX.Font.normalize(:ascii) == {:ok, :ascii}
    assert LovyanGFX.Font.normalize(:jp) == {:ok, :jp}
    assert LovyanGFX.Font.normalize(:unknown) == {:error, {:invalid_font, :unknown}}
  end

  test "invalid numeric values are rejected before any backend state changes" do
    assert :ok = LovyanGFX.init()
    before = NullBackend.state()

    for command <- [
          {:draw_pixel, nil, 0, :red},
          {:draw_pixel, 0, nil, :red},
          {:draw_pixel, false, 0, :red},
          {:draw_pixel, 2_147_483_648, 0, :red},
          {:draw_pixel, -2_147_483_649, 0, :red},
          {:push_rotate_zoom, 1, 0, 0, nil, 1, 1},
          {:push_rotate_zoom, 1, 0, 0, 2_147_483_648, 1, 1}
        ] do
      assert LovyanGFX.render([{:fill_screen, :black}, command]) ==
               {:error, {:invalid_command, command}}

      assert NullBackend.state() == before
    end
  end

  test "lifecycle requires explicit initialization and permits reinitialization" do
    assert LovyanGFX.close() == :ok
    assert LovyanGFX.render([]) == {:error, :not_initialized}
    assert LovyanGFX.render([{:fill_screen, :black}]) == {:error, :not_initialized}
    assert LovyanGFX.display() == {:error, :not_initialized}
    assert LovyanGFX.width() == {:error, :not_initialized}
    assert LovyanGFX.height() == {:error, :not_initialized}
    assert LovyanGFX.rotation() == {:error, :not_initialized}
    assert LovyanGFX.init(width: 320, height: 240) == :ok
    assert LovyanGFX.init() == {:error, :already_initialized}
    assert LovyanGFX.width() == 320
    assert LovyanGFX.height() == 240
    assert LovyanGFX.rotation() == 0
    assert LovyanGFX.set_rotation(1) == :ok
    assert LovyanGFX.rotation() == 1
    assert LovyanGFX.width() == 240
    assert LovyanGFX.height() == 320
    assert LovyanGFX.close() == :ok
    assert LovyanGFX.close() == :ok
    assert LovyanGFX.width() == {:error, :not_initialized}
    assert LovyanGFX.init(width: 100, height: 80) == :ok
    assert LovyanGFX.width() == 100
  end

  test "automatic and explicit screen presentation are independent" do
    assert :ok = LovyanGFX.init()
    clear = {:fill_screen, :black}

    assert :ok = LovyanGFX.render([])
    assert NullBackend.state().presentations == 0

    assert :ok = LovyanGFX.render([clear], display: false)
    assert NullBackend.state().presentations == 0

    assert :ok = LovyanGFX.render([clear])
    assert NullBackend.state().presentations == 1

    assert :ok = LovyanGFX.render([clear, :display])
    assert NullBackend.state().presentations == 2

    assert :ok = LovyanGFX.render([:display, clear])
    assert NullBackend.state().presentations == 4

    assert :ok = LovyanGFX.render([:display, clear], display: false)
    assert NullBackend.state().presentations == 5

    assert :ok = LovyanGFX.display()
    assert NullBackend.state().presentations == 6

    before = NullBackend.state()
    assert {:error, _} = LovyanGFX.render([clear, :invalid])
    assert NullBackend.state() == before
  end

  test "formats shared error reasons without losing the legacy fallback" do
    for {reason, expected} <- [
          {:not_initialized, "display is not initialized"},
          {:already_initialized, "display is already initialized"},
          {:resource_busy, "resource is busy"},
          {:out_of_memory, "out of memory"},
          {{:invalid_commands, 42}, "invalid commands 42"},
          {{:invalid_command, 42}, "invalid command 42"},
          {{:invalid_options, 42}, "invalid options 42"},
          {{:invalid_color, 42}, "invalid color 42"},
          {{:invalid_font, 42}, "invalid font 42"},
          {{:invalid_text_datum, 42}, "invalid text datum 42"},
          {{:invalid_target, 42}, "invalid target 42"},
          {{:invalid_rotation, 42}, "invalid rotation 42"},
          {{:sprite_not_found, 42}, "sprite not found 42"},
          {{:sprite_already_exists, 42}, "sprite already exists 42"},
          {{:sprite_in_use, 42}, "sprite is in use 42"},
          {{:invalid_sprite_transfer, 42}, "invalid sprite transfer 42"},
          {{:unsupported_font, 42}, "unsupported font 42"},
          {{:unsupported_operation, 42}, "unsupported operation 42"},
          {{:native_error, :unknown}, "native error: :unknown"},
          {{:command_failed, 0, :push_sprite, {:sprite_not_found, 42}},
           "command 0 :push_sprite failed: sprite not found 42"},
          {:unknown, ":unknown"}
        ] do
      assert LovyanGFX.Errors.format_error(reason) == expected
    end
  end
end
