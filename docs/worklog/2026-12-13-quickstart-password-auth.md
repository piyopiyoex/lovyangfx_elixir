# Quickstart のパスワード認証と開発環境の整備

検証日: 2026-12-13

## 目的

複数の開発 PC から同じ Raspberry Pi を利用する際、SSH 公開鍵の準備を必須とせず、デモの構築、OTA 更新、IEx 操作を容易にする。Circuits Quickstart の学習用 firmware を参考に、既存の NervesSSH の標準機能を使用した。

## 変更内容

- デモの既定の SSH 認証をユーザー名 `nerves`、パスワード `nerves` に変更した。信頼できる隔離ネットワークでの学習・実験専用とする。
- `NERVES_SSH_PUBLIC_KEY` を指定した場合はパスワード認証を無効にする。既存のデータ領域に保存済みの公開鍵は OTA だけでは削除されない。
- `just ssh` を追加し、`just upload` とともにユーザー名の省略時に `nerves` を使用する。
- `.tool-versions` で Erlang 29.0.2、Elixir 1.20.0-otp-29、just 1.59.0 を固定した。ライブラリの対応範囲と CI の互換性マトリクスは維持した。
- チーム内の Nerves システムとコミットメッセージ・PR タイトルの記述規約を統一した。

## 実機検証

| 項目 | 結果 |
| --- | --- |
| ホスト | ThinkPad / LMDE 7 |
| 対象 | Raspberry Pi 3 / ARMv7、公式 DSI ディスプレイ |
| 実機検証時のコミット（整理前） | `52d7dacdb4207f35f902f03d088406e223337905` |
| システム | キャッシュ済み portable 2.1.0-dsi-media.0 |
| ファームウェア | sample_app 0.1.0 |
| UUID | `d4af7963-4663-58ae-7c1d-1c2098b1f0ab` |
| mise によるツール導入 | OTP 29.0.2 と Elixir 1.20.0-otp-29 の導入に成功 |
| LovyanGFX | 1.3.1 に更新し ARMv7 NIF と firmware の構築に成功 |
| 既存アプリからの OTA | hello_nerves_espnow から slot B に更新、12.263 秒、Valid (B) |
| SSH パスワード認証 | 公開鍵認証を無効にした接続で IEx にログイン成功 |
| 描画 | BasicOps、MovingIcons、BasicOps の順に実行し、すべて :ok。画面表示も目視確認 |
| パスワードのみの OTA | slot A に更新、14.609 秒、再起動後 Valid (A) |
| 再起動後の SSH | 公開鍵認証を無効にした接続で再度ログイン成功 |

### 再現手順

リポジトリルートで実行する。HOST は実機の固有ホスト名または IP アドレスに置き換える。

```sh
mise install
tools/update_lovyangfx 1.3.1
make check-lgfx-version
just firmware rpi3
just upload rpi3 HOST
ssh -o PubkeyAuthentication=no nerves@HOST
```

IEx で以下を実行し、画面表示を確認した。

```elixir
SampleApp.basic_ops()
SampleApp.moving_icons()
SampleApp.basic_ops()
```

次に公開鍵認証を明示的に無効にして OTA を実行した。

```sh
SSH_OPTIONS="-o PubkeyAuthentication=no" just upload rpi3 HOST
ssh -o PubkeyAuthentication=no nerves@HOST
```

いずれもパスワード入力を求められ、更新とログインに成功した。

## 発生した問題と対処

- ホスト OTP 28 と対象 OTP 29 の不一致: `.tool-versions` で解消。
- Git 管理外の LovyanGFX キャッシュのバージョン不一致: `tools/update_lovyangfx 1.3.1` で解消。ローカル変更がある場合は実行前に退避する。
- ビルド中の `ELFCLASS32` 警告: ホスト側で ARMv7 NIF の読み込みに失敗した警告。firmware 生成は成功し、対象実機で描画できることを確認した。警告自体の解消は本変更の対象外。
- `nerves.local` の名前解決と `mix nerves.discover` による検出に失敗したが、固有ホスト名で SSH 接続できた。検出に失敗した原因は未特定。
- Hex 認証期限切れの警告は表示されたが、公開依存関係の取得とビルドは成功した。

OTA 後の NervesMOTD には Ethernet と Wi-Fi の両アドレスが表示された。以前のデータが残っている可能性があるため、新規 microSD への書き込み時の Wi-Fi 設定やネットワーク設定の永続化は今回の結果から保証しない。

## ローカル品質検査と CI

実機検証後、整理前のコミット `40482b9d90872573b402747005818f51311da983` で `just setup` と `just check` を実行した。すべてのコマンドが正常終了した。

| 項目 | 結果 |
| --- | --- |
| 整形・静的検査 | PASS |
| フォント検査 | 必須 464 glyph、PASS |
| ライブラリテスト（native を含む） | 67 passed、4 excluded |
| Quickstart ホストテスト | 26 passed |
| HexDocs 生成・Hex パッケージ構築 | PASS |
| REUSE 3.3 | PASS（118 / 118 ファイル） |
| 差分の空白検査 | PASS |
| GitHub Actions | [CI 成功（整理前のコミット）](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/49106336691) |

ホストテスト中のエラーログは異常系の検証によるもので、テストは成功した。実機検証時のコードは変更せず、検証記録のみ追記してコミットを整理する。整理後の CI は別途確認する。

## ユーザー名の省略への対応

上記の実機検証はユーザー名を `nerves` に固定した構成で行った。その後、Circuits Quickstart と同様に SSH のユーザー名に依存しないパスワード認証へ変更した。

- NervesSSH の `daemon_option_overrides` と OTP SSH の 4 引数の `pwdfun` を使用する。
- パスワードは従来どおり `nerves`。ユーザー名は照合しない。
- NervesSSH 標準の動作に合わせ、同一接続内のパスワード認証失敗が 3 回に達したら切断する。接続をまたぐ試行回数の制限ではない。
- 公開鍵を指定した場合は専用 callback を設定せず、SSH の認証方式を公開鍵に限定する。以前に保存された公開鍵は OTA では削除されない。
- `just ssh` と `just upload` は旧 firmware との互換性を維持するため、既定のユーザー名 `nerves` を引き続き使用する。
- callback のホストテストを追加した。実機では旧構成からの OTA 後、次の接続と OTA を再検証する。

```sh
ssh -o PubkeyAuthentication=no HOST
ssh -o PubkeyAuthentication=no nerves@HOST
ssh -o PubkeyAuthentication=no other@HOST
SSH_OPTIONS="-o PubkeyAuthentication=no" just upload rpi3 HOST
```

いずれも正しいパスワードで接続できること、誤ったパスワードで接続できないことを確認する。

### ユーザー名省略対応の検証結果

コミット `7335c65782b95b22e57090155a9dec7aba60922f` で次の結果を確認した。

| 項目 | 結果 |
| --- | --- |
| ライブラリテスト | 67 passed、4 excluded |
| Quickstart ホストテスト | 30 passed |
| REUSE 3.3 | PASS（120 / 120 ファイル） |
| その他の just check | PASS |
| GitHub Actions | [CI 成功](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/49107877306) |
| Raspberry Pi 3 firmware | 構築成功、UUID `9a061a66-c0d4-50f5-7c72-cb6549e6d5f2` |
| 旧構成からの OTA | 12.193 秒、再起動後 Valid (A) |
| ユーザー名を省略した SSH | `ssh -o PubkeyAuthentication=no HOST` で IEx ログイン成功 |

標準のパスワード案内に PC 側のユーザー名が表示され、どのパスワードを入力するか分かりにくかった。認証そのものは正常だった。

### パスワード案内の改善

Circuits Quickstart と同じく `auth_method_kb_interactive_data` の 3 引数 callback を使用し、次の案内を表示する。ユーザー名に依存せず、入力のエコーを無効にする。

```text
LovyanGFX Quickstart
Demo password: nerves
Password:
```

デモ用構成だけで有効にする。公開鍵専用構成、パスワード照合、失敗回数の制限、OTA の処理は変更しない。SSH クライアントによっては案内が表示されない場合がある。案内の戻り値を確認するホストテストを追加した。

### 最終構成の検証結果

コミット `ebd93ffcf1183eec0868942ee98b548a7fef7140` の実装で検証した。

| 項目 | 結果 |
| --- | --- |
| ライブラリテスト | 67 passed、4 excluded |
| Quickstart ホストテスト | 31 passed |
| REUSE 3.3 | PASS（120 / 120 ファイル） |
| その他の just check | PASS |
| GitHub Actions | [CI 成功](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/49108543490) |
| Raspberry Pi 3 firmware | 構築成功、UUID `f381525f-fd70-55dc-7622-651f1cfcb3ae` |
| 旧構成からの OTA | 16.420 秒、再起動後 Valid (B) |
| ユーザー名省略 SSH | 公開鍵認証を無効にして IEx 接続成功 |
| パスワード案内 | LovyanGFX Quickstart / Demo password: nerves の表示を確認 |
| 描画 | BasicOps、MovingIcons、BasicOps の順に呼び出し、すべて :ok |
| パスワードのみの OTA | slot A への書き込み成功、12.301 秒 |

OpenSSH が付加する `(user@host)` はクライアント側の表示である。任意のユーザー名を明示した接続では再入力の案内を確認したが、そのログだけでは正しいパスワードでのログインや 3 回目の失敗による切断は確認できない。3 回目の切断はホストの単体テストで確認済み。

以上で今回の Pi 3 向けデモの主目的を達成した。実装は変更せず、検証記録のみ追記する。

## 未確認事項

- 別の PC からの接続、今回の変更後のタッチ操作、新規 microSD への書き込み。
- 公開鍵のみを指定した firmware の再構築・実機検証。
- Raspberry Pi 4 の実機検証。
- 明示的な別ユーザー名での正常ログイン、誤ったパスワードによる 3 回目の切断、最終 OTA（slot A）後の再接続・起動検証。
- 検証記録追記後の CI。

実機ログに含まれる Wi-Fi 認証情報やネットワーク固有の情報は記録しない。
