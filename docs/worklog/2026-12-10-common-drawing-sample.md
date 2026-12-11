# 2026-12-10 共通描画サンプル（Phase 5）

## 目的と実装

AtomLGFX と LovyanGFX Elixir で同じ描画命令列を使用できることを、独立した静止画サンプルで確認する。
共通の [`SampleApp.CommonDrawing.commands/2`](../../examples/nerves_rpi3/lib/sample_app/common_drawing.ex) は画面サイズのみを引数に取り、
初期化や実際の描画処理には依存しない。200 × 144 の固定領域を中央に配置するため、
異なる画面サイズでも同じ構図を比較できる。必要な画像データはコンパイル時に生成する。

入口は `SampleApp.common_drawing/0`（Quickstart の IEx）。既存の表示設定、公開 facade、描画の排他制御を利用する。
既存の MovingIcons、既定起動モード、公開 API、共通仕様書は変更しない。
第三の Hex パッケージは作成せず、共通描画モジュールを両リポジトリで同期する。

## 確認項目

- `:ascii` と datum によるタイトル、3 色の矩形と LE RGB565 の 3 色画像が同じ色になること。
- 数値 ID の生成、選択中 sprite への非黒キー透過、画面への転送、pivot・90° 回転・1.5 倍拡大、削除。
- 正常時はスプライト ID 1、2 が解放されること。専用サンプル画面で未使用の ID を使う。
- 小さい画面を `{:error, {:unsupported_display_size, ...}}` で拒否すること。
- 途中失敗時は共通 render の契約どおりロールバックされない。再試行前に専用デモの表示を終了・再初期化するか、機器を再起動する。

## 検証

`examples/nerves_rpi3/test/common_drawing_test.exs` を追加した。200 × 144、320 × 240、480 × 320、800 × 480 で命令列を検査する。
ルートで `just format`、`just check`。Pi 3 firmware の再構築・OTA 後に IEx で実行する。

初期実装時点では Elixir/Mix がないため、新規テスト、format、ビルド、実機の表示結果は未確認だった。
既存の Pi 3 実機検証結果とは区別する。共通サンプルの表示品質、AtomVM 実機での動作、
日本語フォントの最小保証文字集合、移行ガイド、残るエラー契約の適合性は引き続き確認する。

## 追記: 2026-12-10 ホスト・実機検証結果

- `just check` 成功。Quickstart 24 件成功（2 件追加）、HexDocs 生成成功。ARMv7 クロスコンパイル・OTA 成功。firmware `monitor-lonely`（`958ae51e-84b2-5650-37c8-4b7b67dcef6c`）、partition A、valid。
- Raspberry Pi 3 の `SampleApp.common_drawing()` は `:ok`、利用者の目視確認も成功。BasicOps / MovingIcons への切替 API は `:ok`。最終版の既存デモの目視・タッチ操作は未確認。
- 両リポジトリの `common_drawing.ex` は同一 Git blob（`c79291afd7019cfe06d38e5fdc384fc0359dd1f9`）。
- [移行ガイド](../migration-guide.md) を追加した。公開 API と共通仕様書は変更しない。

## 追記: 2026-12-10 両プラットフォームの同時表示

XIAO ESP32-S3 / ILI9488（320 × 480、AtomVM `0.7.0-beta.0+git.e2cacc99`）でも `common_drawing ok` と実機の表示を確認した。Raspberry Pi 3 / 公式 7 インチ Touch Display（800 × 480、Nerves、direct BGRA32）と並べ、共通描画モジュールによる同じ構図を利用者が目視確認した。

![ESP32 と Raspberry Pi 3 の同時表示](../assets/common-drawing-cross-platform.webp)

枠、タイトル、色矩形、RGB565 画像、スプライトの合成・回転拡大の外観を確認した。写真は反射・露出・手ぶれがあるため、厳密な色一致やピクセル単位の一致を証明するものではない。共通サンプルの実機検証は完了とするが、個別 API の境界値やエラー契約、既存デモの最終目視・タッチ操作、他の framebuffer 構成については未確認事項として維持する。

AtomLGFX 側では、ホスト Elixir に存在する `Keyword.keys/1` が固定 AtomVM にないことを確認し、オプション検証をパターンマッチへ変更した。これは実行環境固有の問題であり、本リポジトリの公開 API と共通描画命令列は変更しない。

## 後続の ESP32 検証

AtomLGFX の [PR #25](https://github.com/piyopiyoex/atomlgfx/pull/25) で、既存デモ6種の実行回帰、共通 facade の契約検証、6画面の目視検証、診断 API の AtomVM 互換性修正・実機確認を完了した。AtomLGFX の最終ホスト検証は131件成功・失敗0件。共通仕様書は両リポジトリで同一 Git blob（`f66722aa001848032c93bd3b789fe810661e4275`）であることを確認した。本リポジトリの追加実機検証結果ではなく、最終版の既存デモ目視・タッチ操作などの残課題は維持する。

## 最終回帰検証（2026-12-10）

Raspberry Pi 3 の firmware `958ae51e-84b2-5650-37c8-4b7b67dcef6c`（partition A、Valid）で最終回帰検証を実施した。
BasicOps、MovingIcons、共通描画の目視確認とデモ切替に成功した。IEx からの7回の切替はすべて `:ok` を返した。
稼働時間は約2時間53分。長時間の連続描画負荷試験とは区別する。

## 最終コードレビューでの修正（2026-12-10）

`6b5f248` で `validate_ints/1` と `validate_numbers/1` の検証を修正した。`Enum.find/2` の未検出値と不正入力 `nil` が衝突していたため、エラーを明示的に返す `Enum.find_value/3` へ変更した。対象となる C int 範囲外の整数も事前に拒否する。7種類の不正入力を含む render がエラーを返し、NullBackend の状態を変更しないことを回帰テストで確認した。

`just format`、`just check`、`git diff --check`、HexDocs、GitHub Actions（6b5f248）が成功。ライブラリ61件・Quickstart 24件成功、失敗0件、実機専用4件除外。旧 API の非推奨警告は残る。ネイティブコードは変更していないが、修正後の Nerves firmware の再構築・実機検証は未実施。全入力範囲の厳密化は [AtomLGFX #26](https://github.com/piyopiyoex/atomlgfx/issues/26) で追跡する。
