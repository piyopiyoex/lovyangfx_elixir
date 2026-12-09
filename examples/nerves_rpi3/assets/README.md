# Quickstart の実機スクリーンショット

README 用には現行 Quickstart の実機 framebuffer から取得した PNG を使う。イメージ図、旧サンプルの画像、ホストの 320 × 241 の native 回帰テスト画像で代用しない。パネルの実物やタッチ操作を記録したい場合は、別途写真を撮影する。

## 1. 実機の形式を確認する

以下は Pi 3 で確認した 800 × 480、32-bit、B/G/R/A のメモリ順、stride 3200 bytes、表示 offset 0 の構成を前提とする。他の形式では変換方法を変更する。

SSH の IEx で確認する。

```elixir
for name <- ["bits_per_pixel", "stride", "virtual_size", "pan"], into: %{} do
  {name, File.read("/sys/class/graphics/fb0/" <> name)}
end

{LovyanGFX.width(), LovyanGFX.height(), LovyanGFX.rotation()}
```

`bits_per_pixel` が 32、`stride` が 3200、`virtual_size` が 800 × 480 以上（幅は 800）、`pan` が `0,0`、表示サイズが 800 × 480 であることを確認する。読み取れない項目がある場合は framebuffer の設定を別途確認する。32-bit であることだけでは BGRA の保証にならない。色順は [色化けの検証記録](../../../docs/worklog/20261210-movingicons-framebuffer.md) と実際のパレットを照合する。

## 2. 二つの画面を取得する

同じ IEx セッションに以下の関数を貼り付ける。既存の `SampleApp.stop()` で描画を止めてから読み取るため、アニメーションの途中で band が混ざることを避けられる。アプリや firmware の変更は不要。

```elixir
capture = fn path ->
  :ok = SampleApp.stop()
  File.open!("/dev/fb0", [:read, :binary, :raw], fn fd ->
    {:ok, pixels} = :file.read(fd, 800 * 480 * 4)
    1_536_000 = byte_size(pixels)
    File.write!(path, pixels)
  end)
end
```

```elixir
:ok = SampleApp.basic_ops()
Process.sleep(1_000)
capture.("/tmp/basic_ops.bgra")

:ok = SampleApp.moving_icons()
Process.sleep(2_000)
capture.("/tmp/moving_icons.bgra")

:ok = SampleApp.basic_ops()
```

## 3. PC で PNG に変換する

PC の `examples/nerves_rpi3/` で実行する。`nerves-xxxx.local` は対象機器のホスト名に置き換える。NervesSSH の SFTP を利用する（OpenSSH 9 以降の `scp` は標準で SFTP を使う。旧 SCP protocol の `-O` は使わない）。ImageMagick を PC に用意する。

```sh
scp nerves-xxxx.local:/tmp/basic_ops.bgra /tmp/basic_ops.bgra
scp nerves-xxxx.local:/tmp/moving_icons.bgra /tmp/moving_icons.bgra

magick -size 800x480 -depth 8 BGRA:/tmp/basic_ops.bgra -alpha off assets/basic_ops.png
magick -size 800x480 -depth 8 BGRA:/tmp/moving_icons.bgra -alpha off assets/moving_icons.png

magick identify assets/basic_ops.png assets/moving_icons.png
```

SFTP クライアントを使う場合は `sftp nerves-xxxx.local` で接続し、`get /tmp/basic_ops.bgra /tmp/basic_ops.bgra`、`get /tmp/moving_icons.bgra /tmp/moving_icons.bgra` を実行する。

両 PNG を開き、以下を確認する。

- 800 × 480 の原寸で、上下左右の向きと文字が正しい。
- BasicOps は直接描画と sprite の色パレットが一致し、ボタンも表示される。
- MovingIcons は黒背景で青・黄・赤のアイコンが表示される。
- 端末文字や個人情報など、意図しない表示が混ざっていない。

PNG のみ Git に追加する。raw データは一時ファイルとして扱い、コミットしない。

## 4. README に掲載する

[Quickstart README](../README.md#デモ) に `basic_ops.png` と `moving_icons.png` を掲載している。再取得時は同じファイル名で更新し、README の相対リンクを維持する。

2026-12-10 に Raspberry Pi 3 の実機から取得した両画像を目視確認し、初回掲載用として採用した。取得時の firmware とファイルサイズは [作業記録](../../../docs/worklog/20261210-quickstart-touch-navigation.md#実機スクリーンショットの取得) を参照する。

親ライブラリの README は Quickstart へのリンクを維持し、同じ PNG を重複して配置しない。再取得時も firmware UUID、取得元の target、画素形式を作業記録に追記する。
