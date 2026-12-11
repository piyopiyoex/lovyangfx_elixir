# リリース手順

## 命名規則

バージョンを `X.Y.Z` とした場合、次の名前を使用します。

| 対象 | 形式 | 例 |
| --- | --- | --- |
| release branch | `rel-vX.Y.Z` | `rel-v0.2.0` |
| PR title | `vX.Y.Z release` | `v0.2.0 release` |
| release commit | `vX.Y.Z release` | `v0.2.0 release` |
| Git tag | `vX.Y.Z` | `v0.2.0` |
| GitHub Release title | `vX.Y.Z` | `v0.2.0` |
| CHANGELOG heading | `## vX.Y.Z - YYYY-MM-DD` | `## v0.2.0 - 2026-12-11` |

## Release PR

1. `main` から `rel-vX.Y.Z` を作成します。
2. PR title を `vX.Y.Z release` にします。
3. `mix.exs` の `@version` と ExDoc の `source_ref`、`CHANGELOG.md` の見出しと内容を更新します。
4. CI とレビューを通してから `main` に squash merge します。
5. tag は release branch ではなく、マージ後の `main` に作成します。

## 公開前チェック

```sh
mix deps.get --check-locked
reuse lint --plain
mix format --check-formatted
mix test --include native
MIX_ENV=docs mix deps.get --check-locked
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix docs --warnings-as-errors
MIX_ENV=docs mix hex.build --unpack --output /tmp/lovyangfx-elixir-package
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish --dry-run --yes
mix hex.user whoami
```

展開した package に Elixir source、NIF source、Makefile、必要な文書とライセンスが含まれることを確認します。可能であれば、新規 Mix アプリから package を取得し、NIF のビルドと読み込みも確認します。

## Hex への公開

初回公開は、Hex にログインした開発者が手動で行います。

```sh
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish
```

公開後は Hex package と HexDocs の両方を確認します。

### 公開済みバージョンの修正

Hex の公開リポジトリは原則 immutable です。package の修正は、通常は公開後1時間以内、package の初回公開では初回公開から24時間以内に限り、同じバージョンを `--replace` で更新できます。

```sh
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish --replace
```

ドキュメントだけを更新する場合は、次を使用します。

```sh
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish docs
```

更新可能な期間を過ぎた場合は、既存バージョンを変更せず、新しい patch version を作成します。

## Git tag と GitHub Release

Hex package の公開を確認してから、最新の `main` で実行します。

```sh
sh tools/release_github.sh notes 0.1.0
sh tools/release_github.sh check 0.1.0
sh tools/release_github.sh publish 0.1.0
```

`publish` は確認後に注釈付き Git tag を push し、CHANGELOG から GitHub Release を作成します。既存の tag / Release は上書きしません。

## 公開後

- Hex package と HexDocs が対象バージョンで公開されていることを確認します。
- 別の Mix アプリから package を取得し、NIF のビルドと読み込みを確認します。
- HexDocs の source links が `vX.Y.Z` tag を参照していることを確認します。
- 実機で確認した構成と未検証の構成を README と CHANGELOG に反映します。