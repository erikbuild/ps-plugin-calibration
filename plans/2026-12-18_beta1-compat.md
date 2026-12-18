# PrusaSlicer 3.0.0-beta1 compatibility (bundle 0.8.1)

## Findings

- `manifest.json` declares `"min_slicer_version": "3.0.0"`. Since 3.0.0-alpha13
  the slicer enforces that field, and a release version sorts above every
  pre-release, so beta1 skips the bundle with only an info line in the log:
  `Plugin Bundle … requires minimal version of Slicer 3.0.0, but current version is 3.0.0-beta1, skipping`.
- The Lua API the bundle calls is unchanged between alpha11 and beta1. With a
  pre-release floor in the manifest, Firmware Probe, PA Pattern, Flow Ratio and
  Retraction all run, slice and export correct G-code on beta1.
- prusa3d/PrusaSlicer#15611 is partly fixed: typed decimals work in `float`
  dialog fields, but a fractional `default` is still rounded to a whole number
  on beta1. The string params for PA and retraction ranges stay.
- `pa_pattern.lua` sets `brim_type` to `"none"`, which the slicer rejects
  (valid: `no_brim`), so a brim in the user's print preset is not switched off.
  Predates beta1.

## Decisions (Erik, 2026-12-18)

- Slicer floor: `3.0.0-beta1`.
- Bundle version: `0.8.1`.
- Fix the `brim_type` bug on this branch.

## Steps

1. `manifest.json`: `min_slicer_version` → `3.0.0-beta1`, `version` → `0.8.1`.
   Verify on beta1: the four plugins appear under Plugins ▸ Calibration.
2. `pa_pattern.lua` brim fix, test first:
   - Before the fix: brim enabled in the print preset, run PA Pattern, slice,
     export. Expect the `Unknown enum value none for brim_type` log line and a
     brim in the G-code.
   - Change `"none"` to `"no_brim"`.
   - After the fix: same run. Expect no log line and no brim.
3. `README.md` and `release.sh`: required slicer version → 3.0.0-beta1, menu
   label → "Rescan plugins", float-field note reworded to match beta1.
4. Re-run all four plugins on beta1 from the repo's bundle.

## Verification method

A second beta1 instance started with `--datadir` on a scratch copy of the
slicer config, with the repo's bundle linked into its `lua/` folder. Plugins
are run from the menu, sliced, exported, and the G-code inspected.
