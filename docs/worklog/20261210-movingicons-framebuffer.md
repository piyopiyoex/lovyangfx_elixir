# MovingIcons の framebuffer 色化け

日付: 2026-12-10

## 背景と原因

Raspberry Pi 3 の Nerves 実機で、MovingIcons の背景が青く、アイコンの色も崩れた。静止画の RGB カラーバーは利用者が正常と確認している。対象は `:direct` mode の `/dev/fb0`、800 × 480、32 bits per pixel、stride 3200 bytes。パネルの型番は未確認。

原因は二つの画素形式の不整合に分かれる。

| 問題 | 実測・原因 |
| --- | --- |
| 青い背景 | この framebuffer のメモリ順は B、G、R、A。通常描画の黒は `00 00 00 ff`、修正前の sprite 転送は `ff 00 00 00` だった |
| アイコンの色化け | RGB565 素材の読み込み時に、入力のバイト順が出力 framebuffer の設定に依存していた |

通常描画は `Panel_fb::fb_draw_argb_pixel`、sprite 転送は `Panel_fb::writeImage` を経由する。後者の 32-bit 転送と framebuffer の順序が一致しないと考えられる。sprite を 16-bit にするだけでは、転送後の背景は青いままだった。

## 修正

- 公式 [MovingIcons 1.3.1](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/Sprite/MovingIcons/MovingIcons.ino) と同様、`uint16_t` の RGB565 アイコン素材を `setSwapBytes(true)` で読み込む。素材の入力形式と framebuffer への出力設定を分離する。
- 対応する 32-bit direct framebuffer では RGB565 sprite を合成し、B・G・R・A の順に明示的に転送する。channel offset / length、RGB の `msb_right`、rotation、表示範囲、stride、offset、マッピング境界を確認してから使用する。
- 条件を満たさない framebuffer と buffered RGB565 mode は従来の `pushSprite` 経路を使う。fallback の表示品質は今回の修正だけでは保証されない。

この転送は `Panel_fb` の protected メンバーを参照するため、LovyanGFX の更新時には再確認が必要。RGB565 合成には量子化がある。公開 Elixir API と upstream ソースは変更していない。

## 1.2.29 と 1.3.1

1.3.1 では framebuffer 実装が `Panel_fb.cpp` から `Panel_fb.inl` に移動した。比較した `Panel_fb::writeImage` と `uint16_t` RGB565 入力変換は両版で実質的に同じだった。既存の互換性問題が今回の 32-bit framebuffer で顕在化した可能性はあるが、1.2.29 を同一実機で再現していないため、更新との因果関係は断定できない。

## 検証と限界

- 修正前の MovingIcons は動作したが、背景が青く、アイコン色が崩れた。利用者が黒背景への修正を確認した後、アイコンにも色の問題が残ると報告した。
- 修正後の firmware `4de66082-b954-5d26-aa5a-256db1d2fdba` を OTA で Pi に書き込み、120 ms 間隔で framebuffer を読み取った。フレームの変化と、取得画像の黒背景・青、黄、赤のアイコンを確認した。
- アイコン素材の正しいパレットにのみ含まれる画素は 72,729、バイト順を入れ替えたパレットにのみ含まれる画素は 0 だった。全画素や物理パネルの表示品質を保証する検査ではない。
- 親ライブラリの `mix test --include native` は 38 passed、framebuffer / target の 4 件を除外。ARMv7 NIF と firmware のビルド、OTA は成功。

修正後の物理画面でのアイコン色、FPS、SHARP Brain の buffered RGB565 mode、その他の framebuffer format と rotation、1.2.29 の同一実機再現は未確認。channel の visual / type と alpha の扱い、stride・offset・最終 band の境界、および fallback も追加検証の対象となる。NullBackend や通常の NIF smoke test は今回の画素色の問題を検出できない。

将来の回帰検査では RGB565 の黒・赤・緑・青・白・黄を 32-bit framebuffer のバイト列に変換し、padding、offset、最終 band の境界を含めて検証できる。upstream への報告を行う場合は、Elixir と Nerves に依存しない最小再現と両バージョンの実行結果を用意する。

関連記録: [Quickstart の改善と実機検証](20261209-nerves-quickstart-polish.md)、[LovyanGFX 1.3.1 への更新](20261208-lovyangfx-1-3-1.md)。
