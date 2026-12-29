# 1.0.0 screenshots — provenance

These four frames were **not** captured in the sandbox used for the 1.0.0 code
changes (that environment had no Godot binary). They are genuine captures from
the project's own capture script, supplied with the previous model's delivery
archive (`develop-last-shift-below (1).zip`, web delivery page), where each
frame was labelled as **staged** — the game state was set up by the capture
script, rendered in software/OpenGL. They were copied into this repository
unchanged (verified byte-for-byte against that archive, JPEG dimensions
checked):

| File | Size | Scene (label from the capture script) |
|---|---|---|
| `locker.jpg` | 1280×720 | A ragpicker comes to the locker it saw Morrow climb into (staged) |
| `press_carry.jpg` | 1280×720 | Press Line: carrying the die block (staged) |
| `relay_pad.jpg` | 1280×720 | Relay Gallery: parking the hand on a rubber pad (staged) |
| `boss_trap.jpg` | 1600×900 | Bell Chamber: the Choir trapped under the bell, Morrow on the duckboards watching (staged, OpenGL renderer) |

They illustrate the places/mechanics the 1.0.0 changes touch. They are **not**
evidence that the 1.0.0 code in this repository was run — see
`../../../QA_REPORT_1.0.0.md` for the exact testing status.
