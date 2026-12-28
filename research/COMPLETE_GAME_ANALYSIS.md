# Complete game analysis and enjoyment audit (baseline: commit be408d2)

## 0. Method and limits
- Read in detail: player, enemy AI, senses, game state, main flow, interaction system, boss chamber, Overflow, Chapter 1, hazard loops of Press Line, Relay Gallery and finale. Chapters 2-5, Cistern, Lantern Street and the side rooms were **sampled** (objectives, spawns, key functions, README walkthrough), not read line by line.
- Ran the existing suites in Godot 4.4.1 headless, and a bot experiment (below).
- Rendering only works here on a software GPU with effects stripped, too slow to play. Visual judgements come from the repository's own screenshots. Sound was not heard.
- **Nobody has played this for this audit. All statements about feelings are predictions.**

## 1. Gameplay breakdown
Third-person adventure-horror. Loop: work order -> explore district -> use a tool or solve a site puzzle under environmental or creature pressure -> side wing releases the exit -> set piece -> next chapter.
Verbs: walk/run/crouch, dodge, wrench (swing, guard, parry), detachable hand, pressure hose, resonance tuner, sealant gun, thrown cans, helmet lamp, lockers, hold-interactions. Resources: 4 health (6 on Story), repair tape, sealant charges, brass fittings (5 upgrades). Optional: 18 keepsakes, 6 jobs. Stations save and rest; autosave and stage checkpoints; death reloads the checkpoint. Running order: Prologue, Ch1, Overflow, Ch2, Cistern, Ch3, Lantern Street, Ch4, Press Line, Ch5, Relay Gallery, Ch6 (Bell Chamber in chapter select / Ch5 flow).

## 2. Chapter by chapter
| Section | What the player does | Intended feeling | Assessment |
|---|---|---|---|
| Prologue | Hat, work order, lamp, hatch | Calm, humour | Good onboarding; guard/dodge taught long before use. |
| Ch1 | Hand, three valves, Pip, lights-out, manifold | Curiosity, first dread | Strong: new verb, rescue, horror beat. |
| Overflow | Climb a flooding shaft | Urgency | Strong change of rhythm; forgiving failure. |
| Ch2 | Hose, turbines, ragpicker, Float Works | Mastery, first threat | Selector backtracking may drag (hypothesis). First combat is here, and it was trivially solved. |
| Cistern | Water levels | Thought, awe | Good breather; memorial payoff. |
| Ch3 | Tuner, lurker, Listener crossing, vault | Paranoia | Best creature variety; several crossing methods. |
| Lantern Street | Fuses around a blind predator | Stealth tension | Clear rule, bell lures; might run long (hypothesis). |
| Ch4 | Sealant, three pipes, Vale, Lamp Ward | Unease, revelation | Long floor, many similar "go and hold" steps (hypothesis). |
| Press Line | Timed presses, rotten span | Physical skill | Readable lamps; a distinct identity. |
| Ch5 | Tags, three tasks, knucklers, Echo Archive | Climax of puzzle skill | Echo Archive is a peak. |
| Relay Gallery | Hand through electric strips | Focus | Hint arrives after two failures. |
| Ch6 / Bell Chamber / ending | Rescue Vale, stabilise, sweep; boss by sound | Compassion, triumph | Boss is the best system; relay panel is abstract. |

## 3. Mechanic by mechanic
| Mechanic | Works | Weak point |
|---|---|---|
| Movement | Fast acceleration, input buffering, i-frames | Run has no sensation beyond speed. |
| Wrench / guard / dodge | Anticipation then contact | **One action solved every ragpicker fight.** Parry and dodge had no payoff worth seeking. |
| Creature AI | Sight, hearing, memory, search, lockers: genuinely good | Clever perception, then a shallow resolution on contact. |
| Hand, hose, tuner, sealant, cans | Each attached to a real problem | Often a single scripted use per site. |
| Puzzles | Varied, mostly new decisions | Some are walk-and-hold. |
| Exploration | Keepsakes carry story | No count, so no sense of a set or of what was missed. |
| Economy | Permanent useful upgrades | The next affordable upgrade is only visible at a station. |
| Failure | Cheap and fair checkpoints | Death never said what happened. |
| UI | Cohesive, accessible; hold actions draw a fill bar | No major problem seen. |
| Feedback | Captions, positional sound | Hit = sound plus a small shake; a dispersed creature simply turned invisible. |
| Save system | Flag-based, versioned | No problem found. |

## 4. Emotional journey (predicted)
Ease (Prologue) -> curiosity (hand, Pip) -> dread (lights out) -> urgency (Overflow) -> threat (ragpicker) -> paranoia (lurker, Listener) -> unease (Vale) -> effort (Press) -> understanding (Ch5) -> compassion and release (Ch6, bell). The weak link was "threat": once the first blow lands for free, later creatures lose menace.

**Strongest:** lights-out, Overflow climb, lurker rising behind you, Echo Archive, Bell Chamber, sparing Vale, the writing (Dot, "handbook, page one").
**Likely weakest:** wrench fights, repeated travel in Ch2/Ch4, the final relay panel, silent jobs.

## 5. How the parts relate
Perception and level design create tension on approach; contact resolution deflated it. Jobs and side wings pay fittings; fittings buy upgrades; but without counts or a near goal the player cannot anticipate, so exploration rests on curiosity alone.

## 6. Verified problems
Evidence: **bot experiment** on the untouched build: a player who ignores all telegraphs and swings whenever a ragpicker is in range, 10 trials per mode in the Ch2 hall: **Standard 10/10 wins, 0 health lost, 2 swings; Night Shift identical.** (`godot/tests/Enjoyment.gd` repeats it.)

| # | Problem, where | Why it hurts (principle) | Severity / confidence | Change | Verification |
|---|---|---|---|---|---|
| V1 | Any blow staggers a chasing ragpicker 5 s; wrench reach 2.4 vs creature 1.35 (all ragpickers) | Dominant strategy (Schell), pattern solved (Koster) | Critical / high | Blows need an opening | Bot must take damage; a reading bot must win |
| V2 | Weak impact; dispersal = vanishing (all combat) | Response and polish (Swink) | High / high in code, felt effect unknown | Hit-stop, sparks, scraps, camera kick | Tests plus playtest |
| V3 | Death gives no cause (everywhere) | Learning after failure (Flow) | Medium / high | Cause and one-line counter | Test each cause |
| V4 | No keepsake counts or district summary | Collecting and anticipation (Dillon, Schell) | Medium / medium | Counts, shift report, next upgrade | Tests plus playtest |
| V5 | *(withdrawn)* I first read hold progress as a text bar; `PromptBar.gd` draws it as a fill bar. Not a problem. | - | - | - | - |
| V6 | Baseline suites already failing: Overhaul 6, UICheck 1, Cine timeout | Lost safety net | Medium / high | Diagnose | Suites |

## 7. Hypotheses needing playtests
Ch2 selector travel bores; Ch4 floor drags; Lantern Street overstays; Relay hint comes too late; combat rule is understood without reading the toast; Night Shift is fair with real hands; hit-stop feels weighty and not like a stutter.

## 8. Opportunities
Openings-based combat; impact feedback; death learning; visible collections; later (after playtests): paired creature encounters, shortening walk-and-hold chains, reworking the final panel.

## 9. Enjoyment audit, A-J (baseline, predicted, out of 10)
Core loop 7 · Game feel 5 · Mastery 4 · Flow/difficulty 5 · Curiosity 7 · Autonomy 6 · Emotion 7 · Variety/pacing 7 · Rewards 4 · Clarity/fairness 6.
Why would someone keep playing? The world, the writing, and a new verb or place each chapter. Why might they stop? Creatures stop being frightening, and optional effort is barely acknowledged.
