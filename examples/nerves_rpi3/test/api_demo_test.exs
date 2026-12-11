# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.ApiDemoTest do
  use ExUnit.Case, async: false

  alias LovyanGFX.NullBackend
  alias SampleApp.ApiDemo

  setup do
    :ok = SampleApp.stop()
    NullBackend.reset()

    on_exit(fn ->
      :ok = SampleApp.stop()
      NullBackend.reset()
    end)

    :ok
  end

  test "API デモの命令列を正規化できる" do
    for {width, height} <- [{200, 144}, {320, 240}, {480, 320}, {800, 480}] do
      assert {:ok, commands} = ApiDemo.commands(width, height)
      assert {:ok, _normalized} = LovyanGFX.Command.normalize(commands)
    end

    assert {:error, {:unsupported_display_size, {199, 144}}} =
             ApiDemo.commands(199, 144)
  end

  test "既存デモを停止してAPI デモを描画し、スプライトを解放する" do
    assert :ok = SampleApp.moving_icons()
    assert :ok = SampleApp.api_demo()
    state = NullBackend.state()
    refute state.moving_icons_started?
    assert state.sprites == %{}
    assert %{scene: :idle, timer: nil} = :sys.get_state(SampleApp)
    assert {:create_sprite, 1, 32, 24, 16} in state.commands
    assert {:delete_sprite, 1} in state.commands
    assert {:delete_sprite, 2} in state.commands
    assert :ok = SampleApp.basic_ops()
  end
end
