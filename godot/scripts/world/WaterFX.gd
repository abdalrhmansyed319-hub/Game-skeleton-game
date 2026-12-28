extends Node3D
## Disturbances: ripple rings in the water shader, splash droplets and drips from the roof.

const M := preload("res://scripts/world/Mats.gd")
const MAX := 24

var level
var _ripples: Array = []        # [x, z, age, strength]
var _last := {}                 # body -> last ripple position
var _idle := 0.0
var _drip := 0.6
var _splash: CPUParticles3D
var _was_wet := false
var _data := PackedVector4Array()

func _ready() -> void:
	_data.resize(MAX)
	_splash = CPUParticles3D.new()
	_splash.emitting = false
	_splash.one_shot = true
	_splash.amount = 36
	_splash.lifetime = 0.55
	_splash.explosiveness = 0.95
	_splash.direction = Vector3.UP
	_splash.spread = 55.0
	_splash.initial_velocity_min = 1.0
	_splash.initial_velocity_max = 2.8
	_splash.gravity = Vector3(0, -9.0, 0)
	_splash.scale_amount_min = 0.4
	var q := SphereMesh.new()
	q.radius = 0.022
	q.height = 0.044
	q.radial_segments = 4
	q.rings = 2
	q.material = M.flat(Color(0.6, 0.9, 0.9, 0.75), 0.1, 0.0, 0.3)
	_splash.mesh = q
	add_child(_splash)

func ripple(p: Vector3, strength := 1.0) -> void:
	_ripples.append([p.x, p.z, 0.0, strength])
	if _ripples.size() > MAX:
		_ripples.pop_front()

func splash(p: Vector3, amount := 1.0) -> void:
	_splash.global_position = p
	_splash.initial_velocity_max = 2.0 + amount
	_splash.restart()
	ripple(p, 1.0 * amount)

func _process(delta: float) -> void:
	var player = level.player
	if player == null:
		return
	var bodies: Array = [player]
	bodies.append_array(level.enemies)
	if player.mode == "hand" and is_instance_valid(player.hand):
		bodies.append(player.hand)
	for b in bodies:
		if not is_instance_valid(b) or not b.is_inside_tree():
			continue
		var p: Vector3 = b.global_position
		var surface: float = level.water_surface(p)
		var wet: bool = surface > -50.0 and p.y < surface + 0.35
		if b == player:
			if wet and not _was_wet:
				splash(Vector3(p.x, surface, p.z), 1.4)
				Sfx.play("splash", -8.0, randf_range(0.9, 1.1))
			_was_wet = wet
		if not wet:
			continue
		var prev: Vector3 = _last.get(b, p)
		if not _last.has(b) or prev.distance_to(p) > 0.55:
			_last[b] = p
			ripple(Vector3(p.x, surface, p.z), 0.85)
			if b == player and player.running:
				splash(Vector3(p.x, surface, p.z), 0.8)
	_idle += delta
	if _was_wet and _idle > 0.9:
		_idle = 0.0
		ripple(player.global_position, 0.3)
	# Drips from the roof dimple the surface near Morrow.
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(0.15, 0.6)
		var at: Vector3 = player.global_position + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
		if level.water_surface(at) > -50.0:
			ripple(at, 0.28)
	var i := 0
	while i < _ripples.size():
		_ripples[i][2] += delta
		if _ripples[i][2] > 2.2:
			_ripples.remove_at(i)
		else:
			i += 1
	for k in MAX:
		if k < _ripples.size():
			var r: Array = _ripples[k]
			_data[k] = Vector4(r[0], r[1], r[2], r[3])
		else:
			_data[k] = Vector4.ZERO
	M.set_water_ripples(_data)
