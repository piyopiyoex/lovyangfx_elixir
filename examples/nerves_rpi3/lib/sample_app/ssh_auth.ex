# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.SSHAuth do
  @moduledoc false

  # 学習用の共有パスワード。ユーザー名は照合しない。
  # state は OTP SSH が接続ごとに保持する失敗回数。
  def check_password(_user, ~c"nerves", _peer, _state), do: true

  def check_password(_user, _password, _peer, :undefined), do: {false, 1}

  def check_password(_user, _password, _peer, failures) when failures >= 2,
    do: :disconnect

  def check_password(_user, _password, _peer, failures), do: {false, failures + 1}

  # ユーザー名ではなくデモ用パスワードを案内する。入力は表示しない。
  def show_prompt(_peer, _user, _service) do
    {~c"LovyanGFX Quickstart", ~c"Demo password: nerves", ~c"Password: ", false}
  end
end
