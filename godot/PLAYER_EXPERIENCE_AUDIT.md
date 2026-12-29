# Last Shift Below — Game Fun & Player Experience Audit

Date: 2026-12-28  
Scope: current working tree after the 1.0.0 overhaul  
Evidence status: code inspection + deterministic test design. No Godot binary was available in this sandbox, so runtime checks and human playtests remain unverified. Findings from code are labelled as confirmed implementation evidence; player-emotion conclusions are design hypotheses until tested with people.

## 1. Executive verdict

The game already has a strong fun skeleton: readable survival stealth, four legible enemy kinds, a distinctive severed-hand verb, environmental puzzles, morally charged locations, and a boss that turns sound and water into tactics. Its largest fun risks are not missing content. They are **control trust, failure legibility, and diminishing novelty in the middle chapters**.

The highest-impact implemented fixes in this pass are deliberately small:

1. **Short input buffering for dodge/use** so a correctly timed press just before recovery ends is not silently dropped.
2. **Vaults no longer steal control during dodge, stagger, or guard**, removing a proven conflict between two existing verbs.
3. **Failure-triggered contextual hints** after repeated press crushes or hand zaps, so timing hazards teach their pattern instead of repeating unexplained punishment.

Everything else below is a prioritized backlog, not a claim that it has been solved.

## 2. Framework map

### Schell — the intended experience

The essential experience is clear: a maintenance worker crosses a drowned machine-city by reading sound, light, water, and rhythm while preserving a fragile body. The tetrad mostly supports that aim:

- **Mechanics:** stealth, noise, lamp, hand mode, valves/levers, timed hazards, limited survival combat.
- **Story:** Morrow's guilt, Vale, Pip, the Undertone, and worker memories turn utility spaces into evidence.
- **Aesthetics:** industrial decay, amber warning lamps, wet metal, bells, steam, and restrained captions.
- **Technology:** Godot 3D, spatialised procedural/audio assets, deterministic headless tests, and a HUD with prompt/caption/toast channels.

Main Schell risk: several systems communicate through text after the event rather than through a readable pre-event signal. The press lamp is visible for much of the cycle, but the actual safe window is a temporal pattern the player must infer under load.

### MDA — causal backbone

| System | Mechanics | Dynamics | Aesthetics |
|---|---|---|---|
| Enemy senses/memory | LOS cone, hearing radius, awareness, last-known position, search points | Crouch, break sight, lure, hide, retreat, re-route | Challenge, Discovery, Narrative |
| Ragpicker locker memory | Saw-hide records locker as first search point | Watched hiding becomes a trap; break sight before hiding | Challenge, Submission |
| Knuckler rally | Nearby knucklers investigate the hunter's last-known point | One sighting becomes a pack problem | Challenge, Sensation |
| Bell chords/cords | Radius and cooldown decay with repetition | Alternate bells or accept diminishing returns | Discovery, Expression, Challenge |
| Player wrench/guard/dodge | 0.25 s hit anticipation, 0.30 s parry window, very short dodge i-frames, guard break on second held hit | Decide whether to fight, trade, parry, dodge, or flee | Challenge, Sensation |
| Press Line | 3.6 s cycles, double-stamp on press 3, die block, reversible belt | Read rhythm, carry block, choose jam or timing, use belt direction | Challenge, Expression |
| Relay Gallery | Strip phases, scraper angle, stall, routing switch, insulated pad | Separate body/hand plans; park hand; change phase relation | Discovery, Challenge, Fantasy |
| Boss Choir | Sluices, flood, cords, bell, winch, phases | Bait, mask, flood, trap, break out, ring | Narrative, Challenge, Sensation |
| Collectibles/jobs/upgrades | 18 echoes, optional jobs, parts, five upgrades | Detour, revisit stations, spend parts, complete optional work | Discovery, Narrative, Submission/Collection |

Emergent degenerate loops to watch in playtests: bell/cord spam until learning decay is understood; locker camping where memory is absent; always choosing the same press route; risk-free hand parking becoming the only Relay solution; boss cord repetition replacing sluice/winch play.

### Dillon — emotion and instinct sequence

Primary intended sequence:

1. **Exploration/Curiosity + Survival** — inspect places, find routes and tools.
2. **Fear** — enemy awareness, lamp exposure, timing hazards.
3. **Excitement** — near-crossings, parries, successful lures.
4. **Pride/Joy relief** — locks, seals, stations, restored systems.
5. **Sadness** — worker memories and the Undertone give failure emotional weight.

Anger should mostly indicate an understood personal mistake. If a player is angry at the interface, a hidden timer, or an invisible enemy rule, that is a design defect rather than horror.

### Koster — learning and boredom

Strong patterns already chunk well: crouch = quieter, lamp = visible, sound = investigation, lockers = concealment, water = route/power, hand = reach through openings.

Weak spots:

- Enemy knowledge rules are more complex than their surface tutorials: saw-hide, wary decay, rally range, bell learning, and boss cord learning all need feedback that names the rule after first use.
- The dodge i-frame window is extremely short (first ~0.06 s). Even if intentional, it needs a playtest decision: keep as expert parry-like timing or widen slightly.
- Repetition risk appears when a mastered verb is reused with only distance covered longer. Chapters 2–6 need transformed combinations, not merely more valves.

### Lazzaro — four fun types

- **Hard Fun:** stealth crossings, parries, press timing, Relay timing, boss baiting. This is the dominant key.
- **Easy Fun:** novel machinery, hand mode, bells, routing switches, flood changes, worker remnants.
- **Serious Fun:** restoration, records, upgrades, optional jobs, moral memory, completion.
- **People Fun:** intentionally weak. Pip/Vale/Morrow provide relatedness, but forcing multiplayer or companion comedy would violate the horror fiction. Do not add People Fun features merely to complete the taxonomy.

Healthy session rhythm: Easy curiosity → Hard struggle/fiero → Serious meaning/relief. The audit's job is to protect that rhythm.

### SDT/PENS — autonomy, competence, relatedness, presence

- **Autonomy strengths:** multiple stealth approaches, optional jobs/collectibles, fuse/route choices, press strategies, boss lure choices.
- **Autonomy risks:** one hidden solution perception; opaque enemy memory; input drops; vaults interrupting deliberate dodges/guards.
- **Competence strengths:** readable enemy states, captions, objective markers, station upgrades, deterministic hazards.
- **Competence risks:** failure without a named cause; mastered patterns suddenly changed without a tutorial beat; upgrades whose benefit is delayed until decayed route knowledge appears.
- **Relatedness:** Morrow/Vale/Pip/hand-as-self/worker echoes. Strong narratively, weaker interactively.
- **Presence:** spatial sound, material look, lamp, water, bells. Presence drops sharply when control feels uncommanded.

### Swink — game feel

Confirmed code-level feel risks:

- Wrench contact resolves 0.25 s after press and depends on facing at contact. This creates committed survival-horror weight, but whiffs judged by the player as “I was facing it” need playtest inspection.
- Dodge i-frames are only about the first 0.06 s of a 0.34 s dodge; the remainder is movement, not invulnerability.
- Hurt stagger lasts 0.4 s and cuts speed to 35%; useful consequence, but dropped buffered inputs made it feel less responsive before this pass.
- Vault tween locks movement for ~0.5 s. It is now prevented while dodging, staggered, or guarding.
- Hit feedback exists (hit marker, sound, captions, shake), but environmental timing hazards had less pre-failure explanation than enemy attacks.

### Sharek & Wiebe — challenge/skill instrumentation

Do not aim for uninterrupted flow in survival horror. Target controlled movement among curiosity/control → arousal/worry → temporary anxiety → fiero/relief. Instrument playtests with:

- completion time per section;
- deaths, retries, time stuck, quit points;
- route/tool choices and repeated failures by hazard;
- perceived challenge and skill;
- frustration and workload (NASA-TLX style);
- autonomy, competence, presence, and comprehension self-reports.

Diagnose: high challenge + low skill = frustration; high skill + low challenge = boredom; low/low = apathy; high/high = mastery/fiero.

## 3. Prioritized findings

### P0 — Control trust: dropped dodge/use inputs

**Evidence:** before this pass, `dodge()` returned false during cooldown/stagger and `_update_actions()` ignored use while `_use_cd > 0`; the press was gone.  
**Why it hurts fun:** Swink responsiveness and SDT competence; the player did the right thing at a defensible time and the game silently refused it.  
**Principle:** Schell balance/fairness; Swink instant/predictable control; Sharek frustration avoidance.  
**Implemented:** 0.20 s single-use buffers for use and dodge. Dodge preserves direction if no current input exists. Buffers expire and clear on teleport, hurt, and hand entry.  
**Compatibility:** no save-format change; no new input actions; existing tests reset buffers explicitly.  
**Test:** Overhaul `input_buffering()` covers consume-once, direction memory, and reset. Runtime timing still needs a Godot run and human controller test.

### P0 — Vault conflicts with dodge/stagger/guard

**Evidence:** `_check_obstacles(dir)` ran whenever body mode was active, including during dodge/stagger/guard, and `_vault()` sets mode to busy through two 0.25 s tweens.  
**Why it hurts fun:** a deliberate defensive verb could be replaced by an environmental animation, breaking the player's causal model.  
**Principle:** Swink metaphor/rules consistency; SDT autonomy.  
**Implemented:** obstacle vault checks are suppressed while `_dodge_t > 0`, `_stagger > 0`, or guarding. Normal walking vault behaviour is unchanged.  
**Test:** static condition check now; runtime test should force an obstacle during dodge/guard. This is a remaining runtime test, not a completed one because no Godot binary exists here.

### P1 — Timing hazards explain too little after repeated failure

**Evidence:** PressLine crush teleported and damaged the player with sound/visual timing cues but no explicit first-failure explanation; Relay zaps returned the hand with a toast but did not name the anticipatory flicker/pad solution.  
**Why it hurts fun:** Koster pattern learning fails when feedback is noise; Dillon anger attaches to the system instead of fear of the machine.  
**Implemented:** press crush now captions “the press catches him”; after the second press hit a one-time toast names the long lift and die-block jam. After the second Relay zap a one-time toast names the pale flicker and insulated pad.  
**Compatibility:** session-local counters only; no persistent flags; no difficulty change.  
**Test:** Overhaul checks hint unlock at the second failure for both panels.

### P1 — Enemy knowledge rules are fair but under-narrated

**Evidence:** locker memory, knuckler rally, bell/cord learning, and wary decay are implemented; feedback is mostly captions/toasts and enemy behaviour.  
**Hypothesis:** competence rises when the game names the rule once: “It saw the locker”, “The call carries”, “The bell has learned your hand”. Some of this exists in 1.0.0 captions; verify in playtest whether players can verbalize the rules after encounters.  
**Next test:** post-encounter rule recall interview; add only missing micro-captions.

### P1 — Mid-game novelty relies on combination, not escalation

**Evidence:** chapters reuse valves, levers, hand ports, seals, and stations with new layouts/enemies. Float Works is stronger because its verb changes obstacle state; weaker panels risk checklist rhythm.  
**Hypothesis:** boredom appears when the player can predict the next three interactions.  
**Next improvement:** before adding mechanics, rotate constraints in existing panels: enemy + timing, hand + routing, water + noise, darkness + limited lamp. Measure voluntary exploration and quit points first.

### P2 — Dodge i-frames may be too strict for the intended audience

**Evidence:** invulnerability ends after ~0.06 s although the dodge lasts 0.34 s.  
**Hypothesis:** this is excellent for expert parry feel and poor for learnability. Do not change blindly.  
**Playtest A/B:** current window vs. first ~0.12 s. Success is not merely fewer deaths; it is fewer “the game ignored me” reports without loss of tension.

### P2 — Upgrade pacing can arrive after the learning it modifies

**Evidence:** five upgrades cost 6–10 parts; parts come from salvage/jobs/annex rewards; bell/cord learning becomes salient only after repeated use.  
**Hypothesis:** lens/soles/grip are strong competence rewards, but players may meet decay before they can buy the mitigation that makes decay readable.  
**Measure:** parts at first station, time to first purchase, upgrade chosen, and whether purchasers verbalize why.

### P2 — Restoration reward is sometimes only a stage flag

**Evidence:** many interactions set flags/objectives and checkpoint; fewer immediately change the visible world beyond a door/lamp/state already required for progress.  
**Hypothesis:** visible restoration (light returns, water lowers, machinery settles) creates Pride/Joy relief and Serious Fun. Audit each chapter for one “the place feels repaired” beat that is not just an exit door.

## 4. Implemented in this pass

| Change | Files | Risk |
|---|---|---|
| 0.20 s use/dodge input buffering with expiry and clears | `Player.gd`, `Overhaul.gd` | Low; no new actions or save fields |
| Suppress vault during dodge/stagger/guard | `Player.gd` | Low; normal vaults unchanged |
| Press crush caption + second-failure pattern hint | `PressLine.gd`, `Overhaul.gd` | Low; session-local counters |
| Relay second-zap pattern hint | `RelayGallery.gd`, `Overhaul.gd` | Low; session-local counters |
| Tape-limit toast now uses the active `max_tape()` instead of always saying four | `Level.gd` | Trivial; text-only, upgrade-aware |

No content was added. No enemy stats, hazard periods, damage, or difficulty values were retuned blindly.

## 5. Playtest protocol and measurable criteria

Run 5–8 players per build if possible, think-aloud during first-time sections, then short questionnaires. Do not average away a single “input ignored” report; classify every failure as system-caused, knowledge-caused, execution-caused, or genuinely ambiguous.

Collect per section:

- time to first success, attempts, deaths, resets;
- hazard failure counts (press, strip, scraper, enemy detection, boss sweep);
- routes/tools chosen and changes after failure;
- voluntary detours/collectibles/jobs;
- pause/quit points and exact preceding event;
- perceived challenge, skill, frustration, workload;
- autonomy items: “I could choose my approach”, “I felt forced into one solution”;
- competence items: “I understood why I succeeded/failed”, “I could predict the enemy/hazard next”;
- presence items: “controls were intuitive”, “I felt physically there”;
- rule recall: locker memory, bell learning, pad safety, press double-stamp, boss water/sound rules.

Suggested decision thresholds for the next build (tune after first cohort):

- **Control trust:** zero reports of an on-time dodge/use press being ignored. Any recurrence is P0.
- **Learnability:** at least 80% can explain press timing and Relay strip timing after second failure without researcher prompting.
- **Frustration:** no section with median frustration above the midpoint unless players also report high competence and desire to continue.
- **Boredom:** flag any 10-minute window with zero voluntary detours, zero route changes, and low challenge reports.
- **Autonomy:** flag any encounter where most players report only one viable solution while telemetry shows an unused alternative.
- **Replay value:** returning players should finish faster mainly through route knowledge, not through skipping seen interactions blindly.

## 6. Backlog in implementation order

1. Runtime-verify buffered input and vault suppression in Godot; force obstacle during dodge/guard in a test scene.
2. Playtest dodge i-frame width as an A/B; do not retune before evidence.
3. Add missing one-time rule captions only where recall interviews fail.
4. Audit each chapter for a visible restoration reward beat.
5. Rebalance upgrade information: show parts/next affordable upgrade at stations and journal; consider earlier lens/soles visibility, not cheaper prices blindly.
6. Add telemetry-ready counters behind existing test/debug hooks only if playtests need them; do not ship analytics without consent/design purpose.

## 7. Regression checks performed here

- Static tab/brace/paren checks passed for edited GDScript files.
- Patch anchors were unique and applied exactly once.
- New Overhaul checks cover buffering consume-once/direction/reset and second-failure hint unlocks.
- No Godot executable was found in the sandbox (`godot`, `godot4`, `/usr`, `/opt` probes), so headless suites were **not executed**. Run:
  - `godot --headless --fixed-fps 60 --path . res://tests/Overhaul.tscn`
  - then Combat, Systems, SetPieces, and Playthrough suites from `QA_REPORT_1.0.0.md`.
- Save compatibility: no new persistent fields; hint counters are session-local.

## 8. Bottom line

The game does not need a new seventh chapter to become more fun. It needs players to trust their inputs, understand rules after failure, see restoration rewarded, and meet transformed combinations of verbs they already own. That is the design direction for the next iteration.
