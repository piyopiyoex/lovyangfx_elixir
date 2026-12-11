# 実装・検証状況

この文書はメンテナー向けの簡潔な状況記録です。利用者向けの説明は [API ガイド](api-guide.md) と [API リファレンス](reference.md) を参照してください。

## 実装・検証済み

- 描画 API、ライフサイクル、色、文字、フォント、画像、スプライト。
- direct / buffered RGB565 framebuffer backend。
- Raspberry Pi 3 / 公式7インチ DSI で回転8方向、色深度6種類、座標変換、低色深度転送を確認。
- BasicOps → MovingIcons → BasicOps の切り替えを確認。
- ライブラリ66件、Quickstart 26件のホストテスト成功（実機専用4件は除外）。
- 日本語フォントの最小保証文字集合464文字の収録チェック。
- ARMv7 NIF / firmware のビルド、OTA 更新、firmware validation。

## 継続課題

- Raspberry Pi 4、SHARP Brain、別 framebuffer 構成での実機確認。
- 全入力境界・全 pixel format の網羅検証。
- 長時間稼働、メモリ負荷、性能測定。
- 最小保証文字集合外の文字の描画挙動。

詳細は [LovyanGFX Elixir の追加実機検証 Issue #14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14) と [AtomLGFX の追加検証 Issue](https://github.com/piyopiyoex/atomlgfx/issues) を参照してください。
