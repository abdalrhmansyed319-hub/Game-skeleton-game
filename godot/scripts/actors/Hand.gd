extends CharacterBody3D
## Morrow's detached hand: a low, fragile second character for ducts and switches.

const Rig := preload("res://scripts/actors/Rig.gd")

var level
var owner_player
var cam: Camera3D
var pivot: Node3D
var rig: Node3D
var yaw := 0.0
var caught_time := 0.0
var _scuttle := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.15
	shape.shape = s
	shape.position.y = 0.16
	add_child(shape)
	rig = Rig.make("hand")
	add_child(rig)
	pivot = Node3D.new()
	pivot.top_level = true
	add_child(pivot)
	var spring := SpringArm3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.08
	spring.shape = sph
	spring.collision_mask = 1
	spring.spring_length = 1.15
	spring.position.y = 0.1
	pivot.add_child(spring)
	cam = Camera3D.new()
	cam.fov = _fit_fov(80.0)
	cam.near = 0.03
	spring.add_child(cam)
	var l := OmniLight3D.new()
	l.light_color = Color("ffe9b0")
	l.light_energy = 0.7
	l.omni_range = 3.5
	l.position.y = 0.5
	add_child(l)

## Same narrow-screen widening as the player camera (see Player._fit_fov).
func _fit_fov(base: float) -> float:
	var view := get_viewport().get_visible_rect().size
	if view.y <= 0.0:
		return base
	var aspect := view.x / view.y
	var ref := 16.0 / 9.0
	if aspect >= ref:
		return base
	var tan_h := tan(deg_to_rad(base * 0.5)) * ref
	return clampf(rad_to_deg(atan(tan_h / aspect)) * 2.0, base, 115.0)

func _caught() -> void:
	if caught_time > 0:
		return
	caught_time = 10.0
	Sfx.play("hit")
	UI.caption("something has the hand")

func catch_hand() -> void:
	_caught()

func _process(_delta: float) -> void:
	cam.fov = _fit_fov(80.0)
	pivot.global_position = global_position + Vector3(0, 0.4, 0)
	pivot.rotation = Vector3(-0.22, yaw, 0)

func _physics_process(delta: float) -> void:
	if caught_time > 0:
		caught_time -= delta
		UI.prompt(Loc.translate("Hand caught! It will wriggle free in %d...") % ceili(caught_time))
		rig.speed = 3.0
		if caught_time <= 0:
			owner_player.exit_hand()
			owner_player.hurt(1, owner_player.global_position)
		return
	if Input.is_action_just_pressed("hand"):
		owner_player.exit_hand()
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)
	var next: String = level.terrain_at(global_position + dir * 0.35)
	if next in level.WATER_CHARS or next == "_":
		dir = Vector3.ZERO
		UI.toast("The hand refuses to go in the water.", 1.5)
	velocity.x = dir.x * 2.1
	velocity.z = dir.z * 2.1
	velocity.y = velocity.y - 12.0 * delta if not is_on_floor() else -0.2
	move_and_slide()
	rig.speed = Vector2(velocity.x, velocity.z).length()
	if dir.length() > 0.1:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 14.0))
		_scuttle -= delta
		if _scuttle <= 0:
			_scuttle = 0.35
			Sfx.play("bones", -16.0, 1.5)

	var best = null
	var best_d := 1.3
	for i in level.interacts:
		if not i.hand_ok or not i.enabled():
			continue
		var d := Vector2(i.global_position.x - global_position.x, i.global_position.z - global_position.z).length()
		if d < best_d:
			best = i
			best_d = d
	if best:
		UI.prompt("[%s]  %s" % [Settings.key_label("interact"), best.text()])
		if Input.is_action_just_pressed("interact"):
			best.cb.call()
	else:
		UI.prompt("")
