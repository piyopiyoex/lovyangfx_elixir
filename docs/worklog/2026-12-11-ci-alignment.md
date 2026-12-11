# CI 基盤の整備

## 変更

- 共通ジョブ構成、読み取り権限、concurrency、タイムアウト、action revision の固定、Dependabot を導入。
- just と CI の検査を共通化。静的検査とパッケージ構築の行列内での重複を解消。
- 既存の最低サポート版と新しい BEAM の native テスト、Nerves ホストテストを維持し、_build キャッシュを除去。
- CI と実機の検証範囲を明記。

## 確認状況

実装時点では CI 結果、実 firmware 構築、実機は未確認。必須チェック設定も別途確認する。

## 今後

カスタム Nerves システムの artifact 配布または Buildroot の CI 構築環境を整備し、Pi 3 の cross-build を検証する。共通 API の比較は別作業とする。
