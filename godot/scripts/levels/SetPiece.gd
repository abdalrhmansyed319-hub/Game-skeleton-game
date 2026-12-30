extends "res://scripts/world/Level.gd"
## Base for bespoke locations built from free 3D geometry instead of the cell grid: real height,
## ramps, moving platforms and a water surface whose level changes while you play.

const Scenes := preload("res://scripts/levels/Scenes.gd")

var water_y := -100.0
var water_size := Vector2.ZERO
var water_at := Vector2.ZERO
var next_chapter := "ch2"
var _water_mesh: MeshInstance3D
var _under: ColorRect
var start_height := 0.0
var floaters: Array = []     # [node, home_y_offset, phase]
var _time := 0.0

func setup(nx: int, nz: int) -> void:
	sunk_floor = false
	init_grid(nx, nz, ".")
	astar.region = Rect2i(0, 0, width, height)
	astar.cell_size = Vector2(1, 1)
	astar.update()
	world_body = StaticBody3D.new()
	world_body.collision_layer = 1
	world_body.collision_mask = 0
	add_child(world_body)
	barrier_body = StaticBody3D.new()
	barrier_body.collision_layer = 2
	barrier_body.collision_mask = 0
	add_child(barrier_body)
	_make_environment()
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_under = ColorRect.new()
	_under.color = Color(0.0, 0.22, 0.24, 0.55)
	_under.set_anchors_preset(Control.PRESET_FULL_RECT)
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.visible = false
	layer.add_child(_under)

## The grid path-finder knows nothing of height, so set pieces show no floor trail.
func _update_nav(_p: Vector3) -> void:
	pass

func pos(p_name: String, y := 0.0) -> Vector3:
	return super(p_name, y + (start_height if p_name == "start" else 0.0))

# ------------------------------------------------------------ geometry
func stone(a: String, b: String, surf_name := "block", wet := false) -> ShaderMaterial:
	var params := {"grime": 0.75, "moss": 0.3}
	if wet:
		params["wetness"] = 0.7
	return M.surface(surf_name, Color(a), Color(b), 0.4, params)

func slab(center: Vector3, size: Vector3, mat: Material, collide := true, p_basis := Basis()) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(p_basis, center)
	add_child(mi)
	if collide:
		var s := _collider(world_body, Vector3.ZERO, size)
		s.transform = mi.transform
	return mi

## A deck whose top surface runs from a to b.
func ramp(a: Vector3, b: Vector3, w: float, mat: Material, thick := 0.3) -> MeshInstance3D:
	var f := (b - a).normalized()
	var r := Vector3.UP.cross(f).normalized()
	var u := f.cross(r)
	return slab((a + b) / 2.0 - u * thick / 2.0, Vector3(w, thick, a.distance_to(b)), mat, true, Basis(r, u, f))

## Posts and a handrail; the invisible barrier stops falls without blocking the camera.
func rail(a: Vector3, b: Vector3) -> void:
	var iron := M.flat(Color("3a3f43"), 0.4, 0.85)
	var brass := M.flat(Color("b88a3a"), 0.3, 0.9)
	var f := (b - a).normalized()
	var r := Vector3.UP.cross(f).normalized()
	var rail_basis := Basis(r, f.cross(r), f)
	var length := a.distance_to(b)
	slab((a + b) / 2.0 + Vector3(0, 1.0, 0), Vector3(0.07, 0.07, length), brass, false, rail_basis)
	slab((a + b) / 2.0 + Vector3(0, 0.55, 0), Vector3(0.035, 0.035, length), iron, false, rail_basis)
	var n := maxi(1, int(length / 1.5))
	for i in n + 1:
		M.cyl(self, 0.035, 1.0, iron, a.lerp(b, float(i) / n) + Vector3(0, 0.5, 0))
	var s := _collider(barrier_body, Vector3.ZERO, Vector3(0.1, 1.3, length))
	s.transform = Transform3D(rail_basis, (a + b) / 2.0 + Vector3(0, 0.65, 0))

func pillar(p: Vector3, radius: float, h: float, mat: Material, collide := true) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = h
	c.radial_segments = 20
	M.add(self, c, mat, p + Vector3(0, h / 2.0, 0))
	for y in [0.3, h - 0.3]:
		M.cyl(self, radius * 1.28, 0.6, mat, p + Vector3(0, y, 0))
	if collide:
		_collider(world_body, p + Vector3(0, h / 2.0, 0), Vector3(radius * 1.8, h, radius * 1.8))

## A large pipe run between two points, with flanges.
func pipe(a: Vector3, b: Vector3, radius := 0.3, color := Color("7a5a2a")) -> void:
	var f := (b - a).normalized()
	var mid := (a + b) / 2.0
	var mat := M.flat(color, 0.35, 0.85)
	var q := Quaternion(Vector3.UP, f) if absf(f.dot(Vector3.UP)) < 0.999 else Quaternion()
	var m := M.cyl(self, radius, a.distance_to(b), mat, mid)
	m.quaternion = q
	var n := int(a.distance_to(b) / 3.0) + 1
	for i in n + 1:
		var flange := M.cyl(self, radius * 1.3, 0.12, mat, a.lerp(b, float(i) / n))
		flange.quaternion = q

func door(p: Vector3, yaw: float, label: String) -> Node3D:
	var n := M.node(self, p)
	n.rotation.y = yaw
	var frame := M.flat(Color("2d3033"), 0.45, 0.8)
	M.box(n, Vector3(1.9, 2.7, 0.12), M.flat(Color("1f4d44"), 0.4, 0.6), Vector3(0, 1.35, 0))
	for x in [-1.05, 1.05]:
		M.box(n, Vector3(0.2, 2.9, 0.22), frame, Vector3(x, 1.45, 0))
	M.box(n, Vector3(2.3, 0.2, 0.22), frame, Vector3(0, 2.9, 0))
	M.ring(n, 0.2, 0.26, M.flat(Color("c7352b"), 0.35, 0.5), Vector3(0, 1.3, -0.14), Vector3(90, 0, 0))
	sign_at(p + Vector3(0, 3.35, 0), label, Color("ffc52f"), 36)
	return n

## A lever placed on a deck at height y.
func switch(iid: String, p: Vector3, prompt: String, cb: Callable, opts := {}) -> Node3D:
	return lever(iid, p, prompt, cb, opts)

# ------------------------------------------------------------ water
func make_water(center: Vector2, size: Vector2, y: float) -> void:
	water_at = center
	water_size = size
	water_y = y
	_water_mesh = WaterBody.instance(self, WaterBody.rect(size), M.water(Vector2.ZERO, 0.8, false, true), Vector3(center.x, y, center.y))

func set_water(y: float) -> void:
	water_y = y
	if _water_mesh:
		_water_mesh.position.y = y

func water_surface(p: Vector3) -> float:
	if absf(p.x - water_at.x) > water_size.x / 2.0 or absf(p.z - water_at.y) > water_size.y / 2.0:
		return -1000.0
	return water_y

## A looping positional sound (water roaring from a spout, for instance).
func emitter(p: Vector3, sound: String, volume := 0.0) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.bus = &"Ambience"
	a.stream = Sfx.bank[sound]
	a.position = p
	a.volume_db = volume
	a.max_distance = 45.0
	add_child(a)
	return a

func floater(p: Vector3, kit := "crate", p_scale := 0.7) -> void:
	var n := M.node(self, p)
	Models.piece(n, kit, Vector3.ZERO, 0.0, Vector3.ONE * p_scale)
	n.rotation.y = p.x * 1.7 + p.z
	floaters.append([n, p.x * 2.3 + p.z * 1.1])

## Water over Morrow's collar bone: he has to be fished out.
func submerged() -> bool:
	return player != null and water_surface(player.global_position) - player.global_position.y > 1.35

func finish() -> void:
	Game.set_flag(id + "_done")
	main.next_level(next_chapter)

func _process(delta: float) -> void:
	super(delta)
	_time += delta
	for f in floaters:
		var n: Node3D = f[0]
		var base := maxf(water_y - 0.2, 0.0)
		n.position.y = base + sin(_time * 1.3 + f[1]) * 0.05
		n.rotation.z = sin(_time * 0.9 + f[1]) * 0.08
		n.rotation.x = cos(_time * 0.7 + f[1]) * 0.06
	var cam := get_viewport().get_camera_3d()
	_under.visible = cam != null and water_surface(cam.global_position) > cam.global_position.y
