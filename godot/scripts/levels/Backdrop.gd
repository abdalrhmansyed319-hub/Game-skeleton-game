extends "res://scripts/world/Level.gd"
## Title scene: Morrow standing in the turquoise water under the lamps.

var _cam: Camera3D
var _t := 0.0
var _wheel: Node3D
var _key: Light3D
var _key_energy := 1.8

func _piece(parent: Node3D, mesh: Mesh, p_pos: Vector3, color: Color, rot := Vector3.ZERO, metal := 0.7) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.45
	mesh.surface_set_material(0, m)
	mi.mesh = mesh
	mi.position = p_pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _cyl(radius: float, length: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = length
	return c

## Working machinery and water behind the menu: a creeping sluice wheel, mains and a slow leak.
func _machinery() -> void:
	var rust := Color("6e3b23")
	var iron := Color("273436")
	for y in [2.55, 2.95]:
		_piece(self, _cyl(0.13, 22.0), Vector3(14.9, y, 17.0), iron if y > 2.7 else rust, Vector3(PI / 2, 0, 0))
	for z in [12.0, 16.0, 20.0, 23.5]:
		_piece(self, _cyl(0.19, 0.09), Vector3(14.9, 2.55, z), Color("8a7240"), Vector3(PI / 2, 0, 0))
	_wheel = Node3D.new()
	_wheel.position = Vector3(13.55, 1.55, 19.6)
	_wheel.rotation.y = -0.55
	add_child(_wheel)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.6
	_piece(_wheel, ring, Vector3.ZERO, Color("a23a25"), Vector3(PI / 2, 0, 0), 0.4)
	_piece(_wheel, _cyl(0.11, 0.16), Vector3.ZERO, Color("8a7240"), Vector3(PI / 2, 0, 0))
	for i in 3:
		_piece(_wheel, _cyl(0.032, 1.05), Vector3.ZERO, Color("a23a25"), Vector3(0, 0, i * PI / 3.0), 0.4)
	_piece(self, _cyl(0.07, 1.6), Vector3(13.6, 0.75, 19.55), iron)
	var drop := SphereMesh.new()
	drop.radius = 0.014
	drop.height = 0.07
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color("8fe0d4")
	drop.material = dm
	for spot in [Vector3(13.2, 3.2, 17.5), Vector3(9.4, 3.3, 14.0), Vector3(12.8, 3.2, 21.0)]:
		var p := CPUParticles3D.new()
		p.mesh = drop
		p.amount = 3
		p.lifetime = 0.8
		p.randomness = 1.0
		p.gravity = Vector3(0, -9.8, 0)
		p.initial_velocity_max = 0.0
		p.position = spot
		add_child(p)

func build() -> void:
	# The menu pauses the tree; the pump hall keeps working behind it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	init_grid(11, 16)
	room(3, 1, 5, 14, "~")
	room(2, 4, 1, 2)
	room(8, 8, 1, 3)
	bake()
	for z in [3.0, 10.0, 17.0, 24.0]:
		lamp(Vector3(7.4, 3.3, z), 2.4, null, true)
		lamp(Vector3(14.6, 3.3, z + 3.5), 1.8, null, false)
	var morrow := npc("morrow", Vector3(12.0, 0.0, 22.2), PI - 0.3)
	morrow.set_tool("wrench")
	var key := lamp(Vector3(10.4, 2.9, 24.4), 1.8, Color("ffe2a8"), true, 6.0)
	key.visible = true
	_key = key.get_meta("light")
	_key_energy = _key.light_energy
	_machinery()
	npc("pip", Vector3(11.0, 0.14, 22.8), PI - 0.6)
	sign_at(Vector3(11.0, 3.3, 8.0), "BRINDLEWICK SANITATION", Color("ffc52f"), 60, false)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_cam.position = Vector3(11.0, 1.7, 26.6)
	_cam.current = true

func _process(delta: float) -> void:
	_t += delta
	_wheel.rotation.z += delta * 0.22 * (0.5 + 0.5 * signf(sin(_t * 0.5)))
	# One tired lamp stutters now and then.
	_key.light_energy = _key_energy * (0.72 if fmod(_t, 7.3) > 7.0 and fmod(_t, 0.11) < 0.05 else 1.0)
	_cam.position = Vector3(10.7 + sin(_t * 0.17) * 0.25, 1.75 + sin(_t * 0.23) * 0.06, 26.6)
	_cam.look_at(Vector3(10.75, 1.3, 18.0))
