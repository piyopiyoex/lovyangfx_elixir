# Architecture Decision Records

ADR は、実装手順ではなく、将来の変更時にも参照する設計判断を記録します。判断を変更するときは既存 ADR を履歴として残し、新しい ADR から置き換え先を明記します。

## 共通 API

| 文書 | 決めたこと |
| --- | --- |
| [共通色・文字基準位置](2026-12-10-common-api-baseline.md) | LovyanGFX の値を基準に色と TextDatum をそろえる |
| [共通 facade と lifecycle](2026-12-10-common-facade-lifecycle.md) | トップレベル facade、明示的 init / render / close、既存 native state の利用 |
| [スプライトの識別と転送先](2026-12-10-sprite-target-selection.md) | :screen、整数 ID 1..254、render 内に閉じた target 選択 |
| [フォント・スプライト・RGB565 画像](2026-12-10-common-drawing-features.md) | sprite lifecycle、font state、little-endian RGB565 |

## Nerves / Linux 固有

| 文書 | 決めたこと |
| --- | --- |
| [0001: device 固有 framebuffer 差分](0001-device固有のframebuffer差分をopt-in-capabilityとして扱う.md) | public drawing API を維持し、buffered mode を opt-in capability とする |
| [0002: direct BGRA32 image transfer](0002-direct-bgra32-image-transfer.md) | framebuffer 固有の色・座標・低色深度変換を native adapter に集約する |

## 開発・保守

- [CI と品質検査の統一](2026-12-11-ci-alignment.md)
