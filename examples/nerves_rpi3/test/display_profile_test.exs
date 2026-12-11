# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

Code.require_file("../tools/display_profile.exs", __DIR__)

defmodule DisplayProfileTest do
  use ExUnit.Case, async: true

  test "keeps other boot settings and replaces the legacy touchscreen overlays" do
    original = """
    kernel=zImage
    dtoverlay=rpi-ft5406
    dtoverlay=rpi-backlight
    enable_uart=1
    """

    result = DisplayProfile.boot_config!(original)
    assert result =~ "kernel=zImage"
    assert result =~ "enable_uart=1"
    assert result =~ "#dtoverlay=rpi-ft5406"
    assert result =~ "#dtoverlay=rpi-backlight"
    assert result =~ "dtoverlay=vc4-kms-v3d\ndtoverlay=vc4-kms-dsi-7inch"
  end

  test "Pi 4 keeps KMS and selects the display outside the CM4 section" do
    original =
      "display_auto_detect=1\ndtoverlay=vc4-kms-v3d\n[cm4]\ndtoverlay=dwc2,dr_mode=host\n"

    result = DisplayProfile.boot_config!(original, :rpi4)
    assert result =~ "display_auto_detect=0"
    assert result =~ "[all]\ndtoverlay=vc4-kms-dsi-7inch\n"
    assert length(:binary.matches(result, "dtoverlay=vc4-kms-v3d")) == 1
  end

  test "only substitutes the config.txt resource, leaving slot writes intact" do
    template = ~S'''
    <%= "file-resource config.txt" %> { host-path = "${NERVES_SYSTEM}/images/config.txt" }
    file-resource zImage { host-path = "${NERVES_SYSTEM}/images/zImage" }
    on-resource config.txt { fat_write(${BOOT_A_PART_OFFSET}, "config.txt") }
    on-resource config.txt { fat_write(${BOOT_B_PART_OFFSET}, "config.txt") }
    '''

    result = DisplayProfile.fwup_config!(template, "/tmp/profile/config.txt")
    assert result =~ ~S(file-resource config.txt { host-path = "/tmp/profile/config.txt" })
    assert result =~ ~S(file-resource zImage { host-path = "${NERVES_SYSTEM}/images/zImage" })
    assert result =~ ~S|fat_write(${BOOT_A_PART_OFFSET}, "config.txt")|
    assert result =~ ~S|fat_write(${BOOT_B_PART_OFFSET}, "config.txt")|
  end

  test "unexpected upstream input fails instead of generating a wrong profile" do
    assert_raise RuntimeError, fn -> DisplayProfile.boot_config!("kernel=zImage\n") end

    assert_raise RuntimeError, fn ->
      DisplayProfile.fwup_config!("unexpected template", "/tmp/config.txt")
    end
  end
end
