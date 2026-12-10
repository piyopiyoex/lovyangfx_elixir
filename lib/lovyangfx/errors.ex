defmodule LovyanGFX.Errors do
  @moduledoc "共通 API のエラー理由を利用者向けの文字列に変換します。"

  def format_error(:not_initialized), do: "display is not initialized"
  def format_error(:already_initialized), do: "display is already initialized"
  def format_error(:resource_busy), do: "display resource is busy"
  def format_error(:out_of_memory), do: "out of memory"

  def format_error({:native_error, reason}), do: "native error: #{inspect(reason)}"

  def format_error({:command_failed, index, operation, reason}) do
    "command #{index} #{inspect(operation)} failed: #{format_error(reason)}"
  end

  def format_error(other), do: inspect(other)
end
