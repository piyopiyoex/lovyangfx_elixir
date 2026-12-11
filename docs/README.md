# ドキュメント案内

初めて使う場合は、まず [Nerves Quickstart](../examples/nerves_rpi3/README.md) で実機構成と描画を確認してください。

## 利用者向け

| 知りたいこと | 文書 |
| --- | --- |
| 共通 API の基本的な使い方 | [共通 API ガイド](common-api-guide.md) |
| すべての共通命令・入力範囲・エラー | [共通 API 仕様](api-compatibility.md) |
| 既存 start / render API からの移行 | [移行ガイド](migration-guide.md) |
| 回転・色深度・変形デモの期待結果 | [拡張ビジュアル検証](visual-extended.md) |
| 日本語フォントの保証範囲 | [フォント coverage](font-coverage.md) |
| Raspberry Pi 3 の構築・OTA・デモ | [Nerves Quickstart](../examples/nerves_rpi3/README.md) |

## 開発・保守

- [API 整合化ロードマップ](api-alignment-roadmap.md): 検証済み範囲と後続 Issue
- [ADR](adr/README.md): 長期的な設計判断
- [作業記録](worklog/README.md): 実装・実機検証の経緯
- [低色深度 framebuffer の修正記録](worklog/20261211-nerves-low-depth-palette-framebuffer.md): D1 crash investigation と修正
- [CHANGELOG](../CHANGELOG.md): リリース・未リリース変更
