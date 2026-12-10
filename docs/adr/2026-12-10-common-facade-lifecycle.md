# ADR: 共通 facade と初期化状態の管理

状態: 採用（実装中、実機未検証）。

## 決定

公開 facade を `LovyanGFX` とし、命令リストの描画を主経路とする。初期化状態は 既存のネイティブ framebuffer 状態とそのロック（Null backend は記録状態） を基準とする。新規の常駐プロセスや共有 Hex パッケージを導入しない。既存の公開 API は移行期間中維持し、共通 API に影響する変更は CHANGELOG と適合テストで記録する。自動画面反映と明示的反映を区別する。

## 影響

- `LovyanGFX.init/0,1`、render/2、display/0、close/0、set_rotation/1 を追加。start/0,1 は非推奨化するが従来の :already_started とオプション契約は維持する。
- native render・寸法・回転照会の暗黙初期化を廃止。未初期化は {:error, :not_initialized}。初期化済みの init は {:error, :already_initialized}。
- close はスプライト・フレームバッファーを解放する。MovingIcons が実行中の場合は resource_busy とし、明示的な停止後に終了する。ネイティブデモのアルゴリズム・API は変更しない。
- render/2 の display オプション、空リスト no-op、末尾の重複反映防止、エラー時の自動反映中止を native と Null backend に追加。ターゲットを呼び出しの前後で :screen に戻す。
- Null backend は初期化状態、回転、反映回数を記録する。描画の正しさや並行性を証明するものではない。
- Font.normalize/1 に :ascii / :jp を追加し、既存フォント名は維持する。フォント状態の完全な互換性は Phase 4 で検証する。
- Errors.format_error/1 を追加。未分類のネイティブ理由は native_error で保持する。旧 render/1 の入力エラー・ネイティブエラー・未初期化時の戻り値の変更は破壊的変更として扱う。

## 残作業・制約

- Phase 1 の PR #10 が未マージのため、その head から積み上げる PR とする。Phase 1 を先にレビュー・マージし、Phase 2 の base を main に変更する。
- Phase 2 の全操作についての引数範囲・既存命令の移行・ネイティブエラー理由の網羅的な整合は未完了。共通の整数スプライト ID、転送先、リソースエラーは Phase 3、フォント切替の状態維持・画像・sprite lifecycle は Phase 4 で扱う。
- ネイティブ MovingIcons の起動は従来通り独自の初期化経路を持つ。Null backend の操作は単一利用者を前提とし、ネイティブの排他制御・描画を再現しない。独自 backend は close/0、render/2 を実装することで新 API に対応できる。
- Elixir/Mix・必要なネイティブビルド環境・実機は利用できない。ソース差分の静的確認のみ。追加 ExUnit、format、コンパイル、ネイティブビルド、実機検証は未実施。
