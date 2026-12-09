# 旧 Nerves デモとの整合性と描画回帰検証

日付: 2026-12-10

## 方針

旧 `hello_nerves_lovyangfx_7inch` の良い点を Quickstart へ移す。ただし MovingIcons は公式 LovyanGFX デモに近い単純なアニメーションとし、システム情報・タッチ入力の収集や overlay 更新プロセスは追加しない。既存のライブラリ API は互換性のため維持する。起動時の MovingIcons も維持する。

## 実装

- 旧 BasicOps を独立した IEx シーンとして再構成。800 × 480、16-bit sprite、150 ms 間隔で public `render/1` を使用する。
- `SampleApp` の GenServer がシーンとタイマーを管理する。切り替え時に停止と sprite の解放を行い、古いタイマー通知を無視する。既存の `stop_moving_icons/0` は保持する。
- [MovingIcons の色修正](20261210-movingicons-framebuffer.md) の RGB565 から 32-bit B/G/R/A への転送を、対応する direct framebuffer 上の opaque `push_sprite` にも適用する。stride、offset、負の描画位置、画面端の clipping を考慮する。透明色、回転済み sprite、その他の出力形式の既存経路は変更しない。
- 既存の framebuffer ioctl shim に 32-bit の仮想 framebuffer を追加。実際の NIF を別 VM で起動し、色、画面外 clipping、offset、stride、最終 band、MovingIcons の複数フレームを検査する。任意の PPM キャプチャに対応する。
- Pi 4 のシステムを旧プロジェクトで使用した `d84a00d6e074e954a6dcb2c07202d4aa4ecf7aa5` に固定。両システムが `nerves_system_br 1.34.0` を要求することを確認した。Pi 4 の toolchain lock は旧プロジェクトから引き継いだ。プロファイルの生成先は target ごとに分ける。

## 検証

| 項目 | 状態 |
| --- | --- |
| パッチの適用・差分検査 | 静的確認 |
| C の ioctl shim コンパイル | `cc -Wall -Wextra -Werror` で成功 |
| Elixir コンパイル、format、ExUnit | 未実行（作業環境に Elixir / Erlang がない） |
| 新しい NIF のコンパイル、native pixel test | 未実行 |
| Pi 3 / Pi 4 の firmware ビルド、OTA | 今回の差分では未実行 |
| Pi 4 の依存解決、profile 生成 | 未実行 |
| SHARP Brain の実機回帰検証 | 未実行 |
| 同一ハードウェアでの FPS 比較 | 未実施 |

旧 worklog の成功結果は今回の追加変更に対する検証結果として扱わない。

## 残課題と対象外

1. ホストの format / compile / test、`mix test --include native` を実施する。
2. Pi 3 と Pi 4 で MovingIcons、BasicOps、静止画への切り替え、RGB 色順を確認する。
3. Pi 4 の DSI profile を生成し、予備カードで boot と OTA を検証する。
4. SHARP Brain の buffered RGB565 に regression がないことを確認する。
5. FPS は同じ hardware / framebuffer で比較する。`MovingIcons.timings/0` は開始時刻であり FPS ではない。

旧デモの boot splash は 16-bit の framebuffer への直接書き込みに依存している。32-bit の環境にそのまま移植せず、必要になった時点で別途検討する。Quickstart の起動時は既存の MovingIcons を使用する。SystemInfo / TouchInfo の復元は今回の対象外とする。

## 後続の検証・設計変更

この記録は二画面構成への変更前の段階を対象とする。後続のホスト検証（40 passed、4 excluded / Quickstart 18 passed）と Pi 3 の OTA、さらに BasicOps を既定の画面とする設計変更・タッチ対応（Quickstart 22 passed、Pi 3 実機確認）は [Quickstart の二画面構成とタッチ操作](20261210-quickstart-touch-navigation.md) を参照。Pi 4 の firmware 構築・実機検証は今回の完了条件から外した。
