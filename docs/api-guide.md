# API ガイド

このガイドでは、LovyanGFX Elixir を使ってディスプレイを初期化し、図形や文字を描画するまでを説明します。

## 描画の基本

基本的な流れは、初期化、描画、終了の3段階です。

1. `LovyanGFX.init/1` で表示デバイスを初期化する。
2. `LovyanGFX.render/1` に描画命令を渡す。
3. `LovyanGFX.close/0` で表示デバイスとスプライトを解放する。

```elixir
alias LovyanGFX, as: LGFX

:ok = LGFX.init(width: 800, height: 480, framebuffer: "/dev/fb0")

:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :top_left},
  {:draw_string, "Hello, LovyanGFX!", 16, 16},
  {:fill_rect, 16, 64, 120, 48, :red},
  {:draw_circle, 220, 88, 24, :green}
])

:ok = LGFX.close()
```

`init/1` のオプションを省略すると、幅 800、高さ 480、`/dev/fb0` を使用します。実際の framebuffer に合わせて幅と高さを指定してください。

## 旧 API からの移行

未リリースの開発版では、以下の非推奨関数を削除しました。

| 削除した API | 移行先 |
| --- | --- |
| `LovyanGFX.start()` / `LovyanGFX.start(opts)` | `LovyanGFX.init/0,1` |
| `LovyanGFX.Color.rgb565(r, g, b)` | `LovyanGFX.Color.color565/3` |

`init/0,1` では初期化済みの表示デバイスに対する再初期化はエラーになります。設定を変更する場合は、先に `LovyanGFX.close/0` を呼び出してください。バックエンド内部の callback と MovingIcons の専用 API は維持します。

## 描画命令をまとめる

`render/1` は命令をリストの順番に実行し、最後に画面へ反映します。

```elixir
:ok = LGFX.render([
  {:fill_screen, :black},
  {:draw_line, 10, 10, 200, 100, :white},
  {:draw_round_rect, 20, 120, 180, 80, 12, :orange},
  {:fill_triangle, 240, 120, 300, 200, 180, 200, :blue}
])
```

複数回の `render` を実行してから画面へ反映する場合は、`display: false` を指定し、最後に `display/0` を呼びます。

```elixir
:ok = LGFX.render([{:fill_screen, :black}], display: false)
:ok = LGFX.render([{:fill_rect, 20, 20, 100, 60, :red}], display: false)
:ok = LGFX.display()
```

`display: false` は自動反映を抑止します。直接 framebuffer に描くモードでは、描画結果が直ちに見える場合があります。描画命令の途中でエラーになった場合、それ以前に実行した描画は巻き戻りません。

## 色を指定する

名前付き色、RGB565、RGB888、RGB チャンネルを指定できます。裸の整数は RGB565 として解釈されます。

```elixir
:ok = LGFX.render([
  {:fill_screen, :black},
  {:fill_rect, 10, 10, 40, 30, :red},
  {:fill_rect, 60, 10, 40, 30, 0x07E0},
  {:fill_rect, 110, 10, 40, 30, {:rgb888, 0x0000FF}},
  {:fill_rect, 160, 10, 40, 30, {:rgb, 255, 255, 0}}
])
```

## 文字を描く

`set_font` でフォント、`set_text_size` で文字倍率、`set_text_color` で文字色を指定します。

```elixir
:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :top_left},
  {:draw_string, "Hello", 16, 16},
  {:set_font, :jp},
  {:draw_string, "温度・湿度", 16, 64}
])
```

文字の基準位置には `:top_left`、`:middle_center`、`:bottom_right`、`:baseline_left` など、12種類の位置を指定できます。全ての位置名は [API リファレンス](reference.md#文字の基準位置) を参照してください。

## スプライトを使う

スプライトはメモリ上に作る小さな描画領域です。生成したスプライトを描画先に選び、図形を描いてから画面へ転送できます。

```elixir
:ok = LGFX.render([
  {:create_sprite, 1, 64, 48},
  {:target, 1},
  {:fill_screen, :blue},
  {:fill_circle, 32, 24, 16, :yellow},
  {:target, :screen},
  {:push_sprite, 1, 20, 20},
  {:delete_sprite, 1}
])
```

各 `render` は画面 `:screen` を描画先にして始まります。`target` でスプライトを選択すると、その `render` の中で描画や転送を行えます。スプライト ID は整数 1..254 を使用します。

透過キー付き転送は `{:push_sprite, id, x, y, color}` の形式です。指定した色を描かずに転送します。これはアルファブレンドではありません。

## RGB565 画像を転送する

`push_rgb565` は little-endian RGB565 の画素データを転送します。画素は左から右、上から下の順に並べ、行間の padding は含めません。

```elixir
alias LovyanGFX.Color

pixels = Color.pixels_le([0xF800, 0x07E0, 0x001F])
:ok = LGFX.render([{:push_rgb565, 10, 10, 3, 1, pixels}])
```

## 画面の向きを調べる・変更する

```elixir
LGFX.width()
LGFX.height()
LGFX.rotation()
:ok = LGFX.set_rotation(1)
```

回転番号は 0..7 です。`set_rotation/1` は描画設定を変更しますが、自動的な画面反映は行いません。

## エラーを扱う

状態変更に成功すると `:ok`、失敗すると `{:error, reason}` が返ります。情報取得関数は成功時に値を返します。エラー理由は文字列ではなく atom または tuple で判定してください。

よくある理由:

- `:not_initialized` — 初期化前に描画や情報取得を呼び出した。
- `:already_initialized` — すでに初期化されている。
- `:resource_busy` — 別の描画処理が表示デバイスを使用中。
- `:out_of_memory` — スプライトなどのメモリ確保に失敗した。
- `{:invalid_command, command}` — 描画命令の形式や引数が不正。
- `{:sprite_not_found, id}` — 指定したスプライトが存在しない。
- `{:unsupported_font, :jp}` — 日本語フォントを利用できない構成。

その他の関数・命令・引数は [API リファレンス](reference.md) を参照してください。

## 次に読むもの

- [API リファレンス](reference.md)
- [日本語フォント](font-coverage.md)
- [表示確認デモ](visual-extended.md)
- [Nerves Quickstart](https://github.com/piyopiyoex/lovyangfx_elixir/tree/v0.1.0/examples/nerves_rpi3)