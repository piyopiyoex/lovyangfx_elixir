# 共通 API 整合化ロードマップ

状態: コア API は実装済みで、統合 PR #13 は main にマージ済み。LovyanGFX Elixir v0.1.0 に含める初回公開候補です。未検証の境界条件・別機種・性能課題は後続 Issue で管理します。

- 親 Issue: [#5](https://github.com/piyopiyoex/lovyangfx_elixir/issues/5)
- 統合 PR: [#13](https://github.com/piyopiyoex/lovyangfx_elixir/pull/13)
- 共通仕様の正本: [AtomLGFX api-compatibility.md](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-compatibility.md)
- 共通 API の使い方: [common-api-guide.md](common-api-guide.md)
- 実装・検証の経緯: [worklog/2026-12-10-api-alignment.md](worklog/2026-12-10-api-alignment.md)

## 何を共通化したか

- 色、RGB565/RGB888 変換、名前付き色、TextDatum。
- init / render / display / close と寸法・回転取得。
- :screen、整数スプライト ID 1..254、ターゲット選択、生成・削除・転送。
- フォント切替、LE RGB565 画像転送、共通描画サンプル。
- Nerves / Linux framebuffer backend、NullBackend、Quickstart、移行ガイド。

Nerves と AtomVM では初期化設定、native backend、デバイス能力が異なる。内部実装やすべての高度な機能を同一にすることは目的としない。MovingIcons は従来の native demo として維持する。

## 検証済み範囲

| 領域 | 結果 |
| --- | --- |
| ライブラリの host tests | 66件成功、実機専用4件除外 |
| Quickstart host tests | 26件成功 |
| native framebuffer | 1/2/4/8-bit 直接転送、RGB565 合成、画素値・padding の回帰テスト成功 |
| 日本語フォント | 最小保証文字集合464文字を両データで検査 |
| Raspberry Pi 3 | D1/D2/D4/D8/D16/D24/T、R0〜R7 の実機表示を確認 |
| 既存デモ | BasicOps → MovingIcons → BasicOps の実機回帰成功 |
| Firmware | ARMv7 build / OTA 成功、Valid (A)、boot ID 維持 |
| CI | 最新の結果は [統合 PR #13 の Checks](https://github.com/piyopiyoex/lovyangfx_elixir/pull/13/checks) を参照 |

実機検証は記載した Pi 3 / 公式7インチ DSI / direct BGRA32 構成に対するもの。全 framebuffer 形式、全入力境界、全機種での互換性を保証しない。D1 の修正前クラッシュは確認したが、クラッシュ時の backtrace がなく、リセットに至る正確な機序は未確定。

## マージ後も継続する課題

| Issue | 範囲 |
| --- | --- |
| [AtomLGFX #26](https://github.com/piyopiyoex/atomlgfx/issues/26) | 共通引数範囲・精度、native エラー経路、旧 batch 移行、追加適合性 |
| [AtomLGFX #27](https://github.com/piyopiyoex/atomlgfx/issues/27) | 464文字の最小保証集合外・未収録文字の描画挙動 |
| [LovyanGFX Elixir #14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14) | Pi 4、SHARP Brain、別 framebuffer 構成 |
| [AtomLGFX #30](https://github.com/piyopiyoex/atomlgfx/issues/30) | メモリ、排他、長時間稼働、性能 |

AtomVM 側の factory partition 容量と SPI handoff / 物理タッチは AtomLGFX #28 / #29 で追跡する。
