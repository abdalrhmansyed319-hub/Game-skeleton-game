# Last Shift Below — Final Bug & Regression Report

Date: 2026-12-28 · Build `1.0.1` (branch top `484bfc5` + this pass)  
Classification: CRITICAL (blocks completion / severely damages experience) · HIGH (significantly weakens enjoyment/clarity) · MEDIUM (noticeable weakness) · LOW (polish). **[Verified]** = observed in source/audit this pass. **[Hypothesis]** = needs execution or playtesting — not claimed as a defect.

---

## Findings

### CRITICAL
- **None verified.** Every chapter's objective→exit wiring, save symmetry, and resource references resolve in source (§Verified-clean below). This is a statement about static evidence only; runtime blockers cannot be excluded without executing the game.

### HIGH

**H1 — FxButton inline-`if` lambda (parse risk on every menu button) — FIXED this pass.**
- Location: `scripts/ui/components/FxButton.gd:11` (before fix).
- Evidence: `mouse_entered.connect(func(): if not disabled: grab_focus())` was the only inline-`if` lambda in the project; `gdparse` rejects it (`Unexpected token RPAR`). `UI.button()` (`UI.gd:319`) instantiates `FxButton` for all menus, so a Godot parse rejection would silently kill the script on every button (focus/hover FX dead, error spam in logs).
- Player impact if invalid: degraded menu focus behaviour across title/pause/journal/stations.
- Fix: named `_grab_on_hover()` method, connected in `_ready`. Behaviour identical.
- Effort/risk: trivial / minimal. Test: `gdparse` now passes the whole tree; needs one headless `UICheck` run on a real binary to confirm hover-focus at runtime.

**H2 — Evidence gap: suites never executed on this branch (process risk, not a code bug).**
- Evidence: no Godot binary obtainable in this sandbox (GitHub asset host unreachable, apt/npm alternatives exhausted — see Readiness §5). All nine suites exist but are unrun here; the last three passes added checks (`Overhaul.refinement_checks`) that have never executed anywhere we can observe.
- Impact: unknown-unknowns (runtime errors, physics interactions) may exist despite clean static audits.
- Mitigation: none available in-environment; roadmap Step 0. Test: run suites once a binary exists.

### MEDIUM (design hypotheses — fix only with playtest evidence)

**M1 — Echo Archive → Relay Gallery adjacency.** Both are "be in two places" back-to-back (flagged since the 0.7.0 GDD, structurally real). **[Hypothesis]** felt fatigue unproven. Test: think-aloud at the transition; redesign only if players report sameness.

**M2 — Lurker used once.** The heap-stalker's unique verb (appears behind a turned back) appears only in Ch3's nest; later chapters reuse hunter/pouncer/listener. **[Hypothesis]** variety is sufficient without it; a second nest is roadmap-optional, gated on a designed placement + playtest.

**M3 — Unproven micro-teach timings.** First-windup toast, Ch2 preset hints, Ch4 longer objective, job brass, LOW-water caption: all shipped on reasoning, none observed with a player. **[Hypothesis]** each could be neutral; the toast could also arrive too late to act on. Test: protocols in Readiness §7.

**M4 — Ch6 relay panel abstraction.** Legibility improved (sweep-pause note), but the panel remains menu-matching amid embodied tasks. **[Design decision]** accepted: modal pause makes fake time-pressure dishonest; redesign would need a playtest-shown problem first.

### LOW

**L1 — `tests/Overhaul.gd.uid` absent** (all sibling test scripts have one). Harmless: `Overhaul.tscn` references the script by path only, and Godot regenerates UIDs on import. No action.
**L2 — Version string** was still `1.0.0` after two post-release passes — **fixed** (now `1.0.1` + `CHANGELOG_1.0.1.md`).
**L3 — Settings keys with no `get_v` readers** (`fullscreen`, `vsync`, `render_scale`, `shadow_size`, `ui_scale`): verified read via `values[...]` in `apply_video/apply_window`. Not a bug; recorded to pre-empt future confusion.

## Regression analysis for the last three passes (`b669bb2`, `484bfc5`, this)

| Change | Regression risk & reasoning |
|---|---|
| Enemy first-windup toast + `combat_reminded` flag | Messaging only; state machine untouched. Additive flag; old saves default false → fires once next windup. |
| Ch2/Ch4 objective text | Text only; `Playthrough` route (unpreset selector) unaffected; no suite asserts objective strings except the new checks. |
| `complete_job` +1 brass | Guarded by existing `not id in jobs` append check → paid once. `load_from(keep_found)` re-completes snapshot jobs (no re-pay) and post-checkpoint jobs (pays once, consistent with collectible keep-found semantics). Economy delta ≤ +6 total. |
| Cistern `i2_low_seen`, Ch6 caption | Additive flag/caption; no logic paths altered. |
| Wing toasts, Lantern can toast, Prologue line, relay-panel text | String/UI-text only. `key_label("journal")` verified bound (Tab/J/pad). |
| FxButton method | Identical logic; removes the project's only parser-rejected construct. |
| Version bump | `config/version` only; no save-format impact. |

## Verified clean this pass (static, executed)

- `gdparse` (gdtoolkit 4.8.0): **entire scripts+tests tree parses** after H1 fix.
- All literal `res://` resource targets exist (0 missing) across scripts, scenes, tests.
- Audio: `Sfx.NAMES` ↔ `.ogg` files exact match; no misspelled played names.
- Settings: every `get_v` key defined; video keys verified consumed.
- `kit.glb`: all 38 `Models.piece` names present among its 82 nodes.
- Spawn kinds ⊆ `Enemy.STATS`; gate kinds ⊆ `Gate.gd`; NPC kinds present in `Rig.gd`.
- Markers: literal `pos()/prop()` names resolve per-file (2 explained dynamics, §Readiness §4).
- Save symmetry: every `snapshot()` key is restored; layout-version guard handles pre-wing saves.
- Death path: `start_level` checkpoints unconditionally, so `_recover` always has an auto-save.
- No TODO/FIXME/placeholder content in gameplay code.

## Not verified (requires execution)

Runtime errors, physics/AStar behaviour, enemy navigation in built geometry, boss phases, wing solver/exhaustive checks (`Wings2`, `Expansion`), visual suites (`Capture`/`Shots`), performance, and every feel judgement. These are tracked as roadmap Step 0–1, not as passed tests.
