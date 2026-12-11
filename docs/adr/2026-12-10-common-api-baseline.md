# ADR: 共通色・文字基準位置の基準

## 状態

採用。共通 API 仕様の基準として使用中。

## 背景

AtomLGFX と LovyanGFX Elixir で名前付き色と文字基準位置の扱いが異なっていた。特に TextDatum は上流 enum が疎な値を持つため、単純な連番として扱うと文字位置がずれる。

## 決定

- LovyanGFX 1.3.0 の enum を基準とする。1.3.1 の対応 enum は同一 Git blob であり、この整合化のために上流バージョンを変更しない。
- 名前付き色と TextDatum の公開名・値・正規化結果を両ライブラリでそろえる。
- AtomLGFX の [共通 API 仕様](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-compatibility.md) を正本とし、LovyanGFX Elixir に同期コピーを置く。共通テストも同じ期待値を使う。
- 第三の共有 Hex パッケージは作らない。MovingIcons は従来の native demo として独立させる。

## 理由

両環境の描画コードを共有するには、色と文字位置が同じ意味で解釈される必要がある。内部実装や依存関係を無理に共有するより、公開契約とテストデータを同期する方が小さく保守しやすい。

## 影響

旧色の値に依存するアプリは、以前の見た目を保つために旧 RGB565 値を明示する必要がある。TextDatum の誤った値で生成した符号化済み batch は元の命令列から再生成する。エラー理由の変更と移行方法は CHANGELOG / migration guide に記録する。

## 再評価条件

LovyanGFX の enum が変更された場合、または共通仕様の正本・同期方法を変更する場合。
