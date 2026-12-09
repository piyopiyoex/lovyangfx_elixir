# Nerves サンプルの Quickstart 化

日付: 2026-12-09

## 背景と方針

既存の `examples/nerves_rpi3` を、LovyanGFX の機能を IEx から試せる独立したリファレンスアプリへ改善する。ライブラリの公開 API、NIF、LovyanGFX 1.3.1、Nerves 1.15.2、カスタムシステムの固定コミット、および lockfile は変更しない。

参考:

- [Circuits Quickstart](https://github.com/elixir-circuits/circuits_quickstart): host/target 設定、IEx、firmware validation。
- [nerves_system_rpi3_dsi_media](https://github.com/piyopiyoex/nerves_system_rpi3_dsi_media/tree/37b59492bf6b531288265883e27b6877e222f22d): DSI overlay、fwup の slot 構成。
- papapa-link-lite の conductor は参照候補だが、GitHub から取得できなかったため、この変更では実装を参照していない。

## 実装

- `config/host.exs` と `config/target.exs` に設定を分離。Nerves 1.15 の release API と Shoehorn は維持する。
- 既存の showcase と `SampleApp.draw/0` を維持。hello、RGB、図形、四隅マーカー、MovingIcons を IEx から実行できるようにする。
- 一つの supervised GenServer でサンプルの操作を直列化。静止画への切り替え前に MovingIcons を停止し、テキスト設定を初期化する。ライブラリを直接呼ぶ操作は対象外。
- target では framebuffer の出現を最大 5 秒待つ。描画サイズの一致をチェックし、エラー時はログを残して IEx から再試行できるようにする。ネイティブクラッシュやハングの回復は対象外。
- StartupGuard と heartbeat 設定を追加。OTP アプリ起動の確認と LCD 描画の確認を区別する。
- `rpi_7inch` boot profile は任意指定。固定コミットから元の fwup テンプレートを展開し、`config.txt` リソースのみ差し替える。依存ソースを直接変更せず、生成物は Git 管理外とする。未指定時は従来の system default を維持する。
- サンプル独自の ExUnit、ホスト CI、導入・OTA・トラブルシューティング文書を追加。

## 検証状況

| 項目 | 状態 |
| --- | --- |
| 改善前の `mix firmware`、OTA、`SampleApp.draw()` | 既存作業記録で成功（目視未確認） |
| 改善後のソース・設定・差分の静的確認 | 実施 |
| 改善後の `mix format` / コンパイル / ExUnit | ホストで成功（13 passed、2026-12-10） |
| 改善後のホスト向け NIF の再構築 | 成功（x86-64、2026-12-10） |
| 改善後の CI | 未実施 |
| `rpi_7inch` の実際の profile 生成と fwup ビルド | 未実施 |
| 実機への書き込み・LCD 目視確認 | 未実施 |
| OTA 後の firmware validation と再起動・slot 永続化 | 未実施 |

改善前の検証結果は [以前の作業記録](20261208-nerves-rpi3-example.md) を参照する。改善後の結果として転記しない。

## 次の検証

1. `examples/nerves_rpi3` で README のホストチェックを実施し、フォーマット・コンパイル・ExUnit の成功を確認する。
2. ディスプレイの型番を確認し、該当する場合は profile 生成と `.fw` のビルドを行う。
3. 予備 microSD で起動。IEx で全サンプルを順に実行し、RGB の色順、四隅、文字、MovingIcons から静止画への復帰を目視確認する。
4. OTA と再起動を行い、boot overlay と validation / slot の永続化を確認する。
5. 検証した基板、パネル、解像度、firmware のコミット、ログを記録する。

## 対象外

公式 MovingIcons との完全な視覚的互換性、Nerves 2.x 移行、ビルド済み firmware の配布、別のパネル向け profile、自動実機テストは別途検討する。

## 2026-12-10 ホスト側の検証

LMDE 7、Elixir 1.20.3、Erlang/OTP 29.1.3、Nerves Bootstrap 1.17.4 の環境で検証した。

- パッチの適用：成功
- `MIX_TARGET=host mix deps.get --check-locked`：成功
- `MIX_TARGET=host mix format`：成功
- `MIX_TARGET=host LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix compile --warnings-as-errors`：成功
- NullBackend を利用した ExUnit：13 passed

### 検証中に修正した問題

`display_profile_test.exs` の sigil の区切り文字に問題があったため、`~S(...)` を `~S|...|` に変更した。修正後、すべてのテストが成功した。

また、初回のホスト側検証時に `wrong ELF class: ELFCLASS32` が発生した。以前の ARMv7 向けビルド成果物が参照された可能性がある。再検証時には当該警告は発生していない。

### ホスト向け NIF の再構築

以下のコマンドでホスト向け NIF を再構築した。

```sh
env -u LOVYANGFX_ELIXIR_SKIP_NATIVE \
    MIX_TARGET=host \
    MIX_ENV=test \
    mix deps.compile lovyangfx_elixir --force

file -L _build/test/lib/lovyangfx_elixir/priv/lovyangfx_nif.so
```

C++ コンパイルとリンクに成功し、`ELF 64-bit LSB shared object, x86-64` であることを確認した。ホスト向け NIF を配置した状態でのテスト、および ARMv7 への再切り替えは未検証である。ホストとターゲット間のビルド成果物の分離については引き続き確認する。

### 残課題

- ホスト向け NIF を配置した状態での ExUnit の再実行
- 親ライブラリの回帰検証
- ARMv7 への再切り替えと改善後の Nerves ファームウェア構築
- DSI display profile の実機検証
- 全描画サンプルの目視確認
- OTA 更新後の再起動およびファームウェア検証状態の確認

## 2026-12-10 実機 smoke test

固定コミット `d33d3ef` の Quickstart を、`NERVES_DISPLAY_PROFILE` 未指定の既存 system default で検証した。対象は Ethernet 接続の Raspberry Pi 3 `nerves-mn30.local`。パネルの型番は確認できていない。

| 検査 | 結果 |
| --- | --- |
| 親ライブラリの `mix test --include native` | 38 passed、framebuffer / target の 4 件を除外 |
| Quickstart のホストテスト | 13 passed |
| `rpi_7inch` profile 生成 | 固定システムから生成成功。profile を組み込んだ firmware と実機起動は未確認 |
| ARMv7 NIF と firmware | ホスト向け NIF の後に ARMv7 NIF を再構築し、firmware 生成成功 |
| OTA と起動 | slot B への書き込み、再起動、SSH 接続成功。firmware UUID `589077c7-fb20-5b63-3f58-cac542bad7f6` |
| firmware validation | StartupGuard により `:validated`、`firmware_slots()` は `%{active: "b", next: "b"}` |
| 描画 API | hello、colors、orientation、shapes、showcase と MovingIcons の開始・停止が `:ok`。静止画への切り替えも成功 |
| MovingIcons | timings の取得値は約 22.5 秒。これはアニメーション開始時のブート時間であり、FPS ではない。物理画面での動作は未確認 |

実機の `/dev/fb0` は 800 × 480、32 bits per pixel、stride 3200 と報告した。各 API の戻り値は表示品質を保証しない。色順、向き、文字の収まり、動画の滑らかさは実際のパネルでの目視確認が必要。

## 2026-12-10 framebuffer console の切り離し

実機写真で Logger と IEx の文字がデモに重なっていた。Pi では `tty1` がカーネルコンソールに指定され、`vtcon1` は `(M) frame buffer device` で `bind=1` だった。showcase の描画後に `/dev/tty1` へ文字を書き込むと、`/dev/fb0` の SHA-256 が変化した。`bind` に `0` を書き込んで再描画すると、同じ端末出力で画素は変化しなかった。

Quickstart の実機設定で描画前に framebuffer console を切り離し、Logger を RingLogger に接続した。修正した firmware `d3d67a0b-91c8-5777-9496-2a8efe052672` を OTA 後、SSH IEx で `:validated`、`bind=0`、800 × 480 を確認した。起動時の showcase と再描画後の画素は一致し、colors への切り替えで画素は変化した。再描画後の `tty1` 出力で画素が変化しないことと、起動時・再描画時のログを RingLogger から取得できることを確認した。

## 実機の目視確認

利用者が RGB カラーバー、orientation の四隅、showcase の文字とレイアウトを確認した。MovingIcons は動作するが、背景が青く見えると報告された。32-bit framebuffer から取得した背景画素は `ff 00 00 00` で、静止画の黒は `00 00 00 ff` だった。MovingIcons の sprite を 16-bit に変更して試したが背景は青いままだったため、その変更は採用していない。sprite の転送と framebuffer の pixel format の組み合わせは引き続き調査が必要。

### MovingIcons の色修正

`hello_nerves_lovyangfx_7inch` のホスト描画を基準とし、Pi の 32-bit framebuffer に描く場合は RGB565 の sprite を合成してから B・G・R・A の順に転送する。背景の黒を実機で確認した後、アイコンの色化けも再現できた。両プロジェクトのアイコン素材は同一で、LovyanGFX 1.3.1 の読み込み時に RGB565 定数のバイト順を明示すると、参照画像と同じ青、黄、赤になった。

firmware `4de66082-b954-5d26-aa5a-256db1d2fdba` を OTA 後、実機の framebuffer を 120 ms 間隔で読み取り、フレームの変化を確認した。取得した画像では黒背景と参照画像のアイコン色を確認した。正しいパレットにのみ含まれる画素は 72,729、バイトを入れ替えたパレットにのみ含まれる画素は 0 だった。ホストでは `mix test --include native` が 38 件成功し、framebuffer / target の 4 件は除外された。

原因、upstream 比較、残る検証範囲は [MovingIcons の framebuffer 色化け](20261210-movingicons-framebuffer.md) にまとめた。

### 起動時の MovingIcons

Quickstart の起動時デモを MovingIcons に変更した。`SampleApp.draw()` は静止画 showcase の互換エイリアスとして維持する。ホストテストは 14 件成功。firmware `7154d386-83d9-5702-d2c1-03d720f305c0` を Pi に OTA 後、firmware の validation と起動時の `LovyanGFX moving_icons: ok` ログを確認した。
