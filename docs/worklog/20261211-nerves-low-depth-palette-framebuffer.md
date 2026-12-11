# Nerves low-depth palette sprite framebuffer crash

Date: 2026-12-11

## Observed behavior

- Raspberry Pi 3 / Nerves Quickstart, firmware `ripple-tip`, commit `d78f82e`.
- All eight rotation pages (R0-R7) rendered successfully.
- Calling `SampleApp.common_visual_extended({:depth, 1})` closed the SSH session.
- Before the failure, kernel uptime was 1088.91 seconds. On reconnect it was
  401.44 seconds, confirming that the Raspberry Pi had rebooted.
- The new boot ID was `97afb294-503d-4872-9345-a01ee698445a`.
- `/sys/fs/pstore` was empty. The current boot's `dmesg` contained normal
  watchdog initialization messages but no previous-boot crash signature.
- The exact reset mechanism (native fault followed by watchdog reset, or a
  watchdog timeout directly) is not proven by the available logs.

## Source-level root cause

LovyanGFX's `pixelcopy_t` constructor selects
`get_fp_copy_palette_affine<bgr888_t>(dst_depth)` for palette-backed or
sub-8-bit sources. That dispatch has no `argb8888_4Byte` destination case and
returns a null `fp_copy` callback.

The Nerves NIF's `SpriteFramebufferPanel::writeImage` previously delegated
this case to `Panel_fb::writeImage`. The upstream framebuffer implementation
invokes `param->fp_copy` without checking it for null. The D1 demo sends a
1-bit palette sprite directly to the 32-bit framebuffer, matching this path.
This is a strong source-level explanation for the native crash, although the
previous boot did not preserve a crash trace to prove the exact reset cause.

## Correction

- Supply `copy_palette_affine<bgra8888_t, bgr888_t>` for palette-backed
  ARGB8888 framebuffer transfers when LovyanGFX did not select a callback.
- Retain `skip_bit_affine` for palette transparency skipping.
- Emit a diagnostic and avoid delegating an ARGB8888 transfer with missing
  callbacks to upstream code.
- Add a native direct-framebuffer regression test for 1-, 2-, 4-, and 8-bit
