# Second enjoyment pass

Baseline: `f3b6879` (tip of `arena/85026586-game-skeleton-game`). Engine: Godot 4.4.1.

**No human has played this build. Nothing here shows the game is more fun.** "Verified" means read in code, run in tests or seen in a render. Every statement about how a player will feel is a prediction.

## 1. How this was assessed

Read in this pass: the earlier research reports, chapter build scripts (Prologue, 1-6), side wings, environmental scenes, enemy AI, combat, economy, journal map and panels. Sampled only (objectives, interactions, key functions): the Overflow, Cistern, Bell Chamber, Press Line, Relay Gallery and the three designed rooms.

The previous report said players would "notice the raised coats". **There were no raised coats.** `braced()` changed only the rule, and nothing on the model changed. This is the largest finding of this pass.

## 2. The five areas

| Area | What holds up | What remains weak |
|---|---|---|
| Exploration | Keepsakes and scenes carry real story; no marker clutter | The one in-world guide (Pip) was absent from Chapters 2-4; brass stops mattering early |
| Puzzles and interactions | Manifold, floats, lamp ward, echo archive ask for real thought | Finale relay printed its answer; optional jobs are one held button |
| Encounters | Four creature types with distinct rules; a strong boss | The openings rule was invisible and partly mis-taught; environment tools cluster in Ch2 |
| Pacing | New verb or place almost every chapter | Long selector walks in Ch2; thin finale errands |
| Progression | Upgrades change real numbers | All five are affordable by the end of Ch3 |

### Chapter by chapter

"Likely" marks a judgement no player has confirmed.

| Section | Repetition / low-decision stretch | Conclusion and difficulty | Missed opportunity |
|---|---|---|---|
| Prologue | Short errands, likely fine | Calm hatch descent | - |
| Ch1 | Three valves then pump, little repetition | Lights-out is a strong peak | Pip arrives late and then vanished |
| Overflow | Climb, optional bleed valves | Urgent; failure is forgiving | - |
| Ch2 | Selector round trips of 47-51 m each | Lift ride; first real combat | Combat teaching was wrong (fixed) |
| Cistern | Wheel, wait for water | Quiet memorial, likely a good breather | - |
| Ch3 | Three doors, then Listener crossing | Photograph reveal is strong | Pip absent (fixed) |
| Lantern Street | Three fuses, same shape each time (likely) | Clear rule | Fuses could differ |
| Ch4 | Long floor of go-and-hold steps (likely) | Vale scene | Orientation is a long listen |
| Press Line | Timed presses and span | Possible spike (untested) | - |
| Ch5 | Three tags, then three announced tasks | Knucklers, Listener, ragpicker together: hardest mix | Timeline puzzle gives away its first slot |
| Relay Gallery | Hand through strips | Hint after failures | - |
| Bell Chamber | Three distinct phases | Best encounter | - |
| Ch6 | Three errands in "any order" that did not matter | Choice is strong; relay before it was empty (fixed) | Task order now has one consequence |

## 3. The ten problems, ranked by expected effect on enjoyment

The ranking is a judgement: how often a player meets the problem x how much it hurts x confidence.

### 1. The openings rule could not be seen, and was mis-taught - IMPLEMENTED
- **Where:** every ragpicker (Ch2, Ch3 vault, Ch5).
- **Evidence:** `braced()` was referenced only inside `Enemy.gd`; no pose or mesh for it. Morrow's line at the first ragpicker still said "One wrench hit staggers. A second disperses", false on Standard and Night Shift.
- **Harm:** hits fail for no visible reason, right after the game says they work. Reads as a broken wrench.
- **Research:** Koster (a pattern must be perceivable to be learned); Swink and MDA (the dynamic needs visible feedback); Flow (clear feedback).
- **Severity / confidence:** critical / high.
- **Solution:** coat collar bound to the rule, matching sounds and captions, corrected lines.
- **Test:** state-by-state checks; playtest question "why did that hit fail?".

### 2. Exploration's guide disappeared after Chapter 1 - IMPLEMENTED
- **Where:** `pip_spot` was called only in Ch1, Ch5, Ch6.
- **Evidence:** the journal says Pip "squeaks when something lost is nearby", but he did not exist in Ch2-4. Where he did, he measured straight-line distance (through walls) and lerped through geometry.
- **Harm:** the promise breaks; 18 keepsakes and the scenes rely on wandering into them.
- **Research:** Schell (Lens of Curiosity, indirect control); SDT relatedness and autonomy; Four Keys, Easy Fun.
- **Severity / confidence:** high / high on the defect, medium on the effect.
- **Solution:** Pip follows into every district and leads along walkable routes.
- **Test:** routing, leash and threat checks; watch whether players follow him.

### 3. The finale relay needed no thought - IMPLEMENTED
- **Where:** Ch6 signal relay, `Menus.relay_panel`.
- **Evidence:** the panel printed "Target: Square / Fast / Medium" above three buttons labelled with those words.
- **Harm:** the last puzzle before the ending is copying text.
- **Research:** Koster (no pattern to learn); peak-end memory; Four Keys, Hard Fun.
- **Severity / confidence:** high / high.
- **Solution:** a coupled-coil deduction using the signal taught in Ch3.
- **Test:** exhaustive solution check; time to solve and number of wrong sends.

### 4. Brass runs out of meaning
- **Where:** economy across all chapters.
- **Evidence:** about 77 brass can be earned against 38 for all five upgrades; a thorough player has about 46 by the end of Ch3.
- **Harm:** later secrets and jobs pay a dead currency.
- **Research:** reward anticipation (Schell, Dillon); SDT competence.
- **Severity / confidence:** medium-high / high on the numbers.
- **Solution:** a late sink that changes play (for example a second tier for two existing upgrades). Avoid simply raising prices.
- **Test:** log brass and purchases per chapter in playtests.

### 5. Optional jobs are one interaction
- **Where:** `Level.job()`; five of six are a 1.2 s hold (Ch2 uses the hose).
- **Harm:** no decision, little payoff. **Research:** meaningful choice; SDT competence. **Severity / confidence:** medium / high.
- **Solution:** give each job a small diagnosis using the district's tool. **Test:** which jobs players recall unprompted.

### 6. Chapter 2 selector round trips
- **Where:** selector in the control gallery, turbines across the hall.
- **Evidence:** measured walking routes: selector to turbine 1, 2, 3 = 47, 50, 51 m (about 18 s walking each way). Presetting helps but is only suggested in objective text.
- **Harm:** early drag, where new players decide whether to continue. The ragpicker adds some tension.
- **Research:** Flow (pacing). **Severity / confidence:** medium / medium.
- **Solution:** a repeater wheel in the hall, unlocked after turbine 1. **Test:** time and complaints in Ch2.

### 7. Environmental combat options cluster in Chapter 2
- **Where:** the player-fired purge lever exists only in Ch2.
- **Harm:** later ragpickers offer fewer plans (cans, lockers, hose push remain). **Research:** MDA, Schell (meaningful choices). **Severity / confidence:** medium / medium.
- **Solution:** one reused hazard near the Ch3 vault and Ch5 ragpickers. **Test:** which answers players use per chapter.

### 8. Encounters barely evolve
- **Where:** the ragpicker is the same in Ch2, Ch3 and Ch5; usually fought alone.
- **Harm:** once learned, mastery has nowhere to go. **Research:** Koster, Flow. **Severity / confidence:** medium / medium.
- **Solution:** composed pairs, only after players prove they can read one. **Test:** deaths and boredom reports in Ch5.

### 9. Environmental scenes hand over their conclusion
- **Where:** `Vignettes.gd`; examining all scenes prints the conclusion.
- **Harm:** curiosity is collected rather than used. **Research:** Four Keys (Hard and Serious Fun). **Severity / confidence:** low-medium / medium.
- **Solution:** let the player choose between two conclusions, no penalty. **Test:** can players retell what a district was about?

### 10. The Chapter 5 timeline is nearly free
- **Where:** `Menus.timeline_panel`; six possible orders, and the error message states "The alarm came first."
- **Harm:** a story climax that trial and error solves. **Research:** Koster. **Severity / confidence:** low-medium / high.
- **Solution:** replace the giveaway with a clue pointing back to a tag's text. **Test:** attempts before success.

## 4. What was implemented, and before / after

These three were chosen because one breaks the game's most repeated risky moment, one affects discovery in every chapter, and one sits at the end that players remember. Brass, jobs and Ch2 walking are real, but need player data before retuning.

### A. Visible openings
| Before | After |
|---|---|
| A ragpicker looked identical whether a hit would work or not | Coats stand up around its head (only the eyes show) while a blow would be swallowed, and hang open otherwise |
| No sound or caption for the change | Creak and caption as they close; a scuff and caption as they open |
| First-encounter dialogue stated the old rule | Dialogue states the real rule; Story keeps the old line, which is true there |
| One teaching toast, once | A reminder also on every third swallowed blow |

Combat numbers are unchanged. New: `actors/Coats.gd`. The first version of the flaps looked like flat cardboard in a render and was rebuilt as ragged strips.

### B. Pip as a guide
| Before | After |
|---|---|
| Present in Ch1, Ch5, Ch6 | Every grid district once rescued |
| Straight-line sensing, moved through walls | Walking routes only (16 m), along floor |
| Keepsakes only | Keepsakes and unread scenes |
| Waited at his spot until left behind, then drifted after Morrow | Runs ahead at most 7 m, waits, calls at most three times per find |
| Petting: a squeak | Petting: searches the whole district for 20 s, or says why it cannot |

He stays close while anything is hunting. No map markers. Not in the free-form set pieces. New: `actors/PipGuide.gd`.

### C. The finale relay
| Before | After |
|---|---|
| Three settings, answer printed | Three coils: A turns LOW+MIDDLE, B turns MIDDLE+HIGH, C turns HIGH |
| Unconnected to anything learned | Target is the Ch3 inspection-office signal (low steady, middle pulsing, high silent) |
| 27 guesses, or just read | Exactly one coil combination; hammering one coil never solves it |
| No help needed | First wrong send nudges; second shows the training card; Story shows it at once |
| Order of Ch6 tasks irrelevant | Solving it adds 3 s between sweeps, so doing it first is a real choice |
| "Signal matched" | A short line: the city's song comes through in tune |

The sweep is still held while the panel is open. Chapter-select players never heard the Ch3 message, which is why the hint ladder exists. New: `levels/RelayRules.gd`.

## 5. Test results (Godot 4.4.1, headless, `--fixed-fps 60`)

| Suite | Baseline `f3b6879` | This branch |
|---|---|---|
| Playthrough | 501-502 steps, 0 failures | 502-503, 0 |
| Systems | 43, 0 | 43, 0 |
| Expansion | 105, 0 | 105, 0 |
| SetPieces | 208, 0 | 208, 0 |
| Wings2 | 105, 0 | 105, 0 |
| Combat | 81, 0 | 81, 0 |
| Overhaul | 59, 0 | 59, 0 |
| Enjoyment | 43, 0 | 43, 0 |
| UICheck | 213, **1 failure** | 213, **the same 1** (mouse click at UI scale 1.2) |
| Pass2 (new) | - | 68, 0 (three consecutive runs) |

No `SCRIPT ERROR` in any log. The suites were also run on a clean clone of the code commit. The Playthrough step count varies by one between runs on both builds. `Cine` and the screenshot tools were not run.

One existing test was edited: `Playthrough` pressed the old relay buttons and now presses the coils (one extra step). Its assertion that the relay is solved is unchanged. No test was removed.

**Save compatibility:** format and `LAYOUT_VERSION` unchanged. One new optional flag (`pip_led`). A save file written without the new flags loads and Pip appears; a file produced by an actual older build was not tried.

**Visual inspection** (software OpenGL, Compatibility renderer): ragpicker coats up and down, front and side, on a plain lit test stage, not in a level; the relay panel at 1280x720, including 1.25 interface scale, where the first layout would have been clipped and was compacted. Pip's movement was checked numerically, not watched.

## 6. Remaining risks

- The coats may be hard to see in dark water or from behind, or look unlike cloth in the Forward+ renderer and real lighting.
- Coats close about 0.2 s after the rule changes; a swing in that instant can still feel unfair.
- Pip may make discovery too easy, or be read as an objective arrow. If so, shorten the 16 m range or make him lead only when petted.
- Pip may clip through props or doors visually; routes follow the floor grid, not every prop.
- The relay may stall players who dislike logic at an emotional moment. The hint ladder gives the target, not the coil presses.
- The longer sweep gap makes Ch6 slightly easier after the relay.
- Rule fairness with real hands on Night Shift is still unknown.
- Not checked: gamepad focus on the new button rows, exported builds, audio by ear.

## 7. First-time player protocol

**Who:** 5-8 people who have not seen the game; mix action and puzzle habits. Include one on a gamepad.

**Setup:** Standard difficulty, default settings. Record screen and voice. Ask them to think aloud. Do not explain anything; help only after 5 minutes stuck, and note it. Session A: Prologue to end of Ch3. Session B: chapter-select into Ch6 (and, for at least two people, a full run that arrives there naturally).

| Question | Observe | Worry if |
|---|---|---|
| Is the coat rule read? | Swings at raised coats after the first deflection; their own explanation afterwards | Most still swing on sight after 3 encounters, or cannot say why a hit failed |
| Is the opening found? | First successful method; deaths per ragpicker | 3+ deaths at the first one |
| Do they use Pip? | Follows, ignores, pets; remarks | Nobody follows, or they only follow him and stop looking |
| Is Pip annoying? | Comments on squeaks or blocking prompts | Any repeated complaint |
| Is the relay thought through? | Time, wrong sends, random pressing | Over 4 minutes, or solved purely by cycling |
| Is Ch2 a drag? | Time in Ch2; sighs, "again?" | Voiced by 3 or more |
| Does effort pay? | Brass spent by chapter; "what do you want next?" | Nothing wanted after Ch3 |

**Afterwards:** "What do you remember most?", "Where were you bored?", "Where did something feel unfair?", "Would you play the next chapter now?" (and see whether they do).

With 5-8 people this finds large problems. It cannot measure how much enjoyment changed; that needs the old and new builds compared across more players.
