# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

NervesMOTD.print()

use Toolshed

IO.puts("""

LovyanGFX Quickstart

  SampleApp.basic_ops()         # drawing API demo (starts on boot)
  SampleApp.moving_icons()      # native animation
  SampleApp.stop()              # stop animation before raw drawing

  Tap MovingIcons on BasicOps; tap anywhere to return.
  Touch unavailable? Use the IEx commands above.

  h(SampleApp)                  # API help
""")
