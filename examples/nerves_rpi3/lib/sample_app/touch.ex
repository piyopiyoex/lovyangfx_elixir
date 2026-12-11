# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.Touch do
  @moduledoc "Optional evdev single-touch navigation; drawing stays in SampleApp."
  use GenServer
  require Logger

  # InputEvent is only a dependency of the Nerves targets.
  @compile {:no_warn_undefined, InputEvent}
  @retry_ms 5_000

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  @impl true
  def init(opts) do
    Process.flag(:trap_exit, true)
    send(self(), :discover)
    {:ok, %{opts: opts, reader: nil, path: nil, gesture: nil, last_error: nil}}
  end

  @impl true
  def handle_info(:discover, %{reader: nil} = state) do
    case open(state.opts) do
      {:ok, reader, path, device} ->
        Logger.info("Quickstart touch: #{path}")
        {:noreply, %{state | reader: reader, path: path, gesture: new(device), last_error: nil}}

      {:error, reason} ->
        if state.last_error != reason do
          Logger.warning("Quickstart touch unavailable: #{inspect(reason)}; use IEx")
        end

        Process.send_after(self(), :discover, @retry_ms)
        {:noreply, %{state | last_error: reason}}
    end
  end

  def handle_info({:input_event, path, events}, %{path: path, gesture: gesture} = state)
      when not is_nil(gesture) do
    {gesture, tap} = decode(gesture, events)

    with {x, y} <- tap,
         display <- Application.fetch_env!(:sample_app, :display),
         {sx, sy} <- map_point(gesture.device, {x, y}, display, state.opts) do
      SampleApp.tap(sx, sy)
    end

    {:noreply, %{state | gesture: gesture}}
  end

  def handle_info({:EXIT, reader, reason}, %{reader: reader} = state) do
    Logger.warning("Quickstart touch reader stopped: #{inspect(reason)}")
    Process.send_after(self(), :discover, @retry_ms)
    {:noreply, %{state | reader: nil, path: nil, gesture: nil}}
  end

  def handle_info(_message, state), do: {:noreply, state}

  @impl true
  def terminate(_reason, %{reader: reader}) when is_pid(reader) do
    if Process.alive?(reader), do: InputEvent.stop(reader)
    :ok
  end

  def terminate(_reason, _state), do: :ok

  defp open(opts) do
    with {:ok, path, device} <- select_device(InputEvent.enumerate(), opts[:device] || :auto),
         {:ok, reader} <- InputEvent.start_link(path: path, receiver: self()) do
      {:ok, reader, path, device}
    end
  rescue
    exception -> {:error, Exception.message(exception)}
  catch
    :exit, reason -> {:error, reason}
  end

  @doc false
  def select_device(devices, requested) do
    candidates =
      for {path, info} <- devices,
          requested == :auto or path == requested,
          {:ok, device} <- [touch_axes(info)] do
        {path, device, Map.get(info, :name, "") |> to_string() |> String.downcase()}
      end

    # Prefer the same DSI touchscreen family as the previous example, but
    # don't choose between multiple equally suitable devices arbitrarily.
    preferred = Enum.filter(candidates, fn {_, _, name} -> String.contains?(name, "ft5x") end)

    case if(preferred == [], do: candidates, else: preferred) do
      [{path, device, _}] -> {:ok, path, device}
      [] -> {:error, :no_compatible_touch_device}
      _ -> {:error, :multiple_touch_devices}
    end
  end

  defp touch_axes(info) do
    reports = Map.get(info, :report_info, [])
    axes = Keyword.get(reports, :ev_abs, [])
    keys = Keyword.get(reports, :ev_key, [])

    if :btn_touch in keys do
      # Prefer the kernel's single-touch compatibility axes. For MT-only
      # positions use slot zero, and still use BTN_TOUCH for contact lifetime.
      case axis_pair(axes, :abs_x, :abs_y) do
        {:ok, device} -> {:ok, device}
        :error -> axis_pair(axes, :abs_mt_position_x, :abs_mt_position_y)
      end
    else
      :error
    end
  end

  defp axis_pair(axes, x_code, y_code) do
    with %{min: xmin, max: xmax} = x <- Keyword.get(axes, x_code),
         %{min: ymin, max: ymax} = y <- Keyword.get(axes, y_code),
         true <- xmax > xmin and ymax > ymin do
      {:ok, %{x_code: x_code, y_code: y_code, x: x, y: y}}
    else
      _ -> :error
    end
  end

  @doc false
  def new(device) do
    %{
      device: device,
      x: Map.get(device.x, :value),
      y: Map.get(device.y, :value),
      down: false,
      slot: 0,
      multiple: false
    }
  end

  @doc "Decode a report into at most one completed tap, on release only."
  def decode(state, events) do
    if Enum.any?(events, &match?({:ev_syn, :syn_dropped, _}, &1)) do
      {new(state.device), nil}
    else
      next = Enum.reduce(events, state, &apply_event/2)

      if state.down and not next.down do
        tap =
          if not next.multiple and is_integer(next.x) and is_integer(next.y),
            do: {next.x, next.y}

        {%{next | multiple: false}, tap}
      else
        {next, nil}
      end
    end
  end

  defp apply_event({:ev_key, :btn_touch, value}, state) when value in [0, 1],
    do: %{state | down: value == 1}

  defp apply_event({:ev_abs, :abs_mt_slot, slot}, state), do: %{state | slot: slot}

  defp apply_event({:ev_abs, :abs_mt_tracking_id, id}, %{slot: slot} = state)
       when slot != 0 and id >= 0,
       do: %{state | multiple: true}

  defp apply_event({:ev_abs, code, value}, %{device: %{x_code: code}} = state) do
    if code == :abs_x or state.slot == 0, do: %{state | x: value}, else: state
  end

  defp apply_event({:ev_abs, code, value}, %{device: %{y_code: code}} = state) do
    if code == :abs_y or state.slot == 0, do: %{state | y: value}, else: state
  end

  defp apply_event(_event, state), do: state

  @doc false
  def map_point(device, {x, y}, display, opts) do
    {x, y, xr, yr} =
      if opts[:swap_xy], do: {y, x, device.y, device.x}, else: {x, y, device.x, device.y}

    with {:ok, sx} <- scale(x, xr, display[:width], opts[:invert_x]),
         {:ok, sy} <- scale(y, yr, display[:height], opts[:invert_y]) do
      {sx, sy}
    else
      _ -> nil
    end
  end

  defp scale(value, %{min: min, max: max}, size, invert)
       when value >= min and value <= max and max > min and size > 0 do
    pixel = div((value - min) * (size - 1), max - min)
    {:ok, if(invert, do: size - 1 - pixel, else: pixel)}
  end

  defp scale(_, _, _, _), do: :error
end
