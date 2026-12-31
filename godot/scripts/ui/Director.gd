extends Control
const T := preload("res://scripts/ui/style/Tokens.gd")
## In-engine cinematics: a second camera, letterbox, subtitles and actor blocking inside the
## live level. Space/Enter advances a shot, Tab skips the whole scene, Esc pauses. Story state never lives
## here - the finishing callback does that - so skipping is always safe.
##
## Shot keys: cam, cam_to, look, look_to (Vector3 or Node3D), fov, time, speaker, text,
## do (Callable), act [[rig, gesture, mood, look_at]], walk [[node, to, seconds]].

var active := false
var force := false          # tests set this to exercise scenes headless
var level
var shots: Array = []
var index := -1
var on_done := Callable()
var cam: Camera3D
var _t := 0.0
var _len := 4.0
var _bars := 0.0
var _prev_mode := "body"
var _prev_yaw := 0.0
var _walks: Array = []
var _sway := 0.0
var _key: OmniLight3D   # soft fill that travels with the lens so faces always read

func play(lvl, list: Array, done := Callable()) -> void:
	Sfx.stop_dialogue()
	if active:
		finish()
	if list.is_empty() or lvl == null or lvl.player == null or (DisplayServer.get_name() == "headless" and not force):
		# Headless runs keep the actions and outcome without the staging.
		for s in list:
			if s.has("do"):
				s["do"].call()
		if done.is_valid():
			done.call()
		return
	level = lvl
	shots = list
	on_done = done
	index = -1
	active = true
	visible = true
	_walks = []
	_bars = 0.0
	_prev_mode = level.player.mode
	_prev_yaw = level.player.rig.rotation.y
	if _prev_mode == "body":
		level.player.mode = "cine"
	level.player.velocity = Vector3.ZERO
	level.player.rig.speed = 0.0
	level.player.lamp.visible = false
	for e in level.enemies:
		e.process_mode = Node.PROCESS_MODE_DISABLED
	cam = Camera3D.new()
	level.add_child(cam)
	cam.current = true
	_key = OmniLight3D.new()
	_key.light_color = Color("ffe4c4")
	_key.omni_range = 7.0
	_key.light_energy = 0.55
	_key.light_volumetric_fog_energy = 0.0
	cam.add_child(_key)
	_key.position = Vector3(0.7, 0.5, -0.3)
	UI.show_hud(false)
	_next()

func speaker() -> String:
	if not active or index < 0 or index >= shots.size():
		return ""
	return str(shots[index].get("speaker", ""))

func _point(v) -> Vector3:
	if v is Node3D:
		return v.global_position + Vector3(0, 1.45, 0)
	return v

func _next() -> void:
	index += 1
	if index >= shots.size():
		finish()
		return
	var s: Dictionary = shots[index]
	_t = 0.0
	var text: String = s.get("text", "")
	_len = float(s.get("time", maxf(3.2, 1.6 + text.length() * 0.058)))
	if s.has("do"):
		s["do"].call()
	for a in s.get("act", []):
		var rig: Node3D = a[0]
		if a.size() > 1 and a[1] != "":
			rig.gesture(a[1], minf(_len, 2.6))
		if a.size() > 2:
			rig.mood = a[2]
		if a.size() > 3:
			rig.look_target = _point(a[3])
	for w in s.get("walk", []):
		var n: Node3D = w[0]
		_walks.append([n, n.global_position, w[1], 0.0, float(w[2])])
		var dir: Vector3 = w[1] - n.global_position
		if Vector2(dir.x, dir.z).length() > 0.1:
			var yaw := atan2(-dir.x, -dir.z)
			if n == level.player:
				n.rig.rotation.y = yaw
			else:
				n.rotation.y = yaw
	var who: String = s.get("speaker", "")
	if who == "Dot":
		Sfx.play("radio", -12.0)
	elif who == "Undertone":
		Sfx.play("whisper", -4.0)
	var voice_length := Sfx.voice_duration(text, who)
	var voice_started := Sfx.play_dialogue(text, who)
	if voice_started:
		_len = maxf(_len, voice_length + 0.25)
	_place_camera(0.0)

func _place_camera(k: float) -> void:
	var s: Dictionary = shots[index]
	var e := smoothstep(0.0, 1.0, k)
	var from: Vector3 = s["cam"]
	var p: Vector3 = from.lerp(s.get("cam_to", from), e)
	var look := _point(s["look"])
	if s.has("look_to"):
		look = look.lerp(_point(s["look_to"]), e)
	# Never let a wall get between the lens and its subject.
	var q := PhysicsRayQueryParameters3D.create(look, p, 1)
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(q)
	if not s.get("through", false) and not hit.is_empty() and look.distance_to(hit["position"]) > 1.0:
		p = hit["position"] + (look - p).normalized() * 0.3
	p += Vector3(sin(_sway * 0.9) * 0.012, sin(_sway * 1.3) * 0.009, cos(_sway * 0.7) * 0.012)
	cam.global_position = p
	if p.distance_to(look) > 0.1:
		cam.look_at(look)
	cam.fov = float(s.get("fov", 55.0))

func _process(delta: float) -> void:
	if active and UI.transition.holding():
		if Input.is_action_just_pressed("skip"):
			UI.transition.dismiss()
		return
	if not active:
		return
	if not is_instance_valid(level) or not is_instance_valid(cam):
		active = false
		visible = false
		return
	# Wait behind story cards and freeze while the pause menu is open.
	visible = not UI.cine.visible
	if UI.modal_open() or UI.cine.visible:
		return
	_t += delta
	_sway += delta
	_bars = minf(1.0, _bars + delta * 2.5)
	var i := 0
	while i < _walks.size():
		var w: Array = _walks[i]
		w[3] += delta
		var n = w[0]
		if not is_instance_valid(n):
			_walks.remove_at(i)
			continue
		var k := clampf(w[3] / w[4], 0.0, 1.0)
		n.global_position = (w[1] as Vector3).lerp(w[2], k)
		var spd: float = (w[1] as Vector3).distance_to(w[2]) / w[4] if k < 1.0 else 0.0
		if n == level.player:
			n.rig.speed = spd
		else:
			n.speed = spd
		if k >= 1.0:
			_walks.remove_at(i)
		else:
			i += 1
	_place_camera(clampf(_t / _len, 0.0, 1.0))
	if Input.is_action_just_pressed("journal"):
		skip_all()
		return
	if _t >= _len or (_t > 0.35 and (Input.is_action_just_pressed("skip") or Input.is_action_just_pressed("interact"))):
		_next()
	queue_redraw()

## Jump to the end, still running every remaining scripted action.
func skip_all() -> void:
	for i in range(index + 1, shots.size()):
		if shots[i].has("do"):
			shots[i]["do"].call()
	finish()

func finish() -> void:
	if not active:
		return
	Sfx.stop_dialogue()
	active = false
	visible = false
	for w in _walks:
		if is_instance_valid(w[0]):
			w[0].global_position = w[2]
	_walks = []
	if is_instance_valid(level) and level.player:
		if level.player.mode == "cine":
			level.player.mode = _prev_mode
		level.player.rig.speed = 0.0
		level.player.rig.mood = "neutral"
		level.player.rig.look_target = Vector3.INF
		level.player.lamp.visible = level.player.lamp_on
		level.player.cam.current = true
		for e in level.enemies:
			e.process_mode = Node.PROCESS_MODE_INHERIT
		for c in level.get_children():
			if c.has_method("gesture"):
				c.mood = "neutral"
	if is_instance_valid(cam):
		cam.queue_free()
	UI.show_hud(true)
	var cb := on_done
	on_done = Callable()
	if cb.is_valid():
		cb.call()

func _draw() -> void:
	if not active or index < 0 or index >= shots.size():
		return
	var w := size.x
	var h := size.y
	var f: Font = T.MEDIUM
	var fs := int(Settings.get_v("subtitle_size"))
	var s: Dictionary = shots[index]
	var who: String = s.get("speaker", "")
	var text: String = s.get("text", "")
	# Shown text follows the Arabic layer; the shot's English line still drives the voice.
	var shown := Loc.translate(text)
	var show_speaker: bool = text != "" and who != "" and bool(Settings.get_v("speaker_names"))
	# Measure first: the lower letterbox bar grows to fit the text instead of
	# letting long lines (or large subtitle sizes) spill onto the scene.
	var tw := minf(maxf(w * 0.8, 200.0), 1100.0)
	tw = minf(tw, maxf(w - 24.0, 120.0))
	var lines := Vector2.ZERO
	if text != "":
		lines = f.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs)
	var block_h := lines.y + (fs + 8.0 if show_speaker else 0.0)
	var need := block_h + 28.0 if text != "" else h * 0.11
	var bar := clampf(need, h * 0.11, h * 0.38) * _bars
	draw_rect(Rect2(0, 0, w, bar), Color.BLACK)
	draw_rect(Rect2(0, h - bar, w, bar), Color.BLACK)
	if text != "":
		var x := (w - tw) * 0.5
		var y := h - bar + 14.0
		if show_speaker:
			var col: Color = T.SPEAKERS.get(who, T.BONE)
			var who_shown := Loc.speaker_name(who).to_upper()
			draw_string_outline(T.HEADING, Vector2(x, y + T.HEADING.get_ascent(fs - 5)), who_shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs - 5, 6, Color.BLACK)
			draw_string(T.HEADING, Vector2(x, y + T.HEADING.get_ascent(fs - 5)), who_shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs - 5, col)
			y += fs + 8.0
		draw_multiline_string_outline(f, Vector2(x, y + f.get_ascent(fs)), shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 6, 7, Color.BLACK)
		draw_multiline_string(f, Vector2(x, y + f.get_ascent(fs)), shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 6, Color("eee9da"))
	var hw := minf(560.0, w - 24.0)
	draw_string(T.MONO, Vector2(w - 12.0 - hw, h - 8), Loc.translate("[%s] next    [%s] skip scene    [%s] pause") % [Settings.key_label("skip"), Settings.key_label("journal"), Settings.key_label("pause")], HORIZONTAL_ALIGNMENT_RIGHT, hw, 13, Color(T.MUTED, _bars))
