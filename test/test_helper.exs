# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

ExUnit.start(exclude: [:native, :framebuffer, :target])

Mox.defmock(LovyanGFX.MockBackend, for: LovyanGFX.Backend)
