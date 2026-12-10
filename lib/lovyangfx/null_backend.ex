defmodule LovyanGFX.NullBackend do
  @moduledoc """
  Non-rendering backend for local development and IEx exploration.

  This backend implements the same rendering interface as the native backend, but it
  does not load the NIF or touch a framebuffer. It records the latest calls so
  developers can inspect the command flow from local IEx.
  """

  @behaviour LovyanGFX.Backend

  @state_key :null_backend_state

  @empty_state %{
    started?: false,
    options: nil,
    commands: [],
    rotation: 0,
    presentations: 0,
    moving_icons_started?: false,
    moving_icons_options: nil,
    moving_icons_status: nil,
    moving_icons_touch: nil
  }

  @impl true
  def start(opts) do
    if state().started? do
      :already_started
    else
      update_state(%{@empty_state | started?: true, options: opts})
      maybe_echo(:start, opts)
      :ok
    end
  end

  @impl true
  def close do
    if state().moving_icons_started?, do: {:error, :resource_busy}, else: reset()
  end

  @impl true
  def render(commands), do: render(commands, true)

  @impl true
  def render(commands, display?) do
    current = state()

    cond do
      current.moving_icons_started? ->
        {:error, :resource_busy}

      not current.started? ->
        {:error, :not_initialized}

      commands == [] ->
        :ok

      true ->
        explicit = Enum.count(commands, &(&1 == {:display}))
        automatic = if display? and List.last(commands) != {:display}, do: 1, else: 0

        rotation =
          Enum.reduce(commands, current.rotation, fn
            {:set_rotation, value}, _ -> value
            _, value -> value
          end)

        update_state(%{
          current
          | commands: current.commands ++ commands,
            rotation: rotation,
            presentations: current.presentations + explicit + automatic
        })

        maybe_echo(:render, commands)
        :ok
    end
  end

  @impl true
  def width, do: dimension(:width)

  @impl true
  def height, do: dimension(:height)

  defp dimension(axis) do
    current = state()

    if current.started? do
      axis =
        if rem(current.rotation, 2) == 1,
          do: if(axis == :width, do: :height, else: :width),
          else: axis

      Keyword.fetch!(current.options, axis)
    else
      {:error, :not_initialized}
    end
  end

  @impl true
  def rotation do
    current = state()
    if current.started?, do: current.rotation, else: {:error, :not_initialized}
  end

  @impl true
  def moving_icons_start(opts) do
    update_state(fn state ->
      state
      |> Map.put(:started?, true)
      |> Map.put(:options, state.options || opts)
      |> Map.put(:moving_icons_started?, true)
      |> Map.put(:moving_icons_options, opts)
    end)

    maybe_echo(:moving_icons_start, opts)
    :ok
  end

  @impl true
  def moving_icons_timings do
    %{
      backend: :null,
      fps: 0,
      frame_ms: 0,
      started?: Map.get(state(), :moving_icons_started?, false)
    }
  end

  @impl true
  def moving_icons_set_status(text) do
    update_state(&Map.put(&1, :moving_icons_status, text))
    maybe_echo(:moving_icons_set_status, text)
    :ok
  end

  @impl true
  def moving_icons_set_touch(text) do
    update_state(&Map.put(&1, :moving_icons_touch, text))
    maybe_echo(:moving_icons_set_touch, text)
    :ok
  end

  @impl true
  def moving_icons_stop do
    update_state(&Map.put(&1, :moving_icons_started?, false))
    maybe_echo(:moving_icons_stop, :ok)
    :ok
  end

  @doc "Return the recorded null-backend state. Useful from local IEx."
  def state do
    Application.get_env(:lovyangfx_elixir, @state_key, @empty_state)
  end

  @doc "Clear the recorded null-backend state. Useful between local IEx trials."
  def reset do
    Application.put_env(:lovyangfx_elixir, @state_key, @empty_state)
    :ok
  end

  defp update_state(new_state) when is_map(new_state) do
    Application.put_env(:lovyangfx_elixir, @state_key, new_state)
  end

  defp update_state(fun) when is_function(fun, 1) do
    state()
    |> fun.()
    |> update_state()
  end

  defp maybe_echo(label, value) do
    if Application.get_env(:lovyangfx_elixir, :null_backend_echo, false) do
      IO.inspect(value, label: "LovyanGFX.NullBackend.#{label}")
    end
  end
end
