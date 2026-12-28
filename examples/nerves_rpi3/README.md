# LovyanGFX Quickstart — Raspberry Pi 3 / 4 / Nerves

Raspberry Pi と DSI ディスプレイを使い、Elixir から文字や図形を描画する独立した Nerves アプリです。起動すると BasicOps を表示します。色・図形・文字・画面の向き・sprite の描画を一画面で確認でき、タッチまたは IEx で独立した MovingIcons アニメーションに切り替えられます。

API の基本的な使い方は [API ガイド](../../docs/api-guide.md)、このサンプルの構築・OTA・画面切替はこの Quickstart を参照してください。

## デモ

| BasicOps | MovingIcons |
| --- | --- |
| 公開 Elixir 描画 API の確認用。色・図形・フォント・向き・sprite を一画面に集約。 | 公式 LovyanGFX サンプルに近い native C++ アニメーション。 |
| 起動時に表示。右下のボタンをタップして指を離すと MovingIcons へ。 | 画面の任意の位置をタップして指を離すと BasicOps へ戻る。 |
| ![BasicOps の実機画面](assets/basic_ops.png) | ![MovingIcons の実機画面](assets/moving_icons.png) |

Raspberry Pi 3 の framebuffer から取得した実機画面（800 × 480）。

スクリーンショットの取得方法は [実機キャプチャ手順](assets/README.md) を参照してください。タッチパネルがない場合も SSH の IEx から操作できます。

## 動作確認済みの構成

| 対象 | 確認状況 |
| --- | --- |
| Raspberry Pi 3 / ARMv7、800 × 480、32-bit framebuffer | Nerves 2.0.0-pre.14 / v2.2.5-dsi-media.0 で firmware 構築・NIF・OTA・起動・描画 API を実機確認済み。タッチ操作は旧 firmware で確認 |
| Raspberry Pi 4 / AArch64 | 旧 lockfile で firmware 構築と NIF の同梱を確認済み。Nerves 2.0.0-pre.14 と v2.2.5-dsi-media.0 は未検証 |
| Linux ホスト | NullBackend による Quickstart テスト。物理画面への描画は行わない |
| 任意の `rpi_7inch` profile | 生成用の設定・テストあり。実機の boot・OTA は未検証 |

実機で確認した firmware と入力デバイスの詳細は [作業記録](../../docs/worklog/20261210-quickstart-touch-navigation.md#raspberry-pi-3-実機検証) に記載しています。

## 仕組み

```mermaid
flowchart TD
    T[Touch / evdev] --> A[SampleApp / IEx]
    A --> B[LovyanGFX.render/1]
    A --> M[MovingIcons]
    M --> C
    B --> C[NativeBackend / NIF]
    C --> D[LovyanGFX C++]
    D --> E[Linux framebuffer / dev fb0]
    E --> F[DRM / KMS / DSI display]
```

- Nerves システムは Linux、Erlang runtime、ディスプレイドライバーなどを提供します。
- このアプリはルートの `lovyangfx_elixir` を path dependency (`../..`) として参照します。`elixir_make` が対象環境向けの NIF を構築します。
- `mix firmware` はシステムとアプリケーションを一つの `.fw` ファイルにまとめます。
- ホストでは `NullBackend` が描画コマンドを記録します。画面のない PC でも開発できますが、実際の画素は描画しません。

## 準備

- Raspberry Pi 3（実機検証済み）、または Raspberry Pi 4（firmware 構築済み・実機未検証）、800 × 480 の DSI ディスプレイ、電源、予備の microSD カード。
- Ethernet 接続と SSH クライアント（または利用可能なシリアルコンソール）。
- [Nerves 開発環境](https://hexdocs.pm/nerves/getting-started.html)、Erlang/OTP 29 に対応する Elixir、`fwup` 1.12 以降、Git、NIF の構築に必要な開発ツール。

この例は Nerves framework `2.0.0-pre.14` を使います。[nerves_system_rpi3_dsi_media](https://github.com/piyopiyoex/nerves_system_rpi3_dsi_media/releases/tag/v2.2.5-dsi-media.0) と [nerves_system_rpi4_dsi_media](https://github.com/piyopiyoex/nerves_system_rpi4_dsi_media/releases/tag/v2.2.5-dsi-media.0) の `v2.2.5-dsi-media.0` を Mix の Git dependency として使用し、toolchain とその他の依存関係は `mix.lock` で固定します。

ビルド済み system artifact は GitHub Releases から自動取得します。両 target とも空の cache からの取得と firmware 構築を確認済みです（[検証記録 #25](https://github.com/piyopiyoex/lovyangfx_elixir/pull/25)）。通常は Buildroot の構築や `NERVES_SYSTEM` の指定は不要です。取得できない場合は release、固定 commit、ネットワーク、空き容量を確認してください。system 自体のソース構築は別途行います。CI の実行方法は [ファームウェアの CI 構築](../../docs/firmware-ci.md) を参照してください。

以下のコマンドは、すべて **`examples/nerves_rpi3/`** で実行します。ルートで実行するライブラリの `mix test` とは別の Mix プロジェクトです。Pi 4 では各コマンドの `MIX_TARGET=rpi3` を `MIX_TARGET=rpi4` に置き換えてください。

### 開発ツールのバージョン

リポジトリルートの [`.tool-versions`](../../.tool-versions) に従って開発ツールを準備してください。mise を利用する場合は、リポジトリルートで次を実行します。

```sh
mise install
```

mise の shell activation が無効な場合は、以降のコマンドに `mise exec --` を付けて実行してください。

## 1. 依存関係を取得する

```sh
mix archive.install hex nerves_bootstrap '~> 1.17'
MIX_TARGET=rpi3 mix deps.get --check-locked
```

SSH は既定でパスワード `nerves` を使用します。ユーザー名は任意なので、PC ごとのユーザー名や公開鍵の準備は不要です。誰でも知ることができるデモ用の認証情報なので、信頼できる隔離ネットワークでのみ使用してください。SSH から任意のコード実行や firmware 更新が可能です。公開ネットワークや本番環境では使用しないでください。

公開鍵認証を使う場合は、構築時に `NERVES_SSH_PUBLIC_KEY="$HOME/.ssh/id_ed25519.pub"` を指定します。この場合、パスワード認証は無効になります。秘密鍵は firmware に含めません。NervesSSH は既存のデータ領域に保存された公開鍵も読み込むため、OTA 更新だけでは過去の公開鍵は削除されません。

## 2. ディスプレイを選んでファームウェアを構築する

### 推奨: カスタムシステム標準の boot 設定（Pi 3 で検証済み）

`NERVES_DISPLAY_PROFILE` を指定しない場合は、カスタムシステム標準の boot 設定を使います。まずはこちらを試してください。

```sh
MIX_TARGET=rpi3 mix firmware
```

必要に応じて書き込み後の SD カードの起動対象 boot slot（初回は通常 `BOOT-A`）の `config.txt` で、使用するパネルに対応した overlay を有効にします。`AUTOBOOT` の空の `config.txt` と混同しないでください。カスタムシステムの [DSI 設定の説明](https://github.com/piyopiyoex/nerves_system_rpi3_dsi_media/blob/1aa1fdfe4aecd3070cc25d14b3ab5ea3fb8cbd48/docs/nerves-system-customization-details.md) を参照してください。手動変更は OTA で引き継がれるとは限りません。

### オプション: 初代 Raspberry Pi 7 インチ Touch Display の KMS profile

初代 7 インチ Touch Display を KMS で使う場合、`rpi_7inch` プロファイルを選択できます。システムの `config.txt` を元に旧 touchscreen overlay を無効化し、`vc4-kms-v3d` と `vc4-kms-dsi-7inch` を有効にします。

```sh
MIX_TARGET=rpi3 elixir tools/prepare_display_profile.exs rpi_7inch

MIX_TARGET=rpi3 NERVES_DISPLAY_PROFILE=rpi_7inch mix firmware
```

プロファイルの生成先は Pi 3 が `config/generated/rpi_7inch/`、Pi 4 が `config/generated/rpi4/rpi_7inch/`（Git 管理対象外）です。Pi 4 では既存の KMS 設定を残し、display auto-detect を無効化して `[all]` に明示的な DSI overlay を追加します。システムの固定コミットを確認し、元の `fwup.conf.eex` を展開して `config.txt` のリソースだけを差し替えます。システムの依存ファイルやパーティション定義を変更しません。checkout の移動後やシステムの更新時は再生成してください。

この方式は初回書き込みと OTA の両方で選択した設定を含める設計ですが、**このプロファイルでの実機ビルド・起動・OTA は未検証**です。特に表示装置の型番が一致することを確認してから予備カードで試してください。

解像度や framebuffer が異なる場合は [config/config.exs](config/config.exs) の `:display` を変更します。BasicOps は 800 × 480 専用です。他の解像度では IEx から `SampleApp.moving_icons()` を試せます。タッチで BasicOps へ戻るには 800 × 480 の設定が必要です。

## 3. microSD に書き込んで起動する

```sh
MIX_TARGET=rpi3 mix burn
```

**書き込み先の microSD カードの内容は消去されます。** 予備のカードを選び、普段使っているカードは保管してください。

### Firmware provisioning options

初回の microSD 書き込み時に、任意で Wi-Fi とデバイス名を設定できます。これらの値は firmware を作るときではなく、`mix burn` が `fwup` でカードを初期化するときに渡します。Wi-Fi の値は `.fw` ファイルには保存されません。

```sh
MIX_TARGET=rpi3 \
NERVES_WIFI_SSID='access_point' \
NERVES_WIFI_PASSPHRASE='passphrase' \
NERVES_SERIAL_NUMBER='display-demo-01' \
mix burn
```

| 環境変数 | 用途 |
| --- | --- |
| `NERVES_WIFI_SSID` | 初回接続に使う Wi-Fi SSID |
| `NERVES_WIFI_PASSPHRASE` | Wi-Fi パスフレーズ |
| `NERVES_WIFI_FORCE` | `true` など空でない値を指定すると、起動時に保存済み Wi-Fi 設定を上書き |
| `NERVES_SERIAL_NUMBER` | デバイス固有 hostname の代わりに使う任意の serial number |

起動時に `wlan0` が未設定なら、保存済みの Wi-Fi 情報を使って接続します。`NERVES_WIFI_FORCE` は既存の Wi-Fi 設定を置き換えたい場合だけ指定してください。Wi-Fi 情報は初回書き込み時に U-Boot environment に保存されます。値をリポジトリへ commit しないでください。稼働中に設定する場合は IEx から `VintageNetWiFi.quick_configure/2` を使います。OTA 更新は初回 provisioning を再実行せず、既存のネットワーク設定を保持します。

Raspberry Pi に microSD とディスプレイを接続し、Ethernet または上記の provisioning 済み Wi-Fi で起動します。起動時の描画処理は framebuffer の出現を最大 5 秒間待ちます。描画に失敗してもエラーをログに記録し、IEx から再試行できます（ネイティブコード自体のクラッシュやハングを回復する仕組みではありません）。

## 4. タッチ操作または IEx で描画を試す

同じ LAN 上で `nerves.local` とデバイス固有の mDNS ホスト名（例: `nerves-xxxx.local`）の両方を使用できます。Nerves デバイスが 1 台の場合は `nerves.local` が便利です。

```sh
ssh nerves.local
```

複数の Nerves デバイスがある場合は、対象機器の固有名または DHCP で割り当てられた IP アドレスを使用します。

```sh
ssh nerves-xxxx.local
```

通常のパスワード入力画面には次の案内が表示されます。`nerves` を入力してください。

```text
LovyanGFX Quickstart
Demo password: nerves
Password:
```

SSH クライアントによっては PC のユーザー名が表示されることもありますが、デモのパスワードは同じです。公開鍵認証を選択した場合は対応する秘密鍵を使用します。

`nerves-xxxx.local` は例です。実際のホスト名に置き換えてください。IEx の `hostname()` でも確認できます。複数台が同じ `nerves.local` を広告すると接続先が曖昧になるため、OTA 更新にも固有名または IP アドレスを使用してください。

IEx では NervesMOTD と Toolshed に加えて、サンプルの一覧を表示します。タッチ操作だけで試す場合は SSH 接続は不要です。

### ディスプレイを描画専用にする

Raspberry Pi 3 の標準 boot 設定では、Linux の framebuffer console (`fbcon`) が `/dev/fb0` に端末文字を描くことがあります。このサンプルでは、framebuffer の準備後、LovyanGFX の初期化前に framebuffer console を切り離します。アプリが `/sys/class/vtconsole/vtcon*/name` で framebuffer console を特定し、対応する `bind` に `0` を書き込みます。番号は機種やカーネル設定に依存します。[Linux の framebuffer console 文書](https://docs.kernel.org/fb/fbcon.html)

SSH の IEx で `RingLogger.tail()` を実行すると保存されたログを確認できます。継続表示には `RingLogger.attach()`、終了には `RingLogger.detach()` を使います。実機設定の `:logger, :default_handler` は無効にし、`config/runtime.exs` で RingLogger を登録しています。

同じ構成を別の Nerves アプリに適用する場合は、アプリ側でこれらを設定します。ローカル画面を端末として使う場合は、`config/target.exs` の `detach_framebuffer_console` を `false` に変更して再構築してください。切り離しは実行中のカーネルに対する操作で、再起動時にアプリが再適用します。アプリが起動する前のブートメッセージも画面から除きたい場合は、システム側で `tty1` への出力を外し、使用するシリアルコンソールを残します。Pi 3 では両スロットのカーネル引数と erlinit の `-c tty1` を確認してください。

### 二つのデモ

| コマンド | 確認内容 |
| --- | --- |
| `SampleApp.basic_ops()` | 色・図形・文字・向き・sprite・アニメーション（起動時、800 × 480） |
| `SampleApp.moving_icons()` | 公式サンプルに近い独立した native アニメーション |
| `SampleApp.api_demo()` | 描画 API の静止画デモ（IEx から実行） |
| `SampleApp.stop()` | アニメーション停止と BasicOps の sprite 解放 |

BasicOps の右下にある **MovingIcons >** をタップして指を離すと、MovingIcons に切り替わります。MovingIcons では画面の任意の位置をタップして指を離すと BasicOps に戻ります。MovingIcons 側にボタンや overlay を追加せず、既存のアニメーションを維持します。

タッチが使えない場合も IEx から同じシーンを選択できます。`SampleApp.tap(662, 444)` は BasicOps のボタン操作を、`SampleApp.tap(100, 100)` は MovingIcons から戻る操作を模擬します。

BasicOps の表示確認:

- 四隅の赤・緑・青・黄マーカーと画面全体の外枠。
- `DIRECT RGB565` と `SPRITE RGB565` の 8 色が一致すること（赤・緑・青・シアン・マゼンタ・黄・白・黒）。
- 矩形、角丸矩形、円、三角形、直線、水平線・垂直線と点の描画。
- 英語、日本語、文字サイズ、右寄せの表示。
- sprite の進捗バーと移動する点が更新され、静止領域は変化しないこと。
- タップでの往復、長押しでの連続切り替え防止、IEx からの停止と再開。

`SampleApp` の呼び出しと BasicOps のフレーム更新（150 ms 間隔）は一つの GenServer で順番に実行します。静止領域は直接描画し、下段の RGB565 sprite だけを更新します。シーン切り替え時は前のアニメーションを停止し、BasicOps の sprite を破棄します。システム情報・タッチ座標の overlay は追加しません。ライブラリの既存 overlay API は維持します。

### 描画 API デモ（IEx）

描画 API の基本動作を確認する静止画デモです。既存の二画面のタッチ操作と MovingIcons は変更しません。

```elixir
SampleApp.api_demo()
# 確認後は IEx で既存デモへ戻す。
SampleApp.basic_ops()
```

先にこのデモを含む firmware を構築して OTA 更新してください。
実行時は前のデモを停止して、同じ GenServer 内で静止画を描画します。静止画のタッチ切替はありません。
画面中央の `API DEMO`、赤・緑・青の矩形と RGB565 画像、青背景の緑円（KEY）、
90° 回転した赤背景の緑円（ROTATE）を目視します。
200 × 144 以上の設定・初期化済み画面に対応し、向きは初期設定のままです。
描画命令の実装は [lib/sample_app/api_demo.ex](lib/sample_app/api_demo.ex) を参照してください。
ホストの NullBackend は命令とリソース状態を確認しますが、画面の目視品質は保証しません。

### タッチデバイスの設定

このサンプルは `input_event` を用いて Linux evdev からタッチ入力を読み取ります。`BTN_TOUCH` と絶対座標の両軸を持つデバイスを自動検出し、`ft5x` 系を優先します。適切なデバイスが見つからない場合や reader が終了した場合は再試行し、IEx 操作は利用できます。マルチタッチジェスチャーは対象外です。

[config/target.exs](config/target.exs) の `:touch` 設定で調整します。

```elixir
config :sample_app,
  touch: [device: :auto, swap_xy: false, invert_x: false, invert_y: false]
```

- `device: "/dev/input/eventN"` で入力デバイスを明示できます（`InputEvent.enumerate()` で確認）。
- `swap_xy`、`invert_x`、`invert_y` は画面とタッチの軸が異なる場合に変更します。座標は evdev の min / max から画面サイズへ変換します。
- `touch: false` で無効化できます。ホストでは標準で無効です。

Pi 3 で検出された `raspberrypi-ts` は X が 0–799、Y が 0–479 で、軸の変換設定は不要でした。別のパネルや boot 設定では実機で対応を確認してください。

BasicOps の実装は [lib/sample_app/basic_ops.ex](lib/sample_app/basic_ops.ex) を参照してください。直接描画を試す前には `SampleApp.stop()` を実行してください。

### 自分で描画する最小例

`SampleApp.basic_ops()` または `SampleApp.moving_icons()` が成功した後、IEx から公開 API を直接呼び出せます。

```elixir
SampleApp.stop()

LovyanGFX.render([
  {:fill_screen, :black},
  {:set_text_color, :white},
  {:draw_string, "Hello, Nerves!", 20, 20, :font4}
])

{LovyanGFX.width(), LovyanGFX.height(), LovyanGFX.rotation()}
```

API を直接呼ぶ操作は `SampleApp` の直列化を経由しません。別の描画処理と同時に実行しないでください。回転などを変更してサンプルの想定と一致しなくなった場合は元の描画設定に戻してください。

実装は [lib/sample_app/basic_ops.ex](lib/sample_app/basic_ops.ex) で確認できます。描画コマンドを少しずつ変更して試してください。

## 5. アプリを更新する（OTA）

対象デバイスを確認し、選択したディスプレイ設定と SSH 認証方式を維持して `mix firmware` を再実行します。`rpi_7inch` を使う場合は、プロファイル生成と `NERVES_DISPLAY_PROFILE=rpi_7inch` の指定を忘れないでください。

```sh
MIX_TARGET=rpi3 mix firmware.gen.script
MIX_TARGET=rpi3 ./upload.sh nerves-xxxx.local
```

パスワードを求められたら `nerves` を入力します。初回の移行では、現在稼働している firmware の認証方式で OTA 接続します。ユーザー名 `nerves` が必須の旧 firmware では `nerves@ホスト名` を指定してください。旧 firmware が公開鍵認証の場合は従来の秘密鍵を使って更新し、再起動後に新しい認証方式を確認してください。

`upload.sh` の実行時にも `MIX_TARGET` を指定します。省略すると既定の `rpi0` の成果物を検索する場合があります。対象が本当にサンプル用デバイスであることを確認してから実行します。普段のアプリを動かしている機器を不用意に上書きしないでください。

再起動後、IEx で次を確認します。

```elixir
Nerves.Runtime.firmware_validation_status()
Nerves.Runtime.firmware_slots()
SampleApp.basic_ops()
```

本例は Nerves Runtime の StartupGuard と heartbeat を設定しています。OTP アプリケーションの起動が成功したときにファームウェアを検証する仕組みであり、物理画面の表示成功までは保証しません。OTA 後の再起動と slot の永続化を別途確認してください。

手動で検証が必要な場合は、意図したファームウェアが動作し、接続や基本機能に問題がないことを確認してから `Nerves.Runtime.validate_firmware()` を実行します。詳細は [Nerves Runtime の説明](https://hexdocs.pm/nerves_runtime/readme.html#assisted-firmware-validation-and-automatic-revert) を参照してください。

## 開発用コマンド（任意）

[just](https://just.systems/) をインストールしている場合は、リポジトリルートの `justfile` から Quickstart の操作を実行できます。この節のコマンドは **リポジトリルート** で実行します。Nerves の開発環境は前述の手順で準備してください。

```sh
just setup
just check-quickstart
just firmware
```

`just firmware` は Raspberry Pi 3 向けの firmware を構築するだけで、書き込みは行いません。Pi 4 向けは `just firmware rpi4` です（実機未検証）。公開鍵のパスや `NERVES_DISPLAY_PROFILE` は必要に応じて環境変数で指定します。任意の display profile を使う場合は、前述の生成手順を先に実行してください。

OTA 更新は別のコマンドです。対象機器を確認し、構築済みの firmware と同じ target を明示してください。

```sh
just upload rpi3 nerves-xxxx.local
just ssh nerves-xxxx.local
```

`just ssh` と `just upload` は旧 firmware との互換性のため、ユーザー名を省略すると `nerves` を使用します。明示する場合は `user@host` を指定できます。新しい firmware では通常の `ssh ホスト名` でも接続できます。

`just upload` は `upload.sh` を生成してから、既存の firmware を指定した機器に書き込みます。既存の `upload.sh` がある場合は上書き確認が表示されることがあります。firmware の再構築は行いません。通常の Mix コマンド、microSD への書き込み、IEx の操作はこれまで通り利用できます。

## ホストで開発・テストする

```sh
MIX_TARGET=host mix deps.get --check-locked
MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 iex -S mix
```

IEx から次を試します。

```elixir
SampleApp.basic_ops()
SampleApp.stop()
LovyanGFX.NullBackend.state().commands
SampleApp.moving_icons()
SampleApp.stop()
```

ホストでは起動時の自動描画とタッチ入力を無効にしています。BasicOps を明示的に開始すると NullBackend に描画コマンドが蓄積されるため、確認後は `SampleApp.stop()` を実行してください。

NullBackend は表示デバイスの初期化時に記録を初期化します。各サンプルの最後に送った正規化済みコマンドを確認できます。描画結果のスクリーンショットを生成するものではありません。

テストでは自動起動描画を無効にし、ケースごとに描画と記録の初期化を行います。

```sh
MIX_TARGET=host mix format --check-formatted
MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix compile --warnings-as-errors
MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix test
```

CI でもこの独立したプロジェクトをチェックします。ホストテストは firmware や物理画面の検証とは別です。

## トラブルシューティング

| 症状 | 確認事項 |
| --- | --- |
| Nerves bootstrap が見つからない | `mix archive.install hex nerves_bootstrap '~> 1.17'` |
| システム構築が長い | 初回の Buildroot 構築。ツール、空き容量、ログを確認 |
| fwup 設定が見つからない | `rpi_7inch` の生成コマンドを再実行し、環境変数を確認 |
| SSH で接続できない | Ethernet、DHCP、対象ホスト、パスワード（旧 firmware ではユーザー名、公開鍵認証の場合は対応する鍵も）を確認 |
| `{:error, {:framebuffer_not_ready, ...}}` | `File.exists?("/dev/fb0")`、`cmd("ls -l /dev/fb0")`、パネル overlay を確認 |
| `:framebuffer_init_failed` / `:demo_exception` | `RingLogger.attach()` でログ、NIF のビルド、framebuffer のアクセス権や設定を確認 |
| `:unexpected_display_size` | 設定と `LovyanGFX.width()` / `height()` の一致、描画 rotation を確認 |
| 表示が黒い、色・向きが違う | パネル型番、電源・配線、KMS、framebuffer の pixel format、BasicOps の色パレットと四隅を目視確認 |
| タッチが反応しない・座標がずれる | `InputEvent.enumerate()`、`RingLogger.tail()`、`:touch` の device / 軸設定を確認。IEx でシーンを切り替え可能 |
| コンソール文字が重なる | `detach_framebuffer_console` と `/sys/class/vtconsole/vtcon*/bind` を確認。切り離しエラーは SSH の `RingLogger.tail()` で確認 |
| OTA 後に以前のアプリへ戻る | `Nerves.Runtime.firmware_validation_status()` と slot を確認 |

`/dev/fb0` の存在と API の `:ok` は表示成功の十分条件ではありません。画面の実物を確認してください。

## ディレクトリ構成

| パス | 内容 |
| --- | --- |
| `mix.exs`, `mix.lock` | 独立した Nerves アプリと固定依存関係 |
| `config/config.exs` | 表示設定と target の振り分け |
| `config/host.exs` | NullBackend、ホストテスト設定 |
| `config/target.exs` | NativeBackend、SSH、Ethernet、firmware validation |
| `lib/sample_app.ex` | IEx API と描画処理の直列化 |
| `lib/sample_app/basic_ops.ex` | 直接描画と sprite を組み合わせた統合デモ |
| `lib/sample_app/touch.ex` | 任意のタッチ入力と座標変換・タップ検出 |
| `lib/sample_app/framebuffer.ex` | デバイス出現待ち |
| `rel/vm.args.eex`, `rootfs_overlay/` | VM と IEx の起動設定 |
| `tools/` | DSI boot profile 生成 |
| `assets/` | 実機 framebuffer のキャプチャ手順と README 用画像 |
| `test/` | ホスト側テスト |

## 参考

- [Nerves — Getting started](https://hexdocs.pm/nerves/getting-started.html)
- [InputEvent 1.4.2](https://hexdocs.pm/input_event/1.4.2/InputEvent.html) — Linux evdev
- [Circuits Quickstart](https://github.com/elixir-circuits/circuits_quickstart) — IEx を使った学習環境、Nerves の構成
- [カスタム Nerves System](https://github.com/piyopiyoex/nerves_system_rpi3_dsi_media) — DSI / DRM / KMS の設定
- [最新の作業記録](../../docs/worklog/20261210-quickstart-touch-navigation.md) — 二画面構成、タッチ操作と実機検証
- [作業記録一覧](../../docs/worklog/README.md) — 設計・検証の経緯
