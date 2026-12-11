# 実装・検証状況

この文書はメンテナー向けの進捗記録です。利用者向けの説明は [API ガイド](api-guide.md) と [API リファレンス](api-reference.md) を参照してください。

## 実装済み

- 表示デバイスの初期化、描画命令の実行、画面反映、終了処理。
- RGB565 / RGB888 の色指定、文字基準位置、フォント切り替え。
- 図形、文字、画像、スプライトの描画。
- スプライトのターゲット選択、透過キー、回転・拡大縮小。
- direct / buffered RGB565 framebuffer backend。
- NullBackend と Raspberry Pi 3 向け Nerves Quickstart。

## 検証済み

| 項目 | 結果 |
| --- | --- |
| ライブラリのホストテスト | 66件成功、実機専用4件除外 |
| Quickstart のホストテスト | 26件成功 |
| 日本語フォント | 最小保証文字集合464文字の収録を確認 |
| Raspberry Pi 3 / 公式7インチ DSI | D1/D2/D4/D8/D16/D24、R0〜R7、変形デモを確認 |
| 既存デモ | BasicOps → MovingIcons → BasicOps の切り替えを確認 |
| ARMv7 NIF / firmware | ビルドと OTA を確認 |
| firmware | Valid (A)、検証前後で boot ID が一致 |

## 未検証・継続課題

- Raspberry Pi 4、SHARP Brain、その他の framebuffer 構成での実機動作。
- すべての framebuffer pixel format、全入力境界、全デバイスでの描画結果。
- 長時間稼働、メモリ負荷、描画性能の継続測定。
- 日本語フォントの最小保証文字集合外にある文字の描画。

関連 Issue: [#14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14)。
