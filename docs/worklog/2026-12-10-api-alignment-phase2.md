# 2026-12-10 共通 API 整合化 Phase 2

親 Issue #5。Phase 1 PR #10 の head を起点とする。

## 実装

- `LovyanGFX.init/0,1`、render/2、display/0、close/0、set_rotation/1 を追加。start/0,1 は非推奨化するが従来の :already_started とオプション契約は維持する。
- native render・寸法・回転照会の暗黙初期化を廃止。未初期化は {:error, :not_initialized}。初期化済みの init は {:error, :already_initialized}。
- close はスプライト・フレームバッファーを解放する。MovingIcons が実行中の場合は resource_busy とし、明示的な停止後に終了する。ネイティブデモのアルゴリズム・API は変更しない。
- render/2 の display オプション、空リスト no-op、末尾の重複反映防止、エラー時の自動反映中止を native と Null backend に追加。ターゲットを呼び出しの前後で :screen に戻す。
- Null backend は初期化状態、回転、反映回数を記録する。描画の正しさや並行性を証明するものではない。
- Font.normalize/1 に :ascii / :jp を追加し、既存フォント名は維持する。フォント状態の完全な互換性は Phase 4 で検証する。
- Errors.format_error/1 を追加。未分類のネイティブ理由は native_error で保持する。旧 render/1 の入力エラー・ネイティブエラー・未初期化時の戻り値の変更は破壊的変更として扱う。

## 共通 API の例（初期実装）

```elixir
alias LovyanGFX, as: LGFX

:ok = LGFX.init(opts)
:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_text_color, :white},
  {:set_text_datum, :middle_center},
  {:draw_string, "Hello", div(LGFX.width(), 2), div(LGFX.height(), 2)}
])
:ok = LGFX.close()
```

opts は環境固有の設定。Phase 4 で set_font を含む正式な共通サンプルを追加する。

## 残作業・制約

- Phase 1 の PR #10 が未マージのため、その head から積み上げる PR とする。Phase 1 を先にレビュー・マージし、Phase 2 の base を main に変更する。
- Phase 2 の全操作についての引数範囲・既存命令の移行・ネイティブエラー理由の網羅的な整合は未完了。共通の整数スプライト ID、転送先、リソースエラーは Phase 3、フォント切替の状態維持・画像・sprite lifecycle は Phase 4 で扱う。
- ネイティブ MovingIcons の起動は従来通り独自の初期化経路を持つ。Null backend の操作は単一利用者を前提とし、ネイティブの排他制御・描画を再現しない。独自 backend は close/0、render/2 を実装することで新 API に対応できる。
- Elixir/Mix・必要なネイティブビルド環境・実機は利用できない。ソース差分の静的確認のみ。追加 ExUnit、format、コンパイル、ネイティブビルド、実機検証は未実施。


## 検証手順

- `mix test test/compatibility`、`mix format --check-formatted`、`just check`
- 実機: close → init → 重複 init → 描画 → display: false と明示的 display → rotation → close → close → 再初期化。未初期化時の戻り値、描画結果、リソース解放・再利用を確認する。
- 既存 MovingIcons の通常の起動・停止を壊していないことを回帰確認する。新規 MovingIcons 実装は行わない。
