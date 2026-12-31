# 1.1.0 - launch, menu and smoothness pass

## Launch: the black screen
`UI.push` pauses the tree when the title menu opens. The studio intro and the `Main._process`
failsafe meant to remove it were both pausable, so both froze: the intro stayed at t=0 over the
menu indefinitely (reproduced on the previous revision; still black after 39 s).
The intro addon, boot splash image and failsafe are removed. Headless tests never saw this
because the intro was skipped headless.

## Menu display
- Modal panels: the content column now expands to the plate and the plate is re-measured after
  text wraps. Fixes the empty third of each panel, the wrapped "Shift Paused" heading and the
  full-height pause plate.
- Notices are hidden while a menu is open (they covered headings).
- Title column is left-aligned, clear of Morrow and the lit pump hall.
- Nav button rules are 2 px so they survive UI down-scaling.

## Smoothness (`scripts/autoload/Smooth.gd`)
- Shadow budget: at most 0/0/3/4/10 lamp shadow maps (by shadow quality), nearest first,
  with hysteresis and a fade-in. Changes the look slightly: distant lamps cast no shadow.
- Loading veil during level changes.
- Models and textures are read on a background thread while the menu is open.

## Verification
- Headless with `--fixed-fps 60`: Systems, PerfSystems, UICheck, SaveCompat, Pass2, Overhaul,
  SetPieces, Wings2, Expansion, Enjoyment, Combat, Playthrough pass.
- `tools/verify_package.gd` on the exported Linux build (headless copy without the
  frame-drawn wait): 52 checks, 0 failures.
- Not verified: frame rate on a real GPU; the Windows executable has not been run;
  OcclusionCheck and AudioRuntimeCheck did not complete under software rendering.
- The Windows .exe keeps the default Godot file icon unless rcedit is configured before export.
