# Quickstart の二画面構成とタッチ操作

日付: 2026-12-10

## 背景

旧デモとの整合性検証を経て、Quickstart の複数の静止画デモを BasicOps に集約する。MovingIcons は公式サンプルに近い独立したアニメーションとして維持する。システム情報・タッチ座標の表示は追加しない。

## 直前の検証結果

今回の変更前の demo parity patch と test fixture 修正について、開発者の LMDE 7 / Elixir 1.20.3 / OTP 29.1.3 および Raspberry Pi 3 で以下を確認した。

- 親ライブラリ: `mix test --include native` は 40 passed、4 excluded。32-bit framebuffer の回帰テスト 2 件は成功し、MovingIcons の PPM キャプチャを生成した。
- Quickstart: warnings as errors でコンパイル成功、18 passed。Pi 4 の依存取得・lockfile 検査も成功。
- Raspberry Pi 3: ARMv7 NIF と firmware の構築、OTA 更新、再起動、SSH 接続に成功。Firmware UUID は `1f75facc-11b0-5e32-2f3a-07d4dcfe0f3e`。`:validated`、`%{active: "b", next: "b"}` を確認。
- IEx で BasicOps、MovingIcons、各静止画、停止、再開始が `:ok`。物理画面での目視確認結果は未記録。
- OTA では `MIX_TARGET=rpi3` を `upload.sh` にも指定する必要があった。README を修正した。

上記は今回の二画面構成・タッチ操作の検証結果ではない。

## 設計と実装

- BasicOps を実機起動時の既定シーンとする。800 × 480 の一画面に 8 色の直接描画パレット、四隅のマーカーと外枠、図形・文字・日本語を配置する。
- 下部の 752 × 76 RGB565 sprite に同じ色パレットとアニメーションを描画する。150 ms 間隔で sprite のみ更新し、静止領域とナビゲーションボタンは再描画しない。
- BasicOps の右下のボタンを押して離すと MovingIcons、MovingIcons の任意の位置を押して離すと BasicOps に戻る。MovingIcons の native 実装は変更しない。
- 描画とタイマー、シーン切り替えは従来通り単一の `SampleApp` GenServer で管理する。タッチ入力は `SampleApp.tap/2` を呼び出し、独自に描画しない。停止中のタップは無視する。既存の stale timer 対策と sprite 解放を維持する。
- IEx のメニューは `basic_ops/0`、`moving_icons/0`、`stop/0` に集約。旧サンプルの `hello/0`、`colors/0`、`shapes/0`、`orientation/0`、`showcase/0`、`draw/0`、`stop_moving_icons/0` は削除する。親ライブラリの公開 API は変更しない。
- 旧 `hello_nerves_lovyangfx_7inch` の `TouchInfo` と同じ `input_event 1.4.2` を target 専用依存として追加し、旧 lockfile のエントリを引き継いだ。[InputEvent API](https://hexdocs.pm/input_event/1.4.2/InputEvent.html) の `enumerate/0`、`start_link/1` と report_info の min / max を使用する。`BTN_TOUCH` と絶対座標軸を持つデバイスを候補とし、ft5x 系を優先する。曖昧な場合は明示指定する。単一タッチの release で一回だけ通知する。軸の交換・反転を設定可能とし、未接続や reader 終了時に再試行する。
- ホストでは touch と自動起動描画を無効にする。NullBackend のコマンドが無制限に増えることを避ける。IEx から明示的に試すことは可能。

## テストと未確認事項

ホストで実行可能なテストに、二画面の操作、ボタン境界、色パレットの一致、sprite の更新と解放、座標変換、タッチ release、長押し・重複 release、複数デバイス選択、stale tick を追加・整理した。

今回の作業環境には Elixir / Erlang がないため、format / compile / ExUnit は未実行。変更前のテスト結果と区別する。`input_event` の lockfile 検査とクロスコンパイルも手元で確認する。

Pi 3 の実機で以下を確認する。

- 起動時に BasicOps が表示され、直接描画と sprite の色が一致する。
- `InputEvent.enumerate()` と RingLogger で対象デバイスを確認する。画面とタッチの軸が一致しない場合は設定を調整する。
- ボタンを押して離すと MovingIcons、次のタップで BasicOps に戻る。長押し中は切り替わらない。繰り返し往復してアニメーションや sprite が残らない。
- タッチがない場合も IEx で両シーンを操作できる。

Pi 4 と SHARP Brain の実機回帰確認、および任意の `rpi_7inch` profile の実機検証は非ブロッキングの残課題とする。カスタム Nerves System と親ライブラリの C++ 実装は今回変更しない。

## Raspberry Pi 3 実機検証

2026-12-10、開発者の LMDE 7 / Elixir 1.20.3 / OTP 29.1.3 のホストと Raspberry Pi 3 で二画面構成の動作を確認した。

| 項目 | 結果 |
| --- | --- |
| パッチ適用・差分検査 | 成功（最新 snapshot に rebase 後） |
| ホスト依存取得・lockfile 検査 | 成功（`input_event` を含む） |
| ホスト compile（warnings as errors） | 成功 |
| Quickstart ExUnit | 22 passed |
| ARMv7 向け InputEvent のコンパイル | 成功 |
| Firmware 構築・OTA | 成功、partition A に更新 |
| 再起動・SSH 接続 | 成功、NervesMOTD は Valid (A) |
| BasicOps / MovingIcons の描画とタッチ操作 | 開発者が正常動作を確認 |
| IEx の `SampleApp.tap(662, 444)` / `SampleApp.tap(100, 100)` | いずれも `:ok` |

- Firmware UUID: `ee3277cc-c4fb-5c82-fc07-4651a2f44464` (`travel-cat`)
- Nerves System: `2.1.0-dsi-media.0`、system default の boot 設定
- Touch: `/dev/input/event0`、`raspberrypi-ts`、`abs_x` 0–799、`abs_y` 0–479、`btn_touch`。既定の軸設定で動作した。
- 親ライブラリの直前の native-inclusive テストは 40 passed、4 excluded。今回の変更はサンプルに限定され、親ライブラリは変更していない。最終チェック時に再実行する。

ログの `moving_icons: ok` と `basic_ops: ok` はシーンの切り替えを示す。起動時の既定シーンは実装上 BasicOps である。表示内容・長押し・繰り返し操作の個別測定までは記録していない。RAM 61 MB、温度 49.9°C は SSH 接続時の一時点の値であり、性能比較には用いない。

### README と残課題

- システム標準の構成を推奨手順とし、任意の `rpi_7inch` profile は未検証であることを明記する。
- [実機キャプチャ手順](../../examples/nerves_rpi3/assets/README.md) を追加し、取得した両 PNG を Quickstart README に掲載した。
- 最終 format / native test / Quickstart test / HexDocs を実行し、すべて成功した（下記参照）。
- Pi 4 は手元に実機がないため firmware 構築と実機確認を今回の完了条件から外す。SHARP Brain の実機回帰、任意の DSI profile、性能比較も非ブロッキングの残課題とする。

## 実機スクリーンショットの取得

2026-12-10、Raspberry Pi 3 の現行 firmware（UUID: `ee3277cc-c4fb-5c82-fc07-4651a2f44464`）で BasicOps と MovingIcons の framebuffer を取得した。BGRA 形式の raw データ（各 1,536,000 bytes）を SFTP 経由で開発用 PC に転送し、ImageMagick で alpha channel を除いた PNG に変換した。firmware の再構築や変更は不要であった。

| ファイル | 解像度 | サイズ |
| --- | --- | --- |
| `assets/basic_ops.png` | 800 × 480 | 6,262 bytes |
| `assets/moving_icons.png` | 800 × 480 | 89,797 bytes |

`magick identify` で両画像の解像度と形式を確認し、開発者が目視で正常な表示を確認した。両 PNG を [Quickstart README](../../examples/nerves_rpi3/README.md#デモ) に掲載した。再取得手順は [実機キャプチャ手順](../../examples/nerves_rpi3/assets/README.md) に記載する。raw データはコミット対象外とする。

## 最終品質チェック

2026-12-10、スクリーンショット取得後に開発者のホスト環境で最終チェックを実行した。

| 対象 | コマンド | 結果 |
| --- | --- | --- |
| 親ライブラリ | `mix format --check-formatted` | 成功 |
| 親ライブラリ | `mix test --include native` | 40 passed、4 excluded |
| 親ライブラリ | `mix docs --warnings-as-errors` | 成功（HTML、Markdown、EPUB） |
| Quickstart | `MIX_TARGET=host mix deps.get --check-locked` | 成功 |
| Quickstart | `MIX_TARGET=host mix format --check-formatted` | 成功 |
| Quickstart | `MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix compile --warnings-as-errors` | 成功 |
| Quickstart | `MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix test` | 22 passed |

Hex の認証期限切れの警告が出たが、公開依存関係の解決・取得には支障がなかった。Quickstart の負系テストによるエラーログは想定内である。親ライブラリの `:framebuffer` / `:target` タグによる除外テストは今回実行していない。

Raspberry Pi 3 の実機動作とスクリーンショットの目視確認を含め、今回の機能実装と検証を完了とする。Pi 4 の firmware 構築・実機確認、SHARP Brain の実機回帰確認、任意の DSI profile の実機確認および性能比較は非ブロッキングの残課題として扱う。PR 作成後の CI 結果は別途確認する。

## Nerves 2.0.0-pre.14 実機検証

2026-12-28、Pi 3（serial `mn30`）に `nerves_system_rpi3_dsi_media` v2.2.5-dsi-media.0 を使って構築した firmware を OTA し、再起動後の起動と基本 API を確認した。Nerves framework は `mix.lock` で 2.0.0-pre.14 に固定した。

| 項目 | 結果 |
| --- | --- |
| Pi 3 firmware 構築 | 成功 |
| firmware 内の LovyanGFX NIF | ELF32 / ARM を確認 |
| OTA・再起動・SSH 接続 | 成功 |
| 起動アプリケーション | 40 started、`:validated` を確認 |
| LovyanGFX API | `width/0` = 800、`height/0` = 480、`rotation/0` = 0 |
| `SampleApp.basic_ops()` | `:ok` |

タッチ操作と画面の目視確認は今回の Nerves 2 検証では行っていない。Pi 4 は CI による firmware 構築を待ち、実機は未検証とする。
