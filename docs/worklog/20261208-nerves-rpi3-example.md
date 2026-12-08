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
| `MIX_TARGET=rpi3 mix firmware` | Buildroot の設定生成まで成功。依存ソースの取得中に停止したため、ファームウェアイメージの生成は未確認 |
| Raspberry Pi 3 実機 | サンプルの表示は未確認 |
