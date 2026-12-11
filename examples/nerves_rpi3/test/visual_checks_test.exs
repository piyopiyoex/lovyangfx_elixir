# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.VisualChecksTest do
  use ExUnit.Case, async: false

  alias SampleApp.VisualChecks, as: Visual
  alias LovyanGFX.NullBackend

  test "all pages normalize using the common drawing API" do
    assert length(Visual.pages()) == 15

    for page <- Visual.pages() do
      r = Visual.rotation(page)
      {w, h} = if rem(r, 2) == 0, do: {800, 480}, else: {480, 800}
      assert {:ok, commands} = Visual.commands(page, w, h)
      assert {:ok, _} = LovyanGFX.Command.normalize(commands)
    end
  end

  test "serialized pages stop the animation, restore rotation and release sprites" do
    :ok = SampleApp.stop()
    NullBackend.reset()

    on_exit(fn ->
      :ok = SampleApp.stop()
      NullBackend.reset()
    end)

    assert :ok = SampleApp.moving_icons()

    for page <- Visual.pages() do
      assert :ok = SampleApp.visual_check(page)
      assert %{rotation: 0, sprites: sprites, moving_icons_started?: false} = NullBackend.state()
      assert sprites == %{}
    end

    assert {:error, {:unknown_visual_page, :unknown}} = SampleApp.visual_check(:unknown)
    assert :ok = SampleApp.basic_ops()
  end
end
