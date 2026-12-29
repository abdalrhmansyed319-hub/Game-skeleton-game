# Release integration: `release/integration-candidate`

**Status: integration candidate, NOT release-ready.** Not merged into `main`.

## Branches inspected
| Ref | Tip | Result |
|---|---|---|
| main | 615d7e8 | ancestor of everything |
| arena/723a5ddb-game-skeleton-game | 3f3602b | already in main |
| arena/85026586-game-skeleton-game | f3b6879 | 14 commits over main; base of the candidate |
| enjoyment/second-pass | 3fc4f98 | 2 commits over f3b6879; merged |
| perf/adaptive-graphics | 657d5e8 | 8 commits over f3b6879; merged |
| refs/pull/1/head, refs/pull/2/head | 3f3602b, f3b6879 | same commits as above |
| refs/pull/2/merge | ebc0119 | GitHub's synthetic test merge of the older dd480f1; no unique work, excluded |

## Commits
- Through the base: dd480f1 c0828a8 ac45f71 b94ea9e b669bb2 484bfc5 be408d2 4092462 28a72aa ae861f0 35f5d07 f066f16 1e89c7c 682c3cb f3b6879
- Enjoyment: 6ba612b 3fc4f98
- Adaptive graphics: a32fec9 2b12cc8 b8c8f27 e3c6788 acd6e58 ca2f968 5793aac 657d5e8
- Excluded: only the synthetic ebc0119.

## Plan followed
1. Start at f3b6879 (common base). 2. `merge --no-ff` enjoyment (gameplay). 3. `merge --no-ff` perf.
4. Compare tests with base and both parents. 5. Prove save/settings compatibility with real old files.
6. Verify exported packages. No rebase, squash or branch deletion.

## Conflicts
No textual conflicts. `README.md` and `Level.gd` were changed by both in separate hunks
(Pip guide vs. occluders/environment/lamps) and auto-merged. No gameplay code was edited.
Test-only fixes:
- UICheck clicked in the same frame as a UI-scale change (failed on f3b6879 too): waits 3 frames.
- UICheck required SSR under High even on Compatibility, which now disables it: requires it on Forward+ only.

## Verification
Linux sandbox, 2 cores, 1.9 GB, **software GPU (llvmpipe) only**.
- 12 headless suites, 1915 checks, 0 failures, incl. PerfSystems (53) and SaveCompat (435: saves/settings from 615d7e8, dd480f1, be408d2, 3fc4f98, 657d5e8).
- Playthrough: all chapters and all three endings (enemies removed, health topped up).
- Linux package, OpenGL: menu, 13 locations, save/reload, 5 presets, Auto, 3 endings.
- Linux package, Forward+ (Mesa 25): 13 locations, 3 endings, presets 0-2 rendered. High/Ultra ran out of memory.
- Windows package under **Wine**, OpenGL: menu, 13 locations, presets 0-3, endings. Ultra ran out of memory.
  Default renderer: Forward+ initialised, run did not finish within 120 s.
- Fallback with no Vulkan driver -> OpenGL; `--safe-graphics` -> Very Low.
- Auto on real slow frames: stepped to the floor and held.
- Occlusion pixel check: 52 views / 13 locations, 0 differ (Compatibility). Not completed on Forward+
  (Mesa 22 crashed compiling shaders, also on pre-branch base; not rerun after the Mesa upgrade).

## Blockers before release
1. No run on real GPU hardware: frame rate, visuals, High/Ultra, Forward+ occlusion are unproven.
2. No run on real Windows; launchers (.bat) not executed.
3. No human playthrough with enemies active, with audio, keyboard/mouse and gamepad. The new openings,
   Pip guide and finale relay have automated coverage only.
4. Debian's Mesa 22.3 software Vulkan crashes on the game's shaders; test one older Linux GPU/driver.
5. Memory use was not profiled on a GPU; packages have no version bump, signing or icon resource
   (`application/modify_resources=false`).
