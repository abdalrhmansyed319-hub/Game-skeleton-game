extends Node
## Game flow: title, level loading, checkpoints, death, endings.

const Wings := preload("res://scripts/levels/Wings.gd")
const LEVELS := {
	"prologue": "res://scripts/levels/Prologue.gd", "ch1": "res://scripts/levels/Ch1.gd",
	"ch2": "res://scripts/levels/Ch2.gd", "ch3": "res://scripts/levels/Ch3.gd",
	"ch4": "res://scripts/levels/Ch4.gd", "ch5": "res://scripts/levels/Ch5.gd",
	"ch6": "res://scripts/levels/Ch6.gd", "backdrop": "res://scripts/levels/Backdrop.gd",
	"i1": "res://scripts/levels/Overflow.gd", "i2": "res://scripts/levels/Cistern.gd", "i3": "res://scripts/levels/PressLine.gd",
	"i4": "res://scripts/levels/LanternStreet.gd",
	"i5": "res://scripts/levels/RelayGallery.gd",
	"b1": "res://scripts/levels/BellChamber.gd",
}
const Endings := preload("res://scripts/levels/Endings.gd")
const Scenes := preload("res://scripts/levels/Scenes.gd")
const IntroScene := preload("res://addons/jamami_intro/jamami_intro.tscn")

var level
var _playing := false
var _intro
var _intro_start_ms := 0
var _fade: ColorRect
var _report := ""      # shift report waiting to be shown in the next district

func _ready() -> void:
	UI.main = self
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	Game.died.connect(_on_death)
	Settings.changed.connect(_on_settings)
	# Studio logo plays over the title build. Only as the real main scene:
	# skipped headless, for benchmarks, and when a test harness embeds Main.
	if get_parent() == get_tree().root and DisplayServer.get_name() != "headless" and not ("--benchmark" in OS.get_cmdline_user_args()):
		var intro = IntroScene.instantiate()
		add_child(intro)
		_intro = intro
		_intro_start_ms = Time.get_ticks_msec()
		intro.finished.connect(_on_intro_finished)
	to_title()
	if "--benchmark" in OS.get_cmdline_user_args():
		var bench = load("res://scripts/perf/Benchmark.gd").new()
		bench.main = self
		add_child(bench)

func _on_intro_finished() -> void:
	if is_instance_valid(_intro):
		_intro.queue_free()
	_intro = null

func playing() -> bool:
	return _playing

## Keep the pointer mode in step with what is currently interactive. While the shift is
## running and nothing is covering the screen (modal, story card, in-engine cutscene)
## the mouse must be captured from the very first frame, so the player can look around
## immediately. Overlays release the capture so the pointer stays usable for clicks and
## keyboard navigation; the next frame re-captures once they close.
func _sync_mouse() -> void:
	var want_capture: bool = _playing and not UI.modal_open() and not UI.cine.visible \
		and not UI.directing() and not get_tree().paused
	var want := Input.MOUSE_MODE_CAPTURED if want_capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want

func _on_settings() -> void:
	if level and level.env:
		Settings.apply_env(level.env)

func fade_blink(time := 0.8) -> void:
	_fade.color.a = 1.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", 0.0, time)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _playing and not UI.modal_open() and not UI.cine.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _playing and not UI.modal_open() and not UI.cine.visible and not UI.directing():
		UI.menus.pause_menu()

func _clear_level() -> void:
	if UI.directing():
		UI.director.on_done = Callable()
		UI.director.finish()
	UI.clear_dialogue()
	UI.transition.visible = false
	UI.hud.tuner_bands = []
	UI.hud.hand_mode = false
	UI.hud.surge_time = 0.0
	UI.hud.marker_visible = false
	UI.prompt("")
	if level:
		remove_child(level)
		level.queue_free()
		level = null

func _make(id: String):
	var l = load(LEVELS[id]).new()
	l.main = self
	l.id = id
	add_child(l)
	l.build()
	return l

func to_title() -> void:
	UI.close_all()
	_playing = false
	_clear_level()
	UI.show_hud(false)
	level = _make("backdrop")
	Sfx.ambient(true)
	Sfx.mood("safe")
	UI.menus.title()

func new_game(difficulty: int) -> void:
	Game.new_game(difficulty)
	start_level("prologue", false)
	UI.cine.play(Endings.opening())

## Jump to a chapter with the equipment a player would have by then.
func start_chapter(id: String) -> void:
	Game.new_game(Game.difficulty)
	var n := Game.LEVEL_IDS.find(id)
	for chapter in Game.INTERLUDES:
		if Game.INTERLUDES[chapter] == id:
			n = Game.LEVEL_IDS.find(chapter)
	# The boss chamber sits after chapter 5: the same kit as arriving at chapter 6.
	if id == "b1":
		n = Game.LEVEL_IDS.find("ch6")
	if n >= 1:
		Game.flags["has_hat"] = true
		Game.tools.append("wrench")
		Game.current_tool = "wrench"
	if n >= 2:
		Game.flags["has_hand"] = true
		Game.flags["pip_rescued"] = true
	if n >= 3:
		Game.tools.append("hose")
	if n >= 4:
		Game.tools.append("tuner")
		Game.flags["met_vale"] = n >= 5
	if n >= 5:
		Game.tools.append("sealant")
	Game.level_id = id
	start_level(id, false)

func load_slot(slot: String, keep_found := false) -> void:
	if Game.load_from(slot, keep_found):
		start_level(Game.level_id, true)
	else:
		UI.toast("That save could not be read.")

func reload_checkpoint() -> void:
	load_slot("auto", true)

func next_level(id: String) -> void:
	if level and level.id != id and Game.LEVEL_IDS.find(id) > Game.LEVEL_IDS.find(level.id) and not Wings.cleared(level.id):
		var where: Vector2i = Wings.LAYOUT[level.id]["path"][0]
		UI.say([["Dot", "Not yet. The interlock on that route is still shut - deal with %s first. I've marked it." % Wings.title(level.id).to_lower()]])
		level.objective("Clear the marked side wing to release the route onward.", level.to_world(where))
		return
	# Set-piece locations sit between chapters.
	var between: String = Game.INTERLUDES.get(id, "")
	if between != "" and level and level.id != between and not Game.has(between + "_done") and Game.LEVEL_IDS.find(level.id) == Game.LEVEL_IDS.find(id) - 1:
		id = between
	_report = Game.shift_report(level.id) if level else ""
	Game.level_id = id
	Game.checkpoint_pos = []
	Game.explored = {}
	_playing = false
	start_level.call_deferred(id, false)

func start_level(id: String, from_checkpoint: bool) -> void:
	UI.close_all()
	_clear_level()
	Game.level_id = id
	level = _make(id)
	level.begin()
	var p: Vector3 = level.pos("start")
	var yaw: float = level.start_yaw
	if from_checkpoint and Game.checkpoint_pos.size() == 3:
		p = Vector3(Game.checkpoint_pos[0], Game.checkpoint_pos[1], Game.checkpoint_pos[2])
		yaw = Game.checkpoint_yaw
	level.player.teleport(p, yaw)
	level.refresh()
	level.player.update_hat()
	_playing = true
	UI.show_hud(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	fade_blink(1.2)
	UI.title_card(Game.LEVEL_NAMES[id], id)
	var fresh := not Game.has("intro_" + id)
	Game.flags["intro_" + id] = true
	checkpoint()
	if fresh:
		var scene: Array = Scenes.intro(level)
		if scene.is_empty():
			level.intro()
			if level.objective_text != "":
				UI.toast(level.objective_text, 6.0)
			_post_report()
		else:
			UI.director.play(level, scene, func():
				if level.objective_text != "":
					UI.toast(level.objective_text, 6.0)
				_post_report())
	else:
		_post_report()

func _post_report() -> void:
	if _report != "":
		UI.toast(_report, 9.0)
		_report = ""

func checkpoint() -> void:
	if level == null or level.player == null:
		return
	var p: Vector3 = level.player.global_position
	if level.player.mode == "body":
		p = level.player.last_safe
	Game.checkpoint_pos = [p.x, p.y, p.z]
	Game.checkpoint_yaw = level.player.yaw
	Game.save_to("auto")

func _on_death() -> void:
	_playing = false
	UI.clear_dialogue()
	_fade.color.a = 1.0
	Sfx.play("bones", 4.0)
	_recover.call_deferred()

func _recover() -> void:
	reload_checkpoint()
	Game.health = maxi(Game.health, 2)
	Game.health_changed.emit()
	var hint := Game.take_death_hint()
	UI.toast("Morrow pulls himself together at the last checkpoint." + ("\n" + hint if hint != "" else ""), 8.0 if hint != "" else 5.0)

func end_game(which: String) -> void:
	Game.ending = which
	_playing = false
	UI.show_hud(false)
	UI.clear_dialogue()
	Sfx.mood("")
	UI.director.play(level, Scenes.ending(level, which), func():
		UI.show_hud(false)
		UI.cine.play(Endings.epilogue(which), show_credits))

func show_credits() -> void:
	UI.cine.play(Endings.credits(), func():
		var box: VBoxContainer = UI.open_modal("Shift Complete", 620, "FORM NS-99")
		UI.text_line(box, Endings.summary())
		UI.button(box, "Return to the final decision", func(): load_slot("final"), true)
		UI.button(box, "Quit to title", func(): to_title()))

func _process(_delta: float) -> void:
	# Failsafe: the intro must never leave the screen black, however it stalls.
	if _intro != null:
		if not is_instance_valid(_intro):
			_intro = null
		elif Time.get_ticks_msec() - _intro_start_ms > 12000:
			_intro.queue_free()
			_intro = null
	_sync_mouse()
	var show := false
	if _playing and level and level.player and level.marker != Vector3.INF:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var target: Vector3 = level.marker + Vector3(0, 1.5, 0)
			var size := UI.root.size
			var sp := cam.unproject_position(target)
			if cam.is_position_behind(target):
				sp = Vector2(size.x - sp.x, size.y)
			UI.hud.marker_screen = sp.clamp(Vector2(40, 100), size - Vector2(40, 220))
			UI.hud.marker_dist = level.player.global_position.distance_to(level.marker)
			show = UI.hud.marker_dist > 2.5
	UI.hud.marker_visible = show
