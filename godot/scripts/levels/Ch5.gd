extends "res://scripts/world/Level.gd"
## The Thing Beneath the City: memory chambers, the timeline, three tasks over black water.

const CHAMBERS := [
	["alarm", "THE ALARM", "Red lamps. A tall living man shouting down a corridor: 'Everyone out. Leave the coats. Out.'"],
	["choice", "THE CHOICE", "Vale, younger, pale: 'If it stops now, everything comes back at once. Keep it running, Bell. Please.'"],
	["truth", "THE TRUTH", "A hand on the great lever. 'Then I stop it from inside.' The door seals behind him. The city sleeps through it."],
]

var _ladder_gate: Node3D
var _bridge1: Node3D
var _bridge2: Node3D
var _big: Node3D

func build() -> void:
	style["ceiling"] = false
	style["ambient"] = Color(0.3, 0.46, 0.5)
	style["ambient_energy"] = 1.1
	style["lamp"] = Color("bfe8d0")
	style["fog"] = Color(0.0, 0.05, 0.06)
	style["lamp_energy"] = 2.4
	start_yaw = -PI / 2.0
	init_grid(34, 20, "_")
	room(1, 9, 5, 3)               # landing
	room(6, 9, 5, 2)
	room(11, 7, 7, 6)              # hub
	room(13, 4, 2, 3)
	room(11, 1, 6, 3)              # chamber 1
	room(13, 13, 2, 3)
	room(11, 16, 6, 3)             # chamber 2
	room(18, 7, 4, 2)
	room(21, 4, 5, 4)              # chamber 3
	room(8, 11, 2, 3)
	room(5, 14, 5, 4)              # quiet pool
	room(6, 15, 3, 2, "~")
	room(18, 11, 4, 2)
	room(24, 10, 3, 5)             # task platform
	room(27, 14, 3, 1, "c")        # duct over the void
	room(25, 15, 2, 1)             # ladder gate
	room(24, 16, 4, 3)
	room(30, 16, 3, 3)             # console platform
	mark("start", 2, 10)
	mark("station", 1, 9)
	mark("alarm", 12, 2)
	mark("choice", 12, 17)
	mark("truth", 23, 5)
	mark("pool", 7, 16)
	mark("timeline", 15, 9)
	mark("valve", 20, 11)
	mark("port", 26, 14)
	mark("duct", 27, 14)
	mark("switch", 29, 14)
	mark("seal", 27, 17)
	mark("console", 31, 17)
	mark("horse", 11, 1)
	mark("watch", 25, 4)
	mark("letter", 5, 17)
	mark("job", 17, 12)
	mark("tape", 16, 16)
	mark("tape2", 27, 18)
	mark("pip", 13, 8)
	bake()

	var lamp_cells := [Vector2i(3, 10), Vector2i(8, 9), Vector2i(12, 7), Vector2i(17, 12), Vector2i(13, 2), Vector2i(13, 17), Vector2i(23, 6), Vector2i(19, 8), Vector2i(7, 15), Vector2i(20, 11), Vector2i(25, 12), Vector2i(25, 17), Vector2i(31, 17)]
	for i in lamp_cells.size():
		var p := to_world(lamp_cells[i], 3.3)
		lamp(p, -1.0, null, i % 2 == 0)
		M.cyl(self, 0.015, 24.0, M.flat(Color("111111"), 0.5), p + Vector3(0, 12.2, 0))
	_dressing()
	station("station")

	for ch in CHAMBERS:
		var key: String = ch[0]
		var p := pos(key)
		var tag := M.node(self, p + Vector3(0, 1.0, 0))
		M.box(tag, Vector3(0.4, 0.55, 0.04), M.flat(Color("ffc52f"), 0.3, 0.6, 0.8))
		sign_at(p + Vector3(0, 2.1, 0), ch[1], Color("ffc52f"), 40)
		tag.visible = not Game.has("tag_" + key)
		interact("tag_" + key, p, "Take the maintenance tag: " + ch[1], func():
			tag.visible = false
			Sfx.play("whisper")
			surge(2.0)
			Game.add_echo("Final Day - " + ch[1], ch[2])
			stage("tag_" + key)
			UI.say([["", ch[2]]]), {"cond": func(): return not Game.has("tag_" + key)})

	var tl := pos("timeline")
	M.cyl(self, 0.7, 0.9, M.flat(Color("5b5348"), 0.3, 0.85), tl + Vector3(0, 0.45, 0))
	M.box(self, Vector3(1.4, 0.08, 0.6), M.flat(Color("eee4c8"), 0.5, 0.0, 0.3), tl + Vector3(0, 0.95, 0))
	_collider(world_body, tl + Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 1.2))
	interact("timeline", tl, "Reconstruct the day on the timeline", func():
		if Game.has("tag_alarm") and Game.has("tag_choice") and Game.has("tag_truth"):
			UI.menus.timeline_panel(_timeline_done)
		else:
			UI.say([["Morrow", "Three slots. I've got %d of the tags." % (int(Game.has("tag_alarm")) + int(Game.has("tag_choice")) + int(Game.has("tag_truth")))]]),
		{"radius": 2.4, "cond": func(): return not Game.has("timeline")})

	var pl := pos("pool")
	M.ring(self, 1.0, 1.2, M.flat(Color("3fe0c8"), 0.2, 0.3, 1.0), pl + Vector3(0, 0.2, 0))
	interact("pool", pl, "Listen at the quiet pool (optional)", _pool, {"radius": 2.4})

	_bridge1 = gate("bridge1", [Vector2i(22, 11), Vector2i(22, 12), Vector2i(23, 11), Vector2i(23, 12)], "bridge")
	valve("valve", "valve", "WALKWAY VALVE", func():
		stage("walkway")
		UI.say([["", "Task one of three done. The walkway rises out of the black water."]]),
		func(): return Game.has("timeline") and not Game.has("walkway"))

	_ladder_gate = gate("ladder", [Vector2i(25, 15), Vector2i(26, 15)], "bars")
	port("duct", "port", "duct", func(): return not Game.has("ladder_open"))
	var sw := pos("switch")
	M.box(self, Vector3(0.3, 0.35, 0.1), M.flat(Color("ffc52f"), 0.3, 0.4, 0.8), sw + Vector3(0.8, 0.3, 0))
	interact("release", sw, "Release the locked ladder", func():
		Sfx.play("clank")
		player.exit_hand()
		stage("ladder_open")
		UI.say([["", "Task two of three done. The ladder swings free."]]),
		{"body": false, "hand": true, "radius": 1.4, "cond": func(): return not Game.has("ladder_open")})

	_bridge2 = gate("bridge2", [Vector2i(28, 16), Vector2i(28, 17), Vector2i(29, 16), Vector2i(29, 17)], "bridge")
	var sp := pos("seal") + Vector3(0.7, 0.6, 0)
	M.cyl(self, 0.3, 5.0, M.flat(Color("594a2c"), 0.3, 0.85), sp + Vector3(0.35, 0.8, 0))
	crack("dry_route", sp, "RUPTURED PIPE", func():
		UI.say([["", "Task three of three done. With the rupture sealed, the dry route drains clear."]]),
		func(): return Game.has("ladder_open"))

	var cp := pos("console")
	Models.piece(self, "console", cp + Vector3(0.6, 0, 0), PI / 2.0)
	interact("console", cp, "Reach the central console", func(): main.next_level("ch6"),
		{"radius": 2.4, "cond": func(): return Game.has("dry_route")})

	collectible("horse", "horse")
	collectible("watch", "watch")
	collectible("letter", "letter")
	tape("tape")
	tape("tape2")
	job("reservoir_lamp", "job", "Repair the reservoir lamp", func():
		lamp(pos("job") + Vector3(0, 3.2, 0), 3.0))
	if "reservoir_lamp" in Game.jobs:
		lamp(pos("job") + Vector3(0, 3.2, 0), 3.0)
	pip_spot(pos("pip"))
	spawn("knuckler", [Vector3(25.0, 0, 33.0), Vector3(31.0, 0, 37.0)])
	spawn("knuckler", [Vector3(31.0, 0, 33.0), Vector3(25.0, 0, 37.0)])
	spawn("listener", [Vector3(33.0, 0, 17.0), Vector3(33.0, 0, 23.0), Vector3(25.0, 0, 23.0), Vector3(25.0, 0, 17.0)], Vector3(5.0, 0, 21.0))
	spawn("ragpicker", [Vector3(51.0, 0, 11.0), Vector3(45.0, 0, 15.0), Vector3(39.0, 0, 15.0)])

func _dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var door := M.flat(Color("23515a"), 0.3, 0.4)
	var frame := M.masonry(Color("8a5a16"), Color("17191a"), 0.25)
	for i in 14:
		var p := Vector3(rng.randf_range(0, 68), rng.randf_range(0.5, 9), rng.randf_range(-6, 46))
		if terrain_at(p) != "_":
			p.y += 6.0
		var d := M.node(self, p)
		d.rotation.y = rng.randf_range(0, TAU)
		Models.piece(d, "gate_door", Vector3(0, -1.15, 0), 0.0, Vector3(0.55, 0.68, 0.7))
		for x in [-0.65, 0.65]:
			M.box(d, Vector3(0.2, 2.6, 0.2), frame, Vector3(x, 0.05, 0))
		M.box(d, Vector3(1.5, 0.2, 0.2), frame, Vector3(0, 1.3, 0))
		M.ball(d, 0.07, M.flat(Color("ffc52f"), 0.2, 0.9, 1.0), Vector3(0.35, 0, -0.1))
	for i in 9:
		var p := Vector3(rng.randf_range(4, 64), rng.randf_range(5, 10), rng.randf_range(0, 40))
		Models.piece(self, "jar", p, rng.randf() * TAU, Vector3.ONE * rng.randf_range(1.8, 3.6))
		M.cyl(self, 0.022, p.y + 2.4, M.flat(Color(0.0, 0.8, 0.7), 0.1, 0.1, 1.6), Vector3(p.x, p.y / 2.0 - 1.2, p.z))
	for i in 24:
		var p := Vector3(rng.randf_range(-4, 72), rng.randf_range(-1.8, -0.6), rng.randf_range(-6, 46))
		if terrain_at(p) == "_":
			M.box(self, Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.4, 1.8), rng.randf_range(0.3, 1.0)),
				M.flat([Color("5a3a1c"), Color("6f6a5a"), Color("5a2a22")][i % 3], 0.5), p,
				Vector3(rng.randf_range(-30, 30), rng.randf_range(0, 180), rng.randf_range(-30, 30)))

func _timeline_done() -> void:
	stage("timeline")
	_start_purge()
	UI.say([["Morrow", "Alarm. Choice. Truth. I got them out, then I stayed."], ["Vale", "You stayed. I have had to live with asking you not to."], ["", "Vale starts the purge from the reservoir platform. The Undertone rises to its full height."], ["Morrow", "Three jobs: lower the walkway, free the ladder, seal the rupture. One at a time."]])

func _start_purge() -> void:
	if _big:
		return
	_big = npc("undertone", Vector3(66.0, -2.4, 27.0), PI / 2.0)
	_big.scale = Vector3.ONE * 1.7
	lamp(Vector3(62.0, 6.0, 27.0), 3.0, Color("3fe0c8"), false, 22.0)

func _pool() -> void:
	var memories := [
		["A woman and her brother", "She asks to forget his face, because seeing it in every crowd is killing her. Afterwards she passes his photograph and asks who it is."],
		["A worker and a machine", "He forgets the injury. The guard rail is never fixed, because nobody remembers it was off."],
		["A child and a dog", "She forgets that he died. She still puts the bowl down every morning, and does not know why she cries."],
	]
	for m in memories:
		Game.add_echo("Quiet Pool - " + m[0], m[1])
	UI.say([["", memories[0][1]], ["", memories[1][1]], ["", memories[2][1]], ["Undertone", "They threw us away."], ["Morrow", "Some of them were trying to survive."], ["Undertone", "So am I."]])

func refresh() -> void:
	_bridge1.set_open(Game.has("walkway"))
	_ladder_gate.set_open(Game.has("ladder_open"))
	_bridge2.set_open(Game.has("dry_route"))
	if Game.has("timeline"):
		_start_purge()
	var found := int(Game.has("tag_alarm")) + int(Game.has("tag_choice")) + int(Game.has("tag_truth"))
	if not Game.has("timeline"):
		if found < 3:
			var next := "alarm" if not Game.has("tag_alarm") else ("choice" if not Game.has("tag_choice") else "truth")
			objective(Loc.translate("Recover the final day: maintenance tags %d/3.") % found, next)
		else:
			objective("Put the tags in order at the central timeline.", "timeline")
	elif not Game.has("walkway"):
		objective("Task 1/3: turn the valve to raise the walkway.", "valve")
	elif not Game.has("ladder_open"):
		objective("Task 2/3: use your hand to release the locked ladder.", "port")
	elif not Game.has("dry_route"):
		objective("Task 3/3: seal the ruptured pipe to create a dry route.", "seal")
	else:
		objective("Reach the central console.", "console")

func _physics_process(delta: float) -> void:
	super(delta)
	if _big:
		_big.position.y = -2.4 + sin(Time.get_ticks_msec() * 0.001) * 0.4

func intro() -> void:
	UI.say([["", "Checkerboard walkways over black water. Doors standing alone in the air."], ["", "Something tall paces the hub ahead. Walk softly."], ["Morrow", "Dot? ...No signal. All right. Visible walkway, readable map, one job at a time."]])
