# リリース手順

`mix.exs` のバージョンと [変更履歴](CHANGELOG.md) を更新します。
ExDoc のソースリンクは、このバージョンに対応する `v` 付き Git タグを参照します。

```sh
mix deps.get --check-locked
mix format --check-formatted
mix test --include native
MIX_ENV=docs mix deps.get --check-locked
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix docs --warnings-as-errors
MIX_ENV=docs mix hex.build --unpack --output /tmp/lovyangfx-elixir-package
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish --dry-run --yes
```

展開したパッケージを別の Mix アプリから `path:` で参照し、NIF をビルドして読み込めることを確認します。
パッケージには NIF のソースと Makefile が含まれます。LovyanGFX 本体は初回ビルド時に取得します。
対応する実機では `mix test --include framebuffer --include target` で描画を確認します。

リリース対象のコミットを `main` に反映し、CI の結果と Hex のアカウントを確認して公開します。

```sh
mix hex.user whoami
MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.publish
```

Hex と HexDocs の公開を確認したら、リリース対象のコミットに対応するタグを作成して GitHub に push します。
公開後は別の Mix アプリから Hex 版を取得し、NIF のビルドと読み込みを確認します。
