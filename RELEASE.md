# リリース手順

LovyanGFX Elixir と AtomLGFX では、Nerves の release PR / branch / tag の命名に合わせます。

## 命名規則

バージョンを `X.Y.Z` とした場合、次の名前をそろえます。

| 対象 | 形式 | 例 |
| --- | --- | --- |
| release branch | `rel-vX.Y.Z` | `rel-v0.1.0` |
| PR title | `vX.Y.Z release` | `v0.1.0 release` |
| release commit | `vX.Y.Z release` | `v0.1.0 release` |
| Git tag | `vX.Y.Z` | `v0.1.0` |
| GitHub Release title | `vX.Y.Z` | `v0.1.0` |
| CHANGELOG heading | `## vX.Y.Z - YYYY-MM-DD` | `## v0.1.0 - 2026-12-11` |

## Release PR の準備

1. `main` から `rel-vX.Y.Z` を作成します。
2. PR title を `vX.Y.Z release` にします。
3. `mix.exs` の `@version` と `source_ref`、`CHANGELOG.md` のリリース見出し・内容を確認します。
4. PR の CI とレビューを通してから `main` にマージします。

このリポジトリでは GitHub の merge commit が無効で squash merge が有効です。release PR も squash merge し、マージ後の `main` の commit に tag を付けます。release branch の commit に tag を付けないでください。

## 公開前の確認

Elixir / Erlang / C++ のビルド環境と GitHub CLI を用意し、release branch 上で次を実行します。

~~~sh
mix deps.get --check-locked
mix format --check-formatted
mix test --include native
MIX_ENV=docs mix deps.get --check-locked
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix docs --warnings-as-errors
MIX_ENV=docs mix hex.build --unpack --output /tmp/lovyangfx-elixir-package
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish --dry-run --yes
~~~

- 展開した Hex package に Elixir API、NIF source、Makefile、必要な文書とライセンスが含まれることを確認します。LovyanGFX 本体は初回 build 時に Makefile が取得します。
- 展開した package を別の Mix アプリから `path:` で参照し、NIF の build / load を確認します。
- 対応する実機では `mix test --include framebuffer --include target` と Quickstart の描画を確認します。
- `mix hex.user whoami` で公開先アカウントを確認します。

## 初回 Hex 公開

初回はパッケージ名を Hex に登録する必要があるため、Hex にログインした開発者が手動で公開します。

~~~sh
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish --yes
~~~

Hex package と HexDocs の公開を確認します。公開済みのバージョンは取り消せないため、公開前に package の内容とバージョンを確認してください。

## Git tag と GitHub Release

Hex 公開後、リポジトリの `main` を最新にして次を実行します。

~~~sh
sh tools/release_github.sh notes 0.1.0
sh tools/release_github.sh check 0.1.0
sh tools/release_github.sh publish 0.1.0
~~~

- `notes`: CHANGELOG から GitHub Release 用のノートを表示
- `check`: `main`、作業ツリー、Hex 公開、tag、GitHub Release の状態を検査
- `publish`: 確認後、注釈付き Git tag を push し、同じ CHANGELOG から GitHub Release を作成

`0.1.0` は初回リリースの例です。次回以降は対象バージョンに読み替えてください。GitHub CLI は `gh auth login` で認証します。既存の tag / Release は上書きしません。

## 公開後

- 別の Mix アプリで Hex 版を取得し、NIF build / load を確認します。
- HexDocs の source links が `vX.Y.Z` tag を参照することを確認します。
- 実機の対応範囲と未検証機種を README / CHANGELOG に反映します。

将来、Hex package の Workload Identity が利用可能になれば、Nerves と同様に tag push を起点とする OIDC release workflow へ移行できます。初回公開では手動 publish を使用します。
