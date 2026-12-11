# 共通 API ガイド

このページでは、AtomLGFX（AtomVM / ESP32）と LovyanGFX Elixir（Nerves / Linux）で共通する描画 API を、最初の一画面から順に説明します。

> **バージョンと firmware の対応:** このガイドは AtomLGFX と LovyanGFX Elixir の共通 API を説明します。古い release tag には、ここに記載したすべての命令が含まれているとは限りません。Hex package と native firmware は同じ release tag にそろえ、source checkout から試す場合も Elixir code と firmware を同じ commit から構築してください。

## まず覚えること

両ライブラリは同じ考え方で描画します。

1. **init** — 表示デバイスを準備する。
2. **render** — 描画命令を順番に実行する。
3. **display** — 必要なタイミングで画面へ反映する。
4. **close** — 使い終わった画面・スプライトのリソースを解放する。

違うのは主に初期化オプションと facade 名です。描画命令は共通化できます。

~~~elixir
# AtomVM / ESP32
alias AtomLGFX, as: LGFX

# Nerves / Linux
# alias LovyanGFX, as: LGFX
~~~

画面は一つの描画責任者が管理する前提です。アニメーションや別プロセスが同じ画面を操作している間に、別の描画処理を重ねないでください。

## 1. 最初の描画

初期化オプションは機器ごとに異なります。

~~~elixir
# AtomVM: firmware のパネル設定に合わせて指定する
:ok = LGFX.init(opts)

# Nerves: Linux framebuffer を指定する例
# :ok = LGFX.init(width: 800, height: 480, framebuffer: "/dev/fb0")

:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_color, :white},
  {:set_text_datum, :top_left},
  {:draw_string, "Hello LovyanGFX", 16, 16}
])

:ok = LGFX.close()
~~~

opts は共通描画命令ではありません。GPIO、パネル種別、framebuffer path、出力形式など、実行環境に合わせて設定します。

## 2. render と画面反映

render は命令を上から順番に実行します。通常は最後に自動で画面へ反映します。

~~~elixir
:ok = LGFX.render([
  {:fill_screen, :black},
  {:fill_rect, 10, 10, 80, 40, :red},
  {:draw_line, 10, 60, 200, 60, :white}
])
~~~

複数回の render をまとめてから反映したい場合は、最後の自動反映を抑止し、最後に display を呼びます。

~~~elixir
:ok = LGFX.render([{:fill_screen, :black}], display: false)
:ok = LGFX.render([{:fill_rect, 10, 10, 80, 40, :red}], display: false)
:ok = LGFX.display()
~~~

注意点:

- 空の命令リストは初期化済みなら no-op です。
- render 内に明示的な display 命令があれば実行されます。
- display: false はトランザクションや画面更新の不可視化を保証しません。直接 framebuffer に描く経路では、命令の結果がすぐ見える場合があります。
- 途中でエラーになっても、すでに実行した描画は巻き戻りません。後続命令と自動反映は停止します。

## 3. 色と文字位置

裸の整数は RGB565 として解釈します。RGB888 の値は形式を明示してください。

~~~elixir
:ok = LGFX.render([
  {:fill_screen, :black},
  {:fill_rect, 10, 10, 40, 30, :red},
  {:fill_rect, 60, 10, 40, 30, 0x07E0},
  {:fill_rect, 110, 10, 40, 30, {:rgb888, 0x0000FF}},
  {:set_text_datum, :middle_center},
  {:draw_string, "READY", 160, 80}
])
~~~

文字位置は上流 LovyanGFX の正式名を使います。例: top_left、middle_center、bottom_right、baseline_left。center / centre は互換別名です。

## 4. スプライトを使う

スプライトは画面に表示する前に、メモリ上で画像を組み立てるための小さなキャンバスです。共通 ID は整数 1..254、既定色深度は 16-bit RGB565 です。

~~~elixir
:ok = LGFX.render([
  {:create_sprite, 1, 64, 48},
  {:target, 1},
  {:fill_screen, :blue},
  {:fill_circle, 32, 24, 16, :yellow},
  {:target, :screen},
  {:push_sprite, 1, 20, 20},
  {:delete_sprite, 1}
])
~~~

覚えておくルール:

- 各 render は :screen を選択した状態から始まります。
- target 命令で描画先を切り替え、その render の中で描画・転送します。
- スプライトの生成・削除だけではターゲットは切り替わりません。
- 存在しない ID、重複 ID、選択中スプライトの削除、自己転送はエラーです。
- 透過キーは「指定した色を描かない」方式です。アルファブレンドとは異なります。
- メモリ量や確保できるサイズは機器依存です。一般的な画像合成には 16-bit を推奨します。

## 5. フォントと日本語

共通のフォント名は ascii と jp です。

~~~elixir
:ok = LGFX.render([
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:draw_string, "Hello", 10, 10},
  {:set_font, :jp},
  {:draw_string, "温度・湿度", 10, 60}
])
~~~

フォントを切り替えても文字倍率・色・datum・カーソルなどの状態を維持する契約です。ただし、実際の字形・メトリクス・収録文字は両環境で完全一致しません。日本語フォントを含まない AtomVM firmware では jp は unsupported_font エラーになります。

共通の最小保証文字集合は [font-coverage.txt](font-coverage.txt) の 464 文字です。全文字・全 Unicode の表示を保証するものではありません。

## 6. RGB565 画像を転送する

push_rgb565 は little-endian RGB565 の画素列を選択中のターゲットへ転送します。行優先、行間 padding なしで、必要なバイト数は width × height × 2 です。

~~~elixir
alias AtomLGFX.Color

pixels = Color.pixels_le([0xF800, 0x07E0]) # 赤、緑の2画素
:ok = LGFX.render([
  {:push_rgb565, 10, 10, 2, 1, pixels}
])
~~~

入力データのバイト順は framebuffer や LCD の出力設定とは独立です。stride 付き画像を使う場合は、各行の余分なバイトを取り除いてから渡してください。

## 7. エラーを扱う

成功した状態変更は :ok、情報取得は値、失敗は {:error, reason} を返します。よく使う共通エラー:

| 状況 | reason |
| --- | --- |
| まだ init していない | `:not_initialized` |
| すでに init 済み | `:already_initialized` |
| メモリ確保に失敗 | `:out_of_memory` |
| スプライト ID がない | `{:sprite_not_found, id}` |
| ID が重複 | `{:sprite_already_exists, id}` |
| 選択中のスプライトを削除 | `{:sprite_in_use, id}` |
| 不正な描画命令 | `{:invalid_command, command}` |
| 日本語フォントが未搭載 | `{:unsupported_font, :jp}` |

エラー理由は文字列ではなく atom / tuple で判定してください。未分類の native エラーは native_error として返る場合があります。すべての環境固有エラーが完全に統一されたわけではありません。

## 次に読むもの

- [共通 API 仕様](api-compatibility.md) — 命令、入力範囲、エラー契約の詳細。
- [移行ガイド](migration-guide.md) — 旧 API から移行するときの注意点。
- [拡張デモ](visual-extended.md) — 回転、色深度、変形の期待結果と確認方法。
- [AtomLGFX Getting Started](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/getting-started.md) — ESP32 firmware と AVM を構築・書き込む。
- [LovyanGFX Nerves Quickstart](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/examples/nerves_rpi3) — Raspberry Pi 3 の実機サンプル。
