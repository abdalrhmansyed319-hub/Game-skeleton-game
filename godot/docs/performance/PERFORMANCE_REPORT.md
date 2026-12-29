# Performance & adaptive graphics report

Engine: Godot 4.4.1. Branch: `perf/adaptive-graphics`, based on `arena/85026586-game-skeleton-game` (f3b6879).
It also merges cleanly with `enjoyment/second-pass` (trial merge only; tests were not run on the merged tree).

**Every measurement here was taken on a software GPU (llvmpipe, Mesa 25.0.7) in a 4-thread, 4 GB Linux VM.**
No physical graphics card, Windows PC or laptop was available. Frame times show relative cost on this
machine only. Nothing here shows that the game is smooth on any particular real computer.

## 1. Audit (before changes)

| Area | Finding |
|---|---|
| Renderer | Forward+; engine's automatic OpenGL fallback left on |
| Expensive GPU features | Volumetric fog, SSAO, SSR, glow, 2× MSAA, 4096 shadow atlas, shadowed omni lamps, full-screen water copy and reflection march |
| GI, reflection probes, decals, GPU particles | None used |
| Particles | CPUParticles3D (steam, dust, drips, splashes, sparks); small counts |
| Textures | 17 3D textures, 512–768 px, lossless, **no mipmaps** (heavy speckled aliasing), although shaders ask for mipmap filtering |
| Geometry | Procedural grid levels, MultiMesh in 16 m blocks; up to about 0.5 M primitives per frame; no occlusion culling |
| CPU, physics, AI | Physics under 1 ms; no script bottleneck found. **GPU-bound.** AI was not changed |
| Loading | Level build 40–310 ms; first-visit shader compilation causes the large hitches |
| Settings | Low/Medium/High, apply at once, no hardware detection, no frame limit |
| Compatibility renderer | Repeated errors: "Dual paraboloid shadow mode not supported" |
| Saves | Written in place; a crash mid-write could lose a slot |

The audit used engine counters and timed toggles, not a sampling profiler.

## 2. Hardware detection (`scripts/perf/HardwareProfile.gd`)

Reads the adapter name and type, renderer, physical memory, thread count and screen size. The tier rules,
in order: software renderer → Very low; known weak chip → Low; integrated → Entry; virtual → Low; known
fast card → High/Ultra; other discrete card → Mid; **anything unrecognised → Low**. Under 4 GB or two
threads caps the tier at Low; laptop variants drop one tier. The CPU name is recorded but not trusted.
The name lists are hints and will age. Auto corrects from measured frame times.

| Tier | Starting preset | Highest Auto may reach (Forward+) |
|---|---|---|
| Very low-end | Very Low | Low |
| Low-end | Low | Medium |
| Entry / integrated | Low | Medium |
| Mid-range | Medium | High |
| High-end | High | Ultra |
| Ultra high-end | High | Ultra |

On Mobile and Compatibility the ceiling is High.

## 3. Presets (`scripts/perf/GraphicsPresets.gd`)

| Setting | Very Low | Low | Medium | High (original look) | Ultra |
|---|---|---|---|---|---|
| 3D render scale | 60% | 75% | 85% | 100% | 100% |
| Anti-aliasing | off | FXAA | FXAA | MSAA 2× | MSAA 4× |
| Shadows | none | helmet and key spotlights | + lamps to 12 m | as designed, 20 m | 32 m, soft |
| Shadow atlas | 512 | 1024 | 2048 | 4096 | 8192 |
| Texture filtering | mip bias +0.8 | 2× aniso | 2× aniso | 4× aniso | 16× aniso |
| Volumetric fog | off | off | on | on | on, finer grid |
| SSAO / SSR | off | off | off | on | on, higher quality |
| SSIL | off | off | off | off | on |
| Water | simple shader | no reflections | reflections | reflections | reflections |
| Particles / lamp range | 40% / 60% | 65% / 80% | 100% | 100% | 140% / 125% |
| Glow | off | on | on | on | on |
| Mesh LOD threshold / far plane | 4 px / 60 m | 2 px / 90 m | 1 px / full | 1 px / full | 0.5 px / full |

FXAA is skipped on Compatibility; fog, SSAO, SSR and SSIL exist only on Forward+ and are hidden elsewhere.
FSR 1 upscaling is used on Forward+ for scales of 70–99%. Text and menus are never scaled.
Shadows-off changes the mood noticeably, which is why only Very Low does it. Creatures and level layout are
identical at every preset.

## 4. Auto mode (`scripts/perf/AdaptiveController.gd`)

- Target: the frame limit if set, otherwise 60 fps (30 on very low-end), never above the refresh rate with vsync.
- Judges the **median** frame time of 1 s windows. Stalls over 4 s are discarded.
- Three windows over target × 1.18 → one step down: render scale first (at most 25 points below the preset,
  never under 50%), then the preset. 5 s cooldown.
- Fifteen comfortable windows (and, where GPU time is available, GPU under 60% of budget) → one step up,
  no sooner than 20 s after any change. A step that fails within 30 s is blocked for 5 minutes.
- Paused, in menus, cutscenes, unfocused, or within 6 s of loading: no judging.
- Preset upgrades wait for the next area. Preset reductions show a short notice; scale changes are silent.
  The Graphics page shows the current level and the last reason.
- The learned level is remembered for the same GPU and renderer.

Live run (Compatibility, started at High, 30 fps target): 100% → 80% scale → Medium → 65% → Low in 55 s,
with the reported frame time falling 675 → 158 ms.

## 5. Frame rate and pacing

Limits of 30 / 60 / 90 / 120 / unlimited (90 and 120 offered only if the display supports them), vsync
Off / On / Adaptive / Mailbox. Above 60 Hz, physics ticks at the displayed rate (up to 144) to avoid judder.
Unfocused windows drop to 30 fps. F3 shows average, 1% low, worst frame, spikes, CPU and GPU time, draw
calls and memory. **Frame pacing was not verified on a real display** (a virtual screen has no vsync).

## 6. Optimisations and results

Full tables: [BENCHMARKS.md](BENCHMARKS.md). Raw runs: `data/`.

| Change | Measured effect |
|---|---|
| Mipmaps on 3D textures | Compatibility main menu at High 532 → 184 ms in an isolated test; much less shimmer |
| Occlusion culling built from wall cells | 0.00% pixels changed in 20 views; draw calls up to about 6× lower in closed views |
| Compatibility shadow mode fix | Errors gone; omni lamp shadows stay off there except on Ultra, as players saw before |
| Skip posing hidden rigs, throttle rigs beyond 40 m | Not separately measured; visual only |

- **Compatibility, High:** median frame time about 1.1–3.4× lower than before across the six scenes.
- **Very Low** (both renderers): far cheaper than the old High or Low in most scenes.
- **Forward+, High: no demonstrated improvement.** Results in software varied several-fold between runs of the
  *unchanged* game (bell chamber 187 ms and 676 ms), which is larger than any before/after difference.
- **Forward+, Low:** the new Low is often slower than the old Low in these runs (it keeps lamp shadows, glow
  and FXAA, which the old Low did not have in this form). Very Low is the option below it.
- **Costs:** about 12 MB more video memory on Forward+ (mipmaps). Occasional multi-second compile hitches
  remain, and several Forward+ worst frames were higher in the new build's first visit.
- **Rejected:** VRAM texture compression. In this software renderer BPTC was about 12× slower than lossless;
  that says nothing about real GPUs, so it is worth re-testing on hardware (it would save roughly 37 MB).
- **Not done:** object pooling, background level streaming, AI throttling (no measured need).

## 7. Settings and resilience

Graphics page with Apply, Revert, Restore defaults and a 15 s "keep these settings?" countdown. An unconfirmed
change is undone at the next start if the game dies first. `--safe-graphics` forces Very Low.
A damaged settings file is set aside as `.broken`; wrong-typed values are ignored; 1.0 settings migrate.
Saves are written to a temporary file then renamed, with a `.bak` fallback.
Not handled: running out of memory, GPU driver crashes, and audio device failure beyond the engine's own
dummy-driver fallback.

## 8. Renderers

| Renderer | Status |
|---|---|
| Forward+ (Vulkan) | Benchmarked, all presets. Needs Mesa 25 in this VM: Mesa 22.3 crashed on the *unchanged* game |
| Compatibility (OpenGL 3.3) | Benchmarked; all test scenes run |
| Mobile (Vulkan) | Starts; full benchmark did not finish within the time limit. **Untested** |
| No Vulkan driver | Exported Linux build switched to OpenGL by itself (verified) |
| Direct3D 12, Metal | Not tested |

The default renderer is unchanged. Launchers in the builds start the Compatibility renderer or safe graphics.

## 9. Tests

`tests/PerfSystems.tscn` (53 checks) and the nine existing suites. Final results: all pass except one
`UICheck` check ("mouse click lands at UI scale 1.2") that **already failed before these changes**.
`UICheck` preset indices were updated for the five-preset list. `tests/OcclusionCheck.tscn` needs a real renderer.
Scenes benchmarked: main menu, prologue, ch2 combat, ch3, bell chamber, ch6. Chapter transitions are covered
only by load times; the ending cutscenes and interludes other than the bell chamber were not benchmarked.

## 10. Hardware tested and minimum

| Configuration | Tested |
|---|---|
| llvmpipe software GPU, 4 threads, 4 GB, Linux | yes |
| Any physical GPU, any Windows or macOS machine | **no** |

A weakest supported PC **cannot be stated** from this testing. The Windows build was exported but never run.

## 11. How to measure real hardware

Run `Run benchmark.bat` (or `run-benchmark.sh`) from a build; it writes `benchmark.json` next to the game in
a few minutes and restores your save and settings. Add `--preset=0..4` to compare presets. Please send the
file from a few machines; the tier lists and thresholds should be tuned from those.

## 12. Known limitations

- Mobile and Compatibility limit lights per object, so busy rooms may lose some lamp light there.
- Compatibility looks somewhat darker on some floors than before.
- Auto cannot tell a CPU limit from a GPU limit; on a CPU-bound machine it would lower quality without gain.
- Renderer choice is made at launch, not in the menu.
- Builds are unsigned; Windows may warn when running them.
