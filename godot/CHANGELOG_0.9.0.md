# Changelog — 0.9.0

## Fixed
* Restored 7 missing audio files; ambience, mood layers, several effects and volume controls work again.
* Subtitles are readable (they rendered as a one-letter column).
* New Shift, Chapter Select and station saves ask before replacing progress.
* Continue only appears for a loadable save.
* Notifications are visible over dialogs.
* No leaked-resource warnings on quit.
* Removed stale import cache and the low-spec `override.cfg`.

## Added
* New visual identity, shared theme, packaged OFL fonts, reusable components.
* Redesigned title, settings, pause, journal, station, chapter, load, puzzle and HUD screens.
* Credits screen, equipment page, journal search, chapter route card, "Previous shift" backup.
* Settings: resolution, VSync, quality presets, haze/AO/reflections, MSAA, render scale, shadow size,
  effects volume, interface scale, high contrast, reduced motion, flash strength.
* `tests/UICheck.tscn` (213 checks) and `tests/UIShots.tscn` (screenshot capture).

## Changed
* In-world signs use the heading typeface.
* "Quit to title" is now "Return to main menu"; "Reload last checkpoint" is "Restart from checkpoint".
* Older settings with High quality off keep haze, AO and reflections off.

## Unchanged
Story, levels, puzzles, combat, save format (one added `saved_at` field), default bindings, no music.
