defmodule LovyanGFX.Examples.MovingIcons.ReferenceTest do
  use ExUnit.Case, async: true

  alias LovyanGFX.Examples.MovingIcons.Reference, as: Reference

  test "50 objects, three icon types and reproducible initial state" do
    objects = Reference.objects(480, 320)
    assert length(objects) == 50
    assert objects == Reference.objects(480, 320)
    assert Enum.uniq(Enum.map(objects, &elem(&1, 0))) == [1, 2, 3]
  end

  test "movement reflects at viewport and zoom boundaries" do
    assert Reference.advance({1, 0, 9, -2, 4, 359, 2, 199, 5}, 10, 10) ==
             {1, 0, 9, 2, -4, 1, 2, 200, -5}

    assert Reference.advance({2, 4, 4, 1, 1, 0, -1, 51, -4}, 10, 10) ==
             {2, 5, 5, 1, 1, 359, -1, 50, 4}
  end

  test "strip composes all icons in order and transfers to screen" do
    objects = [{1, 4, 8, 1, 1, 0, 1, 100, 1}, {2, 5, 9, 1, 1, 90, 1, 50, 1}]

    assert Reference.strip_commands(objects, 4, 6, 30) == [
             {:target, 4},
             {:fill_screen, :black},
             {:push_rotate_zoom, 1, 4, 2, 0, 1.0, 1.0, 0},
             {:push_rotate_zoom, 2, 5, 3, 90, 0.5, 0.5, 0},
             {:target, :screen},
             {:push_sprite, 4, 0, 6}
           ]

    assert {:draw_string, "obj:2  fps:30", 0, 0} in
             Reference.strip_commands(objects, 5, 0, 30)
  end

  test "two frames alternate strips, present only final strip and release sprites" do
    parent = self()
    adapter = adapter(parent)
    assert :ok = Reference.run(adapter, 10, 5, frames: 2, objects: 1)
    assert_received {:create, 1, 32, 32}
    assert_received {:create, 4, 10, 3}
    assert_received {:create, 5, 10, 3}
    assert_received {:render, [{:target, 5} | _], false}
    assert_received {:render, [{:target, 4} | _], true}
    assert_received {:render, [{:target, 5} | _], false}
    assert_received {:render, [{:target, 4} | _], true}
    for id <- 1..5, do: assert_received({:delete, id})
  end

  test "failed second strip is retried smaller without leaking first strip" do
    parent = self()

    adapter =
      Map.put(adapter(parent), :create, fn id, w, h ->
        send(parent, {:create, id, w, h})
        if id == 5 and h > 2, do: {:error, :oom}, else: :ok
      end)

    assert :ok = Reference.run(adapter, 10, 5, frames: 1, objects: 1)
    assert_received {:create, 5, 10, 3}
    assert_received {:delete, 4}
    assert_received {:create, 5, 10, 2}
    assert_received {:render, _, true}
    assert_received {:delete, 5}
  end

  test "draw failure stops subsequent bands and releases all owned sprites" do
    parent = self()
    adapter = Map.put(adapter(parent), :render, fn _, _ -> {:error, :draw_failed} end)
    assert {:error, :draw_failed} = Reference.run(adapter, 10, 5, frames: 1)
    for id <- 1..5, do: assert_received({:delete, id})
    refute_received {:render, _, true}
  end

  defp adapter(parent) do
    %{
      create: fn id, w, h -> send(parent, {:create, id, w, h}); :ok end,
      delete: fn id -> send(parent, {:delete, id}); :ok end,
      load: fn id -> send(parent, {:load, id}); :ok end,
      render: fn commands, present -> send(parent, {:render, commands, present}); :ok end,
      allocation_error?: &(&1 == :oom),
      yield: fn -> :ok end
    }
  end
end
