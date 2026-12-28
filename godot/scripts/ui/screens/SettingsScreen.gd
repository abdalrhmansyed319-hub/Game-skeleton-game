extends ColorRect
## Settings: a section rail on the left, the chosen page on the right. Every control writes to `Settings`.
const T := preload("res://scripts/ui/style/Tokens.gd")
const Plate := preload("res://scripts/ui/components/Plate.gd")

const PAGES := ["Display", "Graphics", "Audio", "Controls", "Subtitles", "Accessibility", "Gameplay"]

var ui
var menus
var page := "Display"
var _body: VBoxContainer
var _scroll: ScrollContainer
var _tabs := {}
var _help: Label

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
	plate.custom_minimum_size = Vector2(1100, 660)
	center.add_child(plate)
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
	_help = T.label(foot, "Changes apply immediately and are saved.   Esc  back", T.MONO, 13, T.MUTED)
	_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var done: Button = ui.button(foot, "Done", ui.close_modal, false, "Primary")
	done.custom_minimum_size.x = 210
	show_page(page)
	ui.grab_later(_tabs[page])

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
	T.label(_body, text.to_upper(), T.HEADING, 22, T.AMBER)

func _note(text: String) -> void:
	T.wrapped(_body, text, T.BODY, 15, T.MUTED)

func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 38
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var l := T.wrapped(row, text, T.MEDIUM, 18, T.BONE, 330)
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
	var show := func(v: float):
		out.text = "%d%%" % roundi(v * 100.0) if fmt == "percent" else ("%d px" % int(v) if fmt == "px" else "%.2f×" % v)
	show.call(s.value)
	if key == "ui_scale":
		# Rescaling while dragging would move the slider under the pointer: apply on release.
		s.value_changed.connect(func(v):
			show.call(v)
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				Settings.set_v(key, v))
		s.drag_ended.connect(func(_c): Settings.set_v(key, s.value))
	else:
		s.value_changed.connect(func(v):
			show.call(v)
			Settings.set_v(key, int(v) if key == "subtitle_size" else v))
	return s

func _check(text: String, key: String) -> CheckButton:
	var row := _row(text)
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.get_v(key))
	c.text = "On" if c.button_pressed else "Off"
	c.custom_minimum_size.x = 120
	c.toggled.connect(func(v):
		c.text = "On" if v else "Off"
		Sfx.play("ui", -8.0)
		Settings.set_v(key, v))
	row.add_child(c)
	return c

func _options(text: String, names: Array, current: int, on_pick: Callable) -> OptionButton:
	var row := _row(text)
	var o := OptionButton.new()
	for n in names:
		o.add_item(n)
	o.select(current)
	o.custom_minimum_size.x = 260
	o.item_selected.connect(func(i):
		Sfx.play("ui", -8.0)
		on_pick.call(i))
	row.add_child(o)
	return o

# ---------------------------------------------------------------- pages
func _page_display() -> void:
	_section("Window")
	_check("Fullscreen", "fullscreen")
	var sizes := Settings.resolutions()
	_options("Window resolution (windowed mode)", sizes, maxi(0, sizes.find(Settings.get_v("resolution"))),
		func(i): Settings.set_v("resolution", sizes[i]))
	_check("Vertical sync", "vsync")
	_section("Picture")
	_slider("Brightness", "brightness", 0.6, 1.8, 0.05, "x")

func _page_graphics() -> void:
	_section("Quality")
	var names := ["Low", "Medium", "High"]
	var cur := Settings.preset_index()
	_options("Preset", names + (["Custom"] if cur == 3 else []), cur, func(i):
		if i < 3:
			Settings.apply_preset(i)
			show_page.call_deferred("Graphics"))
	_section("Effects")
	_check("Lamp shadows and water reflections", "high_quality")
	_check("Volumetric haze", "fog")
	_check("Ambient occlusion", "ssao")
	_check("Screen-space reflections", "ssr")
	_section("Image")
	_options("Anti-aliasing (MSAA)", ["Off", "2×", "4×"], int(Settings.get_v("msaa")), func(i): Settings.set_v("msaa", i))
	_slider("3D render scale", "render_scale", 0.5, 1.0, 0.05)
	_options("Shadow resolution", ["Low (1024)", "Medium (2048)", "High (4096)"], [1024, 2048, 4096].find(int(Settings.get_v("shadow_size"))),
		func(i): Settings.set_v("shadow_size", [1024, 2048, 4096][i]))
	_note("Some shadow and reflection changes take full effect at the next area.")

func _page_audio() -> void:
	_section("Volume")
	_slider("Master", "volume", 0.0, 1.0, 0.05)
	_slider("Sound effects", "sfx", 0.0, 1.0, 0.05)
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
			b.tooltip_text = "Also bound to: " + clash
			b.add_theme_color_override("font_color", T.RUST.lightened(0.35))
		b.pressed.connect(func():
			menus._rebinding = action
			menus._rebind_button = b
			b.text = "PRESS INPUT…")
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
	_check("Read dialogue aloud (system text-to-speech)", "tts")
	_section("Preview")
	_body.add_child(sample)
	var l := T.wrapped(sample, "DOT   Morrow, if you can read this, the settings work.", T.MEDIUM, 22, T.BONE)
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
	_slider("Interface scale", "ui_scale", 0.8, 1.25, 0.05)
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
