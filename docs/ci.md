# CI と品質検査

Linux、Git、Elixir / OTP、Hex、Rebar、just、make、C++ コンパイラー、Python と REUSE 6.2.0 を準備します。

```sh
just setup
just check
```

書き込みや公開は行いません。依存を更新するときは lockfile を意図的に更新してレビューします。

| ジョブ | 検査内容 |
| --- | --- |
| license | REUSE |
| quality | 整形、リリース補助スクリプト、フォント |
| test | コンパイル、ExUnit、native framebuffer テスト |
| package | HexDocs と Hex パッケージの構築 |
| examples | Nerves Quickstart のホストテスト |

PR、main への push、手動実行で検査します。重複実行は取り消し、action は固定コミット、権限は読み取り専用とします。Dependabot の PR で action の更新を確認します。キャッシュは実行時間を計測してから検討します。

| Elixir / OTP | 用途 |
| --- | --- |
| 1.16 / 26 | 宣言している最小 Elixir 版 |
| 1.20 / 29 | 新しいホスト BEAM での回帰検査、静的検査・例示アプリ・パッケージ |

CI と同じ個別検査は `just check-quality`、`just check-test`、`just check-examples`、`just check-license`、`just check-package`、`just docs` で実行できます。`just check-native` は native テストを含む `just check-test` と同じ検査です。

## ターゲットのビルドと実機検証

Linux の native テストは一時ファイルを framebuffer として使用します。Nerves のホスト例示アプリは NullBackend を使用するため、クロスコンパイルや物理ディスプレイの動作は保証しません。ネイティブや SDK を変更した場合はマージ前に対象 firmware の構築を確認します。

```sh
just build-firmware rpi3
```

Nerves 開発環境とカスタムシステムの Buildroot ビルド環境が必要です。[Quickstart](../examples/nerves_rpi3/README.md) を参照してください。現時点ではビルド済みカスタムシステム artifact がないため、初回構築には時間とディスク容量が必要です。CI へのターゲットビルド追加はツールチェーン導入と実行時間を検証してから行います。リリース前は物理デバイスで確認します。
