# Last Shift Below — Remaining Work Roadmap (to Release)

Date: 2026-12-28 · From build `1.0.1` (branch `arena/85026586-game-skeleton-game`)  
Judgment today: **RELEASE CANDIDATE — REQUIRES FINAL TESTING** (see `FINAL_RELEASE_READINESS_REPORT.md`).  
Estimates are focused-work days for one experienced Godot developer; elapsed time assumes part-time + playtester scheduling.

## Sequence

### Step 0 — Real Godot environment + full suite run · 0.5–1 day (+1–3 days fallout buffer)
- Install Godot 4.4.1 (project `config/features` = 4.4) on a desktop/CI machine; first run `godot --headless --path . --import`.
- Run, in order: `Overhaul`, `Combat`, `Systems`, `SetPieces`, `Playthrough`, `Expansion`, `Wings2`, `UICheck` (commands in `QA_REPORT_1.0.0.md`). Fix any failures; budget the buffer above — first-ever execution of these suites on this branch may surface latent issues (that's the point).
- Exit criterion: all suites green, or every failure triaged into the bug report with an owner-fix.

### Step 1 — Manual smoke walk · 0.5 day
- New game → Prologue → Ch1 on keyboard *and* gamepad; save/load round-trip (continue + manual slots); death → checkpoint retry; Ch6 → each ending path via the `final` slot; wing-gate beeline test. Watch the log for errors/warnings throughout.

### Step 2 — Human playtest cohort · 2–3 days sessions, ~1 week elapsed
- 5–8 first-time players, moderated think-aloud (protocol: `SCIENCE_BASED_DESIGN_OVERHAUL.md` §8 / Readiness §7).
- Log per-objective times, deaths, stalls, and the specific probes: first-windup recall, preset uptake, job noticing, wing-gate reaction, Echo→Relay fatigue, boss curve.
- Exit criterion: measured objective times replace GDD guesses; top-3 confusion/boredom points identified with timestamps.

### Step 3 — Playtest fixes · 2–5 days (scope set by Step 2)
- Fix only what sessions evidence. Candidates if they surface: fan-timing teach, gauge-toast compression, tuner reminder at first speaker, journal discoverability, toast timings.
- Re-run Step 0 suites + a 2-player confirmation pass on changed sections.

### Step 4 — Optional encounter trials (only if Step 2 shows mid/late monotony) · 3–6 days + retest
- Trial A: one designed later lurker nest (new tell placement, not a bare spawn).
- Trial B: one combined-encounter beat in Ch5 (paired pressure with a fair out).
- Each gated post-trial by the relevant suite (`Combat`, `Playthrough`) and a fresh-player check; discard if it reads unfair.

### Step 5 — Feel & performance pass on target hardware · 2–4 days
- Swing/camera/hit-stop feel sessions (Swink criteria); profile worst rooms (Ch5, Bell Chamber) at 1600×900 with default + low presets; tune particles/lights only where measured.

### Step 6 — Release assembly · 2–4 days
- Export via existing `export_presets.cfg` (Windows/Linux; macOS if targeted); verify builds boot to title and load a 1.0.0-era save (compatibility spot-check).
- Store assets: key art from `docs/screenshots/1.0.0/` (re-shoot at 1.0.1 if Step 5 changes visuals), capsule text, system requirements from Step 5 measurements.

### Step 7 — RC freeze · 1–2 days
- Branch/tag `1.0.1-rc`, full Step 0 + Step 1 rerun on the exported build, update `CHANGELOG_1.0.1.md` with final test results, flip this roadmap's judgment.

## Totals

| | Focused days | Elapsed (part-time) |
|---|---|---|
| Steps 0–2 (evidence) | 3–4.5 | ~1–1.5 weeks |
| Steps 3–5 (fixes/polish) | 7–15 | ~2–3 weeks |
| Steps 6–7 (assembly/freeze) | 3–6 | ~0.5–1 week |
| **Total to READY FOR RELEASE** | **≈12–20 days** | **≈3–5 weeks** |

## Criteria to flip the judgment to READY FOR RELEASE

1. All headless suites pass on the release binary's project.
2. Exported build completes new-game→ending manually, keyboard and gamepad.
3. Playtest cohort (≥5 first-timers) finishes the opening 15 minutes without moderator rescue; no Critical/High findings open.
4. Performance ≥60 fps at 1600×900 on the stated minimum target (or requirements adjusted to measured reality).

## Risks

- First suite execution may reveal latent runtime bugs (budgeted in Step 0 buffer; could grow if `Playthrough`'s long route desyncs).
- Playtests may indict long-stable design choices (Echo→Relay adjacency) whose fixes are days, not hours — Step 4 is deliberately optional and gated.
- No schedule risk from content: there is nothing left that *must* be built; all remaining work is validation and targeted fixes.
