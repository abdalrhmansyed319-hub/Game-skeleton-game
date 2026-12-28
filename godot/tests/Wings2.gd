extends Node
## The three designed side wings, played with real movement and real button presses.
##   godot --headless --fixed-fps 60 --path . res://tests/Wings2.tscn

const F := preload("res://scripts/levels/annex/FloatRules.gd")
const L := preload("res://scripts/levels/annex/LampRules.gd")

var main
var checks := 0
var fails := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	await float_works()
	await lamp_ward()
	await echo_archive()
	await old_saves()
	print("%d checks, %d failures" % [checks, fails])
	Sfx.quit_game(1 if fails else 0)

func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		var r = main.level.annex
		print("FAIL: ", what, "  cell ", r.player_cell() if r else null)
	return ok

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func enter(id: String) -> Node3D:
	main.start_chapter(id)
	await frames(3)
	UI.flush_dialogue()
	for e in main.level.enemies:
		e.disperse(9999.0)
	await frames(5)
	return main.level.annex

func walk(to: Vector3, label: String, limit := 600) -> bool:
	var p = main.level.player
	var t := 0
	while t <= limit:
		var d: Vector3 = to - p.global_position
		d.y = 0
		if d.length() < 0.22:
			break
		p.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await frames(1)
		t += 1
	Input.action_release("move_forward")
	await frames(6)
	return t <= limit or check(false, "walk " + label)

## Cell-by-cell walk along the shortest route the room allows.
func go(r: Node3D, goal: Vector2i, ok: Callable) -> bool:
	var from: Vector2i = r.player_cell()
	var prev := {from: from}
	var q: Array = [from]
	while not q.is_empty() and not prev.has(goal):
		var c: Vector2i = q.pop_front()
		for d in F.STEPS:
			var n: Vector2i = c + d
			if not prev.has(n) and ok.call(n):
				prev[n] = c
				q.append(n)
	if not prev.has(goal):
		return check(false, "no route %s -> %s" % [from, goal])
	var path: Array = []
	var c := goal
	while c != from:
		path.push_front(c)
		c = prev[c]
	for n in path:
		await walk(r.at(n), "cell %s" % n)
	return check(r.player_cell() == goal, "arrived at %s" % goal)

## Face a thing, confirm the game's own prompt offers it, then press (or hold) interact.
func press(iid: String, hold := 0) -> bool:
	var p = main.level.player
	var i = main.level.find_interact(iid)
	if i == null:
		return check(false, "no interaction " + iid)
	var d: Vector3 = i.global_position - p.global_position
	if Vector2(d.x, d.z).length() > 0.1:
		p.yaw = atan2(-d.x, -d.z)
	await frames(4)
	var ok := check(p.target != null and p.target.id == iid, "prompt offers %s (has %s)" % [iid, p.target.id if p.target else "nothing"])
	Input.action_press("interact")
	await frames(3 + hold)
	Input.action_release("interact")
	await frames(3)
	UI.flush_dialogue()
	return ok

# ------------------------------------------------------------------ crates and currents
func solve(goal: Vector2i, allow_bars := true) -> Array:
	var start := [F.START, F.CRATES.duplicate(), [false, false]]
	var seen := {str(start): []}
	var queue: Array = [start]
	var head := 0
	while head < queue.size():
		var s: Array = queue[head]
		head += 1
		var path: Array = seen[str(s)]
		if s[0] == goal:
			return path
		var next: Array = []
		for d in F.STEPS:
			if F.walkable(s[0] + d, s[1]):
				next.append([["walk", s[0] + d], [s[0] + d, s[1], s[2]]])
		for i in s[1].size():
			if F.can_push(s[0], s[1], s[2], i):
				next.append([["push", i], [s[0], F.push(s[0], s[1], s[2], i), s[2]]])
		for k in 2:
			if allow_bars and s[0] == F.LEVERS[k]:
				var b: Array = s[2].duplicate()
				b[k] = not b[k]
				next.append([["lever", k], [s[0], F.release(s[1], b), b]])
		for n in next:
			var key := str(n[1])
			if not seen.has(key):
				seen[key] = path + [n[0]]
				queue.append(n[1])
	return []

## Explores every reachable state and returns how many can neither reach the recall lever nor
## (by any sequence of actions) a state that can.
func soft_locks() -> Array:
	var start := [F.START, F.CRATES.duplicate(), [false, false]]
	var ids := {str(start): 0}
	var states: Array = [start]
	var back: Array = [[]]
	var good: Array = []
	var head := 0
	while head < states.size():
		var s: Array = states[head]
		var next: Array = []
		for d in F.STEPS:
			if F.walkable(s[0] + d, s[1]):
				next.append([s[0] + d, s[1], s[2]])
		for i in s[1].size():
			if F.can_push(s[0], s[1], s[2], i):
				next.append([s[0], F.push(s[0], s[1], s[2], i), s[2]])
		for k in 2:
			if s[0] == F.LEVERS[k]:
				var b: Array = s[2].duplicate()
				b[k] = not b[k]
				next.append([s[0], F.release(s[1], b), b])
		for n in next:
			var key := str(n)
			if not ids.has(key):
				ids[key] = states.size()
				states.append(n)
				back.append([])
			back[ids[key]].append(head)
		var d: Vector2i = s[0] - F.RESET
		if absi(d.x) + absi(d.y) <= 1:
			good.append(head)
		head += 1
	var seen := {}
	for g in good:
		seen[g] = true
	while not good.is_empty():
		var c: int = good.pop_back()
		for q in back[c]:
			if not seen.has(q):
				seen[q] = true
				good.append(q)
	return [states.size() - seen.size(), states.size()]

func play_float(r: Node3D, plan: Array) -> void:
	for a in plan:
		match a[0]:
			"walk":
				await walk(r.at(a[1]), "float %s" % a[1])
			"push":
				var before: Array = r.crates.duplicate()
				await press("crate%d" % a[1])
				check(r.crates != before, "crate %d moved" % a[1])
				await frames(200)
			"lever":
				await press("bar%d" % a[1])
				await frames(60)

func float_works() -> void:
	print("== The Float Works")
	var main_plan := solve(F.GOAL)
	var secret_plan := solve(F.SECRET)
	check(main_plan.size() > 20, "solver: interlock reachable (%d actions)" % main_plan.size())
	check(secret_plan.size() > 20, "solver: secret reachable")
	check(solve(F.GOAL, false).is_empty(), "solver: cannot be done without the sluice bars")
	var locks := soft_locks()
	check(locks[0] == 0, "no soft locks: recall is reachable from all %d states (%d stuck)" % [locks[1], locks[0]])
	print("  %d states explored, %d soft-locked" % [locks[1], locks[0]])
	var r := await enter("ch2")
	var p = main.level.player
	p.teleport(r.at(F.START))
	await frames(5)
	# Deep water really stops him.
	p.teleport(r.at(Vector2i(2, 4)))
	await frames(5)
	p.yaw = -PI / 2.0
	Input.action_press("move_forward")
	await frames(90)
	Input.action_release("move_forward")
	check(r.player_cell() == Vector2i(2, 4), "open channel cannot be waded")
	p.teleport(r.at(F.RESET + Vector2i(1, 0)))
	await frames(5)
	await press("float_reset", 70)
	p.teleport(r.at(F.START))
	await frames(10)
	await play_float(r, main_plan)
	check(r.player_cell() == F.GOAL, "walked the whole solution to the interlock")
	check(p.global_position.y < 0.3 and p.global_position.y > -0.3, "stayed on top of the crates")
	await press("winch_ch2", 60)
	check(Game.has("wing_ch2"), "wing solved")
	# Secret route, plus persistence of crates through a checkpoint reload.
	r = await enter("ch2")
	p = main.level.player
	p.teleport(r.at(F.START))
	await frames(5)
	var cut := 0
	for k in secret_plan.size():
		if secret_plan[k][0] == "push":
			cut = k + 1
			break
	await play_float(r, secret_plan.slice(0, cut))
	var saved: Array = r.crates.duplicate()
	main.checkpoint()
	main.reload_checkpoint()
	await frames(8)
	UI.flush_dialogue()
	r = main.level.annex
	check(r.crates == saved, "crate positions survive save and reload")
	p = main.level.player
	await play_float(r, secret_plan.slice(cut))
	await press("secret_float")
	check(Game.has("secret_float"), "secret tin found")
	var back: Vector2i = r.player_cell()
	check(back == F.SECRET, "at the secret")
	p.teleport(r.at(F.LEVERS[0]))
	await frames(5)
	await press("bar0")
	await press("bar0")

# ------------------------------------------------------------------ light
func lamp_ward() -> void:
	print("== The Lamp Ward")
	var solutions: Array = []
	for a in 4:
		for b in 4:
			for m in 16:
				var mir := [m & 1, (m >> 1) & 1, (m >> 2) & 1, (m >> 3) & 1]
				if L.eyes_lit([a, b], mir) == 3:
					solutions.append([[a, b], mir])
	check(solutions.size() == 1, "solver: exactly one winning arrangement of 256 (%d)" % solutions.size())
	check(L.eyes_lit(L.START_LAMPS, L.START_MIRRORS) == 1, "opens with one eye lit, as a demonstration")
	var r := await enter("ch4")
	var p = main.level.player
	var open := func(c: Vector2i): return L.open_cell(c)
	# The dark bites; the light shelters.
	Game.difficulty = 1
	p.teleport(r.at(L.ENTRY))
	Game.health = Game.max_health()
	var hp := Game.health
	await frames(60 * 16)
	check(Game.health < hp, "clickers reach Morrow in the dark")
	Game.health = Game.max_health()
	var safe: Vector2i = r.lit.keys().filter(func(c): return L.open_cell(c))[0]
	for c in r.crawlers:
		c["rig"].position = r.at(c["home"])
		c["cool"] = 0.0
	p.teleport(r.at(safe))
	hp = Game.health
	await frames(60 * 12)
	check(Game.health == hp, "no damage while standing in a beam")
	var caught := false
	for c in r.crawlers:
		caught = caught or r.lit.has(r.local_cell(c["rig"].position))
	check(not caught, "clickers will not rest in the light")
	# Solve it by walking to each device. Clickers are held off so the logic is what is measured.
	for c in r.crawlers:
		c["cool"] = 9999.0
	p.teleport(r.at(L.ENTRY))
	await frames(5)
	var sol: Array = solutions[0]
	var total := 0
	var devices: Array = []
	for i in 2:
		devices.append(["lamp%d" % i, L.LAMPS[i], posmod(sol[0][i] - L.START_LAMPS[i], 4)])
	for i in 4:
		devices.append(["mirror%d" % i, L.MIRRORS[i], posmod(sol[1][i] - L.START_MIRRORS[i], 2)])
	for dev in devices:
		if dev[2] == 0:
			continue
		var from: Vector2i = r.player_cell()
		for d in L.DIRS:
			var n: Vector2i = dev[1] + d
			if L.open_cell(n):
				await go(r, n, open)
				break
		for k in dev[2]:
			await press(dev[0])
			total += 1
	print("  solved in %d turns" % total)
	check(Game.has("wing_ch4"), "three eyes open the interlock")
	check(not r.crawlers[0]["rig"].visible, "ward falls quiet")

# ------------------------------------------------------------------ echoes
func echo_walkable(r: Node3D) -> Callable:
	return func(c: Vector2i):
		if c.x < 0 or c.y < 0 or c.x >= 20 or c.y >= 10 or r.MAP[c.y][c.x] == "#":
			return false
		for id in r.RECORDERS:
			if r.RECORDERS[id][0] == c:
				return false
		for id in r.GATES:
			if r.GATES[id]["cell"] == c and not r.gate_open(id):
				return false
		return true

func beside(r: Node3D, rid: String) -> Vector2i:
	return r.RECORDERS[rid][0] + Vector2i(0, 1)

func echo_archive() -> void:
	print("== The Echo Archive")
	var r := await enter("ch5")
	var p = main.level.player
	var ok := echo_walkable(r)
	p.teleport(r.at(Vector2i(9, 0)))
	await frames(5)
	# Lesson 1: an echo can hold a plate.
	await go(r, r.PLATES["p1"], ok)
	check(r.gate_open("g1"), "standing on yellow opens the first gate")
	await go(r, Vector2i(4, 2), ok)
	check(not r.gate_open("g1"), "and it shuts when he leaves")
	await go(r, beside(r, "r1"), ok)
	await press("r1")
	check(r.recording == "r1", "recording")
	await go(r, r.PLATES["p1"], ok)
	await press("stop_echo")
	check(r.recording == "" and r.echoes.size() == 1, "one echo left behind")
	var w := 0
	while not r.gate_open("g1") and w < 1500:
		await frames(1)
		w += 1
	check(r.gate_open("g1"), "the echo holds the gate")
	await go(r, Vector2i(4, 5), ok)
	check(Game.has("echo_g1"), "first gate jams open")
	# Lesson 2: an echo keeps your pauses. Orange, wait, green.
	await go(r, beside(r, "r2"), ok)
	await press("r2")
	await go(r, r.PLATES["p2"], ok)
	await frames(60 * 4)
	await go(r, r.PLATES["p3"], ok)
	await press("stop_echo")
	var t := 0
	while not r.gate_open("g2") and t < 600:
		await frames(1)
		t += 1
	check(r.gate_open("g2"), "echo on orange opens the inner gate")
	check(not r.gate_open("g3"), "outer gate still shut")
	await go(r, Vector2i(7, 7), ok)
	t = 0
	while not r.gate_open("g3") and t < 900:
		await frames(1)
		t += 1
	check(r.gate_open("g3"), "echo walks on to green by itself")
	await go(r, Vector2i(11, 7), ok)
	check(Game.has("echo_g3"), "through the airlock")
	# Lesson 3: two echoes.
	check(not r.gate_open("g4"), "small gate shut without violet")
	await go(r, beside(r, "r3"), ok)
	await press("r3")
	await go(r, r.PLATES["p5"], ok)
	await press("stop_echo")
	await press("r3")
	t = 0
	while not r.gate_open("g4") and t < 900:
		await frames(1)
		t += 1
	check(r.gate_open("g4"), "first echo holds violet while the second is recorded")
	await go(r, r.PLATES["p4"], ok)
	await press("stop_echo")
	check(r.echoes.size() == 2, "two echoes")
	t = 0
	while not r.gate_open("g5") and t < 900:
		await frames(1)
		t += 1
	check(r.gate_open("g5"), "blue and violet together open the last gate")
	await go(r, Vector2i(18, 8), ok)
	check(Game.has("echo_g5"), "last gate jams")
	await go(r, r.RECORDERS["r3"][0] + Vector2i(7, 1), ok)
	await press("secret_echo")
	check(Game.has("secret_echo"), "Elly's recording found")
	# The combined finale: the winch reads only in light, and the lamp needs someone on the white plate.
	var winch = main.level.find_interact("winch_ch5")
	check(not winch.enabled(), "winch is dead while the lamp is dark")
	for c in r.crawlers:
		c["cool"] = 0.0
		c["rig"].position = r.at(c["home"])
	p.teleport(r.at(Vector2i(17, 7)))
	Game.health = Game.max_health()
	var hp := Game.health
	await frames(60 * 9)
	check(Game.health < hp, "clickers hunt him in the dark hall")
	Game.health = Game.max_health()
	p.teleport(r.at(r.RECORDERS["r3"][0] + Vector2i(0, 1)))
	await frames(10)
	await press("r3")
	await go(r, r.EYE_PLATE, ok)
	await press("stop_echo")
	var u := 0
	while not winch.enabled() and u < 900:
		await frames(1)
		u += 1
	check(winch.enabled() and r.lit.size() == 4, "an echo on the white plate lights the lamp")
	await go(r, Vector2i(17, 7), ok)
	await press("winch_ch5", 60)
	if not Game.has("wing_ch5"):
		print("  debug target=", p.target.id if p.target else null, " dlg=", UI.dialogue_active(), " paused=", get_tree().paused, " mode=", p.mode, " g5=", Game.has("echo_g5"))
	check(Game.has("wing_ch5"), "wing solved")
	# Recall rescues a botched airlock, and latched gates survive a reload.
	r = await enter("ch5")
	p = main.level.player
	Game.flags["echo_g1"] = true
	main.checkpoint()
	main.reload_checkpoint()
	await frames(8)
	r = main.level.annex
	check(r.gate_open("g1"), "latched gate restored")
	p = main.level.player
	p.teleport(r.at(Vector2i(8, 6)))
	await frames(5)
	await press("echo_recall")
	check(r.local_cell(p.global_position).x < 6, "recall returns him to the recorder")

# ------------------------------------------------------------------ saves from 0.6.0
func old_saves() -> void:
	print("== saves made before the wings changed")
	await enter("ch2")
	var d: Dictionary = Game.snapshot()
	d.erase("layout")
	d["checkpoint_pos"] = [75.0, 0.0, 19.0]   # inside the old manifold room
	d["flags"]["has_hat"] = true
	Game.restore(d)
	check(Game.checkpoint_pos.is_empty(), "old position is discarded")
	check(Game.flags.get("has_hat", false), "progress is kept")
	d["layout"] = Game.LAYOUT_VERSION
	Game.restore(d)
	check(Game.checkpoint_pos.size() == 3, "current saves keep their position")
