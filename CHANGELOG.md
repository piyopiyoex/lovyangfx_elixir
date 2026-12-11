# 変更履歴

## 未リリース

### 共通 API の追加回帰検証・修正（2026-12-11）

- 共通描画デモに全8回転方向、全6色深度、座標変換・キー透過の検証ページを追加する。Nerves と AtomVM で同一のデモソースを使用する。
- 32-bit framebuffer へのパレット付きスプライト転送で不足していた変換コールバックを補い、null コールバックを呼び出さないようにする。
- 対応する direct BGRA32 framebuffer への RGB332 転送時の赤成分の変換を修正する。1/2/4/8-bit の直接転送・RGB565 への合成・パディングの回帰テストを追加する。
- ホスト66件成功（4件除外）、SampleApp 26件成功、日本語保証文字集合464文字の検査成功。Pi 3 で D1/D2/D4/D8/D16/D24/T と R0〜R7 の API 実行・物理表示、BasicOps → MovingIcons → BasicOps の実機回帰に成功した。firmware は Valid (A)、検証前後の boot ID は一致し、最終確認時の uptime は1時間15分。

### 共通 API 整合化 Phase 5

- 日本語フォントの最小保証文字集合464文字を定義し、Elixir のフォント検査を Justfile と CI に追加する。
- 共通エラーの表示と分類済みエラーの保持を整備する。旧 API の扱いを明示し、通常のテストを init へ移行し、旧 start の契約テストを維持する。
- 整数 ID の単体スプライト変形の角度・倍率範囲を AtomLGFX と統一する。範囲外の入力は描画前に拒否する。名前付きスプライトの独自拡張は維持する。
- 共通の基本描画命令を signed 16 bit 座標、1..65535 の寸法・半径に統一する。範囲外の座標・ゼロや負の寸法を利用していた旧コードは移行が必要。文字列長・空文字列・埋め込み NUL の契約も AtomLGFX と揃える。
- 両ライブラリで共用する静止画サンプルと [移行ガイド](docs/migration-guide.md) を追加する。
- 描画命令の数値引数の事前検証を修正する。`nil`、非数値、対象の C int 範囲外の整数を拒否し、不正入力が後続の native 実行に達しないようにする。
- ライブラリ61件、Quickstart 24件成功、失敗0件、実機専用4件除外。Raspberry Pi 3 と ESP32-S3 で共通描画サンプルを目視確認した。AtomLGFX 側の契約・目視検証も成功。

### 共通 API 整合化 Phase 4

- 数値 ID の create_sprite / delete_sprite を共通仕様に整合する。既定深度は 16、寸法は 1..32767。名前付き ID の既定深度は従来通り。確保失敗の検査を追加する。
- :ascii / :jp は Phase 2 で追加した Font0 / lgfxJapanGothic_16 を維持する。上流 setFont が TextStyle とカーソルを変更しないことを 1.3.1 のソースで確認した。
- `push_rgb565` を LE RGB565 の固定契約とし、型付き画素の行バッファーで描画する。swapBytes に依存した旧動作とは異なる。旧 push_image は従来の転送経路を維持する。
- Null backend にターゲット単位のフォント・文字倍率・色・datum・カーソルの記録を追加する。実描画・メトリクスを再現するものではない。
- 文字倍率の共通範囲は 1/1024..65535/1024、1/1024 単位に丸める。旧コードが範囲外・高精度の値に依存していた場合は移行が必要。
- LE RGB565 の転送・非黒透過・クリッピングを framebuffer ioctl shim で検証する回帰テストを追加する。
- 対応する direct BGRA32 framebuffer で RGB565 の画像転送・画面回転・スプライト回転／拡大縮小時の色化けを修正する。座標変換と色変換を native adapter 内に閉じる。
- 32-bit framebuffer shim に、全 8 回転方向の RGB565 転送、クリッピング、stride・offset、変形・キー透過と未変更画素の回帰テストを追加する。

Raspberry Pi 3 で主要共通 API の実機検証を実施し、上記の色化けを修正・再確認した。`just check` は 82 件成功、失敗 0 件、4 件除外。最小保証文字集合、性能、他の framebuffer 形式・転送経路は引き続き検証する。旧 push_rgb565 の swapBytes 依存コードと文字倍率の変更は移行ガイドで説明する。

### 共通 API 整合化 Phase 3

- 数値 ID 1..254 を追加する。ネイティブ内部では整数キーに i:、文字列・atom の名前に n: を付与する。整数 1、文字列 "1"、文字列 "i:1" は独立したリソースとなる。従来の同一名 atom / string の同一性は維持する。
- push_sprite / push_rotate_zoom は選択中のターゲットへ転送する。直接 framebuffer の RGB565 高速 blit は転送先が主画面の場合に限る。各 render の初期・終了ターゲットは :screen。
- 透過キー付き push_sprite の5要素形式、等倍率 push_rotate_zoom、set_pivot を追加する。旧 push_sprite_with_key_color の表記は移行期間中維持する。数値 ID の転送座標は signed 16 bit 整数とし、名前付き ID の既存座標拡張は維持する。
- 存在しない ID、重複作成、選択中のスプライト削除、自己転送を明示的に拒否する。native の確保失敗は out_of_memory。失敗時の後続処理・自動反映は停止し、成功済みの命令は巻き戻さない。
- Null backend にタグ付きリソース管理・ターゲット選択・画面とスプライトの回転の区別・成功済み命令の記録を追加する。実描画は行わない。
- 既存の create_sprite / delete_sprite 命令を維持する。共通生成・削除は Phase 4 の仕様に整合した。

転送先が従来の画面固定から変更される。従来どおり主画面へ転送する場合は {:target, :screen} を明示する。重複生成による置換や、存在しないスプライト削除の黙認に依存していたコードも移行が必要。Linux framebuffer shim と Nerves 実機で描画・透過・クリッピング・回転・メモリを検証する。

### 共通 API 整合化 Phase 2

- `LovyanGFX.init/0,1`、render/2、display/0、close/0、set_rotation/1 を追加。start/0,1 は非推奨化するが従来の :already_started とオプション契約は維持する。
- native render・寸法・回転照会の暗黙初期化を廃止。未初期化は {:error, :not_initialized}。初期化済みの init は {:error, :already_initialized}。
- close はスプライト・フレームバッファーを解放する。MovingIcons が実行中の場合は resource_busy とし、明示的な停止後に終了する。ネイティブデモのアルゴリズム・API は変更しない。
- render/2 の display オプション、空リスト no-op、末尾の重複反映防止、エラー時の自動反映中止を native と Null backend に追加。ターゲットを呼び出しの前後で :screen に戻す。
- Null backend は初期化状態、回転、反映回数を記録する。描画の正しさや並行性を証明するものではない。
- Font.normalize/1 に :ascii / :jp を追加し、既存フォント名は維持する。主要なフォント状態の維持は Phase 4 の実機検証で確認した。
- Errors.format_error/1 を追加。未分類のネイティブ理由は native_error で保持する。旧 render/1 の入力エラー・ネイティブエラー・未初期化時の戻り値の変更は破壊的変更として扱う。

### 共通 API 整合化 Phase 1

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange / tft_orange: 0xFD20 → 0xFDA0、purple / tft_purple: 0x8010 → 0x780F、pink: 0xFC9F → 0xFE19。既存別名を維持し、AtomLGFX の主要色を追加する。
- `Color.color565/3` などの共通変換 API、名前付き色関数、RGB チャンネル形式を追加。`rgb565/3` は非推奨。
- `Color.normalize/1` の旧 `unknown_color` / `invalid_rgb_channel` を `{:invalid_color, input}` に統一し、`TextDatum.normalize/1` の旧 `unknown_text_datum` を `{:invalid_text_datum, input}` に統一する。centre 別名は center に正規化する。これらは既存のエラーにパターンマッチするコードに影響する。

## 0.1.0

- Linux framebuffer 向け LovyanGFX NIF を Hex に初公開します。
- 図形、文字、画像、スプライトの描画 API と Nerves 向けの起動補助を提供します。
- framebuffer の stride と byte order に対応する buffered RGB565 モードを選択できます。
- buffered RGB565 モードでは、`output_rotation: 180` で画面への出力を 180 度回転できます。
- LovyanGFX 1.3.1 を使用します。対応する direct 32-bit framebuffer で opaque RGB565 sprite の色順・stride・offset・clipping を考慮した転送を行います。MovingIcons の RGB565 素材の入力バイト順も修正しています。
- Nerves Quickstart を BasicOps と MovingIcons の二画面に集約し、タッチ操作および IEx による切り替えに対応します（Raspberry Pi 3 で実機確認、Pi 4 は設定のみ）。
