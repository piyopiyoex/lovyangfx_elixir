# 非推奨 API 削除後の実機回帰検証

- 日付: 2026-12-11
- 対象: [PR #18](https://github.com/piyopiyoex/lovyangfx_elixir/pull/18)、実機確認時のソース [`e4279d3`](https://github.com/piyopiyoex/lovyangfx_elixir/commit/e4279d38a919b569dac5e7ab2145c6161f371bb0)
- 目的: 非推奨の `LovyanGFX.start/0,1` と `LovyanGFX.Color.rgb565/3` の削除後も、現行の公開 API を利用した描画が動作することを確認する。

## 検証結果

- [変更後の CI](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/48780940411): 成功。ホスト側で削除対象の関数が公開されていないことを検証し、現行 API に移行した framebuffer テストおよび Quickstart のテストを確認した。
- Raspberry Pi 3 / 公式 7 インチ DSI タッチディスプレイ: 利用者による目視確認で問題なし。

実機では既存の [Nerves Quickstart](../../examples/nerves_rpi3/README.md) を利用する方針とした。今回の報告は目視確認の成功までで、個別のデモ実行ログ、タッチ入力の詳細、ファームウェアのビルド識別子、OTA の結果は記録していない。

## 移行と検証範囲

初期化は `LovyanGFX.init/0,1`、RGB565 の生成は `LovyanGFX.Color.color565/3` を使用する。バックエンド内部の `start` callback と MovingIcons の専用 API は維持する。今回の変更ではネイティブ描画実装を変更していない。

実機の目視結果と CI の結果を区別して記録する。Raspberry Pi 4、その他の framebuffer 構成や長時間動作については追加検証していない。
