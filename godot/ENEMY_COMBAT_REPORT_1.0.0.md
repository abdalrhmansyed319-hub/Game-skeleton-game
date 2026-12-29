# Enemy and combat report — Last Shift Below 1.0.0

Baseline and new work documented against the actual 0.9.0 source
(`scripts/actors/Enemy.gd`, `Choir.gd`, `Player.gd`, `ai/Senses.gd`,
`world/Level.gd` combat support). Items marked *(0.9.0)* predate 1.0.0 and
were verified by reading the code and the existing test suites; items
marked *(1.0.0)* are new in this release.

## Existing enemy types (actual, from source)

| Kind | Role in 0.9.0 | Senses | Can hurt / be hurt |
|---|---|---|---|
| `ragpicker` | Hunter: patrols, sees (lamp/crouch aware), hears, searches last-known position | Sight cone + hearing | Damage 1; wrench staggers, second hit while staggered disperses |
| `knuckler` | Swarm pouncer: short sight, fast lunge, held back by aimed lamp | Sight < 7 m + noise | Damage 1; one wrench hit disperses it |
| `listener` | Blind sound predator | Hearing only | Damage 2, unblockable, throws Morrow to safe point; **cannot be harmed** |
| `lurker` | Heap-of-coats stalker that rises behind Morrow | Proximity/back-turn trigger; beaten by lamp stare | Damage 1; hit disperses it |
| `choir` (boss) | Bell Chamber boss, blind | Hearing (loud/cascades) | Cannot be harmed except an inhale interrupts it and resets its shout cycle; resolved by the bell |

## AI architecture (shared, `Enemy.gd`)

Perception (awareness rate by distance, crouch and lamp, LOS raycast at
1.0 m height in `Senses.blocked`, occlusion-damped hearing in
`Senses.hears` with the 0.6 through-wall factor and station masking) →
memory (`goal` = last known Morrow position, `heading`, awareness decay,
investigate/search timers) → navigation (`Level.find_path` A* on the grid
or set-piece walkable cells, repath every 0.45 s, stuck detection with
sidesteps, give-up back to patrol) → states: patrol, investigate, search
(look-around sweeps at remembered spots), chase, windup, strike, recover,
stagger, stunned, lurk, retreat, dispersed. *(All 0.9.0.)*

## What 1.0.0 changed

- **Locker memory** *(1.0.0)* — `Enemy.saw_hide(p, vel)`, called from
  `Player.hide_in` at the moment Morrow climbs in. A ragpicker that was
  hunting, already >0.25 aware, or within 6 m **with line of sight** walks
  to that locker, and `_begin_search` now checks the locker spot first.
  An unaware distant patrol does not magically know — hiding still works
  when you were not seen getting in.
- **Post-hunt wariness** *(1.0.0)* — `_wary_t`: after a chase is lost
  (sight broken: 16 s; Morrow hid: 14 s; locker seen: 20 s) awareness
  decays at 0.16/s instead of 0.45/s, so the creature keeps searching
  longer instead of instantly calming down.
- **Knuckler rallying** *(1.0.0)* — `_call_others()`: when a knuckler
  spots Morrow it clicks for knucklers within 13 m; they enter
  *investigate* toward the caller's last-known Morrow position (shared
  `goal`/`heading`, 12 s memory) — they do **not** receive Morrow's live
  position. 8 s per-caller cooldown; dispersed/stunned/hunting knucklers
  are skipped.
- **Windup interrupt feedback** *(1.0.0)* — hitting a creature during its
  windup captions "the blow breaks its swing" (stagger(5 s) already
  existed in `hit()`).
- **Bell/cord learning** *(1.0.0)* — `LanternStreet.bell_radius/cooldown`
  and `BellChamber.cord_radius/cooldown`: first ring full carry
  (60 m street bells / 34 m chamber cords), second ring reduced
  (26 m / 18 m, longer cooldown), third+ minimal (10 m / 9 m). The
  Listener/Choir therefore stop falling for the same distraction, which
  is the intended reason to vary lures or become bait. The clapper chain
  over the brass ring is exempt.

## Combat mechanics (Morrow) — status

*(0.9.0, kept unchanged in 1.0.0 except the interrupt caption.)*
Wrench is the only melee tool: swing with 0.25 s anticipation before
contact resolves along facing (`Level.swing`, 2.4 m, LOS-checked);
repeat swings are gated (0.75 s cooldown, 1.6 s after a connecting hit).
Hold aim with the wrench to guard: a blow arriving inside a 0.3 s parry
window (fresh guard, facing the attacker) staggers the attacker; a held
guard blocks two hits then breaks (2.2 s guard-down). Dodge (Space /
LB) has i-frames through its first 0.28 s and a 1.1 s cooldown, and is
suppressed while dialogue is finishing. Enemy windups track for the
first ~65 % then commit along a fixed strike direction — the dodge
window. Damage feedback: hurt anim, knockback, HUD flash, camera shake
(accessibility-scaled), stagger slow. The Listener's catch is
unblockable and throws Morrow to his safe point (2 segments). No
stamina/durability system was added; the existing cooldowns and
guard-break are the resource limits.

## Enemy reactions / environment

*(0.9.0)* Steam stuns, live water stuns, sustained hose jets waterlog a
ragpicker into a stun, lamp aim holds knucklers and drives lurkers to
retreat. No new environmental interactions were added in 1.0.0.

## Known weaknesses (unchanged, honestly)

- Ragpicker sight is a cone/dot hybrid with fixed distance tiers rather
  than a real vision-cone + lighting simulation; darkness does not reduce
  detection range beyond the crouch/lamp factors.
- Search guesses are fixed offsets around the last known point (plus now
  the locker), not a true coverage sweep of the room.
- Knuckler rallying shares an exact position; it is not graded by the
  caller's certainty, and knucklers still have no pack hunting beyond it.
- Bell learning is per-cord counters, not per-noise-source memory; two
  different bells at the same spot teach nothing.
- Enemy animation is still the 0.9.0 rig clips; foundation/navigation
  recovery behaviour is inherited, including its occasional sidestep
  awkwardness in tight geometry.
