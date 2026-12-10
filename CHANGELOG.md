# 変更履歴

## 未リリース

### 共通 API 整合化 Phase 2

- `LovyanGFX.init/0,1`、render/2、display/0、close/0、set_rotation/1 を追加。start/0,1 は非推奨化するが従来の :already_started とオプション契約は維持する。
- native render・寸法・回転照会の暗黙初期化を廃止。未初期化は {:error, :not_initialized}。初期化済みの init は {:error, :already_initialized}。
- close はスプライト・フレームバッファーを解放する。MovingIcons が実行中の場合は resource_busy とし、明示的な停止後に終了する。ネイティブデモのアルゴリズム・API は変更しない。
- render/2 の display オプション、空リスト no-op、末尾の重複反映防止、エラー時の自動反映中止を native と Null backend に追加。ターゲットを呼び出しの前後で :screen に戻す。
- Null backend は初期化状態、回転、反映回数を記録する。描画の正しさや並行性を証明するものではない。
- Font.normalize/1 に :ascii / :jp を追加し、既存フォント名は維持する。フォント状態の完全な互換性は Phase 4 で検証する。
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
