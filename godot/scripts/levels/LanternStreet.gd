extends "res://scripts/levels/SetPiece.gd"
## Interlude after Chapter 3: a drowned high street and a blind Listener. Sound is everything -
## water splashes, dry cobbles do not, and the old shop bells can be rung from across the road.

## Grid footprints (2 m cells) of the buildings. The gaps between them are alleys and the street.
const BUILDINGS := [
	Rect2i(0, 0, 5, 6), Rect2i(0, 8, 5, 8), Rect2i(0, 18, 5, 10),
	Rect2i(11, 0, 5, 9), Rect2i(11, 11, 5, 9), Rect2i(11, 22, 5, 6),
]
## Flooded stretches of street. Wading through them is loud.
const FLOODS := [Rect2(10, 41, 9, 4), Rect2(13, 29, 9, 4), Rect2(10, 17, 7, 4)]

var fuses := 0
var _wet_step := 0.0
var _bell_rings := {}          # bell id -> times rung: the Listener learns each cord

func build() -> void:
	next_chapter = "ch4"
	style["ambient"] = Color(0.24, 0.27, 0.42)
	style["ambient_energy"] = 1.4
	style["fog"] = Color(0.05, 0.05, 0.12)
	style["lamp"] = Color("ffb070")
	setup(16, 28)
	env.fog_density = 0.017
	start_yaw = 0.0
	mark("start", 7, 26)
	for r in BUILDINGS:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				grid[y][x] = "#"
				astar.set_point_solid(Vector2i(x, y), true)
	var cobble := stone("5b5560", "3b3742", "flag", true)
	slab(Vector3(16, -0.5, 28), Vector3(32, 1, 56), cobble)
	for w in [[Vector3(16, 7, -0.5), Vector3(32, 16, 1)], [Vector3(16, 7, 56.5), Vector3(32, 16, 1)], [Vector3(-0.5, 7, 28), Vector3(1, 16, 56)], [Vector3(32.5, 7, 28), Vector3(1, 16, 56)]]:
		slab(w[0], w[1], stone("2c2a38", "1d1b27", "brick"))
	slab(Vector3(16, 13.5, 28), Vector3(32, 0.6, 56), stone("17161f", "0f0e15", "brick"), false)
	var fronts := [["6e3b34", "55302c"], ["35505a", "2a3f47"], ["6b5a34", "54462a"], ["4a3c5c", "3a2f49"], ["3f5540", "324433"], ["5c4a3e", "483a31"]]
	for i in BUILDINGS.size():
		_house(BUILDINGS[i], fronts[i], i)
	for z in [10.0, 24.0, 38.0, 50.0]:
		_lanterns(z)
	for r in FLOODS:
		WaterBody.instance(self, WaterBody.rect(r.size), M.water(Vector2.ZERO, 0.7, false, true), Vector3(r.get_center().x, 0.05, r.get_center().y))
		_broken_kerb(r)
	# The dead tram that will take Morrow onward.
	var body := M.flat(Color("2c5a4e"), 0.35, 0.6)
	slab(Vector3(16, 1.7, 3.0), Vector3(7.0, 2.9, 3.0), body)
	slab(Vector3(16, 3.3, 3.0), Vector3(7.4, 0.3, 3.3), M.flat(Color("b88a3a"), 0.35, 0.9), false)
	for x in 5:
		M.box(self, Vector3(0.9, 1.0, 0.06), M.flat(Color("ffd890"), 0.3, 0.0, 0.5), Vector3(13.4 + x * 1.3, 2.2, 4.52))
	sign_at(Vector3(16, 4.1, 4.6), "LAST TRAM - QUIET PLANT", Color("ffc52f"), 40, false)
	for x in [-0.8, 0.8]:
		M.box(self, Vector3(0.1, 0.06, 50.0), M.flat(Color("55504a"), 0.3, 0.9), Vector3(16 + x, 0.04, 30))
	_fuse("fuse_bakery", Vector3(2.0, 0, 14.0), "the bakery alley")
	_fuse("fuse_chemist", Vector3(30.0, 0, 20.0), "the chemist's alley")
	_fuse("fuse_picture", Vector3(2.0, 0, 34.0), "the picture house alley")
	# Cords here, bells over there: pull one side of the street to draw it away from the other.
	_bell("bell_north", Vector3(21.4, 0, 14.0), Vector3(10.6, 4.0, 46.0))
	_bell("bell_mid", Vector3(10.6, 0, 28.0), Vector3(21.4, 4.0, 10.0))
	_bell("bell_south", Vector3(21.4, 0, 42.0), Vector3(10.6, 4.0, 12.0))
	interact("can_street", Vector3(20.0, 0, 50.0), "Pick up empty cans", func():
		Game.cans = mini(Game.cans + 3, 5)
		Game.select_tool("can")
		Sfx.play("pickup")
		UI.toast("Empty cans. Aim and use to throw - they make noise where they land."), {"cond": func(): return Game.cans == 0})
	Models.piece(self, "tool_can", Vector3(20.0, 0.15, 50.0), 0.0, Vector3.ONE * 2.0)
	sign_at(Vector3(20.0, 1.0, 50.0), "CANS", Color("ddd9c9"), 26)
	interact("exit", Vector3(16, 0, 5.2), "Fit the three fuses and start the tram", func():
		Sfx.play("sluice")
		UI.director.play(self, [
			{"cam": Vector3(21, 1.4, 11), "cam_to": Vector3(20, 3.2, 14), "look": Vector3(16, 2.0, 3.0), "fov": 55.0, "time": 4.5,
				"text": "The tram shudders, lights one window at a time, and remembers its route.", "do": func(): Sfx.play("bell")},
			Scenes.morrow(self, "Somebody down that street was still listening for the last one.", "think", "sad"),
		], finish), {"radius": 2.0, "cond": func(): return _count() == 3})
	interact("exit_locked", Vector3(16, 0, 5.2), "Try the tram controls", func():
		UI.say([["Morrow", "No power. Three fuse sockets, all empty. Shops keep spares."]]), {"radius": 2.0, "cond": func(): return _count() < 3})
	# Loaded on the far end of the street, well away from the arrival point.
	spawn("listener", [Vector3(16, 0, 9), Vector3(16, 0, 25), Vector3(20, 0, 39), Vector3(13, 0, 39), Vector3(16, 0, 25)])

## Heaved cobbles round each puddle so the edge is ragged, not ruled.
func _broken_kerb(r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 7 + r.position.y)
	var mat := stone("5b5560", "3b3742", "flag", true)
	var along := 0.0
	var total := 2.0 * (r.size.x + r.size.y)
	while along < total:
		var p: Vector2
		if along < r.size.x:
			p = r.position + Vector2(along, 0)
		elif along < r.size.x + r.size.y:
			p = r.position + Vector2(r.size.x, along - r.size.x)
		elif along < 2.0 * r.size.x + r.size.y:
			p = r.end - Vector2(along - r.size.x - r.size.y, 0)
		else:
			p = r.position + Vector2(0, total - along)
		var w := rng.randf_range(0.3, 0.95)
		slab(Vector3(p.x + rng.randf_range(-0.2, 0.2), 0.02, p.y + rng.randf_range(-0.2, 0.2)), Vector3(w, 0.09, rng.randf_range(0.3, 0.8)), mat, false, Basis(Vector3.UP, rng.randf() * TAU))
		along += w * 0.7

func _house(r: Rect2i, colours: Array, index: int) -> void:
	var c := Vector3((r.position.x + r.size.x / 2.0) * CELL, 0, (r.position.y + r.size.y / 2.0) * CELL)
	var size := Vector3(r.size.x * CELL, 10.0 + (index % 3), r.size.y * CELL)
	slab(c + Vector3(0, size.y / 2.0, 0), size, stone(colours[0], colours[1], "brick"))
	slab(c + Vector3(0, size.y + 0.15, 0), size + Vector3(0.5, 0.3 - size.y, 0.5), stone("6c6660", "55504b"), false)
	# Street front: shop window, awning, upper windows (a few still lit) and a name board.
	var face := 1.0 if r.position.x == 0 else -1.0
	var x := c.x + face * (size.x / 2.0 + 0.04)
	var wood := M.flat(Color(colours[1]).lightened(0.15), 0.5, 0.1)
	var n := int(size.z / 3.2)
	for i in n:
		var z := c.z - size.z / 2.0 + (i + 0.5) * size.z / n
		for floor_i in 2:
			var lit := (index * 7 + i * 3 + floor_i) % 5 == 0
			M.box(self, Vector3(0.08, 1.5, 1.1), M.flat(Color("ffcc7a"), 0.4, 0.0, 1.1) if lit else M.flat(Color("10141c"), 0.08, 0.6), Vector3(x, 4.8 + floor_i * 2.8, z))
			for off in [-0.62, 0.0, 0.62]:
				M.box(self, Vector3(0.14, 1.65, 0.09), wood, Vector3(x, 4.8 + floor_i * 2.8, z + off))
			M.box(self, Vector3(0.24, 0.14, 1.45), wood, Vector3(x, 3.98 + floor_i * 2.8, z))
		M.box(self, Vector3(0.08, 1.7, 2.2), M.flat(Color("0d1117"), 0.05, 0.7), Vector3(x, 1.35, z))
		M.box(self, Vector3(0.16, 2.0, 0.14), wood, Vector3(x, 1.2, z - 1.2))
		M.box(self, Vector3(1.1, 0.07, 2.5), M.flat(Color(colours[0]).lightened(0.2), 0.8), Vector3(x + face * 0.5, 2.7, z), Vector3(0, 0, -face * 17))
	var names := ["BELL & DAUGHTER BAKERY", "PICTURE HOUSE", "WREN'S WIRELESS", "THE CHEMIST", "LANTERN TAILORS", "VALE & SONS, CLERKS"]
	var s := sign_at(Vector3(x + face * 0.06, 3.3, c.z), names[index], Color("e8d9a8"), 44, false)
	s.rotation.y = face * PI / 2.0

func _lanterns(z: float) -> void:
	var cols := [Color("ffb347"), Color("ff6a4a"), Color("ffe08a")]
	for i in 11:
		var u := i / 10.0
		var p := Vector3(lerpf(10.2, 21.8, u), 6.4 - sin(u * PI) * 0.9, z)
		M.box(self, Vector3(1.2, 0.015, 0.015), M.flat(Color("15131a"), 0.8), p + Vector3(0, 0.22, 0))
		M.ball(self, 0.15, M.flat(cols[(i + int(z)) % 3], 0.4, 0.0, 1.8), p, Vector3(1, 1.3, 1))
	lamp(Vector3(16, 6.0, z), 2.0, Color("ff9a5a"), false, 13.0)

func _fuse(flag: String, p: Vector3, where: String) -> void:
	var n := M.node(self, p)
	Models.piece(n, "junction", Vector3(0, 1.0, 0), 0.0, Vector3.ONE * 1.3)
	var glow := M.ball(n, 0.12, M.flat(Color("7ffff0"), 0.2, 0.0, 3.0), Vector3(0, 1.45, 0))
	lamp(p + Vector3(0, 2.8, 0), 0.7, Color("8ad8ff"), false, 6.0)
	n.set_meta("glow", glow)
	set_meta(flag, n)
	interact(flag, p, "Take the tram fuse", func():
		Sfx.play("pickup")
		stage(flag, false)
		main.checkpoint()
		UI.toast(Loc.translate("Fuse from %s. (%d/3)") % [Loc.translate(where), _count()]), {"radius": 1.7, "hold": 0.8, "cond": func(): return not Game.has(flag)})

## The Listener learns a bell. The first ring carries across the street; the same cord
## again carries less far, and a third time barely at all - ring a different shop.
func bell_rings(iid: String) -> int:
	return int(_bell_rings.get(iid, 0))

func bell_radius(iid: String) -> float:
	return [60.0, 26.0, 10.0][mini(bell_rings(iid), 2)]

func bell_cooldown(iid: String) -> float:
	return [9.0, 14.0, 20.0][mini(bell_rings(iid), 2)]

func _bell(iid: String, cord: Vector3, at: Vector3) -> void:
	var brass := M.flat(Color("b88a3a"), 0.25, 0.95)
	M.cyl(self, 0.012, 3.0, M.flat(Color("8c1a12"), 0.6), cord + Vector3(0, 2.6, 0))
	M.ball(self, 0.11, brass, cord + Vector3(0, 1.1, 0))
	var bell := M.cyl(self, 0.34, 0.45, brass, at, Vector3.ZERO, 0.12)
	sign_at(cord + Vector3(0, 1.75, 0), "BELL CORD", Color("ffc52f"), 24)
	var ready_at := [0.0]
	interact(iid, cord, "Pull the bell cord (rings across the street)", func():
		var heard := bell_rings(iid)
		var radius := bell_radius(iid)
		ready_at[0] = _time + bell_cooldown(iid)
		_bell_rings[iid] = heard + 1
		Sfx.play_at(self, at, "bell", 8.0, 60.0)
		UI.caption("a shop bell rings across the street")
		if heard == 1:
			UI.caption("it turns, slower this time - it has heard that bell before")
		elif heard >= 2:
			UI.caption("the same bell again; it barely turns")
		var tw := bell.create_tween().set_loops(5)
		tw.tween_property(bell, "rotation:z", 0.5, 0.15)
		tw.tween_property(bell, "rotation:z", -0.5, 0.15)
		Game.make_noise(Vector3(at.x, 0, at.z), radius), {"radius": 1.6, "cond": func(): return _time >= ready_at[0]})

func _count() -> int:
	return int(Game.has("fuse_bakery")) + int(Game.has("fuse_chemist")) + int(Game.has("fuse_picture"))

func water_surface(p: Vector3) -> float:
	for r in FLOODS:
		if r.has_point(Vector2(p.x, p.z)):
			return 0.05
	return -1000.0

## The nearest fuse Morrow has not taken yet (or the tram, once all three are fitted).
func _fuse_target() -> Vector3:
	if _count() == 3:
		return Vector3(16, 0, 5)
	var best: Vector3 = Vector3.INF
	var best_d := INF
	for f in ["fuse_bakery", "fuse_chemist", "fuse_picture"]:
		if Game.has(f):
			continue
		var p: Vector3 = get_meta(f).global_position
		var d := 0.0 if player == null else p.distance_to(player.global_position)
		if best == Vector3.INF or d < best_d:
			best = p
			best_d = d
	return best

func refresh() -> void:
	for f in ["fuse_bakery", "fuse_chemist", "fuse_picture"]:
		get_meta(f).get_meta("glow").visible = not Game.has(f)
	objective(Loc.translate("Find the 3 tram fuses (%d/3). It is blind but hears everything — stay quiet.") % _count(), _fuse_target())

func intro() -> void:
	UI.director.play(self, opening())

func opening() -> Array:
	var thing: Node3D = enemies[0]
	return [
		{"cam": Vector3(12.0, 8.5, 54), "cam_to": Vector3(14.0, 5.0, 46), "look": Vector3(16, 3.0, 24), "look_to": Vector3(16, 1.5, 12), "fov": 66.0, "time": 6.5,
			"text": "Lantern Street. The festival lamps are still up. Somebody has been keeping them lit."},
		{"through": true, "cam": thing.position + Vector3(2.2, 1.0, 4.0), "cam_to": thing.position + Vector3(1.2, 1.8, 3.0), "look": thing.position + Vector3(0, 1.8, 0), "fov": 45.0,
			"text": "It has no eyes. It stops, turns its whole head, and waits for the street to make a sound."},
		Scenes.dot(self, "Stay out of the standing water, and walk. If you must make a noise, make it somewhere you aren't - the shop bells still work.", "explain", "worried"),
		Scenes.morrow(self, "A distraction with a brass clapper. Civilised.", "nod", "worried"),
	]

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or UI.directing() or player.mode != "body":
		return
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	if v > 0.4 and water_surface(player.global_position) > -50.0:
		_wet_step -= delta * v
		if _wet_step <= 0.0:
			_wet_step = 1.0
			Sfx.play("splash", -14.0 if player.crouching else -7.0, randf_range(1.0, 1.3))
			water_fx.splash(Vector3(player.global_position.x, 0.06, player.global_position.z), 0.5)
			Game.make_noise(player.global_position, 4.0 if player.crouching else 11.0)
