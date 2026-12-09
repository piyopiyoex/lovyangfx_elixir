defmodule SampleApp do
  @moduledoc "Draws a LovyanGFX showcase at boot and on demand from IEx."

  require Logger

  def draw do
    display = Application.fetch_env!(:sample_app, :display)

    with status when status in [:ok, :already_started] <- LovyanGFX.start(display),
         :ok <- LovyanGFX.render(pattern()) do
      Logger.info("LovyanGFX showcase rendered")
      :ok
    else
      error ->
        Logger.error("LovyanGFX showcase failed: #{inspect(error)}")
        error
    end
  end

  defp pattern do
    [
      {:fill_screen, {:rgb, 9, 18, 32}},
      {:fill_round_rect, 28, 28, 744, 424, 18, {:rgb, 17, 32, 51}},
      {:fill_rect, 56, 59, 5, 68, {:rgb, 47, 219, 195}},
      {:set_text_color, {:rgb, 128, 224, 210}},
      {:draw_string, "RASPBERRY PI 3  /  NERVES", 80, 60, :font2},
      {:set_text_color, :white},
      {:draw_string, "LovyanGFX", 80, 85, :font4},
      {:set_text_color, {:rgb, 168, 188, 205}},
      {:draw_string, "Drawing pixels with Elixir", 80, 127, :font2},
      {:draw_line, 56, 171, 744, 171, {:rgb, 53, 75, 94}},
      {:fill_round_rect, 56, 198, 318, 190, 12, {:rgb, 23, 45, 65}},
      {:set_text_color, {:rgb, 128, 224, 210}},
      {:draw_string, "COLOR & SHAPES", 78, 218, :font2},
      {:fill_circle, 128, 300, 35, {:rgb, 255, 109, 109}},
      {:fill_round_rect, 181, 265, 70, 70, 12, {:rgb, 255, 197, 87}},
      {:fill_triangle, 289, 264, 326, 334, 252, 334, {:rgb, 47, 219, 195}},
      {:fill_round_rect, 398, 198, 346, 190, 12, {:rgb, 23, 45, 65}},
      {:set_text_color, {:rgb, 128, 224, 210}},
      {:draw_string, "DISPLAY READY", 420, 218, :font2},
      {:draw_circle, 453, 294, 29, {:rgb, 47, 219, 195}},
      {:draw_line, 439, 294, 449, 304, {:rgb, 47, 219, 195}},
      {:draw_line, 449, 304, 467, 282, {:rgb, 47, 219, 195}},
      {:set_text_color, :white},
      {:draw_string, "Hello, Nerves!", 499, 276, :font4},
      {:set_text_color, {:rgb, 168, 188, 205}},
      {:draw_string, "Framebuffer graphics from Elixir", 420, 343, :font2},
      {:set_text_color, {:rgb, 119, 146, 163}},
      {:draw_string, "LOVYANGFX 1.3.1", 56, 411, :font2},
      {:draw_string, "SHAPES  /  TEXT  /  COLOR", 513, 411, :font2}
    ]
  end
end
