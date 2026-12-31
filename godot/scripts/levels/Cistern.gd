extends "res://scripts/levels/SetPiece.gd"
## Interlude after Chapter 2: the Great Cistern. The water level is the puzzle: pontoons ride it,
## a causeway hides beneath it, and something was left at the very bottom.

const LOW := 0.55
const MID := 1.75
const HIGH := 2.9
const DECK := 3.3
const LEVELS := [LOW, MID, HIGH]
const NAMES := ["LOW", "HALF", "FULL"]

var _target := MID
var _pontoons: Array = []
var _barriers: Array = []   # [shape, pontoon group]
var _gauge: Array = []
var _rumble := 0.0

func build() -> void:
	next_chapter = "ch3"
	style["ambient"] = Color(0.26, 0.44, 0.5)
	style["ambient_energy"] = 1.25
	style["fog"] = Color(0.02, 0.11, 0.14)
	style["lamp"] = Color("9fe8ff")
	setup(24, 24)
	start_height = DECK
	env.fog_density = 0.011
	env.volumetric_fog_density = 0.014
	start_yaw = 0.0
	mark("start", 11, 20)
	var rock := stone("66766f", "475650")
	var deck := stone("8a8064", "635b47", "flag", true)
	var brick := stone("3f5a56", "2c403e", "brick")
	var iron := M.flat(Color("3b4146"), 0.45, 0.8)
	# The basin, its walls and a forest of columns under brick arches.
	slab(Vector3(23, -0.5, 22), Vector3(46, 1, 46), stone("3c4a46", "2b3634", "flag", true))
	for w in [[Vector3(23, 8, -1), Vector3(48, 18, 2)], [Vector3(23, 8, 45), Vector3(48, 18, 2)], [Vector3(-1, 8, 22), Vector3(2, 18, 48)], [Vector3(47, 8, 22), Vector3(2, 18, 48)]]:
		slab(w[0], w[1], brick)
	for x in [6.0, 16.0, 30.0, 40.0]:
		for z in [6.0, 15.0, 34.0]:
			pillar(Vector3(x, 0, z), 0.8, 11.0, rock)
			_arch(Vector3(x, 8.0, z), rock)
	slab(Vector3(23, 14.0, 22), Vector3(46, 0.6, 46), stone("2a3432", "1c2423", "brick"), false)
	# Light falls through two street gratings far overhead.
	for p in [Vector3(23, 12.5, 25), Vector3(10, 12.5, 24), Vector3(23, 12.5, 4)]:
		var l := SpotLight3D.new()
		l.position = p
		l.rotation_degrees = Vector3(-90, 0, 0)
		l.light_color = Color("cdeaff")
		l.light_energy = 9.0
		l.spot_range = 16.0
		l.spot_angle = 30.0
		l.light_volumetric_fog_energy = 3.0
		l.shadow_enabled = true
		add_child(l)
		for i in 5:
			M.box(self, Vector3(0.12, 0.1, 2.2), iron, p + Vector3(-0.8 + i * 0.4, 0.9, 0))
	# South balcony (arrival), centre island, west island and the north gate balcony.
	_island(Vector3(23, DECK, 40), Vector2(10, 6), deck, rock)
	_island(Vector3(23, DECK, 25), Vector2(7, 6), deck, rock)
	_island(Vector3(9, DECK, 25), Vector2(6, 6), deck, rock)
	_island(Vector3(9, DECK, 5), Vector2(8, 6), deck, rock)
	ramp(Vector3(13, DECK, 5), Vector3(20, DECK, 5), 2.4, deck)
	_island(Vector3(23, DECK, 5), Vector2(6, 6), deck, rock)
	for r in [[18.0, 43.0, 28.0, 43.0], [18.0, 37.0, 18.0, 43.0], [28.0, 37.0, 28.0, 43.0], [18.0, 37.0, 21.7, 37.0], [24.3, 37.0, 28.0, 37.0],
		[26.5, 22.0, 26.5, 28.0], [19.5, 22.0, 26.5, 22.0], [19.5, 28.0, 21.7, 28.0], [24.3, 28.0, 26.5, 28.0],
		[6.0, 22.0, 6.0, 28.0], [6.0, 28.0, 12.0, 28.0]]:
		rail(Vector3(r[0], DECK, r[1]), Vector3(r[2], DECK, r[3]))
	# Sunken causeway between the two islands, with a ramp at each end.
	ramp(Vector3(19.5, DECK, 24.0), Vector3(16.5, 1.2, 24.0), 2.0, deck)
	ramp(Vector3(12.0, DECK, 24.0), Vector3(15.0, 1.2, 24.0), 2.0, deck)
	slab(Vector3(15.75, 1.05, 24.0), Vector3(1.5, 0.3, 2.0), deck)
	sign_at(Vector3(15.75, 3.6, 22.8), "SUNKEN CAUSEWAY", Color("7ad7ff"), 30)
	# A spur descends to the drowned floor and the workers' memorial.
	ramp(Vector3(15.75, 1.2, 25.0), Vector3(15.75, 0.0, 28.5), 2.0, deck)
	_memorial(Vector3(15.5, 0, 33.0))
	# Pontoon chains: south balcony to centre, and west island to north.
	_chain(Vector3(23, 0, 37), Vector3(23, 0, 28), 3, 0)
	_chain(Vector3(9, 0, 22), Vector3(9, 0, 8), 4, 1)
	for p in [Vector2(20, 33), Vector2(27, 31), Vector2(5, 15), Vector2(33, 24), Vector2(36, 40), Vector2(14, 10)]:
		floater(Vector3(p.x, 0, p.y), "barrel" if int(p.x) % 2 == 0 else "crate", 0.75)
	make_water(Vector2(23, 22), Vector2(46, 44), MID)
	door(Vector3(23, DECK, 2.2), PI, "OLD CITY DRAINS")
	_wheel("fill_south", Vector3(26.5, DECK, 38.0), 2, "Open the filling sluice (raise the water)")
	_wheel("drain_mid", Vector3(20.5, DECK, 22.8), 1, "Set the centre sluice to HALF")
	_wheel("low_mid", Vector3(25.5, DECK, 22.8), 0, "Open the deep drain (lower the water)")
	_wheel("fill_west", Vector3(7.0, DECK, 26.8), 2, "Open the west sluice (raise the water)")
	for i in 3:
		var p := Vector3(20.0 + i * 0.5, DECK + 1.2 + i * 0.45, 37.2)
		_gauge.append(M.box(self, Vector3(0.22, 0.16, 0.06), M.flat(Color("3fe0c8"), 0.3, 0.0, 1.2), p))
	for p in [Vector3(19, DECK + 3.0, 42), Vector3(26, DECK + 3.0, 23), Vector3(7, DECK + 3.0, 23), Vector3(7, DECK + 3.0, 4), Vector3(25, DECK + 3.0, 7), Vector3(15.5, 4.2, 31)]:
		lamp(p, 2.6, Color("ffc97a"), false, 12.0)
	interact("exit", Vector3(23, DECK, 3.2), "Go through to the Old City Drains", finish,
		{"radius": 1.8, "cond": func(): return player.global_position.y > DECK - 0.6})
	trigger(Vector3(23, 0, 25), 3.0, func():
		main.checkpoint()
		UI.say([["Morrow", "Somebody built a cathedral and then filled it with runoff."], ["Dot", "The causeway to the west island is under there somewhere. Water doesn't have to be where you left it."]]),
		"i2_centre", func(): return player.global_position.y > DECK - 0.6)
	trigger(Vector3(9, 0, 25), 2.5, func(): main.checkpoint(), "i2_west", func(): return player.global_position.y > DECK - 0.6)

func _arch(p: Vector3, mat: Material) -> void:
	for axis in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		for side in [-1.0, 1.0]:
			for i in 6:
				var a := PI / 2.0 * (i + 0.5) / 6.0
				var out: Vector3 = axis * side
				var c: Vector3 = p + out * (4.8 * (1.0 - cos(a))) + Vector3(0, 3.4 * sin(a), 0)
				var tangent := (out * sin(a) + Vector3(0, cos(a) * 0.71, 0)).normalized()
				var r := Vector3.UP.cross(out).normalized()
				slab(c, Vector3(0.75, 0.55, 1.35), mat, false, Basis(r, tangent.cross(r).normalized(), tangent))

func _island(top: Vector3, size: Vector2, deck: Material, rock: Material) -> void:
	slab(top + Vector3(0, -0.2, 0), Vector3(size.x, 0.4, size.y), deck)
	slab(top + Vector3(0, -0.55, 0), Vector3(size.x + 0.3, 0.3, size.y + 0.3), rock, false)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			pillar(Vector3(top.x + x * (size.x / 2.0 - 0.6), 0, top.z + z * (size.y / 2.0 - 0.6)), 0.3, DECK - 0.4, rock, false)

func _chain(from: Vector3, to: Vector3, count: int, group: int) -> void:
	var dir := (to - from).normalized()
	var length := from.distance_to(to) / count
	var wood := M.surface("plank", Color("6b4a28"), Color("4a3320"), 0.5, {"grime": 0.6})
	var iron := M.flat(Color("2d3033"), 0.45, 0.8)
	for i in count:
		var body := AnimatableBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.sync_to_physics = false
		add_child(body)
		var size := Vector3(2.4, 0.4, length - 0.08)
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		s.shape = b
		body.add_child(s)
		M.box(body, size, wood)
		for x in [-1.05, 1.05]:
			M.cyl(body, 0.3, length - 0.2, iron, Vector3(x, -0.25, 0), Vector3(90, 0, 0))
		body.position = from + dir * (length * (i + 0.5)) + Vector3(0, MID, 0)
		_pontoons.append(body)
	# While the pontoons ride low, the gap is closed so Morrow cannot strand himself.
	for end in [from, to]:
		var s := _collider(barrier_body, end + Vector3(0, DECK + 0.7, 0), Vector3(2.6, 1.4, 0.15))
		var chain := M.box(self, Vector3(2.5, 0.06, 0.06), M.flat(Color("c7352b"), 0.4, 0.4, 0.8), end + Vector3(0, DECK + 0.85, 0))
		_barriers.append([s, chain, group])

func _memorial(p: Vector3) -> void:
	var rock := stone("9a9684", "7d796a")
	slab(p + Vector3(0, 1.0, 1.2), Vector3(3.4, 2.0, 0.4), rock)
	slab(p + Vector3(0, 2.1, 1.2), Vector3(3.8, 0.2, 0.6), rock, false)
	sign_at(p + Vector3(0, 1.45, 0.95), "THE NIGHT CREW\nWHO KEPT THE DOORS SHUT", Color("e8dfc4"), 30, false).rotation.y = PI
	for i in 5:
		M.cyl(self, 0.03, 0.16, M.flat(Color("ffd27a"), 0.3, 0.0, 3.0), p + Vector3(-1.2 + i * 0.6, 0.1, 0.8))
	interact("memorial", p + Vector3(0, 0, 0.3), "Read the drowned memorial", func():
		Game.add_echo("The Night Crew", "Seven names on a drowned wall. The fourth is M. BELL. Beneath it, scratched later: 'He went back. - D.W.'")
		stage("i2_memorial")
		UI.director.play(self, [
			{"cam": p + Vector3(1.6, 1.2, -1.8), "cam_to": p + Vector3(0.5, 1.4, -1.4), "look": p + Vector3(0, 1.3, 1.0), "fov": 40.0,
				"text": "Seven names. The fourth is M. BELL. Beneath it, scratched in later: 'He went back.'"},
			Scenes.morrow(self, "Dot. There's a wall down here with my name on it.", "slump", "sad"),
			Scenes.dot(self, "...You weren't supposed to have to read that on your own. Come up when you're ready. I'll be on the line.", "chest", "sad", true),
		]), {"radius": 2.0, "cond": func(): return player.global_position.y < 1.0})

func _wheel(iid: String, p: Vector3, to_level: int, prompt: String) -> void:
	var n := M.node(self, p)
	Models.piece(n, "valve_body")
	var w := M.node(n, Vector3(0, 1.0, -0.56))
	Models.piece(w, "valve_handle")
	sign_at(p + Vector3(0, 1.85, 0), "SLUICE -> " + NAMES[to_level], Color("ffc52f"), 28)
	interact(iid, p + Vector3(0, 0, -0.5), prompt, func():
		Sfx.play("valve")
		Sfx.play("gate", -6.0)
		create_tween().tween_property(w, "rotation:z", w.rotation.z + TAU * 2.0, 1.6)
		set_level(to_level), {"hold": 0.6, "radius": 1.6, "cond": func(): return int(Game.flags.get("i2_water", 1)) != to_level and absf(player.global_position.y - DECK) < 1.0})

func set_level(i: int) -> void:
	Game.flags["i2_water"] = i
	_target = LEVELS[i]
	_rumble = 0.0
	UI.toast(Loc.translate("The sluice grinds. The water begins to move: %s.") % Loc.translate(NAMES[i]))
	main.checkpoint()

func refresh() -> void:
	_target = LEVELS[int(Game.flags.get("i2_water", 1))]
	objective("Cross the Great Cistern to the Old City Drains.", Vector3(23, DECK, 3))

func begin() -> void:
	super()
	_target = LEVELS[int(Game.flags.get("i2_water", 1))]
	set_water(_target)

func intro() -> void:
	UI.director.play(self, opening())

func opening() -> Array:
	return [
		{"cam": Vector3(39, 11.0, 42), "cam_to": Vector3(32, 7.0, 40), "look": Vector3(16, 2.0, 14), "look_to": Vector3(22, 2.5, 10), "fov": 68.0, "time": 7.0,
			"text": "The Great Cistern. It held a week of the city's water, once. It holds rather more than that now."},
		{"cam": Vector3(30, 5.0, 34), "cam_to": Vector3(28, 4.6, 31), "look": Vector3(22, 2.0, 30), "fov": 55.0,
			"text": "The pontoons ride whatever height the water is given."},
		Scenes.dot(self, "Sluice wheels set the level. Fill it to float a bridge. Drain it to find what it's sitting on.", "explain"),
		Scenes.morrow(self, "And if I drain all of it?", "think", "worried"),
		Scenes.dot(self, "Then you'll see the bottom. Some people would rather you didn't.", "fold", "sad", true),
	]

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or UI.directing():
		return
	if not is_equal_approx(water_y, _target):
		set_water(move_toward(water_y, _target, 0.32 * delta))
		_rumble -= delta
		if _rumble <= 0.0:
			_rumble = 1.1
			Sfx.play("sluice", -10.0)
			UI.caption("water moving through sluices")
			water_fx.ripple(player.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 1.0)
	for b in _pontoons:
		b.position.y = water_y + 0.2
	var flush := absf(water_y - HIGH) < 0.02
	for e in _barriers:
		e[0].disabled = flush
		e[1].visible = not flush
	for i in 3:
		_gauge[i].visible = water_y >= LEVELS[i] - 0.05
	if _target == LOW and absf(water_y - LOW) < 0.02 and not Game.has("i2_low_seen"):
		Game.set_flag("i2_low_seen")
		UI.caption("the basin gives up its bottom: wet stone, and names")
	if submerged():
		water_fx.splash(Vector3(player.global_position.x, water_y, player.global_position.z), 2.0)
		var p := Vector3(23, DECK, 40)
		if Game.has("i2_west"):
			p = Vector3(9, DECK, 25)
		elif Game.has("i2_centre"):
			p = Vector3(23, DECK, 25)
		player.teleport(p, 0.0)
		UI.toast("Too deep. Morrow drags himself back onto stone.")
