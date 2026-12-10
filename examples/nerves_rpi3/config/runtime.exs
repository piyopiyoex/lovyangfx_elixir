import Config

if config_target() in [:rpi3, :rpi4] do
  {:ok, _} = Application.ensure_all_started(:logger_backends)
  {:ok, _} = LoggerBackends.add(RingLogger)
end
