# Last Shift Below — Gameplay Experience Refinement 1.0

Date: 2026-12-28  
Build base: `b94ea9e` (branch `arena/85026586-game-skeleton-game`)  
Method: source inspection of the five priority areas, then small changes only where the source showed a concrete, fixable gap. No new mechanics, enemies, chapters, or layout changes. No claim is made that any player will find the game more fun — that requires human playtesting (see §7).

Evidence labels: **[Verified in source]** = observable in code; **[Design decision]** = a judgement call documented here; **[Requires human playtesting]** = unsettled without players.

---

## 1. Priority 1 — Combat-skill gap (prologue teaching → first creature)

**Finding.** Dodge/guard are taught verbally in the Prologue gear pickup (`Prologue.gd`: "hold [%s] to guard with the wrench, [%s] to dodge") and repeated verbally in the Ch2 ragpicker briefing (`Ch2._wake_ragpicker`), but the first *need* is the first ragpicker windup in Ch2 — an estimated 30+ minutes later, after Ch1 and the Overflow. **[Verified in source]** for the sequence; forgetting itself is **[Strong design hypothesis]** from the prior audit, not observed.

**Change (`scripts/actors/Enemy.gd`, `_windup`).** On the first-ever windup only (persistent flag `combat_reminded`), show a one-time toast with the player's actual bindings instead of the generic caption:

- Non-Listener: "It rears back — [%s] sideways, or hold [%s] to guard." (dodge / aim key labels via `Settings.key_label`).
- Listener: "It draws breath — [%s] clear of the line. A guard won't stop it." — kind-aware because the Listener's attack is unblockable (`Enemy._land` passes `kind == "listener"` as the unblockable argument to `receive_attack`). **[Verified in source]**

Why a toast, not a caption: captions can be disabled in settings; the toast guarantees the re-teach lands. Why at windup, not in the opening: it reinforces the skill at the exact moment of need, preserves the quiet opening, and adds no combat. The existing first-hit caption ("the blow folds it back", `ac45f71`) is unchanged.

**Problem addressed:** skill forgetting between teaching and first use, without overwhelming first-timers (one line, once, 4.5 s).

## 2. Priority 2 — Repetition in Ch2 and Ch4

### Chapter 2 turbine loop

**Finding.** The clear → prime → travel-to-selector loop ×3 is real travel repetition, but each turbine already differs (hose-clear sludge / coupling fetch / breaker + hold-reset through the electrified puddle). **[Verified in source]** `_check_prime` already supports *pre-setting* the channel: setting the selector to the next turbine before fixing it primes instantly on fix/reset. The objective text never told the player this, so most players made the extra east→west→east selector trip after Turbines 2 and 3.

**Change (`scripts/levels/Ch2.gd`, `refresh` objectives only).** Two work-order lines now offer the preset when the channel is not already set:

- Coupling run: "…Preset the selector to 2 first."
- Breaker run: "…Preset the selector to 3 first, and Turbine 3 primes on reset."

This is a pacing/choice improvement through an existing system: preset now (one extra interact while at the selector) or walk back later. No layout, timing, or enemy change; `Playthrough`'s fixed route (unpreset) still works.

### Chapter 4 pipe chain

**Finding.** The white → red → blue chain reads repetitive in a list, but in source each beat is a different verb and condition: hand-fetch key through the duct (`port` + hand-carried key), aim-seal the white crack, lever the red feed (which also clears the electrified east water — `electric_flag = "red_off"`), valve the blue coolant, all under a patrolling Listener with steam-jet timing in the chamber room and a `_burst` noise penalty for wrong order. **[Verified in source]** Adding another forced beat or retiming the patrol would be difficulty/content for its own sake, so no structural change was made.

**Change (`scripts/levels/Ch4.gd`, `refresh` objective only).** The white-pipe work order now surfaces the existing tactical choice: "…If the Listener crowds you, the west water channel drives it off for 30 s." (the repeatable `water_seal` crack disperses the Listener for 30 s — existing system, previously only mentioned in a one-off Dot trigger). **[Design decision]** — choice legibility, not a new tool.

## 3. Priority 3 — Quiet sections (Lantern Street, Cistern, Chapter 6)

No enemies were added anywhere.

### Lantern Street — deliberately no code change

The section already carries environmental danger: a blind Listener, learnable bells (60/26/10 m radii), wet-footstep noise, and a nearest-fuse objective marker. **[Verified in source]** A fake distant cue (invented splash/knock) was considered and rejected: in a hearing-critical level, a non-causal sound could mask or contradict the real tells the player depends on. **[Design decision]**

### Cistern — one cue at LOW water

**Change (`scripts/levels/Cistern.gd`, `_physics_process`).** The first time the water actually reaches LOW (flag `i2_low_seen`), show the caption "the basin gives up its bottom: wet stone, and names". This pays off the opening's "Then you'll see the bottom. Some people would rather you didn't" and points attention at the existing memorial/spur without changing the objective or adding hazard. The submerged-drain teleport penalty is unchanged.

### Chapter 6 — relay panel feedback only

**Finding.** The relay panel feels flat partly because `Menus.relay_panel` is a modal and `UI.open_modal` pauses the tree — the sweep timer is genuinely frozen while the panel is open. **[Verified in source]** Adding fake "hurry" pressure would be dishonest, and randomising the sweep axis would be difficulty for its own sake.

**Change (`scripts/levels/Ch6.gd`, relay solve callback).** On solving, add the caption "the relay steadies under the sweep light" alongside the existing toast/stage checkpoint. The sweep pattern, warn times, and any-order stabiliser choice are unchanged. **[Design decision]**

## 4. Priority 4 — Mandatory side wings

**Finding.** The gate itself is well signposted: wing doors carry titles, entry triggers explain the interlock (`Wings.INTROS` / manifold & vault radio lines), and `Main.next_level` explains and marks the wing when blocked. **[Verified in source]** The weak point was completion legibility: both reward paths toasted only "+4 brass fittings", never stating the actual prize — the route onward opening.

**Change (`scripts/levels/Wings.gd` `_reward`; `scripts/levels/annex/Room.gd` `finish`).** Toast now reads: "Wing secured. +4 brass fittings. The route onward is released." The gate, salvage (+3 ×2), secret (+6), and each wing's distinct puzzle are unchanged — the activities differ per chapter (manifold / Float Works crates / patrolled vault / Lamp Ward light / Echo Archive), so no repetition fix was needed there. **[Design decision]**

## 5. What was deliberately NOT changed

- No new enemies in quiet sections; no combat added to the opening.
- No difficulty retuning (no windup/warn-time, patrol, or damage changes).
- No layout changes (Ch2 selector adjacency was solved by surfacing the existing preset, not by moving the selector).
- No new persistent state beyond two additive boolean flags (`combat_reminded`, `i2_low_seen`); old saves default them to false. No flag removals or renames.
- The wing interlock gate remains mandatory; only its completion feedback was clarified.

## 6. Technical verification

- `git diff --check` clean; changed files scanned for space-indentation and trailing whitespace (clean); raw delimiter counts balanced in all touched files. These are static checks only — GDScript was not compiled here.
- **No Godot binary exists in this environment** (`godot`/`godot4` not on PATH), so no suite was executed. New checks were added to `tests/Overhaul.gd` (`refinement_checks`) covering: first-windup flag + state, both Ch2 preset objective strings, the Ch4 water-channel objective string, and the Cistern LOW flag. Run from `godot/` when a binary is available:

  ```
  godot --headless --fixed-fps 60 --path . res://tests/Overhaul.tscn
  godot --headless --fixed-fps 60 --path . res://tests/Combat.tscn
  godot --headless --fixed-fps 60 --path . res://tests/Playthrough.tscn
  ```

- Regression reasoning: `Playthrough`'s Ch2 route never presets, so its selector expectations are unaffected; objective-text changes are not asserted anywhere in existing suites; the Enemy change only alters first-windup messaging (state machine untouched); Cistern/Ch6 changes are additive captions/flags.

## 7. What still requires human playtesting

1. **Combat recall (P1):** do first-timers use dodge/guard at the first ragpicker windup with the reminder? Does the toast arrive early enough to act on, or is it read-after-the-hit? Watch bindings on both keyboard and gamepad.
2. **Ch2 preset uptake:** do players notice/use the preset hints, and does the third loop feel shorter? Does anyone feel misled if they preset "first" from the wrong end of the map?
3. **Ch4 objective length:** is the longer white-pipe work order readable at HUD size, or does the water-channel clause bury the main task?
4. **Cistern cue:** does the LOW caption register as discovery, or vanish unnoticed while the player watches the pontoons?
5. **Wing toast:** on a beeline-to-exit run, does "route onward is released" land as the reward for the detour? Measure reaction at the gate dialogue itself (unchanged) separately.
6. **Overall:** any of these micro-changes could be neutral or mildly negative in feel; nothing here should be described as "more fun" until players have been observed.

## 8. Change summary

| File | Change | Player-experience problem |
|---|---|---|
| `scripts/actors/Enemy.gd` | One-time, kind-aware dodge/guard toast at first windup | Combat skills taught ~30+ min before first use get forgotten |
| `scripts/levels/Ch2.gd` | Preset hints in coupling/breaker work orders | Third-loop selector backtracking |
| `scripts/levels/Ch4.gd` | Water-channel choice surfaced in white-pipe objective | Existing tactical option under-discoverable mid-chain |
| `scripts/levels/Cistern.gd` | One-time caption when water first reaches LOW | Quiet section's discovery payoff under-signalled |
| `scripts/levels/Ch6.gd` | Caption on relay solve | Finale panel solve lacks embodied feedback |
| `scripts/levels/Wings.gd`, `annex/Room.gd` | Completion toast states route release | Mandatory wing payoff (route release) not legible |
| `tests/Overhaul.gd` | `refinement_checks` (needs a Godot binary to run) | Regression coverage for the above |
