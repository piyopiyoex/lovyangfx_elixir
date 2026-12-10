# 2026-12-10 共通 API 整合化 Phase 4

親 Issue #5。Phase 3 PR #12 の head を起点とする。

## 実装

- 数値 ID の create_sprite / delete_sprite を共通仕様に整合する。既定深度は 16、寸法は 1..32767。名前付き ID の既定深度は従来通り。確保失敗の検査を追加する。
- :ascii / :jp は Phase 2 で追加した Font0 / lgfxJapanGothic_16 を維持する。上流 setFont が TextStyle とカーソルを変更しないことを 1.3.1 のソースで確認した。
- `push_rgb565` を LE RGB565 の固定契約とし、型付き画素の行バッファーで描画する。swapBytes に依存した旧動作とは異なる。旧 push_image は従来の転送経路を維持する。
- Null backend にターゲット単位のフォント・文字倍率・色・datum・カーソルの記録を追加する。実描画・メトリクスを再現するものではない。
- 文字倍率の共通範囲は 1/1024..65535/1024、1/1024 単位に丸める。旧コードが範囲外・高精度の値に依存していた場合は移行が必要。
- LE RGB565 の転送・非黒透過・クリッピングを framebuffer ioctl shim で検証する回帰テストを追加する。

## 共通描画例

初期化済みの画面を使用する。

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

## 残作業・制約

- Phase 3 PR #12 の head を起点とする積み上げ PR。Phase 1〜3 を順次レビュー・マージし base を調整する。
- NIF ビルド、framebuffer shim のピクセル比較、日本語フォントの実用文字集合、実機の文字状態・描画品質を検証する。旧 push_rgb565 の swapBytes 依存コードと文字倍率の変更は移行ガイドで説明する。
- 共通仕様の実装・適合性は最終確定していない。残る引数範囲、全エラー分類、旧 API の非推奨警告・サンプル移行、最小日本語文字集合は Phase 5 の残作業。
- 作業環境に Elixir/Mix がないことを確認した。format、ExUnit、ネイティブビルド、実機検証は未実施。MovingIcons のデモ実装は変更しない。

## 検証

- `mix test test/compatibility`、`mix format --check-formatted`、`just check`。
- `mix test --include native test/lovyangfx/common_rgb565_framebuffer_test.exs` を実行し、2種類の出力バイト順で RGB565 と非黒透過を確認する。
- 両実機でフォント切替前後の X/Y 倍率と色・datum・カーソル、ターゲットごとの状態独立性、生成・転送・削除、メモリ不足と後始末を確認する。
