import Config

config :sample_app, display: [width: 800, height: 480, framebuffer: "/dev/fb0"]

if Mix.target() == :rpi3 do
  Application.start(:nerves_bootstrap)

  config :nerves, :firmware, rootfs_overlay: "rootfs_overlay"

  config :lovyangfx_elixir, backend: LovyanGFX.NativeBackend

  config :shoehorn, init: [:nerves_runtime, :nerves_pack]

  config :vintage_net,
    config: [{"eth0", %{type: VintageNetEthernet, ipv4: %{method: :dhcp}}}]

  if key_file = System.get_env("NERVES_SSH_PUBLIC_KEY") do
    config :nerves_ssh, authorized_keys: [File.read!(key_file)]
  end
else
  config :lovyangfx_elixir, backend: LovyanGFX.NullBackend
end
