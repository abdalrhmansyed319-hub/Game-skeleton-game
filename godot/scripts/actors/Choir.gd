extends CharacterBody3D
## The Listener at full chorus: the boss of the Bell Chamber. Blind, like the lesser Listener: it
## knows only what it hears. Its flesh cannot be harmed. The arena (BellChamber.gd) owns the phases.
## States: idle, listen, stalk, windup, sweep, recover, inhale, shout, reel, trapped, burst, quiet.

const Models := preload("res://scripts/world/Models.gd")
const Senses := preload("res://scripts/actors/ai/Senses.gd")

const SPEED := [1.9, 2.4, 2.75]
const SWEEP_REACH := 3.5
const SWEEP_WINDUP := [1.1, 0.95, 0.85]
const INHALE := [2.2, 2.2, 1.8]
const SHOUT_EVERY := [999.0, 14.0, 11.0]
const DWELL := [2.4, 2.2, 1.9]     # how long it stands listening where a sound was
const HUNTING := ["windup", "sweep", "recover", "inhale", "shout"]

var level
var kind := "choir"
var patrol: Array = []
var state := "idle"
var phase := 1
var awareness := 0.0
var goal := Vector3.ZERO
var anim: AnimationPlayer
var model: Node3D
var light: OmniLight3D
var rig: Node3D                 # for code shared with other creatures
var _t := 0.0
var _memory := 0.0
var _lure := 0.0               # while a bell rings, quieter things are ignored
var _shout_cd := 10.0
var _sweep_cd := 0.0
var _struck := false
var _path: Array = []
var _repath := 0.0
var _cue := 1.0
var _ring: MeshInstance3D

func _ready() -> void:
	collision_layer = 8
	collision_mask = 3
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.7
	cap.height = 3.4
	shape.shape = cap
	shape.position.y = 1.7
	add_child(shape)
	rig = Node3D.new()
	add_child(rig)
	model = Models.scene("choir")
	rig.add_child(model)
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["idle", "glide", "trapped"]:
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	light = OmniLight3D.new()
	light.position = Vector3(0, 2.6, -1.0)
	light.omni_range = 7.0
	light.light_energy = 1.4
	add_child(light)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.5, 1.0, 0.9, 0.7)
	_ring.material_override = m
	_ring.visible = false
	add_child(_ring)
	Game.noise_made.connect(_on_noise)
	_play("idle")

func _mult() -> float:
	return [0.85, 1.0, 1.12][Game.difficulty]

func _idx() -> int:
	return clampi(phase - 1, 0, 2)

func hunting() -> bool:
	return state in HUNTING

func _play(n: String, blend := 0.25, length := 0.0) -> void:
	if anim.current_animation == n and anim.is_playing():
		return
	var speed := 1.0 if length <= 0.0 else anim.get_animation(n).length / length
	anim.play(n, blend, speed)

func _enter(s: String, t := 0.0) -> void:
	state = s
	_t = t
	_ring.visible = false

# ------------------------------------------------------------------ hearing
func _on_noise(p: Vector3, radius: float) -> void:
	if not state in ["idle", "listen", "stalk", "recover"] or level.player == null or UI.directing():
		return
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	# Soft footsteps only register when they are almost on top of it.
	if radius < 8.0 and d > 2.4:
		return
	if not Senses.hears(level, global_position, p, radius):
		return
	if _lure > 0.0 and radius < 30.0:
		return
	if radius >= 30.0:
		_lure = 6.0
	goal = Vector3(p.x, 0, p.z)
	_memory = 9.0
	_path = []
	if state == "idle" or (state == "listen" and _t <= 0.0):
		_enter("listen", 0.7)
		_play("listen", 0.2, 1.4)
		UI.caption("it swings its horns toward the sound")
	elif state == "listen":
		_enter("stalk")

# ------------------------------------------------------------------ damage
## Flesh: nothing. But while it draws breath the brass horns ring, and brass can be struck.
func hit() -> bool:
	if state == "inhale":
		_enter("reel", 3.0)
		_play("stagger", 0.1, 3.0)
		_shout_cd = SHOUT_EVERY[_idx()]
		Sfx.play("parry", 4.0)
		UI.hud.hit_marker = 0.5
		UI.caption("the horns clang - the breath goes out of it")
		return true
	if not state in ["trapped", "quiet", "burst"]:
		UI.toast("The wrench passes straight through. The brass horns only ring when it draws breath.")
	return false

func push(_v: Vector3) -> void:
	pass

func disperse(_seconds: float) -> void:
	_enter("quiet")
	visible = false
	collision_layer = 0

# ------------------------------------------------------------------ arena events
func set_phase(n: int) -> void:
	phase = n
	_shout_cd = 9.0

func trap(at: Vector3) -> void:
	_enter("trapped")
	global_position = at
	velocity = Vector3.ZERO
	collision_layer = 0
	_play("trapped", 0.1)

func burst() -> void:
	_enter("burst", 1.5)
	collision_layer = 8
	_play("burst", 0.1, 1.5)
	_shout_cd = 8.0

func fall_silent() -> void:
	_enter("quiet")
	_play("quiet", 0.3, 2.4)

# ------------------------------------------------------------------ frame
func _physics_process(delta: float) -> void:
	var player = level.player
	if player == null:
		return
	var alarm: bool = state in HUNTING
	light.light_color = light.light_color.lerp(Color("ff4a2a") if alarm else (Color("ffb030") if state in ["listen", "stalk"] else Color("46e8d0")), minf(1.0, delta * 6.0))
	if UI.directing() or state in ["trapped", "quiet"]:
		return
	_t -= delta
	_lure -= delta
	_sweep_cd -= delta
	var pp: Vector3 = player.global_position
	var to := (pp - global_position) * Vector3(1, 0, 1)
	var d := to.length()
	var moving: bool = Vector2(player.velocity.x, player.velocity.z).length() > 0.4
	# Touch and near breath: it feels anything that stirs close by.
	var felt: bool = player.mode == "body" and (d < 1.7 or (d < 3.0 and moving and not player.crouching))
	if felt and state in ["idle", "listen", "stalk"]:
		goal = pp * Vector3(1, 0, 1)
		_memory = 5.0

	_cue -= delta
	if _cue <= 0:
		_cue = 2.6 if state == "stalk" else 4.0
		Sfx.play_at(level, global_position + Vector3.UP * 2.0, "whisper" if state == "idle" else "drag", 6.0, 36.0)

	var speed := 0.0
	match state:
		"idle":
			_play("idle")
		"listen":
			if _t <= 0.0:
				if _memory > 0.0 and global_position.distance_to(goal) > 1.0:
					_enter("stalk")
				elif _memory <= 0.0:
					_enter("idle")
		"stalk":
			_play("glide", 0.3)
			speed = SPEED[_idx()] * _mult()
			_memory -= delta
			if global_position.distance_to(goal) < 0.7 or _memory <= 0.0:
				speed = 0.0
				_memory = 0.0
				_enter("listen", DWELL[_idx()])
				_play("listen", 0.3, DWELL[_idx()])
		"windup":
			if _t > SWEEP_WINDUP[_idx()] * 0.4:
				_face(to, delta * 5.0)
			if _t <= 0.0:
				_enter("sweep", 0.33)
				_struck = false
				_play("sweep", 0.05, 0.66)
		"sweep":
			if not _struck and _t <= 0.17:
				_struck = true
				var front := (-rig.global_transform.basis.z).dot(to.normalized()) > 0.15
				if d < SWEEP_REACH and (front or d < 1.4) and player.mode == "body":
					Game.death_cause = "choir"
					player.receive_attack(1, global_position, true)
			if _t <= 0.0:
				_enter("recover", 1.5)
		"recover":
			if _t <= 0.0:
				_sweep_cd = 1.2
				_enter("listen", 1.0)
				_play("idle", 0.5)
		"inhale":
			var k := 1.0 - clampf(_t / INHALE[_idx()], 0.0, 1.0)
			_ring.visible = true
			_ring.position = Vector3(0, 2.4, 0)
			# Rings close in on it as it draws breath; the faster they pulse, the nearer the shout.
			_ring.scale = Vector3.ONE * (0.8 + 5.0 * (1.0 - fmod(k * k * 5.0, 1.0)))
			light.light_energy = 1.4 + k * 5.0
			if _t <= 0.0:
				_shout(player)
		"shout":
			_ring.visible = true
			_ring.position = Vector3(0, 1.0, 0)
			_ring.scale = Vector3.ONE * (1.0 + (0.9 - _t) * 24.0)
			light.light_energy = maxf(1.4, light.light_energy - delta * 8.0)
			if _t <= 0.0:
				_enter("listen", 1.2)
				_play("idle", 0.5)
		"reel":
			if _t <= 0.0:
				_enter("listen", 1.0)
		"burst":
			if _t <= 0.0:
				_enter("listen", 1.0)

	if state in ["idle", "listen", "stalk"]:
		if phase >= 2:
			_shout_cd -= delta
			if _shout_cd <= 0.0 and player.mode == "body":
				_enter("inhale", INHALE[_idx()])
				_play("inhale", 0.2, INHALE[_idx()])
				Sfx.play("choir_inhale", 4.0)
				UI.caption("it draws breath - break its line, or get into the roar of water")
		if state != "inhale" and felt and d < SWEEP_REACH - 0.3 and _sweep_cd <= 0.0:
			_enter("windup", SWEEP_WINDUP[_idx()] * [1.25, 1.0, 0.9][Game.difficulty])
			_play("windup", 0.12, _t)
			Sfx.play_at(level, global_position + Vector3.UP * 2.0, "groan", 10.0, 30.0)
			UI.caption("it coils back to sweep")
			speed = 0.0

	var dir := Vector3.ZERO
	if speed > 0.0:
		_repath -= delta
		if _repath <= 0.0 or _path.is_empty():
			_repath = 0.4
			_path = level.find_path(global_position, goal)
			if _path.size() > 1:
				_path.pop_front()
		while _path.size() > 1 and global_position.distance_to(_path[0]) < 0.6:
			_path.pop_front()
		var step: Vector3 = _path[0] if _path.size() > 1 else goal
		dir = ((step - global_position) * Vector3(1, 0, 1)).normalized()
		_face(dir, delta * 4.0)
	velocity = dir * speed
	move_and_slide()
	position.y = 0.0

func _face(v: Vector3, w: float) -> void:
	if v.length() > 0.05:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-v.x, -v.z), minf(1.0, w))

## True if the wave would reach a point: nothing solid between, and no falling water around it.
func exposed(p: Vector3) -> bool:
	return global_position.distance_to(p) < 24.0 and not level.masked(p) and not Senses.blocked(level, global_position, p, 1.3)

func _shout(player) -> void:
	_enter("shout", 0.9)
	_play("shout", 0.08, 1.0)
	_shout_cd = SHOUT_EVERY[_idx()]
	Sfx.play("choir_shout", 6.0)
	UI.hud.flash = 0.3
	player.shake = 0.8
	UI.caption("every voice at once")
	if player.mode == "body" and exposed(player.global_position):
		Game.death_cause = "choir"
		player.hurt(1, global_position)
		goal = player.global_position * Vector3(1, 0, 1)
		_memory = 8.0
