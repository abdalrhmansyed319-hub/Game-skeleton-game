extends Node
## Input map (fully remappable) and accessibility / video / audio options.

signal changed

const PATH := "user://settings.cfg"
const Presets := preload("res://scripts/perf/GraphicsPresets.gd")
## Keys the graphics page edits and Apply commits together.
const GRAPHICS_KEYS := ["gfx_mode", "render_scale", "msaa", "fxaa", "shadow_quality", "shadow_size", "texture_quality",
	"ssao", "ssr", "ssil", "fog", "high_quality", "water_lite", "effects", "vsync_mode", "fps_limit", "fullscreen", "resolution"]
const WINDOW_KEYS := ["fullscreen", "resolution"]

var recovered_note := ""      # set when a broken or unconfirmed configuration was rolled back

const ACTIONS := [
	["move_forward", "Move forward"], ["move_back", "Move back"], ["move_left", "Move left"], ["move_right", "Move right"],
	["run", "Run"], ["crouch", "Crouch"], ["dodge", "Dodge"], ["interact", "Interact"], ["aim", "Aim tool"], ["use", "Use tool"],
	["lamp", "Helmet lamp"], ["hand", "Detach / recall hand"], ["heal", "Use repair tape"], ["shoulder", "Swap shoulder"],
	["tool_1", "Tool: Wrench"], ["tool_2", "Tool: Pressure hose"], ["tool_3", "Tool: Resonance tuner"],
	["tool_4", "Tool: Sealant gun"], ["tool_5", "Tool: Empty can"], ["tool_next", "Next tool"],
	["journal", "Journal / map"], ["skip", "Advance dialogue"], ["pause", "Pause"],
]

# Each binding: ["k", keycode] ["m", mouse button] ["b", joy button] ["a", axis, sign]
var defaults := {
	"move_forward": [["k", KEY_W], ["k", KEY_UP], ["a", JOY_AXIS_LEFT_Y, -1.0]],
	"move_back": [["k", KEY_S], ["k", KEY_DOWN], ["a", JOY_AXIS_LEFT_Y, 1.0]],
	"move_left": [["k", KEY_A], ["k", KEY_LEFT], ["a", JOY_AXIS_LEFT_X, -1.0]],
	"move_right": [["k", KEY_D], ["k", KEY_RIGHT], ["a", JOY_AXIS_LEFT_X, 1.0]],
	"run": [["k", KEY_SHIFT], ["b", JOY_BUTTON_LEFT_STICK]],
	"crouch": [["k", KEY_CTRL], ["k", KEY_C], ["b", JOY_BUTTON_B]],
	"dodge": [["k", KEY_SPACE], ["b", JOY_BUTTON_LEFT_SHOULDER]],
	"interact": [["k", KEY_E], ["b", JOY_BUTTON_A]],
	"aim": [["m", MOUSE_BUTTON_RIGHT], ["a", JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"use": [["m", MOUSE_BUTTON_LEFT], ["a", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"lamp": [["k", KEY_F], ["b", JOY_BUTTON_DPAD_UP]],
	"hand": [["k", KEY_Q], ["b", JOY_BUTTON_Y]],
	"heal": [["k", KEY_R], ["b", JOY_BUTTON_X]],
	"shoulder": [["k", KEY_V], ["b", JOY_BUTTON_RIGHT_STICK]],
	"tool_1": [["k", KEY_1]], "tool_2": [["k", KEY_2]], "tool_3": [["k", KEY_3]],
	"tool_4": [["k", KEY_4]], "tool_5": [["k", KEY_5]],
	"tool_next": [["m", MOUSE_BUTTON_WHEEL_DOWN], ["b", JOY_BUTTON_DPAD_RIGHT]],
	"journal": [["k", KEY_TAB], ["k", KEY_J], ["b", JOY_BUTTON_BACK]],
	"skip": [["k", KEY_SPACE], ["k", KEY_ENTER], ["b", JOY_BUTTON_RIGHT_SHOULDER]],
	"pause": [["k", KEY_ESCAPE], ["b", JOY_BUTTON_START]],
}

var bindings := {}

var values := {
	"subtitle_size": 22, "subtitle_bg": 0.8, "speaker_names": true, "sound_captions": true,
	"tts": false, "dialogue_voice": true, "mouse_sens": 1.0, "pad_sens": 1.0, "invert_y": false, "camera_shake": 1.0,
	"outlines": false, "toggle_hold": false, "nav_assist": false, "objective_marker": true,
	"tuner_visual": true, "volume": 0.8, "ambience": 0.8, "fullscreen": false, "brightness": 1.0,
	"high_quality": true,
	"fog": true, "ssao": true, "ssr": true, "msaa": 1, "render_scale": 1.0, "shadow_size": 4096,
	"vsync": true, "resolution": "1600 × 900", "sfx": 1.0, "voice": 1.0, "ui_scale": 1.0,
	"high_contrast": false, "reduce_motion": false, "flash_strength": 1.0, "arabic": false,
	"gfx_mode": "auto", "shadow_quality": 3, "texture_quality": 2, "fxaa": false, "ssil": false,
	"water_lite": false, "effects": 2, "vsync_mode": 1, "fps_limit": 0, "show_fps": false,
	"auto_preset": -1, "auto_scale": 1.0, "auto_device": "",
}

## Window sizes offered on the Screen page, smallest first: 4:3, 16:9, 16:10 and ultrawide.
## resolutions() drops the ones that do not fit the current display.
const RESOLUTIONS := ["1024 × 768", "1280 × 720", "1280 × 960", "1366 × 768", "1600 × 900", "1920 × 1080",
	"1920 × 1200", "2560 × 1080", "2560 × 1440", "2560 × 1600", "3440 × 1440", "3840 × 2160"]
const PRESETS := Presets.LIST

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bindings = defaults.duplicate(true)
	var first_run := not FileAccess.file_exists(PATH)
	load_settings()
	apply_input()
	apply_video.call_deferred()
	# A first run keeps the window the engine opened.
	if not first_run:
		apply_window.call_deferred()

func get_v(key: String):
	# LSB_FX lets testers disable effects on machines that cannot run them.
	if key in ["high_quality", "fog", "ssao", "ssr", "ssil"] and OS.has_environment("LSB_FX"):
		return false
	return values[key]

func set_v(key: String, v) -> void:
	values[key] = v
	if key == "vsync":
		values["vsync_mode"] = 1 if v else 0
	elif key == "vsync_mode":
		values["vsync"] = int(v) != 0
	if key in WINDOW_KEYS:
		apply_window()
	if key in GRAPHICS_KEYS or key in ["vsync", "ui_scale"]:
		apply_video()
	Perf.settings_changed(key)
	save_settings()
	changed.emit()

func apply_video() -> void:
	Perf.apply_all()

## Applies a set of graphics choices at once, remembering the old ones until keep_graphics().
## If the game dies before that, the next start restores them.
func try_graphics(choices: Dictionary) -> void:
	var old := {}
	for k in GRAPHICS_KEYS + ["vsync"]:
		old[k] = values[k]
	var c := ConfigFile.new()
	c.set_value("revert", "options", old)
	c.save(PATH + ".revert")
	for k in choices:
		values[k] = choices[k]
	values["vsync"] = int(values["vsync_mode"]) != 0
	_apply_graphics(old)

func keep_graphics() -> void:
	DirAccess.remove_absolute(PATH + ".revert")

func revert_graphics() -> void:
	var old := _read_revert()
	if old.is_empty():
		return
	var now := values.duplicate()
	for k in old:
		values[k] = old[k]
	_apply_graphics(now)
	keep_graphics()

func _apply_graphics(before: Dictionary) -> void:
	if WINDOW_KEYS.any(func(k): return before[k] != values[k]):
		apply_window()
	apply_video()
	if before["gfx_mode"] != values["gfx_mode"]:
		Perf.settings_changed("gfx_mode")
	save_settings()
	changed.emit()

func _read_revert() -> Dictionary:
	var c := ConfigFile.new()
	if not FileAccess.file_exists(PATH + ".revert") or c.load(PATH + ".revert") != OK:
		return {}
	var d = c.get_value("revert", "options", {})
	return d if d is Dictionary else {}

func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# The layout adapts down to this; below it panels would crowd out the view.
	DisplayServer.window_set_min_size(Vector2i(800, 450))
	if values["fullscreen"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var parts: PackedStringArray = str(values["resolution"]).split(" × ")
	if parts.size() == 2:
		var size := Vector2i(int(parts[0]), int(parts[1]))
		var screen := DisplayServer.screen_get_usable_rect()
		# A saved size larger than the screen (smaller display since) is pulled back on-screen.
		size = size.min(screen.size)
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(screen.position + Vector2i((screen.size - size).max(Vector2i.ZERO) / 2.0))

## Window sizes that fit on the current display.
func resolutions() -> Array:
	var max_size := Vector2i(1600, 900) if DisplayServer.get_name() == "headless" else DisplayServer.screen_get_size()
	return RESOLUTIONS.filter(func(r: String):
		var p := r.split(" × ")
		return int(p[0]) <= max_size.x and int(p[1]) <= max_size.y)

## 0 Very Low ... 4 Ultra, 5 Custom.
func preset_index() -> int:
	for i in PRESETS.size():
		var same := true
		for k in PRESETS[i]:
			if values[k] != PRESETS[i][k]:
				same = false
		if same:
			return i
	return PRESETS.size()

func apply_preset(i: int) -> void:
	for k in PRESETS[i]:
		values[k] = PRESETS[i][k]
	values["gfx_mode"] = Presets.IDS[i]
	apply_video()
	save_settings()
	changed.emit()

## Pushes the graphics options into a level's environment. Effects the current renderer cannot
## draw stay off (enabling them only produces engine warnings).
func apply_env(env: Environment) -> void:
	var full := RenderingServer.get_current_rendering_method() == "forward_plus"
	var fx := OS.get_environment("LSB_FX")
	env.tonemap_exposure = float(values["brightness"]) * 1.1
	env.ssao_enabled = full and (get_v("ssao") or fx == "ssao")
	env.ssr_enabled = full and (get_v("ssr") or fx == "ssr") and fx != "nossr"
	env.ssr_max_steps = 96 if int(values["effects"]) >= 3 else 64
	env.ssil_enabled = full and get_v("ssil")
	env.ssil_intensity = 0.7
	env.volumetric_fog_enabled = full and (get_v("fog") or fx == "fog")
	env.glow_enabled = int(values["effects"]) >= 1

## Other actions sharing this action's primary key, for the bindings page.
func conflicts(action: String) -> String:
	var mine: Array = bindings.get(action, [])
	if mine.is_empty():
		return ""
	# Space is shared by design: dodge in play, advance in dialogue.
	var out: Array = []
	for pair in ACTIONS:
		var other: String = pair[0]
		if other == action or (action in ["dodge", "skip"] and other in ["dodge", "skip"]):
			continue
		var theirs: Array = bindings.get(other, [])
		if not theirs.is_empty() and theirs[0][0] == mine[0][0] and int(theirs[0][1]) == int(mine[0][1]):
			out.append(Loc.translate(pair[1]))
	return ", ".join(out)

func _event_from(b: Array) -> InputEvent:
	match b[0]:
		"k":
			var e := InputEventKey.new()
			e.physical_keycode = int(b[1]) as Key
			return e
		"m":
			var m := InputEventMouseButton.new()
			m.button_index = int(b[1]) as MouseButton
			return m
		"b":
			var j := InputEventJoypadButton.new()
			j.button_index = int(b[1]) as JoyButton
			j.device = -1
			return j
		_:
			var a := InputEventJoypadMotion.new()
			a.axis = int(b[1]) as JoyAxis
			a.axis_value = float(b[2])
			a.device = -1
			return a

func apply_input() -> void:
	for pair in ACTIONS:
		var action: String = pair[0]
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		InputMap.action_erase_events(action)
		for b in bindings.get(action, []):
			InputMap.action_add_event(action, _event_from(b))

## Replace the binding of the same device class (keyboard/mouse or gamepad).
func rebind(action: String, event: InputEvent) -> void:
	var b: Array = []
	var pad := false
	if event is InputEventKey:
		b = ["k", event.physical_keycode if event.physical_keycode != 0 else event.keycode]
	elif event is InputEventMouseButton:
		b = ["m", event.button_index]
	elif event is InputEventJoypadButton:
		b = ["b", event.button_index]
		pad = true
	elif event is InputEventJoypadMotion:
		b = ["a", event.axis, signf(event.axis_value)]
		pad = true
	else:
		return
	var keep: Array = []
	for old in bindings.get(action, []):
		var old_pad: bool = old[0] == "b" or old[0] == "a"
		if old_pad != pad:
			keep.append(old)
	keep.push_front(b)
	bindings[action] = keep
	apply_input()
	save_settings()
	changed.emit()

func reset_bindings() -> void:
	bindings = defaults.duplicate(true)
	apply_input()
	save_settings()
	changed.emit()

## Human readable label of the first keyboard/mouse binding of an action.
func key_label(action: String) -> String:
	for b in bindings.get(action, []):
		if b[0] == "k":
			return OS.get_keycode_string(int(b[1]))
		if b[0] == "m":
			match int(b[1]):
				MOUSE_BUTTON_LEFT: return "LMB"
				MOUSE_BUTTON_RIGHT: return "RMB"
				MOUSE_BUTTON_WHEEL_DOWN: return "Wheel"
				_: return "Mouse %d" % int(b[1])
	for b in bindings.get(action, []):
		if b[0] == "b":
			return "Pad %d" % int(b[1])
	return "?"

func save_settings() -> void:
	var c := ConfigFile.new()
	for k in values:
		c.set_value("options", k, values[k])
	for a in bindings:
		c.set_value("input", a, bindings[a])
	# Write beside, then swap: a crash mid-write must not destroy the old file.
	if c.save(PATH + ".tmp") != OK or DirAccess.rename_absolute(PATH + ".tmp", PATH) != OK:
		push_warning("Settings could not be written to " + PATH)

func load_settings() -> void:
	var c := ConfigFile.new()
	if not FileAccess.file_exists(PATH):
		return
	if c.load(PATH) != OK:
		push_warning("settings.cfg is damaged; kept as settings.cfg.broken and reset to defaults.")
		DirAccess.copy_absolute(PATH, PATH + ".broken")
		recovered_note = "The settings file was damaged and has been reset."
		return
	for k in values:
		var v = c.get_value("options", k, values[k])
		# Ignore values of the wrong type (hand edits, partial corruption).
		var numeric := typeof(values[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(v) in [TYPE_INT, TYPE_FLOAT]
		if typeof(v) == typeof(values[k]) or numeric:
			values[k] = v
	for a in bindings:
		var b = c.get_value("input", a, bindings[a])
		if b is Array:
			bindings[a] = b
	# 0.7 settings had one switch for every effect: keep a player's "off" choice.
	if not c.has_section_key("options", "fog") and not values["high_quality"]:
		values["fog"] = false
		values["ssao"] = false
		values["ssr"] = false
	if not c.has_section_key("options", "gfx_mode"):
		_migrate_1_0()
	var old := _read_revert()
	if not old.is_empty():
		for k in old:
			if values.has(k):
				values[k] = old[k]
		keep_graphics()
		recovered_note = "The last graphics change was never confirmed, so it was undone."

## Settings written before the adaptive system: the untouched default becomes Auto, a chosen
## Low or Medium stays chosen, anything else is preserved as Custom.
func _migrate_1_0() -> void:
	var was := [values["high_quality"], values["fog"], values["ssao"], values["ssr"], int(values["msaa"]),
		float(values["render_scale"]), int(values["shadow_size"])]
	values["vsync_mode"] = 1 if values["vsync"] else 0
	if was == [true, true, true, true, 1, 1.0, 4096]:
		values["gfx_mode"] = "auto"
	elif was == [false, false, false, false, 0, 0.75, 1024]:
		for k in PRESETS[1]:
			values[k] = PRESETS[1][k]
		values["gfx_mode"] = "low"
	else:
		values["gfx_mode"] = "custom"
		values["shadow_quality"] = 3 if values["high_quality"] else 1
