# 日本語フォントの追加適合性検証（2026-12-11）

関連: PR #13、AtomLGFX Issue #27。

開発機で旧フォント解析ツールを用い、Nerves の vendored LovyanGFX 1.3.1 `lgfxJapanGothic_16` と AtomLGFX の現行サブセットを比較した。Gothic 16 は 4,425文字 / 159,271 bytes、AtomLGFX は 464文字 / 14,097 bytes、共通464文字、AtomLGFX 固有0文字。共通の[最小保証文字集合](../font-coverage.md)を固定基準として両リポジトリに記録し、Elixir の回帰チェックを追加する。

AtomLGFX の JP 無効構成でのエラー契約、JP 有効復帰後の A〜F の実機目視は成功。Nerves の今回の追加検証はフォントデータの解析のみ。Nerves の全収録文字の実機描画、新しい Elixir 版のチェックの実行結果・CI は未確認。既存の Pi 3 実機検証とは区別する。
