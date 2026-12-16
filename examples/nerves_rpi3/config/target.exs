# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

import Config

config :nerves, :firmware,
  rootfs_overlay: "rootfs_overlay",
  provisioning: "config/provisioning.conf"

case System.get_env("NERVES_DISPLAY_PROFILE") do
  nil ->
    :ok

  "rpi_7inch" ->
    path =
      case config_target() do
        :rpi3 -> "generated/rpi_7inch/fwup.conf"
        :rpi4 -> "generated/rpi4/rpi_7inch/fwup.conf"
      end

    config :nerves, :firmware, fwup_conf: Path.expand(path, __DIR__)

  profile ->
    raise "Unknown NERVES_DISPLAY_PROFILE: #{inspect(profile)} (use rpi_7inch or unset)"
end

config :lovyangfx_elixir, backend: LovyanGFX.NativeBackend

config :sample_app,
  framebuffer_wait_ms: 5_000,
  detach_framebuffer_console: true,
  touch: [device: :auto, swap_xy: false, invert_x: false, invert_y: false]

config :logger, :default_handler, false

# Retain the boot ordering used with the pinned Nerves 1.15 release API.
config :shoehorn, init: [:nerves_runtime, :nerves_pack]

# Validate OTP application startup, not the physical display output.
config :nerves_runtime, startup_guard_enabled: true

config :vintage_net,
  config: [
    {"eth0", %{type: VintageNetEthernet, ipv4: %{method: :dhcp}}},
    {"wlan0", %{type: VintageNetWiFi}}
  ]

# 単一機器では nerves.local、複数機器ではデバイス固有のホスト名を使用する。
config :mdns_lite, hosts: [:hostname, "nerves"]

# 学習・実機デモ用の既定値。信頼できる隔離ネットワークでのみ使用する。
# 公開鍵を明示した場合はパスワード認証を無効にする。
if key_file = System.get_env("NERVES_SSH_PUBLIC_KEY") do
  config :nerves_ssh,
    authorized_keys: [File.read!(key_file)],
    user_passwords: [],
    daemon_option_overrides: [auth_methods: ~c"publickey"]
else
  config :nerves_ssh,
    authorized_keys: [],
    user_passwords: [],
    daemon_option_overrides: [
      pwdfun: {SampleApp.SSHAuth, :check_password, 4},
      auth_method_kb_interactive_data: {SampleApp.SSHAuth, :show_prompt, 3}
    ]
end
