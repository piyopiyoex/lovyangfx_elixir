# SPDX-FileCopyrightText: 2020 lovyan03 (https://github.com/lovyan03)
# SPDX-License-Identifier: BSD-2-Clause

defmodule LovyanGFX.Examples.MovingIcons.ReferenceAssets do
  @moduledoc false

  # ネイティブ版と同じ素材をコンパイル時に RGB565 little-endian に変換する。
  @source Path.expand("../../../../c_src/icons.cpp", __DIR__)
  @external_resource @source
  @icons (
    source = File.read!(@source)

    for {id, name} <- [{1, "info"}, {2, "alert"}, {3, "closeX"}], into: %{} do
      pattern = Regex.compile!("constexpr unsigned short " <> name <> "\\[1024\\]\\s*=\\s*\\{(.*?)\\};", "s")
      [_, body] = Regex.run(pattern, source)
      words = Regex.scan(~r/0x([0-9A-Fa-f]{4})/, body, capture: :all_but_first)
      1024 = length(words)
      pixels = for [word] <- words, into: <<>>, do: <<String.to_integer(word, 16)::little-16>>
      {id, pixels}
    end
  )

  def icon(id), do: Map.fetch!(@icons, id)
end
