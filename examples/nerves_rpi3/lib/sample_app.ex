defmodule SampleApp do
  @moduledoc "Draws a static test pattern at boot and on demand from IEx."

  require Logger

  def draw do
    display = Application.fetch_env!(:sample_app, :display)

    with status when status in [:ok, :already_started] <- LovyanGFX.start(display),
         :ok <- LovyanGFX.render(pattern()) do
      Logger.info("LovyanGFX test pattern rendered")
      :ok
    else
      error ->
        Logger.error("LovyanGFX test pattern failed: #{inspect(error)}")
        error
    end
  end

  defp pattern do
    [
      {:fill_screen, :black},
      {:set_text_color, :white},
      {:set_cursor, 16, 16},
      {:println, "LovyanGFX on Nerves"},
      {:fill_rect, 16, 48, 80, 64, :red},
      {:fill_rect, 104, 48, 80, 64, :green},
      {:fill_rect, 192, 48, 80, 64, :blue}
    ]
  end
end
