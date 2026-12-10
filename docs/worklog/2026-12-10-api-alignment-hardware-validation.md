# 2026-12-10 共通 API の Raspberry Pi 3 実機検証

親 Issue #5、統合 PR #13（draft）。旧 Phase 別 PR #10〜#12 は統合済み。初期実装時点の記録は [Phase 1](2026-12-10-api-alignment-phase1.md)、[Phase 2](2026-12-10-api-alignment-phase2.md)、[Phase 3](2026-12-10-api-alignment-phase3.md)、[Phase 4](2026-12-10-api-alignment-phase4.md) を参照する。

## 目的

Phase 1〜4 の共通 API をホストと実機で確認し、描画の色・配置・リソース管理が意図した契約どおりかを検証する。戻り値だけでは表示品質を判断せず、物理画面も目視する。AtomLGFX 側の実機検証は別途実施する。

## 環境

| 項目 | 内容 |
| --- | --- |
| 開発環境 | ThinkPad / LMDE 7、x86_64、Elixir 1.20.3、OTP 29.1.3（ホスト） |
| ターゲット | Raspberry Pi 3、ARMv7、公式 7 インチ Touch Display |
| Nerves system | `nerves_system_rpi3` 2.1.0-dsi-media.0 |
| framebuffer | `/dev/fb0`、direct、800 × 480、32 bit BGRA |
| stride / virtual size / pan | 3200 bytes / 800,480 / 0,0 |
| 上流 | LovyanGFX 1.3.1 |
| ブランチ | `feat/api-alignment-phase4` |
| 最終修正コミット | `4b3bc4a36e6659e3443b76153f224dc50aa0ffee` |

## ホスト検証と firmware 更新

```sh
just format
just check
git diff --check
env -u NERVES_DISPLAY_PROFILE \
    NERVES_SSH_PUBLIC_KEY="$HOME/.ssh/id_ed25519.pub" \
    just firmware rpi3
just upload rpi3 nerves-xxxx.local
```

`just check` はライブラリ（native を含む）60 件、Quickstart（NullBackend）22 件成功、失敗 0 件。`:framebuffer` / `:target` の 4 件を除外。HexDocs の HTML / Markdown / EPUB 生成、ARMv7 クロスコンパイル、OTA 更新も成功した。旧 `start/0,1` を検査するテストの非推奨警告は残る。Hex の認証期限切れ警告は今回の公開依存関係の取得・ビルドを妨げなかった。

| firmware | UUID | 経過 |
| --- | --- | --- |
| garlic-forward | `6c684712-89c8-5386-987f-b7490016f3c9` | 初期版、Test A〜D 成功、E の色化けを確認 |
| advice-lecture | `08865f8a-748d-59c8-9737-62c234680261` | E 修正後の直接描画・クリッピング成功、F-1 で色化け |
| indoor-piano | `7b9d4d8d-329e-55df-37aa-4671b49e6923` | F-1 修正後の回転描画成功、F-2 で色化け |
| earth-illness | `4877f900-9312-596f-37ef-cf566db26b18` | F-2 修正後の変形描画成功、G とデモ切替 API 成功 |

最終 firmware は `Nerves.Runtime.firmware_validation_status()` が `:validated`、`firmware_slots()` が `%{active: "b", next: "b"}` を返した。

## 手動検証結果

| ID | 操作・確認内容 | 結果 |
| --- | --- | --- |
| A | stop、close 2 回、未初期化 width/render、init 2 回、800 × 480 / rotation 0、再初期化後の文字描画 | 成功、目視確認済み |
| B-1 | 赤・緑・青・白・橙・紫・桃・明灰の表示と修正した4色の値 | 成功、目視確認済み |
| B-2 | top/middle/bottom/baseline × left/center/right の12位置、centre 別名、不正 datum | 成功、目視確認済み |
| C | 数値 ID、既定16 bit、赤背景の緑円を青スプライトに非黒キー透過で合成、画面転送・削除 | 成功、目視確認済み |
| D | ASCII → 日本語「温度・湿度・開始・停止」→ ASCII、白色と文字倍率の維持 | 成功、目視確認済み |
| E | 300 × 100 の LE RGB565 赤緑青画像、sprite 経由と直接転送、x=-100 のクリッピング | 修正後成功、目視確認済み |
| F-1 | rotation 1、480 × 800 の論理寸法、矩形と RGB565 画像の色の一致、rotation 0 への復帰 | 修正後成功、目視確認済み |
| F-2 | 80 × 40 の赤緑スプライト、pivot (40,20)、0° / 90°、2 倍拡大、画面転送 | 修正後成功、目視確認済み |
| G | 不存在・重複・選択中削除・自己転送のエラー、削除と再作成、close/init によるリソース解放 | 成功、戻り値一致 |

既存デモの `SampleApp.basic_ops()` → `SampleApp.moving_icons()` → `SampleApp.basic_ops()` は最終版でもすべて `:ok`。最終版におけるデモの目視品質とタッチ切替の再確認は別途行う。

## 再現手順の要点

起動後、SSH の IEx で `SampleApp.stop()` を実行してアニメーションとの競合を避ける。以下の例は初期化済みの画面を前提とする。

```elixir
alias LovyanGFX, as: LGFX
alias LovyanGFX.Color

:ok = SampleApp.stop()
pixels =
  for _y <- 1..100, x <- 1..300 do
    cond do
      x <= 100 -> 0xF800
      x <= 200 -> 0x07E0
      true -> 0x001F
    end
  end
  |> Color.pixels_le()

:ok = LGFX.set_rotation(0)
:ok = LGFX.render([{:fill_screen, :black}, {:push_rgb565, 250, 190, 300, 100, pixels}])
# 赤・緑・青の順に表示されることを目視する。
:ok = LGFX.render([{:fill_screen, :black}, {:push_rgb565, -100, 190, 300, 100, pixels}])
# 赤がクリップされ、緑と青だけが表示されることを目視する。
:ok = LGFX.set_rotation(1)
{480, 800, 1} = {LGFX.width(), LGFX.height(), LGFX.rotation()}
:ok = LGFX.render([
  {:fill_screen, :black},
  {:fill_rect, 90, 150, 100, 100, :red},
  {:fill_rect, 190, 150, 100, 100, :green},
  {:fill_rect, 290, 150, 100, 100, :blue},
  {:push_rgb565, 90, 350, 300, 100, pixels}
])
# 矩形と画像の色が一致することを目視する。
:ok = LGFX.set_rotation(0)
:ok = LGFX.render([
  {:fill_screen, :black},
  {:create_sprite, 1, 80, 40, 16}, {:target, 1},
  {:fill_rect, 0, 0, 40, 40, :red},
  {:fill_rect, 40, 0, 40, 40, :green}, {:set_pivot, 40, 20},
  {:target, :screen},
  {:push_rotate_zoom, 1, 200, 240, 0, 2.0, 2.0},
  {:push_rotate_zoom, 1, 600, 240, 90, 2.0, 2.0},
  {:delete_sprite, 1}
])
# 赤緑の横長・縦長の図形を目視する。
```

Test G の主な戻り値:

| 操作 | 戻り値 |
| --- | --- |
| 未存在 ID 1 の選択・削除・転送 | `{:error, {:sprite_not_found, 1}}` |
| ID 1 の重複生成 | `{:error, {:sprite_already_exists, 1}}` |
| 選択中の ID 1 の削除 | `{:error, {:sprite_in_use, 1}}` |
| ID 1 への自己転送 | `{:error, {:invalid_sprite_transfer, 1}}` |
| 失敗後の別 render で削除、再生成 | `:ok` |
| close / init 後の ID 1 選択 | `{:error, {:sprite_not_found, 1}}` |

## 発見した不具合と修正

1. 直接 RGB565 転送では赤が水色、緑がマゼンタになった。同じデータを 16-bit sprite 経由で転送すると正常だったため、Elixir エンコードではなく 32-bit framebuffer への転送経路を切り分けた。既存の BGRA32 blit の色変換・クリッピングを raw RGB565 に共用した。
2. rotation 1 で基本図形は正常だが画像が色化けした。前段の blit が回転 0 に限定されていたため、物理サイズ判定と論理座標の変換を追加した。
3. `push_rotate_zoom` でも赤がシアン、緑がマゼンタになった。上流 `bgra8888_t` の A,R,G,B 順と framebuffer の B,G,R,A 順の違いを `writeImage()` 境界で補正した。上流の affine sampling・pivot・キー透過計算は再利用し、実際に描画する画素のみ変換する。

設計判断は [ADR 0002](../adr/0002-direct-bgra32-image-transfer.md) に記録した。公開 API や AtomLGFX の変更は不要だった。

## 回帰テスト

`test/lovyangfx/direct_framebuffer_test.exs` に3件の回帰テストを追加した。実機の代わりに ioctl shim と mmap したファイルを使用し、32-bit BGRA の画素バイト列、stride、offset、クリッピング、未変更画素を確認する。

- raw LE RGB565 の転送（rotation 0、swap_bytes の true / false）。
- rotation 1〜7 の画像転送・クリッピング。
- 直接画面への affine / keyed sprite 転送と RGB565 sprite 経由の結果比較、代表画素・背景と padding の確認。

既存の opaque sprite / MovingIcons および buffered RGB565 のホストテストも成功した。実機で検証した回転は 0、1 であり、全8方向の目視確認を意味しない。

## 残作業・制約

- 最終版の BasicOps / MovingIcons 目視品質、タッチによる切替、透過付き変形など追加ケース。
- `:framebuffer` / `:target` の 4 件、SHARP Brain の buffered RGB565、Pi 4、その他の framebuffer 形式・転送経路（`writeImageARGB()`、`writePixels()` など）。
- フォントの最小保証文字集合、全倍率・深度・入力範囲、メモリ不足、並行性、性能。
- Phase 5 の共通サンプル、移行ガイド、適合性の追加検証と AtomLGFX の ESP32 実機確認。

主要共通 API の手動検証は完了したが、すべての仕様・デバイスの適合性や PR のマージ準備完了を意味しない。
