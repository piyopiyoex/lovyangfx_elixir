# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

# 開発時の補助コマンド。従来の Mix / Make / Nerves による手順も利用できます。
set shell := ["sh", "-eu", "-c"]
set positional-arguments

example := "examples/nerves_rpi3"

# 利用可能なコマンドの一覧を表示する。
@default:
    just --list

# lockfile に従って依存関係を取得する（Quickstart には Nerves bootstrap が必要）。
@setup:
    just setup-library
    just setup-docs
    just setup-examples

@setup-library:
    MIX_TARGET=host MIX_ENV=test mix deps.get --check-locked

@setup-docs:
    MIX_TARGET=host MIX_ENV=docs mix deps.get --check-locked

@setup-examples:
    mix archive.install hex nerves_bootstrap "~> 1.11" --force
    cd {{ example }} && MIX_TARGET=host MIX_ENV=test LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix deps.get --check-locked

# ライブラリと Quickstart のコードを整形する。
@format:
    MIX_TARGET=host MIX_ENV=test mix format
    cd {{ example }} && MIX_TARGET=host MIX_ENV=test mix format

# ライブラリのテストを実行する（native framebuffer の回帰テストを含む）。
@test:
    MIX_TARGET=host MIX_ENV=test LOVYANGFX_ELIXIR_SKIP_NATIVE=0 mix test --include native

# ライブラリの整形・コンパイル・テストを確認する（実機不要）。
@check-library: check-format check-test

@check-format:
    MIX_TARGET=host MIX_ENV=test mix format --check-formatted

@check-test:
    MIX_TARGET=host MIX_ENV=test LOVYANGFX_ELIXIR_SKIP_NATIVE=0 mix compile --warnings-as-errors
    MIX_TARGET=host MIX_ENV=test LOVYANGFX_ELIXIR_SKIP_NATIVE=0 mix test --include native

# native framebuffer テストはライブラリのテストに含める。
@check-native: check-test

# 代表バージョンで一度だけ実行する静的検査。
@check-quality: check-format check-fonts
    sh -n tools/release_github.sh

# NullBackend を使って Quickstart を検証する（NIF のビルド不要）。
@check-examples:
    cd {{ example }} && MIX_TARGET=host MIX_ENV=test mix format --check-formatted
    cd {{ example }} && MIX_TARGET=host MIX_ENV=test LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix compile --warnings-as-errors
    cd {{ example }} && MIX_TARGET=host MIX_ENV=test LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix test

@check-quickstart: check-examples

# CI と同じ設定で HexDocs を生成する（NIF のビルド不要）。
@docs:
    MIX_TARGET=host MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix docs --warnings-as-errors

# vendor の日本語フォントが共通の最小保証文字集合を満たすか確認する。
@check-fonts:
    make check-lgfx-version
    elixir tools/check_fonts.exs

@check-license:
    reuse lint --plain

# 一時ディレクトリで Hex パッケージ構築を検証する。
@check-package:
    dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT; MIX_TARGET=host MIX_ENV=docs LOVYANGFX_ELIXIR_SKIP_NATIVE=1 mix hex.build --unpack --output "$dir/package"

# setup 後に一括品質チェックを行う（ステージ済み・未ステージの差分も検査）。
@check: check-quality check-test check-examples docs check-package check-license
    git diff --check
    git diff --cached --check

# 共通のファームウェア構築コマンド（書き込みなし）。
@build-firmware target="rpi3":
    just firmware "$1"

# Pi 3 / Pi 4 向けの Quickstart firmware を構築する（実機への書き込みなし）。
@firmware target="rpi3":
    case "$1" in rpi3|rpi4) ;; *) echo "target には rpi3 または rpi4 を指定してください。" >&2; exit 1 ;; esac
    cd {{ example }} && MIX_TARGET="$1" MIX_ENV=dev LOVYANGFX_ELIXIR_SKIP_NATIVE=0 mix deps.get --check-locked
    cd {{ example }} && MIX_TARGET="$1" MIX_ENV=dev LOVYANGFX_ELIXIR_SKIP_NATIVE=0 mix firmware

# 構築済みの Quickstart firmware を指定した機器に OTA で書き込む。
@upload target host:
    case "$1" in rpi3|rpi4) ;; *) echo "target には rpi3 または rpi4 を指定してください。" >&2; exit 1 ;; esac
    case "$2" in ""|-*) echo "対象機器のホスト名または IP アドレスを指定してください。" >&2; exit 1 ;; esac
    cd {{ example }} && MIX_TARGET="$1" MIX_ENV=dev mix firmware.gen.script
    case "$2" in *@*) destination="$2" ;; *) destination="nerves@$2" ;; esac; cd {{ example }} && MIX_TARGET="$1" MIX_ENV=dev ./upload.sh "$destination"

# Quickstart の IEx に接続する（既定のユーザー名は nerves）。
@ssh host:
    case "$1" in ""|-*) echo "対象機器のホスト名または IP アドレスを指定してください。" >&2; exit 1 ;; esac
    case "$1" in *@*) destination="$1" ;; *) destination="nerves@$1" ;; esac; ssh "$destination"
