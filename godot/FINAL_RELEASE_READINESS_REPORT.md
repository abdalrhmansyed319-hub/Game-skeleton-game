# Last Shift Below — Final Release Readiness Report

Date: 2026-12-28  
Build: `1.0.1` (branch `arena/85026586-game-skeleton-game`, on top of `484bfc5`)  
Method: full source inspection + static cross-reference audits + GDScript parse validation. **The game was not executed in this environment** (no Godot binary obtainable here — §5). Nothing below claims a test passed unless it ran.

---

## Judgment: RELEASE CANDIDATE — REQUIRES FINAL TESTING

The codebase is internally consistent to an unusual degree for a solo project: every chapter wires objectives/intros/exits, every resource/Marker/audio/model reference resolves, saves are symmetric, and the whole script tree parses. What prevents a "READY FOR RELEASE" verdict is not a known defect — it is **absence of evidence**: the automated suites have never been run on this branch in this environment, and no human playtest of the current build exists. Declaring readiness without either would be fabrication.

## 1. Overall project condition

| Area | Condition | Evidence |
|---|---|---|
| Structure | Complete: Prologue + Ch1–Ch6 + 5 interludes + Bell Chamber boss | `Main.gd` LEVELS map; every level has `refresh()` + `intro()/opening()` + exit wiring (§3) |
| Core loop | Sound; verbs taught by problems | Ch1 hand, Ch2 hose, Ch3 tuner, Ch4 sealant (source-verified) |
| Enemies/AI | 4 kinds, distinct senses/behaviours; memory, search, rally, bell/cord learning | `Enemy.gd`; all kinds spawned in chapters |
| Boss | Choir bell-lure phases with cord learning | `BellChamber.gd`; `Overhaul.boss_cords` (unrun here) |
| Progression | Tools by chapter; brass economy; 5 upgrades; jobs now pay (§2) | `Game.gd` UPGRADES/JOBS |
| Narrative | Seeded mysteries paid off; rescue + 3 endings | `Scenes.gd`, `Endings.gd`, Ch6 choice |
| UI/UX | Journal, field manual, rebindable controls, captions/subtitles, difficulties, nav assist | `Menus.gd`, `Settings.gd`, `JournalScreen.gd` |
| Audio | Positional SFX, mood layers, captions; no music by design | `Sfx.gd`; bank↔files exact match (§4) |
| Save/load | Symmetric snapshot/restore; auto-checkpoint on every level start; death→checkpoint with ≥2 HP | `Game.gd`, `Main.gd:148-200` (verified in source) |
| Performance | Unmeasured — no execution possible here | Settings presets exist (MSAA/shadow/render-scale) |

## 2. What was improved in this pass

1. **`FxButton.gd` (potential HIGH, §Bug report H1):** the hover-focus connection used an inline-`if` lambda — the only such construct in the project and one our parser rejects. Since `UI.button()` builds an `FxButton` for *every* menu button, a parse failure there would degrade all menus. Replaced with a named `_grab_on_hover()` method; behaviour identical.
2. **Version 1.0.1** (`project.godot`) + `CHANGELOG_1.0.1.md` covering the Refinement 1.0 and Science-Based Overhaul passes (`b669bb2`, `484bfc5`) and this pass.

Carried context (previous passes, already on branch): first-windup combat reminder, Ch2 selector presets, Ch4 water-channel objective, job brass rewards, opening look/journal teaching, Lantern can toast, relay-panel sweep note, wing route-release toasts, Cistern/Ch6 captions.

## 3. Chapter-by-chapter experience verdict (source-verified structure; feel = playtest-pending)

| Chapter | New experience | Mechanics legible? | Fair/readable threats | Reward for exploring | Repetition risk | Memorable beat |
|---|---|---|---|---|---|---|
| Prologue | Equip/lamp/order/hatch | Excellent (one action + marker) | None (deliberate) | Portrait, tape, job | None | Finger in lunchbox |
| Ch1 + Overflow | Hand verb; gauges; flood race | Strong; fan timing taught by one word | Lights-out dread; cheap hand recall | Junction job, collectibles | One dark return leg (recontextualised) | Lights dying one by one |
| Ch2 + Float Works | Hose; first creature; crates/currents | Briefing before wake; presets now surfaced | Ragpicker with 5 counterplays | Ledger, job, secret tin | Loop ×3 mitigated (presets) | Coats standing up |
| Cistern | Water-height map | Sluice signs explicit | Deep-water teleport (no damage) | Memorial (story) | Low | Your name on the wall |
| Ch3 + Lantern | Tuner truth-vs-voice; silent street | Pattern taught + HUD bands | Listener/knucklers/lurker, all telegraphed | Photo, alleys, bells | Fuse fetches vary by geography | Wrong-door knuckler; bell pull |
| Ch4 + Lamp Ward | Sealant; pipe order; light routing | Diagram spells order; burst teaches | Listener patrol + steam + optional disperse | Ward ledger, jobs | Longest chain; verbs differ per beat | Vale behind glass |
| Press Line | Timing + jam/belt choices (1.0.0) | Signage + second-crush hint | Predictable stamps, cheap retries | Die-block experimentation | One idea, well varied internally | Belt reversal |
| Ch5 + Echo Archive | Timeline; record/replay self-coop | Gated escalation + recall lever | Mixed kinds, dark last hall | Elly's recording | Fetch ×3 plainest beat | Past self opens door |
| Relay Gallery | Two-bodies glove | Zaps teach pad rule | Strip/scraper telegraphed | Little (by design) | Echo-adjacency (hypothesis) | Parking the hand |
| Bell Chamber | Boss bait/trap/strike | Three bell lessons cumulative | Inhale/shout telegraphs; cord learning | — | Phase loop ×2 by design | Striking the bell |
| Ch6 | Rescue; any-order stabilisers; ending choice | Sweep line + panel note | Sweep damage telegraphed | Endings authored by jobs/history | Panel flatness (legibility fixed) | The choice itself |

## 4. Static audits performed (actual results)

Run this pass over the working tree:

- **GDScript parse (`gdparse` 4.8.0, gdtoolkit):** entire `scripts/` + `tests/` tree parses clean *after* the FxButton fix (before: 1 failure, that file).
- **Resource paths:** every literal `res://…` target in scripts/scenes/tests exists — **0 missing**.
- **Audio bank:** `Sfx.NAMES` ↔ `assets/audio/*.ogg` exact bidirectional match; no played-name typos found.
- **Settings keys:** every `get_v("…")` key exists in defaults — **0 unknown**. (Several keys are read via the `values` dict in `apply_video/apply_window` — verified, not dead.)
- **Models:** parsed `assets/models/kit.glb` node names; all **38** piece names used via `Models.piece` exist.
- **Spawns/gates/NPC kinds:** all ⊆ their registries (`Enemy.STATS`, `Gate.gd`, `Rig.gd`).
- **Markers:** `pos()/prop()` names cross-checked against `mark()` definitions per file — clean except two explained dynamics (Ch3 `sp_`+key speakers, which are marked as `sp_a/b/c`; `Scenes.gd` panel helper used on Ch1). No unresolved literal marker found.
- **TODO/FIXME/placeholder scan:** none in gameplay code (one UI `placeholder_text` property).
- **`git diff --check`:** clean on all commits this pass.

## 5. Tests actually performed — and not performed

**Executed:** the static audits and parse validation in §4. That is the limit of this environment.

**Not executed, with reasons (Phase 5 attempts):**

- Godot binary: not on PATH/apt. GitHub release download retried this pass → `SSL_ERROR_SYSCALL` to `release-assets.githubusercontent.com` (unreachable from this sandbox; same failure as earlier sessions). npm alternatives checked: the `godot` package is an unrelated 2015 Node event processor; `@godot-env/godot` 404s. Codeload source would require compiling the engine — not feasible here.
- Therefore **not run**: project import, all headless suites (`Overhaul`, `Combat`, `Systems`, `SetPieces`, `Playthrough`, `Expansion`, `Wings2`, `UICheck`, `Capture`/`Shots` visual suites), save/load round-trips, chapter transitions, death/retry, boss fight, and any performance measurement. Commands are recorded in `QA_REPORT_1.0.0.md`; §8 of `SCIENCE_BASED_DESIGN_OVERHAUL.md` lists the gameplay paths to walk first.

## 6. Remaining known limitations

See `FINAL_BUG_AND_REGRESSION_REPORT.md` for the classified list. Headlines: no verified Critical defects; the FxButton HIGH is fixed; remaining items are MEDIUM/LOW design hypotheses (Echo→Relay adjacency, lurker single-use, unproven toast timings) plus the evidence gap itself (no execution, no playtest).

## 7. Human playtesting requirements

Protocol for 5–8 first-time players (full version: `SCIENCE_BASED_DESIGN_OVERHAUL.md` §8): opening 15 minutes think-aloud; first-ragpicker combat recall; Ch2 preset uptake; job/brass noticing; wing-gate reaction on beeline runs; Echo→Relay fatigue; boss learning curve; ending deliberation. Log per-objective times/deaths to replace the GDD's guessed minutes with measurements.

## 8. Realistic remaining estimate

≈12–20 focused days (3–5 weeks elapsed part-time) to reach READY, dominated by obtaining a Godot environment + suite fallout, the playtest cohort, and one assembly/export pass. Breakdown and sequencing: `REMAINING_WORK_ROADMAP.md`.
