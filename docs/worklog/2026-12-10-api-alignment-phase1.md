# 2026-12-10 共通 API 整合化 Phase 1

親 Issue #5。current main から作業ブランチを作成。公式 LovyanGFX 1.3.0 および 1.3.1 の enum.hpp を照合した（同一 blob）。合意済みの色・文字基準位置の修正と共通テストを先行実装。

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange / tft_orange: 0xFD20 → 0xFDA0、purple / tft_purple: 0x8010 → 0x780F、pink: 0xFC9F → 0xFE19。既存別名を維持し、AtomLGFX の主要色を追加する。
- `Color.color565/3` などの共通変換 API、名前付き色関数、RGB チャンネル形式を追加。`rgb565/3` は非推奨。
- `Color.normalize/1` の旧 `unknown_color` / `invalid_rgb_channel` を `{:invalid_color, input}` に統一し、`TextDatum.normalize/1` の旧 `unknown_text_datum` を `{:invalid_text_datum, input}` に統一する。centre 別名は center に正規化する。これらは既存のエラーにパターンマッチするコードに影響する。

## 検証

- 上流ヘッダーの照合、現行ソース・関連テストの静的確認: 実施。
- 共通 ExUnit テスト: 追加したが実行していない。
- Elixir/Mix は作業環境に存在しない。format、コンパイル、NIF ビルド、実機検証は未実施。
- 実機で名前付き色、datum 12種、描画結果を比較する。AtomLGFX は旧バッチを再生成し、未定義の値が拒否されることを確認する。
- MovingIcons は変更していない。
