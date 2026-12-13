# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.SSHAuthTest do
  use ExUnit.Case, async: true

  alias SampleApp.SSHAuth

  @peer {{127, 0, 0, 1}, 12345}

  test "共有パスワードで任意のユーザー名を認証する" do
    for user <- [~c"nerves", ~c"alice", ~c"bob"] do
      assert SSHAuth.check_password(user, ~c"nerves", @peer, :undefined) == true
    end
  end

  test "誤ったパスワードや空のパスワードを拒否する" do
    for password <- [~c"wrong", ~c"", ~c"Nerves", ~c"nerves "] do
      assert SSHAuth.check_password(~c"nerves", password, @peer, :undefined) == {false, 1}
    end
  end

  test "同一接続の3回目の認証失敗で切断する" do
    assert {false, 1} = SSHAuth.check_password(~c"alice", ~c"wrong", @peer, :undefined)
    assert {false, 2} = SSHAuth.check_password(~c"alice", ~c"wrong", @peer, 1)
    assert :disconnect = SSHAuth.check_password(~c"alice", ~c"wrong", @peer, 2)
  end

  test "ユーザー名に依存しないパスワード案内を表示し、入力を隠す" do
    for user <- [~c"nerves", ~c"alice"] do
      assert SSHAuth.show_prompt(@peer, user, ~c"ssh-connection") ==
               {~c"LovyanGFX Quickstart", ~c"Demo password: nerves", ~c"Password: ", false}
    end
  end

  test "失敗後も正しいパスワードで認証できる" do
    assert SSHAuth.check_password(~c"bob", ~c"nerves", @peer, 2) == true
  end
end
