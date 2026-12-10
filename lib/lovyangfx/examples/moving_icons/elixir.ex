defmodule LovyanGFX.Examples.MovingIcons.Elixir do
  @moduledoc """
  公開 render API による MovingIcons の実験的な参照デモ。

  初期化済みの画面を専有して実行する。ネイティブ版とは同時に実行しない。
  有限実行は run(frames: 60) とする。終了時に所有するスプライトを解放する。
  """

  alias LovyanGFX.Examples.MovingIcons.{Reference, ReferenceAssets}

  def run(opts \\ []) do
    adapter = %{
      create: fn id, w, h ->
        LovyanGFX.render([{:create_sprite, name(id), w, h, 16}], display: false)
      end,
      delete: fn id ->
        LovyanGFX.render([{:delete_sprite, name(id)}], display: false)
      end,
      load: fn id ->
        LovyanGFX.render(
          [
            {:target, name(id)},
            {:set_swap_bytes, true},
            {:push_rgb565, 0, 0, 32, 32, ReferenceAssets.icon(id)},
            {:set_swap_bytes, false},
            {:set_pivot, 16, 16}
          ],
          display: false
        )
      end,
      render: fn commands, present? ->
        LovyanGFX.render(Enum.map(commands, &translate/1), display: present?)
      end,
      allocation_error?: &(&1 == :create_sprite_failed),
      yield: fn -> Process.sleep(1) end
    }

    Reference.run(adapter, LovyanGFX.width(), LovyanGFX.height(), opts)
  end

  # 整数スプライト ID が共通化されるまでは衝突しにくい予約名を使用する。
  defp name(id), do: elem({:moving_icons_info, :moving_icons_alert, :moving_icons_close,
                           :moving_icons_strip_a, :moving_icons_strip_b}, id - 1)
  defp translate({:target, :screen}), do: {:target, :screen}
  defp translate({:target, id}), do: {:target, name(id)}
  defp translate({:set_font, :ascii}), do: {:set_font, :font0}
  defp translate({:push_sprite, id, x, y}), do: {:push_sprite, name(id), x, y}

  defp translate({:push_rotate_zoom, id, x, y, angle, zx, zy, key}),
    do: {:push_rotate_zoom, name(id), x, y, angle, zx, zy, key}

  defp translate(command), do: command
end
