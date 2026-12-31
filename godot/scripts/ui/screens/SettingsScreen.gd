extends ColorRect
## Settings: a section rail on the left, the chosen page on the right. Every control writes to `Settings`.
const T := preload("res://scripts/ui/style/Tokens.gd")
const Plate := preload("res://scripts/ui/components/Plate.gd")
const Presets := preload("res://scripts/perf/GraphicsPresets.gd")
const CONFIRM_SECONDS := 15.0

const PAGES := ["Display", "Graphics", "Audio", "Controls", "Subtitles", "Accessibility", "Gameplay"]

var ui
var menus
var page := "Display"
var _body: VBoxContainer
var _scroll: ScrollContainer
var _plate: Control
var _tabs := {}
var _help: Label
var _pending := {}          # graphics choices not yet applied
var _confirm: Control       # "keep these settings?" overlay while a change is on trial
var _confirm_left := 0.0
var _confirm_label: Label

func _init(u, m, start := "Display") -> void:
	ui = u
	menus = m
	page = start
	color = Color(T.INK, 0.82)
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var plate := Plate.new()
	_plate = plate
	plate.custom_minimum_size = Vector2(1100, 660)
	center.add_child(plate)
	resized.connect(_fit_plate)
	_fit_plate.call_deferred()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	plate.add_child(outer)
	ui.header(outer, "Settings", "FORM NS-02 · CONTROL ROOM")
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 22)
	outer.add_child(cols)
	var rail := VBoxContainer.new()
	rail.custom_minimum_size.x = 210
	rail.add_theme_constant_override("separation", 3)
	cols.add_child(rail)
	for p in PAGES:
		var b: Button = ui.button(rail, p, show_page.bind(p), false, "SideTab")
		b.toggle_mode = true
		_tabs[p] = b
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	cols.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 7)
	_scroll.add_child(_body)
	var foot := HBoxContainer.new()
	outer.add_child(foot)
	_help = T.label(foot, Loc.translate("Graphics changes need Apply; everything else saves at once.   Esc  back"), T.MONO, 13, T.MUTED)
	_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var done: Button = ui.button(foot, "Done", ui.close_modal, false, "Primary")
	done.custom_minimum_size.x = 210
	show_page(page)
	ui.grab_later(_tabs[page])
	Loc.language_changed.connect(_on_language_changed)

## Arabic layer toggled: re-render the rail, footer and the current page in the new language.
func _on_language_changed() -> void:
	_help.text = Loc.translate("Graphics changes need Apply; everything else saves at once.   Esc  back")
	for p in _tabs:
		_tabs[p].text = Loc.translate(p)
	show_page.call_deferred(page)

## The plate never grows past the window; the page inside scrolls instead.
func _fit_plate() -> void:
	if _plate == null or size.x <= 0.0:
		return
	_plate.custom_minimum_size = Vector2(
		clampf(minf(1100.0, size.x - 32.0), 280.0, 1100.0),
		clampf(minf(660.0, size.y - 32.0), 200.0, 660.0))

func show_page(p: String) -> void:
	page = p
	for k in _tabs:
		_tabs[k].set_pressed_no_signal(k == p)
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	call("_page_" + p.to_lower())

# ---------------------------------------------------------------- row builders
func _section(text: String) -> void:
	T.label(_body, Loc.translate(text).to_upper(), T.HEADING, 22, T.AMBER)

func _note(text: String) -> void:
	T.wrapped(_body, Loc.translate(text), T.BODY, 15, T.MUTED)

func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 38
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var l := T.wrapped(row, Loc.translate(text), T.MEDIUM, 18, T.BONE, 330)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return row

func _slider(text: String, key: String, lo: float, hi: float, step: float, fmt := "percent") -> HSlider:
	var row := _row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Settings.get_v(key))
	s.custom_minimum_size = Vector2(260, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.scrollable = false
	row.add_child(s)
	var out := T.label(row, "", T.MONO, 16, T.AMBER)
	out.custom_minimum_size.x = 64
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show_val := func(v: float):
		out.text = "%d%%" % roundi(v * 100.0) if fmt == "percent" else (Loc.translate("%d px") % int(v) if fmt == "px" else "%.2f×" % v)
	show_val.call(s.value)
	if key == "ui_scale":
		# Rescaling while dragging would move the slider under the pointer: apply on release.
		s.value_changed.connect(func(v):
			show_val.call(v)
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				Settings.set_v(key, v))
		s.drag_ended.connect(func(_c): Settings.set_v(key, s.value))
	else:
		s.value_changed.connect(func(v):
			show_val.call(v)
			Settings.set_v(key, int(v) if key == "subtitle_size" else v))
	return s

func _check(text: String, key: String) -> CheckButton:
	var row := _row(text)
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.get_v(key))
	c.text = Loc.translate("On") if c.button_pressed else Loc.translate("Off")
	c.custom_minimum_size.x = 120
	c.toggled.connect(func(v):
		c.text = Loc.translate("On") if v else Loc.translate("Off")
		Sfx.play("ui", -8.0)
		Settings.set_v(key, v))
	row.add_child(c)
	return c

func _options(text: String, names: Array, current: int, on_pick: Callable) -> OptionButton:
	var row := _row(text)
	var o := OptionButton.new()
	for n in names:
		o.add_item(Loc.translate(n))
	o.select(current)
	o.custom_minimum_size.x = 260
	o.item_selected.connect(func(i):
		Sfx.play("ui", -8.0)
		on_pick.call(i))
	row.add_child(o)
	return o

# ---------------------------------------------------------------- pages
func _page_display() -> void:
	_section("Picture")
	_slider("Brightness", "brightness", 0.6, 1.8, 0.05, "x")
	_check("Performance overlay (F3)", "show_fps")
	_note("Window size, vertical sync and frame rate are on the Graphics page.")

# ------------------------------------------------------------ graphics (Apply / Revert)
func _g(key: String):
	return _pending.get(key, Settings.values[key])

## Records a choice without applying it. Changing a detail setting leaves the named preset.
func choose(key: String, v) -> void:
	_pending[key] = v
	if not key in ["gfx_mode", "vsync_mode", "fps_limit", "fullscreen", "resolution"]:
		_pending["gfx_mode"] = "custom"
	_refresh_graphics()

func choose_mode(id: String) -> void:
	_pending["gfx_mode"] = id
	var i := Presets.IDS.find(id)
	if i >= 0:
		for k in Presets.LIST[i]:
			_pending[k] = Presets.LIST[i][k]
	else:
		# Automatic and Custom keep whatever detail values are in force.
		for k in Presets.LIST[0]:
			_pending.erase(k)
	_refresh_graphics()

func has_changes() -> bool:
	return _pending.keys().any(func(k): return _pending[k] != Settings.values[k])

func _refresh_graphics() -> void:
	if not has_changes():
		_pending.clear()
	var keep := _scroll.scroll_vertical
	var focus := get_viewport().gui_get_focus_owner()
	var focus_name := str(focus.get_meta("row", "")) if focus else ""
	show_page.call_deferred("Graphics")
	(func():
		_scroll.scroll_vertical = keep
		for c in _body.find_children("*", "Control", true, false):
			if focus_name != "" and str(c.get_meta("row", "")) == focus_name:
				c.grab_focus()).call_deferred()

func apply_pending() -> void:
	if not has_changes():
		return
	var changed := _pending.duplicate()
	_pending.clear()
	Settings.try_graphics(changed)
	# Frame limits and sync cannot leave the screen unreadable; the rest gets a countdown.
	if changed.keys().any(func(k): return not k in ["fps_limit", "vsync_mode"]):
		_ask_keep()
	else:
		Settings.keep_graphics()
	show_page("Graphics")

func revert_pending() -> void:
	_pending.clear()
	show_page("Graphics")

func restore_graphics_defaults() -> void:
	Perf.reset_auto()
	choose_mode("auto")
	_pending.merge({"vsync_mode": 1, "fps_limit": 0, "fullscreen": false, "resolution": "1600 × 900"}, true)
	_refresh_graphics()

func _ask_keep() -> void:
	_confirm_left = CONFIRM_SECONDS
	_confirm = ColorRect.new()
	_confirm.color = Color(T.INK, 0.9)
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(center)
	var plate := Plate.new()
	plate.custom_minimum_size = Vector2(560, 200)
	center.add_child(plate)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	plate.add_child(box)
	T.label(box, Loc.translate("KEEP THESE SETTINGS?"), T.HEADING, 26, T.AMBER)
	_confirm_label = T.label(box, "", T.MEDIUM, 18, T.BONE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var back: Button = ui.button(row, "Revert now", end_trial.bind(false), false)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var keep: Button = ui.button(row, "Keep", end_trial.bind(true), false, "Primary")
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.grab_later(keep)
	_process(0.0)

func on_trial() -> bool:
	return _confirm != null

func end_trial(keep: bool) -> void:
	if _confirm == null:
		return
	_confirm.queue_free()
	_confirm = null
	if keep:
		Settings.keep_graphics()
	else:
		Settings.revert_graphics()
		show_page("Graphics")

func _process(delta: float) -> void:
	if _confirm == null:
		return
	_confirm_left -= delta
	_confirm_label.text = Loc.translate("The previous settings return in %d seconds.") % ceili(maxf(0.0, _confirm_left))
	if _confirm_left <= 0.0:
		end_trial(false)

func _exit_tree() -> void:
	# Closing the screen without answering counts as "no".
	if _confirm != null:
		_confirm = null
		Settings.revert_graphics()

func _pick(text: String, key: String, names: Array, vals: Array) -> OptionButton:
	var o := _options(text, names, maxi(0, vals.find(_g(key))), func(i): choose(key, vals[i]))
	o.set_meta("row", key)
	return o

func _toggle(text: String, key: String) -> void:
	_pick(text, key, ["Off", "On"], [false, true])

func _page_graphics() -> void:
	var full := Perf.forward_plus()
	var gl := Perf.compatibility()
	_section("Quality")
	var ids := ["auto"] + Presets.IDS
	var names := ["Automatic"] + Presets.NAMES
	var mode := str(_g("gfx_mode"))
	if mode == "custom":
		ids.append("custom")
		names.append("Custom")
	var m := _options("Preset", names, maxi(0, ids.find(mode)), func(i): choose_mode(ids[i]))
	m.set_meta("row", "gfx_mode")
	_note("Detected: " + Perf.hardware_summary())
	if mode == "auto":
		_note("Automatic starts from your hardware, then watches real frame times. If play stays slow it lowers the 3D render scale first, then the preset; it raises them again only after a long steady spell, and saves bigger upgrades for the next area. Text and menus always stay sharp.")
		if Settings.values["gfx_mode"] == "auto":
			_note(Loc.translate("Now: %s at %d%% render scale, aiming for %d fps. %s") % [Loc.translate(Presets.NAMES[Perf.controller.preset]),
				roundi(float(Settings.values["render_scale"]) * 100), roundi(Perf.target_fps()), Perf.last_change])
	_section("Screen")
	_toggle("Fullscreen", "fullscreen")
	var sizes := Settings.resolutions()
	if not sizes.is_empty():
		_pick("Window resolution (windowed mode)", "resolution", sizes, sizes)
	var vs := ["Off", "On", "Adaptive"]
	var vv := [0, 1, 2]
	if not gl:
		vs.append("Mailbox")
		vv.append(3)
	_pick("Vertical sync", "vsync_mode", vs, vv)
	var caps := Perf.fps_choices()
	_pick("Frame rate limit", "fps_limit", caps.map(func(f): return Loc.translate("Unlimited") if f == 0 else Loc.translate("%d fps") % f), caps)
	_section("Detail")
	var scales := [0.5, 0.6, 0.7, 0.75, 0.8, 0.85, 0.9, 1.0]
	var sc := float(_g("render_scale"))
	if not scales.any(func(v): return is_equal_approx(v, sc)):
		scales.append(sc)
		scales.sort()
	_pick("3D render scale", "render_scale", scales.map(func(v): return "%d%%" % roundi(v * 100)), scales)
	_pick("Shadow quality", "shadow_quality", ["Off", "Low", "Medium", "High", "Ultra"], [0, 1, 2, 3, 4])
	_pick("Shadow resolution", "shadow_size", ["512", "1024", "2048", "4096", "8192"], [512, 1024, 2048, 4096, 8192])
	_pick("Texture filtering", "texture_quality", ["Low", "Medium", "High", "Ultra"], [0, 1, 2, 3])
	_pick("Effects (particles, glow, lamp range)", "effects", ["Low", "Medium", "High", "Very high"], [0, 1, 2, 3])
	_pick("Anti-aliasing (MSAA)", "msaa", ["Off", "2×", "4×"], [0, 1, 2])
	if not gl:
		_toggle("Edge smoothing (FXAA)", "fxaa")
	if full:
		_toggle("Volumetric haze", "fog")
		_toggle("Ambient occlusion", "ssao")
		_toggle("Screen-space reflections", "ssr")
		_toggle("Indirect light (SSIL)", "ssil")
	else:
		_note("Volumetric haze, ambient occlusion, screen-space reflections and indirect light need the Forward+ renderer, so they are not offered here.")
	_toggle("Water reflections", "high_quality")
	_toggle("Simple water (fastest)", "water_lite")
	_section("Apply")
	if has_changes():
		_note("You have changes that are not applied yet.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	for spec in [["Apply", apply_pending, "Primary"], ["Revert", revert_pending, ""], ["Restore defaults", restore_graphics_defaults, ""]]:
		var b: Button = ui.button(row, spec[0], spec[1], false, spec[2]) if spec[2] != "" else ui.button(row, spec[0], spec[1])
		b.set_meta("row", spec[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if spec[0] != "Restore defaults":
			b.disabled = not has_changes()

func _page_audio() -> void:
	_section("Volume")
	_slider("Master", "volume", 0.0, 1.0, 0.05)
	_slider("Sound effects", "sfx", 0.0, 1.0, 0.05)
	_slider("Dialogue voices", "voice", 0.0, 1.0, 0.05)
	_slider("Environment (ambience)", "ambience", 0.0, 1.0, 0.05)
	_note("Last Shift Below has no music by design. What you hear is the works.")

func _page_controls() -> void:
	_section("Look")
	_slider("Mouse sensitivity", "mouse_sens", 0.2, 3.0, 0.05, "x")
	_slider("Gamepad sensitivity", "pad_sens", 0.2, 3.0, 0.05, "x")
	_check("Invert vertical look", "invert_y")
	_check("Hold actions become toggles (run, crouch, aim, interact)", "toggle_hold")
	_section("Bindings")
	_note("Choose a binding, then press the new key or button. Esc cancels.")
	for pair in Settings.ACTIONS:
		var action: String = pair[0]
		var row := _row(pair[1])
		var b := Button.new()
		b.text = Settings.key_label(action)
		b.add_theme_font_override("font", T.MONO_BOLD)
		b.custom_minimum_size.x = 250
		var clash := Settings.conflicts(action)
		if clash != "":
			b.tooltip_text = Loc.translate("Also bound to: ") + clash
			b.add_theme_color_override("font_color", T.RUST.lightened(0.35))
		b.pressed.connect(func():
			menus._rebinding = action
			menus._rebind_button = b
			b.text = Loc.translate("PRESS INPUT…"))
		row.add_child(b)
	ui.button(_body, "Restore default controls", func():
		ui.confirm("Restore controls?", "All bindings return to their defaults.", "Restore", func():
			Settings.reset_bindings()
			show_page("Controls")))

func _page_subtitles() -> void:
	_section("Dialogue")
	var sample := PanelContainer.new()
	var s := _slider("Text size", "subtitle_size", 16, 40, 1, "px")
	var b := _slider("Background strength", "subtitle_bg", 0.0, 1.0, 0.05)
	_check("Speaker names", "speaker_names")
	_check("Sound descriptions", "sound_captions")
	_check("Recorded dialogue voices", "dialogue_voice")
	_check("System text-to-speech fallback", "tts")
	_section("Language")
	_check("Arabic translation (interface and subtitles; voices stay English)", "arabic")
	_note("Arabic text replaces the English interface and subtitles. The recorded voices stay in English.")
	_section("Preview")
	_body.add_child(sample)
	var l := T.wrapped(sample, Loc.translate("DOT   Morrow, if you can read this, the settings work."), T.MEDIUM, 22, T.BONE)
	var refresh := func(_v := 0.0):
		var box := StyleBoxFlat.new()
		box.bg_color = Color(T.INK, b.value)
		box.border_color = T.SPEAKERS["Dot"]
		box.border_width_left = 3
		box.set_content_margin_all(14)
		sample.add_theme_stylebox_override("panel", box)
		l.add_theme_font_size_override("font_size", int(s.value))
	s.value_changed.connect(refresh)
	b.value_changed.connect(refresh)
	refresh.call()

func _page_accessibility() -> void:
	_section("Readability")
	_slider("Interface scale", "ui_scale", 0.7, 1.5, 0.05)
	_check("High-contrast panels and text backing", "high_contrast")
	_section("Motion and intensity")
	_check("Reduce interface motion", "reduce_motion")
	_slider("Camera shake", "camera_shake", 0.0, 1.0, 0.1)
	_slider("Damage flash and echo-surge strength", "flash_strength", 0.0, 1.0, 0.1)
	_section("Puzzles")
	_check("Tuner accessibility mode (waveforms and labels)", "tuner_visual")

func _page_gameplay() -> void:
	_section("Guidance")
	_check("Objective marker", "objective_marker")
	_check("Navigation assistance (floor path to objective)", "nav_assist")
	_check("High-contrast interactable outlines", "outlines")
	_note("Difficulty is changed at any maintenance station.")
