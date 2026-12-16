# Nerves System v2.2.5-dsi-media.0 の下流 firmware 検証

- 日付: 2026-12-16
- 対象: `examples/nerves_rpi3`、Raspberry Pi 3 (`nerves-mn30`)
- 状態: firmware 構築・OTA・起動・framebuffer 色確認済み。利用者が実機表示も正常と確認

## 変更

- RPi3 / RPi4 の system dependency を `v2.2.5-dsi-media.0` タグに更新した。
- `mix.lock` は両タグの commit と `nerves_system_br` 1.35.5 を固定している。
- README の依存関係説明を更新した。

| System | Tag commit |
|---|---|
| `nerves_system_rpi3_dsi_media` | `995d7673151fce06103076d7a1315cc65b228927` |
| `nerves_system_rpi4_dsi_media` | `ac7f23b0a5e188143a2d3d93b4fef61a7a3ac215` |

Nerves framework は 1.15.2 のまま。system release の 2.2.5 と Nerves framework の版は別である。

## 検証

- `MIX_TARGET=rpi3 MIX_ENV=dev mix deps.get`: 成功。公開済み portable artifact を取得した。
- `MIX_TARGET=rpi4 MIX_ENV=dev mix deps.get`: 成功。依存解決と artifact 取得を確認した。Pi 4 実機は未検証。
- `MIX_TARGET=rpi3 MIX_ENV=dev mix firmware`: 成功。firmware UUID は `45b9254d-4791-5b2d-9baa-17a3f3c68ce8` (`despair-pig`)。
- firmware metadata: product `sample_app`、version `0.1.0`、platform `rpi3`、architecture `arm`。
- `nerves-mn30.local` へ `upload.sh` で OTA: 成功。起動後 `Nerves.Runtime.firmware_validation_status()` は `:validated`、active / next slot は A。
- 起動後の Elixir / OTP: 1.20.0 / 29。
- `SampleApp.moving_icons()`: IEx から起動成功。
- `/sys/class/graphics/fb0`: 800 × 480、16 bpp、stride 1600 bytes、pan `0,0`。
- MovingIcons 表示中に `/dev/fb0` から 768,000 bytes を取得し、RGB565 の 800 × 480 PNG に変換して確認した。黒背景と青・黄・赤のアイコンが明瞭に見え、白っぽい色異常は再現しなかった。

## ローカル `nerves_systems` build からの確認

別途、`nerves-env.sh` を source した環境で `mix nerves.info` を実行し、ローカル `NERVES_SYSTEM` と `BuildRunner.Local` が選択されることを確認した。この環境で再度 `mix firmware` を実行し、UUID `e705093b-70ea-503b-45d6-e25b2097b036` (`undo-add`) を生成した。

この firmware を同じ Pi 3 に OTA し、slot B で boot した。`SampleApp.moving_icons()` が動作し、利用者は実機表示を正常と確認した。`Nerves.Runtime.validate_firmware()` は `:ok` を返し、status は `:validated`、active / next slot は B となった。

NIF の host Mix 実行時に `wrong ELF class: ELFCLASS32` の on-load warning が出たが、firmware 構築は成功し、対象デバイスは新しい firmware で起動して validated となった。

## 未確認

- OTA 後のタッチ操作の再確認。
- Pi 4 の実機検証。

OTA は起動・firmware validation を確認したが、画面表示の成功を保証するものではない。
