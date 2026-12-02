# 変更履歴

## 0.2.0

- Linux framebuffer 向け LovyanGFX NIF を Hex に初公開します。
- 図形、文字、画像、スプライトの描画 API と Nerves 向けの起動補助を提供します。
- framebuffer の stride と byte order に対応する buffered RGB565 モードを選択できます。
- buffered RGB565 モードでは、`output_rotation: 180` で画面への出力を 180 度回転できます。
