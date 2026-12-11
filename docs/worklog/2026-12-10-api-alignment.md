# 共通 API 整合化の実装記録

日付: 2026-12-10〜2026-12-11  
親 Issue: [#5](https://github.com/piyopiyoex/lovyangfx_elixir/issues/5)  
統合 PR: [#13](https://github.com/piyopiyoex/lovyangfx_elixir/pull/13)

## 目的

Nerves / Linux 向け LovyanGFX Elixir と AtomVM / ESP32 向け AtomLGFX で、基本的な描画命令と公開 API の考え方をそろえる。描画コードを共有しながら、framebuffer、タッチ、画像形式、メモリ、native backend などの環境固有機能は各ライブラリに残す。

## 主な設計判断

1. **色と文字位置:** LovyanGFX 1.3.0 / 1.3.1 の enum を基準に RGB565 色定数と12種類の TextDatum をそろえる。
2. **公開 facade:** AtomLGFX と LovyanGFX をそれぞれトップレベル facade とし、init / render / display / close、寸法・回転取得を共通化する。
3. **状態管理:** 各 backend の既存 native state と lock を利用する。新しい常駐プロセスや第三の共有パッケージは導入しない。
4. **描画のまとまり:** render は命令リストを順に実行する。既定で最後に画面へ反映し、display: false で自動反映を抑止できる。途中失敗時に実行済み命令は rollback しない。
5. **ターゲットとスプライト:** 主画面は :screen、共通 ID は整数1..254。ターゲット選択は render 内に閉じ、存在しない ID・重複・自己転送・選択中の削除を拒否する。Nerves の名前付き ID は独自拡張として維持する。
6. **フォントと画像:** :ascii / :jp、文字状態を維持する set_font、little-endian RGB565 の push_rgb565 を共通化する。文字集合・内部 pixel format・メモリ上限は環境固有。
7. **互換性:** 旧 start、名前付き sprite、画像ファイル描画、buffered RGB565、MovingIcons などの有用な固有機能は維持する。start は非推奨。

詳細な決定理由は [ADR](../adr/README.md)、公開契約の正本は [AtomLGFX 共通 API 仕様](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-compatibility.md)、Nerves 固有の移行は [移行ガイド](../migration-guide.md) を参照する。

## 実装のまとまり

| 領域 | 実装内容 |
| --- | --- |
| 色・datum | 名前付き色、RGB565/RGB888 変換、TextDatum 正規化、旧誤マッピングの修正 |
| facade・lifecycle | トップレベル API、明示的 init/close、render/display、共通エラー形式 |
| sprite target | :screen、整数 ID、ターゲット選択、転送、リソース検査 |
| drawing features | sprite lifecycle、font switch、LE RGB565 image、pivot / rotate / zoom |
| Nerves backend | direct / buffered framebuffer、NullBackend、Quickstart、native adapter |

## 検証結果

- ライブラリ host tests: 66件成功、実機専用4件除外。
- Quickstart host tests: 26件成功。
- direct BGRA32 framebuffer の1/2/4/8-bit 直接転送、RGB565 合成、画素値・padding のホスト回帰テスト成功。
- 日本語フォント最小保証文字集合464文字のデータ収録を検査。HexDocs HTML / Markdown / EPUB 生成成功。
- ARMv7 NIF と Raspberry Pi 3 firmware の build / OTA 成功。
- D1/D2/D4/D8/D16/D24/T、R0〜R7 の実機表示を確認。BasicOps → MovingIcons → BasicOps の実機回帰も成功。
- firmware は Valid (A)。boot ID は検証前後で一致。最終確認時 uptime は約1時間15分、memory usage は58 MB（7%）。
- GitHub Actions [CI #59](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/48708988498) の OTP 26 / Elixir 1.16、OTP 29 / Elixir 1.20、Nerves example の3 jobが成功。

## 低色深度 framebuffer の不具合

Pi 3 の D1 実行で SSH 切断と再起動を確認した。ホスト回帰テストで、direct BGRA32 へのパレット変換 callback 不足と RGB332 変換の不具合を特定し、NIF adapter 側で補正した。修正前の crash backtrace は取得できていないため、再起動の正確な機序は未確定。詳細なソース調査・テスト・boot ID は [専用 worklog](20261211-nerves-low-depth-palette-framebuffer.md) を参照する。

## マージ後も継続する課題

- [AtomLGFX #26](https://github.com/piyopiyoex/atomlgfx/issues/26): 共通引数範囲・精度、native エラー経路、旧 batch 移行、追加適合性。
- [AtomLGFX #27](https://github.com/piyopiyoex/atomlgfx/issues/27): 464文字の最小保証集合外・未収録文字の描画挙動。
- [LovyanGFX Elixir #14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14): Pi 4、SHARP Brain、別 framebuffer 構成。
- [AtomLGFX #30](https://github.com/piyopiyoex/atomlgfx/issues/30): メモリ、排他、長時間稼働、性能。

これらは追加機種・追加経路・境界条件の継続検証であり、確認済みの Pi 3 / direct BGRA32 構成に対する共通 API 統合とは分けて追跡する。

## 関連記録

- [共通 API の Raspberry Pi 3 実機検証](2026-12-10-api-alignment-hardware-validation.md)
- [共通描画サンプルと両プラットフォーム検証](2026-12-10-common-drawing-sample.md)
- [日本語フォントの追加適合性検証](2026-12-11-font-coverage.md)
- [低色深度 framebuffer の修正](20261211-nerves-low-depth-palette-framebuffer.md)
