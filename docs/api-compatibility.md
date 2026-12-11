# LovyanGFX 共通 Elixir API 仕様

- 仕様バージョン: 1.0-draft
- 状態: コア API 実装・主要環境で検証済み。仕様は draft であり、全項目の完全実装や全デバイスでの互換性を保証しない
- 正本: [AtomLGFX](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-compatibility.md)
- 関連: [AtomLGFX #17](https://github.com/piyopiyoex/atomlgfx/issues/17) / [LovyanGFX Elixir #5](https://github.com/piyopiyoex/lovyangfx_elixir/issues/5)
- 上流基準: [LovyanGFX 1.3.0 enum.hpp](https://github.com/lovyan03/LovyanGFX/blob/1.3.0/src/lgfx/v1/misc/enum.hpp)（1.3.1 の同ファイルも同一の Git blob: `9a6ad28ae9bbead1b5195db188b1e24d80f490d2`）

公開仕様の整合性を優先し、内部実装は各実行環境に適した構成とする。MovingIcons は従来のネイティブデモを維持し、共通 Elixir 版の新設や厳密な上流一致は今回の対象外とする。

## 合意済みの共通仕様

| 項目 | 方針 |
| --- | --- |
| 1. facade | `AtomLGFX` / `LovyanGFX` をそれぞれトップレベル公開 API とする。名前空間は独立させる。アプリ側で `alias AtomLGFX, as: LGFX` または `alias LovyanGFX, as: LGFX` とすることで描画コードを共通化できる |
| 2. 操作名 | `init/0,1`, `render/1,2`, `display/0`, `close/0`, `width/0`, `height/0`, `rotation/0`, `set_rotation/1`。命令リストを主 API とし、明示的初期化・冪等な close・再初期化をサポートする |
| 3. 色 | LovyanGFX 1.3.0 を当初の基準とし、名前は snake_case、裸の整数は RGB565。明示的な RGB565/RGB888 および RGB チャンネル指定を共通化し、Color の変換・正規化・LE バイナリー生成 API を整合させる。透過キーとアルファ透過を区別する |
| 4. 文字基準位置 | 上流 `textdatum_t` の12種類に準拠し、top/middle/bottom/baseline × left/center/right の atom を使用する。centre は互換別名、独自短縮名・公開 API の数値指定は非推奨とする |
| 5. 画面名 | `:screen` を予約識別子とする。既存の `:lcd` / `0` は対応済み API に限り移行期間中維持・非推奨化する |
| 6. スプライト ID | 利用者指定の整数 `1..254`。Nerves の名前付き ID は独自拡張として維持し、整数 ID と衝突させない。割り当て数・メモリ制約は環境固有 |
| 7. 転送先 | 現在選択中のターゲット。各 render は `:screen` から開始し、ターゲット選択は呼び出し内に閉じる。自己転送、不正な転送元・転送先、選択中のスプライト削除を拒否する |
| 8. 画面反映 | render は既定で `display: true`、false で自動反映のみ抑止。明示的 `:display` は常に実行し、最終命令が display なら重複反映しない。空リストは no-op、失敗時は後続処理・自動反映を中止（ロールバックなし） |
| 9. フォント | `set_font`、`:ascii` / `:jp` を共通化。文字拡大率・色・datum 等の状態を維持する。フォントデータと対応文字集合は環境ごとに管理し、利用不可は明示的なエラーとする |
| 10. エラー | 状態変更は `:ok`、情報取得は値、正規化は `{:ok, value}`、失敗は `{:error, reason}`。共通理由、事前検証、ネイティブ安全性、必要に応じた命令位置・診断情報を整備する |
| 11. 共有 | 第三の Hex パッケージは作成しない。AtomLGFX の `docs/api-compatibility.md` を正本とし、仕様バージョン・同期コピー・適合テストを維持する。リリースは独立 |

### 共通描画命令の例

```elixir
# AtomVM: alias AtomLGFX, as: LGFX
# Nerves: alias LovyanGFX, as: LGFX
:ok = LGFX.init(opts)

:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :middle_center},
  {:draw_string, "Hello LovyanGFX", div(LGFX.width(), 2), div(LGFX.height(), 2)}
])

:ok = LGFX.close()
```

スプライト転送は `{:push_sprite, id, x, y}` および末尾に透過キーを付けた形式を共通化する。`push_rotate_zoom` は等倍率・X/Y 別倍率・X/Y 別倍率と透過キーの形式を扱い、`set_pivot` を共通化する。ターゲット切替・転送・画面反映は別操作とする。

`display: false` は物理画面に表示されないことやアトミックな更新を保証しない。

### エラー契約

- ライフサイクル・リソース: `:not_initialized`, `:already_initialized`, `:resource_busy`, `:out_of_memory`
- 入力検証: `{:invalid_commands, value}`, `{:invalid_command, command}`, `{:invalid_options, value}`, `{:invalid_color, color}`, `{:invalid_font, font}`, `{:invalid_text_datum, datum}`, `{:invalid_target, id}`
- スプライト・機能: `{:sprite_not_found, id}`, `{:sprite_already_exists, id}`, `{:sprite_in_use, id}`, `{:invalid_sprite_transfer, id}`, `{:unsupported_font, font}`, `{:unsupported_operation, operation}`
- その他: `{:native_error, reason}`、取得可能な場合は `{:command_failed, index, operation, reason}`（公開命令リストの0始まり位置。内部 opcode 位置とは区別する）

構造・型・範囲を描画開始前に検証し、ネイティブ側でもリソース・メモリ・プロトコルの安全性を確保する。`Errors.format_error/1` で機械判定と表示文字列を分離する。

`set_rotation/1` の範囲外入力は `{:invalid_rotation, value}` とする。共通理由は `Errors.format_error/1` で読みやすい文字列に変換するが、表示文字列ではなく理由の atom / tuple を機械判定に使用する。既に分類済みの native エラーを二重に `native_error` で包まない。未分類の実装固有の理由を無理に共通理由に置き換えない。内部バッチの opcode 番号を公開命令位置として返さない。

### 移行方針

新 API 導入と同時に、置き換え対象となる旧 API を非推奨化する（関数は可能な範囲で `@deprecated`、命令・別名はドキュメントで明示）。移行期間中は可能な限り従来の契約を維持し、代替 API・移行例・CHANGELOG を整備する。既存の正規 API の動作を変更する場合は破壊的変更として明示する。削除時期は別途決定し、環境固有の有用な機能は専用 API として残す。


## 色の詳細

共通 `Color` は `normalize/1`（成功は `{:ok, rgb565}`、失敗は `{:error, {:invalid_color, input}}`）、`named_rgb565/1`、`color565/3`、`color888/3`、`color16to24/1`、`color24to16/1`、`swap565/1,3`、`rgb565_le/1`、`pixels_le/1` および名前付き色関数を提供する。チャンネルは 0..255。明示形式は `{:rgb565, value}`、`{:rgb888, value}`、`{:rgb, r,g,b}`、`{:rgb565,r,g,b}`、`{:rgb888,r,g,b}`。色変換関数は有効な範囲を前提とする。RGB565 の展開には上位ビットの反復を用いる。 `:transparent` は 0x0120 の色キーであり、アルファではない。

当初の共通色集合は既存パッケージが扱う主要色の和集合とし、上流値を使用する。追加の上流色をすべて導入することは今回の完了条件としない。grey / gray、light_grey / light_gray、dark_grey / dark_gray は別名。Nerves の既存 TFT 接頭辞や darkgreen は移行用別名。AtomLGFX の normalize_display は旧エラー契約を当面維持する。

## 文字基準位置の詳細

| 位置 | left | center | right |
| --- | --- | --- | --- |
| top | 0 | 1 | 2 |
| middle | 4 | 5 | 6 |
| bottom | 8 | 9 | 10 |
| baseline | 16 | 17 | 18 |

共通 `TextDatum.normalize/1` は正式な atom を返す（`{:ok, :middle_center}` など）。centre は center に正規化する。数値や短縮名は共通 API の対象外。AtomLGFX の旧命令では既存短縮名を正式名として解決し、有効な上流数値のみを許容する。数値は従来通り実際の上流 enum 値として解釈する。

旧 AtomLGFX で誤ったマッピングにより符号化したバッチは元の命令列から再生成すること。バイナリー形式や opcode は変更しないため、旧バッチの誤った数値のうち有効な値と重なるものを自動判別できない。未定義値は拒否する。アプリとファームウェアを対応する同一版に更新する。


## 基本描画命令の入力範囲

共通の `draw_pixel`、`draw_line`、`draw_fast_hline`、`draw_fast_vline`、`draw_rect`、`fill_rect`、`draw_round_rect`、`fill_round_rect`、`draw_circle`、`fill_circle`、`draw_triangle`、`fill_triangle`、`set_cursor`、`draw_string` の座標は signed 16 bit（-32768..32767）の整数とする。上記の線の長さ、矩形の幅・高さ、半径は 1..65535 の整数とする。画面内に収まることは要求せず、クリッピングは描画先に従う。これらは命令の入力範囲であり、全境界値の実機描画・実用的なサイズを保証するものではない。スプライト生成・RGB565 画像の寸法制限は下記の個別契約に従う。

共通の `draw_string` は 1..65535 bytes、`print` / `println` は 0..65535 bytes の文字列バイナリーを受け取る。UTF-8 を想定し、埋め込み NUL は拒否する。字形の存在・UTF-8 の完全な妥当性検証とは区別する。入力範囲や文字列形式が不正な場合は `{:error, {:invalid_command, command}}` を描画開始前に返す。

旧 Nerves の基本描画命令で範囲外の座標やゼロ・負の寸法に依存していたコードは移行が必要。環境固有の操作および残るエラー分類は別途確定する。

## 共通描画機能（Phase 4）

### スプライト変形の入力範囲・精度

共通の整数 ID に対する `push_sprite` / `push_rotate_zoom` の転送座標、および `set_pivot` の座標は signed 16 bit（-32768..32767）の整数とする。`push_rotate_zoom` の角度は -360..360 度、倍率（等倍率・X/Y 別倍率とも）は 1/1024..65535/1024 の数値とする。複数回転分の角度は呼び出し側で一回転以内に正規化する。倍率範囲は既存の高速リスト転送で表現可能な範囲に合わせるが、共通の単体変形では 1/1024 単位に丸めない。角度・倍率は描画境界で float32 として扱う。極端に小さい正の数が float32 でゼロになる入力も拒否する。

範囲・型の不正は `{:error, {:invalid_command, command}}` を描画前に返す。ID・自己転送・色・リソースに関する既存のエラー契約を維持する。ここで定めるのは入力の範囲であり、全境界値の実機描画、確保可能な寸法、実行時間、画素の完全一致を保証しない。AtomLGFX の旧符号化済みバッチ・高速リスト転送や Nerves の名前付きスプライトによる独自拡張は、この共通範囲の追加によって変更しない。以前の範囲外の単体変形に依存していたコードは移行が必要。

### スプライトの生成・削除

- `{:create_sprite, id, width, height}` は RGB565（16 bit）で生成する。
- `{:create_sprite, id, width, height, depth}` で深度を明示する。共通の深度指定は 1, 2, 4, 8, 16, 24。実際の内部格納形式、パレットの設定、利用可能なメモリは環境固有。移植可能な通常の画像合成には 16 を推奨する。
- `{:delete_sprite, id}` で解放する。ID は 1..254、幅・高さは 1..32767 の整数。ID の重複生成、存在しない ID の削除、現在選択中のスプライトの削除はエラー。生成・削除はターゲットを切り替えない。
- 生成・描画・転送・削除を同じ render に含められる。途中失敗時は成功済みの操作を巻き戻さない。解放が必要なリソースは別の render または close で後始末する。
- Nerves の名前付き ID と従来の名前付き生成時の既定深度は独自拡張として維持する。

### フォントと文字状態

`{:set_font, :ascii}` は上流 Font0、`{:set_font, :jp}` は AtomLGFX の ui_font_ja_16_min または LovyanGFX Elixir の lgfxJapanGothic_16 を選択する。AtomLGFX の日本語フォント搭載は LGFX_PORT_ENABLE_JP_FONTS に依存し、無効時は `{:error, {:unsupported_font, :jp}}`。識別子の正規化と実際の搭載状況は区別する。

新しい set_font は上流 setFont を利用し、文字倍率・色・datum・カーソル等を維持する。フォント固有のメトリクスは変わる。旧 AtomLGFX set_text_font_preset は倍率を 1 に戻す従来の動作を維持し、新規コードでは set_font を使用する。Nerves の具体的な上流フォント名は独自拡張として維持する。

`{:set_text_size, scale}` / `{:set_text_size, sx, sy}` の共通範囲は 1/1024..65535/1024、1/1024 単位に丸める。ASCII の表示および日本語の実用文字集合（例: 温度、湿度、開始、停止）は実機・フォントデータで検証する。`{:set_font, :jp}` が利用可能な構成での最小保証文字集合は [font-coverage.txt](font-coverage.txt) の464コードポイントとする。[フォント検証](font-coverage.md) に従って追加・更新時に実データの収録範囲を確認する。文字の追加は許容する。全文字の実機目視、フォントの完全一致や全 Unicode 文字への対応は保証しない。

### RGB565 画像転送

`{:push_rgb565, x, y, width, height, pixels}` は選択中ターゲットへ描画する。座標は signed 16 bit 整数、幅・高さは 1..32767 の整数。pixels は行優先、パディングなし、各画素 little-endian RGB565 のバイナリー（正確に width * height * 2 bytes）。例: 赤、緑の2画素は `<<0x00, 0xF8, 0xE0, 0x07>>`。Color.pixels_le/1 で生成できる。

バイト順は swapBytes の既存設定に依存させない。表示先固有の出力バイト順設定は別の契約である。画面外はクリッピングする。利用可能なバッファー・バッチサイズ・転送性能は環境固有。旧 AtomLGFX の strided 画像転送、Nerves の push_image、各画像形式・ファイル読み込みは独自拡張として扱う。旧 Nerves push_rgb565 が swapBytes の動作に依存していた場合は移行が必要。

## 実装状況の管理

実装済み・条件付き・未実装・独自拡張をロードマップと適合テストで区別する。共通 API 仕様と実装の差分はロードマップに記録する。残る入力範囲、ネイティブエラーの詳細は実装・検証時に確定する。各パッケージのバージョンと仕様バージョンは独立させる。物理表示、DMA、メモリ、性能の検証は実機で行う。
