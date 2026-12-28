# Last Shift Below — Science-Based Complete Game Design & Fun Overhaul

Date: 2026-12-28  
Build base: `b669bb2` (branch `arena/85026586-game-skeleton-game`)  
Scope: full-project audit against the design literature, a prioritized roadmap, implementation of the strongest justified changes, and honest QA reporting. **No claim is made that the game is now more fun** — enjoyment cannot be established by code inspection; §8 lists the human playtests required.

Source-honesty note: the MDA and SDT papers below were read in full text for this pass. The four books are paywalled; their principles are applied from verified excerpts and secondary summaries gathered in earlier study sessions — **not** claimed as full-book reads, and no quotations are invented. Where a claim is a design interpretation rather than a research finding, it is labelled as such.

---

## 1. Research foundation → how each principle is used here

**MDA (Hunicke, LeBlanc & Zubek)** — games are analysed as Mechanics → Dynamics → Aesthetics: mechanics are components/algorithms, dynamics are run-time behaviour, aesthetics are the player's emotional responses; designers reason mechanics→aesthetics, players experience aesthetics→mechanics [1](https://users.cs.northwestern.edu/~hunicke/MDA.pdf). *Used here as the audit spine:* every finding names the mechanic, the dynamic it produces, and the intended aesthetic (Discovery, Challenge, Fantasy, Sensation, Narrative, Submission), so a "fix" is never just a knob-turn.

**Self-Determination Theory (Ryan, Rigby & Przybylski 2006)** — across four studies, perceived in-game **autonomy** and **competence** were associated with enjoyment, preference, and well-being change, and Study 4 shows autonomy, competence and relatedness independently predict enjoyment and future play [1](https://selfdeterminationtheory.org/SDT/documents/2006_RyanRigbyPrzybylski_MandE.pdf). *Used here as:* autonomy = meaningful choice (route order, crossing method, preset-or-walk-back); competence = legible feedback and taught-then-practised skills; relatedness = Dot/Pip/Vale bonds carried by radio, journal and rescue beats. These are **design interpretations** of SDT applied to a single-player horror game; the paper's samples were not horror players.

**Flow (Csikszentmihalyi)** — *design interpretation used here:* engagement needs clear goals, immediate feedback, and challenge matched to growing skill; anxiety (challenge ≫ skill) and boredom (skill ≫ challenge) are the failure modes. Applied as the chapter-rhythm check (§3B) and the "teach → practise → master" gating rule already in `docs/GAMEPLAY_DESIGN.md`.

**Lazzaro's Four Keys** — Hard Fun (fiero/triumph), Easy Fun (curiosity), Serious Fun (relaxation/excitement), People Fun (amusement/social) [1](https://www.nicolelazzaro.com/the4-keys-to-fun/). *Used here as:* this single-player horror game deliberately serves Easy/Hard/Serious; People Fun is absent as multiplayer and only weakly present as companionship (Dot's voice, Pip). That is an identity choice, not a defect to "fix" with co-op.

**Koster (fun = learning patterns until mastery, then boredom)** — *interpretation:* each chapter must teach a new pattern or complicate an old one; repetition without a new decision decays. This drives the Ch2/Ch4 repetition verdicts (§3F).

**Schell (lenses / essential experience)** — *interpretation:* the essential experience is "a kind maintenance worker keeps a drowned city human-scale while something listens" — every system is checked against that sentence (lens of interest, of challenge, of story).

**Swink (game feel = control + simulated space + polish)** — *interpretation:* responsiveness (buffering, i-frames), readable simulated space (tells, captions), and polish (hit reactions, sounds) are audited separately in §3C; `ac45f71` already fixed the worst control-trust issues.

**Dillon (instinct → emotion)** — *interpretation:* survival horror should sequence curiosity → wariness → dread → relief; §3H checks the emotional scalloping chapter by chapter.

## 2. Method

Read (current source, not just old audits): `Player.gd`, `Enemy.gd`, `Game.gd`, `Level.gd`, `Menus.gd` + journal, all chapter scripts Ch1–Ch6, interludes (Overflow, Cistern, Press Line, Lantern Street, Relay Gallery, Bell Chamber), `Wings.gd` + annex rooms, previous reports (`PLAYER_EXPERIENCE_AUDIT.md`, `GAMEPLAY_QUALITY_REPORT.md`, `FIRST_TIME_PLAYER_EXPERIENCE_AUDIT.md`, `GAMEPLAY_EXPERIENCE_REFINEMENT_1.0.md`), `docs/GAMEPLAY_DESIGN.md`, and the suites in `tests/`. Prior conclusions were challenged where source disagreed (§3 notes the two material corrections).

## 3. Complete fun analysis (A–J)

### A. Core loop
Loop: read work order → traverse hazard/enemy space → apply tool/hold → checkpoint → next order. **Strength:** verbs arrive attached to problems (hand→latch, hose→sludge, tuner→speakers, sealant→crack). **Weaknesses found:** (i) guard/dodge taught ~30+ est. minutes before first use — mitigated last pass by the first-windup reminder; (ii) camera look and journal key were *never* taught in the opening (only movement keys appear in the first objective) — fixed this pass (§5); (iii) optional jobs paid nothing, weakening the explore-→-upgrade loop — fixed this pass.

### B. Psychology (SDT / Flow)
Autonomy is real but uneven: any-order stabilisers (Ch6), crossing-method choices (edge/fan/can in Ch3–Ch5), crate order (Float Works), selector preset-or-return (Ch2, surfaced last pass). Competence risks: compressed gauge toasts (Ch1), tuner-selected-only readout (mitigated by HUD + pickup line), abstract relay panel (mitigated this pass, §5). Relatedness is carried by Dot's radio presence and Pip; it strengthens late (Vale rescue) more than early. Flow rhythm: scalloped spikes (lights-out, Overflow, ragpicker, boss) over plateaus (Lantern, Ch4 floor) — sound in structure; **[Requires human playtesting]** for felt boredom/anxiety.

### C. Game feel
Post-`ac45f71`: buffered inputs (incl. during vaults), 0.12 s dodge i-frames covering the 0.10 s strike contact, parry/block reactions, hit captions. Remaining risks are polish-level (swing weight, camera behaviour) and cannot be judged or fixed responsibly without running the game — explicitly deferred to feel playtests (§8), not guessed at in code.

### D. Combat & enemies
Four kinds, four sense/behaviour profiles — not reskins: ragpicker (sight/light/noise hunter with locker memory), knuckler (short-sight pouncer, lamp-held, rallying), listener (blind, hearing-only, unblockable), lurker (heap stalker, rises behind a turned back). **[Verified in source]** All four are actually spawned (lurker via Ch3 `lurk_nest`). Composition is mostly solo encounters with knuckler pairs in Ch5; counterplay variety exists (fight/guard/dodge, hide, purge steam, hose push, cans, bells, sealant-ground). **Challenge to prior audit:** enemy *variety* is sufficient; the scarcity is *combined* encounters late — but adding combos without playtest data risks unfair spikes, so this goes to the roadmap as test-first (§4), not implemented blind.

### E. Level design
Shortcuts are mostly one-way drops/ladders by design (vertical city); backtracking is mitigated by markers, nav-assist option, and checkpoint-after-stage (`Level.stage`). **Correction to the 0.7.0 GDD:** Press Line and Relay Gallery *were* redesigned in 1.0.0 (die-block/jam/belt-reverse; pad + route switch) — the matrix's "weakest section" note is stale (updated in `docs/GAMEPLAY_DESIGN.md`). Residual risks: Ch2 selector travel (mitigated by presets) and Ch4's long floor (mitigated by objective legibility).

### F. Puzzles & objectives
Puzzles mostly require a new decision (which crate first, which voice is Dot, three-pipe order, tag order, echo choreography), not repeated clicks — Koster's novelty rule is respected. Weakest: Ch6 relay panel (abstract matching amid embodied finale) — addressed by legibility, not redesign, because the panel modal genuinely pauses the sweep (§5). Ch4's chain was re-verified as verb-varied; no forced beat added.

### G. Progression & rewards
Upgrades (lens/soles/tank/pouch/grip, 6–10 fittings) are permanent and functional. Sources: wing salvage (3×2/wing), wing completion (4), wing secrets (6), vignettes (3). **Gap fixed this pass:** the six optional jobs paid 0 — exploration for its own sake with no mechanical echo. Jobs now pay 1 fitting each (max +6 across the game; deliberately small against upgrade costs).

### H. Narrative & emotion
Mystery hooks (turquoise water, the calling voice, M. Bell on the memorial wall, Vale) are seeded early and cashed late; Dot's dry humour keeps the tone from grinding. The Cistern LOW caption added last pass ties the water puzzle to the memorial discovery. Emotional scalloping is structurally sound; felt pacing needs players.

### I. Audio/visual experience
No music by design; positional SFX, captions (toggleable, default on), mood layers (safe/threat), tuner bands, sweep warning line. Art direction (restricted palette, municipal decay + turquoise wrongness) is consistent. This pass adds no fake audio cues (would corrupt hearing-based stealth) and preserves the look.

### J. UX / tutorialization / accessibility
Strong baseline: rebindable controls, subtitle/caption toggles, difficulty at stations, journal field manual, nav assist, reduce-motion/flash options. **Gaps fixed this pass:** look/journal never taught in the opening; Lantern can pickup silent (other can pickups teach via toast); relay panel unexplained sweep pause.

## 4. Missing-features analysis (Part 4 questions, answered honestly)

1. *Fundamentally lacking?* Not a mechanic — **feedback closure**: several actions (jobs, wing completion, panel pause) didn't tell the player what they achieved. Largely fixed.
2. *Excited for another chapter?* Chapter-identity variety is the hook (each chapter = one new verb); present.
3. *Memorable encounters?* Boss bait-and-strike and Echo Archive are the peaks; mid-game solo guards are competent, not memorable. Combined encounters are the candidate — **playtest first**, don't spawn blind.
4. *Exploration rewarded?* Secrets/salvage yes; jobs now yes (this pass).
5. *Feel clever?* Preset selector, bell economy, die-block jam — present; Ch2 presets surfaced last pass.
6. *Care about progress?* Journal counts + workbench; adequate.
7. *World alive?* Ambient positional audio, Pip, Dot chatter, learning enemies (bells/cords/locker memory) — enemies learning is the strongest "alive" system.
8. *Professionally designed?* Missing piece is evidence: timed human playtests (none exist yet).
9. *Underused systems?* Cans (now taught everywhere), lurker (one nest only), jobs (now paid). Lurker reuse is roadmap-optional, gated on a designed nest + playtest.
10. *New systems justified?* None proposed for implementation now. Rejected after analysis: randomising the Ch6 sweep (difficulty for its own sake), fake Lantern audio cues (corrupts tells), extra enemy combos (unfair-spike risk without data), co-op People Fun (identity change).

## 5. Implementation report (this pass)

| File | Change | Justification (evidence → principle) |
|---|---|---|
| `scripts/autoload/Game.gd` | `complete_job` pays +1 brass fitting, once (guarded by the existing append check; safe under `load_from(keep_found)` re-completion) | Jobs paid 0 → explore/upgrade loop broken (SDT competence; §3G) |
| `scripts/world/Level.gd`, `levels/Ch2.gd` | Job-complete toasts state "(+1 brass fitting)" | Reward legibility (competence feedback) |
| `scripts/ui/Menus.gd` | Field-manual brass entry mentions jobs; Moving entry teaches look; relay panel states the sweep is held while open | Discoverability of economy, controls, panel rules (autonomy/competence) |
| `scripts/levels/Prologue.gd` | Gear-pickup dialogue adds look + journal line with the real journal binding | First-interaction comprehension gap (§3A) |
| `scripts/levels/LanternStreet.gd` | Street can pickup shows the same teach toast as `can_pickup` | Underused-system teaching consistency |
| `tests/Overhaul.gd` | `refinement_checks` gains job-reward-once checks | Regression coverage |
| `docs/GAMEPLAY_DESIGN.md` | Post-1.0.0 appendix; stale Press Line/Relay notes corrected | Updated GDD (deliverable 9) |

Plus, already on this branch from Refinement 1.0 (`b669bb2`): first-windup combat reminder, Ch2 selector-preset hints, Ch4 water-channel objective, Cistern LOW caption, Ch6 relay-solve caption, wing route-release toasts.

No new mechanics, enemies, chapters, difficulty changes, or save-format changes (job brass is a normal currency grant; old saves simply gain the opportunity going forward).

## 6. Prioritized roadmap (remaining work)

| # | Item | Tier | Evidence / principle | Impact · complexity · risk | Verification |
|---|---|---|---|---|---|
| R1 | Timed first-time playtests (15-min protocol, §8) | **Critical** | No human has timed/been observed playing (§2, GDD) | Prerequisite for everything below · low cost · none | Session recordings + objective-time log |
| R2 | Combat-recall probe at Ch2 ragpicker | **Critical** | Teaching→use gap (A); reminder shipped unproven | High · low · none | Observe dodge/guard use at first windup |
| R3 | Late-game combined-encounter trial (knuckler pair + listener pressure in Ch5, designed nest) | High | Solo-guard monotony risk (D); Koster novelty | Medium-high · medium · unfair-spike risk | Combat suite + moderated playtest before shipping |
| R4 | Lurker second nest (one designed later beat) | Medium | Lurker verb used once (D) | Medium · medium · route disruption | Playthrough route + playtest |
| R5 | Relay/Echo adjacency felt-pacing check | Medium | 0.7.0 GDD flag; unchanged since | Medium · low (test first) · none | Think-aloud at Ch5→Relay transition |
| R6 | Job/companion reward feel (brass amount, journal prominence) | Medium | This pass's change is unproven | Medium · low · economy drift | Playtest: do players notice/care? |
| R7 | Game-feel polish pass (swing/camera/hit-stop) | Medium | Swink; not judgable headless | Medium · medium · control-trust regressions | Feel playtests + buffered-input suites |
| R8 | Performance pass (particle/lamp counts on low-end) | Optional | Unmeasured (no binary here) | Unknown · medium · visual downgrade risk | Target-hardware profiling |

## 7. Automated testing report

- **Godot suites: NOT run.** No Godot binary in this sandbox; a fresh download retry this pass failed at `release-assets.githubusercontent.com` with `SSL_ERROR_SYSCALL` (asset host unreachable here). The full command list stands in `QA_REPORT_1.0.0.md` §commands; `tests/Overhaul.gd` now also covers the job reward and Refinement-1.0 cues.
- **Static syntax validation (new this pass):** installed `gdtoolkit` 4.8.0 (PyPI) into a venv and ran `gdparse` over the project: **all touched files pass**; the whole tree passes except pre-existing `scripts/ui/components/FxButton.gd:11`, whose inline-`if` lambda (`func(): if not disabled: grab_focus()`) the parser doesn't accept — untouched by this pass and valid constructs elsewhere in the project use the same style, so this is recorded as a parser limitation, not a defect claim.
- `git diff --check` clean. Save compatibility: no fields removed; `parts`/`jobs` semantics only extended.

## 8. Human playtesting recommendations

1. **Opening 15 min (3–5 first-timers, think-aloud):** Do they find look/journal unaided now? Where do they stall (fan timing, gauge toast)?
2. **First ragpicker:** time-to-first-dodge/guard; does the toast get read in time; keyboard *and* gamepad.
3. **Ch2 presets & Ch4 objective:** uptake of preset hint; can the longer Ch4 work order be parsed at a glance?
4. **Jobs:** do players notice the +1 brass, infer the economy, and choose detours? Track job completion rate vs. previous (unpaid) baseline if telemetry-free observation suffices.
5. **Wing gate:** beeline-to-exit players only — reaction at the interlock dialogue and at the route-release toast.
6. **Late game:** Echo→Relay adjacency fatigue; boss bait learning curve; ending-choice deliberation time.
7. Log per-objective completion times and deaths; compare against the GDD's guessed minutes and replace guesses with measurements.

## 9. Deliverables index

1. This file §3 = Complete Scientific Game Design Audit. 2. §1 = Research-to-Implementation Mapping. 3. §3 = Full Weakness Analysis. 4. §4 = Missing Features & Systems Analysis. 5. §6 = Prioritized Roadmap. 6. §5 = Implementation Report. 7. §7 = Automated Testing Report. 8. §8 = Human Playtesting Recommendations. 9. `docs/GAMEPLAY_DESIGN.md` post-1.0.0 appendix = Updated Game Design Documentation.
