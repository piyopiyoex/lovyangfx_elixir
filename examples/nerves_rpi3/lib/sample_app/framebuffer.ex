# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.Framebuffer do
  @moduledoc false

  @doc "Detach Linux framebuffer consoles before drawing to a dedicated display."
  def detach_console do
    "/sys/class/vtconsole/vtcon*"
    |> Path.wildcard()
    |> Enum.reduce_while(:ok, fn console, :ok ->
      case detach_if_framebuffer(console) do
        :ok -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, {:framebuffer_console, console, reason}}}
      end
    end)
  end

  defp detach_if_framebuffer(console) do
    with {:ok, name} <- File.read(Path.join(console, "name")) do
      if String.contains?(name, "frame buffer") do
        bind = Path.join(console, "bind")

        with {:ok, state} <- File.read(bind) do
          if String.trim(state) == "0", do: :ok, else: File.write(bind, "0")
        end
      else
        :ok
      end
    end
  end

  @doc "Wait for a framebuffer path without indefinitely blocking boot."
  def wait(path, timeout_ms) when is_integer(timeout_ms) and timeout_ms >= 0 do
    deadline = System.monotonic_time(:millisecond) + timeout_ms
    wait_until(path, deadline)
  end

  defp wait_until(path, deadline) do
    remaining = deadline - System.monotonic_time(:millisecond)

    cond do
      File.exists?(path) ->
        :ok

      remaining <= 0 ->
        {:error, {:framebuffer_not_ready, path}}

      true ->
        Process.sleep(min(100, remaining))
        wait_until(path, deadline)
    end
  end
end
