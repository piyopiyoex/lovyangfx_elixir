# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule DisplayProfile do
  @moduledoc false

  @system_refs %{
    rpi3: "37b59492bf6b531288265883e27b6877e222f22d",
    rpi4: "d84a00d6e074e954a6dcb2c07202d4aa4ecf7aa5"
  }
  @default_resource ~S(file-resource config.txt { host-path = "${NERVES_SYSTEM}/images/config.txt" })

  def prepare!("rpi_7inch", example_dir, target \\ :rpi3) do
    system_ref = Map.fetch!(@system_refs, target)
    system_dir = Path.join(example_dir, "deps/nerves_system_#{target}")

    output_dir =
      case target do
        :rpi3 -> Path.join(example_dir, "config/generated/rpi_7inch")
        :rpi4 -> Path.join(example_dir, "config/generated/rpi4/rpi_7inch")
      end

    revision = system_dir |> git!(["rev-parse", "HEAD"]) |> String.trim()

    if revision != system_ref do
      raise "Unexpected Nerves system revision. Review the profile against the new system first."
    end

    base = git!(system_dir, ["show", "#{system_ref}:config.txt"])
    template = git!(system_dir, ["show", "#{system_ref}:fwup.conf.eex"])
    config_path = Path.join(output_dir, "config.txt")

    # Render the system's original slot/partition rules, replacing only the
    # config.txt resource. Do not edit dependencies or copy their partition logic.
    boot_config = boot_config!(base, target)
    fwup_config = fwup_config!(template, config_path)

    File.mkdir_p!(output_dir)
    File.write!(config_path, boot_config)
    File.write!(Path.join(output_dir, "fwup.conf"), fwup_config)
    IO.puts("Prepared rpi_7inch profile in #{output_dir}")
  end

  def boot_config!(base, target \\ :rpi3)

  def boot_config!(base, :rpi3) do
    base =
      base
      |> replace_once!("dtoverlay=rpi-ft5406", "#dtoverlay=rpi-ft5406")
      |> replace_once!("dtoverlay=rpi-backlight", "#dtoverlay=rpi-backlight")
      |> String.trim_trailing()

    base <>
      "\n\n# LovyanGFX Quickstart: original Raspberry Pi 7-inch Touch Display\n" <>
      "dtoverlay=vc4-kms-v3d\ndtoverlay=vc4-kms-dsi-7inch\n"
  end

  def boot_config!(base, :rpi4) do
    # The pinned Pi 4 system already enables KMS and ends in a [cm4] section.
    # Disable auto-detection before explicitly selecting the original DSI panel.
    base =
      base
      |> replace_once!("display_auto_detect=1", "display_auto_detect=0")
      |> String.trim_trailing()

    unless String.contains?(base, "dtoverlay=vc4-kms-v3d") do
      raise "Expected KMS overlay in the pinned Pi 4 system"
    end

    base <> "\n\n[all]\ndtoverlay=vc4-kms-dsi-7inch\n"
  end

  def fwup_config!(template, config_path) do
    # fwup expands variables in strings; reject ambiguous filesystem paths.
    if Path.type(config_path) != :absolute or
         String.contains?(config_path, ["\"", "\\", "$", "\n", "\r"]) do
      raise "Unsupported path for generated fwup configuration: #{inspect(config_path)}"
    end

    replacement = "file-resource config.txt { host-path = \"#{config_path}\" }"

    template
    |> EEx.eval_string()
    |> replace_once!(@default_resource, replacement)
  end

  defp replace_once!(input, old, new) do
    case :binary.matches(input, old) do
      [_match] -> String.replace(input, old, new, global: false)
      _ -> raise "Expected exactly one occurrence of #{inspect(old)} in the pinned system"
    end
  end

  defp git!(directory, args) do
    case System.cmd("git", ["-C", directory | args], stderr_to_stdout: true) do
      {output, 0} ->
        output

      {output, _status} ->
        raise "Could not read pinned system; run mix deps.get for the selected target.\n#{output}"
    end
  end
end
