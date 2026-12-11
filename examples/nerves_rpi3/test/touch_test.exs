# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.TouchTest do
  use ExUnit.Case, async: true

  alias SampleApp.Touch

  @range %{min: 0, max: 1023}
  @display [width: 800, height: 480]
  @single %{x_code: :abs_x, y_code: :abs_y, x: @range, y: @range}
  @multi %{x_code: :abs_mt_position_x, y_code: :abs_mt_position_y, x: @range, y: @range}

  defp info(name, axes) do
    %{name: name, report_info: [ev_key: [:btn_touch], ev_abs: axes]}
  end

  test "selects the DSI touchscreen and prefers the single touch axes" do
    touch =
      info("edt-ft5x06",
        abs_x: @range,
        abs_y: @range,
        abs_mt_position_x: @range,
        abs_mt_position_y: @range
      )

    keyboard = %{name: "keyboard", report_info: [ev_key: [:key_a]]}
    other = info("USB touchscreen", abs_x: @range, abs_y: @range)

    devices = [
      {"/dev/input/event0", keyboard},
      {"/dev/input/event1", touch},
      {"/dev/input/event2", other}
    ]

    assert {:ok, "/dev/input/event1", @single} = Touch.select_device(devices, :auto)
    assert {:ok, "/dev/input/event2", @single} = Touch.select_device(devices, "/dev/input/event2")

    assert {:error, :no_compatible_touch_device} =
             Touch.select_device(devices, "/dev/input/event0")

    assert {:error, :no_compatible_touch_device} = Touch.select_device([], :auto)
  end

  test "does not arbitrarily choose multiple equally suitable touch devices" do
    touch = info("USB touchscreen", abs_x: @range, abs_y: @range)

    assert {:error, :multiple_touch_devices} =
             Touch.select_device([{"a", touch}, {"b", touch}], :auto)
  end

  test "one press, motion and release yields exactly one tap" do
    s = Touch.new(@single)

    {s, nil} =
      Touch.decode(s, [{:ev_key, :btn_touch, 1}, {:ev_abs, :abs_x, 800}, {:ev_abs, :abs_y, 950}])

    {s, nil} = Touch.decode(s, [{:ev_abs, :abs_x, 850}])
    {s, {850, 950}} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
    {s, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
    {s, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 1}])
    {_, {850, 950}} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
  end

  test "release without press or coordinates does not navigate" do
    s = Touch.new(@single)
    {s, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
    {s, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 1}])
    {_, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
  end

  test "multitouch-only positions use slot zero and reject a multi-contact gesture" do
    touch = info("Touch", abs_mt_position_x: @range, abs_mt_position_y: @range)
    assert {:ok, "touch", @multi} = Touch.select_device([{"touch", touch}], :auto)
    s = Touch.new(@multi)

    {s, nil} =
      Touch.decode(s, [
        {:ev_key, :btn_touch, 1},
        {:ev_abs, :abs_mt_position_x, 1},
        {:ev_abs, :abs_mt_position_y, 2}
      ])

    {s, nil} =
      Touch.decode(s, [
        {:ev_abs, :abs_mt_slot, 1},
        {:ev_abs, :abs_mt_tracking_id, 9},
        {:ev_abs, :abs_mt_position_x, 999}
      ])

    assert s.x == 1
    {_, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
  end

  test "dropped sync cancels the gesture" do
    s = Touch.new(@single)

    {s, nil} =
      Touch.decode(s, [{:ev_key, :btn_touch, 1}, {:ev_abs, :abs_x, 10}, {:ev_abs, :abs_y, 20}])

    {s, nil} = Touch.decode(s, [{:ev_syn, :syn_dropped, 0}])
    {_, nil} = Touch.decode(s, [{:ev_key, :btn_touch, 0}])
  end

  test "coordinate mapping honors reported ranges, axis swap and inversion" do
    assert {0, 0} == Touch.map_point(@single, {0, 0}, @display, [])
    assert {799, 479} == Touch.map_point(@single, {1023, 1023}, @display, [])
    assert {799, 0} == Touch.map_point(@single, {0, 1023}, @display, swap_xy: true)

    assert {799, 479} ==
             Touch.map_point(@single, {0, 0}, @display, invert_x: true, invert_y: true)

    assert nil == Touch.map_point(@single, {-1, 0}, @display, [])

    offset = %{@single | x: %{min: 10, max: 110}, y: %{min: -50, max: 50}}
    assert {799, 0} == Touch.map_point(offset, {110, -50}, @display, [])
  end
end
