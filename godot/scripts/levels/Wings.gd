extends RefCounted
## One side wing per district, each a different kind of problem: pipe reasoning (ch1), crates and
## currents (ch2), a patrolled vault (ch3), light routing (ch4), echo recording (ch5).
## The way out of a chapter stays shut until its wing is done (flag "wing_<id>").

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")
const PipeNetwork := preload("res://scripts/world/PipeNetwork.gd")
## Designed rooms. Chapters 1 and 3 keep the manifold and the vault; no activity is repeated.
const ROOMS := {
	"ch2": preload("res://scripts/levels/annex/FloatWorks.gd"),
	"ch4": preload("res://scripts/levels/annex/LampWard.gd"),
	"ch5": preload("res://scripts/levels/annex/EchoArchive.gd"),
}

const TOLERANCE := 3.5

## anchor: existing floor cell the passage starts from; path: passage cells; rect: the new room.
const LAYOUT := {
	"ch1": {"path": [Vector2i(24, 8), Vector2i(25, 8)], "rect": Rect2i(26, 4, 11, 9)},
	"ch2": {"path": [Vector2i(30, 9)], "rect": Rect2i(31, 5, 11, 9)},
	"ch3": {"path": [Vector2i(20, 24), Vector2i(20, 25)], "rect": Rect2i(10, 26, 20, 10)},
	"ch4": {"path": [Vector2i(13, 15)], "rect": Rect2i(2, 13, 11, 8)},
	"ch5": {"path": [Vector2i(14, 19), Vector2i(14, 20)], "rect": Rect2i(5, 21, 20, 10)},
}

const MANIFOLDS := {
	"ch1": {
		"title": "LANTERN DISTRICT PRESSURE", "levels": [0.0, 1.0], "limit": 46.0,
		"valves": ["A  INTAKE", "B  HOMES", "C  JUNCTION", "D  SPILLWAY"],
		"edges": [["S", "H", 1.5, 0], ["H", "HOMES", 1.0, 1], ["H", "JUNC", 1.0, 2], ["HOMES", "JUNC", 0.25, -1], ["JUNC", "SPILL", 1.0, 3]],
		"drains": {"HOMES": 0.8, "JUNC": 0.4, "SPILL": 3.0}, "gauges": ["HOMES", "JUNC"], "names": {"HOMES": "HOMES", "JUNC": "JUNCTION"},
		"solution": [1, 1, 0, 0], "start": [0, 0, 1, 1],
		"board": {"S": Vector2(-2.6, 2.0), "H": Vector2(-1.3, 2.0), "HOMES": Vector2(0.2, 2.8), "JUNC": Vector2(0.2, 1.2), "SPILL": Vector2(2.3, 1.2)},
		"radio": [["Dot", "That old manifold feeds Lantern Street. The floodgate interlock won't release until both mains read in band."],
			["Morrow", "And if I open everything?"], ["Dot", "Then it bursts, and you learn something. Read the diagram first."]],
		"done": [["Morrow", "Homes has water. The junction has a little, round the back way."], ["Dot", "The crossover. Nobody remembers it is there."], ["Morrow", "It remembers us."]]},
}

const VAULTS := {
	"ch3": {"radio": [["Dot", "The tram depot's relay store. Three signal cells in there, and you need all of them for the tunnel."],
			["Morrow", "Something is already in there."], ["Dot", "Then don't run. Stay low, keep out of its eyes, and use the lockers."]],
		"done": [["Morrow", "Signal cells seated. The tunnel lamps are waking up."]], "item": "signal cell",
		"foes": ["listener", "ragpicker"]},
}

const INTROS := {
	"ch2": [["Dot", "The lift interlock runs through the old Float Works. Two channels, both running hard."],
		["Morrow", "And the walkway?"], ["Dot", "Was crates. It can be crates again. Shove them; the water does the carrying."]],
	"ch4": [["Vale", "The lamp ward. Three light-eyes hold the interlock. Keep yourself in the light."],
		["Morrow", "Why? What's in the dark?"], ["Vale", "The part of the night shift we could not wake."]],
	"ch5": [["Dot", "The drowned archive. Its recorders still run. They'll keep anything you do."],
		["Morrow", "Keep it how?"], ["Dot", "Play it back. Exactly. So be someone worth repeating."]],
}

static func title(id: String) -> String:
	if ROOMS.has(id):
		return ROOMS[id].TITLE
	return MANIFOLDS[id]["title"] if MANIFOLDS.has(id) else "RELAY STORE"

static func has_wing(id: String) -> bool:
	return LAYOUT.has(id)

static func cleared(id: String) -> bool:
	return not has_wing(id) or Game.has("wing_" + id)

## Extends the chapter grid; must run before geometry is built.
static func carve(level) -> void:
	if not has_wing(level.id):
		return
	var rect: Rect2i = LAYOUT[level.id]["rect"]
	var w: int = maxi(level.width, rect.end.x + 1)
	var h: int = maxi(level.height, rect.end.y + 1)
	for row in level.grid:
		while row.size() < w:
			row.append("#")
	while level.grid.size() < h:
		var row: Array = []
		row.resize(w)
		row.fill("#")
		level.grid.append(row)
	level.width = w
	level.height = h
	# Solid masonry around the new space, even where the old map had chasm fill.
	var cells: Array = LAYOUT[level.id]["path"].duplicate()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	for c: Vector2i in cells:
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var n := c + Vector2i(dx, dy)
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and level.grid[n.y][n.x] == "_":
					level.grid[n.y][n.x] = "#"
	for c: Vector2i in cells:
		level.grid[c.y][c.x] = "."
	var o := rect.position
	if ROOMS.has(level.id):
		var rows: Array = ROOMS[level.id].map_rows()
		for y in rows.size():
			for x in rows[y].length():
				level.grid[o.y + y][o.x + x] = rows[y][x]
	elif MANIFOLDS.has(level.id):
		var n: int = MANIFOLDS[level.id]["valves"].size()
		for i in n:
			level.mark("wv%d" % i, o.x + 1 + int(round(i * (rect.size.x - 3.0) / (n - 1))), o.y)
		level.mark("wlever", o.x + int(rect.size.x / 2.0), o.y + rect.size.y - 2)
		level.mark("wsalv0", o.x + 1, o.y + rect.size.y - 1)
		level.mark("wsalv1", o.x + rect.size.x - 2, o.y + rect.size.y - 1)
	else:
		# Cover walls inside the vault.
		for block in [Rect2i(3, 2, 2, 3), Rect2i(8, 2, 4, 1), Rect2i(8, 5, 1, 3), Rect2i(12, 5, 3, 1), Rect2i(15, 2, 2, 2), Rect2i(3, 7, 3, 1), Rect2i(16, 6, 1, 3)]:
			for y in range(block.position.y, block.end.y):
				for x in range(block.position.x, block.end.x):
					level.grid[o.y + y][o.x + x] = "#"
		var entry: Vector2i = LAYOUT[level.id]["path"][-1]
		level.mark("wsocket", entry.x + 2, o.y)
		level.mark("wcore0", o.x, o.y + 8)
		level.mark("wcore1", o.x + 19, o.y + 9)
		level.mark("wcore2", o.x + 18, o.y)
		level.mark("whide0", o.x + 1, o.y)
		level.mark("whide1", o.x + 7, o.y + 9)
		level.mark("whide2", o.x + 13, o.y + 9)
		level.mark("whide3", o.x + 13, o.y)
		level.mark("wsalv0", o.x, o.y + 4)
		level.mark("wsalv1", o.x + 19, o.y + 4)

static func populate(level) -> void:
	if not has_wing(level.id):
		return
	var path: Array = LAYOUT[level.id]["path"]
	var door: Vector3 = level.to_world(path[0])
	level.sign_at(door + Vector3(0, 2.9, 0), title(level.id), Color("3fe0c8"), 36)
	if ROOMS.has(level.id):
		var room: Node3D = ROOMS[level.id].new()
		room.level = level
		room.origin = LAYOUT[level.id]["rect"].position
		level.add_child(room)
		level.annex = room
		room.build()
		level.trigger(door, 1.8, func():
			UI.say(INTROS[level.id])
			level.main.checkpoint(), "met_wing_" + level.id)
		return
	for i in 2:
		_salvage(level, i)
	var info: Dictionary = MANIFOLDS[level.id] if MANIFOLDS.has(level.id) else VAULTS[level.id]
	level.trigger(door, 1.8, func(): UI.say(info["radio"]), "met_wing_" + level.id)
	if MANIFOLDS.has(level.id):
		_manifold(level, info)
	else:
		_vault(level, info)

static func _salvage(level, i: int) -> void:
	var flag := "salvage_%s_%d" % [level.id, i]
	if Game.has(flag):
		return
	var n := M.node(level, level.pos("wsalv%d" % i))
	Models.piece(n, "crate", Vector3.ZERO, 0.4 * i, Vector3.ONE * 0.5)
	var brass := M.flat(Color("d8a83a"), 0.3, 0.9, 0.35)
	for k in 3:
		M.ring(n, 0.05, 0.1, brass, Vector3(-0.1 + k * 0.1, 0.4 + k * 0.025, 0.02 * k), Vector3(k * 20, 0, k * 14))
	level.interact(flag, n.position, "Salvage brass fittings", func():
		Game.set_flag(flag)
		Game.add_parts(3)
		Sfx.play("pickup")
		n.queue_free()
		UI.toast("Salvaged 3 brass fittings. Spend them at a maintenance station workbench."), {"cond": func(): return not Game.has(flag)})

static func _reward(level) -> void:
	Game.add_parts(4)
	UI.toast("Wing secured. +4 brass fittings. The route onward is released.")
	level.stage("wing_" + level.id)

# ---------------------------------------------------------------- pressure manifold
static func _manifold(level, info: Dictionary) -> void:
	var net := PipeNetwork.new()
	net.levels = info["levels"]
	net.edges = info["edges"]
	net.drains = info["drains"]
	var solved: bool = Game.has("wing_" + level.id)
	net.positions = (info["solution"] if solved else info["start"]).duplicate()
	var target: Dictionary = net.pressures(info["solution"])
	var rect: Rect2i = LAYOUT[level.id]["rect"]
	var gauges := {}
	var tags: Array = []
	var state_names: Array = ["SHUT", "OPEN"] if net.levels.size() == 2 else ["SHUT", "HALF", "OPEN"]
	var copper := M.flat(Color("8c4a28"), 0.38, 0.85)

	var readout := func() -> String:
		var p: Dictionary = net.pressures()
		var parts: Array = []
		for g in info["gauges"]:
			parts.append(Loc.translate("%s %d (want %d-%d)") % [Loc.translate(info["names"][g]), roundi(p[g]), floori(target[g] - TOLERANCE), ceili(target[g] + TOLERANCE)])
		return "   |   ".join(parts)

	var refresh := func() -> void:
		var p: Dictionary = net.pressures()
		for g in info["gauges"]:
			var d: Dictionary = gauges[g]
			var good: bool = absf(p[g] - target[g]) <= TOLERANCE
			var tw: Tween = level.create_tween()
			tw.tween_property(d["needle"], "rotation:z", deg_to_rad(-135.0 + p[g] * 2.7), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			d["lamp"].material_override = M.flat(Color("6dff9a") if good else Color("ffb030"), 0.3, 0.0, 2.5)
			d["label"].text = "%s\n%d  [%d-%d]" % [Loc.translate(info["names"][g]), roundi(p[g]), floori(target[g] - TOLERANCE), ceili(target[g] + TOLERANCE)]
			d["label"].modulate = Color("8dffb0") if good else Color("ffd070")

	for i in info["valves"].size():
		var n: Node3D = level.prop("wv%d" % i, 0.98)
		Models.piece(n, "valve_body")
		var wheel := M.node(n, Vector3(0, 1.0, -0.56))
		Models.piece(wheel, "valve_handle")
		var tag: Label3D = level.sign_at(n.position + n.basis * Vector3(0, 0, -0.5) + Vector3(0, 1.55, 0), "%s\n%s" % [info["valves"][i], Loc.translate(state_names[net.positions[i]])], Color("ffe27a"), 44)
		tags.append(tag)
		level.interact("wvalve%d" % i, n.position + n.basis * Vector3(0, 0, -0.6), Loc.translate("Turn valve %s") % info["valves"][i], func():
			var before: int = net.positions[i]
			net.positions[i] = (before + 1) % net.levels.size()
			Sfx.play("valve")
			Game.make_noise(n.global_position, 7.0)
			level.create_tween().tween_property(wheel, "rotation:z", wheel.rotation.z + PI * 0.75, 0.6)
			var p: Dictionary = net.pressures()
			for g in info["gauges"]:
				if p[g] > info["limit"]:
					net.positions[i] = before
					Sfx.play("steam", 3.0)
					UI.caption("a pipe joint bursts")
					UI.toast(Loc.translate("%s went over %d and blew a seal. The valve slammed back.") % [Loc.translate(info["names"][g]), int(info["limit"])])
					_burst(level, n.position + n.basis * Vector3(0, 1.2, -0.5))
					Game.death_cause = "burst"
					level.player.hurt(1, n.position)
					break
			tag.text = "%s\n%s" % [info["valves"][i], Loc.translate(state_names[net.positions[i]])]
			refresh.call()
			UI.objective("MANIFOLD:  " + readout.call()), {"hold": 0.35, "cond": func(): return not Game.has("wing_" + level.id)})

	# Gauges over the valve wall.
	var count: int = info["gauges"].size()
	for k in count:
		var g: String = info["gauges"][k]
		var x: float = (rect.position.x + rect.size.x * (k + 0.5) / count) * level.CELL
		var p := Vector3(x, 2.55, rect.position.y * level.CELL + 0.04)
		var holder := M.node(level, p)
		holder.rotation.y = PI
		holder.scale = Vector3.ONE * 3.4
		Models.piece(holder, "gauge")
		var needle := M.node(holder, Vector3(0, 0, -0.085))
		Models.piece(needle, "needle")
		var lamp := M.ball(holder, 0.04, M.flat(Color("ffb030"), 0.3, 0.0, 2.5), Vector3(0.24, 0.1, -0.05))
		var label: Label3D = level.sign_at(p + Vector3(0, 1.0, 0.15), "", Color("ffd070"), 56, false)
		level.lamp(p + Vector3(1.3, 0.8, 1.3), 0.9, Color("ffe6b0"), false, 6.0)
		gauges[g] = {"needle": needle, "lamp": lamp, "label": label}

	# Wall schematic on the far side: the network drawn in brass.
	var board := M.node(level, Vector3((rect.position.x + rect.size.x * 0.5) * level.CELL, 0.0, rect.end.y * level.CELL - 0.06))
	M.box(board, Vector3(6.6, 2.9, 0.06), M.flat(Color("14302c"), 0.55, 0.2), Vector3(0, 2.0, 0.02))
	for x in [-3.33, 3.33]:
		M.box(board, Vector3(0.08, 3.0, 0.12), M.flat(Color("b88a3a"), 0.3, 0.9), Vector3(x, 2.0, 0))
	for y in [0.52, 3.48]:
		M.box(board, Vector3(6.74, 0.08, 0.12), M.flat(Color("b88a3a"), 0.3, 0.9), Vector3(0, y, 0))
	# Viewed from inside the room (+Z) the board's local X is mirrored.
	var at := func(node: String) -> Vector3:
		var v: Vector2 = info["board"][node]
		return Vector3(-v.x, v.y, -0.07)
	var write := func(p: Vector3, text: String, col: Color, size: int) -> void:
		var l: Label3D = level.sign_at(board.position + p + Vector3(0, 0, -0.06), text, col, size, false)
		l.rotation.y = PI
	for e in info["edges"]:
		var a: Vector3 = at.call(e[0])
		var b: Vector3 = at.call(e[1])
		var d := b - a
		var bar := M.cyl(board, 0.035 if e[2] >= 0.5 else 0.016, d.length(), copper, (a + b) / 2.0)
		bar.rotation.z = -atan2(d.x, d.y)
		var mid := (a + b) / 2.0
		if e[3] >= 0:
			M.ball(board, 0.09, M.flat(Color("c7352b"), 0.35, 0.4), mid)
			write.call(mid + Vector3(0, 0.2, 0), str(info["valves"][e[3]]).substr(0, 1), Color("ff9a70"), 34)
		else:
			write.call(mid + Vector3(0.45, 0, 0), "old crossover\n(always open)", Color("9bbdb5"), 18)
	for node in info["board"]:
		var p: Vector3 = at.call(node)
		M.ball(board, 0.12, M.flat(Color("d8a83a"), 0.3, 0.9), p)
		write.call(p + Vector3(0, -0.26, 0), Loc.translate("SUPPLY" if node == "S" else str(info["names"].get(node, node if node != "H" and node != "M" else "HEADER"))), Color("ddd9c9"), 24)
		if info["drains"].get(node, 0.0) > 0.0:
			var heavy: float = info["drains"][node]
			write.call(p + Vector3(0, 0.27, 0), "draws " + ("lots" if heavy >= 1.5 else "some" if heavy >= 0.7 else "a little"), Color("6fb8ff"), 18)
	write.call(Vector3(0, 3.3, -0.05), Loc.translate("%s  -  burst rating %d") % [Loc.translate(info["title"]), int(info["limit"])], Color("ffc52f"), 34)

	level.lever("wlever", level.pos("wlever"), "Commit pressures", func():
		var p: Dictionary = net.pressures()
		for g in info["gauges"]:
			if absf(p[g] - target[g]) > TOLERANCE:
				Sfx.play("wrong")
				UI.toast(Loc.translate("Interlock refuses: %s is %s.") % [Loc.translate(info["names"][g]), Loc.translate("too high" if p[g] > target[g] else "too low")])
				return
		_reward(level)
		UI.say(info["done"]), {"cond": func(): return not Game.has("wing_" + level.id)})
	refresh.call()
	var cx: float = (rect.position.x + rect.size.x * 0.5) * level.CELL
	var cz: float = (rect.position.y + rect.size.y * 0.5) * level.CELL
	level.lamp(Vector3(cx - 4.0, 3.4, cz - 1.0), 1.6, null, true)
	level.lamp(Vector3(cx + 4.0, 3.4, cz + 2.0), 1.3)
	level.lamp(Vector3(cx, 3.6, rect.end.y * level.CELL - 2.2), 1.1)

static func _burst(level, at: Vector3) -> void:
	var fx := CPUParticles3D.new()
	fx.one_shot = true
	fx.emitting = true
	fx.amount = 90
	fx.lifetime = 0.9
	fx.explosiveness = 0.6
	fx.direction = Vector3(0, 0.6, 1)
	fx.spread = 50.0
	fx.initial_velocity_min = 2.0
	fx.initial_velocity_max = 5.0
	var q := SphereMesh.new()
	q.radius = 0.07
	q.height = 0.14
	q.radial_segments = 6
	q.rings = 3
	q.material = M.flat(Color(0.85, 0.92, 0.92, 0.25), 1.0, 0.0, 0.3)
	fx.mesh = q
	fx.position = at
	level.add_child(fx)
	fx.finished.connect(fx.queue_free)

# ---------------------------------------------------------------- patrolled vault
static func _vault(level, info: Dictionary) -> void:
	var rect: Rect2i = LAYOUT[level.id]["rect"]
	var o := rect.position
	var socket: Node3D = level.prop("wsocket", 0.9)
	Models.piece(socket, "console")
	level.solid(socket, Vector3(1.3, 1.6, 0.6), Vector3(0, 0.8, 0))
	var lights: Array = []
	for i in 3:
		lights.append(M.ball(socket, 0.075, M.flat(Color("502018"), 0.3), Vector3(-0.3 + i * 0.3, 1.8, 0.1)))
	var glow := func() -> void:
		for i in 3:
			if Game.has("core_%s_%d" % [level.id, i]) or Game.has("wing_" + level.id):
				lights[i].material_override = M.flat(Color("3fe0c8"), 0.3, 0.0, 3.0)
	glow.call()
	for i in 3:
		var flag := "core_%s_%d" % [level.id, i]
		if Game.has(flag):
			continue
		var n := M.node(level, level.pos("wcore%d" % i))
		Models.piece(n, "crate", Vector3.ZERO, i * 0.7, Vector3.ONE * 0.8)
		var jar := Models.piece(n, "jar", Vector3(0, 0.6, 0))
		var l := OmniLight3D.new()
		l.light_color = Color("3fe0c8")
		l.omni_range = 3.5
		l.light_energy = 1.2
		l.position.y = 1.2
		n.add_child(l)
		level.interact(flag, n.position, Loc.translate("Take the %s") % Loc.translate(info["item"]), func():
			Game.set_flag(flag)
			Sfx.play("pickup")
			jar.queue_free()
			l.queue_free()
			glow.call()
			var have := 0
			for k in 3:
				have += int(Game.has("core_%s_%d" % [level.id, k]))
			UI.toast(Loc.translate("%s %d of 3.") % [Loc.translate(str(info["item"]).capitalize()), have])
			UI.objective(Loc.translate("VAULT: %d/3 %ss. Seat them in the console by the entrance.") % [have, Loc.translate(info["item"])])
			level.main.checkpoint(), {"hold": 0.8, "cond": func(): return not Game.has(flag)})
	level.interact("wsocket", socket.position + socket.basis * Vector3(0, 0, -0.7), Loc.translate("Seat the three %ss") % Loc.translate(info["item"]), func():
		for k in 3:
			if not Game.has("core_%s_%d" % [level.id, k]):
				Sfx.play("wrong")
				UI.toast("The console needs all three.")
				return
		_reward(level)
		glow.call()
		for e in level.enemies:
			if e.patrol[0].z > o.y * level.CELL:
				e.disperse(99999.0)
		UI.say(info["done"]), {"cond": func(): return not Game.has("wing_" + level.id)})
	for i in 4:
		_locker(level, i)
	var cp := func(x: int, y: int) -> Vector3: return level.to_world(o + Vector2i(x, y))
	if not Game.has("wing_" + level.id):
		var routes := [
			[cp.call(6, 1), cp.call(6, 8), cp.call(10, 8), cp.call(10, 3)],
			[cp.call(18, 8), cp.call(10, 8), cp.call(10, 4), cp.call(18, 4)],
			[cp.call(1, 6), cp.call(1, 9), cp.call(6, 9)]]
		for i in info["foes"].size():
			level.spawn(info["foes"][i], routes[i], level.to_world(LAYOUT[level.id]["path"][0]))
	for p in [Vector2(1, 1), Vector2(10, 4), Vector2(18, 7), Vector2(6, 8), Vector2(17, 1)]:
		level.lamp(Vector3((o.x + p.x + 0.5) * level.CELL, 3.45, (o.y + p.y + 0.5) * level.CELL), 0.85, null, int(p.x) % 2 == 0)

static func _locker(level, i: int) -> void:
	var n: Node3D = level.prop("whide%d" % i, 0.72)
	Models.piece(n, "locker", Vector3.ZERO, 0.0, Vector3(0.8, 1.0, 1.0))
	level.solid(n, Vector3(1.1, 2.2, 0.55), Vector3(0, 1.1, 0))
	level.interact("hide%d" % i, n.position + n.basis * Vector3(0, 0, -0.55), "Hide in the locker", func():
		level.player.hide_in(n.position + n.basis * Vector3(0, 0, -0.5), n.rotation.y), {"radius": 1.5})
