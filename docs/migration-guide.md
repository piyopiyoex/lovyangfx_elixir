# 共通 API への移行ガイド（LovyanGFX Elixir）

対象: 共通 API 整合化の未リリース変更（[PR #13](https://github.com/piyopiyoex/lovyangfx_elixir/pull/13)）。既存の v0.1.0 に新 API がすべて含まれるという意味ではありません。共通仕様は [api-compatibility.md](https://github.com/piyopiyoex/lovyangfx_elixir/blob/main/docs/api-compatibility.md)、検証状況は [ロードマップ](https://github.com/piyopiyoex/lovyangfx_elixir/blob/main/docs/api-alignment-roadmap.md) を参照してください。

共通 API を初めて使う場合は、先に [共通 API ガイド](common-api-guide.md) を読んでください。この文書は既存コードを新しい facade へ移行するときの差分を説明します。

## LovyanGFX Elixir 固有の移行

| 従来の API・動作 | 新 API・注意点 |
| --- | --- |
| `LovyanGFX.start(opts)` | `LovyanGFX.init(opts)`。旧 start は非推奨として維持 |
| start の `:already_started` | init は `{:error, :already_initialized}` |
| 描画・寸法取得時の暗黙初期化 | 描画前に明示的に init |
| `render(commands)` | 同じ関数名。エラー・転送先の新契約に注意 |
| `{:push_sprite_with_key_color, id, x, y, color}` | `{:push_sprite, id, x, y, color}` |
| 名前付きスプライト | 既存名は維持。共通コードは整数 1..254 |
| `:font0` / `:japan_gothic_16` | 共通コードは `:ascii` / `:jp` |
| `Color.rgb565/3` | `Color.color565/3` |

従来の名前付き ID は固有拡張として残ります。整数 1 と文字列 `"1"` は異なるスプライトです。名前付き create_sprite の既定深度は従来通りです。共通の数値 ID では 16 bit が既定です。

`push_sprite` / `push_rotate_zoom` の転送先が従来の主画面固定から選択中ターゲットに変わります。主画面へ転送する前には `{:target, :screen}` を明示してください。重複生成による置換や未存在の削除が成功することに依存した処理も修正します。旧 `unknown_color`、`invalid_rgb_channel`、`unknown_text_datum` を判定する箇所は共通エラーに合わせて見直します。

### 初期化と framebuffer 設定

```elixir
alias LovyanGFX, as: LGFX
:ok = LGFX.init(width: 800, height: 480, framebuffer: "/dev/fb0")
```

Nerves アプリはドライバーの準備、framebuffer の出現待ち、必要に応じた console の切り離しを行います。`LovyanGFX.Nerves.Renderer` が初期化を担当する場合は二重に初期化しないでください。MovingIcons 実行中は通常描画・close が `:resource_busy` になる場合があるため、先にデモを停止します。

SHARP Brain などの `framebuffer_mode: :buffered_rgb565`、`swap_bytes`、`output_rotation` は出力設定です。`output_rotation: 180` は完成フレームの転送方向を変え、`set_rotation/1` は論理描画座標を変えます。旧 `push_image` や具体的な上流フォント名、画像ファイル描画は固有拡張として維持します。旧 `push_rgb565` が swapBytes に依存していた場合は画像データを LE に変換します。

独自 backend は `close/0` と自動反映抑止を扱う `render/2` を実装し、初期化・回転・エラーの契約を確認してください。NullBackend は命令と状態を記録するだけで、物理描画の検証ではありません。


### 旧 API の扱い

- `start/0,1` と `Color.rgb565/3` はコンパイル時の非推奨警告を維持する。`init/0,1` と `Color.color565/3` を使用する。旧 API の戻り値を検証する回帰テストは残す。
- `push_sprite_with_key_color`、旧フォント名などは移行用の互換形式として維持する。新規共通コードは `push_sprite` の透過キー付き形式、`:ascii` / `:jp` を使用する。
- 名前付きスプライト、画像ファイル描画、framebuffer 固有設定、ネイティブ MovingIcons は固有 API として維持する。

## 共通 API の使い方

新規の基本描画はトップレベルの facade を利用します。機器固有の初期化設定とライブラリの alias を分離すれば、描画命令列を共用できます。画面は一つの描画責任者が管理し、デモや別プロセスとの同時描画を避けてください。

```elixir
# AtomVM: alias AtomLGFX, as: LGFX
# Nerves: alias LovyanGFX, as: LGFX
# opts は使用する機器に合わせて用意する。
:ok = LGFX.init(opts)
:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :middle_center},
  {:draw_string, "Hello LovyanGFX", div(LGFX.width(), 2), div(LGFX.height(), 2)}
])
```

表示が不要になったときに `LGFX.close()` で画面・スプライトを解放します。すぐに close した場合の物理画面の状態は機器依存です。

| 操作 | 共通 API |
| --- | --- |
| 初期化・終了 | `init/0,1`、`close/0` |
| 描画・反映 | `render/1,2`、`display/0` |
| 情報取得 | `width/0`、`height/0`、`rotation/0`（成功時は整数） |
| 画面の回転 | `set_rotation/1`（0..7） |

有効な初期化の繰り返しは `{:error, :already_initialized}`、未初期化の描画・寸法取得は `{:error, :not_initialized}`、終了済みの close は `:ok` が共通契約です。再設定する場合は描画を停止し、close の成功後に init します。残るエラー分類・実機差分はロードマップで管理します。

### 画面反映

共通 `render(commands)` は空でない命令列の最後に自動反映します。最後が `:display` なら重複反映しません。反映だけを後にまとめる場合は次のようにします。

```elixir
:ok = LGFX.render([{:fill_screen, :black}], display: false)
:ok = LGFX.render([{:fill_rect, 10, 10, 40, 20, :red}], display: false)
:ok = LGFX.display()
```

`display: false` でも命令列内の `:display` は実行します。直接描画方式では反映を抑止しても画素は物理画面に現れることがあります。トランザクションやアトミックな更新ではありません。途中エラー時は後続命令・自動反映を停止しますが、実行済みの命令は取り消しません。

## 色・文字基準位置

色は snake_case の atom または明示形式を使用します。裸の整数は RGB565 です。例えば `:red`、`0xF800`、`{:rgb, 255, 0, 0}`、`{:rgb888, 0xFF0000}` は赤です。24-bit の整数をそのまま渡さず、RGB888 と明示してください。`Color.normalize/1` の成功は `{:ok, rgb565}`、共通の色エラーは `{:error, {:invalid_color, input}}` です。

名前付き色は上流 LovyanGFX の値に合わせました。旧 UI の色を保ちたいときは以下の旧 RGB565 値を明示してください。

| 色 | 旧値 | 新値 |
| --- | --- | --- |
| `:light_grey` / `:light_gray` | `0xC618` | `0xD69A` |
| `:orange` / `:tft_orange` | `0xFD20` | `0xFDA0` |
| `:purple` / `:tft_purple` | `0x8010` | `0x780F` |
| `:pink` | `0xFC9F` | `0xFE19` |

文字基準位置は `:top_left`、`:middle_center`、`:bottom_right`、`:baseline_left` のような正式名を使います。`centre` の別名は `center` に正規化します。共通 API では旧短縮名や数値に頼らないでください。

| 位置 | left | center | right |
| --- | --- | --- | --- |
| top | 0 | 1 | 2 |
| middle | 4 | 5 | 6 |
| bottom | 8 | 9 | 10 |
| baseline | 16 | 17 | 18 |

表の数値は上流 enum の参考値であり、共通 API の入力形式ではありません。`TextDatum.normalize/1` は正式 atom を返し、不正値は `{:error, {:invalid_text_datum, input}}` です。

## スプライトの生成・合成・解放

主画面は `:screen`、共通スプライト ID は整数 1..254 です。生成・削除は render 命令として実行できます。既定深度は RGB565 (16 bit)、幅・高さは 1..32767。深度 1、2、4、8、16、24 を明示できますが、実際の確保可能サイズ・枚数はメモリと機器に依存します。通常は 16 を推奨します。

```elixir
# ID 1、2 が未使用の専用描画環境で実行する。
:ok = LGFX.render([
  {:create_sprite, 1, 32, 24},
  {:target, 1},
  {:fill_screen, :red},
  {:fill_circle, 16, 12, 8, :green},
  {:set_pivot, 16, 12},
  {:create_sprite, 2, 48, 32, 16},
  {:target, 2},
  {:fill_screen, :blue},
  {:push_sprite, 1, 8, 4, :red},
  {:target, :screen},
  {:push_sprite, 2, 10, 20},
  {:push_rotate_zoom, 1, 100, 60, 90, 1.5, 1.5},
  {:delete_sprite, 1},
  {:delete_sprite, 2}
])
```

転送先は選択中のターゲットです。赤を透過キーとした例では、青背景に緑の円だけが残ります。色キー透過はアルファブレンドとは異なります。`push_rotate_zoom` は等倍率・X/Y 別倍率・X/Y 別倍率と色キーの形式を共通化しています。

生成・削除ではターゲットは切り替わりません。毎回の render は主画面から始まり、ターゲット選択はその呼び出し内に閉じます。再度スプライトに描くなら `{:target, id}` を指定してください。自己転送、選択中の削除、重複生成、未存在 ID の参照はエラーです。途中失敗で残ったリソースは別の render で解放するか、表示の所有者が close して再初期化してください。

## フォントと倍率

`{:set_font, :ascii}` と `{:set_font, :jp}` を共通で使用します。フォント切替は文字倍率・色・datum・カーソルを維持する設計です。具体的な字形・メトリクス・対応文字集合は同一ではありません。`{:set_text_size, scale}` または `{:set_text_size, sx, sy}` は 1/1024..65535/1024 の範囲で、1/1024 単位に丸めます。範囲外・高精度の倍率に依存していたコードは見直してください。

## RGB565 画像転送

新しい共通命令は `{:push_rgb565, x, y, width, height, pixels}` です。選択中ターゲットへ、行優先・パディングなし・little-endian の RGB565 を転送します。座標は signed 16 bit、幅・高さは 1..32767、バイナリー長は `width * height * 2` bytes です。

```elixir
# Color は使用するライブラリに合わせて alias する。
# alias AtomLGFX.Color
# alias LovyanGFX.Color
pixels = Color.pixels_le([0xF800, 0x07E0])
# <<0x00, 0xF8, 0xE0, 0x07>>
:ok = LGFX.render([{:push_rgb565, 10, 10, 2, 1, pixels}])
```

画像入力と表示先のバイト順設定は独立しています。旧素材が big-endian の場合は各画素を正しい LE 形式に変換し、stride 付き素材は各行の余分なバイトを除去してください。画像全体のバイト列を逆順にしてはいけません。大きな画像は機器のバッチ・メモリ制約を確認し、必要なら行単位等に分割します。

## エラー処理

成功済みの描画はロールバックされません。状態変更は `:ok`、失敗は `{:error, reason}`、情報取得は成功時に値を返します。旧 API の理由や数値だけにパターンマッチしていた処理は見直します。例えば `{:sprite_not_found, id}`、`{:sprite_already_exists, id}`、`{:sprite_in_use, id}`、`{:invalid_sprite_transfer, id}`、`{:invalid_command, command}` などを扱い、未知の理由も記録します。未分類の native エラーは `{:native_error, reason}` で保持される場合があります。全エラー分類が確定したわけではありません。

## 移行時の確認

- 機器固有の設定と描画責任者を確認し、明示的に初期化する。
- 色、文字位置、フォント倍率、バイト順、sprite の転送先・ID・解放を見直す。
- 旧エラーへのパターンマッチ、自動反映と明示反映の使い分けを確認する。
- ホスト検査と実機での目視確認を分ける。共通サンプルは ASCII のみであり、日本語の最小保証文字集合や全デバイスの互換性を証明しない。

## サンプルで確認する

```sh
just check
```

[Quickstart](https://github.com/piyopiyoex/lovyangfx_elixir/tree/main/examples/nerves_rpi3) の対応 firmware を構築・OTA した専用機器で、SSH の IEx から `SampleApp.common_drawing()` を実行します。前のデモは停止されます。`SampleApp.basic_ops()` / `SampleApp.moving_icons()` で既存デモに戻せます。

2026-12-10 時点でライブラリ61件、Quickstart 24件成功、失敗0件、実機専用4件除外です。Pi 3 の共通描画サンプル・既存デモの目視と IEx 切替を確認しました。数値引数の事前検証修正後の firmware 実機再検証、Pi 4、SHARP Brain は未実施です。
