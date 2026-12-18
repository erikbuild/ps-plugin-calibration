# Flow Ratio fine set matches Orca's (bundle 0.11.1)

## Goal

Flow Ratio's `fine` mode prints OrcaSlicer's YOLO perfectionist set: 16
coupons from −0.04 to +0.035 in 0.005 steps.

## Starting point

- `fine` has printed 15 coupons, −0.035 to +0.035, since Flow Ratio was added.
  No commit message, comment or plan records a reason, and the README calls
  it Orca's set.
- Orca's `Orca-LinearFlow_fine.3mf` has held 16 tiles, −0.04 to +0.035, since
  it was added in August 2024, and Orca's flow-ratio guide states that range.
- The grid is four columns wide, so 15 coupons already take four rows with
  one slot empty. A sixteenth coupon fills that slot; the plate footprint and
  the bed-fit rule do not change.
- The highest multiplier, and so the speed cap, stays at +0.035.

## Steps

1. Branch `flow-ratio-fine-set` from `main`.
2. TDD on `tests/test_flow_ratio_gen.lua`: failing first for the 16 offsets,
   the fine labels, the reported range, and each fine coupon's extrusion in
   the generated G-code.
3. Add −0.04 to the `fine` set in `flow_ratio_gen.lua` and correct the
   comment above the sets.
4. README: "fine prints 16 at −0.04 … +0.035".
5. Manifest `0.11.1`.
6. End to end on beta1 (scratch instance, repo bundle): run Flow Ratio with
   Mode `fine`, slice, export, and measure 16 coupons at 0.960 to 1.035.
7. Report to Erik. He approves the commit; merging and releasing 0.11.1 are
   his call.
