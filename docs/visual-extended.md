# 表示確認デモ: 回転・色深度・変形

`SampleApp.CommonVisualExtended` は、回転、スプライトの色深度、座標変換と透過キーを画面で確認するためのデモです。専用画面で実行し、スプライト ID 1 と 2 は他の用途と同時に使用しないでください。

| ページ | 期待する表示 |
| --- | --- |
| R0〜R7 | 四隅の赤・緑・青・黄のマーカー、枠、文字、矢印が回転・反転する。 |
| D1、D2、D4、D8 | 低色深度スプライトの直接転送と合成結果を比較する。 |
| D16、D24 | RGB565 / RGB888 の色表示を確認する。 |
| T | 透過キー、回転、拡大縮小の結果を確認する。 |

API の戻り値が `:ok` であることと、画面に期待どおり表示されることは別々に確認してください。全ページを確認する場合は、一つずつ実行して表示に不一致がないことを確認します。

## Raspberry Pi 3 で確認する

Quickstart の firmware を構築してデバイスへ書き込んだ後、SSH で IEx に接続します。

```elixir
SampleApp.CommonVisualExtended.pages()

SampleApp.common_visual_extended({:rotation, 0})
SampleApp.common_visual_extended({:rotation, 7})
SampleApp.common_visual_extended({:depth, 1})
SampleApp.common_visual_extended({:depth, 24})
SampleApp.common_visual_extended(:transform)
```

全15ページを個別に確認する場合:

```elixir
for page <- SampleApp.CommonVisualExtended.pages() do
  IO.inspect({page, SampleApp.common_visual_extended(page)})
  Process.sleep(5_000)
end
```

最後に既定のデモへ戻します。

```elixir
SampleApp.basic_ops()
```

このデモは表示確認用です。全ての framebuffer 形式、全ての画面サイズ、全てのハードウェアで同じ結果になることを保証するものではありません。