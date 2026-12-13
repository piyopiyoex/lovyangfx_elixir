# CI 基盤の整備

## 変更

- 共通ジョブ構成、読み取り権限、concurrency、タイムアウト、action revision の固定、Dependabot を導入。
- just と CI の検査を共通化。静的検査とパッケージ構築の行列内での重複を解消。
- 既存の最低サポート版と新しい BEAM の native テスト、Nerves ホストテストを維持し、_build キャッシュを除去。
- CI と実機の検証範囲を明記。

## 確認状況

2026-12-12 の確認では、初回の CI（[48867682228](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/48867682228)）が 6 / 6 ジョブ成功。非推奨 API 削除後の main を取り込み、両方の作業記録を保持した。同期後の CI は別途確認する。

ブランチ情報では従来の保護設定は無効。継承を含む ruleset 一覧は空で、必須ステータスチェックの定義は見つからなかった。ジョブ名変更に伴う設定変更は不要と判断した（従来の branch protection 詳細 API は権限不足）。

分割した CI ジョブでは各品質検査の成功を確認した。開発者環境での `just setup` / `just check` の連続実行、実 firmware 構築、実機は未確認。

## 今後

カスタム Nerves システムの artifact 配布または Buildroot の CI 構築環境を整備し、Pi 3 の cross-build を検証する。共通 API の比較は別作業とする。
