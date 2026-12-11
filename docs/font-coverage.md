# 日本語フォントの最小保証文字集合

## 共通契約

`set_font(:jp)` に相当する `{:set_font, :jp}` が利用可能な構成では、[font-coverage.txt](font-coverage.txt) の Unicode コードポイントを最低限収録する。現行の集合は 464 文字（207 個の単独値・範囲）。集合への追加は許容し、削除・置換は互換性変更として扱う。全 Unicode への対応や完全な字形・メトリクスの一致を保証するものではない。`:ascii` (Font0) の文字集合はこの保証の対象外。

## 収録内容の確認結果

2026-12-11 の開発機でのフォントデータ解析（旧 Python 調査ツール）による結果。

| フォント | 収録コードポイント数 | データ容量 |
| --- | ---: | ---: |
| AtomLGFX `ui_font_ja_16_min` | 464 | 14,097 bytes |
| Nerves `lgfxJapanGothic_16` (LovyanGFX 1.3.1) | 4,425 | 159,271 bytes |
| 共通集合 | 464 | — |

AtomLGFX の全464文字が Nerves 側にも存在する。`こんにちは`、`日本語テキスト`、`温度 湿度 開始 停止`、`設定 確認 接続 切断 電源 エラー`、英数字を含む。半角 `!`、`?`、`$` などは最小集合に含まれない。

## 回帰チェック

各リポジトリで `just check-fonts`（`just check` にも含む）。AtomLGFX からは `just check-fonts-cross ../lovyangfx_elixir` で両方の実データと基準集合の一致を検証できる。Nerves の vendor が未取得なら `make check-lgfx-version` を先に実行する。通常の単体チェックでは別のリポジトリを必要としない。

`tools/check_fonts.exs` は標準 Elixir/OTP のみを使い、C のバイト配列・文字列リテラル、U8g2 の Latin グリフと Unicode lookup table を解析する。基準集合の不足、重複、形式エラー、vendor バージョン不一致を失敗として扱う。フォントデータの SHA-256 と収録数を表示する。データの追加は許容する。`elixir tools/check_fonts.exs --self-test` では合成データを用いたパーサーと欠落検出を検証する。

このチェックは収録コードポイントの検証であり、ビルドへの組み込み、文字の形、表示品質、全収録文字の実機描画を確認するものではない。AtomLGFX の JP 無効構成は `{:error, {:unsupported_font, :jp}}` を返す別の契約であり、収録ファイルの検査は JP の搭載状態を判定しない。

共通仕様・チェックツール・基準集合は両リポジトリで同期して維持する。LovyanGFX の更新やサブセットの再生成時は両方のチェックを実行する。
