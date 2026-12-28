extends RefCounted
## Turns a level's cell grid into dressed architecture: palettes per district, masonry,
## vault ribs, pipework, wall fittings, clutter and atmosphere.

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## [surface set, colour A, colour B, share of B, extra parameters]
const THEMES := {
	"prologue": {
		"lower": ["tile", "1e5a48", "b9ac84", 0.14, {}], "upper": ["brick", "a08050", "6e4a30", 0.4, {}],
		"floor": ["flag", "75634a", "55493a", 0.5, {"wetness": 0.15, "moss": 0.0}], "ceil": ["plank", "4a331f", "38281a", 0.5, {}],
		"stone": ["block", "8d7a5c", "77664d", 0.5, {}],
		"wall": {"pipes_small": 16, "junction": 6, "cable": 10, "frame": 0, "lamp_wall": 10, "gauge": 3, "hose_reel": 2},
		"floor_props": ["crate", "barrel", "bucket", "shelf", "crate"], "arch_every": 4, "grime": 0.45},
	"ch1": {
		"lower": ["tile", "b07a1a", "1c1a17", 0.42, {}], "upper": ["brick", "8a4a26", "5c2e1a", 0.45, {}],
		"floor": ["flag", "6a5434", "3c3226", 0.45, {"wetness": 0.75}], "ceil": ["brick", "54361f", "3a2416", 0.4, {}],
		"stone": ["block", "9a8660", "7d6b4c", 0.5, {}],
		"wall": {"pipe2": 30, "pipes_small": 12, "pipe_riser": 6, "niche": 5, "lamp_wall": 9, "cable": 6, "gauge": 3, "deposit": 6, "fan": 2},
		"floor_props": ["barrel", "debris", "bucket", "crate", "debris"], "arch_every": 3, "grime": 0.65},
	"ch2": {
		"lower": ["tile", "1f6668", "c29b45", 0.12, {}], "upper": ["block", "5d6a5c", "4a574d", 0.5, {}],
		"floor": ["flag", "4d5c50", "323c36", 0.4, {"wetness": 0.95}], "ceil": ["block", "30403a", "252f2c", 0.5, {}],
		"stone": ["block", "7d8a72", "66735f", 0.5, {}],
		"wall": {"pipe2": 26, "pipe_riser": 14, "pipes_small": 8, "gauge": 7, "lamp_wall": 8, "fan": 5, "hose_reel": 2, "junction": 4, "niche": 3},
		"floor_props": ["barrel", "tank", "debris", "crate", "bucket"], "arch_every": 3, "grime": 0.7},
	"ch3": {
		"lower": ["brick", "9c4f30", "c6a56a", 0.18, {}], "upper": ["ceramic", "b49c72", "8d7a58", 0.35, {"grime": 0.9}],
		"floor": ["flag", "63584a", "48423a", 0.5, {"wetness": 0.55, "moss": 0.55}], "ceil": ["brick", "3e2b22", "2a1d18", 0.4, {}],
		"stone": ["block", "8f8268", "756a55", 0.5, {}],
		"wall": {"niche": 12, "roots": 9, "pipes_small": 6, "lamp_wall": 9, "cable": 6, "deposit": 9, "signplate": 4},
		"floor_props": ["lantern_post", "crate", "debris", "barrel", "bench", "debris"], "arch_every": 3, "grime": 0.85},
	"ch4": {
		"lower": ["ceramic", "cfd6cf", "8fb3ab", 0.12, {"moss": 0.0, "grime": 0.25, "rough_mul": 0.8}], "upper": ["block", "a7ada6", "979d98", 0.5, {"moss": 0.0}],
		"floor": ["ceramic", "7f8886", "30373a", 0.5, {"wetness": 0.2, "moss": 0.0, "tex_scale": 0.62}], "ceil": ["block", "5a6264", "4b5254", 0.5, {"moss": 0.0}],
		"stone": ["block", "b5bab2", "a0a69f", 0.5, {"moss": 0.0}],
		"wall": {"cabinet": 6, "junction": 8, "cable": 10, "lamp_wall": 6, "pipes_small": 14, "gauge": 4, "fan": 5},
		"floor_props": ["bench", "barrel", "crate"], "arch_every": 4, "grime": 0.35},
	"ch5": {
		"lower": ["block", "4c5f58", "3a4a46", 0.5, {}], "upper": ["brick", "3d463c", "2a322e", 0.45, {}],
		"floor": ["flag", "46504a", "2e3734", 0.45, {"wetness": 0.8, "moss": 0.5}], "ceil": ["brick", "232b28", "171d1c", 0.4, {}],
		"stone": ["block", "66736a", "525e57", 0.5, {}],
		"wall": {"pipe2": 12, "pipe_riser": 9, "niche": 7, "roots": 7, "deposit": 12, "lamp_wall": 7, "chain": 7},
		"floor_props": ["debris", "jar", "barrel", "debris"], "arch_every": 3, "grime": 0.85},
	"ch6": {
		"lower": ["brick", "5b3524", "31302a", 0.3, {}], "upper": ["block", "453d33", "342f29", 0.5, {}],
		"floor": ["flag", "4a4238", "2c2a26", 0.45, {"wetness": 0.85}], "ceil": ["brick", "261a14", "1a1310", 0.4, {}],
		"stone": ["block", "6f604a", "584c3b", 0.5, {}],
		"wall": {"pipe2": 16, "pipe_riser": 10, "roots": 9, "deposit": 12, "lamp_wall": 8, "chain": 6, "cable": 6},
		"floor_props": ["debris", "debris", "barrel", "tank"], "arch_every": 3, "grime": 0.9},
}

static func theme(id: String) -> Dictionary:
	return THEMES.get(id, THEMES["ch1"])

static func mat(t: Dictionary, key: String) -> ShaderMaterial:
	var d: Array = t[key]
	var params: Dictionary = d[4].duplicate()
	if not params.has("grime"):
		params["grime"] = t["grime"]
	return M.surface(d[0], Color(d[1]), Color(d[2]), d[3], params)

static func _hash(x: int, y: int, s := 0) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (s * 83492791))

static func build(level) -> void:
	var t := theme(level.id)
	var cell: float = level.CELL
	var height: float = level.HEIGHT
	var marked := {}
	for name in level.marks:
		for c in level.marks[name]:
			marked[c] = true
	var lower: Array = []
	var upper: Array = []
	var floors: Array = []
	var ceils: Array = []
	var skirting: Array = []
	var trim: Array = []
	var cornice: Array = []
	var coves: Array = []
	var banks: Array = []
	var drums: Array = []
	var tall := _tall_cells(level)
	var copings: Array = []
	var has_water := false
	for row in level.grid:
		for ch in row:
			if ch in level.WATER_CHARS:
				has_water = true
	var pieces := {}
	var add := func(name: String, x: Transform3D) -> void:
		if not pieces.has(name):
			pieces[name] = []
		pieces[name].append(x)
	var wall_h: float = height + 3.4
	var lights := 0

	for y in level.height:
		for x in level.width:
			var ch: String = level.grid[y][x]
			var c := Vector2i(x, y)
			var p: Vector3 = level.to_world(c)
			if ch == "#":
				var edge := false
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						if level.cell(x + dx, y + dy) != "#":
							edge = true
				if edge:
					lower.append(Transform3D(Basis(), Vector3(p.x, -1.7, p.z)))
					upper.append(Transform3D(Basis(), Vector3(p.x, (1.5 + wall_h - 3.2) / 2.0, p.z)))
				continue
			if ch != "_" and ch != ",":
				# Water cells get a sunken bed, except under fittings that must stand on stone.
				var sunk: bool = ch in level.WATER_CHARS and not marked.has(c)
				floors.append(Transform3D(Basis(), Vector3(p.x, -0.9 if sunk else -0.25, p.z)))
				if not sunk:
					for d in DIRS:
						var n: Vector2i = c + d
						if level.cell(n.x, n.y) in level.WATER_CHARS:
							var b := Basis(Vector3.UP, atan2(d.x, d.y))
							var edge: Vector3 = p + Vector3(d.x, 0, d.y) * (cell / 2.0)
							banks.append(Transform3D(b, edge + Vector3(-d.x * 0.06, -0.36, -d.y * 0.06)))
							copings.append(Transform3D(b, edge + Vector3(-d.x * 0.09, -0.025, -d.y * 0.09)))
			if ch == "c":
				continue
			# The reservoir is open to the dark; only the added side wings are roofed there.
			var roofed: bool = level.style["ceiling"] or _in_wing(level.id, c)
			if roofed:
				var lift: float = DOME if tall.has(c) else 0.0
				ceils.append(Transform3D(Basis(), Vector3(p.x, height + 0.25 + lift, p.z)))
				if tall.has(c):
					# Close the sides of the raised vault.
					for d in DIRS:
						if not tall.has(c + d):
							var face: Vector3 = p + Vector3(d.x, 0, d.y) * (cell / 2.0 + 0.1)
							drums.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), face + Vector3(0, height + DOME / 2.0, 0)))
			var near_mark := false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if marked.has(c + Vector2i(dx, dy)):
						near_mark = true
			var walls: Array = []
			for d in DIRS:
				var n: Vector2i = c + d
				if level.cell(n.x, n.y) != "#":
					continue
				walls.append(d)
				var yaw := atan2(d.x, d.y)
				var basis := Basis(Vector3.UP, yaw)
				var face: Vector3 = p + Vector3(d.x, 0, d.y) * (cell / 2.0)
				var inward := -Vector3(d.x, 0, d.y)
				if ch != "_":
					skirting.append(Transform3D(basis, face + inward * 0.05 + Vector3(0, 0.11, 0)))
				trim.append(Transform3D(basis, face + inward * 0.035 + Vector3(0, 1.5, 0)))
				cornice.append(Transform3D(basis, face + inward * 0.06 + Vector3(0, 3.28, 0)))
				if roofed and not tall.has(c):
					coves.append(Transform3D(basis, face + Vector3(0, height, 0)))
				if marked.has(c) or (near_mark and ch != "."):
					continue
				# One fitting per wall panel, weighted by district. Long pipe runs follow whole walls.
				var line: int = y if d.y != 0 else x
				if t["wall"].has("pipe2") and _hash(line, d.x * 3 + d.y, 7) % 3 == 0:
					add.call("pipe2", Transform3D(basis, face + Vector3(0, 2.45, 0)))
				var total := 0
				for k in t["wall"]:
					total += t["wall"][k]
				var roll := _hash(x * 3 + d.x, y * 5 + d.y, 1) % (total + 34)
				var pick := ""
				for k in t["wall"]:
					roll -= t["wall"][k]
					if roll < 0:
						pick = k
						break
				if near_mark and pick in ["cabinet", "niche", "pipe_riser", "hose_reel", "fan", "signplate"]:
					pick = ""
				var at := face
				match pick:
					"": pass
					"pipe2": add.call("pipe2", Transform3D(basis, at + Vector3(0, 3.55, 0)))
					"pipes_small": add.call("pipes_small", Transform3D(basis, at + Vector3(0, 0.55 if _hash(x, y, 3) % 3 == 0 else 3.05, 0)))
					"cable": add.call("cable", Transform3D(basis, at + Vector3(0, 3.6, 0)))
					"junction": add.call("junction", Transform3D(basis, at + Vector3(0, 1.9, 0)))
					"gauge": add.call("gauge", Transform3D(basis, at + inward * 0.02 + Vector3(0, 1.95, 0)))
					"fan":
						add.call("fan", Transform3D(basis, at + Vector3(0, 2.45, 0)))
						var blades := Models.piece(level, "blades", at + inward * 0.06 + Vector3(0, 2.45, 0), yaw)
						var tw: Tween = blades.create_tween().set_loops()
						tw.tween_property(blades, "rotation:z", TAU, 2.6 + (_hash(x, y) % 3)).as_relative()
					"lamp_wall":
						add.call("lamp_wall", Transform3D(basis, at + Vector3(0, 2.35, 0)))
						if lights < 34:
							lights += 1
							var l := OmniLight3D.new()
							l.light_color = level.style["lamp"].lerp(Color(1.0, 0.55, 0.2), 0.35 if level.id != "ch4" else 0.0)
							l.light_energy = 0.75
							l.omni_range = 4.6
							l.omni_attenuation = 1.4
							l.light_volumetric_fog_energy = 2.0
							l.position = at + inward * 0.42 + Vector3(0, 2.3, 0)
							l.distance_fade_enabled = true
							l.distance_fade_begin = 28.0
							l.distance_fade_length = 8.0
							level.add_child(l)
					"deposit": add.call("deposit", Transform3D(basis, at + inward * 0.12 + Vector3(0, 3.35, 0)))
					"roots": add.call("roots", Transform3D(basis, at + Vector3(0, height - 0.25, 0)))
					"chain": add.call("chain", Transform3D(basis, at + inward * 0.3 + Vector3(0, height, 0)))
					_:
						add.call(pick, Transform3D(basis, at + Vector3(0, 1.9 if pick == "signplate" else 0.0, 0)))
			# Corner clutter in rooms only, so that corridors stay clear.
			if ch == "." and walls.size() == 2 and not near_mark and Vector2(walls[0] + walls[1]).length() > 1.0 and _hash(x, y, 5) % 4 != 0:
				var open := 0
				for d in DIRS:
					var n: Vector2i = c - walls[0] - walls[1] + d
					if level.cell(n.x, n.y) != "#":
						open += 1
				if open >= 3:
					var list: Array = t["floor_props"]
					var name: String = list[_hash(x, y, 9) % list.size()]
					var at: Vector3 = p + Vector3(walls[0].x + walls[1].x, 0, walls[0].y + walls[1].y) * 0.55
					var yaw := atan2(walls[0].x, walls[0].y)
					add.call(name, Transform3D(Basis(Vector3.UP, yaw), at))
					if name in ["crate", "barrel"]:
						add.call(name, Transform3D(Basis(Vector3.UP, yaw + 0.5).scaled(Vector3.ONE * 0.72), at + Vector3(-walls[0].x, 0, -walls[0].y) * 0.62))
					if name != "debris":
						level._collider(level.barrier_body, at + Vector3(0, 0.5, 0), Vector3(0.75, 1.0, 0.75))
			elif ch == "." and walls.size() >= 1 and not marked.has(c) and _hash(x, y, 11) % 13 == 0:
				var w: Vector2i = walls[0]
				add.call("debris", Transform3D(Basis(Vector3.UP, _hash(x, y) % 7).scaled(Vector3.ONE * 0.6), p + Vector3(w.x, 0, w.y) * 0.62))
			if ch == "." and not marked.has(c) and _hash(x, y, 13) % 17 == 0:
				add.call("drain", Transform3D(Basis(Vector3.UP, _hash(x, y) % 4 * PI / 2.0), p + Vector3(0, 0.002, 0)))
			_vault(level, t, c, marked, add)

	var stone := mat(t, "stone")
	var lower_mat := mat(t, "lower")
	var bank_mat := mat(t, "stone")
	if has_water:
		lower_mat = lower_mat.duplicate()
		lower_mat.set_shader_parameter("waterline", level.WATER_Y)
		bank_mat = bank_mat.duplicate()
		bank_mat.set_shader_parameter("waterline", level.WATER_Y)
	level._multi(level._box_mesh(Vector3(cell, 4.7 - 0.0, cell)), lower_mat, _offset(lower, Vector3(0, 0.85, 0)))
	level._multi(level._box_mesh(Vector3(cell, 0.66, 0.12)), bank_mat, banks, false)
	level._multi(level._box_mesh(Vector3(cell + 0.02, 0.07, 0.2)), bank_mat, copings, false)
	level._multi(level._box_mesh(Vector3(cell, wall_h - 3.2 - 1.5, cell)), mat(t, "upper"), upper)
	level._multi(level._box_mesh(Vector3(cell, 0.5, cell)), mat(t, "floor"), floors)
	var cm := mat(t, "ceil")
	level._multi(level._box_mesh(Vector3(cell, 0.5, cell)), cm, ceils, false)
	level._multi(level._box_mesh(Vector3(cell, DOME + 0.02, 0.2)), mat(t, "upper"), drums, false)
	_landmarks(level, tall)
	level._multi(level._cove_mesh(0.9), mat(t, "upper"), coves, false)
	level._multi(level._box_mesh(Vector3(cell, 0.22, 0.1)), stone, skirting, false)
	level._multi(level._box_mesh(Vector3(cell, 0.09, 0.07)), stone, trim, false)
	level._multi(level._box_mesh(Vector3(cell, 0.14, 0.12)), stone, cornice, false)
	for name in pieces:
		var override: Material = stone if name.begins_with("arch") or name == "column" else null
		level._multi(Models.mesh(name), override, pieces[name], name in ["column", "tank", "barrel", "crate", "lantern_post", "pipe_riser", "shelf"] or name.begins_with("arch"))

const DOME := 3.4

## Open floor well away from any wall: these cells get a raised vault, so halls feel like halls.
static func _tall_cells(level) -> Dictionary:
	var out := {}
	if not level.style["ceiling"]:
		return out
	for y in level.height:
		for x in level.width:
			var open := true
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if level.cell(x + dx, y + dy) in ["#", "c", "_"]:
						open = false
			if open and not _in_wing(level.id, Vector2i(x, y)):
				out[Vector2i(x, y)] = true
	return out

## Each raised hall gets a shaft of light from the street above; the largest gets the district's
## own landmark hanging overhead.
static func _landmarks(level, tall: Dictionary) -> void:
	var seen := {}
	var groups: Array = []
	for c in tall:
		if seen.has(c):
			continue
		var group: Array = [c]
		seen[c] = true
		var i := 0
		while i < group.size():
			for d in DIRS:
				var n: Vector2i = group[i] + d
				if tall.has(n) and not seen.has(n):
					seen[n] = true
					group.append(n)
			i += 1
		if group.size() >= 2:
			groups.append(group)
	groups.sort_custom(func(a, b): return a.size() > b.size())
	var top: float = level.HEIGHT + DOME
	var shaft_colour: Color = {"ch3": Color("ffd9a0"), "ch4": Color("eaffff"), "ch5": Color("6fe8d0")}.get(level.id, Color("bcd8ff"))
	var iron := M.flat(Color("2a2e31"), 0.45, 0.85)
	var brass := M.flat(Color("9a7434"), 0.35, 0.9)
	for g in mini(groups.size(), 4):
		var centre := Vector3.ZERO
		for c in groups[g]:
			centre += level.to_world(c)
		centre /= groups[g].size()
		# L-shaped halls put the average inside a wall: snap to the nearest open cell.
		var snap: Vector3 = level.to_world(groups[g][0])
		for c in groups[g]:
			if level.to_world(c).distance_to(centre) < snap.distance_to(centre):
				snap = level.to_world(c)
		centre = snap
		level.landmarks.append(centre)
		var l := SpotLight3D.new()
		l.position = centre + Vector3(0, top - 0.2, 0)
		l.rotation_degrees.x = -90.0
		l.light_color = shaft_colour
		l.light_energy = 5.0
		l.spot_range = top + 1.0
		l.spot_angle = 24.0
		l.light_volumetric_fog_energy = 4.0
		l.shadow_enabled = Settings.get_v("high_quality") and g < 2
		level.add_child(l)
		for i in 7:
			M.box(level, Vector3(0.09, 0.06, 1.9), iron, centre + Vector3(-0.9 + i * 0.3, top - 0.05, 0))
		M.ring(level, 1.05, 1.3, brass, centre + Vector3(0, top - 0.05, 0))
		if g > 0:
			continue
		var hub := M.node(level, centre + Vector3(0, top - 2.3, 0))
		match level.id:
			"ch1", "ch2":
				# A great sluice wheel, still turning.
				var wheel := M.node(hub)
				for side in [-0.3, 0.3]:
					M.ring(wheel, 1.35, 1.52, brass, Vector3(0, 0, side), Vector3(90, 0, 0))
					for i in 8:
						M.box(wheel, Vector3(0.09, 2.9, 0.09), iron, Vector3(0, 0, side), Vector3(0, 0, i * 22.5))
				for i in 16:
					var a := TAU * i / 16.0
					M.box(wheel, Vector3(0.45, 0.07, 0.75), iron, Vector3(cos(a) * 1.5, sin(a) * 1.5, 0), Vector3(0, 0, rad_to_deg(a)))
				M.cyl(hub, 0.14, 4.0, iron, Vector3.ZERO, Vector3(90, 0, 0))
				var tw := wheel.create_tween().set_loops()
				tw.tween_property(wheel, "rotation:z", TAU, 14.0).as_relative()
			"ch3":
				# Lantern strings left up from the last street festival anyone remembers.
				var warm := [Color("ffb347"), Color("ff6a4a"), Color("ffe08a")]
				for k in 3:
					for i in 9:
						var u := i / 8.0
						var at := Vector3(lerpf(-3.0, 3.0, u), 0.7 - sin(u * PI) * 0.8, -1.6 + k * 1.6)
						M.box(hub, Vector3(0.78, 0.015, 0.015), iron, at + Vector3(0, 0.2, 0))
						M.ball(hub, 0.13, M.flat(warm[(i + k) % 3], 0.4, 0.0, 2.2), at, Vector3(1, 1.35, 1))
			"ch4":
				# The separator column.
				M.cyl(hub, 0.85, 2.6, M.flat(Color(0.5, 0.95, 0.9, 0.22), 0.05, 0.3))
				M.cyl(hub, 0.55, 2.3, M.flat(Color("2fe0c8"), 0.1, 0.0, 1.4))
				for y in [-1.4, -0.45, 0.45, 1.4]:
					M.ring(hub, 0.86, 0.98, brass, Vector3(0, y, 0))
				M.cyl(hub, 0.2, 2.0, iron, Vector3(0, 1.8, 0))
			"ch5":
				# The drowned bell.
				M.cyl(hub, 1.1, 1.5, brass, Vector3(0, -0.2, 0), Vector3.ZERO, 0.5)
				M.ring(hub, 1.02, 1.22, brass, Vector3(0, -0.9, 0))
				M.ball(hub, 0.24, iron, Vector3(0, -1.05, 0))
				for x in [-0.4, 0.4]:
					M.cyl(hub, 0.05, 2.0, iron, Vector3(x, 1.4, 0))
				var tw := hub.create_tween().set_loops()
				tw.tween_property(hub, "rotation:z", 0.07, 3.0).set_trans(Tween.TRANS_SINE)
				tw.tween_property(hub, "rotation:z", -0.07, 3.0).set_trans(Tween.TRANS_SINE)

static func _offset(list: Array, by: Vector3) -> Array:
	var out: Array = []
	for t: Transform3D in list:
		out.append(Transform3D(t.basis, t.origin + by))
	return out

## Wing rooms keep their walls clear for gauges, lockers and sightlines.
static func _in_wing(id: String, c: Vector2i) -> bool:
	var layout: Dictionary = load("res://scripts/levels/Wings.gd").LAYOUT
	return layout.has(id) and layout[id]["rect"].grow(1).has_point(c)

## Brick ribs across corridors and pilasters along the walls of halls.
static func _vault(level, t: Dictionary, c: Vector2i, marked: Dictionary, add: Callable) -> void:
	var every: int = t["arch_every"]
	for axis in [Vector2i(1, 0), Vector2i(0, 1)]:
		var side: Vector2i = Vector2i(axis.y, axis.x)
		if level.cell(c.x - side.x, c.y - side.y) != "#":
			continue
		var along: int = c.x * axis.x + c.y * axis.y
		if along % every != 1:
			continue
		var span := 0
		var blocked := false
		while span < 5 and level.cell(c.x + side.x * span, c.y + side.y * span) != "#":
			var q: Vector2i = c + side * span
			blocked = blocked or marked.has(q) or level.cell(q.x, q.y) in ["c", "_"]
			span += 1
		var p: Vector3 = level.to_world(c)
		if span >= 1 and span <= 4:
			# A genuine passage continues on both sides of the rib.
			if not blocked and level.cell(c.x + axis.x, c.y + axis.y) != "#" and level.cell(c.x - axis.x, c.y - axis.y) != "#":
				var centre: Vector3 = p + Vector3(side.x, 0, side.y) * (span - 1) * level.CELL * 0.5
				add.call("arch%d" % (span * 2), Transform3D(Basis(Vector3.UP, PI / 2.0 if side.y != 0 else 0.0), centre))
		elif not marked.has(c) and not _in_wing(level.id, c):
			var yaw := atan2(-side.x, -side.y)
			add.call("column", Transform3D(Basis(Vector3.UP, yaw), p - Vector3(side.x, 0, side.y) * (level.CELL * 0.5 - 0.06)))

## Drifting dust and ceiling drips that follow the player.
static func atmosphere(level) -> Node3D:
	var rig := Node3D.new()
	level.add_child(rig)
	var dust := CPUParticles3D.new()
	dust.amount = 160
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(7, 1.8, 7)
	dust.position.y = 1.9
	dust.gravity = Vector3(0, -0.012, 0)
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.08
	dust.spread = 180.0
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var dm := StandardMaterial3D.new()
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(level.style["lamp"], 0.35)
	q.material = dm
	dust.mesh = q
	rig.add_child(dust)
	if level.id != "prologue":
		var drips := CPUParticles3D.new()
		drips.amount = 34
		drips.lifetime = 0.9
		drips.local_coords = false
		drips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		drips.emission_box_extents = Vector3(6, 0.05, 6)
		drips.position.y = 4.1
		drips.direction = Vector3.DOWN
		drips.initial_velocity_min = 0.5
		drips.initial_velocity_max = 1.0
		drips.gravity = Vector3(0, -9, 0)
		var dq := BoxMesh.new()
		dq.size = Vector3(0.008, 0.09, 0.008)
		var wm := StandardMaterial3D.new()
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.albedo_color = Color(0.6, 0.95, 0.95, 0.5)
		wm.roughness = 0.05
		dq.material = wm
		drips.mesh = dq
		rig.add_child(drips)
	return rig
