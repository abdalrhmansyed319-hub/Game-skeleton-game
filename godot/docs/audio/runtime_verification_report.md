# Last Shift Below — real Godot runtime audio verification

- Date (UTC): 2026-12-29
- Branch: `arena/19c57ff0-game-skeleton-game`
- Tested commit: `91cdd80db2f17dfe98a35f490570915f36fcdea1`
- GitHub Actions run: `52617390858`
- Evidence commit: `c09369d6cc7272f4874ee34ea1b84489fbede69a`

## Result

The dedicated runtime pass executed successfully. The final run completed with a clean Godot editor import, `UICheck` with **229 checks / 0 failures**, and the non-headless recorded-audio test with **529 checks / 0 failures**. Godot loaded **395/395 OGG recordings** (386 required and 9 optional).

This is not a claim that every recording was listened to or played end-to-end. The exact executed coverage and remaining limitations are listed below.

## Engine and environment actually used

- Official Godot **4.4.1-stable** Linux x86_64 binary, downloaded from the official Godot release and checked against the release SHA-512 sums.
- Editor import: Xvfb + OpenGL Compatibility, with Mesa Vulkan/lavapipe available for the editor initialization.
- `UICheck.tscn`: Godot headless mode, Dummy audio driver, fixed 60 FPS. This is a real Godot execution of `godot/tests/UICheck.gd`, not static analysis; it does not prove audible output.
- `AudioRuntimeCheck.tscn`: non-headless X11, OpenGL Compatibility/llvmpipe, PulseAudio with a null sink and monitor capture.
- The game's default Forward Plus rendering backend was **not** exercised. The audio/game-logic tests used the Compatibility backend because the runner has no physical GPU.

## Executed checks

| Area | Executed result |
|---|---|
| Complete project import | Godot editor import completed; final `godot-import.log` contains no `ERROR`, `SCRIPT ERROR`, or parse errors. |
| Recorded resource recognition | **395/395** OGGs loaded as non-empty `AudioStreamOggVorbis` resources: 386 required + 9 optional. |
| Existing SFX | The existing SFX bank loaded completely; the runtime test checked `Sfx.bank.size() == Sfx.NAMES.size()`. |
| `UICheck.gd` | **229 checks, 0 failures**, including keyboard/mouse navigation, menus, save/settings behavior, pause and layout checks. |
| Voice bus and volume | `Voice` bus exists and is used by recorded dialogue; full-volume, zero-volume mute, nonzero volume, and dB mapping were checked. |
| Settings UI | The actual Audio settings slider and Subtitles recorded-dialogue toggle were exercised; mute and stop-on-disable behavior passed. |
| Dialogue and subtitles | UI queued-line transitions, subtitle visibility, recorded-duration timing, clearing, and stopping old dialogue passed. |
| Combined recordings | `ch1_red_shoe_01` followed by `ch1_red_shoe_02` played through the real `finished` signal; queue, duration, transition, and final stop passed. |
| Dynamic lines | All 11 concrete formatted turbine/tag/interlock cases resolved and played through the UI path. |
| Optional narration | Optional text did not play automatically; explicit `allow_optional=true` playback selected `journal_01`. |
| Pause/resume | Pause menu paused the tree and stream, playback position stayed fixed, and resume unpaused both. |
| Cinematics | Opening story cards resolved and started their mapped recordings; finishing cards stopped dialogue and restored the tree. |
| In-engine director | The chapter 1 intro scene ran through shot transitions and finished without duplicate Voice players. |
| Scene changes | Chapter 1 to chapter 2 loading and cleanup stopped the previous dialogue. |
| Replacement/no overlap | Starting another line replaced the stream on the single Voice player; stop left no active Voice player. |

The machine-readable results are in `godot/docs/audio/runtime/runtime_audio_verification.json`.

## Measured audio output

PulseAudio's null-sink monitor captured the representative Voice segment while SFX and Ambience were muted for that segment:

- Capture segment: **24,576 bytes / 12,288 samples**.
- Nonzero samples: **10,876**.
- Peak absolute sample: **4,951**.
- RMS: **1117.89** (16-bit PCM scale).

This demonstrates non-silent mixed audio output in the runner. It is not a physical-speaker/headphone listening test and does not establish subjective voice quality.

## Runtime fix verified

`Sfx.stop_dialogue()` now calls Linux TTS stop only when a system-TTS fallback line was actually started. Previously, stopping recorded dialogue could emit `Parameter "synth" is null` errors when no speech engine was installed. The final audio log has no such errors.

The runtime test harness was also corrected for GDScript Variant typing, settings-row lookup, synchronous cinematic start checks, and per-section reporting. No recordings were regenerated and no audio features were added.

## Not verified / remaining limitations

- No human audible listening test was performed; the output device was a PulseAudio null sink monitor.
- All 395 files were loaded and recognized, but not every file was played end-to-end. The playback checks covered representative lines and the scenarios listed above.
- Only `journal_01` was played through the explicit optional-narration API. The other eight optional files were loaded. No automatic `JournalScreen.gd` optional-narration caller was found, so automatic journal UI narration remains unverified.
- A full manual playthrough of every chapter, ending, and cinematic was not performed. The director test covered chapter 1 and the scene-change test covered chapter 1 to chapter 2.
- System TTS fallback was not verified because the runner lacks the speech-dispatcher library. Recorded dialogue does not depend on it.
- Forward Plus rendering and physical audio hardware were not tested.
- Fish Audio was not called by this verification workflow. The preserved checkpoint remains at HTTP 402 for `bell_chamber_break_out_01`; no new generation was attempted.

## Evidence

- `godot/docs/audio/runtime/godot-import.log`
- `godot/docs/audio/runtime/UICheck.log`
- `godot/docs/audio/runtime/AudioRuntimeCheck.log`
- `godot/docs/audio/runtime/runtime_audio_verification.json`
- `godot/docs/audio/runtime/pcm_capture.json`
- Workflow: https://github.com/abdalrhmansyed319-hub/Game-skeleton-game/actions/runs/52617390858

The reusable manual/push workflow is `.github/workflows/runtime-audio-verification.yml`; it does not read Fish Audio credentials or generate recordings.
