# LAST SHIFT BELOW — First-Time Player Full Playthrough & Completeness Audit

## Executive status

**Actual graphical playthrough completed: NO.**  
**Endings reached by playing: 0 of 3.**  
**Verified playable completion by a human-like session in this environment: 0%.**

This audit attempted to start as a clean first-time player, but the sandbox could not launch the game through a graphical interface: no Godot binary was installed or obtainable, `DISPLAY` was unset, and no Xvfb/xdotool-style interaction tools were present. I therefore do **not** claim a human playthrough, do not invent playtime, and do not treat automated suites or source inspection as player experience.

What was completed instead:

- a read-only export and static/progression trace of the requested target build;
- syntax and consistency checks that can run without the engine;
- a chapter-by-chapter comprehension audit based on player-facing objectives/dialogue/hints and the code paths behind them;
- a separation of (a) confirmed static/document defects, (b) unproven risks, and (c) prior integration evidence that was **not** rerun here.

No game code was changed during this audit phase.

---

## 1. Testing environment and build used

| Item | Value |
|---|---|
| Audit target requested | `release/integration-candidate` |
| Target commit audited | `53b73e054a316947ab102bec57997eaf73d8fdce` (`docs: correct base branch commit count`) |
| How target was obtained | Read-only `git archive origin/release/integration-candidate godot research` exported to `/tmp/lsb-release-audit` for inspection; the branch was not checked out or modified. |
| Relationship to session branch | `origin/release/integration-candidate` is a descendant of `origin/arena/85026586-game-skeleton-game` at `f3b6879`; it adds the second enjoyment pass and adaptive-graphics/perf integration. |
| Deliverable branch note | This Arena session is bound to `arena/85026586-game-skeleton-game`, so this report is delivered there. I did not switch to, create, or push `release/integration-candidate`, and I did not merge into `main`. |
| Project | `Last Shift Below`, Godot `4.4`, `config/version="1.0.1"`, main scene `res://scenes/Main.tscn`, viewport 1600×900, Forward+ feature flag in `project.godot`. |
| Sandbox OS | Linux `e2b.local` x86_64, kernel `6.1.158+`, 2 cores, 3.8 GiB RAM. |
| Display/input environment | `DISPLAY` unset; `godot` not found; `Xvfb` not found; `xdotool` not found. |
| Engine acquisition attempt | Official Godot 4.4.1 Linux x86_64 zip download from GitHub failed in this sandbox: `curl: (35) OpenSSL SSL_connect: SSL_ERROR_SYSCALL` while connecting to `release-assets.githubusercontent.com:443`. |
| Static checks executed here | `gdparse` (gdtoolkit 4.8.0) over all release-snapshot `.gd` files: **pass**. Literal `res://` target scan: **0 missing**. Settings keys used via `Settings.get_v(...)`: **0 undefined**. Custom input actions used: **0 undefined**. Enemy spawn kinds: subset of `Enemy.STATS`. TODO/FIXME gameplay scan: no gameplay placeholders found (only a UI `placeholder_text` property). |

### Prior evidence found in the target tree — not rerun here

`godot/docs/RELEASE_INTEGRATION.md` in the target snapshot reports a different sandbox verification: 12 headless suites / 1915 checks with 0 failures, Linux packages under OpenGL and Forward+ (Mesa), a Windows package under Wine/OpenGL, save/settings compatibility fixtures, and menu/location/ending checks. It also states the limits clearly: software GPU only, High/Ultra ran out of memory in that sandbox, Forward+ occlusion incomplete, no real Windows run, and **no human playthrough with enemies active, audio, keyboard/mouse, or gamepad**. I treated that document as prior integration evidence, not as my playthrough.

---

## 2. Was actual graphical gameplay possible?

**No.**

Attempted launch path:

1. Looked for an installed Godot binary (`godot`, `godot4`, `godot-headless`) — none found.
2. Attempted to download the official Godot 4.4.1 Linux build from GitHub — failed with the same sandbox TLS error to the GitHub release-asset host shown above.
3. Checked for a virtual display/input stack (`Xvfb`, `xdotool`, `DISPLAY`, X11 socket) — none available.

Because the real game could not be launched through a graphical player interface, I did not:

- start a clean new game;
- use keyboard/mouse/gamepad in the actual UI;
- see rendering, lighting, animation readability, particles, or performance on a GPU;
- hear audio cues, captions in context, alarms, or music/silence balance;
- solve puzzles “blind” as a first-time player;
- die, recover, miss objectives, or reach an ending through play.

All chapter findings below are therefore labelled as **static trace / inference**, not observed play.

---

## 3. Timestamps and playtime

The requested “new game start → ending” interval does not exist because no graphical new game was started.

| Clock | Value |
|---|---|
| Audit environment checks started (sandbox clock) | `2026-12-29T13:41:23Z` |
| Audit environment checks ended (sandbox clock) | `2026-12-29T13:42:42Z` |
| Report compilation | Immediately after the checks above |
| New-game start timestamp | **Not applicable — no graphical session started** |
| Ending-reached timestamp | **Not applicable — no ending reached by play** |

| Playtime measure | Result |
|---|---|
| Total active gameplay time | **0:00 measured in a graphical session** (no session ran) |
| Total elapsed time from new game to ending | **Undefined / not measurable** (no start and no ending in play) |
| Time in menus/reading as a player | Not measured |
| Time lost to confusion/getting stuck as a player | Not measured |
| Estimate substituted from code/design docs | **None.** Earlier duration figures in design documents are explicitly unmeasured estimates and were not converted into “actual playtime.” |

### Chapter-by-chapter playtime

All entries are **not measured** because no chapter was entered through the player interface.

| # | Location | Active playtime | Elapsed location time | Graphically visited? |
|---:|---|---|---|---|
| 1 | Prologue: The Shift Begins | Not measured | Not measured | No |
| 2 | Chapter 1: Routine Blockage | Not measured | Not measured | No |
| 3 | Interlude i1: The Overflow | Not measured | Not measured | No |
| 4 | Chapter 2: Water Has a Way | Not measured | Not measured | No |
| 5 | Interlude i2: The Great Cistern | Not measured | Not measured | No |
| 6 | Chapter 3: The City We Forgot | Not measured | Not measured | No |
| 7 | Interlude i4: Lantern Street | Not measured | Not measured | No |
| 8 | Chapter 4: The Quiet Plant | Not measured | Not measured | No |
| 9 | Interlude i3: The Press Line | Not measured | Not measured | No |
| 10 | Chapter 5: The Thing Beneath the City | Not measured | Not measured | No |
| 11 | Interlude i5: The Relay Gallery | Not measured | Not measured | No |
| 12 | Boss b1: The Bell Chamber | Not measured | Not measured | No |
| 13 | Chapter 6: What We Keep | Not measured | Not measured | No |

---

## 4. Route statically traced (not played)

The intended route was traced through `Main.next_level()`, `Game.INTERLUDES`, set-piece `finish()`/`next_chapter`, level `refresh()` objectives, exit conditions, and the Ch6 choice code. The title backdrop is not counted as a gameplay location.

| Order | Location | Intended player-facing path (static trace) | Major mechanics / threats | Exit / transition statically verified |
|---:|---|---|---|---|
| 1 | Prologue — surface depot | Locker → work order → lamp test in dark storage → crank sewer hatch → descend. Gear pickup dialogue teaches lamp, journal, look, guard, dodge, and the ragpicker “coats up” rule. | Walking, interact prompts, lamp toggle; no creature yet. | Descend only after `hatch_open`; `next_level("ch1")`. |
| 2 | Ch1 — Routine Blockage | Inspect Pump 3 → hand through port → latch → look in panel → close A / open B / open C → hand-open grate → rescue Pip → restart Pump 3 → broken gate. | Detached hand, valves/gauges, steam/fan hazards, lights-out priority change. Pip becomes guide. | Exit calls `next_level("ch2")`; routing inserts Overflow first. |
| 3 | i1 — The Overflow | Timed climb out of a flooding surge shaft; bridge crank, grating, bleed valves. | Rising water; reload resumes with water safely below last landing reached. | Set-piece `finish()` → Ch2. |
| 4 | Ch2 — Water Has a Way | Hose → clear/prime Turbine 1 → coupling for Turbine 2 → breaker/reset Turbine 3 → channel selector presets → console → lift. Coat-heap intro warns about ragpicker, locker, purge lever, hose push. | Pressure hose, channel selector, electric puddle, first ragpicker. Float Works wing is mandatory before onward routing if attempted early. | Lift exit → `next_level("ch3")`; routing inserts Cistern first. |
| 5 | i2 — The Great Cistern | Set sluice water levels; pontoons ride the water; fill/drain to cross and reveal memorial layer. | Water-height puzzle; low-water discovery flagged once. | Set-piece finish → Ch3. |
| 6 | Ch3 — The City We Forgot | Search office for tuner → signal-box doors → continue through true door B → fan/photo interaction → Listener crossing → tram tunnel. | Resonance tuner, speaker-pattern deduction, knucklers behind wrong-door route, lurker nest spawn in code, Listener hearing stealth. Relay-store wing mandatory. | Tram exit → `next_level("ch4")`; routing inserts Lantern Street first. |
| 7 | i4 — Lantern Street | Find three tram fuses in alleys; bells can lure the Listener; avoid standing water noise. | Blind Listener, wet-step noise, distraction bells. | Set-piece finish → Ch4. |
| 8 | Ch4 — The Quiet Plant | Orientation recording → hand duct key → breach kit/sealant → white pipe → red power off → blue coolant closed → chamber → meet Vale → ladder. | Sealant gun, hand retrieval, Listener patrol, west water channel disperse hint. Lamp Ward wing mandatory. | Ladder exit → `next_level("ch5")`; routing inserts Press Line first. |
| 9 | i3 — The Press Line | Cross belt/press line and span; die block can jam third press; belt can reverse; brake stops line behind player. | Timed presses, red-lamp telegraphs, belt movement, bright-riveted span plates. | Set-piece finish → Ch5. |
| 10 | Ch5 — The Thing Beneath the City | Recover 3 maintenance tags → timeline panel → valve raises walkway → hand releases ladder → seal ruptured pipe → central console. | Knucklers, Listener, ragpicker in the hardest mixed chapter; timeline ordering. Echo Archive wing mandatory. | Console → `next_level("ch6")`; routing inserts Relay Gallery first. |
| 11 | i5 — The Relay Gallery | Send hand through hatch; throw relays A/B/C while avoiding strips/scraper; insulated pad and route switch help. | Hand-only timing, powered strips, scraper, stall from Morrow’s side. | Exit requires `i5_c`; set-piece `next_chapter = "b1"` → Bell Chamber. |
| 12 | b1 — The Bell Chamber | Open west/east sluices → bait Choir onto brass ring and pull release/trap → north sluice re-wind → bait again → strike bell → reservoir door. | Choir boss hunts by ear; noise discipline, falling-water cover, ring danger. | Exit requires `b1_rung`; finish → Ch6. |
| 13 | Ch6 — What We Keep | Release brace → lift → pull Vale clear → stabilise pressure/signal/barrier in any order → console → final talk → confirm one of three choices. | Sweep hazards, finale relay deduction, final choice with confirmation and a `final` save before choosing. | `end_game("return" | "preserve" | "purge")` → ending scene → epilogue cards → credits summary. |

### Mandatory wings / interlocks statically traced

Chapters 1–5 have side-wing interlocks (`wing_<id>`). If a player tries to leave a chapter forward before clearing the wing, `Main.next_level()` blocks the transition, Dot explains the interlock, the wing is marked, and the objective is reset to clearing it. This is a strong anti-softlock/progression safeguard on paper:

- Ch1: Lantern District Pressure manifold.
- Ch2: Float Works annex room.
- Ch3: Relay store vault.
- Ch4: Lamp Ward annex room.
- Ch5: Echo Archive annex room.

---

## 5. Major systems: tested vs traced vs untested

Legend: **Human** = actually used through the graphical interface in this audit. **Static** = traced in code/text or checked with non-engine scripts. **Prior** = reported in target-tree integration docs, not rerun here.

| System | Human test here | Static trace here | Prior evidence (not rerun) | Audit status |
|---|---|---|---|---|
| Title, Continue, New Shift, difficulty select | Not tested | Traced: Story/Standard/Night Shift descriptions; Continue uses auto checkpoint; new game warns it replaces Continue checkpoint and keeps “Previous shift”. | Integration doc reports menu/package checks. | **Untested by play; partly traced** |
| Chapter Select | Not tested | Traced in title/menus; intentionally bypasses natural order and grants expected kit by chapter. Not used for this audit’s “first-time” route. | Package checks reported. | **Untested; feature present** |
| Movement, camera look, shoulder swap | Not tested | Traced: WASD/arrows + left stick; mouse/right stick look; sensitivity/invert/shake settings exist. Prologue gear dialogue spells out look. | No human evidence in prior doc. | **Untested** |
| Run / crouch / noise discipline | Not tested | Traced in Player/Enemies: footsteps and actions emit noise; crouch quieter, run louder. Death hints and manual explain. | Bot/unit evidence in prior reports only. | **Untested by hands** |
| Dodge / guard / parry / wrench openings | Not tested | Traced: closed-coat ragpicker swallows blows on Standard/Night Shift; openings after unaware/missed/blocked/parried; Epilogue/manual/death hints state the rule; release adds visible `Coats` cues. | Prior bot results claimed; not rerun. Real readability unknown. | **High-value untested risk** |
| Input buffering / vault / stagger recovery | Not tested | Traced in Player: buffered dodge/use, vault suppression rules, dodge i-frames. | Overhaul suite exists; not rerun. | **Statically plausible; unplayed** |
| Detached hand mode | Not tested | Traced across Ch1/Ch4/Ch5/i5 and annex logic; recall key and hand-mode HUD exist. | Suites exist; not rerun. | **Untested by play** |
| Helmet lamp / lantern light rules | Not tested | Traced: lamp toggle taught in Prologue; Lamp Ward and knuckler/light interactions use lit-cell logic. | Not human-tested. | **Untested** |
| Tools: hose, tuner, sealant, cans | Not tested | Traced acquisition and uses; tuner visual bands setting; can pickup teach prompt exists. | Suites exist; not rerun. | **Untested by play** |
| Interact prompts / hold interactions | Not tested | Traced `Level.interact()` conditions/radii/holds; prompts are contextual and gated. | UICheck prior evidence not rerun. | **Untested** |
| Objective HUD, marker, journal/map, manual | Not tested | Traced: every level `refresh()` sets a work-order objective; marker can be disabled in settings; journal has field manual, supplies, keepsakes, echoes, map. | Prior UI checks not rerun. | **Strong on paper; unplayed** |
| Enemy senses/AI (ragpicker, knuckler, Listener, lurker) | Not tested | Traced spawn kinds and stats; hearing/sight/light/noise rules; lockers, cans, lamp, water, bells as counterplay. | Combat/Enjoyment/Pass2 suites reported by prior passes. | **Untested fairly/unfairly by a human** |
| Boss: Choir / Bell Chamber | Not tested | Traced phases, sluice order, trap/bait loop, bell strike, door condition. | Playthrough with enemies removed reported prior; boss feel unproven. | **Untested** |
| Hazards: steam, electric water, presses, falls, sweeps | Not tested | Traced telegraphs and death hints for steam/electric/press/fall/sweep/burst. | SetPieces suite reported prior. | **Untested** |
| Puzzles: valves/manifold, selector, signal doors, timeline, float/lamp/echo rooms | Not tested | Traced objectives and rules; annex rooms expose optional Dot radio hints after player asks. | Wings2/SetPieces reported prior. | **Solvability by a blind player unproven** |
| Pip guide (release second pass) | Not tested | Traced `PipGuide`: follows walkable routes, leads to nearby keepsakes/unread scenes, stays close under threat. | Prior pass claims numeric/render checks; movement not watched by a human. | **Promising; untested** |
| Collectibles / keepsakes (18) | Not tested | Count traced: 18 entries, 3 per district including Prologue; pickup toasts state district and total counts; journal records them. | Suites/fixtures prior. | **Not collected by play** |
| Environmental scenes / vignettes | Not tested | Traced per-district scenes and conclusions; examining all in a district prints a conclusion. | Not human-tested. | **Untested** |
| Optional jobs (6) | Not tested | Traced job table and completion rewards (+1 brass once); epilogues append completed-job lines. | Not human-tested. | **Untested; mostly hold interactions** |
| Brass / workbench / upgrades (5) | Not tested | Traced costs 8/10/6/6/8 = 38 total; effects change tape/charges/noise/lamp/time. Prior second-pass analysis estimates ~77 earnable, so currency saturates. | Economy analysis prior; purchases not human-tested here. | **Untested; saturation risk static** |
| Repair tape / healing | Not tested | Traced tape cap, heal action, station refill/restore. | Suites prior. | **Untested** |
| Checkpoints / auto-save / manual saves / final save | Not tested | Traced: `Level.stage()` and level start checkpoint to auto slot; death reloads auto with `keep_found`; Ch6 saves `final` before choice; credits can return to final decision. | SaveCompat fixtures + integration report prior; not rerun. | **Designed conservatively; unplayed** |
| Death recovery / death hints | Not tested | Traced cause-specific one-line hints for creatures/hazards; health restored to at least 2 after checkpoint reload. | Enjoyment suite prior. | **Unplayed** |
| Settings / accessibility | Not tested | Traced options: subtitles size/background, speaker names, sound captions, text-to-speech toggle, mouse/pad sensitivity, invert Y, camera shake, outlines, toggle/hold, nav assist, objective marker, tuner visual, high contrast, reduce motion, flash strength, UI scale, volumes. | UICheck prior; actual readability/motion comfort unproven. | **Broad on paper; untested** |
| Graphics presets / adaptive quality / perf overlay / launchers | Not tested | Traced presets, Auto/Custom, safe-settings revert logic, benchmark flags, launchers. Release doc says software/Mesa/Wine only; High/Ultra OOM in that sandbox. | Prior package evidence only. | **Real-hardware risk remains** |
| Keyboard + mouse | Not tested | Bindings traced in Settings defaults and README. | No human evidence. | **Untested** |
| Gamepad | Not tested | Defaults traced: left stick move, right stick look, triggers aim/use, bumpers dodge/skip, face buttons interact/heal/lamp/hand/crouch, Start/Back pause/journal. Tool direct-select keys are keyboard-only, but wheel/tool-next has a gamepad binding. | Prior docs explicitly say no human gamepad playthrough; new relay/coat UI focus not checked by hand. | **Bindings exist; usability unproven** |
| Audio cues / sound captions | Not tested | Captions/TTS settings traced; many `UI.caption()` cues exist. | Sound not heard in prior passes either. | **Untested** |
| Endings / credits | Not reached | Traced all three choices, confirmation, epilogue cards, credits summary, and return-to-final-decision flow. | Integration doc claims packages reached 3 endings; not rerun here. | **Reached by code trace only** |

---

## 6. Optional content tested

**Graphical optional-content completion: none.** I did not collect a keepsake, complete a job, buy an upgrade, enter a wing as a player, read a vignette in situ, pet/guide with Pip, or open a secret tin through the UI.

Static inventory traced in the target snapshot:

- **18 keepsakes**: three per district (Prologue, Ch1–Ch5; Ch6 has none in the table), each with name/description/echo or note.
- **6 optional maintenance jobs**: depot light, junction leak, turbine intake, tram signal, intercom, reservoir lamp. Completion pays +1 brass fitting once and appends an epilogue line.
- **5 mandatory chapter wings/interlocks** for Ch1–Ch5; three are designed annex rooms (Float Works Ch2, Lamp Ward Ch4, Echo Archive Ch5), the others are manifold/vault tasks inside the chapter.
- **3 annex secret tins** in the designed rooms, each +6 brass and a journal echo.
- **Environmental vignettes** in each chapter district; completing a district’s scenes records a conclusion.
- **5 upgrades** costing 38 brass total: lamp lens 8, soles 10, tank 6, pouch 6, grip 8.
- **Pip-guided discovery** in the release build: after rescue, Pip can lead toward nearby lost things/unread scenes; petting searches wider or explains why he cannot.
- **Chapter Select** and difficulty changes are player-facing features, but using them would violate this audit’s natural first-time route, so they were only traced, not used as a shortcut.

---

## 7. Endings actually reached

| Ending | Reached by graphical play here? | Statically traced path |
|---|---|---|
| Return the Memories | **No** | Ch6 console → final talk → choice → confirm → `end_game("return")` → sluice-opening ending scene → epilogue cards → credits summary. |
| Preserve the Undertone | **No** | Same path with `end_game("preserve")`; epilogue adds MEMORY INQUIRIES AND RETURNS office outcome. |
| Purge the Reservoir | **No** | Same path with `end_game("purge")` (default branch in epilogue/ending scene); epilogue returns to festival/locker imagery. |

Additional statically traced safeguard: choosing any ending first stores a `final` save at the decision point; the credits screen offers “Return to the final decision” via `load_slot("final")`. I did not execute that round-trip here.

---

## 8. Issues found

I separate **audit blockers** and **confirmed static/document defects** from **unproven player-experience risks**. Nothing below is presented as an observed in-game bug unless it says “confirmed statically.”

### 8.1 Audit blockers and confirmed static/document defects

#### A1 — CRITICAL audit blocker: graphical build could not be launched in this environment
- **Chapter/location:** Global / test environment.
- **Expected:** Launch the actual game from a clean new game and play through the player-facing interface.
- **Actual:** No Godot binary installed; download failed with TLS `SSL_ERROR_SYSCALL`; no display/Xvfb/xdotool. No frame of gameplay was rendered or controlled.
- **Reproduction:** Run `command -v godot`, check `DISPLAY`, `Xvfb`, `xdotool`; attempt the official Godot 4.4.1 Linux zip download from GitHub.
- **Blocks completion?** Blocks **this audit’s** ability to certify a human playthrough. It is not evidence that the game blocks a normal player.
- **Suggested correction:** Rerun on a workstation/VM with Godot 4.4.1, a real or virtual GPU/display, keyboard/mouse and a gamepad; record the session from title (New Shift, Standard, default settings) to one ending, then reload `final` for the other two.

#### D1 — LOW: release README is stale for the candidate build
- **Chapter/location:** Documentation (`godot/README.md` in target snapshot).
- **Expected:** README version, running order, and QA walkthrough describe the candidate being audited.
- **Actual:** Line 4 still says “Version 1.0.0”; the running order at lines 110–113 omits the Bell Chamber between Relay Gallery and Ch6; line 130 still gives the Ch6 relay as “Square / Fast / Medium,” which the second enjoyment pass replaced with a coupled-coil deduction; line 18 says a Vulkan GPU is expected without pointing as clearly to the later safe/compatibility launchers.
- **Reproduction:** Open target `godot/README.md` lines 4, 18, 110–113, 130 and compare with `project.godot` (`1.0.1`), `research/SECOND_ENJOYMENT_PASS.md`, and the Relay → Bell → Ch6 route in code.
- **Blocks completion?** No. In-game objectives/hints supersede the README, but an external QA reader or player using the walkthrough could be confused at the finale relay or miss the boss location in the route list.
- **Suggested correction:** Update README for the candidate: correct version/build status, insert Bell Chamber in running order and QA walkthrough, replace the obsolete relay answer with a spoiler-labelled hint pointing to the Ch3 signal/hint ladder, and soften the GPU expectation to mention Auto/safe/compatibility paths.

#### D2 — LOW/MEDIUM (release hygiene): candidate still identifies as version 1.0.1
- **Chapter/location:** Build identity (`godot/project.godot`, title build label, export presets).
- **Expected:** A release/integration candidate with gameplay and graphics-system changes after 1.0.1 is identifiable as a distinct candidate/RC build.
- **Actual:** `config/version="1.0.1"`; TitleScreen displays `BUILD %s` from that setting. Target integration doc itself lists “packages have no version bump, signing or icon resource” as a remaining blocker; `export_presets.cfg` has `application/modify_resources=false` for both presets.
- **Reproduction:** Inspect `project.godot` line 7, `TitleScreen.gd` build label, `export_presets.cfg`, and `RELEASE_INTEGRATION.md` blockers.
- **Blocks completion?** No.
- **Suggested correction:** Before any public candidate download, bump to an RC/build version or embed a build stamp in exports; set icon/version resources if the release process wants supportable packages.

#### D3 — MEDIUM risk (not confirmed on real hardware): graphics defaults/presets remain unproven outside software rendering
- **Chapter/location:** Global graphics; especially Forward+ High/Ultra and older Linux drivers.
- **Expected:** A normal player can launch with defaults/Auto and choose higher presets without out-of-memory failures or shader crashes.
- **Actual in evidence available:** Prior integration verification used software llvmpipe/Mesa and Wine; High/Ultra ran out of memory in that sandbox, Forward+ occlusion was not completed, and Debian Mesa 22.3 software Vulkan crashed on shaders (also on base). This audit could not rerun any of it.
- **Reproduction:** See target `godot/docs/RELEASE_INTEGRATION.md` “Verification” and blockers 1/4/5. Not reproduced here due to no engine/display.
- **Blocks completion?** Potentially on weak/old hardware if defaults or user-selected High/Ultra exceed memory/driver support. Mitigations traced in-tree: Auto, safe-graphics/compatibility launchers, settings revert logic, benchmark mode.
- **Suggested correction:** Run a real-hardware matrix (integrated Intel/AMD, older NVIDIA/AMD Linux, Windows DirectX/Vulkan paths as applicable), profile memory per preset, and make sure first-launch Auto never selects a crashing preset.

### 8.2 Player-experience risks inferred statically — NOT observed in play

These are not reported as bugs. They are the places a first-time human session most needs to prove or disprove.

#### R1 — MEDIUM: combat verbs are taught verbally before they are practised
- **Chapter/location:** Prologue depot → Ch2 first ragpicker.
- **Expected (ideal first-time feel):** Before a lethal creature, the player has safely tried look, guard, dodge, parry timing, and the coats-up opening rule.
- **Actual on paper:** Prologue gear dialogue now spells out look/journal/guard/dodge/coats, and the manual repeats it. But there is still no practice target; the first real creature arrives in Ch2 after hose/turbine tasks. Death hints rescue learning after a failure.
- **Reproduction:** Static only — read Prologue `_take_gear()`, Ch2 coat-heap intro, manual wrench entry. No human session.
- **Blocks completion?** Not statically. Checkpoints/death recovery and Story mode provide recovery, but first-combat confusion could still cause repeated deaths or a “wrench is broken” read if the coats cue is missed.
- **Suggested correction:** Only if playtest shows it: add a harmless Prologue/Ch1 practice prompt, or make the first ragpicker encounter more forgiving on Standard.

#### R2 — MEDIUM: Ch2 selector travel may feel like backtracking
- **Chapter/location:** Ch2 Floodworks, control gallery ↔ Turbine Hall.
- **Expected:** The three-turbine loop stays tense rather than repetitive.
- **Actual on paper:** Objectives now suggest presetting the selector, and primed turbines stay primed. Prior second-pass analysis measured 47–51 m one-way selector routes (~18 s walking each way) and flagged drag before the first real combat has fully landed.
- **Reproduction:** Static/measurement claim from `research/SECOND_ENJOYMENT_PASS.md`; not walked by a human here.
- **Blocks completion?** No.
- **Suggested correction:** If playtesters voice “again?” in Ch2, consider the previously proposed repeater wheel after Turbine 1 rather than redesigning the chapter blindly.

#### R3 — MEDIUM/LOW: Ch4 is a long sequential errand chain
- **Chapter/location:** Ch4 Quiet Plant.
- **Expected:** Each step clearly follows from the last and pacing stays varied.
- **Actual on paper:** Objectives are unusually explicit (orientation → duct key → sealant → white/red/blue → chamber → Vale), so comprehension risk is low. The risk is duration/repetition and energy: a long floor of go-and-hold steps plus a long orientation listen, with a Listener patrol overhead.
- **Reproduction:** Static trace of Ch4 `refresh()` and interactions; pacing not timed by a human.
- **Blocks completion?** No static blocker found.
- **Suggested correction:** Playtest first. If drag is confirmed, shorten travel/holds or parallelise one late step; do not rewrite on speculation.

#### R4 — MEDIUM: finale relay can stall a player who missed or forgot the Ch3 signal
- **Chapter/location:** Ch6 signal relay.
- **Expected:** The last puzzle before the ending is understood as a deduction, not random pressing.
- **Actual on paper:** The release build fixes the old printed answer: coils A/B/C transform LOW/MIDDLE/HIGH toward the Ch3 inspection-office pattern (low steady, middle pulsing, high silent). A hint ladder shows the training card on Story immediately and after two wrong sends on higher difficulties. The hint gives the target pattern, not the coil presses.
- **Reproduction:** Static trace of `RelayRules`/Menus relay panel and Ch6 `_count()` gating. Human solve time unknown.
- **Blocks completion?** Not a hard blocker statically; the player can do pressure/barrier in another order and retry the panel. But a logic stall at the emotional climax is plausible.
- **Suggested correction:** In playtesting, record time/wrong sends. If multiple players exceed ~4 minutes or pure-cycle the coils, show the coil mapping earlier or add a “listen again” replay of the Ch3 signal at the panel.

#### R5 — MEDIUM/LOW: brass economy saturates after the early/mid game
- **Chapter/location:** Global economy; wings, secrets, jobs, workbench.
- **Expected:** Optional effort keeps pointing at a desirable next purchase.
- **Actual on paper:** All five upgrades cost 38 brass total. Prior second-pass analysis estimates roughly 77 brass earnable and a thorough player able to buy everything by about the end of Ch3; later secrets/jobs then pay a largely spent currency. Shift reports mitigate this by naming the next upgrade while one remains.
- **Reproduction:** Static costs in `Game.UPGRADES`; earnable estimate from prior analysis, not logged by a human here.
- **Blocks completion?** No.
- **Suggested correction:** Log purchases by chapter in playtests. If saturation is confirmed, add a late brass sink/second tier or reduce late payouts; avoid simply raising early prices.

#### R6 — LOW: optional jobs are mostly single hold interactions
- **Chapter/location:** Six district jobs.
- **Expected:** Optional work feels like a small diagnosis/repair, not only holding a button.
- **Actual on paper:** `Level.job()` generally completes after a hold; Ch2’s turbine-intake job is the more involved exception. Rewards and epilogue lines are clear.
- **Blocks completion?** No; jobs are optional.
- **Suggested correction:** Low priority. Diagnose each job with its district tool only if players report that jobs feel empty.

#### R7 — MEDIUM (untested): openings cue and Pip guidance need eyes-on validation
- **Chapter/location:** Ragpicker fights (Ch2/Ch3 vault/Ch5); Pip after Ch1 rescue.
- **Expected:** Raised coats are readable from behind/in dark water/under Forward+ lighting; Pip leads helpfully without becoming an objective arrow or clipping through props/doors.
- **Actual on paper:** Release adds visible coat strips/sounds/captions and route-following Pip. Prior pass itself lists these exact risks: coats may be hard to see, close ~0.2 s after the rule changes, Pip may over-help or clip, and Night Shift fairness with real hands is unknown.
- **Blocks completion?** No static blocker; alternative answers exist (lockers, cans, hose push, purge lever in Ch2, running/hiding). But misreading the cue could make the new combat rule feel unfair.
- **Suggested correction:** Record first-time players’ first three ragpicker fights and ask “why did that hit fail?” Adjust cue size/timing/range based on evidence.

#### R8 — LOW: Press Line teaches through a cinematic plus toasts while the persistent objective stays generic
- **Chapter/location:** i3 Press Line.
- **Expected:** A first-time player always knows the immediate rule: wait for red lamp/lift, mind the belt, step only on bright-riveted plates.
- **Actual on paper:** The opening states the red-lamp rule; interactions/toasts teach die block, jam, belt reverse, brake, and a later hint mentions the long lift/die block. But `refresh()` objective is only “Get through the press line and across the span” with an exit marker. A player who skips dialogue/looks away could feel under-taught for the first minute.
- **Blocks completion?** No hard blocker found; deaths recover at checkpoints and hazards are telegraphed. Timing difficulty is unmeasured.
- **Suggested correction:** If playtest shows confusion, add one persistent contextual sub-objective during the first press (“Wait for red lamp → pass”) that fades after the first successful crossing.

---

## 9. Chapter-by-chapter first-time comprehension assessment (static, not played)

This section answers “would a new player understand?” as a **paper prediction only**.

- **Prologue:** Strongest onboarding. The first objective includes movement keys and marks the locker; gear dialogue teaches lamp/journal/look/guard/dodge/coats; order and lamp-test objectives are explicit; hatch condition is gated by read order + lamp tested but the sequence is linear. Remaining risk is verbal-only combat teaching (R1).
- **Ch1:** Objectives name sub-goals and targets (Pump 3, port, panel, valve B, grate port, Pip, panel, exit). The valve order is printed in the objective, so the puzzle is execution rather than deduction. If a player rushes the exit before the manifold wing, the interlock explains and marks the missing task. Low comprehension risk.
- **Overflow:** One clear verb (“climb”) plus an urgent marker. Failure is softened by landing-based water reset. Risk is execution timing, unmeasured.
- **Ch2:** The objective chain is detailed and now includes selector presets. The ragpicker intro gives the rule and local options (locker, purge lever, hose). Main risks are travel repetition (R2) and carrying the new openings combat rule for the first time (R1/R7).
- **Cistern:** Opening teaches the core manipulation (sluice wheels set level; pontoons ride water). The persistent objective only names the far exit, but the mechanic is reversible and discoverable. Low risk; waiting time unmeasured.
- **Ch3:** Tuner acquisition is marked. The signal-box objective (“door whose speaker reads true”) depends on listening/reading tuner feedback; wrong-door consequences teach, but at a cost. Listener crossing objective offers three approaches. Medium risk if tuner feedback is missed.
- **Lantern Street:** Objective and opening repeat the rule (“It cannot see. It can hear”), three-fuse count is explicit, fuse target updates to a remaining fuse. Repetition risk only.
- **Ch4:** Very explicit step-by-step objectives, including the white-pipe Listener disperse channel. Comprehension risk low; duration/fatigue risk moderate (R3).
- **Press Line:** Rules are present but front-loaded in opening/toasts; persistent objective is generic (R8). Execution/timing risk unmeasured.
- **Ch5:** Tasks are announced one by one with targets. Timeline ordering depends on tag texts; prior analysis notes the panel/error feedback can give away early slots. Combat mix is the hardest on paper. Medium risk, no static blocker.
- **Relay Gallery:** Opening frames the hand-sized hatch and live room; objective counts relays and marks the hatch/door. Hand threading through strips/scraper is execution-based and recoverable by recall/zap reset. Medium execution risk, low comprehension risk.
- **Bell Chamber:** Phase objectives are explicit (“be the bait… get out… pull release”), and the hearing rule is repeated. The main unknowns are boss readability, trap timing, and whether noise discipline under pressure feels fair.
- **Ch6:** Early objectives are concrete. “Any order” reservoir tasks are clearly counted. The finale relay is the main comprehension risk (R4), mitigated by the hint ladder. The ending choice is confirmed twice, saves `final`, and the credits allow returning to the decision—near-final misclick risk is well handled on paper.

**Story coherence (static):** Opening cards establish Brindlewick’s festival of forgetting and Morrow’s maintenance role. District objectives, Dot radio lines, vignette conclusions, Vale/Undertone scenes, and the three epilogues form a consistent chain: city discards memories → Undertone keeps them → Morrow must decide whether to return, preserve with consent/access, or purge. No contradiction was found between the traced objective text and the ending structure. This is a text/code coherence judgement, not proof that a player will follow every implication without the journal.

---

## 10. Progression-blocker sweep (static)

No confirmed critical progression blocker was found by static trace. The safeguards below were verified in the snapshot:

1. **Always-next-step objectives:** Each chapter/set-piece `refresh()` sets an objective with a marker target or explicit coordinates. The HUD prefixes it as a work order; completion toasts and shift reports reinforce progress.
2. **Wing interlocks cannot silently soft-lock the route:** Trying to advance early produces Dot’s interlock line, marks the wing, and resets the objective to the wing task.
3. **Exit gating is flag-based and persisted:** Hatch, lift, tram, relay door, bell door, Ch6 console, and ending choice all check `Game.has(...)` flags that checkpoints/saves restore.
4. **Death is recoverable:** Level starts and stage changes checkpoint; death reloads the auto checkpoint preserving found items and restores health to at least 2; a cause-specific hint is shown once.
5. **Final choice is protected:** Ch6 saves a `final` slot before the choice and asks for confirmation; credits can return to that decision to see other endings.
6. **Older-layout saves are handled deliberately:** `LAYOUT_VERSION` is 7; older-layout saves in Ch2/Ch4/Ch5 clear the checkpoint and restart the chapter floor plan from the entrance while keeping flags/tools/finds, avoiding invalid saved positions. A human could still be surprised by the restart point, but it is a designed migration, not a silent break.
7. **No missing literal resources/actions/kinds:** Static scans found 0 missing `res://` targets, 0 undefined settings keys, 0 undefined custom actions, and spawn kinds within enemy stats.

Potential non-blocker surprise: because Chapter Select exists, a player *can* bypass the intended accumulation of knowledge/kit coherence. The game mitigates by granting expected equipment for the selected chapter and by hint ladders, but a chapter-hopping first run would weaken teaching—especially the Ch2/first-combat ramp and the Ch3 signal before the Ch6 relay.

---

## 11. Completion percentage (actual testing basis)

Required percentage — based only on what was actually tested here:

> **0% verified playable completion.**

Breakdown:

| Measure | Actual result |
|---|---:|
| Locations entered through the player interface | **0 / 13** |
| Chapters completed by a human-like session | **0 / 6** (+ prologue/interludes/boss also 0) |
| Endings reached by play | **0 / 3** |
| Major systems human-tested (keyboard/mouse/gamepad/audio/visual feel) | **0** |
| Graphical new game started from clean state | **No** |

For clarity, static trace coverage is **not** counted in the percentage above: all 13 locations and all 3 endings were traced to reachable code paths, but tracing is not playing.

---

## 12. Phase 2: fixes applied?

**No game-code fixes were applied in this audit.**

Reason: the requested method requires a first complete human-like playthrough before fixes, and that playthrough was impossible here. I found no reproduced in-game progression blocker to justify changing gameplay blind. The confirmed items are documentation/build-identity issues (D1/D2) and environment/hardware evidence gaps (A1/D3); the player-experience items (R1–R8) require human-session evidence before redesign.

Recommended separate fix/playtest phase, in order:

1. Run the blocked graphical session on proper hardware (protocol below). Record deaths, stuck points, relay time/wrong sends, Ch2 drag comments, coat-rule comprehension, Pip following/annoyance, gamepad focus, and preset/memory behaviour.
2. Fix D1/D2 documentation and build identity on the release branch.
3. Only with session evidence, tune R1/R4/R7 first (first-combat teaching, finale relay stall, coats/Pip readability); then consider R2/R3 pacing and R5 economy.
4. Add regression tests for any changed rule and replay affected chapters plus a full-route smoke test.

Suggested minimum human protocol (from the target’s own second-pass recommendations, adapted):

- 5–8 first-time players, Standard, default settings, screen + voice recording, think-aloud, no coaching unless stuck >5 minutes (log the help).
- Include at least one gamepad player.
- Session A: Prologue → end of Ch3. Session B: full natural arrival at Ch6 for at least two players; chapter-select only as a separate deliberate test for the relay hint ladder.
- Ask after each ragpicker: “Why did that hit fail?” Record swings at raised coats, deaths, and first successful opening method.
- Record Ch2 time/comments, Ch6 relay time/wrong sends, brass purchases by chapter, settings changes, crashes, frame hitches, and whether the player chooses to continue after credits.

---

## 13. Final verdict

**FINISHABLE WITH MAJOR ISSUES**

Rationale, with the evidence limit stated plainly: the traced route, objective/gating logic, checkpoint/death recovery, final-save protection, and prior integration/package evidence indicate a completable game with three reachable endings and no statically confirmed critical progression blocker. However, this audit could not perform the actual graphical first-time playthrough, and the target’s own evidence leaves real-hardware performance, gamepad use, audio/visual readability, combat fairness, and finale-relay comprehension unproven. Documentation/version identity for the candidate is also stale. That combination is too uncertain for “COMPLETE AND PLAYABLE,” while the available evidence does not justify declaring the game not finishable.
