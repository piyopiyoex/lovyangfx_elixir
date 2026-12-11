# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.SpriteTarget do
  @moduledoc false

  # The canonical key is tagged, not a conversion of the integer into a name.
  def key(:screen), do: :screen
  def key("screen"), do: :screen
  def key(id) when is_integer(id) and id in 1..254, do: {:id, id}
  def key(name) when is_atom(name), do: {:name, Atom.to_string(name)}
  def key(name) when is_binary(name) and byte_size(name) > 0, do: {:name, name}
  def key(_), do: :invalid

  def validate(commands), do: validate(commands, :screen)

  defp validate([], _target), do: :ok

  defp validate([{:target, id} | rest], _target) do
    case key(id) do
      :invalid -> {:error, {:invalid_target, id}}
      target -> validate(rest, target)
    end
  end

  defp validate([command | rest], target)
       when is_tuple(command) and tuple_size(command) >= 2 and
              elem(command, 0) in [:push_sprite, :push_sprite_with_key_color, :push_rotate_zoom] do
    id = elem(command, 1)

    if key(id) in [:screen, :invalid, target],
      do: {:error, {:invalid_sprite_transfer, id}},
      else: validate(rest, target)
  end

  defp validate([{:delete_sprite, id} | rest], target) do
    cond do
      key(id) in [:screen, :invalid] -> {:error, {:invalid_target, id}}
      key(id) == target -> {:error, {:sprite_in_use, id}}
      true -> validate(rest, target)
    end
  end

  defp validate([{:create_sprite, id, _, _} | rest], target),
    do: validate_create(id, rest, target)

  defp validate([{:create_sprite, id, _, _, _} | rest], target),
    do: validate_create(id, rest, target)

  defp validate([_ | rest], target), do: validate(rest, target)
  defp validate(other, _target), do: {:error, {:invalid_commands, other}}

  defp validate_create(id, rest, target) do
    if key(id) in [:screen, :invalid],
      do: {:error, {:invalid_target, id}},
      else: validate(rest, target)
  end
end
