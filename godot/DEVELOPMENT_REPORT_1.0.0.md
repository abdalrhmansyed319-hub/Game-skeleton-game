# Development report — Last Shift Below 1.0.0

Engine: Godot 4.4.1 (GDScript, Forward+), as in 0.9.0. Developed from the
0.9.0 project in this repository. This report distinguishes **implemented**,
**partial** and **not done** work; see `QA_REPORT_1.0.0.md` for test status.

## Baseline audit (Phase A)

The 0.9.0 source was inspected before any change (source is the source of
truth; `docs/` largely describes 0.7.0, the `*_0.9.0.md` reports describe
0.9.0). Findings that shaped the scope:

- **Enemy AI already existed and was real**, not a placeholder walk-at-player:
  shared perception (`ai/Senses.gd`: occlusion-damped hearing, raycast sight),
  awareness build/decay, last-known-position memory (`goal`/`heading`),
  investigate → search with look-around sweeps, patrol, stuck-recovery with
  sidesteps and give-up, hazards (steam/electric/water jets), and per-kind
  profiles in `Enemy.gd` `STATS` for ragpicker, knuckler, listener, lurker.
- **Combat already existed**: wrench swing with anticipation (`Player.gd`
  `SWING_HIT`), guard/parry with a 0.3 s window, block breaking on the second
  held hit, timed dodge, enemy windup that tracks briefly then commits,
  stagger/stun/disperse reactions, environment kills (jets, live water).
  Covered by `tests/Combat.gd` in 0.9.0.
- **A boss already existed**: the Choir in the Bell Chamber (Chapter 5
  Part Three) with three narrative phases driven by sluices, flooding and
  the great bell; story-integrated, save-integrated, tested by
  `tests/Combat.gd` boss sections. It was kept and tuned, not rebuilt.
- **Gaps found**: (1) a ragpicker that watched Morrow climb into a locker
  forgot it immediately when he vanished; (2) knucklers never alerted each
  other; (3) the Lantern Street bells and the Bell Chamber cords could be
  re-rung forever at full effect — no learning; (4) the Press Line was
  purely "wait for the lamp, run under" (assignment's named weak point);
  (5) the Relay Gallery was a fixed A→B→C sequence with one timing rhythm.

## Implemented in 1.0.0

- **Locker memory + post-hunt wariness** (`Enemy.gd`, `Player.gd`):
  a ragpicker that was hunting, already partly aware, or close when Morrow
  hides in a locker now remembers that locker: it investigates it and checks
  it first when searching. After losing Morrow it stays "wary" (~14–20 s)
  during which awareness decays much slower. See `ENEMY_COMBAT_REPORT_1.0.0.md`.
- **Knuckler rallying** (`Enemy.gd`): a knuckler that spots Morrow clicks
  for nearby knucklers, which converge on its *last known* position (not
  the player's live position), with an 8 s cooldown.
- **Interrupt feedback**: a wrench hit landing during an enemy's windup now
  captions "the blow breaks its swing" (the stagger itself existed).
- **Bell/cord learning** (`LanternStreet.gd`, `BellChamber.gd`): each shop
  bell and each Bell Chamber cord works fully the first time, weaker on the
  second ring, and barely by the third (radius and cooldown tiers), so
  distractions must be varied or the player must become the bait. The
  clapper chain (`dais`) is exempt by design.
- **Press Line overhaul** (`PressLine.gd`): a takeable **die block** that
  jams the third press permanently open; a **reversible conveyor belt**
  (lever at the arrival platform, slats and player drag both reverse); the
  **last press double-stamps** (two short stamps per cycle with a brief
  lift between). Default timing of presses 0–2 and the brake/span flow are
  preserved. See `LEVEL_DESIGN_REPORT_1.0.0.md`.
- **Relay Gallery overhaul** (`RelayGallery.gd`): an **insulated parking
  pad** over the east end of the second floor strip where the hand can be
  parked safely, and a **power-routing switch** (hand-operated) that shifts
  both strips' timing by half a cycle, giving a second rhythm to solve to.
  The A→B→C relay sequence, stall lever and default timings are unchanged.
- **Version** bumped to 1.0.0 (`project.godot`, README), Dodge added to the
  controls table (the binding and the guards/parry documentation already
  existed in Settings/Menus), and a dedicated test suite
  `tests/Overhaul.gd/.tscn` for the new systems.

## Improved (existing systems, not replaced)

- Enemy perception/memory/search/combat and the Bell Chamber boss were
  **kept as built in 0.9.0** and only extended at the gaps above. No new
  enemy cast, no new chapter, no music, no wholesale rewrite.
- Gameplay variety matrix and per-location notes: `LEVEL_DESIGN_REPORT_1.0.0.md`.

## Not implemented / partial (honest list)

- **No new animations or models.** Enemy feedback still comes from the
  existing rig clips, head-tilt/speed/posture changes and captions. Search
  sweeps and windup tracking existed; no new locomotion, climbing, facial
  or dialogue animation was produced.
- **No environment art pass.** Walls, props and layout density are as in
  0.9.0; the two reworked locations gained gameplay objects (die block,
  pad, signs, levers), not new architecture.
- **No new audio.** Existing sounds are reused (clank/drag/clicks/bell);
  no new recordings were generated.
- **No seventh chapter, no new boss** — the existing Bell Chamber boss was
  tuned (cord learning) rather than replaced.
- **Playtime is unchanged in any measured sense.** No human playtest was
  run for 1.0.0; the 0.7.0-era estimate remains the only recorded figure
  and must not be quoted as a 1.0.0 measurement.
- **Tests were not executed in the development sandbox** (no Godot binary
  available there). The new suite is written against the existing harness
  patterns; run commands and the exact untested list are in
  `QA_REPORT_1.0.0.md`.

## Save compatibility

All new state uses the existing mechanism: `Game.flags` (`i3_die`,
`i3_jammed`) for the die block, in-memory level vars for belt direction,
bell learning and routing (reset on chapter load, like other set-piece
timers). No snapshot fields were added or renamed, so 0.9.0 saves load
unchanged; a save inside the Press Line simply finds the die block back on
the platform if it was not yet taken.
