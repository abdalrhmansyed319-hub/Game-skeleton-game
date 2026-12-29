extends Node
## End-to-end test driving real input: walking, the hand, prompts, tools, puzzle panels.
## Run:  godot --headless --fixed-fps 60 --path godot res://tests/Playthrough.tscn
## Enemies are removed and health topped up so the critical path is what is measured.

var main
var failures := 0
var steps := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.name = "Main"
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(3)
	await run()
	print("\n%d steps, %d failures" % [steps, failures])
	Sfx.quit_game(1 if failures > 0 else 0)

func frames(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame

func check(ok: bool, what: String) -> bool:
	steps += 1
	if not ok:
		failures += 1
		print("  FAIL: " + what)
	return ok

## Skip cutscenes/dialogue and keep the worker intact.
func settle() -> void:
	if main.level and main.level.id != "" and not Game.has("wing_" + main.level.id):
		Game.flags["wing_" + main.level.id] = true
	var guard := 0
	while guard < 20:
		guard += 1
		if UI.cine.visible:
			UI.cine.finish()
			await frames(3)
			continue
		break
	UI.flush_dialogue()
	Game.health = Game.max_health()

func pacify() -> void:
	for e in main.level.enemies:
		e.disperse(9999.0)

func release_all() -> void:
	for a in ["move_forward", "interact", "use", "aim", "hand"]:
		Input.action_release(a)

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)

# ------------------------------------------------------------ pathing
func passable(c: Vector2i, hand: bool) -> bool:
	var level = main.level
	var t: String = level.cell(c.x, c.y)
	if t == "#":
		return false
	for g in level.gates:
		if not g.is_open and c in g.cells:
			return false
	if hand:
		return not t in level.WATER_CHARS and t != "_"
	if t == "c" or (t == "_" and not level.walkable(c)):
		return false
	if t == "e" and not Game.has(level.electric_flag):
		return false
	return level.walkable(c)

## Breadth-first path of cells to a cell from which `goal` is within `reach`.
func route(from: Vector3, goal: Vector3, reach: float, hand: bool) -> Array:
	var level = main.level
	var start: Vector2i = level.to_cell(from)
	var queue := [start]
	var came := {start: start}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var centre: Vector3 = level.to_world(c)
		var spot := stand_point(c, goal, reach, hand)
		if spot != Vector3.INF:
			var path: Array = [spot]
			var k := c
			while k != start:
				path.push_front(level.to_world(k))
				k = came[k]
			return path
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not came.has(n) and passable(n, hand):
				came[n] = c
				queue.append(n)
	return []

## A collision-free point inside cell c within reach of goal.
func stand_point(c: Vector2i, goal: Vector3, reach: float, hand: bool) -> Vector3:
	var level = main.level
	var centre: Vector3 = level.to_world(c)
	if Vector2(centre.x - goal.x, centre.z - goal.z).length() > reach + 1.5:
		return Vector3.INF
	var shape := SphereShape3D.new()
	shape.radius = 0.16 if hand else 0.34
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1 if hand else 3
	var best := Vector3.INF
	var best_d := reach - 0.3
	for dx in [0.0, -0.5, 0.5, -0.65, 0.65]:
		for dz in [0.0, -0.5, 0.5, -0.65, 0.65]:
			var p := centre + Vector3(dx, 0, dz)
			var d := Vector2(p.x - goal.x, p.z - goal.z).length()
			if d >= best_d:
				continue
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.2 if hand else 0.8, 0))
			if level.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				best = p
				best_d = d
	return best

## Hug one wall of the duct and cross while the blade is on the other side.
func dodge_fan(target_x: float) -> void:
	var level = main.level
	var fan = level.get("_fan")
	var hand = level.player.hand
	if fan == null or not is_instance_valid(hand):
		return
	var mid: float = level.pos("fan").z
	var fx: float = fan.position.x
	if not (hand.global_position.x < fx - 0.6 and target_x > fx - 0.6 and absf(hand.global_position.z - mid) < 1.0):
		return
	await walk_path([Vector3(fx - 1.2, 0, mid - 0.75)], true, "approach fan")
	var guard := 0
	var last: float = fan.position.z
	while guard < 900:
		guard += 1
		await frames(1)
		if fan.position.z > last and fan.position.z - mid > -0.1:
			break
		last = fan.position.z
	await walk_path([Vector3(fx + 1.2, 0, mid - 0.75)], true, "pass fan")

func walk_path(path: Array, hand: bool, label: String) -> bool:
	for wp in path:
		if hand and not label.ends_with("fan"):
			await dodge_fan(wp.x)
			var fan = main.level.get("_fan")
			var h = main.level.player.hand
			# Never step back under the blade after getting past it.
			if fan != null and is_instance_valid(h) and h.global_position.x > fan.position.x + 0.6 and absf(wp.x - fan.position.x) < 1.0 and absf(wp.z - h.global_position.z) < 2.0:
				continue
		var t := 0
		while true:
			var player = main.level.player
			if UI.cine.visible or UI.modal_open():
				release_all()
				await settle()
			if hand and player.mode != "hand":
				release_all()
				return false
			var body = player.hand if hand else player
			var d: Vector3 = wp - body.global_position
			d.y = 0
			if d.length() < 0.2:
				break
			var yaw := atan2(-d.x, -d.z)
			if hand:
				body.yaw = yaw
			else:
				player.yaw = yaw
			Input.action_press("move_forward", clampf(d.length() * 1.5, 0.35, 1.0))
			await frames(1)
			t += 1
			Game.health = Game.max_health()
			if t > 400:
				release_all()
				check(false, "%s: stuck at cell %s heading to %s" % [label, main.level.to_cell(body.global_position), main.level.to_cell(wp)])
				if hand:
					print("    hand at %s, fan at %s, caught %.1f" % [body.global_position, main.level.get("_fan").position if main.level.get("_fan") else "-", body.caught_time])
				else:
					player.teleport(wp)
				return false
	release_all()
	await frames(8)
	return true

## Walk to an interactable and use it through the real prompt.
func go(iid: String) -> bool:
	await settle()
	pacify()
	var level = main.level
	var player = level.player
	var it = level.find_interact(iid)
	if not check(it != null, level.id + ": no interactable " + iid):
		return false
	if not check(it.enabled(), level.id + ": not enabled " + iid):
		return false
	var hand: bool = player.mode == "hand"
	var body = player.hand if hand else player
	var reach: float = minf(it.radius, 1.3) if hand else it.radius
	var path := route(body.global_position, it.global_position, reach, hand)
	if not check(not path.is_empty(), "%s: no route to %s from %s" % [level.id, iid, level.to_cell(body.global_position)]):
		return false
	if not await walk_path(path, hand, level.id + " " + iid):
		if hand and player.mode != "hand":
			print("  (hand was caught, retrying)")
		return false
	await settle()
	if main.level != level:
		return true
	if not hand:
		var d: Vector3 = it.global_position - player.global_position
		if Vector2(d.x, d.z).length() > 0.1:
			player.yaw = atan2(-d.x, -d.z)
		await frames(3)
		if not check(player.target == it, "%s: prompt for %s hidden by %s" % [level.id, iid, player.target.id if player.target else "nothing"]):
			return false
	Input.action_press("interact")
	var wait := int(it.hold * 60.0) + 8 if is_instance_valid(it) else 8
	await frames(wait)
	Input.action_release("interact")
	await frames(4)
	return true

func press_button(prefix: String) -> bool:
	var stack: Array = [UI.root]
	var found: Button = null
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and n.is_visible_in_tree() and n.text.begins_with(prefix):
			found = n
		stack.append_array(n.get_children())
	if not check(found != null, "no button '%s'" % prefix):
		return false
	found.pressed.emit()
	await frames(3)
	return true

## Stand somewhere, face a target and use the current tool.
func use_tool(tool_slot: int, at: Vector3, seconds: float, reach: float, label: String) -> void:
	await settle()
	pacify()
	var player = main.level.player
	var path := route(player.global_position, at, reach, false)
	if not check(not path.is_empty(), "no route to " + label):
		return
	await walk_path(path, false, label)
	await tap("tool_%d" % tool_slot)
	var d: Vector3 = at - player.global_position
	player.yaw = atan2(-d.x, -d.z)
	await frames(2)
	Input.action_press("use")
	await frames(int(seconds * 60))
	Input.action_release("use")
	await frames(70)

func expect(flag: String) -> void:
	await settle()
	check(Game.has(flag), main.level.id + ": flag not set: " + flag)

func pickups(ids: Array) -> void:
	for id in ids:
		await go("item_" + id)
		await settle()
		check(id in Game.collectibles, "collectible not taken: " + id)

func in_level(id: String) -> void:
	var between: String = Game.INTERLUDES.get(id, "")
	for f in 60:
		if main.level.id == id or main.level.id == between:
			break
		await frames(1)
		await settle()
	if between != "" and main.level.id == between:
		check(true, "interlude " + between + " comes before " + id)
		main.level.finish()
		await frames(5)
		UI.flush_dialogue()
	# The bell chamber follows the relay gallery; tests/Combat.tscn plays the fight itself.
	if main.level.id == "b1" and id == "ch6":
		check(true, "bell chamber comes before ch6")
		main.level.finish()
		await frames(5)
		UI.flush_dialogue()
	await frames(6)
	await settle()
	check(Game.level_id == id and main.level.id == id, "expected level %s, in %s" % [id, Game.level_id])
	print("== " + Game.LEVEL_NAMES[id])

func use_hand_on(port_id: String, target_id: String, flag: String) -> void:
	for attempt in 4:
		if not await go("port_" + port_id):
			return
		await frames(5)
		if not check(main.level.player.mode == "hand", "hand did not deploy at " + port_id):
			return
		await go(target_id)
		await settle()
		if Game.has("hand_has_key") and not Game.has("breach_key"):
			await tap("hand")
			await frames(10)
		if Game.has(flag):
			break
		while main.level.player.mode == "hand":
			await frames(30)
	check(Game.has(flag), "hand task failed: " + flag)
	if main.level.player.mode == "hand":
		await tap("hand")
	check(main.level.player.mode == "body", "hand did not return")

# ------------------------------------------------------------ the shift
func run() -> void:
	Game.new_game(1)
	main.start_level("prologue", false)
	await in_level("prologue")
	await go("locker")
	await expect("has_hat")
	await go("order")
	await press_button("Initial it")
	await expect("read_order")
	await tap("lamp")
	check(main.level.player.lamp_on, "lamp did not toggle")
	var path := route(main.level.player.global_position, Vector3(8.0, 0, 22.0), 1.5, false)
	check(not path.is_empty(), "no route to storage")
	await walk_path(path, false, "storage")
	await expect("lamp_tested")
	await pickups(["crown", "lunch_tin", "badge"])
	await go("tape_tape")
	await go("job_depot_light")
	await go("station")
	var occupied := Game.has_save("1")
	await press_button("Save to slot 1")
	if occupied:
		await press_button("Overwrite")
	await press_button("Back to work")
	check(Game.has_save("1"), "slot 1 not written")
	await go("hatch")
	await expect("hatch_open")
	await go("descend")

	await in_level("ch1")
	await go("panel")
	await use_hand_on("pump", "latch", "panel_open")
	await go("panel")
	await expect("shoe_removed")
	await go("valve_a")
	await go("valve_b")
	await go("valve_c")
	await expect("junction_clear")
	await use_hand_on("grate", "switch", "grate_open")
	await go("rescue")
	await expect("pip_rescued")
	await pickups(["ticket", "ring", "duck"])
	await go("job_junction_leak")
	var p := route(main.level.player.global_position, main.level.pos("panel"), 4.0, false)
	await walk_path(p, false, "pump return")
	await expect("lights_out")
	await go("restart")
	await expect("pump_restarted")

	# Death reloads the checkpoint and keeps what was found.
	var found := Game.collectibles.size()
	Game.damage(99)
	await frames(10)
	await in_level("ch1")
	check(Game.has("pump_restarted") and Game.collectibles.size() == found and Game.health > 0, "death reload lost progress")
	await go("exit")

	await in_level("ch2")
	await go("hosecab")
	check(Game.has_tool("hose"), "no hose")
	await go("outlet_outlet")
	await use_tool(2, main.level.pos("t1") + Vector3(0, 0, 0.3), 2.2, 5.0, "turbine 1 sludge")
	await expect("t1_clear")
	await use_tool(2, main.level.pos("job"), 0.1, 5.0, "intake approach")
	if not Game.has("intake_clear"):
		await go("outlet_outlet")
		await use_tool(2, main.level.pos("job") + Vector3(0, 0, -0.3), 2.2, 4.0, "intake sludge")
	await expect("intake_clear")
	await go("selector")
	await expect("p1")
	await go("cabinet")
	await expect("has_coupling")
	await go("t2")
	await expect("t2_fixed")
	await go("selector")
	await expect("p2")
	await go("breaker")
	await expect("breaker_off")
	await go("t3")
	await expect("t3_reset")
	await go("selector")
	await expect("p3")
	await pickups(["recipe", "glove", "whistle"])
	await go("ladder")
	await go("ledger")
	await go("console")
	await expect("lift_powered")
	await go("ride")

	await in_level("ch3")
	await go("tuner")
	check(Game.has_tool("tuner"), "no tuner")
	await tap("tool_3")
	await go("listen_b")
	await go("open_a")
	await pickups(["locket"])
	await go("open_c")
	await pickups(["skate"])
	await go("open_b")
	await pickups(["sign"])
	await go("can_can")
	await go("job_tram_signal")
	var vp := route(main.level.player.global_position, Vector3(29.0, 0, 30.0), 1.5, false)
	check(not vp.is_empty(), "no route to viewing room")
	await walk_path(vp, false, "viewing room")
	for i in 15:
		await settle()
		await frames(60)
	await expect("demo_done")
	await go("photo")
	await expect("photo_seen")
	await go("exit")

	await in_level("ch4")
	await go("orient")
	await expect("orient_done")
	await go("locker_locked")
	await use_hand_on("key", "key", "breach_key")
	await go("sealant")
	check(Game.has_tool("sealant"), "no sealant")
	await pickups(["form", "photo"])
	await go("job_intercom")
	# Wrong order first: nothing should be lost.
	await go("red")
	check(not Game.has("red_off"), "red should refuse before white")
	await use_tool(4, main.level.pos("white") + Vector3(0, 0, -0.75), 0.1, 3.0, "white crack")
	await expect("white_sealed")
	await go("blue")
	check(not Game.has("blue_closed"), "blue should refuse before red")
	await go("red")
	await expect("red_off")
	await go("blue")
	await expect("blue_closed")
	await pickups(["mug"])
	await go("chamber")
	await expect("chamber_open")
	var cp := route(main.level.player.global_position, Vector3(44.0, 0, 38.0), 1.5, false)
	await walk_path(cp, false, "control room")
	await frames(10)
	await settle()
	await expect("met_vale")
	await go("exit")

	await in_level("ch5")
	await go("tag_alarm")
	await go("tag_choice")
	await go("tag_truth")
	await pickups(["horse", "watch", "letter"])
	await go("job_reservoir_lamp")
	await go("pool")
	await go("timeline")
	await press_button("1. ")
	await press_button("1. ")
	await press_button("2. ")
	await press_button("2. ")
	await press_button("2. ")
	await press_button("3. ")
	await press_button("Check the timeline")
	await expect("timeline")
	await go("valve")
	await expect("walkway")
	await use_hand_on("duct", "release", "ladder_open")
	await use_tool(4, main.level.pos("seal") + Vector3(0.7, 0, 0), 0.1, 2.5, "ruptured pipe")
	await expect("dry_route")
	await go("console")

	await in_level("ch6")
	await go("brace")
	await go("lift")
	await go("vale")
	await expect("vale_safe")
	await go("valve_pressure" if main.level.find_interact("valve_pressure") else "pressure")
	await expect("pressure")
	await go("relay")
	# Coils A once, B twice, C twice: low steady, middle pulsing, high silent.
	for coil in ["Coil A", "Coil B", "Coil B", "Coil C", "Coil C"]:
		await press_button(coil)
	await press_button("Transmit")
	await expect("relay")
	await use_tool(4, main.level.pos("crack1") + Vector3(0, 0, 0.35), 0.1, 2.5, "crack 1")
	await use_tool(4, main.level.pos("crack2") + Vector3(0, 0, 0.35), 0.1, 2.5, "crack 2")
	await go("barrier")
	await expect("barrier")

	check(Game.collectibles.size() == 18, "collectibles %d/18" % Game.collectibles.size())
	check(Game.jobs.size() == 6, "jobs %d/6: %s" % [Game.jobs.size(), Game.jobs])

	var endings := {"return": "RETURN", "preserve": "PRESERVE", "purge": "PURGE"}
	var first := true
	for key in endings:
		if first:
			await go("console")
		else:
			main.load_slot("final")
			await in_level("ch6")
			await go("console")
		first = false
		await press_button(endings[key])
		await press_button("Yes.")
		check(Game.ending == key and UI.cine.visible, "ending did not start: " + key)
		UI.cine.finish()
		await frames(3)
		check(UI.cine.visible, "credits missing")
		UI.cine.finish()
		await frames(3)
		check(UI.modal_open(), "end menu missing")
		print("  ending reached: " + key)
		UI.close_all()

	# Chapter select, journal and title round trip.
	for id in Game.LEVEL_IDS:
		main.start_chapter(id)
		await frames(20)
		check(main.level.id == id and Game.health > 0, "chapter select " + id)
		await settle()
		UI.menus.journal()
		await frames(2)
		UI.close_all()
	check(main.load_slot("1") == null and Game.level_id == "prologue", "manual slot load")
	await frames(5)
	await settle()
	main.to_title()
	await frames(5)
