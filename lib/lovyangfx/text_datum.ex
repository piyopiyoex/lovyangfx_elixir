# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.TextDatum do
  @moduledoc """
  文字の基準位置を正規化します。
  """

  @datums [
    :top_left,
    :top_center,
    :top_right,
    :middle_left,
    :middle_center,
    :middle_right,
    :bottom_left,
    :bottom_center,
    :bottom_right,
    :baseline_left,
    :baseline_center,
    :baseline_right
  ]

  @aliases %{
    top_centre: :top_center,
    middle_centre: :middle_center,
    bottom_centre: :bottom_center,
    baseline_centre: :baseline_center
  }

  @doc "共通の文字基準位置名を正規化します。"
  def normalize(datum) when is_atom(datum) do
    canonical = Map.get(@aliases, datum, datum)
    if canonical in @datums, do: {:ok, canonical}, else: {:error, {:invalid_text_datum, datum}}
  end

  def normalize(datum), do: {:error, {:invalid_text_datum, datum}}
end
