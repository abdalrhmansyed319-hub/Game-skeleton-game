# Error repair report — Last Shift Below 0.9.0

Engine: Godot 4.4.1.stable.official.49a5bc7b6, Forward+ (GDScript). Project received as version 0.7.0.

## How the baseline was taken

The untouched project was (1) run with its shipped `.godot` cache, (2) imported headlessly, (3) opened in
the real editor under a virtual display with software Vulkan, and (4) run through its own six test suites.

**About the "31 errors".** I could not reproduce exactly 31. The count depends on how the project is opened:
running from the shipped cache logged 219 error lines (56 distinct messages) in 200 frames; after a clean
import, booting logged 7 error lines from the project; the six test suites logged 240 error lines in total.
All of them came from the causes below. If your list contains a message that is not covered here, send it.

## Errors found

| # | Message as logged | Root cause | Fix | Verified by |
|---|---|---|---|---|
| 1 | `Cannot open file …amb_*.oggvorbisstr` / `…bell.oggvorbisstr`, `Failed loading resource` | 7 audio files absent from the archive: `amb_prologue`, `amb_ch1`, `amb_ch2`, `amb_ch3`, `amb_ch5`, `amb_ch6`, `bell` (only `.import` stubs present) | Regenerated with the project's own `tools/audio.py` and `audio_setpieces.py` (fixed random seeds) | The 48 audio files that *did* ship were regenerated too: same length, waveform correlation > 0.95. UICheck asserts every sound loads |
| 2 | `Invalid assignment of property or key 'loop' … on a base object of type 'null instance'` (Sfx.gd:23) | First missing file aborted `Sfx._ready()` | Files restored; a missing file is now reported by name and skipped instead of aborting | All suites, 0 errors |
| 3 | `Invalid access to property or key 'playing' on … 'Nil'` (Sfx.gd:92) and `stream` assignment on Nil | Consequence of 2: the ambience player was never created. Ambience, mood layers, later sounds and volume settings were dead | Same | All suites |
| 4 | `Cannot call method 'stop' on a null value` / mood errors (Sfx.gd:82, 84) | Consequence of 2 | Same | All suites |
| 5 | `Failed loading resource … Make sure resources have been imported`, then `Attempt to call function 'instantiate' … null instance` (Models.gd:77) | The shipped `.godot/imported` held 84 `.md5` stubs and no imported resources | Cache removed from the delivery; the editor imports on first open | Fresh copy opened in the editor: no project errors |
| 6 | `ObjectDB instances leaked at exit`, `N resources still in use at exit` | Quitting while sounds were playing | `Sfx.quit_game()` stops players first; used by both Quit buttons, the window close button and tests | All 7 suites: 0 warnings |

## Faults that raised no error but broke the game (found during testing)

| Fault | Cause | Fix | Verified by |
|---|---|---|---|
| **All subtitles unreadable**: a one-character column (25×2318 px) | `reset_size()` collapsed the panel width | Fixed width, grows upward | Before: `docs/screenshots/before/original_subtitle_bug.png`; after: `18_subtitle.png`; UICheck size assertion at 12 size/scale combinations |
| New Shift and Chapter Select silently replaced the Continue save | No guard | Confirmation; old checkpoint kept as "Previous shift" | UICheck (mouse) |
| Station save silently overwrote a slot | No guard | Confirmation | UICheck |
| Continue offered for a corrupt save; corrupt JSON logged a parse error | Only file existence checked | Save is parsed and validated | UICheck |
| Toasts (puzzle feedback) drawn underneath dialogs | Layer order | Notification layer is on top | `16_station.png` |
| Title-screen 3D scene frozen | Tree paused behind the menu | Backdrop processes while paused | Implemented; motion not visually reviewed |
| `override.cfg` forced MSAA off, low shadow atlas, no anisotropy | Low-spec test override left in the project | Removed; these are now Settings options | Clean editor open and game run |

## Files changed for repairs
`assets/audio/*` (7 added), `scripts/autoload/Sfx.gd`, `scripts/autoload/Game.gd`, `scripts/ui/UI.gd`,
`scripts/ui/Menus.gd`, `scripts/levels/Backdrop.gd`, `override.cfg` (deleted).

## Test changes (needed because behaviour changed)
`Systems.gd` presses the new confirmation; `Playthrough.gd` confirms overwriting an occupied slot;
`Expansion.gd` and `Shots.gd` open the journal map through the new journal; all use `Sfx.quit_game()`.

## Environment messages that are not project faults
* `texture_2d_get … Parameter "t" is null` during `--headless --import` (no renderer in headless mode).
* ALSA "All audio drivers failed": the test machine has no sound card.
* `LLVM ERROR: Cannot select` crash with Mesa 22's software GPU. The untouched original crashed identically;
  it did not occur with Mesa 25.
