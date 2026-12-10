# 共通 API 整合化ロードマップ

状態: 基本方針合意済み・実装中。親 Issue: #5。共通仕様: [api-compatibility.md](api-compatibility.md)。

| 段階 | 対応 | 状況 |
| --- | --- | --- |
| Phase 1 | 色・datum の基準確定、修正、適合テスト | 初期実装済み、未実行・実機未検証 |
| Phase 2 | facade、操作名、初期化・終了、戻り値、エラー・旧 API 移行 | 初期実装済み、未実行・実機未検証。一部移行・エラー契約は残作業 |
| Phase 3 | :screen、スプライト ID、転送先、画面反映 | 初期実装済み、未実行・実機未検証。生成・削除の共通化は Phase 4 |
| Phase 4 | フォント、sprite lifecycle、画像転送、pivot・zoom | 初期実装済み・未実行・実機未検証。文字集合・残る適合性は後続 |
| Phase 5 | 共通サンプル、適合性、実機、移行ガイド | 一部テストと仕様書を先行 |

## Phase 1 の変更点

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange / tft_orange: 0xFD20 → 0xFDA0、purple / tft_purple: 0x8010 → 0x780F、pink: 0xFC9F → 0xFE19。既存別名を維持し、AtomLGFX の主要色を追加する。
- `Color.color565/3` などの共通変換 API、名前付き色関数、RGB チャンネル形式を追加。`rgb565/3` は非推奨。
- `Color.normalize/1` の旧 `unknown_color` / `invalid_rgb_channel` を `{:invalid_color, input}` に統一し、`TextDatum.normalize/1` の旧 `unknown_text_datum` を `{:invalid_text_datum, input}` に統一する。centre 別名は center に正規化する。これらは既存のエラーにパターンマッチするコードに影響する。

上流 LovyanGFX の 1.3.0 と 1.3.1 の enum.hpp は同一 blob であることを GitHub から取得して確認した。バージョンの変更は行わない。旧色の見た目を維持する場合は変更前の RGB565 数値を直接指定する。

## 残作業

Phase 2 の初期実装は [作業記録](worklog/2026-12-10-api-alignment-phase2.md) を参照する。Phase 3 は [作業記録](worklog/2026-12-10-api-alignment-phase3.md) を参照する。Phase 4 は [作業記録](worklog/2026-12-10-api-alignment-phase4.md) を参照する。次は Phase 5 の共通サンプル・適合性・移行ガイドと検証を進める。旧 AtomLGFX のハンドル付き arity との衝突、Native / Null backend の初期化状態、close、同期・排他制御、既存利用者の移行に注意する。各フェーズの完了条件は親 Issue に従う。MovingIcons は対象外。

ホストの Elixir/Mix が利用できないため、実行テストは未実施。実機で文字基準位置12種と名前付き色を表示し、色と配置、旧バッチ再生成、ドライバー固有の挙動を確認する。
