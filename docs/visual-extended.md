# 追加目視検証（全回転・全深度・変形）

`SampleApp.CommonVisualExtended` は両リポジトリで同一の命令列を使用する。従来の A〜F 検証は維持する。専用デモ画面で実行し、スプライト ID 1、2 は他用途と共用しない。メモリ不足・負荷・全 framebuffer 形式の検証は別途行う。

| ページ | 期待結果 |
| --- | --- |
| R0〜R7 | 論理左上赤・右上緑・左下青・右下黄。枠・文字・上向き矢印も一体として回転・反転。寸法は偶奇で入れ替わる。中央の3行は同じ RGB 順、左右端のクリップは GB / RG。 |
| D1、D2、D4、D8 | DIRECT と COMPOSE は黒白白黒の同じパターン（低深度の色量子化・パレット差は別契約）。RECREATE は黒白の2分割。 |
| D16、D24 | DIRECT と COMPOSE は赤緑青白。RECREATE は黒白の2分割。 |
| T | 青地に黒キーでは赤・緑だけ、赤キーでは黒・緑だけ。下段はそれぞれ +45 / -45 度と非等倍率の変形。 |

API 成功ログ、寸法と回転番号、目視結果を区別して記録する。上流の回転規則に従い、R4〜R7 の物理的な反転も確認する。単に文字が読めることだけでは合格としない。全ページの成功を報告する際は、個別に不一致がないことを確認する。

## Nerves

Quickstart firmware を再構築し OTA 後、IEx で1ページずつ確認する。

```elixir
SampleApp.CommonVisualExtended.pages()
SampleApp.common_visual_extended({:rotation, 0})
SampleApp.common_visual_extended({:rotation, 7})
SampleApp.common_visual_extended({:depth, 1})
SampleApp.common_visual_extended({:depth, 24})
SampleApp.common_visual_extended(:transform)
SampleApp.basic_ops()
```

各ページの呼び出しを既存 GenServer で直列化し、表示後に論理回転設定を復元する。元のアニメーションは停止したままにする。次の IEx 操作で切り替える。全15ページを個別に確認する。
