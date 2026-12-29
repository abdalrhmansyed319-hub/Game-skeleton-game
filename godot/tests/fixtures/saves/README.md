# Save and settings fixtures

Real files written by earlier builds, used by `tests/SaveCompat.tscn`. Do not hand-edit them.
Each folder holds 8 saves (every chapter, plus a half-finished finale) and a `settings.cfg`.

| Folder | Commit | Settings chosen when written | Must migrate to |
|---|---|---|---|
| main | 615d7e8 | Low preset | `low` |
| v100 | dd480f1 | custom (SSR off, 90 % scale) | `custom` |
| v101 | be408d2 | untouched defaults | `auto` |
| enjoy | 3fc4f98 | untouched defaults | `auto` |
| perf | 657d5e8 | untouched defaults | `auto` |

The preset names the older builds used differ: `apply_preset(0)` was "Low" before the adaptive system.
