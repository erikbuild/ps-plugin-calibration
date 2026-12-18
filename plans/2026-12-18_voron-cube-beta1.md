# voron-cube on PrusaSlicer 3.0.0-beta1 (bundle 0.10.0)

## Goal

Bring the `voron-cube` branch (bundle 0.10.0: Max Volumetric Speed, Voron Test
Cube, tools under "Ultimate Calibration", Firmware Probe removed) up to
PrusaSlicer 3.0.0-beta1 and verify every plugin on it, so the branch is ready
to merge into `main` and release.

## Starting point

- `voron-cube` is 5 commits ahead of the 0.8.0 `main` and does not contain the
  0.8.1 commit (`min_slicer_version` 3.0.0-beta1, PA Pattern `brim_type` fix).
- Its manifest still says `min_slicer_version` "3.0.0", which beta1 skips.
- Its README and `release.sh` still say "Rescan Plugins" and "Requires
  3.0.0-alpha11 or newer; Max Volumetric Speed needs alpha12".
- `max_volumetric_flow.lua` explains its text-typed flow fields by alpha11's
  float control; with a beta1 floor the reason is the rounded fractional
  default (upstream #16510).
- Every Lua API name the two new plugins call exists in the beta1 bindings
  (source check). Neither plugin has been run on beta1.
- The repo has no automated tests and no Lua interpreter is installed; the
  `tests/` the comments mention is not in the repo. Verification is an
  end-to-end run on the real slicer.

## Steps

1. Merge `main` into `voron-cube` without committing. Resolve:
   - `manifest.json`: `min_slicer_version` 3.0.0-beta1, `version` 0.10.0.
   - `README.md`: keep the branch's structure, take main's beta1 wording.
2. Fix the beta1 wording the merge does not reach: the second "Rescan
   Plugins" in the README, the alpha11/alpha12 requirement line, and the
   float comment in `max_volumetric_flow.lua`.
3. Verify on beta1 in a second slicer instance on a scratch `--datadir`
   (see the memory note on testing):
   - the bundle loads and Plugins ▸ Ultimate Calibration lists five tools;
   - Max Volumetric Speed: runs clean, slices, exported G-code has the
     planned layer count and a wall speed that climbs per layer;
   - Voron Test Cube: adds the cube at bed center, slices;
   - PA Pattern, Flow Ratio, Retraction: run clean (regression).
4. Fix whatever fails, one cause at a time, re-running the failing case.
5. Report to Erik. He approves the commit; merging to `main` and releasing
   v0.10.0 are his call.

## Out of scope

- New features (e.g. `combobox` params).
- The scan-time `_gen.lua` "Failed loading plugin" log noise.
