# 16-bit RGB565 framebuffer における MovingIcons の色修正

- 日付: 2026-12-15
- 対象: Raspberry Pi 3 / Nerves / LovyanGFX Elixir
- 状態: 修正・実機確認済み

## 原因

同一アプリ・同一実機で比較した結果、v2.1.0-dsi-media.0 は 32-bit BGRA framebuffer、v2.2.5-dsi-media.0 は 16-bit RGB565 framebuffer を使用していた。MovingIcons の専用 blit は 32-bit BGRA にのみ対応しており、v2.2.5 では LovyanGFX の汎用 pushSprite 経路に切り替わってアイコンが白っぽくなった。

この調査で汎用経路の色変換内部のどの段階が問題かまでは特定していない。16-bit framebuffer に対して RGB565 pixel を明示的に書き込む経路を追加して回避した。

## 修正内容

- 標準の packed truecolor RGB565 bitfield を報告する direct framebuffer を検査する。画面サイズ、virtual size、row stride、offset、mapping 範囲も検証する。
- 条件に合う framebuffer では sprite の RGB565 pixel を framebuffer の row stride に沿って RGB565 little-endian で書き込む。
- 既存の 32-bit BGRA 経路を維持する。未対応の pixel format や回転では既存の pushSprite fallback を使う。
- 16-bit framebuffer fixture と MovingIcons の色回帰検査を追加する。黒背景、赤・黄・青の色画素、frame の変化、row padding の保全を確認する。

## 検証結果

### Host

- mix test --include native test/lovyangfx/direct_framebuffer_test.exs: 7 passed
- mix test --include native: 68 passed、4 excluded（:framebuffer / :target）
- git diff --check: 成功

### Raspberry Pi 3

検証時の LovyanGFX Elixir checkout は main の基点 commit 4ba11e462e645a6eb258d8db36e1179f1cfba105。テスト済みソースを一時 checkout で変更し、firmware build 前後に対象3ファイルが作業 checkout と一致することを cmp で確認した。

- System: 2.2.5-dsi-media.0、Linux 6.18.65
- Nerves framework: 1.15.2
- /dev/fb0: 800×480、16 bits per pixel、stride 1600 bytes
- FFmpeg fbdev: rgb565le として framebuffer を認識
- Firmware UUID: 662236c9-550a-5b53-e049-80e5a58c20b7
- Firmware SHA256: 46a97199927f513fb0b26aefd8cb6a6f3321424c7c4e1470f7101c2a6b106f42
- OTA は inactive partition B に成功し、再起動後に同 firmware UUID を確認した。
- MovingIcons framebuffer PNG で黒背景と彩度のある青・黄・赤のアイコンを確認した。実機画面でも利用者がアイコン色を正常と確認した。

取得した PNG は Nerves System リポジトリの無視対象 _build/downstream-validation/captures/moving-icons-rgb565-colorfix-662236c9.png にあり、SHA256 は 54e2be42fda83740c2eae9f78721674727b9de742cb0700e1fbcd80cb107539d。

## 残る確認

未対応の framebuffer format、回転時の direct blit、buffered RGB565 mode はこの修正の対象外。RTSP の実映像表示も未確認。
