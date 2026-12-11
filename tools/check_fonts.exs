# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

# Host-only, dependency-free U8g2 font coverage checker.
defmodule LGFXFontCheck do
  @header_size 23
  @baseline "docs/font-coverage.txt"
  @atom_font "native/src/device/fonts/generated/ui_font_ja_16_min.cpp"
  @nerves_vendor "c_src/vendor/lovyangfx"
  @ipa_font "src/lgfx/Fonts/IPA/lgfx_font_japan.c"
  @escapes %{
    ?a => 7,
    ?b => 8,
    ?f => 12,
    ?n => 10,
    ?r => 13,
    ?t => 9,
    ?v => 11,
    92 => 92,
    34 => 34,
    39 => 39,
    ?? => 63
  }

  def main(args) do
    {opts, rest, invalid} =
      OptionParser.parse(args, strict: [nerves_root: :string, self_test: :boolean])

    unless rest == [] and invalid == [],
      do: fail!("usage: elixir tools/check_fonts.exs [--nerves-root PATH | --self-test]")

    self_test!()

    unless opts[:self_test] do
      root = Path.expand("..", __DIR__)
      required = baseline!(root)
      points = check!(root, required)

      if other = opts[:nerves_root] do
        unless File.regular?(Path.join(root, @atom_font)),
          do: fail!("--nerves-root is used from AtomLGFX")

        other = Path.expand(other)
        unless baseline!(other) == required, do: fail!("baseline differs between repositories")
        nerves = check!(other, required, :nerves)

        IO.puts(
          "Intersection: #{MapSet.size(MapSet.intersection(points, nerves))} glyphs; Atom-only: #{MapSet.size(MapSet.difference(points, nerves))}"
        )
      end

      IO.puts("Required glyphs: #{MapSet.size(required)}; PASS")
    end
  rescue
    error ->
      IO.puts(:stderr, "Font check failed: #{Exception.message(error)}")
      System.halt(1)
  end

  defp check!(root, required, platform \\ :auto) do
    if platform == :auto and File.regular?(Path.join(root, @atom_font)) do
      check_font!(Path.join(root, @atom_font), "ui_font_ja_16_min_data", "AtomLGFX", required)
    else
      vendor = Path.join(root, @nerves_vendor)
      makefile = File.read!(Path.join(root, "Makefile"))
      [_, expected] = Regex.run(~r/^LGFX_VERSION[ \t]*=[ \t]*(\S+)[ \t]*$/m, makefile)
      properties = Path.join(vendor, "library.properties")

      unless File.regular?(properties),
        do: fail!("Nerves vendor missing; run make check-lgfx-version in #{root}")

      unless "version=#{expected}" in String.split(File.read!(properties), ~r/\r?\n/),
        do: fail!("Nerves vendor version differs from Makefile (#{expected})")

      check_font!(
        Path.join(vendor, @ipa_font),
        "lgfx_font_japan_gothic_16",
        "Nerves LovyanGFX #{expected}",
        required
      )
    end
  end

  defp check_font!(path, symbol, name, required) do
    data = load_array!(File.read!(path), symbol)
    points = glyphs!(data)
    hash = Base.encode16(:crypto.hash(:sha256, data), case: :lower)
    IO.puts("#{name}: #{MapSet.size(points)} glyphs, #{byte_size(data)} bytes; SHA256=#{hash}")
    require_glyphs!(points, required)
    points
  end

  defp require_glyphs!(points, required) do
    missing = MapSet.difference(required, points) |> Enum.sort()

    unless missing == [],
      do: fail!("missing required glyphs: #{Enum.map_join(missing, ", ", &format_codepoint/1)}")
  end

  defp format_codepoint(n), do: "U+" <> (Integer.to_string(n, 16) |> String.pad_leading(4, "0"))

  defp baseline!(root) do
    points =
      File.read!(Path.join(root, @baseline))
      |> String.split(~r/\r?\n/)
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == "" or String.starts_with?(&1, "#")))
      |> Enum.flat_map(&parse_range!/1)

    required = MapSet.new(points)

    unless length(points) == MapSet.size(required) and length(points) >= 464,
      do: fail!("baseline is incomplete or has duplicate entries")

    required
  end

  defp parse_range!(line) do
    case String.split(line, "..") do
      [one] ->
        [parse_point!(one)]

      [first, last] ->
        first = parse_point!(first)
        last = parse_point!(last)

        unless first <= last and not (first <= 0xDFFF and last >= 0xD800),
          do: fail!("invalid range #{line}")

        Enum.to_list(first..last)

      _ ->
        fail!("invalid baseline entry #{line}")
    end
  end

  defp parse_point!("U+" <> hex) when byte_size(hex) == 4 do
    case Integer.parse(hex, 16) do
      {n, ""} when n in 1..0xFFFF and n not in 0xD800..0xDFFF -> n
      _ -> fail!("invalid code point U+#{hex}")
    end
  end

  defp parse_point!(other), do: fail!("invalid code point #{other}")

  # The subset uses a C byte array; upstream IPA uses adjacent C string literals.
  def load_array!(source, symbol) do
    pattern = Regex.compile!("\\b" <> Regex.escape(symbol) <> "\\s*\\[\\s*(\\d+)\\s*\\]\\s*=\\s*")

    case Regex.run(pattern, source, return: :index) do
      [{offset, length}, {size_pos, size_len}] ->
        size = binary_part(source, size_pos, size_len) |> String.to_integer()
        tail = binary_part(source, offset + length, byte_size(source) - offset - length)
        data = initializer!(tail, size)

        unless byte_size(data) == size,
          do: fail!("#{symbol}: declared #{size}, decoded #{byte_size(data)} bytes")

        data

      _ ->
        fail!("font array #{symbol} not found")
    end
  end

  defp initializer!("{" <> tail, _size) do
    [body, _] = :binary.split(tail, "}")
    body = Regex.replace(~r/\/\*.*?\*\/|\/\/[^\n]*/s, body, "")

    body
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.map(fn token ->
      case token do
        "0x" <> hex -> parse_byte!(hex, 16)
        "0X" <> hex -> parse_byte!(hex, 16)
        "0" <> octal when octal != "" -> parse_byte!(octal, 8)
        decimal -> parse_byte!(decimal, 10)
      end
    end)
    |> :erlang.list_to_binary()
  end

  defp initializer!(tail, size) do
    data = c_strings!(String.trim_leading(tail), []) |> IO.iodata_to_binary()
    if byte_size(data) == size - 1, do: data <> <<0>>, else: data
  end

  defp c_strings!(";" <> _rest, acc) when acc != [], do: Enum.reverse(acc)

  defp c_strings!(source, acc) do
    case Regex.run(~r/\A"((?:\\.|[^"\\])*)"/s, source, return: :index) do
      [{0, length}, {pos, len}] ->
        literal = binary_part(source, pos, len)
        rest = binary_part(source, length, byte_size(source) - length) |> String.trim_leading()
        c_strings!(rest, [decode_literal!(literal, []) | acc])

      _ ->
        fail!("unsupported C string initializer")
    end
  end

  defp decode_literal!(<<>>, acc), do: Enum.reverse(acc)

  defp decode_literal!(<<92, ?x, rest::binary>>, acc) do
    decode_digits!(rest, acc, ~r/\A[0-9a-fA-F]+/, 16)
  end

  defp decode_literal!(<<92, c, _::binary>> = source, acc) when c in ?0..?7 do
    <<92, rest::binary>> = source
    decode_digits!(rest, acc, ~r/\A[0-7]{1,3}/, 8)
  end

  defp decode_literal!(<<92, c, rest::binary>>, acc) do
    decode_literal!(rest, [Map.fetch!(@escapes, c) | acc])
  end

  defp decode_literal!(<<92>>, _acc), do: fail!("truncated C escape")
  defp decode_literal!(<<c, rest::binary>>, acc), do: decode_literal!(rest, [c | acc])

  defp decode_digits!(rest, acc, regex, base) do
    case Regex.run(regex, rest) do
      [digits] ->
        size = byte_size(digits)
        <<_::binary-size(^size), tail::binary>> = rest
        decode_literal!(tail, [parse_byte!(digits, base) | acc])

      _ ->
        fail!("invalid C numeric escape")
    end
  end

  defp parse_byte!(token, base) do
    case Integer.parse(token, base) do
      {n, ""} when n in 0..255 -> n
      _ -> fail!("invalid font byte #{inspect(token)}")
    end
  end

  # Mirror LovyanGFX U8g2font::getGlyph (lgfx/v1/lgfx_fonts.cpp).
  # Latin offsets and the Unicode LUT are relative to the 23-byte header.
  def glyphs!(data) do
    unicode_start = @header_size + u16!(data, 21)

    latin =
      Enum.reduce(1..255, MapSet.new(), fn code, acc ->
        offset =
          cond do
            code >= 97 -> u16!(data, 19)
            code >= 65 -> u16!(data, 17)
            true -> 0
          end

        if latin_glyph?(data, @header_size + offset, unicode_start, code),
          do: MapSet.put(acc, code),
          else: acc
      end)

    blocks = unicode_blocks!(data, unicode_start, unicode_start, 255, [])

    Enum.reduce(blocks, latin, fn {lower, upper, pos}, acc ->
      unicode_glyphs!(data, pos, lower, upper, acc)
    end)
  end

  defp latin_glyph?(data, pos, limit, code) do
    unless pos < limit, do: fail!("invalid Latin offset")
    len = :binary.at(data, pos + 1)

    cond do
      len == 0 -> false
      len < 3 or pos + len > limit -> fail!("invalid Latin glyph length")
      :binary.at(data, pos) == code -> true
      true -> latin_glyph?(data, pos + len, limit, code)
    end
  end

  defp unicode_blocks!(data, lut, pos, previous, acc) do
    next = pos + u16!(data, lut)
    upper = u16!(data, lut + 2)

    unless previous < upper and next >= lut + 4 and next < byte_size(data),
      do: fail!("invalid Unicode lookup entry")

    acc = [{previous, upper, next} | acc]

    if upper == 65535,
      do: Enum.reverse(acc),
      else: unicode_blocks!(data, lut + 4, next, upper, acc)
  end

  defp unicode_glyphs!(data, pos, lower, upper, acc) do
    code = u16!(data, pos)

    if code == 0 or code > upper do
      acc
    else
      len = :binary.at(data, pos + 2)

      unless code > lower and len >= 4 and pos + len <= byte_size(data),
        do: fail!("invalid Unicode glyph record")

      unicode_glyphs!(data, pos + len, code, upper, MapSet.put(acc, code))
    end
  end

  defp u16!(data, pos) do
    <<value::big-16>> = binary_part(data, pos, 2)
    value
  end

  defp self_test! do
    <<65, 66, 0>> = load_array!("data[3] = {0x41, 66, 0};", "data")
    <<65, 65, 66, 10, 0>> = load_array!(~S(data[5] = "A\101\x42" "\n";), "data")
    # A synthetic Latin record, Unicode lookup table and one Japanese record.
    data =
      <<0::size(21 * 8), 5::big-16, 65, 3, 0, 0, 0, 4::big-16, 65535::big-16, 0x3042::big-16, 4,
        0, 0::big-16>>

    points = glyphs!(data)
    unless points == MapSet.new([65, 0x3042]), do: fail!("glyph parser self-test failed")
    require_glyphs!(points, MapSet.new([65]))

    try do
      require_glyphs!(points, MapSet.new([66]))
      fail!("missing-glyph self-test failed")
    rescue
      error in RuntimeError ->
        unless Exception.message(error) == "missing required glyphs: U+0042",
          do: reraise(error, __STACKTRACE__)
    end

    IO.puts("Font parser self-test: PASS")
  end

  defp fail!(message), do: raise(message)
end

LGFXFontCheck.main(System.argv())
