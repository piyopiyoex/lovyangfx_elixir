# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp do
  @moduledoc """
  Interactive LovyanGFX Quickstart with BasicOps and MovingIcons scenes.
  Use the touchscreen or `basic_ops/0`, `moving_icons/0` and `stop/0` from IEx.

  Calls through this module are serialized. Drawing directly with `LovyanGFX`
  bypasses this coordination; call `stop/0` before doing so.
  """

  use GenServer
  require Logger

  alias LovyanGFX.Examples.MovingIcons
  alias SampleApp.{BasicOps, Framebuffer}

  def start_link(_opts), do: GenServer.start_link(__MODULE__, :ok, name: __MODULE__)

  @doc "Start the existing native MovingIcons demo."
  def moving_icons, do: request(:moving_icons)

  @doc "Start the animated public drawing API demo (800 x 480)."
  def basic_ops, do: request(:basic_ops)

  @doc "Draw a static API demonstration."
  def api_demo, do: request(:api_demo)

  @doc "追加目視検証の指定ページを描画します。"
  def visual_check(page), do: request({:visual_check, page})

  @doc "Stop the active animation and release its resources."
  def stop, do: request(:stop)

  @doc "Handle a completed tap in display coordinates (also useful from IEx)."
  def tap(x, y) when is_integer(x) and is_integer(y), do: request({:tap, x, y})

  defp request(demo), do: GenServer.call(__MODULE__, demo, :infinity)

  @impl true
  def init(:ok) do
    state = %{scene: :idle, generation: nil, timer: nil, frame: 0}

    if Application.get_env(:sample_app, :draw_on_boot, true) do
      {:ok, state, {:continue, :basic_ops}}
    else
      {:ok, state}
    end
  end

  @impl true
  def handle_continue(:basic_ops, state) do
    {_result, state} = switch(:basic_ops, state)
    {:noreply, state}
  end

  @impl true
  def handle_call({:tap, x, y}, _from, state) do
    {result, state} =
      case state.scene do
        :basic_ops ->
          if BasicOps.button_hit?(x, y), do: switch(:moving_icons, state), else: {:ok, state}

        :moving_icons ->
          display = Application.fetch_env!(:sample_app, :display)

          if x >= 0 and x < display[:width] and y >= 0 and y < display[:height],
            do: switch(:basic_ops, state),
            else: {:ok, state}

        :idle ->
          {:ok, state}
      end

    {:reply, result, state}
  end

  def handle_call(demo, _from, state) do
    {result, state} = switch(demo, state)
    {:reply, result, state}
  end

  @impl true
  def handle_info({:tick, generation}, %{generation: generation, scene: :basic_ops} = state) do
    frame = state.frame + 1

    case safe(fn -> BasicOps.draw(frame) end) do
      :ok ->
        {:noreply, schedule(%{state | frame: frame}, BasicOps.interval())}

      error ->
        Logger.error("BasicOps frame failed: #{inspect(error)}")
        {_result, state} = stop_scene(state)
        {:noreply, state}
    end
  end

  # A cancelled timer may already be in the mailbox. Never render its stale frame.
  def handle_info({:tick, _generation}, state), do: {:noreply, state}

  @impl true
  def terminate(_reason, state) do
    _ = stop_scene(state)
    :ok
  end

  defp switch(demo, state) do
    {result, state} = transition(demo, state)

    label = if is_atom(demo), do: Atom.to_string(demo), else: inspect(demo)

    case result do
      :ok -> Logger.info("LovyanGFX #{label}: ok")
      error -> Logger.error("LovyanGFX #{label} failed: #{inspect(error)}")
    end

    {result, state}
  end

  defp transition(:stop, state), do: stop_scene(state)

  defp transition(demo, %{scene: demo} = state) when demo in [:basic_ops, :moving_icons],
    do: {:ok, state}

  defp transition(demo, state) do
    display = Application.fetch_env!(:sample_app, :display)

    case safe(fn ->
           with :ok <- validate_scene(demo, display),
                :ok <- wait_for_framebuffer(display),
                :ok <- prepare_console(),
                status when status in [:ok, {:error, :already_initialized}] <-
                  LovyanGFX.init(display),
                :ok <- check_dimensions(display) do
             :ok
           end
         end) do
      :ok -> start_scene(demo, display, state)
      error -> {error, state}
    end
  end

  defp validate_scene(:moving_icons, _display), do: :ok

  defp validate_scene({:visual_check, page}, display) do
    width = display[:width]
    height = display[:height]

    cond do
      page not in SampleApp.VisualChecks.pages() ->
        {:error, {:unknown_visual_page, page}}

      is_integer(width) and width in 320..32767 and is_integer(height) and
          height in 320..32767 ->
        :ok

      true ->
        {:error, {:unsupported_display_size, {width, height}}}
    end
  end

  defp validate_scene(:api_demo, display) do
    width = display[:width]
    height = display[:height]

    if is_integer(width) and width in 200..32767 and is_integer(height) and
         height in 144..32767,
       do: :ok,
       else: {:error, {:unsupported_display_size, {width, height}}}
  end

  defp validate_scene(:basic_ops, display) do
    if {display[:width], display[:height]} == {800, 480},
      do: :ok,
      else: {:error, {:demo_requires_display, 800, 480}}
  end

  defp start_scene(demo, display, state) do
    case stop_scene(state) do
      {:ok, state} ->
        activate(demo, display, state)

      {error, state} ->
        {error, state}
    end
  end

  defp activate(:api_demo, _display, state) do
    result =
      safe(fn ->
        with width when is_integer(width) <- LovyanGFX.width(),
             height when is_integer(height) <- LovyanGFX.height(),
             {:ok, commands} <- SampleApp.ApiDemo.commands(width, height) do
          LovyanGFX.render(commands)
        end
      end)

    # 静止画なのでタイマーもタッチ切替も追加しない。次の IEx 操作で切り替える。
    {result, state}
  end

  defp activate({:visual_check, page}, _display, state) do
    alias SampleApp.VisualChecks, as: Visual

    result =
      safe(fn ->
        with r0 when is_integer(r0) <- LovyanGFX.rotation(),
             w0 when is_integer(w0) <- LovyanGFX.width(),
             h0 when is_integer(h0) <- LovyanGFX.height() do
          r = Visual.rotation(page)
          expected = if rem(r, 2) == rem(r0, 2), do: {w0, h0}, else: {h0, w0}

          try do
            with :ok <- LovyanGFX.set_rotation(r),
                 ^r <- LovyanGFX.rotation(),
                 {w, h} <- {LovyanGFX.width(), LovyanGFX.height()},
                 :ok <- check_visual_dimensions(expected, {w, h}),
                 {:ok, commands} <- Visual.commands(page, w, h) do
              LovyanGFX.render(commands)
            else
              error -> {:error, {:visual_page_failed, page, error}}
            end
          after
            :ok = LovyanGFX.set_rotation(r0)
          end
        end
      end)

    # 途中失敗時は専用デモの残存スプライトも解放する。
    if result != :ok, do: safe(&LovyanGFX.close/0)
    {result, state}
  end

  defp activate(:moving_icons, display, state) do
    result =
      safe(fn ->
        case MovingIcons.start(display) do
          status when status in [:ok, :already_started] -> :ok
          error -> error
        end
      end)

    if result == :ok do
      {:ok, %{state | scene: :moving_icons}}
    else
      {result, state}
    end
  end

  defp activate(:basic_ops, _display, state) do
    result =
      safe(fn ->
        with :ok <- BasicOps.create(),
             :ok <- BasicOps.draw_static(),
             do: BasicOps.draw(0)
      end)

    if result == :ok do
      state = %{state | scene: :basic_ops, generation: make_ref(), frame: 0}
      {:ok, schedule(state, BasicOps.interval())}
    else
      _ = safe(&BasicOps.delete/0)
      {result, state}
    end
  end

  defp stop_scene(state) do
    if state.timer, do: Process.cancel_timer(state.timer)
    state = %{state | timer: nil, generation: nil}

    result =
      safe(fn ->
        with :ok <- MovingIcons.stop() do
          if state.scene == :basic_ops, do: BasicOps.delete(), else: :ok
        end
      end)

    if result == :ok do
      {:ok, %{state | scene: :idle}}
    else
      {result, state}
    end
  end

  defp schedule(state, delay) do
    %{state | timer: Process.send_after(self(), {:tick, state.generation}, delay)}
  end

  defp safe(fun) do
    fun.()
  rescue
    exception ->
      Logger.error(Exception.format(:error, exception, __STACKTRACE__))
      {:error, {:demo_exception, Exception.message(exception)}}
  catch
    :exit, reason -> {:error, {:demo_exit, reason}}
  end

  defp prepare_console do
    if Application.get_env(:sample_app, :detach_framebuffer_console, false) do
      Framebuffer.detach_console()
    else
      :ok
    end
  end

  defp wait_for_framebuffer(display) do
    case Application.get_env(:sample_app, :framebuffer_wait_ms) do
      nil -> :ok
      timeout -> Framebuffer.wait(Keyword.fetch!(display, :framebuffer), timeout)
    end
  end

  defp check_dimensions(display) do
    expected = {Keyword.fetch!(display, :width), Keyword.fetch!(display, :height)}
    actual = {LovyanGFX.width(), LovyanGFX.height()}

    if expected == actual do
      :ok
    else
      {:error, {:unexpected_display_size, expected, actual}}
    end
  end

  defp check_visual_dimensions(expected, expected), do: :ok

  defp check_visual_dimensions(expected, actual),
    do: {:error, {:unexpected_display_size, expected, actual}}
end
