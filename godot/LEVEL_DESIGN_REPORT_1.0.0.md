# Level design report — Last Shift Below 1.0.0

## Gameplay variety matrix (baseline from 0.9.0 source)

| Location | Main mechanic | Threat / pressure | Enemy interaction | Weakness found |
|---|---|---|---|---|
| Prologue | Locker/hat, lamp, hatch crank | Darkness, first ragpicker lessons | Avoidance tutorial | — (kept) |
| Ch1 | Pump/valve sequence, hand port | Ragpicker patrols | Stealth + tools | — (kept) |
| Ch2 + Float Works | Turbines/channel selector; push-crates-in-currents side wing | Water, ragpickers | Routing puzzles | Wing is a distinct second puzzle already |
| Ch3 + Lamp Ward | Tuner/Listener crossing; mirror-lamp puzzle | Listener (sound) | Sound discipline | — (kept) |
| Ch4 + Echo Archive | Pipes/sealant; echo-timing rooms | Knucklers in dark | Lamp holds them | — (kept) |
| Ch5 + Bell Chamber | Console/timeline; boss (see boss report) | Choir | Lure/trap | Cords re-runnable forever → fixed by cord learning |
| Ch6 | Brace/lift/pressure/relay/barrier console | Mixed remnants | Finale mechanics remix | — (kept) |
| Overflow (i1) | Vertical climb, crank bridge, valves hold water | Height/water | Traversal pressure | — (kept) |
| Cistern (i2) | Fill/drain levels, causeway, pontoon chain | Water management | Route planning | Distinct from Float Works (level-changing vs crate-pushing) — kept |
| Lantern Street (i4) | 3 fuses, bells vs floods | Blind Listener | Sound/distraction | Same bell reusable forever → fixed by bell learning |
| Press Line (i3) | Timed presses + belt + rotten span | Stampers, falls | Timing only | **Pure wait-for-the-lamp — reworked (below)** |
| Relay Gallery (i5) | Hand relays A/B/C + scraper stall | Live strips, sweeper | Fixed sequence, one rhythm | **Repetitive sequence — reworked (below)** |

## Press Line changes (implemented)

Preserved: hall, four presses at z 46/40/34/28, belt zone, brake lever
(`i3_brake`), rotten span with bright-rivet rule, checkpoint trigger,
exit. Added, all optional/alternative strategies so the old timed route
still works:

- **Die block** (`i3_die` → `i3_jammed`): a loose die block sits on the
  arrival platform. Carry it to the third press (z=34) and wedge it:
  that press locks raised permanently (head up, lamp dark, `press_depth`
  returns 0, `press_safe` true). One press becomes a planning decision
  instead of a timing check. State is `Game.flags`, save-safe; on reload
  the block/jam visuals re-derive from flags in `refresh()`.
- **Reversible belt**: lever `belt_rev` at the arrival platform toggles
  conveyor direction. Slats and the player drag both reverse, so the
  belt can be made to carry Morrow *toward* the span or held against,
  instead of only resisting him. Default direction unchanged.
- **Double-stamping last press**: press 3 stamps twice per 3.6 s cycle
  (down at 1.5–2.35 and again 2.75–3.3, lifts between and across the
  cycle boundary). The long lift is the intended window; a new
  `press_safe(i)` helper encodes "up and stays up ≥1 s" and replaces the
  old cycle-position guess in `tests/SetPieces.gd`.
- Signage states both rules before they matter ("RED LAMP: PRESS FALLS
  NEXT / THE LAST PRESS STAMPS TWICE").

## Relay Gallery changes (implemented)

Preserved: hatch/hand split, relays A (cut power) → B (under scraper) →
C (door, interlocked on A+B), stall lever, strip/scraper hazards,
default strip timing (strips live <1.7 of every 3.2 s, offset 1.6).

- **Insulated parking pad** (`PAD` rect over the east end of strip 1,
  z=15): park the hand there and strip/scraper checks skip it
  (`RelayGallery._physics_process` returns early for a parked hand).
  This gives the hand a safe waiting/planning spot on the far side and
  an alternative crossing point at the pad — the previous model's
  staged capture `relay_pad.jpg` shows the intended use.
- **Power-routing switch** (`route_switch`, hand-only, by the east
  cabinet): toggles `_route_alt`, shifting both strips by half a cycle
  (1.6 s), with a caption/toast. The "soon" flicker warning follows the
  same shifted formula. A player who finds the default rhythm unfair
  can re-route it; the stall + timing route still works unchanged.

## Lantern Street / Bell Chamber (implemented, see enemy report)

Bell learning turns bell-pulling from an infinite safe lure into a
resource: each cord is strongest once. Fuse routes, floods and the
Listener's patrol are unchanged.

## Explicitly preserved

All six chapters, all five set pieces, the three designed spaces
(Float Works, Lamp Ward, Echo Archive), endings, puzzles, tools, UI,
controls and accessibility settings. No location was deleted or
replaced; no seventh chapter was added. Cistern vs Float Works was
audited and left as-is: level-changing traversal vs crate-in-current
puzzle are already different mechanics.

## Still weak / not done

- No new architecture or art pass in any room (repeated grid materials
  and props remain as in 0.9.0).
- Press Line's span and Relay Gallery's room shape are unchanged; the
  rework is mechanical, not spatial.
- No human playtest of the new strategies (die-block route length,
  routing-switch discoverability) — see QA report.
