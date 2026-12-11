# 低色深度スプライトのフレームバッファ転送の修正

日付: 2026-12-11

## 背景と再現状況

Raspberry Pi 3 と公式 7 インチ DSI ディスプレイを用いた共通描画デモの実機検証で、1-bit スプライトのページ（D1）を表示すると SSH 接続が切断される問題を確認した。修正前のファームウェアは `ripple-tip`（`c6e1d0ad-98a1-5e87-b42d-50cf66cc331e`）、対象コミットは `d78f82e`。

- R0〜R7 は修正前に目視確認済み。
- D1 の単独実行でも SSH 接続の切断が再現した。
- カーネルの稼働時間が 1088.91 秒から 401.44 秒に減少し、実機の再起動を確認した。
- 再接続後の boot ID は `97afb294-503d-4872-9345-a01ee698445a`。
- `/sys/fs/pstore` は空で、再起動後の `dmesg` に残っていた watchdog 関連のログは通常の初期化メッセージのみだった。

ネイティブ処理の障害が再起動につながった可能性が高いが、クラッシュ時のバックトレースは取得できておらず、リセットに至る正確な機序は未確定。

## 原因と対応

### 1/2/4-bit パレット付きスプライト

LovyanGFX 1.3.1 の `get_fp_copy_palette_affine()` には `argb8888_4Byte` を転送先とする変換処理がなく、`fp_copy` が null となる。従来の NIF はこの場合に `Panel_fb::writeImage()` に処理を委譲していたが、委譲先にはコールバックの null 検査がなかった。

`SpriteFramebufferPanel::writeImage()` で不足している `copy_palette_affine<bgra8888_t, bgr888_t>` を補い、必要に応じて `skip_bit_affine` を設定する。未対応の 32-bit 変換でコールバックが不足している場合は、診断ログを出して危険な委譲を避ける。

### 8-bit RGB332 スプライト

8-bit の既定形式はパレット方式ではなく RGB332。ホストの回帰テストで、直接転送時の白が正しく再現されない一方、RGB565 スプライトへの合成経由では正しい白となることを確認した。

上流の RGB332 から `bgra8888_t` への変換処理では、赤成分の展開時に `uint_fast8_t` に収まらない中間値が発生する。診断出力では白の赤成分が 127 となった。別の失敗出力では 13 と表示されており、この差異の原因は特定していない。

対応として、直接 BGRA32 フレームバッファへ RGB332 を転送する場合に既存の `copy_rgb_affine<argb8888_t, rgb332_t>` を使用し、RGB 各成分を取り出してフレームバッファのバイト順に書き込む。

## 回帰テスト

`test/lovyangfx/direct_framebuffer_test.exs` に 1/2/4/8-bit スプライトの直接転送、RGB565 スプライトへの合成および画素値・パディングの回帰検証を追加した。テストの背景色は一時ファイル上の可視領域に直接設定する。上流の `Panel_fb` の塗りつぶし処理は framebuffer の x/y オフセットを考慮しないため、その処理をフィクスチャの初期化に使用しない。

## 検証結果

| 検証項目 | 結果 |
| --- | --- |
| `just format` / `just check` | 成功 |
| ライブラリのホストテスト（native を含む） | 66 件成功、4 件除外 |
| 低色深度の回帰テスト | D1/D2/D4/D8 の画素値・パディング検査成功 |
| SampleApp のホストテスト | 26 件成功 |
| 日本語フォントの保証文字集合 | 464 文字すべて確認成功 |
| HexDocs | HTML / Markdown / EPUB 生成成功 |
| ARMv7 NIF および Raspberry Pi 3 firmware のビルド | 成功 |
| OTA 更新 | パーティション A への更新成功 |
| 実機の D1/D2/D4/D8/D16/D24/T | 全ページの API 呼び出しが `:ok` |
| Firmware validation | `:validated` |
| 再起動の有無 | 検証前後で boot ID が一致 |

修正後のファームウェア: `aisle-ready`（`07ac8d9e-8968-5976-3d8b-f0c0fe69bb1e`）。boot ID: `b345ba4f-895b-4603-a109-be39838a9fbe`。最後の確認時点でカーネルの稼働時間は 796.35 秒。

## 残課題

- 修正後の全 15 ページの目視結果および BasicOps / MovingIcons の実機回帰確認は未記録。
- RGB332 の全色、回転・透過・座標変換の組み合わせを網羅する実機検証や、その他の framebuffer 形式への影響は未確認。
- 上流への不具合報告および恒久対応の検討。現時点の修正は NIF 側の互換処理であり、上流ライブラリ本体は変更していない。

## 参照

- [LovyanGFX: pixelcopy.hpp](https://github.com/lovyan03/LovyanGFX/blob/dd228d15/src/lgfx/v1/misc/pixelcopy.hpp)
- [LovyanGFX: colortype.hpp](https://github.com/lovyan03/LovyanGFX/blob/dd228d15/src/lgfx/v1/misc/colortype.hpp)
- [LovyanGFX: Panel_fb.inl](https://github.com/lovyan03/LovyanGFX/blob/dd228d15/src/lgfx/v1/platforms/framebuffer/Panel_fb.inl)
- [修正コミット eb916f8](https://github.com/piyopiyoex/lovyangfx_elixir/commit/eb916f8)
