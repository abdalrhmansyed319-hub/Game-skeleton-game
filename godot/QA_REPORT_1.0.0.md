# QA report — Last Shift Below 1.0.0

## Test environment (this development run)

- Sandbox with the Godot project source and the Python git/network
  tooling only. **No Godot binary was available**: `godot`/editor
  executables are absent, and downloading the official 4.4.1 Linux
  editor fails in this sandbox because the release-asset host
  (`objects.githubusercontent.com`) is not reachable (TLS connection
  reset), while `api.github.com` metadata itself responds. Apt/npm/PyPI
  offer no Godot editor package here.
- Consequence, stated plainly: **no Godot test suite, import, screenshot
  tool or export was executed for 1.0.0 in this environment.** Nothing
  below claims otherwise. Automated-pass claims from the 0.9.0 reports
  (`QA_REPORT_0.9.0.md`, `ERROR_REPAIR_REPORT_0.9.0.md`) describe 0.9.0
  on the original author's machine and are not re-asserted for 1.0.0.

## What was verified here

| Check | Result |
|---|---|
| Every 1.0.0 code patch applied against a unique anchor (scripted replace with count assertions) | Pass (all-or-nothing per file) |
| Modified `.gd` files use tab indentation consistently, no space-indented lines in new test file | Pass (checked programmatically) |
| Diff review: 9 files modified, defaults preserved (belt direction +1, routing off, bell tier 0 = old radii/cooldowns 60 m/9 s street, 34 m/9 s chamber) | Pass (by construction + diff read) |
| New/changed logic traced against existing call sites (`press_depth`/`powered`/`make_noise` consumers, `tests/SetPieces.gd` press & gallery & street sections, `tests/Combat.gd` boss sections) | Pass (static trace; see DEVELOPMENT_REPORT) |
| Screenshots copied from the supplied delivery archive: file sizes and JPEG dimensions (1280×720 ×3, 1600×900 ×1), one frame visually inspected (boss trap) | Pass — provenance in `docs/screenshots/1.0.0/SOURCE.md`; staged/software-rendered, **not** new captures |
| Web skeleton build (`npm ci && npm run build`) | Not re-run: web files are untouched by 1.0.0 (last verified in the 0.9.0 import commit) |

## What must be run by a human with Godot (exact commands, from `godot/`)

```bash
godot --headless --path . --import                                  # first run only
godot --headless --fixed-fps 60 --path . res://tests/Overhaul.tscn  # NEW 1.0.0 suite
godot --headless --fixed-fps 60 --path . res://tests/Combat.tscn    # perception/combat/boss regressions
godot --headless --fixed-fps 60 --path . res://tests/SetPieces.tscn # press line (uses press_safe now), street bell, relay
godot --headless --fixed-fps 60 --path . res://tests/Systems.tscn
godot --headless --fixed-fps 60 --path . res://tests/Playthrough.tscn
godot --headless --fixed-fps 60 --path . res://tests/UICheck.tscn
godot --headless --fixed-fps 60 --path . res://tests/Expansion.tscn
godot --headless --fixed-fps 60 --path . res://tests/Wings2.tscn
```

New-suite coverage (`tests/Overhaul.gd`): locker memory + search-first +
wary flag; knuckler rally state/cooldown; bell radius/cooldown tiers +
first-ring lure integration; double-stamp depth samples at five cycle
points, `press_safe`, jam flag consumption and belt reversal toggles;
routing toggle shifting `powered()`, hand-through-hatch, parked-hand
survival on the pad and unpadded zap; boss cord tiers + dais exemption.

Highest-risk items for that first real run, in order:

1. `Overhaul.knuckler_rally` — spawns two knucklers at fixed coordinates
   in Ch3; if that ground is solid, positions are still valid for the
   state-logic assertions (no navigation is required), but watch for
   physics warnings from spawning inside geometry.
2. `Overhaul.relay_overhaul` pad section — depends on hand teleport +
   `powered(1)` timing as in `SetPieces.gallery` (same technique).
3. `SetPieces.pressline` with the new last-press double stamp — the
   suite now waits on `press_safe(i)`; if the timed walk is slower than
   the long lift (≈1.8 s incl. cycle wrap), adjust the test pace, not
   the press.
4. Locker-memory triggering in `Playthrough` locker sections — a
   ragpicker that saw Morrow hide will now come and check; playthrough
   hides are mostly unobserved, but confirm no section times out.

## Not tested / limitations

- **GPU/rendering:** not tested (no renderer in sandbox). Visual quality,
  volumetric fog/reflection settings and low-end performance are exactly
  as unverified as in the 0.9.0 notes for this environment.
- **Human playtesting:** none. No playtime number is claimed for 1.0.0.
  Suggested protocol (5+ first-time players, no solution hints, record
  time-per-chapter, confusion points, enemy readability, combat
  responsiveness, locations remembered) is unchanged from the assignment;
  a feedback form should accompany any playtest build.
- **Export/build:** not produced. `export_presets.cfg` is unchanged;
  export requires the editor + templates on a real machine.
- **Audio:** no new sounds; routing/volume behaviour is inherited from
  0.9.0 and unverified here beyond code reading.
- **Screenshots:** the four in `docs/screenshots/1.0.0/` are staged
  captures from the previous model's run (see `SOURCE.md`), included to
  illustrate the touched locations/mechanics. Fresh captures via
  `tests/UIShots.tscn` / `tests/Shots.tscn` should replace them once the
  suites run under a real editor.

## Errors/warnings found during this work

None observed, because no Godot process ran. Static risks are listed
above instead of being silently ignored.
