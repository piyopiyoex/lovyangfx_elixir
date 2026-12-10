# 2026-12-10 共通 API 整合化 Phase 3

親 Issue #5。Phase 2 PR #11 の head を起点とする。

## 実装

- 数値 ID 1..254 を追加する。ネイティブ内部では整数キーに i:、文字列・atom の名前に n: を付与する。整数 1、文字列 "1"、文字列 "i:1" は独立したリソースとなる。従来の同一名 atom / string の同一性は維持する。
- push_sprite / push_rotate_zoom は選択中のターゲットへ転送する。直接 framebuffer の RGB565 高速 blit は転送先が主画面の場合に限る。各 render の初期・終了ターゲットは :screen。
- 透過キー付き push_sprite の5要素形式、等倍率 push_rotate_zoom、set_pivot を追加する。旧 push_sprite_with_key_color の表記は移行期間中維持する。数値 ID の転送座標は signed 16 bit 整数とし、名前付き ID の既存座標拡張は維持する。
- 存在しない ID、重複作成、選択中のスプライト削除、自己転送を明示的に拒否する。native の確保失敗は out_of_memory。失敗時の後続処理・自動反映は停止し、成功済みの命令は巻き戻さない。
- Null backend にタグ付きリソース管理・ターゲット選択・画面とスプライトの回転の区別・成功済み命令の記録を追加する。実描画は行わない。
- 既存の create_sprite / delete_sprite 命令を維持する。共通生成・削除の最終仕様は Phase 4 で確定する。

## 描画例

スプライト 1 と 2 が生成済みであることを前提とする。

```elixir
alias LovyanGFX, as: LGFX

:ok = LGFX.render([
  {:target, 1},
  {:fill_screen, :black},
  {:draw_pixel, 0, 0, :red},
  {:set_pivot, 0, 0},
  {:target, 2},
  {:fill_screen, :blue},
  {:push_sprite, 1, 0, 0, :black},
  {:target, :screen},
  {:push_sprite, 2, 0, 0}
])
```

各 render は :screen から開始する。display: false は自動反映のみを抑止し、直接描画で不可視になることを保証しない。

## 残作業・制約

- Phase 2 PR #11 の head を起点とする積み上げ PR。Phase 1 / 2 を順次レビュー・マージし、base を調整する。
- 転送先が従来の画面固定から変更される。従来どおり主画面へ転送する場合は {:target, :screen} を明示する。重複生成による置換や、存在しないスプライト削除の黙認に依存していたコードも移行が必要。Linux framebuffer shim と Nerves 実機で描画・透過・クリッピング・回転・メモリを検証する。
- 共通の生成・削除 API、フォント状態、全数値範囲・エラー分類、実機ピクセル比較は後続フェーズで確定・検証する。
- 現時点ではソース差分確認のみ。format、ExUnit、NIF / ファームウェアビルド、実機テストを実行していない。既存 MovingIcons のデモ実装は変更しない。

## 検証手順

- `mix test test/compatibility`、`mix format --check-formatted`、`just check`。
- `mix test --include native test/lovyangfx/sprite_composition_framebuffer_test.exs` で既存 ioctl shim による RGB565 ピクセル回帰を確認する。Null backend のテストと区別する。
- 次の render の既定ターゲット、スプライト間の状態の独立性、画面外クリッピング、失敗後の通常描画、リソース解放を確認する。
