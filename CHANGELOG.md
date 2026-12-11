# 変更履歴

## 未リリース

## v0.1.0 - 2026-12-11

LovyanGFX Elixir の初回公開版です。Linux framebuffer を Elixir から利用する NIF ラッパーと、Nerves 向け Quickstart を提供します。

### 追加

- AtomLGFX と共通の描画 facade `LovyanGFX.init/1`、`render/1,2`、`display/0`、`close/0` を追加。
- 色、文字基準位置、スプライトのターゲット選択、フォント切替、little-endian RGB565 画像転送の共通 API を追加。
- Raspberry Pi 3 向け Nerves Quickstart に BasicOps / MovingIcons のデモ、タッチ操作、IEx からの切り替えを追加。
- NullBackend、共通 API ガイド、移行ガイド、API 仕様、フォント coverage の資料を追加。

### 変更

- 新規コードでは明示的な `init` / `close` を使用します。従来の `start/0,1` は互換 API として維持します。
- 共通スプライト ID は整数 1..254 とし、各 `render` は `:screen` から開始します。名前付き ID などの既存拡張は維持します。
- 共通の `push_rgb565` は little-endian RGB565、行優先、行間 padding なしの入力形式です。従来の `push_image` は従来の形式を維持します。
- buffered RGB565 framebuffer mode では stride、byte order、画面出力の回転を設定できます。

### 修正

- direct BGRA32 framebuffer への低色深度スプライト転送で、不足していたパレット変換 callback と RGB332 の色変換を修正。
- RGB565 sprite の direct framebuffer 転送で、byte order、stride、offset、clipping、回転を考慮するよう修正。

### 検証済み環境

- Raspberry Pi 3 / 公式7インチ DSI ディスプレイ（800 × 480）で、共通描画、回転、色深度、BasicOps / MovingIcons の切り替えを確認。
- ホストテスト、Nerves Quickstart テスト、ARMv7 NIF / firmware build、OTA を確認。
- Pi 4、SHARP Brain、その他の framebuffer 構成はこのリリースでは実機検証していません。
