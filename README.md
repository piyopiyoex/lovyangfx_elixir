# lovyangfx_elixir

`lovyangfx_elixir` は、Linux framebuffer 向けの [LovyanGFX](https://github.com/lovyan03/LovyanGFX) を Elixir から使うための NIF ラッパーです。

Nerves を主な利用対象にしていますが、パッケージ自体は Nerves 専用ではありません。`/dev/fb0` を利用できる Linux 環境を対象とします。framebuffer の形式やドライバーによって対応する描画経路が異なります。

まず実機で試したい場合は、[Nerves Quickstart](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/examples/nerves_rpi3) を参照してください。BasicOps と MovingIcons の二画面をタッチまたは IEx で切り替えられます。Raspberry Pi 3 で描画・タッチ操作を確認済みです（Pi 4 は設定のみ、実機未検証）。

## できること

- 既存 API: `LovyanGFX.start/1` と `render/1`（公開版 `0.1.0` との互換用）
- 共通 API（未リリース）: `LovyanGFX.init/1`、`render/2`、`display/0`、`close/0`
- 図形、文字、画像、スプライトの基本操作
- `LovyanGFX.Nerves.Renderer` による Nerves 向け起動補助
- `LovyanGFX.Examples.MovingIcons.Renderer` による smoke test 用デモ

## 共通 API（未リリース）

このブランチでは AtomLGFX と描画命令を共有するトップレベル facade を追加しています。公開済み `0.1.0` の利用者は従来の `start/1` API を引き続き使用できます。共通 API は統合 PR #13 の未リリース変更です。

~~~elixir
alias LovyanGFX, as: LGFX

:ok = LGFX.init(width: 800, height: 480, framebuffer: "/dev/fb0")
:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_color, :white},
  {:draw_string, "Hello LovyanGFX", 16, 16}
])
:ok = LGFX.close()
~~~

共通 API の考え方と命令例は [共通 API ガイド](docs/common-api-guide.md)、既存コードからの変更点は [移行ガイド](docs/migration-guide.md) を参照してください。文書全体の入口は [ドキュメント案内](docs/README.md) です。Linux framebuffer の準備、ドライバー読み込み、console の切り離しは引き続き Nerves アプリ側の責務です。

## このパッケージがやらないこと

このパッケージは表示デバイスの準備までは行いません。特に Nerves アプリ側で次を行う前提です。

- 必要なディスプレイドライバの読み込み
- `/dev/fb0` の出現待ち
- 必要なら framebuffer console の切り離し
- タッチ入力やシステム情報の収集

描画専用の Nerves ディスプレイでは、アプリ側で Linux の framebuffer console を切り離し、ログは SSH の IEx から RingLogger で確認できます。設定例は [Quickstart のディスプレイ設定](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/examples/nerves_rpi3#ディスプレイを描画専用にする) を参照してください。

## インストール

公開版 `0.1.0` を使う場合は、[`lovyangfx_elixir`](https://hex.pm/packages/lovyangfx_elixir) を `mix.exs` の依存関係に追加できます。

```elixir
defp deps do
  [
    {:lovyangfx_elixir, "~> 0.1.0"}
  ]
end
```

初回のネイティブビルドには Make、C++17 対応のコンパイラー、Git、および GitHub への接続が必要です。
Elixir API のドキュメントも [HexDocs](https://hexdocs.pm/lovyangfx_elixir/) で公開します。

## LovyanGFX 本体の扱い

LovyanGFX のソースは `c_src/vendor/lovyangfx` に取得して利用します。

- upstream のソースツリーはこのリポジトリに commit しません
- ディレクトリがなければビルド時に `1.3.1` を取得します
- 既存のソースを更新する場合は `tools/update_lovyangfx 1.3.1` を実行してください

## 基本的な使い方（公開版 0.1.0 の旧 API）

以下は既存アプリとの互換用 API の例です。新しい共通 facade を使う場合は、上の [共通 API ガイド](docs/common-api-guide.md) を参照してください。

```elixir
LovyanGFX.start(width: 800, height: 480, framebuffer: "/dev/fb0")

LovyanGFX.render([
  {:fill_screen, :black},
  {:set_font, :font4},
  {:set_text_color, :white},
  {:set_cursor, 10, 10},
  {:println, "Hello LovyanGFX"},
  {:draw_line, 0, 48, 200, 48, :red},
  {:draw_round_rect, 8, 72, 180, 80, 8, :green},
  {:fill_triangle, 260, 72, 320, 152, 200, 152, :blue},
  {:set_text_datum, :middle_center},
  {:draw_string, "READY", 400, 240, :font4}
])
```

### buffered RGB565 framebuffer

既定の `:direct` モードでは `Panel_fb` に直接描画します。framebuffer の stride、RGB565 のバイト順、ディスプレイの取付方向に合わせて転送したい場合は、`:buffered_rgb565` を選べます。

```elixir
LovyanGFX.start(
  width: 854,
  height: 480,
  framebuffer: "/dev/fb0",
  framebuffer_mode: :buffered_rgb565,
  swap_bytes: true,
  output_rotation: 180
)

LovyanGFX.render([
  {:fill_screen, :black},
  {:fill_rect, 0, 0, 32, 16, :red}
])
```

この例では、描画座標の左上に置いた赤い矩形がディスプレイ出力の右下に表示されます。`output_rotation` の既定値は `0` です。`180` は `:buffered_rgb565` で指定できます。Nerves アプリでは取付方向に応じて値を選び、`LovyanGFX.Nerves.Renderer` の起動オプションにも同じ設定を渡せます。

描画コマンドは `LGFX_Sprite` に描画します。`render/1` の最後に `line_length`、`xoffset`、`yoffset` を使ってフレームを転送し、その際に出力回転と `swap_bytes: true` によるピクセル内のバイト反転を同時に適用できます。回転用の追加バッファは不要です。

`{:set_rotation, index}` の `index` は LovyanGFX の描画回転番号（`0..7`）です。以降の描画座標に作用し、画面に対して指定すると `rotation/0` と、回転番号によっては `width/0`・`height/0` にも反映されます。`output_rotation` は完成したフレームの転送にだけ作用します。たとえば `{:set_rotation, 2}` を送っても、それまでに描いたピクセルは元の位置に残ります。

## 画像コマンド

既存の LovyanGFX 学習資料を参照しやすいように、画像コマンドは upstream に近い名前を使います。

```elixir
rgb565_binary = <<...>>
png_binary = File.read!("priv/icon.png")

LovyanGFX.render([
  {:fill_screen, :black},
  {:push_image, 0, 0, 64, 64, rgb565_binary},
  {:draw_png, png_binary, 80, 0},
  {:draw_jpg_file, "priv/photo.jpg", 0, 100},
  {:draw_bmp_file, "priv/logo.bmp", 160, 100}
])
```

`*_file` コマンドは native 側で file path を直接開いて描画します。バイナリをすでに持っている場合は `draw_*` コマンドを使ってそのまま渡せます。

## ローカル IEx での確認

表示ハードウェアがない環境では、開発用設定として `LovyanGFX.NullBackend` を使えます。

```sh
LOVYANGFX_ELIXIR_SKIP_NATIVE=1 iex -S mix
```

- NIF を読み込みません
- `/dev/fb0` に触りません
- 描画呼び出しの内容を内部 state に記録します

```elixir
LovyanGFX.start(width: 800, height: 480, framebuffer: "/dev/fb0")

LovyanGFX.render([
  {:fill_screen, :black},
  {:set_text_color, :white},
  {:draw_string, "Hello local IEx", 10, 10, :font4}
])

LovyanGFX.NullBackend.state()
```

呼び出し内容をその場で見たい場合:

```elixir
Application.put_env(:lovyangfx_elixir, :null_backend_echo, true)
```

ローカル IEx から実 backend を使いたい場合:

```elixir
Application.put_env(:lovyangfx_elixir, :backend, LovyanGFX.NativeBackend)
```

この場合は NIF を実際にビルドできることと、利用可能な framebuffer が必要です。

## 対応コマンド

```text
:fill_screen
:clear
:draw_pixel
:draw_line
:draw_fast_hline
:draw_fast_vline
:draw_rect
:fill_rect
:draw_round_rect
:fill_round_rect
:draw_circle
:fill_circle
:draw_triangle
:fill_triangle
:push_image
:push_rgb565
:push_grayscale
:draw_jpg
:draw_png
:draw_bmp
:draw_qoi
:draw_jpg_file
:draw_png_file
:draw_bmp_file
:draw_qoi_file
:create_sprite
:delete_sprite
:target
:push_sprite
:push_sprite_with_key_color
:push_rotate_zoom
:set_font
:set_text_size
:set_text_color
:set_text_datum
:set_text_padding
:set_cursor
:set_rotation
:set_color_depth
:draw_string
:draw_number
:draw_float
:print
:println
:display
```

## 補助 API

表示状態を取得できます。

```elixir
LovyanGFX.width()
LovyanGFX.height()
LovyanGFX.rotation()
```

## 色の指定

次の形式をサポートします。

```elixir
:black
:white
:red
:green
:blue
:yellow
:cyan
:magenta
:tft_black
:tft_white
:tft_red
{:rgb, 255, 0, 0}
{:rgb565, 0xF800}
{:rgb888, 0xFF0000}
0xF800
```

## フォント名

```text
:font0
:font2
:font4
:font6
:font7
:font8
:japan_gothic_24
:japan_mincho_24
```

日本語 Gothic / Mincho フォントは 8, 12, 16, 20, 24, 28, 32, 36, 40 も利用できます。

## Nerves での利用

Raspberry Pi 3 / 4 と DSI ディスプレイで試すには、[LovyanGFX Quickstart（Nerves サンプル）](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/examples/nerves_rpi3) を参照してください。独立した Mix プロジェクトで、起動時の BasicOps（色・図形・文字・sprite・画面の向き）、独立した MovingIcons、タッチまたは IEx によるシーン切り替え、ホストでの NullBackend テストを用意しています。

通常の描画 API を使う場合:

```elixir
children = [
  {LovyanGFX.Nerves.Renderer,
   width: 800,
   height: 480,
   framebuffer: "/dev/fb0"}
]
```

MovingIcons の smoke test を動かす場合:

```elixir
children = [
  {LovyanGFX.Examples.MovingIcons.Renderer,
   width: 800,
   height: 480,
   framebuffer: "/dev/fb0"}
]
```

`MovingIcons` はあくまでデモ兼 smoke test です。新しい描画コードは `LovyanGFX.render/1` を使う前提です。
MovingIcons の overlay を更新する場合だけ、次のデモ用 API を使います。

```elixir
LovyanGFX.Examples.MovingIcons.timings()
LovyanGFX.Examples.MovingIcons.set_status("CPU 48.0C")
LovyanGFX.Examples.MovingIcons.set_touch("Touch ON")
```

## 開発用コマンド（任意）

開発時は [just](https://just.systems/) を使うと、ライブラリと Nerves Quickstart のコマンドをリポジトリルートから実行できます。`just` は任意の補助ツールであり、ライブラリの利用や CI に必須ではありません。既存の Mix / Make の手順もそのまま利用できます。

Elixir、Erlang、C++ のビルド環境と Nerves Bootstrap（`mix archive.install hex nerves_bootstrap '~> 1.11'`）を準備してから実行してください。Quickstart を含むチェックでは、Quickstart が対応する Elixir / OTP を使用します。

```sh
just                 # コマンド一覧
just setup           # lockfile に従って依存関係を取得
just format          # 両 Mix プロジェクトをフォーマット
just check           # 両プロジェクトのチェックと HexDocs 生成
```

個別に確認する場合は `just test`（native を含むライブラリテスト）、`just check-library`、`just check-quickstart`、`just docs` を使えます。`just check` は実機テスト、ファームウェア構築、デプロイ、Hex パッケージ監査を行いません。

実機で試す場合のショートカットは [Quickstart の開発用コマンド](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/examples/nerves_rpi3#開発用コマンド任意) を参照してください。

## テスト

通常のテスト:

```sh
mix test
```

native smoke test と framebuffer の出力テスト。Linux ホスト上で、framebuffer を一時ファイルに置き換えて buffered RGB565 の回転・バイト順・stride・offset、および direct 32-bit の opaque RGB565 sprite と MovingIcons の色・画素の変化を確認します。

```sh
mix test --include native
```

MovingIcons の実際の NIF 出力をホストで画像として保存する場合（PPM、必要なら PNG に変換）:

```sh
LOVYANGFX_TEST_CAPTURE_DIR=/tmp/lovyangfx-render mix test test/lovyangfx/direct_framebuffer_test.exs --include native
# ImageMagick を使用する場合
magick /tmp/lovyangfx-render/movingicons.ppm /tmp/lovyangfx-render/movingicons.png
```

32-bit の対応する framebuffer では opaque な RGB565 sprite を明示的に B・G・R・A 順で転送します。回転済み sprite、透明色付き転送、別形式の framebuffer などは従来の経路を維持します。

framebuffer が必要な smoke test:

```sh
mix test --include framebuffer
```

buffered RGB565 mode を対象実機で確認する場合:

```sh
mix test --include target
```

`target` test の既定値は SHARP Brain PW-SH6 で検証している `854x480 / /dev/fb0 / byte swap` 構成です。

## 設計判断

長期的な設計判断は [`docs/adr`](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/docs/adr) に記録しています。
実装や検証の経緯は [`docs/worklog`](docs/worklog/README.md) に記録しています。

## 共通 API への移行（未リリース）

新規の基本描画では `LovyanGFX.init/0,1` と `LovyanGFX.render/1,2` を使用します。旧 `LovyanGFX.start/0,1` は移行期間中に維持します。

```elixir
alias LovyanGFX, as: LGFX
:ok = LGFX.init(opts)
:ok = LGFX.render([{:fill_screen, :black}, {:draw_pixel, 10, 10, :red}])
:ok = LGFX.close()
```

opts は環境固有の設定です。共通仕様・対応状況は [共通 API 仕様](https://github.com/piyopiyoex/lovyangfx_elixir/blob/main/docs/api-compatibility.md) と [ロードマップ](https://github.com/piyopiyoex/lovyangfx_elixir/blob/main/docs/api-alignment-roadmap.md) を参照してください。旧 API からの変更点は [移行ガイド](docs/migration-guide.md) を参照してください。Pi 3 の主要 API と共通サンプルは目視検証済みです。

### 共通のスプライト・フォント・RGB565 画像（Pi 3 の主要機能を検証済み）

初期化済みの画面で、同じ render 内の生成・描画・転送・削除が可能です。

```elixir
alias LovyanGFX, as: LGFX

pixels = LovyanGFX.Color.pixels_le([0xF800, 0x07E0])
:ok = LGFX.render([
  {:create_sprite, 1, 2, 1},
  {:target, 1},
  {:push_rgb565, 0, 0, 2, 1, pixels},
  {:target, :screen},
  {:push_sprite, 1, 10, 10},
  {:delete_sprite, 1},
  {:set_text_size, 2, 3},
  {:set_font, :ascii},
  {:set_text_color, :white},
  {:draw_string, "Hello", 0, 20}
])
```

詳細は [共通仕様](https://github.com/piyopiyoex/lovyangfx_elixir/blob/main/docs/api-compatibility.md) を参照してください。旧 push_sprite_with_key_color は移行用の表記です。新規コードは push_sprite の末尾に透過キーを指定してください。
