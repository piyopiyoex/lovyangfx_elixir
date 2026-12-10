# 0002: direct BGRA32 の画像転送を native adapter で補正する

## 状態

採用（2026-12-10）。対象形式のホスト回帰テストおよび Raspberry Pi 3 の主要操作で確認済み。

## 背景

共通 API 整合化の実機検証で `push_rgb565`、画面回転中の `push_rgb565`、`push_rotate_zoom` の色化けが判明した。基本図形と RGB565 スプライト内での描画は正常だった。

LovyanGFX 1.3.1 の `bgra8888_t` はメモリ上で A,R,G,B の順に格納される。一方、対象 Linux framebuffer は B,G,R,A の順を必要とする。上流 `Panel_fb::writeImage` は内部画素形式のまま framebuffer へ書き込む経路を持つ。また、画像転送では実際の stride・offset と論理／物理座標の区別が必要になる。

関連: [0001](0001-device固有のframebuffer差分をopt-in-capabilityとして扱う.md)、[MovingIcons の先行調査](../worklog/20261210-movingicons-framebuffer.md)。0001 の opt-in buffered mode の方針を置き換えるものではない。

## 決定

- 公開 API、共通 LE RGB565 バイナリー契約、AtomLGFX の実装、上流サブモジュールを変更しない。
- `SpriteFramebufferPanel` に対象形式の判定と論理座標から物理 framebuffer への変換を集約する。32 bit packed truecolor、channel offset/length、msb_right、stride、表示範囲、マッピング境界を確認する。回転による縦横交換を物理範囲判定に反映する。
- RGB565 の直接転送は論理座標でクリップし、画素を B,G,R,A の順で書き込む。回転 0〜7 に対応する。
- `writeImage()` の対象経路では LovyanGFX の pixelcopy と affine sampling、色キーの skip 処理を再利用する。64 画素の一時バッファーで内部色形式を受け、実際に描画された画素だけを変換して出力する。透過キーは背景を変更しない。出力 alpha は 255 とする（アルファ合成の保証ではない）。
- 対象条件を満たさない場合は既存の上流経路を利用する。既存の opaque sprite / MovingIcons の高速経路は維持する。buffered RGB565 mode に新しい BGRA32 転送は適用しない。

## 理由

- 入力データの色順と物理出力の色順は別の責務であり、呼び出し側で色を入れ替えると共通 API の移植性を損なう。
- 上流の回転・拡大縮小・pivot・透過計算を再利用すれば、変形アルゴリズムの二重実装を避けられる。
- 全画面の追加バッファーを必須とせず、direct mode を維持できる。

## 影響

- 上流 `Panel_fb` の protected メンバーと `pixelcopy_t` の契約に依存するため、LovyanGFX 更新時に再確認する。
- `direct_framebuffer_test.exs` で色、stride、offset、クリッピング、回転 0〜7、affine / keyed sprite 転送および未変更画素を検証する。
- 実機の結果とテスト範囲は [実機検証記録](../worklog/2026-12-10-api-alignment-hardware-validation.md) に記録する。
- `writeImageARGB()`、`writePixels()`、他の framebuffer format、alpha blending、性能は今回の保証範囲外。fallback の正しさも一律には保証しない。

## 再評価条件

- 上流で Linux framebuffer の色形式・stride・offset の処理が修正された場合。
- 未対応の転送経路で同種の不具合が発生した場合、または実機性能に問題がある場合。
- 上流の pixelcopy や回転座標の契約が変更された場合。

## 参照

- [LovyanGFX 1.3.1: Panel_fb.inl](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1/platforms/framebuffer/Panel_fb.inl)
- [LovyanGFX 1.3.1: colortype.hpp](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1/misc/colortype.hpp)
- [LovyanGFX 1.3.1: pixelcopy.hpp](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1/misc/pixelcopy.hpp)
