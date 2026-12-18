# Flow Ratio wide mode (bundle 0.11.0)

## Goal

Answer GitHub issue #3 ("More Flow settings"): let the Flow Ratio plate cover
more than ±0.05 around the current extrusion multiplier, and document how the
plate's centre is chosen so a shifted baseline stops surprising people.

## Starting point

- Flow Ratio has two modes, both fixed offsets added to the first filament
  slot's extrusion multiplier: `coarse` (±0.05 in 0.01 steps, 11 coupons) and
  `fine` (±0.035 in 0.005 steps, 15 coupons).
- The multiplier is read once, when the plugin runs. The coupons are literal
  custom G-code, so changing the multiplier afterwards changes nothing on the
  plate.
- Checked on 3.0.0-beta1 with bundle 0.10.1: with the multiplier set to 0.9
  before the run, the plate is built at 0.85 to 0.95 (log line and measured
  coupon flow). Changing it to 1.1 afterwards left the coupon G-code
  byte-identical. The issue's "it ignores my multiplier" comment is therefore
  not reproduced as a defect; it matches the frozen plate.
- OrcaSlicer covers far-off filaments with its two-pass test. Pass 1 is nine
  blocks at −20 % to +20 % in 5 % steps (source and model files checked).
- The README says to enter the result under "Filament → Filament"; beta1 has
  it under the filament's "Extrusion & calibration" page.
- `flow_ratio_gen.lua` is pure and has no tests.

## Decisions

- `wide` adds fixed offsets like the other modes (−0.20 to +0.20 in 0.05
  steps, 9 coupons), not Orca's percentages, so every label follows one rule:
  multiplier plus offset. At a multiplier of 1.0 the two are the same.
- No separate "baseline" field. Wide mode plus clear documentation covers it.
- The `fine` set stays as it is (Orca's has one more value, −0.04).

## Steps

1. Branch `flow-ratio-wide` from `main`.
2. TDD on `tests/test_flow_ratio_gen.lua`, run from the repo root with
   `lua tests/test_flow_ratio_gen.lua`:
   - failing first: `wide` offsets, labels and range at multipliers 1.0 and
     0.9, the plate fits a 250×220 bed, the speed drops so the fattest coupon
     stays under the volumetric cap, and each coupon's extrusion in the
     generated G-code matches its label;
   - passing before and after: the `coarse` and `fine` sets, the fallback for
     an unknown mode, and the bed-fit check.
3. Add the `wide` set to `flow_ratio_gen.lua` and name it in the dialog's Mode
   label in `flow_ratio.lua`.
4. README: describe `wide`; say the plate is built around the multiplier the
   first filament slot has when the plugin runs and must be regenerated after
   changing it; correct where the multiplier is entered.
5. Manifest `0.11.0`.
6. End to end on beta1 (scratch instance, repo bundle): run Flow Ratio with
   Mode `wide`, slice, export, and measure the coupons at 0.80 to 1.20.
7. Draft a reply for issue #3.
8. Report to Erik. He approves the commit; merging, releasing 0.11.0 and
   posting the reply are his call.

## Out of scope

- A Tool/Extruder choice for Flow Ratio (it always uses the first slot).
- Showing the baseline in the dialog (params are static).
- Matching Orca's 16-value fine set.
