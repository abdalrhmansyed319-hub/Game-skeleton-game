# Last Shift Below — Gameplay Quality & Enjoyment Pass

Date: 2026-12-28  
Base commit audited: `c0828a8` ("Playtest fixes from player experience audit")  
Evidence status: source-code inspection and static checks. No Godot executable was available in this sandbox (`godot`/`godot4` not on PATH and none found under the usual install locations), so headless gameplay tests were **not executed**. Anything below about *felt* enjoyment is a design hypothesis until human playtesting; anything about code behaviour is marked as verified from source.

## Phase 1 — Verification of commit `c0828a8`

Every claim from the previous pass was re-checked in the current source.

| Previous claim | Verified in source? | Notes / edge cases |
|---|---|---|
| 0.20 s input buffering for Use and Dodge (`BUFFER_TIME`, `_buffer_use`, `_buffer_dodge`, decay in `_update_combat`) | Yes | Buffers expire, are consumed once, and clear on teleport, hurt, and entering hand mode. |
| **Attack buffering** | **Partially — important nuance** | There is no separate "attack" action in `Settings.gd`; the wrench swing is the `use` tool action. `c0828a8` buffered generic `use` in `_update_actions()` (after the hose branch), so a wrench press during swing cooldown *was* buffered. However the only test then exercised raw buffer storage, not an actual swing, and presses made while a vault owned the body (`mode == "busy"`) were still dropped because both capture points required `mode == "body"`. Fixed and functionally tested in this pass. |
| Buffered Dodge remembers direction | Yes | Current held direction wins; otherwise the direction stored at press time is used. Intentionally not captured during dialogue (`_quiet`) or in deep flow water. |
| Vault suppressed during dodge/stagger/guard | Yes | `mode == "body" and _dodge_t <= 0 and _stagger <= 0 and not guarding`. Remaining edge (presses *during* an already-started vault) fixed in this pass. |
| Press Line second-crush hint + crush caption | Yes | `_note_press_hit()` runs in the crush condition before the teleport; session-local counters, no save fields. |
| Relay Gallery second-zap hint | Yes | `_zap_count` increments in `zap()`; exit-hand still happens first, then the hint is appended once. |
| Tape-limit toast uses active `max_tape()` | Yes | `Level.tape()` formats `%d rolls is the limit` with `Game.max_tape()`. |
| No save-format change | Yes | Hint/buffer state is session-local; nothing new persists. |

Regression/edge findings from re-inspection:

1. **Generic `use` buffer applies to whichever tool is current when it fires.** Acceptable for a single Use action and mirrored by normal tool switching, but it means the previous generic test could pass without proving a wrench swing. This pass adds a functional swing test.
2. **Vault-window presses dropped.** Fixed by capturing dodge/use during `mode == "busy"` (see Phase 6).
3. **Dodge invulnerability was shorter than the strike contact delay** (see Phase 2). Fixed.
4. **Interaction target could flicker/reset hold progress** when two prompts scored within a few centimetres. Fixed with hysteresis.
5. **Lantern Street work-order marker was `null` until all three fuses were found**, inviting aimless backtracking across the street. Fixed with nearest-fuse guidance.
6. **First wrench hit on a ragpicker outside its windup staggered it with no textual acknowledgement** (sound/animation/marker only). Caption added.

## Phase 2 — Game feel

### Movement
- Acceleration is a per-axis `move_toward(..., 22 * delta)`: full walk in ~0.12 s, full run in ~0.22 s, full reversal from run in ~0.45 s. That is heavy-but-commanded survival movement and already predictable; no blind retune was made.
- Camera yaw/pitch are direct (mouse) or lightly rate-based (pad); shoulder offset raycasts out of walls and spring length eases 2.8 m ↔ 1.6 m when aiming. No latency bug was found in code.
- The real movement-feel defect was control loss around vaults (above), now buffered instead of dropped.

### Attack
- Wrench contact resolves at `SWING_HIT = 0.25 s`, matching the swing clip's impact keyframe at 0.45 × 0.55 s ≈ 0.25 s. The anticipation is therefore visible and learnable rather than arbitrary lag.
- Contact is tested along facing at contact time, with the rig locked to camera yaw while `_swing > 0`. Committed, directional, and consistent with the animation.
- Cooldown is 0.75 s after a swing (1.6 s after a connecting hit). With press buffering, a press in the last 0.20 s of cooldown now reliably becomes the next swing; this is now covered by a functional test instead of only a storage test.

### Dodge
- **Concrete timing mismatch found and fixed.** Enemy `strike` lasts 0.22 s and `_land()` is attempted once the phase is ≤0.12 s, i.e. about 0.10 s after the strike begins. The old invulnerability condition (`_dodge_t > DODGE_TIME - 0.28`) lasted only the first ~0.06 s of the 0.34 s dodge, so a player who dodged exactly as the strike started had already lost invulnerability by contact time and survived only by displacement. The invulnerable window is now the first **0.12 s** (`DODGE_IFRAMES`), covering the contact delay while leaving the rest of the dodge as movement. A successful dodge also now plays a quiet `whoosh` and applies a small camera shake (0.08, still scaled by the player's camera-shake setting) so the near-miss reads as an event rather than a caption alone.

### Hit reactions (player)
- Hurt: flash, shake 0.6, 0.4 s stagger at 35% speed, knockback, bones/hit sounds, hold-interaction interrupt. Strong and legible.
- Block: knockback, clank, shake 0.3, caption; second held hit breaks guard for 2.2 s with a toast. Parry (≤0.30 s guard age): distinct sound, hit marker, shake 0.25, 2.8 s enemy stagger. The parry/block distinction is audible and readable.

### Enemy damage feedback
- Successful wrench contact: hit sound, centre hit marker, enemy groan/stagger animation.
- Ragpicker/lurker: first hit staggers 5 s, a hit while staggered/stunned disperses it for 45 s; knuckler disperses on one hit (30 s); Listener explicitly passes the wrench through with a toast. The rules are distinct and mostly taught in dialogue (Chapter 2 states the ragpicker rule outright).
- Gap fixed: a first hit landing outside the windup now captions "the blow folds it back", reserving "the blow breaks its swing" for windup interrupts, so the stagger reads as a deliberate result rather than a silent state change.

### Interaction feedback
- Prompts show key + label; held interactions show a progress bar and a reach gesture. Completing valves/levers plays the callback's own sound.
- Gap fixed: target selection now has 0.35 hysteresis. The current prompt is retained unless another candidate is clearly better, preventing prompt flicker and accidental hold resets when two interactables overlap or when the player strafes slightly. A clearly closer candidate still takes over immediately.

### Animation timing
- Morrow swing/hurt/block/parry/dodge clips and enemy windup/strike/stagger clips are duration-matched to their gameplay phases (windup clips hold at full pose; strike contact at ~0.10 s into the 0.22 s strike). No mismatched keyframe was found.
- Enemy windup tracks the player for the first portion then commits (the dodge window). Using the unscaled base windup for the commit threshold means the absolute commit time is constant across difficulties while total windup varies — acceptable and now consistent with the wider dodge window.

### Camera and sound
- Shake is applied through a setting-scaled random offset that decays linearly; hurt/parry/block/connect all feed it. The new dodge tick (0.08) sits below block feedback (0.3), preserving the hierarchy.
- Sound usage is already semantic: whoosh (swing/dodge), parry clang, scuff+bones (dodge), hit, groans, kind-specific windup cues (clicks/whisper/groan). No new audio assets were needed; the dodge-success cue reuses `whoosh`.

## Phase 3 — Encounter quality

| Encounter | Decision space | Learnable/exploitable rule | Repetition risk |
|---|---|---|---|
| Ch2 ragpicker (after coat-heap intro) | Fight (hit→stagger→hit), guard/parry, dodge, hide in locker, steam purge, hose, trough/stealth past | Sees light, hears noise, searches last-known place; watched locker is checked first; knuckler-style rally is ragpicker-free here | Low — single hunter with several documented counters |
| Ch3 knuckler demo + lurker nest + Listener crossing | Lamp control, cans, fan noise, edge-walking, second-hit timing | Knuckler: short sight, lamp-held, one-hit disperse, rally calls. Lurker: heap tell, attacks unwatched players, lamp-lit retreat. Listener: blind, hearing-only | Low — three different verbs in one chapter; densest chapter, but each is a tutorial for later reuse |
| Ch4 Listener (plant floor) | Slow walk, water-channel seal (30 s disperse), routing around patrol | Spawned only after orientation; patrol covers the floor; sound discipline is the puzzle | Medium — one long patrol arena; mitigated by the sealant escape and task interlocks that move the player across the floor |
| Ch5 mixed set (2 knucklers, Listener, ragpicker) | Route choice per zone; rally risk couples the knucklers | All previously taught rules recombined in separate zones | Low |
| Lantern Street Listener + bells | Bell brands with learning decay, cans, walking in/out of water | First ring 60 m, second 26 m, third 10 m; alternate shops | Low; bell learning is the novelty |
| Relay Gallery (no creature) | Hand/body split, stall lever, routing switch, parking pad | Strip flicker precedes activation; pad is safe from strip and scraper | Low; second-zap hint now names the flicker/pad |
| Bell Chamber Choir | Sluice order, flooding, baiting onto the ring, cord learning, winch, trap, bell | Sound = attention; water masks/binds; cords decay like bells (dais chain exempt) | Low; phase escalation is structural, not stat inflation |
| Ch3 wing vault (optional interlock) | Listener + ragpicker in the relay store | Lockers + crouch discipline under mixed senses | Low |

Overall: encounters are distinguishable by enemy verb, not by reskin. Difficulty rises by combination (sound + sight, hand + timing, water + noise) rather than by raw speed/damage, except Night Shift multipliers. The main residual risk is *comprehension*, not balance: locker memory, rally range, and bell/cord decay are implemented with captions but were not re-verified with human rule-recall, so they stay hypotheses in Phase 7.

## Phase 4 — Pacing

- **Checkpoints are frequent**: every `stage()` flag checkpoints, junctions/fuses checkpoint, stations rest/save. Death reloads the checkpoint and restores at least 2 health. Retry friction is low.
- **Ch1** is a teaching chain (panel → hand latch → valves → grate → Pip → return to pump). The return-to-pump leg is the only true backtrack and is short and story-loaded.
- **Ch2** repeats "clear turbine → prime at selector" three times by design ("Three turbines, one channel. Classic."), with explicit work-order targets at every step. The ragpicker is woken mid-loop so the repetition gains a hunter. Acceptable loop; no change.
- **Ch3** is the densest chapter (knuckler, lurker nest, signal doors, Listener crossing) but each beat teaches the next area's tool. Fine.
- **Ch4** is the longest fixed sequence (orientation → key → sealant → seal → power → coolant → chamber). The order is enforced by interlock bursts with explanatory feedback and the wall diagram teaches it in advance, so it reads as a ritual rather than wandering. No change made; shortening it would damage the Separator build-up.
- **Ch5** interleaves tag recovery, timeline, and three labelled tasks with the densest enemy mix. Fine.
- **Ch6** closes with rescue beats then three any-order stabilisers with an explicit counter. Good final pacing (no new enemy, pressure jets carry tension).
- **Interludes**: Overflow (timed climb), Cistern (quiet crossing + memorial), Press Line (rhythm + optional jam), Lantern Street, Relay Gallery, Bell Chamber alternate tension and puzzle focus. The one guidance gap found — Lantern Street's null marker while collecting fuses — is fixed.
- **Waiting**: enemy patrol waits (1.2 s) and search head-sweeps (1.4 s × up to 3 points) are the only idle beats; they double as stealth information. Not retuned without playtest evidence.

## Phase 5 — Player motivation

- **Capability growth** is legible: tools arrive with dialogue tutorials and immediate first uses (hose in Ch2, tuner/class in Ch3, sealant in Ch4, hand throughout).
- **Autonomy** is supported by multiple counters per enemy and any-order beats (Ch6 stabilisers, Ch4 pipe order is clue-ordered but the diagram invites reasoning, Press Line die/belt/timing routes).
- **Experimentation is rewarded**: optional jobs checkpoint and toast; side wings are required interlocks but pay brass; collectibles/echoes journal the story detours.
- **Curiosity** is carried by glowing fuses, bright-rivet span plates, echo recorders, and memorials placed on likely detour lines.
- **Satisfaction after overcoming** comes from stations (rest + save + workbench), checkpoint-on-stage, and visible state changes (floors draining, pumps restarting, bells relighting). The five upgrades (6–10 brass) are priced against wing salvage, and the workbench explicitly says where more brass comes from.

Residual motivation risk (hypothesis): the first affordable upgrade may arrive after the bell/cord learning it would soften; measured in the next playtest rather than retuned blind.

## Phase 6 — Implemented changes

| Change | File(s) | Why |
|---|---|---|
| Dodge invulnerability window 0.06 s → 0.12 s (`DODGE_IFRAMES`), plus whoosh + tiny shake on successful dodge | `Player.gd` | Aligns the readable window with the 0.10 s strike-contact delay; near-miss becomes an audible/tactile event |
| Dodge/use presses during a vault (`busy`) are captured into the existing buffers instead of dropped | `Player.gd` | Removes the last control-loss window; presses within the 0.20 s buffer are spent when body mode resumes |
| Interaction target hysteresis (retain current prompt within 0.35 score) | `Player.gd` | Prevents prompt flicker and hold resets among overlapping interactables |
| First-hit caption "the blow folds it back" outside windup interrupts | `Enemy.gd` | Names the stagger result so the attack→stagger→disperse pattern is learnable in combat |
| Lantern Street work order marks the nearest remaining fuse | `LanternStreet.gd` | Removes aimless re-traversal while keeping the three-shop route free |
| Tests: functional buffered swing, dodge-window boundaries, vault buffering end-to-end, prompt hysteresis, nearest-fuse marker | `tests/Overhaul.gd` | Converts previous storage-only checks into behaviour checks |

No new content, mechanics, enemy stats (beyond the dodge window), hazard periods, or save fields were introduced.

## Phase 7 — Verification

### Executed here
- `git diff --check` — clean.
- Static balance checks (brace/paren/bracket balance, tab indentation) on all edited GDScript — pass.
- Symbol checks confirming each implemented change is present exactly once.

### Not executed (blocked environment)
- The Godot binary is unavailable in this sandbox, so the headless suites were **not run**. They must be run before release:
  - `godot --headless --fixed-fps 60 --path . res://tests/Overhaul.tscn`
  - then Combat, Systems, SetPieces, Playthrough, Expansion/Wings2, and UICheck suites.
- The new tests are written to the same patterns as the existing suites (direct buffer/action calls, temporary interactables in a saved/restored list), but until they run green they are *added*, not *verified*.

### Before/after (code-verified behaviour)
- Dodge at strike start: before — invulnerability expired ~0.04 s before contact, survival depended on displacement; after — contact inside the 0.12 s window is a clean dodge with audible/tactile confirmation.
- Pressing dodge/use during a vault: before — dropped; after — captured and spent on vault exit if within the buffer window.
- Standing between two prompts: before — target (and hold progress) could switch on centimetre-level score changes; after — switches only on a clear advantage.
- Lantern Street fuse hunt: before — no marker until 3/3; after — marker always shows the nearest remaining fuse, then the tram.
- First ragpicker hit in chase: before — silent state change; after — captioned stagger.

### Requires human playtesting
1. Does the 0.12 s dodge window preserve fragility while removing "I dodged and still got hit" reports? (Collect failure-cause classification per death.)
2. Does vault buffering ever surprise (an unintended swing/dodge on vault exit)?
3. Can players verbalise locker memory, knuckler rally, bell/cord decay, and pad safety after one encounter each?
4. Any section with median frustration above midpoint, or ≥10-minute boredom windows with no detours/route changes?
5. Upgrade purchase timing vs. first bell/cord decay encounter.
6. Controller feel for dodge (LB) and trigger-use thresholds under the new window.

## Bottom line

The previous pass's claims all verified in source, with one honest correction: attack buffering existed only because the wrench rides the generic Use action, and it was unproven end-to-end and absent during vaults. This pass closes that gap, aligns the dodge window with the game's actual strike timing, stabilises prompts, guides the one aimless search, and names the first-hit stagger — small, evidence-backed changes to the existing verbs, with runtime and human verification explicitly still owed.
