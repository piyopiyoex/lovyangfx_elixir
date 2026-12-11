# 変更履歴

## v0.1.0 - 2026-12-11

LovyanGFX Elixir の初回公開版です。Elixir から Linux framebuffer を利用して描画する API と、Nerves 向け Quickstart を提供します。

### 主な機能

- `LovyanGFX.init/1`、`render/1,2`、`display/0`、`close/0` による明示的な表示デバイス管理。
- 図形、文字、画像、スプライトの描画。
- RGB565 画像転送とスプライトの回転・拡大縮小。
- ASCII フォントと日本語フォント。
- 直接描画と buffered RGB565 framebuffer モード。
- NullBackend による、表示デバイスを使わない開発・テスト。
- Raspberry Pi 3 向け Nerves Quickstart。BasicOps、MovingIcons、タッチ操作、IEx からの操作、OTA 更新を含みます。

### 修正

- direct BGRA32 framebuffer への低色深度スプライト転送を修正。
- RGB332 と RGB565 の framebuffer 転送で色順・画素値を修正。
- framebuffer の stride、offset、clipping、回転を考慮した転送を改善。

### 検証環境

- Raspberry Pi 3 / 公式 7 インチ DSI ディスプレイ（800 × 480）。
- ホストテスト、Nerves Quickstart テスト、ARMv7 NIF / firmware のビルドと OTA。
- Raspberry Pi 4、SHARP Brain、その他の framebuffer 構成は実機未検証です。