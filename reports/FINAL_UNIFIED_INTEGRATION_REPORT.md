# Final Unified Integration Report — Last Shift Below

**Unified branch in this session:** `arena/e430ce11-game-skeleton-game` (pushed, PR #3 → `main`)
**Requested target name:** `release/final-unified` — Arena fixes the session branch name and does not
allow creating/pushing a differently named branch from this session, so the unified content lives on
the branch above; rename/push it as `release/final-unified` outside Arena if wanted. No original
branch was deleted, rewritten, or force-pushed. Nothing was merged into `main`, tagged, packaged,
or released by the final workflow.

## Branches integrated (discovery first, then merge)

Baseline: `main` @ `615d7e8` (Godot 4.4 project via PR #1).

| Branch | Unique valuable work integrated |
|---|---|
| `arena/19c57ff0-game-skeleton-game` | Recorded dialogue system (`VoiceCatalogue`, 386 required + 9 optional clips), Fish Audio tools, audio plan/manifest, runtime audio verification. Already contained `release/integration-candidate`, `perf/adaptive-graphics`, `enjoyment/second-pass`. |
| `arena/c0933416-game-skeleton-game` | QA fixes: `_sync_mouse()` pointer capture sync (`Main.gd`), responsive title scaling (`TitleScreen.gd`). |
| `arena/85026586-game-skeleton-game` | First-time player full playthrough report (`reports/FIRST_TIME_PLAYER_FULL_PLAYTHROUGH.md`). Its gameplay commits were already ancestors of the branches above. |
| `arena/723a5ddb-game-skeleton-game` | Original zip extraction. Content already in `main` via PR #1 with an identical tree hash, so recorded with an `ours` merge to preserve the evolved tree (no file reverted). |
| `enjoyment/second-pass`, `perf/adaptive-graphics`, `release/integration-candidate` | Contained via ancestry in the branches above (verified, not assumed): openings/Pip guide/finale relay, adaptive graphics + atomic saves + occlusion + export tooling, save-compat fixtures and package verifier. |

Ancestry verified after merging: every branch tip above is an ancestor of the unified branch;
zero files missing versus any branch (1,411 files).

## Important features preserved

Core gameplay/player, combat & enemy AI (memory/rallying, openings, dodge/counter), all 13 level
ids + side wings + set pieces, dialogue/narrative (3 delivery paths), recorded voice with system-TTS
fallback, cinematics/director, UI/menus/journal/settings, atomic saves with backup fallback +
old-build save fixtures, missions/jobs/collectibles/echoes, 3 endings + epilogue/credits,
adaptive graphics (5 presets + Auto), occlusion culling, benchmark/launchers.

## Systems rewritten or consolidated

- **Dialogue voice (consolidated, not merely merged):** one path — `Sfx.play_dialogue/voice_duration`
  + `VoiceCatalogue` (exact-text and combined-source resolution, optional clips opt-in only) — now
  used identically by UI dialogue, Director scenes, and Cinematic cards, with duration-based pacing
  and stop-on-advance/pause handling. System TTS remains only as fallback when no recording exists.
  Static audit: 395/395 catalogue clips have files; 0 manifest texts missing from scripts;
  settings keys used ⊆ defined.
- **Saves:** single atomic write (tmp → backup → rename) with damaged-save backup recovery —
  this intended behavior is what the one UICheck failure exposed (see Conflicts).
- **CI (consolidated):** audio-verification workflow retargeted from the dead
  `arena/19c57ff0` trigger to the unified branch + `main`; new `integration-verification.yml`
  runs import + all suites + occlusion and publishes evidence to `godot/docs/integration/`.
  Suites are HOME-isolated (shared `user://` leaked a valid `.bak` across suites).
- No game-code rewrites were required: all merges applied cleanly with `ort`, and
  HEAD-vs-tip diffs confirmed each file kept the correct branch's version
  (e.g. `Sfx/UI/Settings` audio family from `19c57ff0`; `Main/TitleScreen` QA fixes from
  `c0933416`; `UICheck` kept the superset version).

## Conflicts resolved

1. `19c57ff0` vs `c0933416` differing in 13 script/test files — resolved by ancestry
   (additive-only differences verified per file; nothing dropped).
2. `723a5ddb` unrelated history — `ours` merge (identical tree in `main` via PR #1).
3. UICheck "corrupt save does not offer Continue" failed once in CI because a previous suite's
   valid `save_auto.json.bak` legitimately triggered backup recovery. Fixed by per-suite HOME
   isolation in CI; game behavior was correct and unchanged.

## Excluded — and why

- **No valuable feature was excluded.** The only non-replayed history is `723a5ddb`'s duplicate
  pre-PR commits (content preserved via PR #1); replaying them would have reverted evolved files.
- The CI export job used for one-off verification was removed from the final workflow
  (tests only; no packaging/export). Disclosure: before that instruction arrived, CI run
  52639471546 exported a Linux binary as a verification artifact and it passed export
  (smoke-run step itself timed out — an environment issue, not a game script error).
  It was not published as a release.

## Tests actually executed (Godot 4.4.1, GitHub Actions, this branch)

Import clean (0 script errors). Integration run **52640974226 — success**:

| Suite | Result |
|---|---|
| Playthrough | 502 steps, 0 failures |
| Systems | 43 steps, 0 failures |
| Combat | 81 checks, 0 failures |
| Enjoyment | 43 checks, 0 failures |
| Overhaul | 59 checks, 0 failures |
| Pass2 | 68 checks, 0 failures |
| PerfSystems | 53 checks, 0 failures |
| SaveCompat (v100/v101 fixtures) | 435 checks, 0 failures |
| SetPieces | 208 checks, 0 failures |
| Wings2 | 105 checks, 0 failures |
| Expansion | 105 checks, 0 failures |
| UICheck | 229 checks, 0 failures |
| OcclusionCheck | 0 views differ (20 views) |

Recorded-audio runtime (workflow run **52638719351 — success**, evidence in
`godot/docs/audio/runtime/`): **529 checks, 0 failures**, 395 clips loaded, PulseAudio PCM
capture measured non-silent. Evidence logs: `godot/docs/integration/run-52640974226/`.

## Remaining integration issues

1. Voice quality is machine-measured only; no human listening pass (per audio report).
   (Automated integrity *was* verified for all 450 `.ogg` files: every file decodes,
   none silent, none clipped, none truncated — 34.7 minutes total.)
2. Screenshot/visual suites (Shots, Capture, Viewer, Look, UIShots, WingShots, Cine) are not
   executed in CI. The Bench scene now runs in CI as an informational (non-gating) step.
3. Windows export preset exists but was not re-verified (export removed per instructions).

## Post-report fixes (follow-up pass)

- `.fish_audio_state.json` synced with the 395 clips present on disk (was 0 completed + a
  stale 402 failure for a clip that exists); `fish_audio_batch.py --dry-run` confirms 0 pending.
- `Sfx.quit_game()` now awaits process frames around its settle timer so deferred frees flush
  before exit — the intermittent "ObjectDB instances leaked at exit" warnings that moved
  between suites across CI runs (all checks always passing) no longer appear
  (verified in run 52648043070: 0 leak warnings and 0 failures across all suites, audio 529/0).
- Editor GDScript warnings cleaned up in code (not suppressed): enum casts
  (`INT_AS_ENUM_WITHOUT_CAST`), integer-division sites made explicitly float/truncating,
  shadowed parameters/locals renamed (`name`/`size`/`range`/`set_name`/`pos`/`hidden`/`show`/
  `owner`/`speaker`/`piece`/`dot`/`vale`/`solid`/`basis`/`scale`), a standalone ternary in
  Diorama rewritten as if/else, a confusable local in Rig renamed, and four unused variables
  removed. The red D3D12 errors in the editor are a machine GPU-driver issue (Godot falls
  back to OpenGL/ANGLE) — not a project defect.

## Screen adaptation (follow-up pass)

The game now adapts to all screens — small windows, 16:10 and 4:3 laptops, ultrawide
monitors and 4K displays:

- **Window sizes**: the Screen page offers 1024×768 up to 3840×2160 including 16:10
  (1920×1200, 2560×1600) and ultrawide (2560×1080, 3440×1440); the window has a minimum
  size of 800×450 and a saved size larger than the current display is clamped on-screen.
  Interface scale range widened to 0.7–1.5 (was 0.8–1.25).
- **HUD/menus**: subtitles, captions, the interaction prompt, the work-order tag and the
  resonance tuner size themselves to the window instead of fixed pixel offsets. Every
  modal plate (menus, pause, confirm dialogs) is clamped to the screen and scrolls when
  its content is taller than the window; the Settings plate and the Journal book do the
  same. The title screen scales down to small windows instead of overflowing.
- **Camera**: the authored vertical FOV is tuned at 16:9; on narrower aspects (4:3,
  16:10, portrait, small windows) the player, hand and story-scene cameras widen it so
  the horizontal view is preserved. Story dioramas render at the window's aspect (the
  container sizes the sub-viewport) instead of stretching a fixed 16:9 frame.
- **Verified**: UICheck layouts now cover 800×600 to 3440×1440 at UI scales 1.0/1.25 with
  panel/HUD/FOV/diorama-aspect assertions — 459 checks, 0 failures, all other suites
  unchanged (0 failures), import clean, on integration run 52780934401 and audio run
  52780934372. (One intermediate run showed the known intermittent exit-leak warning in
  two suites with all checks passing; the final run has none.)
- **Subtitle readability** (follow-up): the gameplay subtitle panel is now measured from
  the actual text so its backing always covers every line, the sound caption stacks above
  it instead of overlapping, and the backing opacity is floored at 0.72 (default 0.8) with
  a full border and shadow. Director cutscene letterbox bars grow to fit the measured
  subtitle block, and story-card text gained outlines over a backing band sized to the
  text — previously long lines spilled off the bar/band onto bright scenes. UICheck
  asserts the text stays inside its panel and the caption never intersects it
  (495 checks, 0 failures; integration run 52802089188, audio run 52802089149).
- **Goal clarity** (follow-up): first-time players could not tell what each district's
  job was — the current step was stated once and the HUD tag faded to 55%. The journal's
  work-order page now opens with a per-district brief ("TONIGHT'S JOB") for all 13 levels,
  the prologue objectives name the exact keys (move/mouse/interact/lamp) and why each step
  matters, every fresh chapter intro ends with a 6-second toast of the first objective,
  the HUD tag rests at 75% alpha, and the cryptic objectives (Bell Chamber lure, Lantern
  Street fuses, Ch6 stabilise) were reworded into plain instructions. Recorded dialogue
  is untouched. Verified: integration run 52806094563 and audio run 52806094397, both
  success (UICheck 496 checks, 0 failures).
- **Title screen overlap** (follow-up): commit `a6cae56` had changed the title column
  from `VBoxContainer` to a plain `Control` while adding responsive scaling, so the
  header, logo, tagline and nav all drew at the column origin on top of each other at
  every resolution (the `fits` checks only verify on-screen, not overlap, so CI stayed
  green). Restored `VBoxContainer`; the scaled lock-up then overflowed the column height
  and pushed Quit off the bottom, so `_fit` now measures the column and shrinks the
  scale until it fits. UICheck asserts the column children stack without overlap
  (514 checks, 0 failures; integration run 52884698232, audio run 52884698151; the run
  shows the known intermittent exit-leak warning in Systems only).
- **Game icon** (follow-up): the supplied skull-and-hard-hat artwork is now the project
  icon — `icon.png` (256×256) for the editor/taskbar and a multi-size `icon.ico`
  (16–256px) wired into the Windows export preset (`application/icon` with
  `modify_resources` enabled), so exported builds carry it in the `.exe`. The placeholder
  `icon.svg` was removed. No build was produced; this only sets the icon future exports
  will use. Verified by integration run 52897243006 (UICheck 514/0, import clean); the
  audio workflow correctly did not trigger (no script/asset paths changed).
- **Arabic translation (opt-in)** (follow-up): an optional Arabic text layer was added at
  the player's choice — **Settings > Subtitles > Language > "Arabic translation"**, off by
  default, never auto-detected or auto-applied. A new `Loc` autoload holds a 1,028-entry
  English→Arabic table covering dialogue lines, objectives and district briefs, interact
  labels, sound captions and toasts, Director/Cinematic cards, journal data (briefs,
  collectibles, equipment, field manual), menus, settings, HUD readouts, chapter titles
  and world signage. The translation is applied only at display points (subtitle/caption
  bars, prompts, objective tag, cards, menus, signs); `Sfx` voice lookup is keyed to the
  recorded English text, so **enabling Arabic never changes which English voice clip
  plays** — there is no Arabic dubbing, by design. The game already shipped IBM Plex Sans
  Arabic as the fallback in every UI font, so Arabic renders in the existing typefaces.
  Title screen, settings rail, prompts and the objective tag re-render in place when the
  toggle flips. Two implementation notes: the method is named `Loc.translate` because
  `tr` would override `Object.tr` (caught by CI import), and objectives composed with
  live counters/keys freeze the language chosen when the step was set. Verified:
  integration run 52950569679 and audio run 52950569690, both success (UICheck 532 checks,
  0 failures — including an Arabic section: default-off, persistence, English voice keying,
  prompt/objective/subtitle rendering, and title/settings fits with Arabic on at 800×600;
  Playthrough 502/0, SaveCompat 435/0, SetPieces 208/0, Systems 43/0). Known partials: the
  adaptive-graphics status sentence in Settings > Graphics keeps its system-generated
  reason clause in English, and a handful of fully dynamic signs (gauge needles' numeric
  readouts) stay numeric/universal by design.
- **Studio intro over the boot delay** (`godot/addons/jamami_intro/`, `godot/boot_splash.png`):
  the JAMAMI Studios logo animation (7.5 s, drawn in code, sound in `intro.ogg`, skippable)
  plays over the title build instead of a grey screen, and the boot splash shows the
  finished-logo poster with a matching paper background while the engine loads. `Main.gd`
  adds the intro only when Main is the real main scene (skipped headless, for benchmarks,
  and when test scenes embed Main as a child — CI runs under Xvfb, where the overlay
  otherwise ate Escape/J input). Verified: integration run 52963227004 and audio run
  52963227059, both success (UICheck 535 checks, 0 failures — including an intro section:
  boot splash setting, tree entry, and self-freeing at the end; Playthrough 502/0,
  SaveCompat 435/0, SetPieces 208/0, Systems 43/0). Note: Godot 4.4.1 exports can miss the
  custom splash image in the PCK (upstream issue #109355); the in-engine intro is unaffected.
- **Intro black-screen fix**: on slow machines the intro's 0.05 s frame-delta clamp made its
  timeline crawl at very low fps (shader compilation during boot), leaving the screen on its
  black fade-out tail. The clamp is now 0.25 s, and `Main` carries a failsafe — it frees the
  intro on its `finished` signal and force-frees it after 12 s wall-clock however it stalls —
  so the title always appears. Verified: integration run 53013309944 and audio run
  53013309961, both success (UICheck 536 checks, 0 failures, including a stalled-intro
  failsafe check).
- **Version 1.1.0 applied** (`1242f9c`, from `last-shift-1.1.0.patch`): menu display fixes
  (modal plate fill/re-measure, notices under menus, left-aligned title column, 2 px nav
  rules), new `Smooth` autoload (lamp shadow budgets 0/0/3/4/10 with hysteresis, loading
  veil on level changes, threaded model/texture warm-up), version bump to 1.1.0. Per the
  patch's own changelog, the studio intro addon, boot splash image and Main failsafe are
  removed: `UI.push` pauses the tree when the title opens, which froze the pausable intro
  (and failsafe) at t=0 on a black screen — the root cause of the reported black screen.
  The Arabic `Loc` table is preserved (+1 entry). No exports regenerated. Verified:
  integration run 53049449033 and audio run 53049449057, both success (UICheck 541/0,
  Playthrough 502/0, SaveCompat 435/0, SetPieces 208/0, Systems 43/0, PerfSystems 54/0).
  Unverified per the patch changelog: frame rate on a real GPU, the Windows executable,
  and the OcclusionCheck/AudioRuntime suites under software rendering.
