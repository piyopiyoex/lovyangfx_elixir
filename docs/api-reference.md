# API リファレンス

このページでは、LovyanGFX Elixir の公開関数、初期化オプション、描画命令、色、フォント、エラーを説明します。

## 表示デバイスの操作

| 関数 | 説明 |
| --- | --- |
| `LovyanGFX.init/0,1` | 表示デバイスを初期化する。 |
| `LovyanGFX.render/1,2` | 描画命令を順番に実行する。 |
| `LovyanGFX.display/0` | 画面へ明示的に反映する。 |
| `LovyanGFX.close/0` | 表示デバイスとスプライトを解放する。すでに閉じている場合は何もしない。 |
| `LovyanGFX.width/0` | 現在の表示幅を返す。 |
| `LovyanGFX.height/0` | 現在の表示高さを返す。 |
| `LovyanGFX.rotation/0` | 現在の回転番号を返す。 |
| `LovyanGFX.set_rotation/1` | 回転番号 0..7 を設定する。 |

### init のオプション

| オプション | 既定値 | 説明 |
| --- | --- | --- |
| `:width` | `800` | framebuffer の幅。正の整数。 |
| `:height` | `480` | framebuffer の高さ。正の整数。 |
| `:framebuffer` | `"/dev/fb0"` | framebuffer デバイスのパス。 |
| `:framebuffer_mode` | `:direct` | `:direct` または `:buffered_rgb565`。 |
| `:swap_bytes` | `false` | buffered RGB565 の出力時に画素のバイト順を入れ替える。 |
| `:output_rotation` | `0` | 完成したフレームの出力方向。`:buffered_rgb565` では `180` も指定可能。 |

`/dev/fb0` とドライバーの準備はアプリケーション側で行ってください。

### render のオプション

`render(commands, display: true)` が既定です。`display: false` を指定すると、末尾での自動反映を抑止します。命令リスト内の明示的な `:display` は実行されます。

## 描画命令

### 画面・図形

| 命令 | 形式 |
| --- | --- |
| 画面全体を塗る | `{:fill_screen, color}` / `{:clear, color}` |
| 点 | `{:draw_pixel, x, y, color}` |
| 線 | `{:draw_line, x0, y0, x1, y1, color}` |
| 水平線・垂直線 | `{:draw_fast_hline, x, y, width, color}` / `{:draw_fast_vline, x, y, height, color}` |
| 矩形 | `{:draw_rect, x, y, width, height, color}` / `{:fill_rect, x, y, width, height, color}` |
| 角丸矩形 | `{:draw_round_rect, x, y, width, height, radius, color}` / `{:fill_round_rect, x, y, width, height, radius, color}` |
| 円 | `{:draw_circle, x, y, radius, color}` / `{:fill_circle, x, y, radius, color}` |
| 三角形 | `{:draw_triangle, x0, y0, x1, y1, x2, y2, color}` / `{:fill_triangle, x0, y0, x1, y1, x2, y2, color}` |

座標は整数です。基本描画命令の座標は -32768..32767、幅・高さ・半径は 1..65535 の範囲です。画面外の描画は描画先によってクリッピングされます。

### 画像

| 命令 | 説明 |
| --- | --- |
| `{:push_rgb565, x, y, width, height, binary}` | little-endian RGB565 の画素データを転送する。必要なサイズは `width * height * 2` bytes。 |
| `{:push_image, x, y, width, height, binary}` | RGB565 画像データを転送する。バイト順を明示したい場合は `push_rgb565` を使用する。 |
| `{:push_grayscale, x, y, width, height, binary}` | 1 byte / pixel のグレースケール画像を転送する。 |
| `{:draw_jpg, binary, x, y}` | JPEG バイナリーを描画する。 |
| `{:draw_png, binary, x, y}` | PNG バイナリーを描画する。 |
| `{:draw_bmp, binary, x, y}` | BMP バイナリーを描画する。 |
| `{:draw_qoi, binary, x, y}` | QOI バイナリーを描画する。 |
| `{:draw_jpg_file, path, x, y}` | ファイルから JPEG を描画する。 |
| `{:draw_png_file, path, x, y}` | ファイルから PNG を描画する。 |
| `{:draw_bmp_file, path, x, y}` | ファイルから BMP を描画する。 |
| `{:draw_qoi_file, path, x, y}` | ファイルから QOI を描画する。 |

RGB565 のバイナリーを作る場合は `LovyanGFX.Color.pixels_le/1` を利用できます。

### スプライト

| 命令 | 説明 |
| --- | --- |
| `{:create_sprite, id, width, height}` | 16-bit RGB565 のスプライトを作成する。 |
| `{:create_sprite, id, width, height, depth}` | 色深度を指定して作成する。深度は 1、2、4、8、16、24。 |
| `{:delete_sprite, id}` | スプライトを解放する。 |
| `{:target, :screen}` | 描画先を画面にする。 |
| `{:target, id}` | 描画先をスプライトにする。 |
| `{:push_sprite, id, x, y}` | スプライトを描画先へ転送する。 |
| `{:push_sprite, id, x, y, color}` | 指定色を透過キーとして転送する。 |
| `{:set_pivot, x, y}` | 回転・拡大縮小の基準点を設定する。 |
| `{:push_rotate_zoom, id, x, y, angle, zoom}` | 等倍率で回転・拡大縮小して転送する。 |
| `{:push_rotate_zoom, id, x, y, angle, zoom_x, zoom_y}` | X / Y 別の倍率で転送する。 |
| `{:push_rotate_zoom, id, x, y, angle, zoom_x, zoom_y, color}` | 透過キーを指定して変形転送する。 |

整数スプライト ID は 1..254 です。幅と高さは 1..32767 の正の整数です。atom または空でない文字列も ID として指定できます。各 `render` は `:screen` から開始し、`target` の選択はその `render` の中だけで有効です。

透過キーは指定色を描かない方式です。アルファブレンドではありません。スプライトの確保可能数やサイズは、メモリとデバイスに依存します。

### 文字の基準位置

| 命令 | 説明 |
| --- | --- |
| `{:set_font, font}` | フォントを選択する。 |
| `{:set_text_size, size}` | 文字倍率を設定する。 |
| `{:set_text_size, size_x, size_y}` | X / Y 別の文字倍率を設定する。 |
| `{:set_text_color, color}` | 文字色を設定する。 |
| `{:set_text_color, color, background}` | 文字色と背景色を設定する。 |
| `{:set_text_datum, datum}` | 文字の基準位置を設定する。 |
| `{:set_text_padding, padding}` | 文字の padding を設定する。0 以上の整数。 |
| `{:set_cursor, x, y}` | カーソル位置を設定する。 |
| `{:draw_string, text, x, y}` | 文字列を描画する。 |
| `{:draw_string, text, x, y, font}` | フォントを指定して文字列を描画する。 |
| `{:draw_number, number, x, y}` / `{:draw_number, number, x, y, font}` | 整数を描画する。 |
| `{:draw_float, number, decimals, x, y}` / `{:draw_float, number, decimals, x, y, font}` | 小数を描画する。`decimals` は 0..255。 |
| `{:print, text}` / `{:println, text}` | カーソル位置から文字を描画する。 |

主なフォント名:

- ASCII: `:ascii`、`:font0`、`:font2`、`:font4`、`:font6`、`:font7`、`:font8`。
- 日本語 Gothic: `:japan_gothic_8`、`_12`、`_16`、`_20`、`_24`、`_28`、`_32`、`_36`、`_40`。
- 日本語 Mincho: `:japan_mincho_8`、`_12`、`_16`、`_20`、`_24`、`_28`、`_32`、`_36`、`_40`。
- `:jp` は日本語 Gothic 16 を選択する簡易名です。

文字基準位置は次の12種類です。

| 位置 | left | center | right |
| --- | --- | --- | --- |
| top | `:top_left` | `:top_center` | `:top_right` |
| middle | `:middle_left` | `:middle_center` | `:middle_right` |
| bottom | `:bottom_left` | `:bottom_center` | `:bottom_right` |
| baseline | `:baseline_left` | `:baseline_center` | `:baseline_right` |

日本語フォントの収録文字については [日本語フォント](font-coverage.md) を参照してください。

### 画面設定

| 命令 | 説明 |
| --- | --- |
| `{:set_rotation, index}` | 描画回転を設定する。index は 0..7。 |
| `{:set_color_depth, depth}` | 描画色深度を設定する。1、2、4、8、16、24 を指定する。 |
| `:display` | 画面へ反映する。 |

## 色

名前付き色の例: `:black`、`:white`、`:red`、`:green`、`:blue`、`:yellow`、`:cyan`、`:magenta`、`:orange`、`:purple`、`:navy`、`:dark_green`、`:dark_cyan`、`:maroon`、`:olive`、`:light_grey`、`:dark_grey`、`:brown`、`:gold`、`:silver`、`:sky_blue`、`:violet`、`:pink`、`:green_yellow`、`:transparent`。

RGB の明示形式:

```elixir
:red
0xF800
{:rgb565, 0xF800}
{:rgb888, 0xFF0000}
{:rgb, 255, 0, 0}
{:rgb565, 255, 0, 0}
{:rgb888, 255, 0, 0}
```

裸の整数は RGB565 として解釈されます。`LovyanGFX.Color` には `normalize/1`、`named_rgb565/1`、`color565/3`、`color888/3`、`color16to24/1`、`color24to16/1`、`swap565/1`、`rgb565_le/1`、`pixels_le/1` があります。

## エラー

成功した状態変更は `:ok`、失敗は `{:error, reason}` を返します。主なエラー理由:

| reason | 意味 |
| --- | --- |
| `:not_initialized` | 表示デバイスが初期化されていない。 |
| `:already_initialized` | 表示デバイスがすでに初期化されている。 |
| `:resource_busy` | 別の描画処理が表示デバイスを使用中。 |
| `:out_of_memory` | メモリ確保に失敗。 |
| `{:invalid_command, command}` | 描画命令または引数が不正。 |
| `{:invalid_color, color}` | 色指定が不正。 |
| `{:invalid_font, font}` | フォント名が不正。 |
| `{:invalid_text_datum, datum}` | 文字基準位置が不正。 |
| `{:invalid_target, id}` | 描画先が不正。 |
| `{:sprite_not_found, id}` | スプライトが存在しない。 |
| `{:sprite_already_exists, id}` | 同じ ID のスプライトがすでに存在する。 |
| `{:sprite_in_use, id}` | 描画先として選択中のスプライトを削除しようとした。 |
| `{:unsupported_font, font}` | フォントが利用できない。 |
| `{:unsupported_operation, operation}` | 実行環境が操作に対応していない。 |
| `{:native_error, reason}` | ネイティブ側でエラーが発生した。 |

機械判定にはエラー理由の atom / tuple を使用してください。表示用文字列を条件分岐に使わないでください。