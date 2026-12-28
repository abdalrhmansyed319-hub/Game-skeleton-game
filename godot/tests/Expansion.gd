extends Node
## Wing reachability, exit interlocks, manifold and vault solutions, burst, hiding, upgrades.
##   godot --headless --fixed-fps 60 --path . res://tests/Expansion.tscn
const Wings := preload("res://scripts/levels/Wings.gd")

var main
var failures := 0
var steps := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(3)
	Game.new_game(1)
	# The designed rooms in ch2, ch4 and ch5 are played in tests/Wings2.gd.
	for id in ["ch1", "ch3"]:
		await wing(id)
	await vignettes()
	await upgrades_and_hiding()
	print("\n%d checks, %d failures" % [steps, failures])
	Sfx.quit_game(1 if failures > 0 else 0)

func frames(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame

func check(ok: bool, what: String) -> void:
	steps += 1
	if not ok:
		failures += 1
		print("  FAIL: " + what)

func settle() -> void:
	await frames(4)
	if UI.cine.visible:
		UI.cine.finish()
	UI.close_all()
	UI.flush_dialogue()
	get_tree().paused = false
	Game.health = Game.max_health()

func wing(id: String) -> void:
	print("== wing " + id)
	main.start_chapter(id)
	await settle()
	var l = main.level
	var next: String = Game.LEVEL_IDS[Game.LEVEL_IDS.find(id) + 1]
	main.next_level(next)
	await settle()
	check(main.level == l and Game.level_id == id, id + ": exit is shut before the wing is done")
	# Every wing mark must be walkable from the chapter start once story gates open.
	for g in l.gates:
		g.set_open(true, true)
	for name in l.marks:
		if name.begins_with("w"):
			var path: Array = l.find_path(l.pos("start"), l.pos(name))
			check(not path.is_empty() and path[-1].distance_to(l.pos(name)) < 0.1, "%s: %s reachable" % [id, name])
	# No softlock: from the exit, Morrow must be able to walk back without riding a current.
	var exits := {"ch1": "exit", "ch2": "lift", "ch3": "exit", "ch4": "exit", "ch5": "console"}
	for y in l.height:
		for x in l.width:
			if l.FLOWS.has(l.cell(x, y)):
				l.astar.set_point_solid(Vector2i(x, y), true)
	var door: Vector3 = l.to_world(Wings.LAYOUT[id]["path"][0])
	var back: Array = l.find_path(l.pos(exits[id]), door)
	check(not back.is_empty() and back[-1].distance_to(door) < 0.1, id + ": can walk back from the exit to the wing")
	if Wings.MANIFOLDS.has(id):
		var m: Dictionary = Wings.MANIFOLDS[id]
		var n: int = m["valves"].size()
		check(l.use("wlever"), id + ": lever usable")
		check(not Game.has("wing_" + id), id + ": wrong pressures are refused")
		await settle()
		var positions: Array = m["start"].duplicate()
		var count: int = m["levels"].size()
		var net = load("res://scripts/world/PipeNetwork.gd").new()
		net.levels = m["levels"]
		net.edges = m["edges"]
		net.drains = m["drains"]
		# Breadth-first search for a route to the solution that never bursts a seal.
		var key := func(a: Array) -> String: return str(a)
		var queue: Array = [[positions, []]]
		var seen := {key.call(positions): true}
		var route: Array = []
		while not queue.is_empty():
			var cur: Array = queue.pop_front()
			if cur[0] == m["solution"]:
				route = cur[1]
				break
			for i in n:
				var s: Array = cur[0].duplicate()
				s[i] = (s[i] + 1) % count
				if seen.has(key.call(s)):
					continue
				var p: Dictionary = net.pressures(s)
				var safe := true
				for gauge in m["gauges"]:
					safe = safe and p[gauge] <= m["limit"]
				if safe:
					seen[key.call(s)] = true
					queue.append([s, cur[1] + [i]])
		check(not route.is_empty(), id + ": a burst-free solution exists")
		for i in route:
			l.use("wvalve%d" % i)
			await frames(2)
		l.use("wlever")
	else:
		check(l.enemies.size() > 0, id + ": vault is patrolled")
		for i in 3:
			check(l.use("core_%s_%d" % [id, i]), "%s: take core %d" % [id, i])
			await frames(2)
		check(l.use("wsocket"), id + ": seat cores")
	await settle()
	check(Game.has("wing_" + id), id + ": wing solved")
	check(l.use("salvage_%s_0" % id), id + ": salvage")
	main.next_level(next)
	await frames(5)
	await settle()
	check(Game.level_id in [next, Game.INTERLUDES.get(next, next)], id + ": exit opens afterwards")

func upgrades_and_hiding() -> void:
	print("== upgrades, hiding, sight")
	Game.parts = 50
	for u in Game.UPGRADES:
		check(Game.buy(u), "buy " + u)
	check(not Game.buy("lens"), "no double purchase")
	check(Game.max_charges() == 9 and Game.max_tape() == 6, "upgrade limits apply")
	var snap: Dictionary = Game.snapshot()
	Game.upgrades = []
	Game.restore(snap)
	check(Game.upgrades.size() == 5, "upgrades persist in saves")
	Game.new_game(1)
	main.start_chapter("ch3")
	await settle()
	var l = main.level
	for g in l.gates:
		g.set_open(true, true)
	var e = l.enemies[-1]
	var spot: Vector3 = l.to_world(Wings.LAYOUT["ch3"]["rect"].position + Vector2i(2, 9))
	e.position = spot
	e.patrol = [spot, spot]
	e.rig.rotation.y = -PI / 2.0
	l.player.teleport(spot + Vector3(4.0, 0, 0))
	await frames(8)
	check(e.awareness > 0.0 and e.awareness < 1.0, "sight builds gradually (%.2f)" % e.awareness)
	l.player.hide_in(l.player.global_position, 0.0)
	await frames(90)
	check(l.player.mode == "hidden" and e.state != "chase" and e.awareness == 0.0, "hiding breaks sight")
	l.player.leave_hiding()
	await frames(150)
	check(e.hunting() or Game.health < Game.max_health(), "staying in view gets Morrow spotted")

func vignettes() -> void:
	print("== environmental scenes and journal map")
	var Vignettes := load("res://scripts/levels/Vignettes.gd")
	Game.new_game(1)
	for id in Game.LEVEL_IDS:
		main.start_chapter(id)
		await settle()
		var l = main.level
		for g in l.gates:
			g.set_open(true, true)
		var count: int = Vignettes.DATA[id]["scenes"].size()
		var before: int = Game.parts
		for i in count:
			var flag: String = Vignettes.flag_for(id, i)
			var it = l.find_interact(flag)
			check(it != null, "%s: scene %d placed" % [id, i])
			if it == null:
				continue
			var path: Array = l.find_path(l.pos("start"), it.global_position)
			check(not path.is_empty() and path[-1].distance_to(Vector3(it.global_position.x, 0, it.global_position.z)) < 1.5, "%s: scene %d reachable" % [id, i])
			l.use(flag)
			await settle()
		check(Game.parts == before + 3, id + ": conclusion reward")
	UI.menus.journal()
	await frames(5)
	var book: Control = UI.screens.get_child(UI.screens.get_child_count() - 1)
	book.show_section("Survey Map")
	await frames(5)
	UI.close_all()
	get_tree().paused = false
