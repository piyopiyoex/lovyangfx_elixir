# lovyangfx_elixir

[![REUSE status](https://api.reuse.software/badge/github.com/piyopiyoex/lovyangfx_elixir)](https://api.reuse.software/info/github.com/piyopiyoex/lovyangfx_elixir)

Elixir から [LovyanGFX](https://github.com/lovyan03/LovyanGFX) を使って Linux framebuffer に描画するためのライブラリです。NIF を通じて図形、文字、画像、スプライトを描画できます。

Nerves を主な利用環境としていますが、`/dev/fb0` を利用できる Linux 環境でも使用できます。実際に利用できる機能や描画結果は、framebuffer の形式とディスプレイドライバーに依存します。

Raspberry Pi 3 と公式 7 インチ DSI ディスプレイで動作を確認しています。Raspberry Pi 4 は設定例を用意していますが、実機では未検証です。

## インストール

`mix.exs` に依存関係を追加します。

```elixir
defp deps do
  [
    {:lovyangfx_elixir, "~> 0.1.0"}
  ]
end
```

初回のネイティブビルドには Make、C++17 対応コンパイラー、Git、および LovyanGFX のソースを取得するための GitHub 接続が必要です。

## 最初の描画

表示デバイスと framebuffer が利用可能になった後、`init/1` で初期化し、`render/1` で描画します。

```elixir
alias LovyanGFX, as: LGFX

:ok = LGFX.init(
  width: 800,
  height: 480,
  framebuffer: "/dev/fb0"
)

:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:draw_string, "Hello, LovyanGFX!", 20, 20},
  {:fill_rect, 20, 70, 120, 48, :red},
  {:draw_circle, 220, 94, 24, :green}
])

:ok = LGFX.close()
```

`init/1` の既定値は幅 800、高さ 480、framebuffer `/dev/fb0` です。実際のディスプレイに合わせて設定してください。

## 主な機能

- 図形・線・円・三角形の描画
- 文字列・数値の描画とフォント切り替え
- JPEG、PNG、BMP、QOI 画像の描画
- スプライトの生成、描画先の切り替え、転送、変形
- RGB565 とグレースケール画像の転送
- 直接描画と buffered RGB565 framebuffer モード
- 描画内容を記録する NullBackend（ハードウェアなしでの開発・テスト用）

## ドキュメント

- [API ガイド](docs/api-guide.md) — 初期化から描画までの基本的な使い方。
- [HexDocs](https://hexdocs.pm/lovyangfx_elixir/) — 関数とモジュールのドキュメント。
- [API リファレンス](docs/reference.md) — 関数、描画命令、色、フォント、エラー。
- [表示確認デモ](docs/visual-extended.md) — 回転、色深度、スプライト変形の確認方法。
- [日本語フォント](docs/font-coverage.md) — 収録文字と保証範囲。
- [Nerves Quickstart](https://github.com/piyopiyoex/lovyangfx_elixir/tree/v0.1.0/examples/nerves_rpi3) — Raspberry Pi 3 での構築、起動、タッチ操作、OTA 更新。
- [変更履歴](CHANGELOG.md)

## 表示デバイスの準備

このライブラリは Linux framebuffer を利用します。表示デバイスのドライバー読み込み、`/dev/fb0` の準備、必要に応じた framebuffer console の切り離しは、利用するアプリケーション側で行ってください。

Nerves では、アプリケーション起動時に framebuffer が利用可能になるまで待ち、必要な初期化を済ませてから `LovyanGFX.init/1` を呼び出します。

## LovyanGFX 本体

LovyanGFX のソースは初回ビルド時に `c_src/vendor/lovyangfx` へ取得します。現在は LovyanGFX 1.3.1 を使用します。ソースを更新する場合は、リポジトリルートで次を実行してください。

```sh
tools/update_lovyangfx 1.3.1
```

## テスト

```sh
mix test
mix test --include native
```

`--include native` は Linux ホスト上で NIF をビルドし、framebuffer を一時ファイルに置き換えたネイティブ描画テストも実行します。実機の画面表示を確認する場合は [Nerves Quickstart](https://github.com/piyopiyoex/lovyangfx_elixir/tree/v0.1.0/examples/nerves_rpi3) を参照してください。

## ライセンス

- First-party source code in the current development line: Apache-2.0.
- Documentation and project-created visual material: CC-BY-4.0.
- Trivial configuration: CC0-1.0.
- Third-party code, fonts, and assets retain their original licenses and notices. See `LICENSES/`, `NOTICE`, and `REUSE.toml`.

The already-published Hex release `0.1.0` remains under MIT. The Apache-2.0 licensing policy applies to a subsequent release.