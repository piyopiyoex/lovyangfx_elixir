# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.FramebufferSmokeTest do
  use ExUnit.Case, async: false

  @moduletag :framebuffer

  test "starts against a framebuffer device" do
    assert File.exists?("/dev/fb0")

    assert LovyanGFX.init(width: 800, height: 480, framebuffer: "/dev/fb0") in [
             :ok,
             {:error, :already_initialized}
           ]
  end
end
