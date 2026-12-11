# ADR: フォント・スプライト lifecycle・RGB565 画像

## 状態

採用。共通命令と主要な host / hardware regression を実装・検証済み。

## 背景

スプライトの生成・削除、フォント切替、画像転送は、既存 API で引数やバイト順の意味が異なっていた。これらを共通化する際、ハードウェア固有のメモリ形式や描画経路まで同じにする必要はない。

## 決定

- 共通スプライト生成・削除は render 命令とし、ID 1..254、既定深度 RGB565 (16-bit)、明示深度 1/2/4/8/16/24 を扱う。
- set_font は ascii / jp を受け付け、文字倍率・色・datum・カーソルなどの文字状態を維持する契約とする。具体的なフォントデータと文字集合は環境固有。
- push_rgb565 は行優先・padding なし・little-endian RGB565 とする。出力先の byte order 設定とは独立させる。
- 旧 set_text_font_preset、push_image、名前付き sprite、画像ファイル描画などは環境固有の互換 API として維持する。
- AtomLGFX の fast-list 透過キーは RGB565 から上流 API の RGB888 へ変換し、パレット index の経路は維持する。

## 理由

共通契約では入力データの意味を固定し、内部の palette、buffer、framebuffer format は各 backend に任せる。これにより同じ Elixir 命令列を異なる hardware backend で利用できる。

## 影響

旧 push_rgb565 が swapBytes に依存していた Nerves アプリは little-endian 入力へ移行する。低色深度 sprite の内部形式や確保可能サイズは環境依存であり、すべての深度・すべての framebuffer format で同じ性能を保証しない。

## 再評価条件

新しい共通画像形式、alpha blending、buffered rendering、または新しい sprite depth を追加する場合。
