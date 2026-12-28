# ファームウェアの CI 構築

## 目的

通常の CI はホスト上でライブラリと Quickstart を検査する。別 workflow の Firmware build では、公開済みの Nerves system artifact を使い、実際に Pi 3（ARMv7）と Pi 4（AArch64）向けの NIF をクロスコンパイルし、firmware を構築する。最終的な root filesystem 内の NIF を取り出し、ELF の Machine が target と一致することも確認する。

Nerves system の構築・配布は system 側の責務とする。本リポジトリでは Buildroot を再構築せず、Quickstart の固定依存と通常の Nerves artifact 取得手順を利用する。artifact が取得できなければ firmware 構築は失敗する。独自のダウンロード処理や永続 cache は追加しない。

## 実行

GitHub Actions の Firmware build を手動実行する。workflow 自体を変更する PR でも実行する。通常の PR の必須検査にはせず、NIF・依存関係・system を更新するときなどに必要に応じて実行する。

- runner: Ubuntu 24.04、Elixir 1.20 / OTP 29。
- Nerves bootstrap 1.17.4、fwup 1.17.2（配布ファイルの SHA-256 を照合）。
- Pi 3 / Pi 4 は別 job として並列実行し、各 job の上限は 30 分とする。
- `just firmware rpi3` / `just firmware rpi4` を使用する。
- 生成した firmware は CI 内で検査するだけで、Actions artifact として保存・配布しない。

ローカルでもリポジトリルートから同じコマンドを実行できる。

```sh
just firmware rpi3
just firmware rpi4
```

## 検証範囲

[PR #25](https://github.com/piyopiyoex/lovyangfx_elixir/pull/25) で公開済みの両 system artifact を空の cache から自動取得し、firmware 構築に成功した。2026-12-28 に Nerves 2.0.0-pre.14 / system v2.2.5-dsi-media.0 で Pi 3 firmware を構築し、ARM NIF、OTA 更新、再起動、`:validated` への移行、800 × 480 の LovyanGFX API と `SampleApp.basic_ops()` の成功を実機で確認した。Pi 4 はこの Nerves 2 構成で CI の firmware build を確認する。実機は未検証。

この workflow の成功は firmware の構築・NIF の同梱と architecture の確認を意味する。起動、実機での NIF ロード、画面表示、タッチ、OTA、配布条件の確認は別途行う。Pi 3 の実機結果は workflow の結果と区別して記録する。
