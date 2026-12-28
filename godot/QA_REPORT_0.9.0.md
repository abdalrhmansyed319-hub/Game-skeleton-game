# QA report — 0.9.0

Test machine: Linux, 2 CPU cores, 2 GB RAM, **no GPU and no sound card**. Godot 4.4.1.

## Tested successfully (automated)
| Suite | Result | Covers |
|---|---|---|
| Playthrough | 502 steps, 0 failures | Scripted run through chapters, transitions, puzzles, endings |
| Systems | 43 steps, 0 failures | Movement, interaction, hand, menus, rebinding, new game |
| Expansion | 105 checks, 0 failures | Side content, vignettes |
| Combat | 81 checks, 0 failures | Enemies and combat |
| SetPieces | 208 checks, 0 failures | Set-piece locations |
| Wings2 | 105 checks, 0 failures | Side wings, older saves |
| UICheck (new) | 213 checks, 0 failures | Real key and mouse events, confirmations, corrupt save, save/load, settings apply and persist, layout at 6 resolutions × 2 UI scales |

All seven: 0 error lines, 0 warnings. These are headless; scripted input is not human play.

## Tested by looking (software Vulkan, 1600×900)
Screenshots in `docs/screenshots/`: title, chapter board, shift selection, graphics and controls settings,
transition card, HUD, interaction prompt, pause, confirmation, four journal pages including the equipment
page, station, tuner, subtitles.

## Editor
A fresh copy without cache opens in the editor with no script, scene, shader or resource errors.

## Implemented but NOT tested
* Any real GPU: appearance, performance, frame rate.
* Hearing the audio; bus volumes were checked numerically only. Text-to-speech.
* Fullscreen, window resolution switching and VSync on a physical display.
* Gamepad with hardware (menu navigation relies on Godot's default focus actions).
* Windows/Linux export builds (export templates not installed).
* Aspect ratios were checked geometrically, not visually (except 16:9).

## Not implemented
* Arabic localisation (game text is English only).
* Music (excluded by design).

## Known limits
* The route card is shown after the level has been built, so a long build can still hitch before it appears.
* Some long in-world signs are partly hidden by nearby geometry (as before).
* Settings pages other than Graphics and Controls have behaviour tests but no screenshot.

## Suggested first playtest
Open the project, let the import finish, press F5. Check: sound in each chapter, subtitle size,
performance on High (try Medium if low), fullscreen toggle, a gamepad if you use one.
