extends RefCounted
## Short, material contact effects: brass sparks off the wrench and cloth scraps off a creature.
## One-shot particles that free themselves. Purely visual.
const M := preload("res://scripts/world/Mats.gd")

static func sparks(level: Node, at: Vector3, strong := true) -> void:
	_burst(level, at, 26 if strong else 10, Vector3(0.025, 0.025, 0.11),
		M.flat(Color("ffd27a"), 0.3, 0.4, 3.0), 4.5 if strong else 2.6, 0.28, -7.0)

static func scraps(level: Node, at: Vector3) -> void:
	_burst(level, at, 40, Vector3(0.13, 0.012, 0.09),
		M.flat(Color("5a4a36"), 0.9, 0.0, 0.25), 3.0, 0.9, -5.0)

static func _burst(level: Node, at: Vector3, amount: int, size: Vector3, mat: Material, speed: float, life: float, gravity: float) -> void:
	if level == null or not level.is_inside_tree():
		return
	var fx := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	fx.mesh = mesh
	fx.amount = amount
	fx.lifetime = life
	fx.one_shot = true
	fx.explosiveness = 0.95
	fx.direction = Vector3.UP
	fx.spread = 85.0
	fx.initial_velocity_min = speed * 0.4
	fx.initial_velocity_max = speed
	fx.angular_velocity_min = -360.0
	fx.angular_velocity_max = 360.0
	fx.gravity = Vector3(0, gravity, 0)
	level.add_child(fx)
	fx.global_position = at
	fx.emitting = true
	fx.finished.connect(fx.queue_free)
