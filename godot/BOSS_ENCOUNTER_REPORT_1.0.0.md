# Boss encounter report — Last Shift Below 1.0.0

The boss is the existing **Choir** encounter in the Bell Chamber
(Chapter 5, Part Three, internal level `b1`), built in 0.9.0. 1.0.0 did
**not** rebuild it; it tunes one system (cord learning). This report
documents the encounter as it stands in the 1.0.0 source so reviewers do
not mistake the pre-existing design for new work.

## Narrative integration

The chamber is reached after the Relay Gallery (from the reservoir
side). Signs in the room state the rules before they are needed: it
cannot see; falling water drowns what is made beside it; what the bell
covers, the bell keeps. The Undertone's memories delivered by the
Relay Gallery relays lead directly into the encounter, and ringing the
bell opens the reservoir door to Chapter 6. The ending/Chapter 6 flow
is unchanged; no new character was invented.

## Structure and phases (flags: `b1_w`, `b1_e`, `b1_t1`, `b1_n`, `b1_trapped`, `b1_rung`)

- **Phase 1 — Wind the winch:** open the west and east sluices. Their
  cascades are loud safe noise near the walls and mask Morrow's sound
  (maskers). The Choir wanders the chamber listening.
- **Phase 2 — Flood and lure:** the floor floods; wading is loud, the
  duckboards and cascades are quiet. Ring a cord (or the clapper chain
  over the brass ring) to draw it onto the ring, pull the release, and
  the bell traps it — for four seconds. It breaks out: the east cascade
  chokes, the cords are torn away (`b1_t1`).
- **Phase 3 — Become the bait:** open the north sluice to re-wind the
  winch, stand on the ring, make noise yourself, get clear, pull the
  release. This time the bell holds (`b1_trapped`) and Morrow strikes
  it (`b1_rung`), opening the reservoir door.

Phase changes are mechanical (new sluice, cords lost, east cascade
gone, flood stays), not health-bar/damage scaling. The Choir's own
states (idle/listen/stalk/inhale/shout/sweep/reel/trapped/burst/quiet)
and `set_phase` speed/shout tuning are the 0.9.0 implementation.

## 1.0.0 change: cord learning

`BellChamber.cord_radius()/cord_cooldown()` — each bell cord lures at
full 34 m carry once, then 18 m, then 9 m (cooldowns 9/13/18 s), with a
"that bell again - it hesitates" caption on the second ring. This
matters most in Phase 2, where the player previously could re-ring one
safe cord indefinitely; now the three cords and the clapper chain must
be rotated, and Phase 3 already removes the cords entirely. The clapper
chain over the ring is exempt because it rings directly above the trap
point.

## Attacks and player responses (0.9.0, unchanged)

Windup → sweep with a dodge/parry window; inhale can be interrupted by
a wrench hit on the horns (resets its shout cycle); shout is area
pressure while flooded. Responses: stay beside cascades, use
duckboards, lure with cords, bait in Phase 3, interrupt the inhale.

## Testing status

*(0.9.0 suites, not re-run in the 1.0.0 sandbox — see QA report.)*
`tests/Combat.gd` contains `boss_rules` and `boss_phases`: sluice
gating, bell miss re-arming, Morrow thrown clear if under the bell,
full lure-and-trap with real walking, Phase 3 bait sequence, trapped
save/reload state, and ringing. `tests/Overhaul.gd` (new) adds
`cord_radius/cord_cooldown` tier checks. A staged capture of the trap
moment is in `docs/screenshots/1.0.0/boss_trap.jpg` (provenance in that
folder's `SOURCE.md`).

## Remaining issues

- Phase 2 can still be solved with the clapper chain alone (by design);
  cord learning mainly closes the infinite single-cord loop.
- The Choir has no enrage/timer pressure in Phase 3 beyond its shout
  cycle; the fight's tension comes from the bait setup, as designed.
- No GPU/human verification of the revised cord radii in this
  environment (see QA report); distances were chosen conservatively
  (first ring identical to 0.9.0) so existing solver timings should hold.
