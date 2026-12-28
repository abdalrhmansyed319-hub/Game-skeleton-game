extends Node
## Input map (fully remappable) and accessibility / video / audio options.

signal changed

const PATH := "user://settings.cfg"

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
	"subtitle_size": 22, "subtitle_bg": 0.65, "speaker_names": true, "sound_captions": true,
	"tts": false, "mouse_sens": 1.0, "pad_sens": 1.0, "invert_y": false, "camera_shake": 1.0,
	"outlines": false, "toggle_hold": false, "nav_assist": false, "objective_marker": true,
	"tuner_visual": true, "volume": 0.8, "ambience": 0.8, "fullscreen": false, "brightness": 1.0,
	"high_quality": true,
	"fog": true, "ssao": true, "ssr": true, "msaa": 1, "render_scale": 1.0, "shadow_size": 4096,
	"vsync": true, "resolution": "1600 × 900", "sfx": 1.0, "ui_scale": 1.0,
	"high_contrast": false, "reduce_motion": false, "flash_strength": 1.0,
}

const RESOLUTIONS := ["1280 × 720", "1366 × 768", "1600 × 900", "1920 × 1080", "2560 × 1440", "3840 × 2160"]
const PRESETS := [
	{"high_quality": false, "fog": false, "ssao": false, "ssr": false, "msaa": 0, "render_scale": 0.75, "shadow_size": 1024},
	{"high_quality": true, "fog": true, "ssao": false, "ssr": false, "msaa": 0, "render_scale": 1.0, "shadow_size": 2048},
	{"high_quality": true, "fog": true, "ssao": true, "ssr": true, "msaa": 1, "render_scale": 1.0, "shadow_size": 4096},
]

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
	if key in ["high_quality", "fog", "ssao", "ssr"] and OS.has_environment("LSB_FX"):
		return false
	return values[key]

func set_v(key: String, v) -> void:
	values[key] = v
	if key in ["fullscreen", "resolution"]:
		apply_window()
	if key in ["vsync", "msaa", "render_scale", "shadow_size", "ui_scale"]:
		apply_video()
	save_settings()
	changed.emit()

func apply_video() -> void:
	var root := get_tree().root
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(int(values["msaa"]), 0, 2)]
	root.scaling_3d_scale = clampf(float(values["render_scale"]), 0.5, 1.0)
	root.positional_shadow_atlas_size = int(values["shadow_size"])
	root.content_scale_factor = clampf(float(values["ui_scale"]), 0.8, 1.25)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values["vsync"] else DisplayServer.VSYNC_DISABLED)

func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if values["fullscreen"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var parts: PackedStringArray = str(values["resolution"]).split(" × ")
	if parts.size() == 2:
		var size := Vector2i(int(parts[0]), int(parts[1]))
		var screen := DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(screen.position + (screen.size - size).max(Vector2i.ZERO) / 2)

## Window sizes that fit on the current display.
func resolutions() -> Array:
	var max_size := Vector2i(1600, 900) if DisplayServer.get_name() == "headless" else DisplayServer.screen_get_size()
	return RESOLUTIONS.filter(func(r: String):
		var p := r.split(" × ")
		return int(p[0]) <= max_size.x and int(p[1]) <= max_size.y)

## 0 Low, 1 Medium, 2 High, 3 Custom.
func preset_index() -> int:
	for i in PRESETS.size():
		var same := true
		for k in PRESETS[i]:
			if values[k] != PRESETS[i][k]:
				same = false
		if same:
			return i
	return 3

func apply_preset(i: int) -> void:
	for k in PRESETS[i]:
		values[k] = PRESETS[i][k]
	apply_video()
	save_settings()
	changed.emit()

## Pushes the graphics options into a level's environment.
func apply_env(env: Environment) -> void:
	env.tonemap_exposure = float(values["brightness"]) * 1.1
	env.ssao_enabled = get_v("ssao")
	env.ssr_enabled = get_v("ssr")
	env.volumetric_fog_enabled = get_v("fog")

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
			out.append(pair[1])
	return ", ".join(out)

func _event_from(b: Array) -> InputEvent:
	match b[0]:
		"k":
			var e := InputEventKey.new()
			e.physical_keycode = int(b[1])
			return e
		"m":
			var m := InputEventMouseButton.new()
			m.button_index = int(b[1])
			return m
		"b":
			var j := InputEventJoypadButton.new()
			j.button_index = int(b[1])
			j.device = -1
			return j
		_:
			var a := InputEventJoypadMotion.new()
			a.axis = int(b[1])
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
	c.save(PATH)

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	for k in values:
		values[k] = c.get_value("options", k, values[k])
	for a in bindings:
		bindings[a] = c.get_value("input", a, bindings[a])
	# 0.7 settings had one switch for every effect: keep a player's "off" choice.
	if not c.has_section_key("options", "fog") and not values["high_quality"]:
		values["fog"] = false
		values["ssao"] = false
		values["ssr"] = false
