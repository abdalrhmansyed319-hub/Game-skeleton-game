extends Node
## Keeps play smooth. Autoloaded as `Smooth`. Three jobs:
##  1. Shadow budget  - only the lamps nearest the camera draw shadow maps.
##  2. Loading veil   - a level change shows "Loading" instead of a frozen picture, and stays up
##                      until the new district has drawn its first (most expensive) frames.
##  3. Warm-up        - models and textures load on a background thread while the menu is open.
## It never changes game rules: only what is drawn and when files are read.

## Shadowed omni lamps allowed at once, by the `shadow_quality` setting (0..4).
const BUDGET := [0, 0, 3, 4, 10]
const RETHINK := 0.2          # seconds between shadow re-ranking
const KEEP_BONUS := 1.5       # metres of advantage for a lamp already shadowed (no flicker)
const FADE_IN := 4.0          # shadow opacity per second
const VEIL_FRAMES := 3        # drawn frames to hide after a level is built
const VEIL_CAP_MS := 1200      # very slow machines: never hold the veil longer than this
const WARM_DIRS := ["res://assets/models/", "res://assets/textures/"]

var _lights: Array[OmniLight3D] = []
var _timer := 0.0
var _dirty := false
var _veil_layer: CanvasLayer
var _veil: Control
var _veil_label: Label
var _veil_frames := 0
var _veil_deadline := 0
var _pending: Array[String] = []
var _warm: Array[Resource] = []   # held so the engine's cache keeps them

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_veil()

# ---------------------------------------------------------------- shadow budget
## Perf calls this after it decides whether a lamp MAY cast a shadow under the current settings.
func track(light: Light3D) -> void:
	if not light is OmniLight3D:
		return
	light.set_meta("smooth_allowed", light.shadow_enabled)
	if not light in _lights:
		_lights.append(light as OmniLight3D)
	_dirty = true

## Ranks the permitted lamps by distance to the camera and lights the shadows of the closest ones.
func rebudget() -> void:
	_dirty = false
	_timer = RETHINK
	var alive: Array[OmniLight3D] = []
	for l in _lights:
		if is_instance_valid(l) and not l.is_queued_for_deletion():
			alive.append(l)
	_lights = alive
	var root := get_tree().root
	var cam := root.get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var ranked: Array = []
	for l in _lights:
		# Lamps in the cinematic SubViewports belong to another world: leave them alone.
		if not l.is_inside_tree() or l.get_viewport() != root or not l.get_meta("smooth_allowed", false):
			continue
		var d := eye.distance_to(l.global_position) - (KEEP_BONUS if l.shadow_enabled else 0.0)
		# A switched-off or hidden lamp must not use up a slot.
		if l.light_energy <= 0.01 or not l.is_visible_in_tree():
			d += 1000.0
		ranked.append([d, l])
	ranked.sort_custom(func(a, b): return a[0] < b[0])
	var budget: int = BUDGET[clampi(int(Settings.get_v("shadow_quality")), 0, 4)]
	for i in ranked.size():
		var lamp: OmniLight3D = ranked[i][1]
		var on := i < budget
		if on and not lamp.shadow_enabled and lamp.has_meta("smooth_ranked"):
			lamp.shadow_opacity = 0.0
		lamp.shadow_enabled = on
		lamp.set_meta("smooth_ranked", true)

# ---------------------------------------------------------------- loading veil
func _build_veil() -> void:
	_veil_layer = CanvasLayer.new()
	_veil_layer.layer = 99
	add_child(_veil_layer)
	_veil = ColorRect.new()
	_veil.color = Color(0.047, 0.043, 0.039)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil_layer.add_child(_veil)
	_veil_label = Label.new()
	_veil_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_veil_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_veil_label.add_theme_font_override("font", preload("res://theme/fonts/heading.tres"))
	_veil_label.add_theme_font_size_override("font_size", 28)
	_veil_label.add_theme_color_override("font_color", Color(0.95, 0.7, 0.17))
	_veil.add_child(_veil_label)
	# Invisible through alpha, not `visible`, so it is already laid out when first needed.
	_veil.modulate.a = 0.0

## Put the veil on screen NOW, before a blocking level build.
func cover() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_veil_label.text = Loc.translate("Loading")
	_veil.modulate.a = 1.0
	_veil_frames = VEIL_FRAMES
	_veil_deadline = 0
	RenderingServer.force_draw()

func covering() -> bool:
	return _veil.modulate.a > 0.0

# ---------------------------------------------------------------- warm-up
## Read models and textures in the background. Called once, by the real game only.
func warm_up() -> void:
	for dir in WARM_DIRS:
		# In an exported game only the ".import" remaps are listed; strip to the source path.
		for file in DirAccess.get_files_at(dir):
			var path: String = dir + file.trim_suffix(".import")
			if (path.ends_with(".glb") or path.ends_with(".png")) and not path in _pending:
				if ResourceLoader.load_threaded_request(path) == OK:
					_pending.append(path)

func warming() -> bool:
	return not _pending.is_empty()

func _collect(wait: bool) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		var path := _pending[i]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and not wait:
			continue
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var res := ResourceLoader.load_threaded_get(path)
			if res:
				_warm.append(res)
		_pending.remove_at(i)

func _exit_tree() -> void:
	_collect(true)
	_warm.clear()

# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	_timer -= delta
	if _dirty or (_timer <= 0.0 and not _lights.is_empty()):
		rebudget()
	for l in _lights:
		if is_instance_valid(l) and l.shadow_opacity < 1.0:
			l.shadow_opacity = minf(1.0, l.shadow_opacity + delta * FADE_IN)
	if not _pending.is_empty():
		_collect(false)
	if _veil.modulate.a > 0.0:
		# The clock starts on the first frame after the build, not during it.
		if _veil_deadline == 0:
			_veil_deadline = Time.get_ticks_msec() + VEIL_CAP_MS
		if _veil_frames > 0 and Time.get_ticks_msec() < _veil_deadline:
			_veil_frames -= 1
		else:
			_veil.modulate.a = maxf(0.0, _veil.modulate.a - delta * 6.0)
