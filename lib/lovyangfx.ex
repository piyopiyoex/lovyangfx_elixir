defmodule LovyanGFX do
  @moduledoc """
  Elixir API for LovyanGFX framebuffer rendering.

  The consuming application must prepare the framebuffer device before calling
  `init/1`. For example, a Nerves app should load the display drivers, wait for
  `/dev/fb0`, and detach the framebuffer console if needed.
  """

  @doc """
  Initialize the LovyanGFX framebuffer target.

  Options:

    * `:width` - framebuffer width. Defaults to `800`.
    * `:height` - framebuffer height. Defaults to `480`.
    * `:framebuffer` - framebuffer device path. Defaults to `/dev/fb0`.
    * `:framebuffer_mode` - presentation mode. `:direct` keeps the existing
      `Panel_fb` behavior. `:buffered_rgb565` renders to a full-frame RGB565
      sprite and copies it to the Linux framebuffer. Defaults to `:direct`.
    * `:swap_bytes` - byte-swap each RGB565 pixel while presenting a buffered
      frame. Defaults to `false`. This is intended for framebuffer devices whose
      byte order differs from LovyanGFX's sprite buffer.
    * `:output_rotation` - rotate the completed frame during framebuffer output.
      Defaults to `0`. Use `180` with `:buffered_rgb565` to rotate the output
      180 degrees. Drawing coordinates, dimensions, and `rotation/0` are
      controlled by the drawing target and `{:set_rotation, index}`.
  """
  @deprecated "Use init/0 or init/1 instead"
  def start(opts \\ []) do
    with {:ok, normalized_opts} <- LovyanGFX.Options.normalize_display(opts) do
      LovyanGFX.Backend.impl().start(normalized_opts)
    end
  end

  @doc "Initialize the display explicitly; repeated initialization returns an error."
  def init(opts \\ []) do
    case normalize_init_options(opts) do
      {:ok, normalized} ->
        case LovyanGFX.Backend.impl().start(normalized) do
          :already_started -> {:error, :already_initialized}
          result -> normalize_result(result)
        end

      {:error, _} ->
        {:error, {:invalid_options, opts}}
    end
  end

  @doc "Release the display and its sprites. Closing an already closed display is a no-op."
  def close do
    backend = LovyanGFX.Backend.impl()

    if Code.ensure_loaded?(backend) and function_exported?(backend, :close, 0),
      do: normalize_result(backend.close()),
      else: {:error, {:unsupported_operation, :close}}
  end

  @doc """
  Render a command list. By default a nonempty list is presented after its
  last command unless that command is already :display. Use display: false
  to suppress automatic presentation, not explicit display commands.
  """
  def render(commands, opts \\ []) do
    with {:ok, display?} <- render_options(opts),
         :ok <- validate_sprite_commands(commands),
         {:ok, normalized} <- normalize_commands(commands) do
      backend = LovyanGFX.Backend.impl()

      result =
        if display? do
          backend.render(normalized)
        else
          if Code.ensure_loaded?(backend) and function_exported?(backend, :render, 2),
            do: backend.render(normalized, false),
            else: {:error, {:unsupported_operation, :render_display_option}}
        end

      normalize_result(result)
    end
  end

  @doc "Explicitly present the screen."
  def display, do: render([:display], display: false)

  @doc "Return the current display width, or an initialization error."
  def width, do: normalize_result(LovyanGFX.Backend.impl().width())

  @doc "Return the current display height, or an initialization error."
  def height, do: normalize_result(LovyanGFX.Backend.impl().height())

  @doc "Return the current rotation index, or an initialization error."
  def rotation, do: normalize_result(LovyanGFX.Backend.impl().rotation())

  @doc "Set the screen rotation (0..7), without automatic presentation."
  def set_rotation(rotation) when is_integer(rotation) and rotation in 0..7,
    do: render([{:set_rotation, rotation}], display: false)

  def set_rotation(rotation), do: {:error, {:invalid_rotation, rotation}}

  defp normalize_init_options(opts) when is_list(opts) do
    allowed = [:width, :height, :framebuffer, :framebuffer_mode, :swap_bytes, :output_rotation]

    if Keyword.keyword?(opts) and Enum.all?(Keyword.keys(opts), &(&1 in allowed)) do
      LovyanGFX.Options.normalize_display(opts)
    else
      {:error, :invalid_options}
    end
  end

  defp normalize_init_options(_opts), do: {:error, :invalid_options}

  defp render_options(opts) when is_list(opts) do
    if Keyword.keyword?(opts) and Keyword.keys(opts) in [[], [:display]] do
      case Keyword.get(opts, :display, true) do
        value when is_boolean(value) -> {:ok, value}
        _ -> {:error, {:invalid_options, opts}}
      end
    else
      {:error, {:invalid_options, opts}}
    end
  end

  defp render_options(opts), do: {:error, {:invalid_options, opts}}

  defp validate_sprite_commands(commands) when is_list(commands),
    do: LovyanGFX.SpriteTarget.validate(commands)

  defp validate_sprite_commands(commands), do: {:error, {:invalid_commands, commands}}

  defp normalize_commands(commands) when is_list(commands),
    do: normalize_commands(commands, [])

  defp normalize_commands([], acc), do: {:ok, Enum.reverse(acc)}

  defp normalize_commands([command | rest], acc) do
    case LovyanGFX.Command.normalize([command]) do
      {:ok, [normalized]} ->
        normalize_commands(rest, [normalized | acc])

      {:error, {kind, _}} = error
      when kind in [:invalid_color, :invalid_font, :invalid_text_datum] ->
        error

      {:error, {:invalid_sprite_name, id}}
      when is_tuple(command) and elem(command, 0) == :target ->
        {:error, {:invalid_target, id}}

      {:error, _} ->
        {:error, {:invalid_command, command}}
    end
  end

  defp normalize_commands(invalid, _acc), do: {:error, {:invalid_commands, invalid}}

  defp normalize_result(:ok), do: :ok
  defp normalize_result(value) when is_integer(value), do: value

  defp normalize_result({:error, reason} = error)
       when reason in [:not_initialized, :already_initialized, :resource_busy, :out_of_memory],
       do: error

  defp normalize_result({:error, {kind, _}} = error)
       when kind in [
              :unsupported_operation,
              :sprite_not_found,
              :sprite_already_exists,
              :sprite_in_use,
              :invalid_sprite_transfer,
              :unsupported_font,
              :native_error
            ],
       do: error

  defp normalize_result({:error, :display_not_initialized}), do: {:error, :not_initialized}
  defp normalize_result({:error, :moving_icons_running}), do: {:error, :resource_busy}
  defp normalize_result({:error, reason}), do: {:error, {:native_error, reason}}
  defp normalize_result(other), do: {:error, {:native_error, other}}

  @doc "Seconds since kernel boot at which the MovingIcons demo started."
  def timings, do: LovyanGFX.Examples.MovingIcons.timings()

  @doc "Set the system-info text shown by the MovingIcons demo."
  def set_status(text) when is_binary(text), do: LovyanGFX.Examples.MovingIcons.set_status(text)

  @doc "Set the touch-info text shown by the MovingIcons demo."
  def set_touch(text) when is_binary(text), do: LovyanGFX.Examples.MovingIcons.set_touch(text)
end
