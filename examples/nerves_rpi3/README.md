# Raspberry Pi 3 の Nerves サンプル

Raspberry Pi 3 と 800 × 480 の DSI ディスプレイで、起動時に文字、図形、色を組み合わせた描画サンプルを表示します。LovyanGFX はこのリポジトリのソースを path dependency として参照します。Nerves システムは [piyopiyoex/nerves_system_rpi3_dsi_media](https://github.com/piyopiyoex/nerves_system_rpi3_dsi_media) の固定コミットを使います。

## ビルドと起動

Erlang/OTP 29 で動作する Elixir、Nerves の開発環境、`fwup`、カスタムシステムのビルドに必要なツールを用意します。指定したシステムはビルド済み artifact の配布先を持たないため、初回は Buildroot からシステムをビルドします。

このディレクトリで以下を実行します。SSH を使う場合は、`NERVES_SSH_PUBLIC_KEY` に自分の公開鍵ファイルを指定します。シリアルコンソールで確認する場合は、その行を省略できます。

```sh
mix archive.install hex nerves_bootstrap
export MIX_TARGET=rpi3
export NERVES_SSH_PUBLIC_KEY="$HOME/.ssh/id_ed25519.pub"
mix deps.get
mix firmware
mix burn
```

`mix burn` の書き込み先には予備の microSD カードを選びます。普段のカードを保管しておけば、差し戻すだけで元のファームウェアに戻せます。

カスタムシステムには複数の DSI overlay が含まれます。カードの boot パーティションの `config.txt` で、お使いのパネルに対応する overlay を有効にしてください。例えば、初代 Raspberry Pi 7 インチ Touch Display を KMS で使う場合は、従来の `rpi-ft5406` と `rpi-backlight` の行をコメントアウトし、以下を追加します。

```ini
dtoverlay=vc4-kms-v3d
dtoverlay=vc4-kms-dsi-7inch
```

解像度や framebuffer のパスが異なる場合は [config/config.exs](config/config.exs) の `:display` を合わせて再ビルドします。LovyanGFX は Linux framebuffer を使うため、`/dev/fb0` が利用できる構成が必要です。

Ethernet は DHCP で接続します。SSH の公開鍵を設定した場合は、DHCP で割り当てられた IP アドレスに接続できます。IEx では NervesMOTD が表示され、Toolshed のヘルパーを使えます。描画を更新するには以下を実行します。

```elixir
SampleApp.draw()
```

濃紺の背景に LovyanGFX のタイトル、色付きの図形、ディスプレイの状態が表示されます。レイアウトは 800 × 480 を想定しています。

## ホストでの確認

ホストでは描画コマンドを記録する NullBackend を使います。

```sh
MIX_TARGET=host mix deps.get
MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix run --no-start -e ':ok = SampleApp.draw(); IO.inspect(LovyanGFX.NullBackend.state().commands)'
```
