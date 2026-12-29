# Changelog — Last Shift Below 1.0.1

Post-1.0.0 refinement and release-readiness pass. Save-compatible with 1.0.0 saves
(no fields removed; two additive flags).

## Player experience

- First enemy windup re-teaches dodge/guard once, with your actual bindings
  (kind-aware: the Listener cannot be blocked).
- Chapter 2 work orders now offer selector presets, removing the forced
  return trip after Turbines 2 and 3.
- Chapter 4's white-pipe objective surfaces the west water-channel option.
- Optional maintenance jobs now pay 1 brass fitting each (once).
- The opening now teaches camera look and the journal key; the Lantern Street
  can pickup teaches throwing like every other can pickup.
- Wing completion now states that the route onward is released; the Ch6 relay
  panel explains the sweep pause; Cistern LOW water and relay solves get
  one-time feedback captions.

## Fixes

- `FxButton` hover-focus uses a named method instead of an inline-`if` lambda
  (the one construct in the project whose parse validity was doubtful).

## Added

- `GAMEPLAY_EXPERIENCE_REFINEMENT_1.0.md`, `SCIENCE_BASED_DESIGN_OVERHAUL.md`,
  `FINAL_RELEASE_READINESS_REPORT.md`, `FINAL_BUG_AND_REGRESSION_REPORT.md`,
  `REMAINING_WORK_ROADMAP.md`; regression checks in `tests/Overhaul.gd`.

Not yet validated by executing the game: this environment has no Godot binary
(see the testing sections of the reports above).
