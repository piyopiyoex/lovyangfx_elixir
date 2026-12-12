# ファームウェアの CI 構築

## 目的

ホスト検査とは別に、固定したカスタム Raspberry Pi 3 システムで NIF をクロスコンパイルし、Quickstart の firmware を構築する。 実機への書き込み、公開、画面表示の確認は行わない。

## 実行

GitHub Actions の Firmware build を手動実行する。初回は workflow の変更を含む PR で試行する。カスタムシステムには配布済み artifact がないため、Buildroot の構築時間とディスク容量を確認するまで通常の PR の必須検査にはしない。

- runner: ubuntu-24.04
- Elixir 1.20 / OTP 29、nerves_bootstrap 1.15.0、fwup 1.17.2、例示アプリの lockfile と固定カスタムシステム。
- EIM / fwup の配布ファイルは SHA256 を照合して導入する。
- 成功時の firmware は Actions artifact として 7 日間保管する。配布用リリースではない。
- 240 分の上限を設け、重複実行は取り消す。

ローカルでは既存の構築手順に従い、`just firmware rpi3`（CI 整備後は `just build-firmware rpi3` も使用可能） を実行する。

## 確認状況

workflow を追加した時点では CI 上の firmware 構築は未確認。実行結果、依存導入、所要時間、ディスク使用量を確認してから必須化を検討する。成功しても実機の起動、描画、タッチ、OTA は別途確認する。
