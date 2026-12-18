# Buddy flavor detection (bundle 0.10.1)

## Goal

PA Pattern's `auto` firmware setting picks the Buddy-native pressure-advance
command (`M572 S`) on every printer family whose Prusa profile declares the
`prusabuddy` flavor, not only on CORE One INDX models.

## Starting point

- Erik's PA Pattern print on a CORE One L (2026-12-18) carried `M900 K`:
  `firmware.detect` returns `prusabuddy` only for model names containing
  "INDX" and `marlin2` for everything else.
- Prusa's current profiles declare `gcode_flavor: prusabuddy` for the CORE One
  family (`COREONE`, `COREONEOAK`, `COREONEL`, `COREONE_INDX`, `COREONEL_INDX`),
  the MK4 family (`MK4`, `MK4S`, `MK3.9`, `MK3.9S`) and the XL family (`XLIS`,
  `XLP`). `MINI` and `MK3.5` are `marlin2`; MK3 and MK2 are `marlin`. The
  profiles bundled inside the 3.0.0-beta1 app still say `marlin2` for all but
  INDX, and their own start G-code already uses `M572 S` on those printers.
- `gcode_flavor` cannot be read from Lua on beta1: `ConfigBox:value` throws
  "Unsupported config type" for enum settings. Vendor and variant come back
  empty. `printer_model` stays the only signal.
- Buddy firmware 8.0.3 and 9.2.0 route `M900 K` to the same setter as
  `M572 S`. This is a correctness change. It is not a known fix for the
  narrow-range print that looked uniform.
- The repo has no automated tests and no Lua interpreter is installed.

## Steps

1. Branch `buddy-flavor-detection` from `main`.
2. Build Lua 5.4 (the version the slicer embeds) in the scratchpad to run
   tests. Nothing is installed on the system.
3. TDD on `tests/test_firmware.lua`, run from the repo root with
   `lua tests/test_firmware.lua`:
   - failing first: `detect` returns `prusabuddy` for the CORE One, MK4 and XL
     family models listed above;
   - passing before and after: `detect` keeps `marlin2` for MINI, MK3.5, MK3,
     unknown and empty models; `resolve` lets an explicit flavor win and sends
     `auto`/empty/garbage to detection; the per-dialect pressure-advance and
     temperature commands; PA Pattern's literal firmware param equals
     `firmware.PARAM` (the check `pa_pattern.lua` already refers to).
4. Widen `firmware.detect` to match those families by model-name prefix and
   correct its comment.
5. Manifest `0.10.1`. README only if it states the INDX-only rule.
6. End to end on beta1 (scratch instance, repo bundle): PA Pattern with
   `auto` on a plain CORE One exports `M572 S` per chevron and no `M900`.
7. Report to Erik. He approves the commit; merging and releasing 0.10.1 are
   his call.

## Out of scope

- MINI and MK3.5: their profiles say `marlin2`, and the firmware accepts
  `M900 K`.
- Why the 0 to 0.019 print looked uniform. That waits on a wide-range reprint.
