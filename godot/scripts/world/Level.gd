extends Node3D
## Base class for every chapter. A level is a grid of 2 m cells plus named markers.
## Terrain: '#' wall  '.' floor  ',' grate  '~' shallow water  '_' chasm
##          'c' crawl duct (hand only)  'e' electrified water  '>' '<' '^' 'v' current
## All progress lives in Game.flags; refresh() must rebuild visuals from them.

const M := preload("res://scripts/world/Mats.gd")
const Rig := preload("res://scripts/actors/Rig.gd")
const Player := preload("res://scripts/actors/Player.gd")
const Enemy := preload("res://scripts/actors/Enemy.gd")
const Senses := preload("res://scripts/actors/ai/Senses.gd")
const Interactable := preload("res://scripts/world/Interactable.gd")
const Wings := preload("res://scripts/levels/Wings.gd")
const Vignettes := preload("res://scripts/levels/Vignettes.gd")
const Gate := preload("res://scripts/world/Gate.gd")
const Models := preload("res://scripts/world/Models.gd")
const Architecture := preload("res://scripts/world/Architecture.gd")

const CELL := 2.0
const WATER_Y := -0.07
const WaterBody := preload("res://scripts/world/WaterBody.gd")
const WaterFX := preload("res://scripts/world/WaterFX.gd")
const HEIGHT := 4.4
const WATER_CHARS := ["~", ">", "<", "^", "v", "e"]
const FLOWS := {">": Vector3(1, 0, 0), "<": Vector3(-1, 0, 0), "^": Vector3(0, 0, -1), "v": Vector3(0, 0, 1)}

var main
var player
var start_yaw := 0.0
var id := ""
var width := 0
var height := 0
var grid: Array = []
var marks := {}
var astar := AStarGrid2D.new()
var world_body: StaticBody3D
var barrier_body: StaticBody3D
var interacts: Array = []
var gates: Array = []
var stations: Array = []
var enemies: Array = []
var lamps: Array = []
var triggers: Array = []
var steams: Array = []
var purges: Array = []      # player-fired steam jets
var maskers: Array = []     # {pos, radius, active: Callable} - loud things that drown other sounds
var sludges: Array = []
var cracks: Array = []
var obstacles: Array = []
var collect_nodes := {}
var electric_flag := ""
var electric_cells: Array = []
var chasm_shapes := {}          # cell -> barrier, so bridges can open it
var signals: Array = []
var pip
var pip_home := Vector3.INF
var objective_text := ""
var water_cells := {}
var decks := {}            # water cells with something floating flush on them
var annex: Node3D          # the designed side-wing room, when this chapter has one
var chasms := {}
var water_fx: Node3D
var landmarks: Array = []
var sunk_floor := true   # grid water has a lowered bed; set pieces use real floors
var marker := Vector3.INF
var marker_node: Node3D
var env: Environment
var style := {
	"wall_a": Color("8a5a16"), "wall_b": Color("17191a"), "floor_a": Color("6b4a1c"), "floor_b": Color("1c1b19"),
	"ceil_a": Color("5a3d18"), "ceil_b": Color("3a2a15"), "lamp": Color("ffc52f"), "fog": Color(0.09, 0.07, 0.04),
	"ambient": Color(0.42, 0.34, 0.24), "ambient_energy": 0.55, "ceiling": true, "tile": 0.5, "rough": 0.26,
	"pipes": Color("7a5a2a"), "lamp_energy": 2.1,
}
var _explore_t := 0.0
var _nav_t := 0.0
var _autosave_t := 60.0
var _nav_dots: Array = []
var _elec_t := 0.0
var _spark: OmniLight3D
var _distant_t := 4.0
var _dust: Node3D

# ------------------------------------------------------------ virtuals
func build() -> void:
	pass

func refresh() -> void:
	pass

func intro() -> void:
	pass

func job_status() -> String:
	for j in Game.JOBS:
		if Game.JOBS[j][0] == id:
			return Game.JOBS[j][1] + ("  [DONE]" if j in Game.jobs else "  [open]")
	return "none on this shift"

# ------------------------------------------------------------ grid
func init_grid(w: int, h: int, fill := "#") -> void:
	width = w
	height = h
	grid = []
	for y in h:
		var row: Array = []
		row.resize(w)
		row.fill(fill)
		grid.append(row)

func room(x: int, y: int, w: int, h: int, ch := ".") -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			if i >= 0 and j >= 0 and i < width and j < height:
				grid[j][i] = ch

func mark(name: String, x: int, y: int) -> void:
	if not marks.has(name):
		marks[name] = []
	marks[name].append(Vector2i(x, y))

func cell(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= width or y >= height:
		return "#"
	return grid[y][x]

func to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))

func to_world(c: Vector2i, y := 0.0) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, y, (c.y + 0.5) * CELL)

func pos(name: String, y := 0.0) -> Vector3:
	assert(marks.has(name), "Missing marker " + name)
	return to_world(marks[name][0], y)

func terrain_at(p: Vector3) -> String:
	var c := to_cell(p)
	return cell(c.x, c.y)

func walkable(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height and not astar.is_point_solid(c)

func find_path(from: Vector3, to: Vector3) -> Array:
	var a := to_cell(from)
	var b := to_cell(to)
	if not walkable(a) or a.x < 0:
		return []
	if b.x < 0 or b.y < 0 or b.x >= width or b.y >= height:
		return []
	var out: Array = []
	for p in astar.get_id_path(a, b, true):
		out.append(to_world(p))
	return out

func _collider(body: StaticBody3D, center: Vector3, size: Vector3) -> CollisionShape3D:
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	s.shape = b
	s.position = center
	body.add_child(s)
	return s

## Instanced geometry, split into 16 m blocks so off-screen parts of a district are culled.
func _multi(mesh: Mesh, mat: Material, xforms: Array, shadows := true) -> void:
	var blocks := {}
	for x: Transform3D in xforms:
		var key := Vector2i(floori(x.origin.x / 16.0), floori(x.origin.z / 16.0))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(x)
	for key in blocks:
		var list: Array = blocks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = mat
		if not shadows:
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)

func _box_mesh(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m

## Quarter-round strip that softens the joint between wall and ceiling.
func _cove_mesh(radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 6
	for i in segs:
		var a0 := PI / 2.0 * i / segs
		var a1 := PI / 2.0 * (i + 1) / segs
		var pts: Array = []
		for a in [a0, a1]:
			var p := Vector3(0, -radius + radius * sin(a), -radius + radius * cos(a))
			var n := Vector3(0, -sin(a), -cos(a))
			pts.append([p, n])
		var quad := [[pts[0], -1.0], [pts[1], 1.0], [pts[1], -1.0], [pts[0], -1.0], [pts[0], 1.0], [pts[1], 1.0]]
		for v in quad:
			st.set_normal(v[0][1])
			st.add_vertex(v[0][0] + Vector3(v[1] * CELL / 2.0, 0, 0))
	return st.commit()

func bake() -> void:
	Wings.carve(self)
	astar.region = Rect2i(0, 0, width, height)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	world_body = StaticBody3D.new()
	world_body.collision_layer = 1
	world_body.collision_mask = 0
	add_child(world_body)
	barrier_body = StaticBody3D.new()
	barrier_body.collision_layer = 2
	barrier_body.collision_mask = 0
	add_child(barrier_body)

	var grates: Array = []
	var bars: Array = []
	var uppers: Array = []
	var lintels: Array = []
	var waters := {}
	chasms = {}
	for y in height:
		for x in width:
			var t: String = grid[y][x]
			var c := Vector2i(x, y)
			var p := to_world(c)
			astar.set_point_solid(c, t == "#" or t == "_" or t == "c")
			if t == "#":
				var edge := false
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						if cell(x + dx, y + dy) != "#":
							edge = true
				if edge:
					_collider(world_body, Vector3(p.x, HEIGHT / 2.0, p.z), Vector3(CELL, HEIGHT, CELL))
				continue
			if t != "_":
				if t == ",":
					grates.append(Transform3D(Basis(), Vector3(p.x, -0.3, p.z)))
					for k in 9:
						bars.append(Transform3D(Basis(), Vector3(p.x - 0.88 + k * 0.22, -0.02, p.z)))
				_collider(world_body, Vector3(p.x, -0.25, p.z), Vector3(CELL, 0.5, CELL))
			if t in WATER_CHARS:
				var flow: Vector3 = FLOWS.get(t, Vector3.ZERO)
				waters[c] = Vector2(flow.x, flow.z) * 0.55 if FLOWS.has(t) else Vector2(0.03, 0.055)
				if FLOWS.has(t):
					_arrow(p, flow)
				if t == "e":
					electric_cells.append(c)
			if t == "_":
				chasms[c] = Vector2(0.06, 0.03)
				chasm_shapes[c] = _collider(barrier_body, Vector3(p.x, 1.0, p.z), Vector3(CELL, 2.0, CELL))
			if t == "c":
				_collider(barrier_body, Vector3(p.x, 0.5, p.z), Vector3(CELL, 1.0, CELL))
				_collider(world_body, Vector3(p.x, 0.95 + (HEIGHT - 0.95) / 2.0, p.z), Vector3(CELL, HEIGHT - 0.95, CELL))
				uppers.append(Transform3D(Basis(), Vector3(p.x, 0.95 + (HEIGHT - 0.95) / 2.0, p.z)))
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = c + d
					if not cell(n.x, n.y) in ["c", "#"]:
						var b := Basis(Vector3.UP, atan2(d.x, d.y))
						lintels.append(Transform3D(b, p + Vector3(d.x, 0, d.y) * 1.02 + Vector3(0, 0.98, 0)))

	Architecture.build(self)
	_build_occluders()
	var theme := Architecture.theme(id)
	_multi(_box_mesh(Vector3(CELL, HEIGHT - 0.95, CELL)), Architecture.mat(theme, "upper"), uppers)
	_multi(_box_mesh(Vector3(CELL, 0.4, CELL)), M.flat(Color("101112"), 0.6, 0.5), grates)
	_multi(_box_mesh(Vector3(0.07, 0.06, CELL)), M.flat(Color("5b5348"), 0.35, 0.85), bars)
	_multi(_box_mesh(Vector3(CELL, 0.14, 0.12)), M.flat(Color("b88a3a"), 0.3, 0.85), lintels)
	_build_water(waters)
	_make_environment()

## Solid wall cells hide what is behind them (occlusion culling). Boxes are shrunk well inside the
## walls so trim, lamps and signs fixed to a wall face are never culled by their own wall.
func _build_occluders() -> void:
	var verts := PackedVector3Array()
	var tris := PackedInt32Array()
	const IN := 0.35
	for y in height:
		var x := 0
		while x < width:
			if grid[y][x] != "#":
				x += 1
				continue
			var end := x
			while end < width and grid[y][end] == "#":
				end += 1
			var a := Vector3(x * CELL + IN, 0.0, y * CELL + IN)
			var b := Vector3(end * CELL - IN, HEIGHT - 0.3, (y + 1) * CELL - IN)
			var n := verts.size()
			for i in 8:
				verts.append(Vector3(b.x if i & 1 else a.x, b.y if i & 2 else a.y, b.z if i & 4 else a.z))
			for i in [0,2,1, 1,2,3, 4,5,6, 5,7,6, 0,1,4, 1,5,4, 2,6,3, 3,6,7, 0,4,2, 2,4,6, 1,3,5, 3,7,5]:
				tris.append(n + i)
			x = end
	if verts.is_empty():
		return
	var occ := ArrayOccluder3D.new()
	occ.set_arrays(verts, tris)
	var inst := OccluderInstance3D.new()
	inst.occluder = occ
	add_child(inst)

## Still and flowing water share one surface level; the bed beneath is lowered in Architecture.
func _build_water(waters: Dictionary) -> void:
	water_cells = waters
	if not waters.is_empty():
		var solid := {}
		for c in marked_cells():
			solid[c] = true
		WaterBody.instance(self, WaterBody.from_cells(waters, CELL, WATER_Y, solid), M.water(Vector2.ZERO, 0.85, false, true))
	if not chasms.is_empty():
		WaterBody.instance(self, WaterBody.from_cells(chasms, CELL, -2.4), M.water(Vector2.ZERO, 1.0, true, true))

func marked_cells() -> Dictionary:
	var out := {}
	for n in marks:
		for c in marks[n]:
			out[c] = true
	return out

## Height of the water surface at a point, or -1000 where it is dry.
func water_surface(p: Vector3) -> float:
	if decks.has(to_cell(p)):
		return -100.0
	return WATER_Y if water_cells.has(to_cell(p)) else -1000.0

func _arrow(p: Vector3, dir: Vector3) -> void:
	var a := M.node(self, p + Vector3(0, 0.035, 0))
	a.rotation.y = atan2(-dir.x, -dir.z)
	var mat := M.flat(Color("ffc52f"), 0.5, 0.0, 0.7)
	for s in [-1.0, 1.0]:
		M.box(a, Vector3(0.1, 0.02, 0.55), mat, Vector3(0.17 * s, 0, 0), Vector3(0, 40 * s, 0))

func _make_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.012, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = style["ambient"]
	# The OpenGL fallback renders large rooms darker than Forward+.
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.ambient_light_energy = style["ambient_energy"] * (2.2 if compat else 1.3)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(Settings.get_v("brightness")) * 1.1
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = style["fog"]
	env.fog_density = 0.009
	env.volumetric_fog_density = 0.022
	env.volumetric_fog_albedo = Color(0.85, 0.85, 0.82)
	env.volumetric_fog_emission = style["fog"] * 0.12
	env.volumetric_fog_length = 40.0
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08
	Settings.apply_env(env)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

# ------------------------------------------------------------ dressing
func lamp(p: Vector3, energy := -1.0, color = null, shadow := false, range := 10.0) -> Node3D:
	var col: Color = style["lamp"] if color == null else color
	var n := M.node(self, p)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = style["lamp_energy"] if energy < 0.0 else energy
	l.omni_range = range
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow  # Perf applies the shadow quality setting
	l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if RenderingServer.get_current_rendering_method() == "gl_compatibility" else OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_shadow = 20.0
	l.distance_fade_length = 10.0
	l.light_volumetric_fog_energy = 1.4
	n.add_child(l)
	var fixture := Models.piece(n, "lamp_hang")
	var bulb := M.ball(n, 0.078, M.flat(col, 0.2, 0.0, 3.0), Vector3(0, -0.035, 0), Vector3(1, 1.3, 1))
	l.position.y = -0.18
	n.set_meta("light", l)
	n.set_meta("bulb", bulb)
	n.set_meta("energy", l.light_energy)
	lamps.append(n)
	return n

func set_lamp(n: Node3D, on: bool) -> void:
	n.get_meta("light").light_energy = n.get_meta("energy") if on else 0.0
	n.get_meta("bulb").visible = on

## Hang lamps so that no walkable cell is far from light.
func auto_lamps(spacing := 7.5) -> void:
	var placed: Array = []
	for n in lamps:
		placed.append(n.position)
	var i := 0
	for y in height:
		for x in width:
			if not cell(x, y) in [".", "~", ",", ">", "<", "e"]:
				continue
			var p := to_world(Vector2i(x, y), 3.45)
			var near := false
			for q in placed:
				if Vector2(p.x - q.x, p.z - q.z).length() < spacing:
					near = true
					break
			if not near:
				placed.append(p)
				lamp(p, -1.0, null, i % 2 == 0)
				i += 1

func sign_at(p: Vector3, text: String, color := Color("ffc52f"), size := 40, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = preload("res://theme/fonts/heading.tres")
	l.modulate = color
	l.font_size = size
	l.outline_size = 10
	l.pixel_size = 0.0055
	l.position = p
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(l)
	return l

## Direction from a cell toward an adjacent wall (ZERO if none).
func wall_dir(c: Vector2i) -> Vector3:
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
		if cell(c.x + d.x, c.y + d.y) == "#":
			return Vector3(d.x, 0, d.y)
	return Vector3.ZERO

## Creates a prop holder at a marker, pushed against the nearest wall and facing out.
func prop(name: String, inset := 0.65) -> Node3D:
	var c: Vector2i = marks[name][0]
	var d := wall_dir(c)
	var n := M.node(self, to_world(c) + d * inset)
	if d != Vector3.ZERO:
		n.rotation.y = atan2(d.x, d.z)
	return n

func solid(n: Node3D, size: Vector3, center: Vector3) -> CollisionShape3D:
	var s := _collider(world_body, n.position + n.basis * center, size)
	s.rotation = n.rotation
	return s

# ------------------------------------------------------------ interaction
func interact(iid: String, p: Vector3, prompt, cb: Callable, opts := {}) -> Node3D:
	var i := Interactable.new()
	i.id = iid
	i.prompt = prompt
	i.cb = cb
	i.radius = opts.get("radius", 1.9)
	i.hold = opts.get("hold", 0.0)
	i.cond = opts.get("cond", Callable())
	i.hand_ok = opts.get("hand", false)
	i.body_ok = opts.get("body", true)
	i.position = p
	add_child(i)
	interacts.append(i)
	return i

func find_interact(iid: String) -> Node3D:
	for i in interacts:
		if i.id == iid:
			return i
	return null

## Trigger an interaction by id. Returns false if it is not currently available.
func use(iid: String) -> bool:
	var i := find_interact(iid)
	if i == null or not i.enabled():
		return false
	i.cb.call()
	return true

func trigger(p: Vector3, radius: float, cb: Callable, flag := "", cond := Callable()) -> void:
	triggers.append({"pos": p, "radius": radius, "cb": cb, "flag": flag, "cond": cond, "done": false})

func gate(name: String, cells: Array, kind := "bars") -> Node3D:
	var g := Gate.new()
	g.name = name
	g.level = self
	g.cells = cells
	g.kind = kind
	add_child(g)
	g.build()
	gates.append(g)
	return g

func valve(iid: String, name: String, label: String, cb: Callable, cond := Callable()) -> Node3D:
	var n := prop(name, 0.98)
	Models.piece(n, "valve_body")
	var wheel := M.node(n, Vector3(0, 1.0, -0.56))
	Models.piece(wheel, "valve_handle")
	var tag := sign_at(n.position + Vector3(0, 1.75, 0) + n.basis * Vector3(0, 0, -0.15), label, Color("ffc52f"), 34)
	n.set_meta("wheel", wheel)
	n.set_meta("tag", tag)
	interact(iid, n.position + n.basis * Vector3(0, 0, -0.4), "Turn " + label.split("\n")[0], func():
		Sfx.play("valve")
		Game.make_noise(n.global_position, 9.0)
		create_tween().tween_property(wheel, "rotation:z", wheel.rotation.z + TAU, 0.8)
		cb.call(), {"hold": 0.6, "cond": cond})
	return n

func lever(iid: String, p: Vector3, prompt: String, cb: Callable, opts := {}) -> Node3D:
	var n := M.node(self, p)
	var iron := M.flat(Color("2d3033"), 0.45, 0.8)
	M.box(n, Vector3(0.34, 0.5, 0.24), M.flat(Color("1f4d44"), 0.45, 0.45), Vector3(0, 0.9, 0))
	M.ring(n, 0.035, 0.07, M.flat(Color("b88a3a"), 0.3, 0.9), Vector3(0, 0.95, -0.13), Vector3(90, 0, 0))
	M.box(n, Vector3(0.4, 0.06, 0.3), iron, Vector3(0, 1.18, 0))
	M.cyl(n, 0.06, 0.66, iron, Vector3(0, 0.33, 0))
	M.cyl(n, 0.17, 0.05, iron, Vector3(0, 0.025, 0))
	var arm := M.node(n, Vector3(0, 0.95, -0.13))
	M.cyl(arm, 0.022, 0.4, M.flat(Color("9aa0a5"), 0.3, 0.9), Vector3(0, 0.14, -0.09), Vector3(-35, 0, 0))
	M.cyl(arm, 0.045, 0.14, M.flat(Color("8c1a12"), 0.35, 0.2), Vector3(0, 0.3, -0.2), Vector3(-35, 0, 0))
	n.set_meta("arm", arm)
	interact(iid, p, prompt, func():
		Sfx.play("clank", -4.0)
		create_tween().tween_property(arm, "rotation:x", -arm.rotation.x + 1.2 if absf(arm.rotation.x) < 0.1 else 0.0, 0.3)
		cb.call(), opts)
	return n

func station(name: String) -> void:
	var n := prop(name, 0.98)
	Models.piece(n, "station")
	solid(n, Vector3(1.0, 1.7, 0.4), Vector3(0, 0.85, 0))
	lamp(n.position + n.basis * Vector3(0, 3.0, -0.9), 0.9, Color("8dffc0"), false, 6.0)
	sign_at(n.position + n.basis * Vector3(0, 0, -0.55) + Vector3(0, 2.05, 0), "MAINTENANCE", Color("9bd68a"), 30)
	stations.append(n.position)
	interact("station", n.position + n.basis * Vector3(0, 0, -0.6), "Use maintenance station (rest, save, difficulty)", func():
		Game.rest()
		main.checkpoint()
		UI.menus.station_menu())

func collectible(cid: String, name: String) -> void:
	if cid in Game.collectibles:
		return
	var n := M.node(self, pos(name, 0.55))
	_collectible_model(n, cid)
	var glow := OmniLight3D.new()
	glow.light_color = Color("7ffff0")
	glow.light_energy = 0.5
	glow.omni_range = 1.8
	n.add_child(glow)
	collect_nodes[cid] = n
	var item: Array = Game.COLLECTIBLES[cid]
	interact("item_" + cid, n.position, "Pick up " + item[1], func():
		Game.collect(cid)
		Sfx.play("pickup")
		UI.toast("Keepsake %d of %d in this district." % Game.district_keepsakes(Game.COLLECTIBLES[cid][0]))
		collect_nodes.erase(cid)
		n.queue_free()
		UI.toast("Found: %s  (%d/18)" % [item[1], Game.collectibles.size()])
		UI.say([["", item[2]], ["", item[3]]]), {"cond": func(): return not cid in Game.collectibles})

func _collectible_model(n: Node3D, cid: String) -> void:
	Models.piece(n, "item_" + cid, Vector3.ZERO, 0.0, Vector3.ONE * 1.15)

func job(jid: String, name: String, prompt: String, cb := Callable()) -> void:
	var n := prop(name, 0.8)
	M.box(n, Vector3(0.6, 0.6, 0.14), M.flat(Color("3a3f42"), 0.35, 0.8), Vector3(0, 1.3, 0))
	var done: bool = jid in Game.jobs
	var led := M.ball(n, 0.07, M.flat(Color("7dffb0") if done else Color("ff4a33"), 0.3, 0.0, 3.0), Vector3(0, 1.45, -0.1))
	sign_at(n.position + Vector3(0, 1.9, 0), "OPTIONAL JOB", Color("ddd9c9"), 24)
	interact("job_" + jid, n.position + n.basis * Vector3(0, 0, -0.4), prompt, func():
		Game.complete_job(jid)
		led.material_override = M.flat(Color("7dffb0"), 0.3, 0.0, 3.0)
		Sfx.play("solve", -5.0)
		UI.toast("Maintenance job complete: " + Game.JOBS[jid][1] + " (+1 brass fitting).")
		if cb.is_valid():
			cb.call()
		main.checkpoint(), {"hold": 1.2, "cond": func(): return not jid in Game.jobs})

func tape(name: String) -> void:
	var flag := "tape_%s_%s" % [id, name]
	if Game.has(flag):
		return
	if Game.difficulty == 2 and name.ends_with("2"):
		return
	var n := M.node(self, pos(name, 0.4))
	M.ring(n, 0.07, 0.17, M.flat(Color("b8b8b0"), 0.25, 0.5, 0.25), Vector3.ZERO, Vector3(60, 0, 0))
	interact("tape_" + name, n.position, "Take repair tape", func():
		if Game.add_tape():
			Game.set_flag(flag)
			Sfx.play("pickup")
			n.queue_free()
		else:
			UI.toast("%d rolls is the limit. Union rules." % Game.max_tape()), {"cond": func(): return not Game.has(flag)})

func can_pickup(name: String) -> void:
	var n := M.node(self, pos(name, 0.12))
	Models.piece(n, "tool_can", Vector3(0, 0, 0.07), 0.0, Vector3.ONE * 1.6)
	interact("can_" + name, n.position, "Take empty can", func():
		Game.cans += 1
		Game.current_tool = "can"
		Game.inventory_changed.emit()
		Sfx.play("pickup")
		n.visible = false
		UI.toast("Empty can. Aim and use to throw - it makes noise where it lands."), {"cond": func(): return n.visible})

func ladder(iid: String, name: String, to_name: String, prompt: String, cond := Callable()) -> void:
	var n := prop(name, 0.98)
	Models.piece(n, "ladder")
	interact(iid, n.position + n.basis * Vector3(0, 0, -0.4), prompt, func():
		Sfx.play("step_metal")
		main.fade_blink()
		player.teleport(pos(to_name)), {"cond": cond})

## A low pipe Morrow steps over automatically when walking toward it.
func obstacle(name: String) -> void:
	var c: Vector2i = marks[name][0]
	var p := to_world(c)
	var along_x := cell(c.x, c.y - 1) != "#" or cell(c.x, c.y + 1) != "#"
	along_x = cell(c.x - 1, c.y) == "#" or cell(c.x + 1, c.y) == "#" or not along_x
	var axis := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var n := M.node(self, p)
	M.cyl(n, 0.2, CELL, M.flat(style["pipes"], 0.25, 0.85), Vector3(0, 0.22, 0), Vector3(0, 0, 90) if along_x else Vector3(90, 0, 0))
	var s := _collider(barrier_body, p + Vector3(0, 0.3, 0), Vector3(CELL if along_x else 0.4, 0.6, 0.4 if along_x else CELL))
	obstacles.append({"pos": p, "axis": axis, "shape": s})

# ------------------------------------------------------------ hazards & targets
func steam(name: String, offset := 0.0) -> void:
	var p := pos(name)
	var fx := CPUParticles3D.new()
	fx.position = p + Vector3(0, 0.1, 0)
	fx.amount = 70
	fx.lifetime = 0.8
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fx.emission_box_extents = Vector3(0.8, 0.05, 0.3)
	fx.direction = Vector3.UP
	fx.spread = 8.0
	fx.initial_velocity_min = 3.0
	fx.initial_velocity_max = 4.5
	fx.gravity = Vector3(0, -1.0, 0)
	var q := SphereMesh.new()
	q.radius = 0.09
	q.height = 0.18
	q.radial_segments = 6
	q.rings = 3
	q.material = M.flat(Color(0.85, 0.9, 0.9, 0.22), 1.0, 0.0, 0.3)
	fx.mesh = q
	fx.emitting = false
	add_child(fx)
	var gauge := M.node(self, p + Vector3(1.02, 1.6, 0))
	Models.piece(gauge, "gauge", Vector3.ZERO, PI / 2.0)
	var needle := M.ball(gauge, 0.045, M.flat(Color("ffc52f"), 0.3, 0.0, 2.0), Vector3(-0.11, 0, 0))
	var lbl := sign_at(p + Vector3(0, 2.0, 0), "STEAM", Color("ffc52f"), 28)
	for x in [-0.55, 0.0, 0.55]:
		Models.piece(self, "drain", p + Vector3(x, 0.012, 0), 0.0, Vector3(0.82, 1.0, 0.82))
	steams.append({"pos": p, "fx": fx, "needle": needle, "label": lbl, "t": offset, "on": false, "off_flag": ""})

func sludge(flag: String, p: Vector3, size := Vector3(1.6, 1.2, 0.6), cb := Callable()) -> void:
	if Game.has(flag):
		return
	var n := M.node(self, p)
	Models.piece(n, "sludge", Vector3.ZERO, 0.0 if size.x >= size.z else PI / 2.0, Vector3(maxf(size.x, size.z) / 1.6, size.y / 1.2, maxf(0.7, minf(size.x, size.z) / 0.6)))
	sludges.append({"node": n, "flag": flag, "cb": cb, "hp": 1.4, "pos": p})

## Interact-free target sealed with the sealant gun.
func crack(flag: String, p: Vector3, label: String, cb := Callable(), can_seal := Callable(), repeatable := false) -> void:
	var n := M.node(self, p)
	var glow := M.flat(Color("3fe0c8"), 0.2, 0.0, 2.5)
	var parts := M.node(n)
	for i in 5:
		M.box(parts, Vector3(0.05, 0.32, 0.05), glow, Vector3(sin(i * 2.1) * 0.12, -0.4 + i * 0.2, 0), Vector3(0, 0, 35 if i % 2 == 0 else -35))
	var paste := M.ball(n, 0.3, M.flat(Color("d8d2bd"), 0.45), Vector3.ZERO, Vector3(1.0, 1.7, 0.5))
	paste.visible = Game.has(flag) and not repeatable
	parts.visible = not paste.visible
	sign_at(p + Vector3(0, 0.9, 0), label, Color("3fe0c8"), 28)
	cracks.append({"pos": p, "flag": flag, "cb": cb, "cond": can_seal, "paste": paste, "parts": parts, "repeat": repeatable})

func hose_outlet(name: String) -> void:
	var n := prop(name, 0.98)
	Models.piece(n, "outlet")
	sign_at(n.position + Vector3(0, 1.5, 0), "SERVICE OUTLET", Color("6fb8ff"), 26)
	var p: Vector3 = n.position + n.basis * Vector3(0, 0.0, -0.35)
	interact("outlet_" + name, p, "Connect pressure hose", func():
		player.connect_hose(p + Vector3(0, 0.9, 0)), {"cond": func(): return Game.has_tool("hose")})

func spray(origin: Vector3, dir: Vector3, delta: float) -> void:
	for s in sludges.duplicate():
		var to: Vector3 = s["pos"] - origin
		to.y = 0
		if to.length() < 7.0 and dir.dot(to.normalized()) > 0.82:
			s["hp"] -= delta
			s["node"].scale = Vector3.ONE * clampf(0.35 + s["hp"] * 0.46, 0.3, 1.0)
			if s["hp"] <= 0:
				sludges.erase(s)
				s["node"].queue_free()
				Game.set_flag(s["flag"])
				Sfx.play("solve", -6.0)
				if s["cb"].is_valid():
					s["cb"].call()
				refresh()
				main.checkpoint()
	for e in enemies:
		var to: Vector3 = e.global_position - origin
		to.y = 0
		if to.length() < 5.0 and dir.dot(to.normalized()) > 0.8:
			e.push(dir * 4.0 * delta)

func fire_sealant(origin: Vector3, dir: Vector3) -> bool:
	var best = null
	var best_d := 6.5
	for c in cracks:
		var to: Vector3 = c["pos"] - origin
		to.y = 0
		var d := to.length()
		if d < best_d and dir.dot(to.normalized()) > 0.75 and (c["repeat"] or not Game.has(c["flag"])):
			best = c
			best_d = d
	if best == null:
		return false
	return seal(best)

func seal(c: Dictionary) -> bool:
	if c["cond"].is_valid() and not c["cond"].call():
		return false
	if not c["repeat"]:
		Game.set_flag(c["flag"])
	c["paste"].visible = true
	c["parts"].visible = false
	Sfx.play("spray")
	if c["cb"].is_valid():
		c["cb"].call()
	if not c["repeat"]:
		refresh()
		main.checkpoint()
	return true

func seal_flag(flag: String) -> bool:
	for c in cracks:
		if c["flag"] == flag:
			return seal(c)
	return false

func swing(origin: Vector3, dir: Vector3) -> bool:
	var hit := false
	for e in enemies:
		var to: Vector3 = e.global_position - origin
		to.y = 0
		if to.length() < 2.4 and (to.length() < 0.8 or dir.dot(to.normalized()) > 0.3) and e.state != "dispersed" \
				and not Senses.blocked(self, origin, e.global_position) and e.hit():
			hit = true
	return hit

func throw_can(origin: Vector3, dir: Vector3) -> void:
	var from := origin + Vector3(0, 1.3, 0)
	var to := from + dir * 9.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var res := get_world_3d().direct_space_state.intersect_ray(query)
	if not res.is_empty():
		to = res["position"] - dir * 0.3
	to.y = 0.1
	var n := M.node(self, from)
	Models.piece(n, "tool_can", Vector3(0, 0, 0.07), 0.0, Vector3.ONE * 1.4)
	var tw := create_tween()
	tw.tween_property(n, "position", to, 0.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(n, "rotation", Vector3(9, 0, 5), 0.6)
	tw.tween_callback(func():
		Sfx.play_at(self, to, "clank", 4.0)
		UI.caption("can clatters")
		Game.make_noise(to, 16.0))

## A source the resonance tuner can read. bands: [low, middle, high].
func add_signal(p: Vector3, bands: Array, note: String, radius := 3.5) -> void:
	signals.append({"pos": p, "bands": bands, "note": note, "radius": radius})

func _update_tuner(p: Vector3) -> void:
	if Game.current_tool != "tuner":
		UI.hud.tuner_bands = []
		return
	var best = null
	var best_d := INF
	for s in signals:
		var d := Vector2(p.x - s["pos"].x, p.z - s["pos"].z).length()
		if d < s["radius"] and d < best_d:
			best = s
			best_d = d
	UI.hud.tuner_bands = ["silent", "silent", "silent"] if best == null else best["bands"]
	UI.hud.tuner_note = "No source close by." if best == null else best["note"]

## A marked opening for the detachable hand, between a floor cell and a duct cell.
func port(iid: String, from_name: String, duct_name: String, cond := Callable()) -> void:
	var a := pos(from_name)
	var b := pos(duct_name)
	var d := (b - a).normalized()
	var n := M.node(self, a + d * 1.0)
	n.rotation.y = atan2(-d.x, -d.z)
	var brass := M.flat(Color("ffc52f"), 0.3, 0.8, 0.35)
	for x in [-0.75, 0.75]:
		M.box(n, Vector3(0.14, 0.95, 0.16), brass, Vector3(x, 0.48, 0))
	M.box(n, Vector3(1.64, 0.14, 0.16), brass, Vector3(0, 0.98, 0))
	sign_at(a + d * 0.8 + Vector3(0, 1.45, 0), "HAND ACCESS", Color("ffc52f"), 28)
	interact("port_" + iid, a + d * 0.6, "Send hand through the opening", func():
		if not Game.has("has_hand"):
			UI.toast("A narrow maintenance port.")
			return
		player.enter_hand(b, atan2(-d.x, -d.z)), {"cond": cond})

# ------------------------------------------------------------ actors
func spawn(kind: String, patrol: Array, safe_point := Vector3.INF) -> Node3D:
	var e := Enemy.new()
	e.kind = kind
	e.level = self
	e.patrol = patrol
	e.safe_point = safe_point
	e.position = patrol[0]
	add_child(e)
	enemies.append(e)
	return e

func npc(kind: String, p: Vector3, yaw := 0.0) -> Node3D:
	var r: Node3D = Rig.make(kind)
	r.position = p
	r.rotation.y = yaw
	add_child(r)
	return r

func pip_spot(p: Vector3) -> void:
	pip_home = p
	if Game.has("pip_rescued") and pip == null:
		pip = npc("pip", p)
		interact("pip", p, "Pet Pip", func():
			Sfx.play("squeak")
			UI.caption("Pip squeaks happily"), {"radius": 1.4})

func surge(seconds := 3.0) -> void:
	UI.hud.surge_time = seconds
	Sfx.play("surge", 2.0)
	UI.caption("an echo surge: many voices at once")
	if player:
		player.shake = 0.5

## Persist a finished puzzle stage.
func stage(flag: String, sound := true) -> void:
	Game.set_flag(flag)
	if sound:
		Sfx.play("solve")
	refresh()
	main.checkpoint()

func objective(text: String, target = null) -> void:
	if text != objective_text and objective_text != "":
		UI.toast("Work order updated")
	objective_text = text
	UI.objective("WORK ORDER: " + text)
	marker = Vector3.INF if target == null else (pos(target) if target is String else target)

func begin() -> void:
	player = Player.new()
	player.level = self
	add_child(player)
	Wings.populate(self)
	Vignettes.populate(self)
	water_fx = WaterFX.new()
	water_fx.level = self
	add_child(water_fx)
	marker_node = M.node(self)
	_dust = Architecture.atmosphere(self)
	_spark = OmniLight3D.new()
	_spark.light_color = Color("7ad7ff")
	_spark.omni_range = 6.0
	_spark.light_energy = 0.0
	add_child(_spark)
	Sfx.ambient(true, id)
	Sfx.mood("")

# ------------------------------------------------------------ frame
func _physics_process(delta: float) -> void:
	if player == null or UI.directing():
		return
	var p: Vector3 = player.global_position
	for t in triggers:
		if t["done"] or (t["flag"] != "" and Game.has(t["flag"])):
			continue
		if t["cond"].is_valid() and not t["cond"].call():
			continue
		if Vector2(p.x - t["pos"].x, p.z - t["pos"].z).length() <= t["radius"]:
			t["done"] = true
			if t["flag"] != "":
				Game.set_flag(t["flag"])
			t["cb"].call()
	_process_hazards(delta, p)
	_distant_t -= delta
	if _distant_t <= 0.0:
		# Unseen water and iron somewhere off in the district.
		_distant_t = randf_range(2.5, 8.0)
		var where := p + Vector3(randf_range(-12, 12), randf_range(0.2, 4.0), randf_range(-12, 12))
		var pick: String = ["drip_0", "drip_1", "drip_2", "drip_0", "drip_1", "knock", "groan"].pick_random()
		if id != "prologue" or pick.begins_with("drip"):
			Sfx.play_at(self, where, pick, -4.0, 30.0)
	_update_tuner(p)
	_explore_t -= delta
	if _explore_t <= 0:
		_explore_t = 0.25
		var c := to_cell(p)
		for y in range(-3, 4):
			for x in range(-3, 4):
				Game.explored["%d,%d" % [c.x + x, c.y + y]] = true
		var threat := false
		for e in enemies:
			if e.hunting():
				threat = true
		Sfx.mood("threat" if threat else ("safe" if near_station(p) else ""))
	_autosave_t -= delta
	if _autosave_t <= 0 and _safe_to_save(p):
		_autosave_t = 60.0
		main.checkpoint()
	_nav_t -= delta
	if _nav_t <= 0:
		_nav_t = 0.5
		_update_nav(p)

## Timed checkpoint between puzzle stages, only when nothing threatens.
func _safe_to_save(p: Vector3) -> bool:
	if player.mode != "body" or Game.health < 2 or UI.dialogue_active():
		return false
	for e in enemies:
		if e.state != "dispersed" and (e.hunting() or e.global_position.distance_to(p) < 9.0):
			return false
	return true

func near_station(p: Vector3, r := 4.0) -> bool:
	for s in stations:
		if Vector2(p.x - s.x, p.z - s.z).length() < r:
			return true
	return false

func _process_hazards(delta: float, p: Vector3) -> void:
	for s in steams:
		s["t"] += delta
		if s["off_flag"] != "" and Game.has(s["off_flag"]):
			s["fx"].emitting = false
			s["needle"].visible = false
			s["label"].text = "STEAM OFF"
			s["on"] = false
			continue
		var warn := 2.0 if Game.difficulty == 0 else 1.2
		var cycle := fmod(s["t"], 8.0)
		var on := cycle < 4.0
		var warning := cycle > 8.0 - warn
		if on != s["on"]:
			s["on"] = on
			s["fx"].emitting = on
			if on and p.distance_to(s["pos"]) < 14.0:
				Sfx.play_at(self, s["pos"] + Vector3.UP, "steam", -4.0)
				UI.caption("steam hisses")
		s["needle"].scale = Vector3.ONE * (1.0 if not warning else 1.0 + 0.6 * absf(sin(cycle * 12.0)))
		s["label"].text = "STEAM !!!" if on else ("PRESSURE RISING" if warning else "STEAM (safe)")
		if on and cycle > 0.25 and absf(p.x - s["pos"].x) < 1.1 and absf(p.z - s["pos"].z) < 0.55:
			Game.death_cause = "steam"
			player.hurt(1, s["pos"])
	for g in purges:
		g["cool"] = maxf(0.0, g["cool"] - delta)
		if g["t"] > 0:
			g["t"] -= delta
			g["fx"].emitting = g["t"] > 0
			if g["t"] > 0 and g["t"] < 2.7 and Vector2(p.x - g["pos"].x, p.z - g["pos"].z).length() < 1.1:
				Game.death_cause = "steam"
				player.hurt(1, g["pos"])
	if not electric_cells.is_empty():
		var live := electric_flag != "" and not Game.has(electric_flag)
		_elec_t -= delta
		if live and _elec_t <= 0:
			_elec_t = randf_range(0.08, 0.3)
			var c: Vector2i = electric_cells.pick_random()
			_spark.position = to_world(c, 0.6) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
			_spark.light_energy = randf_range(1.0, 4.0)
		elif not live:
			_spark.light_energy = 0.0
		if live and to_cell(p) in electric_cells:
			Sfx.play("hit")
			UI.caption("electricity cracks")
			Game.death_cause = "electric"
			player.hurt(1, p)
			player.teleport(player.last_safe)

# ------------------------------------------------------------ creatures and the environment
## What, if anything, is incapacitating a creature standing here.
func hazard_for(p: Vector3) -> String:
	for s in steams:
		if s["on"] and absf(p.x - s["pos"].x) < 1.2 and absf(p.z - s["pos"].z) < 0.9:
			return "steam"
	for g in purges:
		if g["t"] > 0 and Vector2(p.x - g["pos"].x, p.z - g["pos"].z).length() < 1.9:
			return "steam"
	if electric_flag != "" and not Game.has(electric_flag) and to_cell(p) in electric_cells:
		return "electric"
	return ""

## True if a sound made here is lost under a louder one.
func masked(p: Vector3) -> bool:
	for s in steams:
		if s["on"] and p.distance_to(s["pos"]) < 2.6:
			return true
	for g in purges:
		if g["t"] > 0 and p.distance_to(g["pos"]) < 3.0:
			return true
	for m in maskers:
		if m["active"].call() and Vector2(p.x - m["pos"].x, p.z - m["pos"].z).length() < m["radius"]:
			return true
	return false

## Nearest open floor cell against a wall, with room alongside, at least min_d from `near`.
func wall_cell(near: Vector3, min_d := 0.0) -> Vector2i:
	var best := to_cell(near)
	var best_d := INF
	var used := marked_cells()
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			var d := to_world(c).distance_to(near)
			if d < min_d or d >= best_d or grid[y][x] != "." or used.has(c):
				continue
			var w := wall_dir(c)
			if w == Vector3.ZERO:
				continue
			var side := Vector2i(int(absf(w.z)), int(absf(w.x)))
			if walkable(c + side) and walkable(c - side):
				best = c
				best_d = d
	return best

## A lever that vents a steam main across a spot: the blast draws creatures and scalds them.
func purge(pid: String, jet: Vector3, lever_at: Vector3) -> void:
	var fx := CPUParticles3D.new()
	fx.position = jet + Vector3(0, 0.1, 0)
	fx.amount = 160
	fx.lifetime = 0.9
	fx.emitting = false
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = 0.9
	fx.direction = Vector3.UP
	fx.spread = 14.0
	fx.initial_velocity_min = 2.0
	fx.initial_velocity_max = 4.5
	fx.gravity = Vector3(0, -0.8, 0)
	var q := SphereMesh.new()
	q.radius = 0.12
	q.height = 0.24
	q.radial_segments = 6
	q.rings = 3
	q.material = M.flat(Color(0.85, 0.9, 0.9, 0.25), 1.0, 0.0, 0.35)
	fx.mesh = q
	add_child(fx)
	for x in [-0.55, 0.0, 0.55]:
		Models.piece(self, "drain", jet + Vector3(x, 0.012, 0), 0.0, Vector3(0.82, 1.0, 0.82))
	var g := {"pos": jet, "fx": fx, "t": 0.0, "cool": 0.0, "id": pid}
	purges.append(g)
	sign_at(lever_at + Vector3(0, 1.75, 0), "STEAM PURGE", Color("ffc52f"), 28)
	lever("purge_" + pid, lever_at, "Vent the steam main", func():
		Sfx.play_at(self, jet + Vector3.UP, "steam", 8.0, 30.0)
		UI.caption("the main vents with a shriek")
		# The noise goes out first: whatever hears it walks into the cloud.
		Game.make_noise(jet, 18.0)
		g["t"] = 3.5
		g["cool"] = 16.0
		fx.emitting = true, {"cond": func(): return g["cool"] <= 0.0})

func hide_locker(lid: String, near: Vector3) -> void:
	var c := wall_cell(near)
	var d := wall_dir(c)
	var n := M.node(self, to_world(c) + d * 0.72)
	n.rotation.y = atan2(d.x, d.z)
	Models.piece(n, "locker", Vector3.ZERO, 0.0, Vector3(0.8, 1.0, 1.0))
	solid(n, Vector3(1.0, 2.2, 0.55), Vector3(0, 1.1, 0))
	sign_at(n.position + Vector3(0, 2.45, 0), "LOCKER", Color("ddd9c9"), 24)
	interact(lid, n.position - d * 0.55, "Hide in the locker", func():
		player.hide_in(n.position - d * 0.5, n.rotation.y), {"radius": 1.5})

## A stalker and its hiding places. The other heaps are only coats - at least until it moves in.
func lurk_nest(spots: Array) -> Node3D:
	var places: Array = []
	for s in spots:
		places.append(to_world(wall_cell(s)))
	for i in range(1, places.size()):
		var heap: Node3D = npc("ragpicker", places[i] + wall_dir(to_cell(places[i])) * 0.35, i * 1.9)
		heap.scale = Vector3(1.0, 0.2, 1.0)
	return spawn("lurker", places)

func _update_nav(p: Vector3) -> void:
	for d in _nav_dots:
		d.queue_free()
	_nav_dots = []
	if not Settings.get_v("nav_assist") or marker == Vector3.INF:
		return
	var path := find_path(p, marker)
	for i in range(1, mini(path.size(), 10)):
		_nav_dots.append(M.ball(self, 0.09, M.flat(Color("ffc52f"), 0.3, 0.0, 2.0), path[i] + Vector3(0, 0.45, 0)))

func _process(_delta: float) -> void:
	# Jaws and heads move while their owner has the line.
	var who: String = UI.speaker()
	if player and not UI.directing():
		player.rig.look_target = Vector3.INF
		player.rig.talking = who == "Morrow"
		for c in get_children():
			if c is Rig and (c.kind == "dot" or c.kind == "vale"):
				c.talking = who.to_lower() == c.kind
				# People look at each other: Dot and Vale watch Morrow, and he glances back.
				var near: bool = c.visible and c.global_position.distance_to(player.global_position) < 6.0
				c.look_target = player.global_position + Vector3(0, 1.6, 0) if near else Vector3.INF
				if near and player.mode == "body":
					player.rig.look_target = c.global_position + Vector3(0, 1.6, 0)
	if _dust and player:
		_dust.position = Vector3(player.global_position.x, 0, player.global_position.z)
	if pip != null:
		var best := 8.0
		var found := false
		for cid in collect_nodes:
			var d: float = player.global_position.distance_to(collect_nodes[cid].global_position)
			if d < best:
				best = d
				found = true
		if found and not pip.has_meta("sq"):
			pip.set_meta("sq", true)
			Sfx.play_at(self, pip.global_position, "squeak", 6.0, 40.0)
			Sfx.play("squeak", -12.0)
			UI.caption("Pip squeaks: something lost is close")
			UI.toast("Pip has noticed something nearby.")
		elif not found:
			pip.remove_meta("sq")
		if found or player.global_position.distance_to(pip_home) > 14.0:
			# Pip scurries through gaps to stay near the worker.
			var goal: Vector3 = player.global_position - player.facing() * 1.3 + player.facing().cross(Vector3.UP) * 0.8
			if not walkable(to_cell(goal)):
				goal = player.global_position
			goal.y = 0.05
			pip.position = pip.position.lerp(goal, 0.03)
			var pi := find_interact("pip")
			if pi:
				pi.position = pip.position
