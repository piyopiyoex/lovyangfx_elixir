# 変更履歴

## 0.1.0

- Linux framebuffer 向け LovyanGFX NIF を Hex に初公開します。
- 図形、文字、画像、スプライトの描画 API と Nerves 向けの起動補助を提供します。
- framebuffer の stride と byte order に対応する buffered RGB565 モードを選択できます。
- buffered RGB565 モードでは、`output_rotation: 180` で画面への出力を 180 度回転できます。
- LovyanGFX 1.3.1 を使用します。対応する direct 32-bit framebuffer で opaque RGB565 sprite の色順・stride・offset・clipping を考慮した転送を行います。MovingIcons の RGB565 素材の入力バイト順も修正しています。
- Nerves Quickstart を BasicOps と MovingIcons の二画面に集約し、タッチ操作および IEx による切り替えに対応します（Raspberry Pi 3 で実機確認、Pi 4 は設定のみ）。
