# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Compatibility.SpriteTargetTest do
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

    :ok = LovyanGFX.init(width: 320, height: 240)
    :ok
  end

  test "rejects reserved or out of range sprite sources and invalid targets" do
    for id <- [:screen, 0, 255, -1] do
      assert LovyanGFX.render([{:push_sprite, id, 0, 0}]) ==
               {:error, {:invalid_sprite_transfer, id}}
    end

    for id <- [0, 255, -1] do
      assert LovyanGFX.render([{:target, id}]) == {:error, {:invalid_target, id}}
    end
  end

  test "rejects self transfers before drawing any command" do
    for transfer <- [
          {:push_sprite, 254, 0, 0},
          {:push_sprite, 254, 0, 0, :black},
          {:push_rotate_zoom, 254, 0, 0, 45, 1},
          {:push_rotate_zoom, 254, 0, 0, 45, 1, 2, :black}
        ] do
      assert LovyanGFX.render([{:fill_screen, :red}, {:target, 254}, transfer]) ==
               {:error, {:invalid_sprite_transfer, 254}}
    end
  end

  test "numeric transfer coordinates are signed 16 bit integers" do
    for command <- [
          {:push_sprite, 1, 32768, 0},
          {:push_sprite, 1, 0, -32769},
          {:push_rotate_zoom, 1, 0.5, 0, 0, 1}
        ] do
      assert LovyanGFX.render([command]) == {:error, {:invalid_command, command}}
    end
  end

  test "numeric IDs and named extensions are independent" do
    assert :ok =
             LovyanGFX.render(
               [
                 {:create_sprite, 1, 2, 2, 16},
                 {:create_sprite, "1", 2, 2, 16},
                 {:create_sprite, "i:1", 2, 2, 16}
               ],
               display: false
             )

    assert map_size(NullBackend.state().sprites) == 3

    assert LovyanGFX.render([{:create_sprite, :"1", 2, 2, 16}]) ==
             {:error, {:sprite_already_exists, :"1"}}

    assert :ok =
             LovyanGFX.render([
               {:target, "1"},
               {:push_sprite, 1, 0, 0, :black},
               {:target, 1},
               {:push_sprite, :"1", 0, 0},
               {:target, :screen},
               {:push_sprite, "i:1", 0, 0}
             ])
  end

  test "missing resources fail fast and keep successful prefix without automatic presentation" do
    assert LovyanGFX.render([
             {:create_sprite, 254, 2, 2, 16},
             {:target, 2},
             {:fill_screen, :red}
           ]) == {:error, {:sprite_not_found, 2}}

    assert Map.has_key?(NullBackend.state().sprites, {:id, 254})
    assert NullBackend.state().commands == [{:create_sprite, 254, 2, 2, 16}]
    assert NullBackend.state().presentations == 0

    assert LovyanGFX.render([{:push_sprite, 2, 0, 0}]) ==
             {:error, {:sprite_not_found, 2}}
  end

  test "selected sprite cannot be deleted and target resets for the next batch" do
    assert :ok = LovyanGFX.render([{:create_sprite, 1, 2, 2, 16}, {:target, 1}], display: false)

    assert LovyanGFX.render([{:target, 1}, {:delete_sprite, 1}]) ==
             {:error, {:sprite_in_use, 1}}

    assert :ok = LovyanGFX.render([{:push_sprite, 1, 0, 0}])

    assert :ok = LovyanGFX.render([{:target, 1}, {:set_rotation, 1}], display: false)
    assert LovyanGFX.rotation() == 0
    assert NullBackend.state().sprites[{:id, 1}].rotation == 1

    assert :ok = LovyanGFX.render([{:delete_sprite, 1}], display: false)
    assert LovyanGFX.render([{:delete_sprite, 1}]) == {:error, {:sprite_not_found, 1}}
    assert :ok = LovyanGFX.close()
    assert NullBackend.state().sprites == %{}
  end
end
