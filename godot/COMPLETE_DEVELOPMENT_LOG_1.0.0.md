# Complete development log — Last Shift Below 1.0.0

## Modified

| File | Change | Why |
|---|---|---|
| `godot/scripts/actors/Enemy.gd` | `saw_hide()` + `_locker_goal` (search checks a watched locker first); `_wary_t` slow awareness decay after losing Morrow; `_call_others()` knuckler rally on spotting him; windup-interrupt caption | Enemies remember being cheated by a locker, stay dangerous after a hunt, and knucklers hunt as a pack — the assignment's Priority 1 gaps |
| `godot/scripts/actors/Player.gd` | `hide_in()` captures approach velocity and notifies enemies via `saw_hide(p, vel)` after a successful hide | The locker memory needs the moment of the climb, before teleport zeroes velocity |
| `godot/scripts/levels/LanternStreet.gd` | `_bell_rings` per-cord counters; `bell_radius/bell_cooldown` tiers 60/26/10 m; learning captions | The Listener stops falling for the same shop bell forever |
| `godot/scripts/levels/BellChamber.gd` | `_cord_rings`; `cord_radius/cord_cooldown` tiers 34/18/9 m (dais chain exempt); hesitation caption | The Choir learns bell voices; Phase 2 can no longer be solved by one cord on repeat |
| `godot/scripts/levels/PressLine.gd` | Die block pickup (`i3_die`) + jam at press 2 (`i3_jammed`, locks it open); `belt_rev` lever + `_belt_dir` for slats and player drag; press 3 double-stamps; `press_safe()` helper; jammed-press lamp forced dark; rule signage | Assignment Priority 4 named weak location: timing-only → planning (jam), force direction (belt), and a harder final rhythm |
| `godot/scripts/levels/RelayGallery.gd` | `PAD` insulated parking rect + visual pad/sign; parked hand skips strip/scraper; `route_switch` hand interact toggling `_route_alt` half-cycle shift in `powered()` and its "soon" warning | Assignment Priority 4 named weak location: fixed A→B→C rhythm gains a safe park point and a second timing solution |
| `godot/tests/SetPieces.gd` | Press-line wait condition now calls `l.press_safe(i)` | Test must use the new safe-window definition after the double-stamping press |
| `godot/project.godot` | `config/version` 0.9.0 → 1.0.0 | Release identity |
| `godot/README.md` | 1.0.0 summary paragraph, Dodge row in controls table (binding documented in Settings/Menus since 0.9.0), 1.0.0 reports list | Players/reviewers find the new systems and reports |

## Added

| File | Purpose |
|---|---|
| `godot/tests/Overhaul.gd` + `godot/tests/Overhaul.tscn` | Dedicated 1.0.0 suite: locker memory/search-first/wary, knuckler rally + cooldown, bell tiers + first-ring lure, double-stamp depth samples, jam consumption, belt toggles, routing shift, pad survival vs unpadded zap, boss cord tiers |
| `godot/DEVELOPMENT_REPORT_1.0.0.md` | Audit baseline, implemented/partial/not-done accounting, save compatibility |
| `godot/ENEMY_COMBAT_REPORT_1.0.0.md` | Enemy roster, AI architecture, per-system 0.9.0-vs-1.0.0 status, combat mechanics, known weaknesses |
| `godot/BOSS_ENCOUNTER_REPORT_1.0.0.md` | Bell Chamber structure/phases as built, cord-learning change, test status, remaining issues |
| `godot/LEVEL_DESIGN_REPORT_1.0.0.md` | Variety matrix for all 14 locations, Press Line and Relay Gallery rework details, preserved content |
| `godot/QA_REPORT_1.0.0.md` | Honest test status (no Godot in sandbox), static checks performed, exact commands to run, risk list |
| `godot/CHANGELOG_1.0.0.md` | Player-facing change summary |
| `godot/docs/screenshots/1.0.0/*.jpg` (4) + `SOURCE.md` | Genuine staged captures (locker, press die-carry, relay pad, boss trap) supplied with the previous model's delivery archive, copied unchanged with provenance labelled |

## Deleted / renamed

Nothing. No files, chapters, set pieces, assets or flags were removed;
no save fields were renamed. The previously supplied web-only delivery
archive (`develop-last-shift-below (1).zip` from the other model) was
**not** applied: on inspection it contained only a download web page
referencing a separate ~45 MB `Last_Shift_Below_1.0.0.zip` that it did
not include, so its Godot changes did not exist to transplant. Its four
screenshots are the only artifacts carried over (above).
