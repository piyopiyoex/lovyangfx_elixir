# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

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
    sprites: %{},
    text_style: %{font: :ascii, size: {1, 1}},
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
        execute_commands(commands, current, :screen, display?)
    end
  end

  defp execute_commands([], current, _target, auto_display?) do
    state =
      if auto_display?, do: %{current | presentations: current.presentations + 1}, else: current

    update_state(state)
    :ok
  end

  defp execute_commands([command | rest], current, target, auto_display?) do
    case execute_command(command, current, target) do
      {:ok, next, next_target} ->
        next = %{next | commands: next.commands ++ [command]}

        execute_commands(
          rest,
          next,
          next_target,
          auto_display? and (rest != [] or command != {:display})
        )

      {:error, _} = error ->
        # Record the successful prefix. No rollback and no automatic presentation.
        update_state(current)
        error
    end
  end

  defp execute_command({:create_sprite, id, w, h}, state, target),
    do: create_sprite(id, w, h, 16, state, target)

  defp execute_command({:create_sprite, id, w, h, depth}, state, target),
    do: create_sprite(id, w, h, depth, state, target)

  defp execute_command({:delete_sprite, id}, state, target) do
    key = LovyanGFX.SpriteTarget.key(id)

    cond do
      key == target -> {:error, {:sprite_in_use, id}}
      not Map.has_key?(state.sprites, key) -> {:error, {:sprite_not_found, id}}
      true -> {:ok, %{state | sprites: Map.delete(state.sprites, key)}, target}
    end
  end

  defp execute_command({:target, id}, state, _target) do
    key = LovyanGFX.SpriteTarget.key(id)

    if key == :screen or Map.has_key?(state.sprites, key),
      do: {:ok, state, key},
      else: {:error, {:sprite_not_found, id}}
  end

  defp execute_command(command, state, target)
       when is_tuple(command) and tuple_size(command) >= 2 and
              elem(command, 0) in [:push_sprite, :push_sprite_with_key_color, :push_rotate_zoom] do
    id = elem(command, 1)
    key = LovyanGFX.SpriteTarget.key(id)

    cond do
      key == target or key in [:screen, :invalid] -> {:error, {:invalid_sprite_transfer, id}}
      not Map.has_key?(state.sprites, key) -> {:error, {:sprite_not_found, id}}
      true -> {:ok, state, target}
    end
  end

  defp execute_command({:set_rotation, value}, state, :screen),
    do: {:ok, %{state | rotation: value}, :screen}

  defp execute_command({:set_rotation, value}, state, target) do
    sprites = Map.update!(state.sprites, target, &Map.put(&1, :rotation, value))
    {:ok, %{state | sprites: sprites}, target}
  end

  defp execute_command({:set_font, font}, state, target),
    do: update_text_style(state, target, :font, font)

  defp execute_command({:set_text_size, size}, state, target),
    do: update_text_style(state, target, :size, {size, size})

  defp execute_command({:set_text_size, sx, sy}, state, target),
    do: update_text_style(state, target, :size, {sx, sy})

  defp execute_command({:set_text_color, fg}, state, target),
    do: update_text_style(state, target, :colors, {fg, fg})

  defp execute_command({:set_text_color, fg, bg}, state, target),
    do: update_text_style(state, target, :colors, {fg, bg})

  defp execute_command({:set_text_datum, datum}, state, target),
    do: update_text_style(state, target, :datum, datum)

  defp execute_command({:set_cursor, x, y}, state, target),
    do: update_text_style(state, target, :cursor, {x, y})

  defp execute_command({:display}, state, target),
    do: {:ok, %{state | presentations: state.presentations + 1}, target}

  defp execute_command(_command, state, target), do: {:ok, state, target}

  defp update_text_style(state, :screen, key, value),
    do: {:ok, %{state | text_style: Map.put(state.text_style, key, value)}, :screen}

  defp update_text_style(state, target, key, value) do
    sprites =
      Map.update!(state.sprites, target, fn sprite ->
        Map.update!(sprite, :text_style, &Map.put(&1, key, value))
      end)

    {:ok, %{state | sprites: sprites}, target}
  end

  defp create_sprite(id, w, h, depth, state, target) do
    key = LovyanGFX.SpriteTarget.key(id)

    cond do
      key in [:screen, :invalid] ->
        {:error, {:invalid_target, id}}

      Map.has_key?(state.sprites, key) ->
        {:error, {:sprite_already_exists, id}}

      true ->
        sprite = %{
          width: w,
          height: h,
          depth: depth,
          rotation: 0,
          text_style: %{font: :ascii, size: {1, 1}}
        }

        {:ok, %{state | sprites: Map.put(state.sprites, key, sprite)}, target}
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
