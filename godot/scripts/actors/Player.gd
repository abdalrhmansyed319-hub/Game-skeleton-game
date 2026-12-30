extends CharacterBody3D
## Morrow: third-person movement, over-shoulder camera, tools and interaction.

const M := preload("res://scripts/world/Mats.gd")
const Rig := preload("res://scripts/actors/Rig.gd")
const Hand := preload("res://scripts/actors/Hand.gd")

const WALK := 2.7
const RUN := 4.9
const CROUCH := 1.5

var level
var rig: Node3D
var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var lamp: SpotLight3D
var yaw := 0.0
var pitch := -0.2
var shoulder := 1.0
var lamp_on := false
var mode := "body"            # body, hand, busy
var hand
var crouching := false
var running := false
var aiming := false
var last_safe := Vector3.ZERO
var shake := 0.0
var target                    # current Interactable
var hose_anchor := Vector3.INF
var hose_mesh: MeshInstance3D
var _iframes := 0.0
var _fill: OmniLight3D
var _use_cd := 0.0
var _swing := 0.0
var _step := 0.0
var _hold := 0.0
var _holding := false
var _spray_t := 0.0
var _shown_tool := ""
# --- combat
const SWING_TIME := 0.55
const SWING_HIT := 0.25        # seconds from button to contact: the anticipation
const PARRY_WINDOW := 0.3
const DODGE_TIME := 0.34
const FOV := 68.0
const RUN_FOV := 4.0
const DODGE_IFRAMES := 0.12      # early dodge frames; covers the 0.10 s strike contact delay
const BUFFER_TIME := 0.20        # a press this early still counts when recovery ends
var guarding := false
var _guard_age := 0.0
var _guard_broken := 0.0
var _guard_hits := 0
var _hit_in := -1.0
var _dodge_t := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3.ZERO
var _stagger := 0.0
var _quiet := 0.0          # Space also advances dialogue; never dodge off the last line
var _buffer_use := 0.0
var _buffer_dodge := 0.0
var _buffer_dir := Vector3.ZERO
var _kick := 0.0           # degrees of camera punch left after a blow connects
var _freeze := 0.0         # seconds his swing holds at the point of contact

func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.86
	add_child(shape)
	rig = Rig.make("morrow")
	add_child(rig)
	update_hat()
	lamp = SpotLight3D.new()
	lamp.light_color = Color("fff0c0")
	lamp.light_energy = 5.0
	lamp.spot_range = 17.0
	lamp.spot_angle = 27.0
	lamp.shadow_enabled = true
	lamp.visible = false
	add_child(lamp)
	# Soft camera-side fill so Morrow always reads against dark brickwork.
	var fill := OmniLight3D.new()
	fill.light_color = Color("cfe4ff")
	fill.light_energy = 0.32
	fill.omni_range = 3.2
	fill.position = Vector3(0, 2.0, 0)
	add_child(fill)
	_fill = fill
	pivot = Node3D.new()
	pivot.top_level = true
	add_child(pivot)
	spring = SpringArm3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.16
	spring.shape = sph
	spring.collision_mask = 1
	spring.spring_length = 2.8
	pivot.add_child(spring)
	cam = Camera3D.new()
	cam.fov = _fit_fov(FOV)
	spring.add_child(cam)
	cam.current = true
	hose_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.04
	cm.height = 1.0
	hose_mesh.mesh = cm
	hose_mesh.material_override = M.flat(Color("2d6fb5"), 0.4, 0.3)
	hose_mesh.top_level = true
	hose_mesh.visible = false
	add_child(hose_mesh)
	last_safe = global_position

func update_hat() -> void:
	rig.parts["hat"].visible = Game.has("has_hat")

func facing() -> Vector3:
	return -rig.global_transform.basis.z

func aim_dir() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func hide_in(p: Vector3, face_yaw: float) -> void:
	if mode != "body":
		return
	for e in level.enemies:
		if e.hunting() and e.awareness >= 1.0 and e.global_position.distance_to(global_position) < 3.0:
			UI.toast("It's watching. Break its line of sight first.")
			return
	mode = "hidden"
	var vel := velocity
	for e in level.enemies:
		if e.has_method("saw_hide"):
			e.saw_hide(p, vel)
	teleport(p, face_yaw)
	yaw = face_yaw
	rig.visible = false
	lamp.visible = false
	lamp_on = false
	Sfx.play("clank", -10.0)
	UI.prompt("[%s] Leave the locker" % Settings.key_label("interact"))

func leave_hiding() -> void:
	mode = "body"
	rig.visible = true
	Sfx.play("clank", -10.0)
	UI.prompt("")

func teleport(p: Vector3, face_yaw = null) -> void:
	global_position = p + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	_clear_buffers()
	last_safe = global_position
	if face_yaw != null:
		yaw = face_yaw
		rig.rotation.y = face_yaw

func connect_hose(anchor: Vector3) -> void:
	hose_anchor = anchor
	Game.select_tool("hose")
	Sfx.play("clank")
	UI.toast("Hose connected. Aim and use to spray. Reach: 12 metres.")

func disconnect_hose(msg := "") -> void:
	hose_anchor = Vector3.INF
	hose_mesh.visible = false
	if msg != "":
		UI.toast(msg)

## A creature's blow arrives. Returns "hit", "blocked", "parried", "dodged" or "immune".
func receive_attack(amount: int, from: Vector3, unblockable := false) -> String:
	if _dodge_t > DODGE_TIME - DODGE_IFRAMES:
		UI.caption("it cuts the air where Morrow was")
		Sfx.play("whoosh", -10.0, 1.15)
		shake = maxf(shake, 0.08)
		return "dodged"
	var to := (from - global_position) * Vector3(1, 0, 1)
	if guarding and not unblockable and facing().dot(to.normalized()) > 0.3:
		if _guard_age <= PARRY_WINDOW:
			rig.play("parry", 0.45)
			Sfx.play("parry", 0.0)
			Game.make_noise(global_position, 8.0)
			shake = 0.25
			_guard_hits = 0
			UI.caption("parried")
			UI.hud.hit_marker = 0.35
			return "parried"
		_guard_hits += 1
		if _guard_hits < 2:
			rig.play("block", 0.4)
			Sfx.play("clank", 2.0, 0.8)
			Game.make_noise(global_position, 8.0)
			shake = 0.3
			velocity = -to.normalized() * 4.5
			UI.caption("blocked - his arms are ringing")
			return "blocked"
		# The second heavy blow on a held guard knocks the wrench aside.
		_guard_broken = 2.2
		guarding = false
		UI.toast("Guard broken.")
	if _iframes > 0 or Game.health <= 0:
		return "immune"
	hurt(amount, from)
	return "hit"

func dodge(dir: Vector3) -> bool:
	if _dodge_cd > 0 or mode != "body" or _stagger > 0:
		return false
	_dodge_dir = dir.normalized() if dir.length() > 0.1 else -facing()
	_dodge_t = DODGE_TIME
	_dodge_cd = 1.1
	_hit_in = -1.0
	rig.play("dodge", DODGE_TIME + 0.12)
	Sfx.play("scuff", -4.0)
	Sfx.play("bones", -18.0, 1.2)
	Game.make_noise(global_position, 4.0 if crouching else 7.0)
	return true

## The wrench met something: hold the pose for a few frames and punch the camera in.
func impact(strong: bool) -> void:
	shake = maxf(shake, 0.22 if strong else 0.14)
	_freeze = 0.08 if strong else 0.04
	rig.set_process(false)
	if not Settings.get_v("reduce_motion"):
		_kick = 3.5 if strong else 1.5

## A strike slipped at the last moment: the wrench is ready straight away.
func ready_counter() -> void:
	_use_cd = 0.0
	_dodge_cd = minf(_dodge_cd, 0.45)

func swing_wrench() -> void:
	_use_cd = 0.75
	_swing = 1.0
	_hit_in = SWING_HIT
	rig.play("swing", SWING_TIME)
	Sfx.play("whoosh", -6.0, randf_range(0.92, 1.08))

## Short input buffering: a dodge/use pressed just before recovery ends is not dropped.
func _buffer_action(kind: String, dir := Vector3.ZERO) -> void:
	if kind == "use":
		_buffer_use = BUFFER_TIME
	elif kind == "dodge":
		_buffer_dodge = BUFFER_TIME
		_buffer_dir = dir

func _take_buffer(kind: String) -> bool:
	if kind == "use" and _buffer_use > 0.0:
		_buffer_use = 0.0
		return true
	if kind == "dodge" and _buffer_dodge > 0.0:
		_buffer_dodge = 0.0
		return true
	return false

func _clear_buffers() -> void:
	_buffer_use = 0.0
	_buffer_dodge = 0.0
	_buffer_dir = Vector3.ZERO

func _update_combat(delta: float) -> void:
	_dodge_cd -= delta
	_stagger -= delta
	_guard_broken -= delta
	_buffer_use = maxf(0.0, _buffer_use - delta)
	_buffer_dodge = maxf(0.0, _buffer_dodge - delta)
	var was := guarding
	guarding = mode == "body" and aiming and Game.current_tool == "wrench" and _guard_broken <= 0 and _dodge_t <= 0 and _hit_in < 0
	_guard_age = _guard_age + delta if guarding and was else 0.0
	if guarding and not was:
		_guard_hits = 0
	rig.stance = "guard" if guarding else ""
	if _hit_in >= 0:
		_hit_in -= delta
		if _hit_in < 0 and mode == "body":
			# Contact: only now does the blow land, along the way Morrow is facing.
			Game.make_noise(global_position, 5.0)
			if level.swing(global_position, facing()):
				_use_cd = 1.6
				shake = 0.18

func hurt(amount: int, from: Vector3) -> void:
	if _iframes > 0 or Game.health <= 0:
		return
	_iframes = 1.8
	_stagger = 0.4
	_hit_in = -1.0
	_clear_buffers()
	guarding = false
	rig.stance = ""
	rig.play("hurt", 0.6)
	_holding = false      # a blow interrupts whatever he was turning
	_hold = 0.0
	shake = 0.6
	UI.hud.flash = 1.0
	Sfx.play("hit")
	Sfx.play("bones")
	UI.caption("bones rattle apart")
	var push := global_position - from
	push.y = 0
	if push.length() > 0.05:
		velocity = push.normalized() * 6.0
	Game.damage(amount)

func toggle_lamp() -> void:
	if not Game.has("has_hat"):
		UI.toast("The lamp is on the hard hat. The hard hat is in the locker.")
		return
	lamp_on = not lamp_on
	lamp.visible = lamp_on
	Sfx.play("ui", -8.0)

func enter_hand(spawn: Vector3, look: float) -> void:
	if mode != "body":
		return
	mode = "hand"
	_clear_buffers()
	velocity = Vector3.ZERO
	UI.prompt("")
	hand = Hand.new()
	hand.level = level
	hand.owner_player = self
	hand.yaw = look
	level.add_child(hand)
	hand.global_position = spawn + Vector3(0, 0.05, 0)
	hand.cam.current = true
	rig.parts["hand_l"].visible = false
	UI.hud.hand_mode = true
	Sfx.play("bones")

func exit_hand() -> void:
	if mode != "hand":
		return
	mode = "body"
	if is_instance_valid(hand):
		hand.queue_free()
	hand = null
	cam.current = true
	rig.parts["hand_l"].visible = true
	UI.hud.hand_mode = false
	UI.prompt("")
	Sfx.play("bones")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0028 * float(Settings.get_v("mouse_sens"))
		var inv := -1.0 if Settings.get_v("invert_y") else 1.0
		if mode == "hand" and is_instance_valid(hand):
			hand.yaw -= event.relative.x * s
		else:
			yaw -= event.relative.x * s
			pitch = clampf(pitch - event.relative.y * s * inv, -1.1, 0.6)

func _held(action: String, current: bool) -> bool:
	if Settings.get_v("toggle_hold"):
		return not current if Input.is_action_just_pressed(action) else current
	return Input.is_action_pressed(action)

## Vertical FOV tuned at 16:9. On narrower screens (4:3, 16:10, portrait, a small
## window) the same vertical FOV would crop the sides, so widen it to keep the
## horizontal view the game was designed around. Ultrawide keeps the authored FOV.
func _fit_fov(base: float) -> float:
	var view := get_viewport().get_visible_rect().size
	if view.y <= 0.0:
		return base
	var aspect := view.x / view.y
	var ref := 16.0 / 9.0
	if aspect >= ref:
		return base
	var tan_h := tan(deg_to_rad(base * 0.5)) * ref
	return clampf(rad_to_deg(atan(tan_h / aspect)) * 2.0, base, 110.0)

func _process(delta: float) -> void:
	var pad: float = 2.6 * float(Settings.get_v("pad_sens")) * delta
	var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(rx) > 0.15:
		if mode == "hand" and is_instance_valid(hand):
			hand.yaw -= rx * pad
		else:
			yaw -= rx * pad
	if absf(ry) > 0.15:
		pitch = clampf(pitch - ry * pad * (-1.0 if Settings.get_v("invert_y") else 1.0), -1.1, 0.6)

	pivot.global_position = global_position + Vector3(0, 1.65 - (0.35 if crouching else 0.0), 0)
	pivot.rotation = Vector3(pitch, yaw, 0)
	# Keep the shoulder offset out of walls.
	var side := pivot.global_transform.basis.x * shoulder
	var offset := 0.58
	var q := PhysicsRayQueryParameters3D.create(pivot.global_position, pivot.global_position + side * 0.8, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		offset = maxf(0.0, pivot.global_position.distance_to(hit["position"]) - 0.25)
	spring.position.x = lerpf(spring.position.x, offset * shoulder, minf(1.0, delta * 10.0))
	spring.spring_length = lerpf(spring.spring_length, 1.6 if aiming else 2.8, minf(1.0, delta * 8.0))
	shake = maxf(0.0, shake - delta)
	_kick = move_toward(_kick, 0.0, delta * 18.0)
	var fov := _fit_fov(FOV - _kick)
	if running and velocity.length() > 3.5 and not Settings.get_v("reduce_motion"):
		fov += RUN_FOV
	cam.fov = lerpf(cam.fov, fov, minf(1.0, delta * 14.0))
	if _freeze > 0.0:
		_freeze -= delta
		if _freeze <= 0.0:
			rig.set_process(true)
	var k: float = shake * 0.08 * float(Settings.get_v("camera_shake"))
	cam.h_offset = randf_range(-k, k)
	cam.v_offset = randf_range(-k, k)
	lamp.global_position = global_position + Vector3(0, 1.82 - (0.45 if crouching else 0.0), 0) + facing() * 0.25
	_fill.global_position = global_position + Vector3(0, 1.9, 0) + Basis(Vector3.UP, yaw) * Vector3(0.5, 0, 1.0)
	lamp.global_rotation = Vector3(clampf(pitch * 0.7 - 0.05, -0.6, 0.3), rig.rotation.y, 0)

func _physics_process(delta: float) -> void:
	_iframes -= delta
	if mode == "hidden" and Input.is_action_just_pressed("interact"):
		leave_hiding()
		return
	lamp.spot_range = 26.0 if "lens" in Game.upgrades else 17.0
	lamp.spot_angle = 33.0 if "lens" in Game.upgrades else 27.0
	_use_cd -= delta
	_swing = maxf(0.0, _swing - delta * 3.0)
	if _shown_tool != Game.current_tool:
		_shown_tool = Game.current_tool
		rig.set_tool(_shown_tool)

	var raw_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mode == "busy":
		# A vault owns the body for half a second; presses made during it are buffered,
		# not dropped, and are spent as soon as Morrow is back in body mode.
		var raw_dir := Basis(Vector3.UP, yaw) * Vector3(raw_input.x, 0, raw_input.y)
		if Input.is_action_just_pressed("dodge"):
			_buffer_action("dodge", raw_dir)
		if Input.is_action_just_pressed("use"):
			_buffer_action("use")
	var input := raw_input
	if mode != "body":
		input = Vector2.ZERO
		aiming = false
		running = false
	else:
		crouching = _held("crouch", crouching)
		running = _held("run", running) and not crouching
		aiming = _held("aim", aiming)

	var dir := Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)
	var speed := CROUCH if crouching else (RUN if running else WALK)
	if aiming:
		speed = minf(speed, CROUCH + 0.4)
	var terrain: String = level.terrain_at(global_position)
	if terrain in ["~", "e"] or (not level.sunk_floor and level.water_surface(global_position) - global_position.y > 0.35):
		speed *= 0.8
	if guarding:
		speed = minf(speed, CROUCH)
	if _stagger > 0:
		speed *= 0.35
	var want := dir * speed
	var flow: Vector3 = level.FLOWS.get(terrain, Vector3.ZERO)
	if flow != Vector3.ZERO:
		# Deep water carries Morrow; he can only drift sideways.
		want = flow * 3.4 + (dir - flow * dir.dot(flow)) * 0.7
	_quiet = 0.25 if UI.dialogue_active() else _quiet - delta
	if mode == "body" and _quiet <= 0 and flow == Vector3.ZERO:
		if Input.is_action_just_pressed("dodge"):
			_buffer_action("dodge", dir)
		if _buffer_dodge > 0.0:
			var dodge_dir := dir if dir.length() > 0.1 else _buffer_dir
			if dodge(dodge_dir):
				_take_buffer("dodge")
	if _dodge_t > 0:
		_dodge_t -= delta
		velocity.x = _dodge_dir.x * 7.2
		velocity.z = _dodge_dir.z * 7.2
	else:
		velocity.x = move_toward(velocity.x, want.x, 22.0 * delta)
		velocity.z = move_toward(velocity.z, want.z, 22.0 * delta)
	velocity.y = velocity.y - 18.0 * delta if not is_on_floor() else -0.5
	move_and_slide()
	if global_position.y < -1.5:
		teleport(last_safe)
	elif is_on_floor() and flow == Vector3.ZERO and terrain != "e":
		last_safe = global_position

	if mode == "body" and _dodge_t <= 0 and _stagger <= 0 and not guarding:
		_check_obstacles(dir)

	var hs := Vector2(velocity.x, velocity.z).length()
	rig.speed = hs if hs > 0.15 and flow == Vector3.ZERO else 0.0
	rig.crouch = lerpf(rig.crouch, 1.0 if crouching or mode == "hand" else 0.0, minf(1.0, delta * 10.0))
	# Wading: Morrow sinks into the channel; fast water comes up to the waist.
	var wade := 0.0
	if level.sunk_floor and level.water_surface(global_position) > -50.0 and global_position.y < level.water_surface(global_position) + 0.3:
		wade = 0.82 if flow != Vector3.ZERO else 0.46
	rig.position.y = lerpf(rig.position.y, -wade, minf(1.0, delta * 9.0))
	var face_yaw := rig.rotation.y
	if aiming or _swing > 0:
		face_yaw = yaw
	elif dir.length() > 0.1:
		face_yaw = atan2(-dir.x, -dir.z)
	rig.rotation.y = lerp_angle(rig.rotation.y, face_yaw, minf(1.0, delta * 12.0))
	rig.stance = "guard" if guarding else ""
	if aiming and not guarding and rig.playing_clip() == "":
		rig.parts["arm_r"].rotation.x = 1.3
	_update_combat(delta)

	# Footsteps and movement noise.
	_step += hs * delta
	if _step > (1.5 if running else 1.05) and hs > 0.3 and flow == Vector3.ZERO:
		_step = 0.0
		var surface := "step_water" if terrain in level.WATER_CHARS or wade > 0.0 else ("step_metal" if terrain == "," else "step_tile")
		Sfx.play(surface, -18.0 if crouching else (-6.0 if running else -12.0), randf_range(0.9, 1.1))
		if running:
			Sfx.play("bones", -14.0)
		Game.make_noise(global_position, (1.0 if crouching else (11.0 if running else 2.5)) * (0.6 if "soles" in Game.upgrades else 1.0))

	_update_hose(delta)
	UI.hud.crosshair = aiming
	if mode == "body":
		_update_actions(delta)
		_update_interaction(delta)

func _update_actions(delta: float) -> void:
	if Input.is_action_just_pressed("lamp"):
		toggle_lamp()
	if Input.is_action_just_pressed("shoulder"):
		shoulder = -shoulder
	if Input.is_action_just_pressed("heal"):
		if Game.heal_with_tape():
			Sfx.play("pickup")
			UI.toast("Repair tape applied.")
		else:
			UI.toast("No tape." if Game.tape <= 0 else "Nothing needs taping.")
	for i in 5:
		if Input.is_action_just_pressed("tool_%d" % (i + 1)):
			Game.select_tool(Game.TOOL_ORDER[i])
	if Input.is_action_just_pressed("tool_next"):
		Game.next_tool()
	if Input.is_action_just_pressed("hand"):
		if not Game.has("has_hand"):
			UI.toast("Morrow would rather keep both hands attached, for now.")
		else:
			var port = null
			for i in level.interacts:
				if i.id.begins_with("port_") and i.enabled() and global_position.distance_to(i.global_position) < 2.2:
					port = i
			if port:
				port.cb.call()
			else:
				UI.toast("The hand needs a marked opening.")
		return

	if Game.current_tool == "hose":
		if Input.is_action_pressed("use"):
			if hose_anchor == Vector3.INF:
				if Input.is_action_just_pressed("use"):
					UI.toast("Connect the hose to a blue service outlet first.")
			else:
				level.spray(global_position, aim_dir(), delta)
				rig.rotation.y = yaw
				_spray_t -= delta
				_spray_fx()
				if _spray_t <= 0:
					_spray_t = 0.25
					Sfx.play("spray", -6.0)
					Game.make_noise(global_position, 18.0)
		return
	if Input.is_action_just_pressed("use"):
		_buffer_action("use")
	if _buffer_use > 0.0 and _use_cd <= 0 and _take_buffer("use"):
		match Game.current_tool:
			"wrench":
				rig.rotation.y = yaw
				swing_wrench()
			"sealant":
				_use_cd = 0.8
				if Game.charges <= 0:
					UI.toast("Sealant empty. Refill at a maintenance station.")
				else:
					Game.charges -= 1
					Game.inventory_changed.emit()
					Sfx.play("spray")
					if not level.fire_sealant(global_position, aim_dir()):
						UI.toast("The sealant only holds on a marked crack or joint.")
			"can":
				if Game.cans > 0:
					_use_cd = 0.8
					_swing = 1.0
					Game.cans -= 1
					if Game.cans == 0:
						Game.current_tool = "wrench"
					Game.inventory_changed.emit()
					level.throw_can(global_position, aim_dir())

func _spray_fx() -> void:
	var drop := M.ball(level, 0.07, M.flat(Color(0.5, 0.85, 1.0, 0.6), 0.1, 0.0, 0.6))
	var from := global_position + Vector3(0, 1.1, 0) + aim_dir() * 0.6
	drop.global_position = from
	var tw := drop.create_tween()
	tw.tween_property(drop, "global_position", from + aim_dir() * 5.0 + Vector3(randf_range(-0.4, 0.4), randf_range(-0.8, 0.2), randf_range(-0.4, 0.4)), 0.35)
	tw.tween_callback(drop.queue_free)

func _update_hose(_delta: float) -> void:
	UI.hud.hose_attached = hose_anchor != Vector3.INF
	if hose_anchor == Vector3.INF:
		hose_mesh.visible = false
		return
	var end := global_position + Vector3(0, 0.9, 0)
	var d := hose_anchor.distance_to(end)
	if d > 12.0:
		disconnect_hose("The hose pops off its coupling (12 m limit).")
		return
	if Game.current_tool != "hose":
		disconnect_hose("The hose can't be carried while you use another tool.")
		return
	if d < 0.2:
		return
	var mid := (hose_anchor + end) / 2.0
	var up := (end - hose_anchor).normalized()
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	hose_mesh.visible = true
	hose_mesh.global_transform = Transform3D(Basis(x, up * d, x.cross(up)), mid)

func _check_obstacles(dir: Vector3) -> void:
	if dir.length() < 0.3:
		return
	for o in level.obstacles:
		var to: Vector3 = o["pos"] - global_position
		to.y = 0
		var axis: Vector3 = o["axis"]
		var across := Vector3(axis.z, 0, axis.x)
		var d := to.dot(across)
		if absf(to.dot(axis)) < 1.0 and absf(d) < 0.75 and dir.dot(across * signf(d)) > 0.5:
			mode = "busy"
			velocity = Vector3.ZERO
			var dest := global_position + across * signf(d) * (absf(d) + 0.75)
			var tw := create_tween()
			tw.tween_property(self, "global_position", global_position.lerp(dest, 0.5) + Vector3(0, 0.6, 0), 0.25)
			tw.tween_property(self, "global_position", dest, 0.25)
			tw.tween_callback(func(): mode = "body")
			Sfx.play("bones")
			return

func _update_interaction(delta: float) -> void:
	var best = null
	var best_score := INF
	var target_score := INF
	var look := aim_dir()
	for i in level.interacts:
		if not i.body_ok or not i.enabled():
			continue
		var to: Vector3 = i.global_position - global_position
		if absf(to.y) > 2.2:
			continue
		to.y = 0
		var d := to.length()
		if d > i.radius:
			continue
		var dot := look.dot(to.normalized()) if d > 0.1 else 1.0
		if dot < -0.35 and d > 0.9:
			continue
		var score := d - dot * 0.9
		if i.id == "pip":
			score += 5.0    # the rat follows Morrow; it must never steal another prompt
		if i == target:
			target_score = score
		if score < best_score:
			best = i
			best_score = score
	# Hysteresis: keep the prompt Morrow is already using unless another candidate is
	# clearly better. This stops overlapping prompts (and held actions) flickering.
	if best != null and target != null and target_score <= best_score + 0.35:
		best = target
		best_score = target_score
	if best != target:
		target = best
		_hold = 0.0
		_holding = false
	if target == null:
		UI.prompt("")
		return
	var key := Settings.key_label("interact")
	var label: String = target.text()
	if target.hold > 0.0:
		var need: float = target.hold * (0.5 if "grip" in Game.upgrades else 1.0)
		if Input.is_action_just_pressed("interact"):
			_holding = true
		if not Settings.get_v("toggle_hold") and not Input.is_action_pressed("interact"):
			_holding = false
		_hold = _hold + delta if _holding else 0.0
		var bar := "  " + "|".repeat(int(_hold / need * 16.0)) if _holding else ""
		UI.prompt("Hold [%s]  %s%s" % [key, label, bar])
		if _hold >= need:
			_hold = 0.0
			_holding = false
			rig.gesture("reach", 0.8)
			target.cb.call()
	else:
		UI.prompt("[%s]  %s" % [key, label])
		if Input.is_action_just_pressed("interact"):
			rig.gesture("reach", 0.7)
			target.cb.call()
