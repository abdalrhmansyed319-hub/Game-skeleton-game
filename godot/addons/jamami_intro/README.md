# JAMAMI Studios intro (integrated)

Code-drawn studio logo animation, 7.5 seconds, sound included
(`intro.ogg`, converted from the supplied `intro.wav`). Skippable with any
key, click, tap or gamepad button; ends on a fully black screen and frees
itself.

## How it is wired into this project

1. **Boot splash** (`project.godot`): `boot_splash/image` points to
   `res://boot_splash.png` (the finished-logo poster) with a matching
   paper-coloured background, so the grey engine screen during startup is
   replaced by the studio poster.
2. **In-game overlay**: `scripts/Main.gd` adds `jamami_intro.tscn` at the
   start of `_ready()` (skipped when running headless, with
   `--benchmark`, or when a test harness embeds the Main scene). The title screen is built underneath it, and the intro
   frees itself when it ends, revealing the title. There is no
   `next_scene` set — the intro is not the main scene.

To reuse elsewhere: instantiate `jamami_intro.tscn`, optionally connect to
its `finished` signal. Inspector options: **Skippable**, **Volume Db**.
