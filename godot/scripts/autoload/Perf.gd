extends Node
## Adaptive graphics. Autoloaded as `Perf`.
## One place applies every quality setting to the engine and to whatever is in the scene tree
## (lights, particles, cameras, water), so changes take effect immediately and in every level.
## In Auto mode it also feeds measured frame times to AdaptiveController.

const Profile := preload("res://scripts/perf/HardwareProfile.gd")
const Presets := preload("res://scripts/perf/GraphicsPresets.gd")
const Controller := preload("res://scripts/perf/AdaptiveController.gd")
const M := preload("res://scripts/world/Mats.gd")

const HISTORY := 600
const LOAD_GRACE := 6.0

var hardware := {}
var assessment := {}
var controller := Controller.new()
var last_change := ""          # shown in the settings menu
var renderer := "forward_plus"

var _queue: Array[Node] = []
var _times: Array[float] = []
var _last_usec := 0
var _held := false
var _focused := true
var _level_seen: Node = null
var _pending_up := false       # a preset upgrade waiting for the next area, so play is not disturbed
var _overlay: Label
var _overlay_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	renderer = RenderingServer.get_current_rendering_method()
	hardware = Profile.gather()
	assessment = Profile.classify(hardware)
	get_tree().node_added.connect(_on_node_added)
	if "--safe-graphics" in OS.get_cmdline_user_args():
		Settings.apply_preset(0)
		last_change = "Started with --safe-graphics: Very Low."
	_start_controller()
	if is_auto():
		_sync_auto()
	else:
		apply_all()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_overlay = Label.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_overlay.offset_left = -520
	_overlay.offset_right = -12
	_overlay.offset_top = 8
	_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_overlay.add_theme_font_size_override("font_size", 15)
	_overlay.add_theme_color_override("font_outline_color", Color.BLACK)
	_overlay.add_theme_constant_override("outline_size", 6)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = false
	layer.add_child(_overlay)
	if Settings.recovered_note != "":
		last_change = Settings.recovered_note

# ---------------------------------------------------------------- capabilities
func forward_plus() -> bool:
	return renderer == "forward_plus"

func compatibility() -> bool:
	return renderer == "gl_compatibility"

func is_auto() -> bool:
	return str(Settings.values["gfx_mode"]) == "auto"

func refresh_rate() -> float:
	return float(hardware.get("refresh", -1.0))

## Frame-rate caps worth offering on this display (0 = unlimited).
func fps_choices() -> Array:
	var hz := refresh_rate()
	var out := [30, 60]
	for f in [90, 120]:
		if hz <= 0.0 or hz >= f - 1 or int(Settings.values["fps_limit"]) == f:
			out.append(f)
	out.append(0)
	return out

func hardware_summary() -> String:
	var gpu := str(hardware.get("adapter", ""))
	return "%s · %s · %s" % [gpu if gpu != "" else "unknown graphics device",
		Profile.TIER_NAMES[assessment.get("tier", 1)], {"forward_plus": "Forward+", "mobile": "Mobile renderer", "gl_compatibility": "Compatibility renderer"}.get(renderer, renderer)]

# ---------------------------------------------------------------- auto mode
func target_fps() -> float:
	var cap := float(Settings.values["fps_limit"])
	var t := cap
	if cap <= 0.0:
		t = 30.0 if int(assessment.get("tier", 1)) == 0 else 60.0
	var hz := refresh_rate()
	if hz > 20.0 and int(Settings.values["vsync_mode"]) != 0:
		t = minf(t, hz)
	return t

func _max_auto_preset() -> int:
	var tier: int = assessment.get("tier", 1)
	var top: int = [1, 2, 2, 3, 4, 4][tier]
	# Outside Forward+, High and Ultra add little that the renderer can actually draw.
	return mini(top, 3) if not forward_plus() else top

func _start_controller() -> void:
	var p: int = assessment.get("preset", 1)
	var s := -1.0
	# What Auto learned last time still applies if the hardware and renderer are the same.
	if str(Settings.values["auto_device"]) == _device_key() and int(Settings.values["auto_preset"]) >= 0:
		p = int(Settings.values["auto_preset"])
		s = float(Settings.values["auto_scale"])
	controller.setup(p, _max_auto_preset(), target_fps(), s)

func _device_key() -> String:
	return "%s|%s" % [hardware.get("adapter", ""), renderer]

## Copies the controller's choice into Settings and applies it.
func _sync_auto() -> void:
	for k in Presets.LIST[controller.preset]:
		Settings.values[k] = Presets.LIST[controller.preset][k]
	Settings.values["render_scale"] = controller.scale
	Settings.values["auto_preset"] = controller.preset
	Settings.values["auto_scale"] = controller.scale
	Settings.values["auto_device"] = _device_key()
	_pending_up = false
	Settings.save_settings()
	apply_all()
	Settings.changed.emit()

## Called when the player changes the mode or a limit.
func settings_changed(key: String) -> void:
	controller.target_fps = target_fps()
	if key == "gfx_mode" and is_auto():
		_start_controller()
		last_change = "Auto: starting at %s (%s)." % [Presets.NAMES[controller.preset], assessment.get("reason", "")]
		_sync_auto()

## Forget what Auto learned and start again from the hardware assessment.
func reset_auto() -> void:
	Settings.values["auto_preset"] = -1
	Settings.values["auto_device"] = ""
	controller = Controller.new()
	_start_controller()

func hold_adaptation(on: bool) -> void:
	_held = on
	controller.reset_window(1.0)

func _may_adapt() -> bool:
	if _held or not _focused or get_tree().paused or not is_auto():
		return false
	var main = UI.main
	if main == null or not main.playing() or UI.modal_open() or UI.cine.visible or UI.directing():
		return false
	return true

func _adapt(frame_ms: float) -> void:
	var main = UI.main
	var lvl: Node = main.level if main else null
	if lvl != _level_seen:
		_level_seen = lvl
		controller.reset_window(LOAD_GRACE)
		if _pending_up and is_auto():
			_sync_auto()
		return
	if not _may_adapt():
		controller.reset_window(1.0)
		return
	if _pending_up:
		return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	var change := controller.feed(frame_ms, gpu)
	if change.is_empty():
		if controller.reason != "" and controller.reason.begins_with("Already"):
			last_change = controller.reason
		return
	last_change = "Auto: " + controller.reason
	print("Perf: ", last_change)
	if change["action"] == "preset" and change["up"]:
		# New shadows and effects mean a hitch: wait for a loading screen.
		_pending_up = true
		last_change += " (takes effect in the next area)"
		Settings.values["auto_preset"] = controller.preset
		Settings.values["auto_scale"] = controller.scale
		Settings.save_settings()
		return
	_sync_auto()
	if change["action"] == "preset":
		UI.toast(Loc.translate("Graphics eased to %s to keep play smooth. See Settings > Graphics.") % Loc.translate(Presets.NAMES[controller.preset]), 4.0)

# ---------------------------------------------------------------- applying
func _v(key: String):
	return Settings.get_v(key)

func apply_all() -> void:
	var root := get_tree().root
	var headless := DisplayServer.get_name() == "headless"
	_style_viewport(root)
	root.scaling_3d_scale = clampf(float(_v("render_scale")), 0.5, 1.0)
	# FSR sharpens a reduced picture; it exists only in Forward+.
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if forward_plus() and root.scaling_3d_scale < 0.99 and root.scaling_3d_scale >= 0.7 else Viewport.SCALING_3D_MODE_BILINEAR
	root.positional_shadow_atlas_size = int(_v("shadow_size"))
	root.content_scale_factor = clampf(float(_v("ui_scale")), 0.7, 1.5)
	root.use_occlusion_culling = not OS.has_environment("LSB_NO_OCCLUSION")
	root.mesh_lod_threshold = [4.0, 2.0, 1.0, 0.5][clampi(int(_v("effects")), 0, 3)]
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var sq := clampi(int(_v("shadow_quality")), 0, 4)
	if not compatibility():
		RenderingServer.positional_soft_shadow_filter_set_quality(Presets.SHADOW_FILTER[sq])
		RenderingServer.directional_soft_shadow_filter_set_quality(Presets.SHADOW_FILTER[sq])
	if forward_plus():
		var ultra := int(_v("effects")) >= 3
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if ultra else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, not ultra, 0.5, 2, 50.0, 300.0)
		var fog_res: int = [32, 48, 64, 96][clampi(int(_v("effects")), 0, 3)]
		RenderingServer.environment_set_volumetric_fog_volume_size(fog_res, fog_res)
	var cap := int(_v("fps_limit"))
	Engine.max_fps = cap if _focused else 30
	# Tick physics at the displayed rate above 60 Hz, so movement does not judder.
	var shown := float(cap) if cap > 0 else refresh_rate()
	Engine.physics_ticks_per_second = clampi(roundi(shown), 60, 144) if shown > 61.0 else 60
	if not headless:
		var modes := [DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX]
		var want: int = modes[clampi(int(_v("vsync_mode")), 0, 3)]
		if DisplayServer.window_get_vsync_mode() != want:
			DisplayServer.window_set_vsync_mode(want)
	controller.target_fps = target_fps()
	_apply_water()
	_walk(root)
	Smooth.rebudget()

func _walk(n: Node) -> void:
	_style(n)
	for c in n.get_children():
		_walk(c)

func _on_node_added(n: Node) -> void:
	# Styled on the next frame, after the creating code has finished setting it up.
	if n is Light3D or n is CPUParticles3D or n is Camera3D or n is SubViewport:
		_queue.append(n)

func _style_viewport(v: Viewport) -> void:
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(int(_v("msaa")), 0, 2)]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _v("fxaa") and not compatibility() else Viewport.SCREEN_SPACE_AA_DISABLED
	var t := clampi(int(_v("texture_quality")), 0, 3)
	v.texture_mipmap_bias = Presets.MIP_BIAS[t]
	v.anisotropic_filtering_level = Presets.ANISO[t]

func _style(n: Node) -> void:
	if n is Light3D:
		_style_light(n)
	elif n is CPUParticles3D:
		if not n.has_meta("lsb_amount"):
			n.set_meta("lsb_amount", n.amount)
		var base: int = n.get_meta("lsb_amount")
		var want := maxi(mini(base, 6), roundi(base * Presets.PARTICLES[clampi(int(_v("effects")), 0, 3)]))
		if n.amount != want:
			n.amount = want
	elif n is Camera3D:
		if not n.has_meta("lsb_far"):
			n.set_meta("lsb_far", n.far)
		n.far = minf(n.get_meta("lsb_far"), [60.0, 90.0, 4000.0, 4000.0][clampi(int(_v("effects")), 0, 3)])
	elif n is SubViewport:
		_style_viewport(n)

func _style_light(l: Light3D) -> void:
	if not l.has_meta("lsb_shadow"):
		l.set_meta("lsb_shadow", l.shadow_enabled)
		l.set_meta("lsb_fade", Vector3(l.distance_fade_begin, l.distance_fade_length, l.distance_fade_shadow))
	var q := clampi(int(_v("shadow_quality")), 0, 4)
	l.shadow_enabled = l.get_meta("lsb_shadow") and q > 0 and (q >= 2 or l is SpotLight3D)
	if l.distance_fade_enabled:
		var f: Vector3 = l.get_meta("lsb_fade")
		var k: float = Presets.LIGHT_RANGE[clampi(int(_v("effects")), 0, 3)]
		l.distance_fade_begin = f.x * k
		l.distance_fade_length = f.y
		l.distance_fade_shadow = Presets.SHADOW_FADE[q]
	# Compatibility only has cube-map lamp shadows: six extra passes per lamp. The game never drew
	# them there before (it asked for a mode this renderer rejects), so only Ultra pays for them.
	if compatibility() and l is OmniLight3D:
		l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
		l.shadow_enabled = l.shadow_enabled and q >= 4
	Smooth.track(l)

func _apply_water() -> void:
	for key in M.cache:
		if key.begins_with("w"):
			M.style_water(M.cache[key])

# ---------------------------------------------------------------- measuring
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		Engine.max_fps = 30
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		Engine.max_fps = int(Settings.values["fps_limit"])
		controller.reset_window(2.0)

func _process(_delta: float) -> void:
	while not _queue.is_empty():
		var n = _queue.pop_back()   # may already be freed
		if is_instance_valid(n) and n.is_inside_tree():
			_style(n)
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		var ms := (now - _last_usec) / 1000.0
		_times.append(ms)
		if _times.size() > HISTORY:
			_times.pop_front()
		_adapt(ms)
	_last_usec = now
	_overlay.visible = bool(Settings.values["show_fps"])
	if _overlay.visible:
		_overlay_t -= _delta
		if _overlay_t <= 0.0:
			_overlay_t = 0.5
			_overlay.text = overlay_text()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_F3:
		Settings.set_v("show_fps", not Settings.values["show_fps"])

## {avg_fps, low1_fps, worst_ms, spikes} over the last few seconds.
func stats() -> Dictionary:
	if _times.is_empty():
		return {"avg_fps": 0.0, "low1_fps": 0.0, "worst_ms": 0.0, "spikes": 0}
	var sorted := _times.duplicate()
	sorted.sort()
	var total := 0.0
	for t in sorted:
		total += t
	var n := maxi(1, int(ceil(sorted.size() * 0.01)))
	var worst := 0.0
	for i in n:
		worst += sorted[sorted.size() - 1 - i]
	var median: float = sorted[int(sorted.size() / 2.0)]
	return {"avg_fps": 1000.0 * sorted.size() / total, "low1_fps": 1000.0 * n / worst,
		"worst_ms": sorted[-1], "spikes": sorted.filter(func(t): return t > median * 1.5 + 4.0).size()}

func overlay_text() -> String:
	var s := stats()
	var vp := get_tree().root.get_viewport_rid()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	return "%.0f fps (1%% low %.0f, worst %.0f ms, %d spikes)\nCPU render %.1f ms · game %.1f ms · GPU %s\n%d draws · video %.0f MB · memory %.0f MB\n%s%s · %d%% scale" % [
		s["avg_fps"], s["low1_fps"], s["worst_ms"], s["spikes"], cpu,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, ("%.1f ms" % gpu) if gpu > 0.0 else "n/a",
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, OS.get_static_memory_usage() / 1048576.0,
		"Auto: " if is_auto() else "", Presets.NAMES[controller.preset] if is_auto() else str(Settings.values["gfx_mode"]).capitalize(),
		roundi(get_tree().root.scaling_3d_scale * 100)]
