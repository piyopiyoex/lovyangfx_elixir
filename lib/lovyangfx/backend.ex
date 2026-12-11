# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule LovyanGFX.Backend do
  @moduledoc false

  @callback start(keyword()) :: :ok | :already_started | {:error, term()}
  @callback render(list()) :: :ok | {:error, term()}
  @callback render(list(), boolean()) :: :ok | {:error, term()}
  @callback close() :: :ok | {:error, term()}
  @callback width() :: integer() | {:error, term()}
  @callback height() :: integer() | {:error, term()}
  @callback rotation() :: integer() | {:error, term()}
  @callback moving_icons_start(keyword()) :: :ok | :already_started | {:error, term()}
  @callback moving_icons_timings() :: term()
  @callback moving_icons_set_status(String.t()) :: :ok | {:error, term()}
  @callback moving_icons_set_touch(String.t()) :: :ok | {:error, term()}
  @callback moving_icons_stop() :: :ok | {:error, term()}

  @optional_callbacks moving_icons_stop: 0, render: 2, close: 0

  def impl do
    Application.get_env(:lovyangfx_elixir, :backend, LovyanGFX.NativeBackend)
  end
end
