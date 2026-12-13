# 作業記録

作業記録は、実装や実機検証の「経緯・根拠・未確認事項」を残す開発者向け資料です。利用者向けの手順は [API ガイド](../api-guide.md) と [Nerves Quickstart](../../examples/nerves_rpi3/README.md) を参照してください。

## API の実装と検証

| 日付 | 内容 |
| --- | --- |
| 2026-12-10 | [共通 API 整合化の実装記録](2026-12-10-api-alignment.md) |
| 2026-12-10 | [共通 API の Raspberry Pi 3 実機検証](2026-12-10-api-alignment-hardware-validation.md) |
| 2026-12-10 | [共通描画サンプルと両プラットフォーム検証](2026-12-10-common-drawing-sample.md) |
| 2026-12-11 | [日本語フォントの追加適合性検証](2026-12-11-font-coverage.md) |
| 2026-12-11 | [低色深度 framebuffer の crash investigation と修正](20261211-nerves-low-depth-palette-framebuffer.md) |
| 2026-12-11 | [非推奨 API 削除後の実機回帰検証](2026-12-11-deprecated-api-removal-validation.md) |

Phase 1〜4 の逐次メモは上の実装記録に統合しました。個々の変更履歴は Git commit history に残っています。

## Quickstart の改善

| 日付 | 内容 |
| --- | --- |
| 2026-12-08 | [LovyanGFX 1.3.1 への更新](20261208-lovyangfx-1-3-1.md) |
| 2026-12-08 | [Raspberry Pi 3 向け Nerves サンプル](20261208-nerves-rpi3-example.md) |
| 2026-12-09 | [Nerves サンプルの Quickstart 化](20261209-nerves-quickstart-polish.md) |
| 2026-12-10 | [MovingIcons の framebuffer 色化け](20261210-movingicons-framebuffer.md) |
| 2026-12-10 | [旧 Nerves デモとの整合性と描画回帰検証](20261210-quickstart-demo-parity.md) |
| 2026-12-10 | [Quickstart の二画面構成とタッチ操作](20261210-quickstart-touch-navigation.md) |
| 2026-12-10 | [開発用 justfile の追加](20261210-justfile.md) |
| 2026-12-13 | [Quickstart のパスワード認証と開発環境の整備](2026-12-13-quickstart-password-auth.md) |

## CI・品質検査

| 日付 | 内容 |
| --- | --- |
| 2026-12-11 | [CI 基盤の整備](2026-12-11-ci-alignment.md) |
