# 共通 API 整合化ロードマップ

状態: Phase 1〜4 の初期実装と Raspberry Pi 3 の主要共通 API 実機検証済み。Phase 5 の主要検証・移行ガイド整備済み。最終レビューで発見した数値引数の事前検証と direct BGRA32 の低色深度転送を修正し、後続課題を Issue に分離した。親 Issue: #5。統合 PR: #13。共通仕様: [api-compatibility.md](api-compatibility.md)。

## 追加検証状況（2026-12-11）

以下は前日の検証記録に対する追記である。

- `eb916f8` の修正後、ライブラリ66件成功（4件除外）、SampleApp 26件成功、日本語保証文字集合464文字の検査成功、HexDocs 生成成功。
- Pi 3 / direct BGRA32 で D1 実行時の再起動を調査し、パレット変換コールバックの不足および RGB332 変換の問題を NIF 側で修正した。
- 修正後の ARMv7 NIF のビルドと OTA 更新が成功。D1/D2/D4/D8/D16/D24/T、R0〜R7 の API 呼び出しと物理表示を確認した。BasicOps → MovingIcons → BasicOps の実機回帰も成功。
- firmware は `:validated` / `Valid (A)`。修正前後の boot ID は一致し、最終確認時の uptime は1時間15分、メモリ使用量は58 MB（7%）。上記の実機回帰中に再起動は発生しなかった。
- 共通仕様、最小保証文字集合、共通描画および共通拡張デモのソースは AtomLGFX 側と同一の Git blob である。
- 既存の後続 Issue は維持する。詳細は [低色深度の実機検証記録](worklog/20261211-nerves-low-depth-palette-framebuffer.md) と [拡張デモ](visual-extended.md) を参照する。

| 段階 | 対応 | 状況 |
| --- | --- | --- |
| Phase 1 | 色・datum の基準確定、修正、適合テスト | 初期実装・ホスト検証・Pi 3 の代表色と datum 12 種の目視確認済み |
| Phase 2 | facade、操作名、初期化・終了、戻り値、エラー・旧 API 移行 | 初期実装・ホスト検証・Pi 3 の初期化／終了／再初期化を確認。一部移行・エラー契約は残作業 |
| Phase 3 | :screen、スプライト ID、転送先、画面反映 | 初期実装・ホスト検証・Pi 3 の合成・透過・リソースエラーを確認 |
| Phase 4 | フォント、sprite lifecycle、画像転送、pivot・zoom | 初期実装・ホスト検証・Pi 3 の主要描画を確認。文字集合・残る適合性は後続 |
| Phase 5 | 共通サンプル、適合性、実機、移行ガイド | 主要実機検証・共通サンプル目視確認・移行ガイド整備済み。残る適合性・他実機の検証は未完了 |

## Phase 1 の変更点

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange / tft_orange: 0xFD20 → 0xFDA0、purple / tft_purple: 0x8010 → 0x780F、pink: 0xFC9F → 0xFE19。既存別名を維持し、AtomLGFX の主要色を追加する。
- `Color.color565/3` などの共通変換 API、名前付き色関数、RGB チャンネル形式を追加。`rgb565/3` は非推奨。
- `Color.normalize/1` の旧 `unknown_color` / `invalid_rgb_channel` を `{:invalid_color, input}` に統一し、`TextDatum.normalize/1` の旧 `unknown_text_datum` を `{:invalid_text_datum, input}` に統一する。centre 別名は center に正規化する。これらは既存のエラーにパターンマッチするコードに影響する。

上流 LovyanGFX の 1.3.0 と 1.3.1 の enum.hpp は同一 blob であることを GitHub から取得して確認した。バージョンの変更は行わない。旧色の見た目を維持する場合は変更前の RGB565 数値を直接指定する。

## 検証状況（2026-12-10）

- `just format`、`just check`、`git diff --check` 成功。ライブラリ 60 件、Quickstart 22 件成功、失敗 0 件、実機専用タグ 4 件除外。旧 API の非推奨警告は残る。
- Raspberry Pi 3 / 公式 7 インチ Touch Display（800 × 480、direct BGRA32）で主要共通 API の手動検証 9 グループを完了した。RGB565 画像転送、回転時の転送、スプライト変形で発見した色化けは修正・再検証済み。
- Phase 1〜4 検証時の firmware `4877f900-9312-596f-37ef-cf566db26b18` は validation 済み。既存デモの IEx による切替は成功。最終版のデモ目視・タッチ操作は別途確認する。
- 詳細: [実機検証記録](worklog/2026-12-10-api-alignment-hardware-validation.md)、[ADR 0002](adr/0002-direct-bgra32-image-transfer.md)。各 Phase の作業記録は初期実装時点の履歴として残す。

- 共通サンプル追加後は Quickstart 24 件成功、Pi 3 の firmware `958ae51e-84b2-5650-37c8-4b7b67dcef6c`（partition A、valid）で目視確認済み。詳細は [共通サンプル作業記録](worklog/2026-12-10-common-drawing-sample.md)、[移行ガイド](migration-guide.md)。
- ESP32-S3 / ILI9488 と Pi 3 の共通描画サンプルの同時表示を利用者が目視確認した（写真は上記の作業記録を参照）。
- 最終回帰では BasicOps / MovingIcons / common_drawing の目視と IEx からの7回の切替が成功した。最終レビューの数値引数検証修正後（`6b5f248`）はライブラリ61件・Quickstart 24件成功、失敗0件、実機専用4件除外、CI成功。後続の direct BGRA32 低色深度修正後の最終実機回帰は上記の2026-12-11記録を参照する。

## Phase 5 の残作業

- 共通仕様の追加適合性・引数範囲・エラー分類・非推奨 API は [AtomLGFX #26](https://github.com/piyopiyoex/atomlgfx/issues/26) で追跡する。
- フォントの最小保証文字集合は [AtomLGFX #27](https://github.com/piyopiyoex/atomlgfx/issues/27)、同期・排他制御、メモリ不足時の動作と性能は [AtomLGFX #30](https://github.com/piyopiyoex/atomlgfx/issues/30) で追跡する。
- 透過付き変形などの追加実機ケースを確認する。MovingIcons の実装整合化自体は対象外。
- [#14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14): 4 件の実機専用テスト、SHARP Brain の buffered RGB565 実機、Pi 4、未検証の framebuffer 形式・転送経路を区別して記録する。回転 0〜7 の画像転送はホストで検証済みだが、別機種・別 framebuffer 構成の実機確認は未完了。
- AtomLGFX 側では ESP32-S3 の共通描画、既存デモ6種の実行回帰、契約テスト、目視 A〜F、既知の標準ライブラリ互換性対策が完了した（[PR #25](https://github.com/piyopiyoex/atomlgfx/pull/25)）。旧バッチ移行実例・全仕様の適合性は別途確認する。

関連: [Phase 1](worklog/2026-12-10-api-alignment-phase1.md)、[Phase 2](worklog/2026-12-10-api-alignment-phase2.md)、[Phase 3](worklog/2026-12-10-api-alignment-phase3.md)、[Phase 4](worklog/2026-12-10-api-alignment-phase4.md)。旧 PR #10〜#12 は #13 に統合済み。各フェーズの完了条件は親 Issue に従う。
