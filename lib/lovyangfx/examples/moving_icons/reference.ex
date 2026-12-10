# SPDX-FileCopyrightText: 2020 lovyan03 (https://github.com/lovyan03)
# SPDX-License-Identifier: BSD-2-Clause

defmodule LovyanGFX.Examples.MovingIcons.Reference do
  @moduledoc """
  公式 MovingIcons の短冊描画を公開 Elixir API で再現するための共通ロジック。

  ハードウェアの初期化、スプライトの確保・画像転送、命令の実行は adapter に委ねる。
  描画中は画面と使用するスプライトをこのデモが専有することを前提とする。
  """

  @object_count 50
  @icons [1, 2, 3]
  @strips {4, 5}

  @doc "再現可能な初期状態を生成する。乱数列自体は上流 C++ と同一でなくてよい。"
  def objects(width, height, count \\ @object_count, seed \\ 12_345) do
    init_objects(0, count, width, height, seed, [])
  end

  defp init_objects(index, count, _w, _h, _seed, acc) when index == count,
    do: :lists.reverse(acc)

  defp init_objects(index, count, w, h, seed, acc) do
    {seed, x} = random(seed, w)
    {seed, y} = random(seed, h)
    {seed, dx} = random(seed, 4)
    {seed, dy} = random(seed, 4)
    {seed, da} = random(seed, 4)
    {seed, zoom} = random(seed, 10)
    {seed, dz} = random(seed, 10)

    sx = if rem(index, 2) == 0, do: -1, else: 1
    sy = if rem(div(index, 2), 2) == 0, do: -1, else: 1

    object = {rem(index, 3) + 1, x, y, sx * (dx + 1), sy * (dy + 1),
              0, sy * (da + 1), 100 + zoom * 10, dz + 1}

    init_objects(index + 1, count, w, h, seed, [object | acc])
  end

  defp random(seed, limit) do
    next = rem(seed * 1_664_525 + 1_013_904_223, 4_294_967_296)
    {next, rem(div(next, 256), limit)}
  end

  @doc "1 フレーム分の移動・反転・回転・拡大縮小。倍率は百分率で保持する。"
  def advance({id, x, y, dx, dy, angle, da, zoom, dz}, width, height) do
    {x, dx} = bounce(x + dx, dx, 0, width - 1)
    {y, dy} = bounce(y + dy, dy, 0, height - 1)
    {zoom, dz} = bounce(zoom + dz, dz, 50, 200)

    # 上流は角度を加算し続ける。周期的に正規化し精度の低下を避ける。
    {id, x, y, dx, dy, rem(angle + da + 360, 360), da, zoom, dz}
  end

  defp bounce(value, delta, low, _high) when value < low, do: {low, abs(delta)}
  defp bounce(value, delta, _low, high) when value > high, do: {high, -abs(delta)}
  defp bounce(value, delta, _low, _high), do: {value, delta}

  @doc "短冊1枚の共通描画命令。描画順を保持し、透過キーは黒とする。"
  def strip_commands(objects, strip, y, fps) do
    transforms =
      Enum.map(objects, fn {id, x, oy, _dx, _dy, angle, _da, zoom, _dz} ->
        scale = zoom / 100
        {:push_rotate_zoom, id, x, oy - y, angle, scale, scale, 0}
      end)

    overlay =
      if y == 0 do
        [
          {:set_font, :ascii},
          {:set_text_size, 2},
          {:set_text_datum, :top_left},
          {:set_text_color, :white},
          {:draw_string, "obj:#{length(objects)}  fps:#{fps}", 0, 0}
        ]
      else
        []
      end

    [{:target, strip}, {:fill_screen, :black}] ++
      transforms ++ overlay ++ [{:target, :screen}, {:push_sprite, strip, 0, y}]
  end

  @doc """
  デモを実行する。既定は50個・無期限。frames で有限フレーム数を指定できる。

  adapter は create.(id,w,h), delete.(id), load.(id), render.(commands,display?),
  allocation_error?.(reason), yield.() を提供する。
  """
  def run(adapter, width, height, opts \\ []) do
    frames = Keyword.get(opts, :frames, :infinity)
    count = Keyword.get(opts, :objects, @object_count)
    seed = Keyword.get(opts, :seed, 12_345)

    if is_integer(width) and width in 1..32_767 and is_integer(height) and
         height in 1..32_767 and is_integer(count) and count in 1..@object_count and
         is_integer(seed) and seed >= 0 and seed < 4_294_967_296 and
         (frames == :infinity or (is_integer(frames) and frames >= 0)) do
      if frames == 0 do
        :ok
      else
        with_icons(adapter, @icons, fn ->
          with_strips(adapter, width, height, 2, fn strip_height ->
            IO.puts("moving_icons_reference objects=#{count} strip_height=#{strip_height}")
            state = objects(width, height, count, seed)
            now = :erlang.monotonic_time(:millisecond)
            loop(adapter, width, height, strip_height, state, 0, frames, 0, 0, now)
          end)
        end)
      end
    else
      {:error, :invalid_moving_icons_options}
    end
  end

  defp with_icons(_adapter, [], fun), do: fun.()

  defp with_icons(adapter, [id | rest], fun) do
    with_sprite(adapter, id, 32, 32, fn ->
      with :ok <- adapter.load.(id) do
        with_icons(adapter, rest, fun)
      end
    end)
  end

  defp with_sprite(adapter, id, width, height, fun) do
    case adapter.create.(id, width, height) do
      :ok ->
        try do
          fun.()
        after
          case adapter.delete.(id) do
            :ok -> :ok
            error -> IO.puts("moving_icons_reference cleanup #{id}: #{inspect(error)}")
          end
        end

      {:error, reason} = error ->
        if adapter.allocation_error?.(reason),
          do: {:error, {:sprite_allocation_failed, id, reason}},
          else: error
    end
  end

  # 2枚とも確保できなければ確保済みの1枚を解放し、より小さい短冊で再試行する。
  defp with_strips(adapter, width, height, divisor, fun) do
    band = div(height + divisor - 1, divisor)
    {a, b} = @strips

    result =
      with_sprite(adapter, a, width, band, fn ->
        with_sprite(adapter, b, width, band, fn -> fun.(band) end)
      end)

    case result do
      {:error, {:sprite_allocation_failed, id, _reason}} when id in [4, 5] and band > 1 ->
        # 同じ高さになる divisor はスキップする。
        next = max(divisor + 1, div(height - 1, band - 1) + 1)
        with_strips(adapter, width, height, next, fun)

      other ->
        other
    end
  end

  defp loop(_adapter, _w, _h, _band, _objects, _flip, 0, _fps, _n, _since), do: :ok

  defp loop(adapter, w, h, band, objects, flip, frames, fps, n, since) do
    updated = Enum.map(objects, &advance(&1, w, h))

    with {:ok, next_flip} <- render_bands(adapter, updated, h, band, 0, flip, fps) do
      now = :erlang.monotonic_time(:millisecond)
      elapsed = now - since

      {fps, n, since} =
        if elapsed >= 1_000 do
          measured = div((n + 1) * 1_000, elapsed)
          IO.puts("moving_icons_reference fps=#{measured} strip_height=#{band}")
          {measured, 0, now}
        else
          {fps, n + 1, since}
        end

      adapter.yield.()
      remaining = if frames == :infinity, do: :infinity, else: frames - 1
      loop(adapter, w, h, band, updated, next_flip, remaining, fps, n, since)
    end
  end

  defp render_bands(_adapter, _objects, height, _band, y, flip, _fps) when y >= height,
    do: {:ok, flip}

  defp render_bands(adapter, objects, height, band, y, flip, fps) do
    next_flip = 1 - flip
    strip = elem(@strips, next_flip)
    final? = y + band >= height

    with :ok <- adapter.render.(strip_commands(objects, strip, y, fps), final?) do
      render_bands(adapter, objects, height, band, y + band, next_flip, fps)
    end
  end
end
