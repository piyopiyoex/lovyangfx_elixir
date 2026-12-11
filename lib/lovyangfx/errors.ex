# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Errors do
  @moduledoc "API のエラー理由を利用者向けの文字列に変換します。"

  def format_error(:not_initialized), do: "display is not initialized"
  def format_error(:already_initialized), do: "display is already initialized"
  def format_error(:resource_busy), do: "resource is busy"
  def format_error(:out_of_memory), do: "out of memory"

  def format_error({:invalid_commands, value}), do: "invalid commands #{inspect(value)}"
  def format_error({:invalid_command, value}), do: "invalid command #{inspect(value)}"
  def format_error({:invalid_options, value}), do: "invalid options #{inspect(value)}"
  def format_error({:invalid_color, value}), do: "invalid color #{inspect(value)}"
  def format_error({:invalid_font, value}), do: "invalid font #{inspect(value)}"
  def format_error({:invalid_text_datum, value}), do: "invalid text datum #{inspect(value)}"
  def format_error({:invalid_target, value}), do: "invalid target #{inspect(value)}"
  def format_error({:invalid_rotation, value}), do: "invalid rotation #{inspect(value)}"
  def format_error({:sprite_not_found, value}), do: "sprite not found #{inspect(value)}"
  def format_error({:sprite_already_exists, value}), do: "sprite already exists #{inspect(value)}"
  def format_error({:sprite_in_use, value}), do: "sprite is in use #{inspect(value)}"

  def format_error({:invalid_sprite_transfer, value}),
    do: "invalid sprite transfer #{inspect(value)}"

  def format_error({:unsupported_font, value}), do: "unsupported font #{inspect(value)}"
  def format_error({:unsupported_operation, value}), do: "unsupported operation #{inspect(value)}"

  def format_error({:native_error, reason}), do: "native error: #{inspect(reason)}"

  def format_error({:command_failed, index, operation, reason}) do
    "command #{index} #{inspect(operation)} failed: #{format_error(reason)}"
  end

  def format_error(other), do: inspect(other)
end
