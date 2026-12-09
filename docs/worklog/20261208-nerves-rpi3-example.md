# Raspberry Pi 3 向け Nerves サンプル

日付: 2026-12-08

## 実装

- [examples/nerves_rpi3](../../examples/nerves_rpi3/README.md) に `SampleApp` を追加した。起動時に LovyanGFX で文字と RGB のテストパターンを描画する。
- `piyopiyoex/nerves_system_rpi3_dsi_media` のコミットを固定した。アプリはこのリポジトリの LovyanGFX を直接参照する。
- Ethernet DHCP、任意の SSH 公開鍵、予備の microSD カードでの試し方を記載した。

## 検証結果

| 検査 | 結果 |
| --- | --- |
| ホストの NullBackend | 文字と RGB 3 色の描画コマンドを確認 |
| `MIX_TARGET=rpi3 mix deps.get` | 固定コミットと ARMv7 toolchain の取得に成功 |
| `MIX_TARGET=rpi3 mix firmware` | 2026-12-09 にカスタムシステムとファームウェアイメージのビルド成功 |
| Raspberry Pi 3 実機 | `nerves-mn30.local` に OTA 書き込み成功。SSH で `sample_app` の起動、800 × 480 と `SampleApp.draw()` の `:ok` を確認。目視による表示確認は未実施 |

ビルド時に Nerves 1.15 の release API と Shoehorn が必要なことを確認し、サンプルの設定を修正した。実機はサンプルファームウェアで起動した状態にしている。

## 2026-12-09 描画サンプルと IEx

文字、円、角丸矩形、三角形を組み合わせた 800 × 480 の画面に更新し、IEx 起動時の NervesMOTD 表示と Toolshed の import を追加した。release の上書きを明示し、再ビルド時に新しい依存とコードが反映されるようにした。

実機に OTA 更新し、IEx の MOTD と Toolshed の import、`SampleApp.draw()` の `:ok`、800 × 480 を確認した。描画の目視確認は未実施。
