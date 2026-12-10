import Config

config :lovyangfx_elixir, backend: LovyanGFX.NullBackend

# NullBackend records commands; don't accumulate animated frames on host startup.
config :sample_app, draw_on_boot: false, framebuffer_wait_ms: nil, touch: false
