# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleAppTest do
  use ExUnit.Case, async: false

  alias LovyanGFX.NullBackend

  # Model the native backend's :already_started result and its refusal to
  # render while MovingIcons is still running. NullBackend.start/1 alone would
  # reset that state and could hide a missing stop call.
  defmodule TrackingBackend do
    alias LovyanGFX.NullBackend

    def start(opts) do
      if NullBackend.state().started?, do: :already_started, else: NullBackend.start(opts)
    end

    def render(commands) do
      if NullBackend.state().moving_icons_started? do
        {:error, :moving_icons_running}
      else
        NullBackend.render(commands)
      end
    end

    defdelegate width(), to: NullBackend
    defdelegate height(), to: NullBackend
    defdelegate moving_icons_start(opts), to: NullBackend
    defdelegate moving_icons_stop(), to: NullBackend
  end

  setup do
    :ok = SampleApp.stop()
    NullBackend.reset()
    backend = Application.fetch_env!(:lovyangfx_elixir, :backend)
    display = Application.fetch_env!(:sample_app, :display)
    wait_ms = Application.get_env(:sample_app, :framebuffer_wait_ms)

    on_exit(fn ->
      :ok = SampleApp.stop()
      Application.put_env(:lovyangfx_elixir, :backend, backend)
      Application.put_env(:sample_app, :display, display)
      Application.put_env(:sample_app, :framebuffer_wait_ms, wait_ms)
      NullBackend.reset()
    end)

    :ok
  end

  test "boot selects BasicOps when drawing is enabled" do
    original = Application.get_env(:sample_app, :draw_on_boot)
    on_exit(fn -> Application.put_env(:sample_app, :draw_on_boot, original) end)
    Application.put_env(:sample_app, :draw_on_boot, true)

    assert {:ok, %{scene: :idle}, {:continue, :basic_ops}} = SampleApp.init(:ok)
  end

  test "BasicOps covers direct colors, corners, geometry, text and sprite presentation" do
    assert :ok = SampleApp.basic_ops()
    state = NullBackend.state()
    commands = state.commands

    assert state.started?
    assert state.options == [width: 800, height: 480, framebuffer: "/dev/fb0"]
    assert {:fill_screen, 0x0000} in commands
    assert {:draw_rect, 0, 0, 800, 480, 0xFFFF} in commands
    assert {:fill_rect, 0, 0, 12, 12, 0xF800} in commands
    assert {:fill_rect, 788, 0, 12, 12, 0x07E0} in commands
    assert {:fill_rect, 0, 468, 12, 12, 0x001F} in commands
    assert {:fill_rect, 788, 468, 12, 12, 0xFFE0} in commands
    assert {:fill_circle, 355, 235, 18, 0xF81F} in commands
    assert {:draw_pixel, 290, 286, 0xFFFF} in commands
    assert {:set_text_color, 0xFFFF} in commands
    assert {:draw_string, "Hello, Nerves!", 416, 212, :font4} in commands
    assert {:draw_string, "こんにちは、世界！", 416, 248, :japan_gothic_24} in commands
    assert {:set_text_datum, :top_right} in commands
    assert {:set_text_size, 2} in commands
    assert {:create_sprite, :quickstart_basic_ops, 752, 76, 16} in commands
    assert {:push_sprite, :quickstart_basic_ops, 24, 340} in commands

    # Both rendering paths use the same eight colors, in the same order.
    for {color, index} <-
          Enum.with_index([0xF800, 0x07E0, 0x001F, 0x07FF, 0xF81F, 0xFFE0, 0xFFFF, 0]) do
      assert {:fill_rect, 36 + index * 91, 104, 86, 40, color} in commands
      assert {:fill_rect, 12 + index * 91, 24, 86, 15, color} in commands
    end
  end

  test "button hit testing is half open and uses the displayed button bounds" do
    {x, y, w, h} = SampleApp.BasicOps.button()
    assert SampleApp.BasicOps.button_hit?(x, y)
    assert SampleApp.BasicOps.button_hit?(x + w - 1, y + h - 1)
    refute SampleApp.BasicOps.button_hit?(x - 1, y)
    refute SampleApp.BasicOps.button_hit?(x + w, y)
    refute SampleApp.BasicOps.button_hit?(x, y + h)
    refute SampleApp.BasicOps.button_hit?(x, y - 1)
  end

  test "touch switches only on the button in BasicOps and anywhere in MovingIcons" do
    Application.put_env(:lovyangfx_elixir, :backend, TrackingBackend)
    assert :ok = SampleApp.basic_ops()
    assert :ok = SampleApp.tap(100, 100)
    assert %{scene: :basic_ops} = :sys.get_state(SampleApp)

    assert :ok = SampleApp.tap(662, 444)
    assert %{scene: :moving_icons} = :sys.get_state(SampleApp)
    assert NullBackend.state().moving_icons_started?
    assert {:delete_sprite, :quickstart_basic_ops} in NullBackend.state().commands

    assert :ok = SampleApp.tap(-1, 10)
    assert %{scene: :moving_icons} = :sys.get_state(SampleApp)
    assert :ok = SampleApp.tap(100, 100)
    assert %{scene: :basic_ops} = :sys.get_state(SampleApp)
    refute NullBackend.state().moving_icons_started?
    assert :ok = SampleApp.stop()
    assert :ok = SampleApp.tap(662, 444)
    assert %{scene: :idle} = :sys.get_state(SampleApp)
  end

  test "IEx switches both scenes, stops and restarts without concurrent rendering" do
    Application.put_env(:lovyangfx_elixir, :backend, TrackingBackend)
    assert :ok = SampleApp.moving_icons()
    assert :ok = SampleApp.basic_ops()
    refute NullBackend.state().moving_icons_started?
    assert :ok = SampleApp.moving_icons()
    assert NullBackend.state().moving_icons_started?
    assert {:delete_sprite, :quickstart_basic_ops} in NullBackend.state().commands
    assert :ok = SampleApp.stop()
    refute NullBackend.state().moving_icons_started?
    assert :ok = SampleApp.basic_ops()
    assert :ok = SampleApp.stop()
    assert %{scene: :idle, timer: nil} = :sys.get_state(SampleApp)
  end

  test "reports an already initialized display with mismatched dimensions" do
    Application.put_env(:lovyangfx_elixir, :backend, TrackingBackend)
    :ok = NullBackend.start(width: 640, height: 480)

    assert {:error, {:unexpected_display_size, {800, 480}, {640, 480}}} = SampleApp.basic_ops()
    assert NullBackend.state().commands == []
  end

  test "unsupported BasicOps dimensions don't prevent MovingIcons" do
    Application.put_env(:sample_app, :display, width: 640, height: 480, framebuffer: "/dev/fb0")

    assert {:error, {:demo_requires_display, 800, 480}} = SampleApp.basic_ops()
    assert NullBackend.state().commands == []
    assert :ok = SampleApp.moving_icons()
  end

  test "framebuffer wait is bounded and drawing can be retried" do
    path = Path.join(System.tmp_dir!(), "missing-fb-#{System.unique_integer([:positive])}")
    display = [width: 800, height: 480, framebuffer: path]
    Application.put_env(:sample_app, :display, display)
    Application.put_env(:sample_app, :framebuffer_wait_ms, 0)

    assert {:error, {:framebuffer_not_ready, ^path}} = SampleApp.basic_ops()
    refute NullBackend.state().started?

    File.write!(path, "")
    on_exit(fn -> File.rm(path) end)
    assert :ok = SampleApp.basic_ops()
  end

  test "BasicOps ignores ticks from an earlier scene after switching" do
    Application.put_env(:lovyangfx_elixir, :backend, TrackingBackend)
    assert :ok = SampleApp.basic_ops()
    %{generation: generation} = :sys.get_state(SampleApp)
    assert :ok = SampleApp.moving_icons()
    before = NullBackend.state().commands
    send(SampleApp, {:tick, generation})
    assert %{scene: :moving_icons} = :sys.get_state(SampleApp)
    assert NullBackend.state().commands == before
    assert :ok = SampleApp.stop()
    refute NullBackend.state().moving_icons_started?
  end

  test "only the sprite band is redrawn when animating" do
    first = SampleApp.BasicOps.commands(0)
    next = SampleApp.BasicOps.commands(1)
    assert first != next
    assert hd(first) == {:target, :quickstart_basic_ops}

    assert Enum.take(first, -2) == [
             {:target, :screen},
             {:push_sprite, :quickstart_basic_ops, 24, 340}
           ]

    assert Enum.count(first, &(&1 == {:target, :screen})) == 1
    assert {:ok, _} = LovyanGFX.Command.normalize(SampleApp.BasicOps.static_commands())
    assert {:ok, _} = LovyanGFX.Command.normalize(next)
  end

  test "invalid display options are returned rather than crashing the example" do
    opts = [width: 0, height: 480, framebuffer: "/dev/fb0"]
    Application.put_env(:sample_app, :display, opts)

    assert {:error, {:invalid_options, ^opts}} = SampleApp.moving_icons()
    assert Process.alive?(Process.whereis(SampleApp))
  end
end
