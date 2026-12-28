extends Node
## Walks the three set pieces with real input and physics, checking that every route works and
## that each hazard bites.   godot --headless --fixed-fps 60 --path . res://tests/SetPieces.tscn

var main
var checks := 0
var fails := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	await overflow()
	await race()
	await cistern()
	await pressline()
	await street()
	await gallery()
	await scenes()
	await resilience()
	print("%d checks, %d failures" % [checks, fails])
	Sfx.quit_game(1 if fails else 0)

func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  at ", main.level.player.global_position if main.level and main.level.player else "-")
	return ok

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func enter(id: String) -> void:
	main.start_chapter(id)
	await frames(3)
	UI.flush_dialogue()
	await frames(10)

## Walk in a straight line (slopes included) to the XZ position of `to`.
func walk(to: Vector3, label: String, run := false, limit := 900) -> bool:
	var p = main.level.player
	var t := 0
	while true:
		var d: Vector3 = to - p.global_position
		d.y = 0
		if d.length() < 0.3:
			break
		p.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		if run:
			Input.action_press("run")
		await frames(1)
		t += 1
		if t > limit:
			break
	Input.action_release("move_forward")
	Input.action_release("run")
	await frames(4)
	return check(t <= limit, "walk " + label)

func use(iid: String) -> bool:
	var ok: bool = main.level.use(iid)
	await frames(3)
	UI.flush_dialogue()
	return check(ok, "use " + iid)

func overflow() -> void:
	print("== The Overflow")
	await enter("i1")
	var l = main.level
	check(l.rising, "water starts rising")
	l.rising = false
	var p = l.player
	l.set_water(-0.4)
	var side := func(a: int, b: int, f: float) -> Vector3: return l.landing(a).lerp(l.landing(b), f)
	await walk(side.call(0, 1, 0.14), "foot of flight 1")
	await walk(l.landing(1), "flight 1")
	check(absf(p.global_position.y - 2.2) < 0.4, "reached landing 1 height")
	await use("bridge")
	await walk(side.call(1, 2, 0.14), "foot of flight 2")
	await walk(l.landing(2), "flight 2 over the swung bridge")
	check(absf(p.global_position.y - 4.4) < 0.4, "reached landing 2 height")
	await use("i1_bleed2")
	await walk(l.landing(3), "flight 3")
	await walk(side.call(3, 0, 0.12), "up to grating")
	await use("grate")
	await walk(l.landing(4), "flight 4")
	await walk(l.landing(5), "flight 5")
	await walk(l.landing(6), "flight 6")
	check(absf(p.global_position.y - 13.2) < 0.4, "reached the top")
	check(int(Game.flags.get("i1_landing", 0)) == 6, "landing checkpoints recorded")
	l.set_water(p.global_position.y + 1.6)
	l.rising = true
	await frames(3)
	check(l.water_y < p.global_position.y, "submersion drains back to a safe height")
	l.rising = false
	await use("exit")
	await frames(10)
	check(Game.level_id == "ch2" and Game.has("i1_done"), "leads to chapter 2")
	# Timing: the flood must be beatable walking, and dangerous if Morrow dawdles.
	await enter("i1")
	l = main.level
	l.player.teleport(l.landing(6))
	await frames(60 * 15)
	check(l.water_y > 2.0, "idling lets the water climb (%.1f)" % l.water_y)

## The real race: water rising, walking pace (no sprint), hold times honoured.
func race() -> void:
	for diff in [1, 2]:
		Game.difficulty = diff
		await enter("i1")
		var l = main.level
		var p = l.player
		check(Game.difficulty == diff and l.rising, "race on difficulty %d" % diff)
		var side := func(a: int, b: int, f: float) -> Vector3: return l.landing(a).lerp(l.landing(b), f)
		var margin := 99.0
		var stops := {1: "bridge", 4: "grate"}
		var route := [side.call(0, 1, 0.14), l.landing(1), side.call(1, 2, 0.14), l.landing(2), l.landing(3), side.call(3, 0, 0.12), l.landing(4), l.landing(5), l.landing(6)]
		var y0: float = p.global_position.y
		for i in route.size():
			await walk(route[i], "race leg %d" % i)
			margin = minf(margin, p.global_position.y + 1.35 - l.water_y)
			if i == 1:
				await frames(int(1.2 * 60) + 40)
				await use("bridge")
			if i == 5:
				await frames(int(1.4 * 60) + 40)
				await use("grate")
		check(p.global_position.y > 12.8, "walker reaches the top ahead of the flood, difficulty %d" % diff)
		print("  difficulty %d: closest call %.2f m, water at %.1f m" % [diff, margin, l.water_y])
	Game.difficulty = 1

func cistern() -> void:
	print("== The Great Cistern")
	await enter("i2")
	var l = main.level
	var p = l.player
	check(absf(p.global_position.y - l.DECK) < 0.4, "starts on the balcony")
	await walk(Vector3(26.5, 0, 38.6), "to filling sluice")
	await use("fill_south")
	await frames(60 * 6)
	check(absf(l.water_y - l.HIGH) < 0.05, "water rises to full")
	await walk(Vector3(23, 0, 38), "balcony")
	await walk(Vector3(23, 0, 25), "across pontoons to centre island")
	check(absf(p.global_position.y - l.DECK) < 0.5, "still dry on the centre island")
	await walk(Vector3(20.6, 0, 23.6), "to deep drain")
	await use("drain_mid")
	await frames(60 * 6)
	await walk(Vector3(25.4, 0, 23.6), "to lower wheel")
	await use("low_mid")
	await frames(60 * 6)
	check(absf(l.water_y - l.LOW) < 0.05, "water drains to low")
	await walk(Vector3(20, 0, 24), "causeway head")
	await walk(Vector3(15.75, 0, 24), "down to causeway")
	await walk(Vector3(15.75, 0, 28.6), "down to drowned floor")
	await walk(Vector3(15.5, 0, 32.4), "to the memorial")
	await use("memorial")
	check(Game.has("i2_memorial"), "memorial read")
	await walk(Vector3(15.75, 0, 28.6), "back to spur")
	await walk(Vector3(15.75, 0, 24.4), "back up to causeway")
	await walk(Vector3(9, 0, 24), "up to the west island")
	check(absf(p.global_position.y - l.DECK) < 0.5, "on the west island")
	await walk(Vector3(7.2, 0, 25.8), "to west sluice")
	await use("fill_west")
	await frames(60 * 9)
	await walk(Vector3(9, 0, 23), "west island edge")
	await walk(Vector3(9, 0, 5), "across the long pontoon chain")
	await walk(Vector3(23, 0, 5), "east to the gate")
	check(absf(p.global_position.y - l.DECK) < 0.5, "at the gate, dry")
	await use("exit")
	await frames(10)
	check(Game.level_id == "ch3", "leads to chapter 3")

func pressline() -> void:
	print("== The Press Line")
	await enter("i3")
	var l = main.level
	var p = l.player
	await walk(Vector3(11, 0, 52), "onto the belt")
	Game.health = 4
	# Walk under each press just after it lifts.
	for i in 4:
		var z: float = float(l.PRESSES[i])
		await walk(Vector3(11, 0, z + 2.2), "approach press %d" % i)
		var guard := 0
		while guard < 600 and not (l.press_depth(i) == 0.0 and fmod(l._t + l._press[i][3], 3.6) < 0.25):
			# Lean into the belt to hold position between presses.
			p.yaw = 0.0
			if p.global_position.z > z + 2.3:
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
			await frames(1)
			guard += 1
		await walk(Vector3(11, 0, z - 1.9), "under press %d" % i, true)
	check(Game.health == 4, "a timed run takes no damage (%d)" % Game.health)
	await walk(Vector3(11, 0, 19), "off the belt")
	await walk(Vector3(14.2, 0, 19.8), "to the brake")
	await use("belt")
	# A wrong plate collapses and costs a fall.
	await walk(Vector3(11, 0, 17), "span head")
	var hp := Game.health
	await walk(Vector3(9.55, 0, 15.25), "onto a rotten plate", false, 120)
	await frames(150)
	check(Game.health == hp - 1 and p.global_position.y > 5.0, "rotten plate drops him and he recovers")
	Game.health = 4
	await walk(Vector3(11, 0, 17), "span head again")
	var prev := 1
	for row in l.SAFE.size():
		var col: int = int(l.SAFE[row])
		var z: float = 15.25 - row * 1.5
		if col != prev:
			# Step sideways on the row just reached: move forward on the old column first.
			await walk(Vector3(9.55 + prev * 1.45, 0, z + 1.5), "stay", false, 120)
			await walk(Vector3(9.55 + col * 1.45, 0, z + 1.5), "sideways")
		await walk(Vector3(9.55 + col * 1.45, 0, z), "plate row %d" % row)
		prev = col
	await walk(Vector3(11, 0, 2.6), "far side")
	check(p.global_position.y > 5.6 and Game.health == 4, "safe route crosses unharmed (%d)" % Game.health)
	await use("exit")
	await frames(10)
	check(Game.level_id == "ch5", "leads to chapter 5")

func street() -> void:
	print("== Lantern Street")
	await enter("i4")
	var l = main.level
	var p = l.player
	var thing = l.enemies[0]
	check(thing.kind == "listener", "a Listener patrols")
	# Sound: wading is heard, the same walk on dry cobbles is not.
	thing.global_position = Vector3(16, 0, 37)
	thing.state = "patrol"
	p.teleport(Vector3(16, 0, 47), 0.0)
	await walk(Vector3(16, 0, 42), "wade into the flood")
	check(thing.state in ["investigate", "chase"], "splashing is heard (%s)" % thing.state)
	# Distraction: a bell draws it to the far side.
	thing.global_position = Vector3(16, 0, 24)
	thing.state = "patrol"
	p.teleport(Vector3(21.0, 0, 14.0), 0.0)
	await use("bell_north")
	check(thing.state == "investigate" and thing.goal.z > 40.0, "bell lures it away (%s %s)" % [thing.state, thing.goal])
	thing.process_mode = Node.PROCESS_MODE_DISABLED
	thing.global_position = Vector3(16, -20, 0)
	# Every fuse is reachable on foot.
	p.teleport(Vector3(16, 0, 34), 0.0)
	await walk(Vector3(11, 0, 34), "to picture house alley")
	await walk(Vector3(2.4, 0, 34), "down the alley")
	await use("fuse_picture")
	await walk(Vector3(11, 0, 34), "out of the alley")
	await walk(Vector3(11, 0, 14), "up the street")
	await walk(Vector3(2.4, 0, 14), "bakery alley")
	await use("fuse_bakery")
	await walk(Vector3(11, 0, 14), "back out")
	await walk(Vector3(20, 0, 20), "across")
	await walk(Vector3(29.6, 0, 20), "chemist alley")
	await use("fuse_chemist")
	await walk(Vector3(20, 0, 20), "back to street")
	await walk(Vector3(17, 0, 5.6), "to the tram")
	await use("exit")
	await frames(10)
	check(Game.level_id == "ch4", "leads to chapter 4")

## Dying, reloading and opening the journal inside each set piece; the new-game opening.
func resilience() -> void:
	print("== Resilience")
	for id in ["i1", "i2", "i3", "i4", "i5"]:
		await enter(id)
		await frames(30)
		UI.menus.journal()
		await frames(3)
		check(UI.modal_open(), id + ": journal opens")
		UI.close_all()
		main.checkpoint()
		Game.damage(99)
		await frames(20)
		UI.flush_dialogue()
		var p = main.level.player
		check(main.level.id == id and Game.health >= 2 and main.playing(), id + ": death returns to the checkpoint")
		await frames(90)
		check(Game.health >= 2 and p.global_position.y > -0.5 and not (main.level.water_surface(p.global_position) - p.global_position.y > 1.35), id + ": respawn is safe")
		check(main.load_slot("auto") == null and main.level.id == id, id + ": save reloads")
		await frames(10)
	# Mid-climb reload in the Overflow keeps the water below the landing.
	await enter("i1")
	main.level.player.teleport(main.level.landing(3))
	await frames(10)
	check(int(Game.flags.get("i1_landing", 0)) == 3, "landing 3 checkpoint")
	main.reload_checkpoint()
	await frames(10)
	var l = main.level
	check(l.rising and l.water_y < l.player.global_position.y - 1.0 and l.water_y > 2.0, "reload resumes the flood below the landing (%.1f)" % l.water_y)
	# New game: the directed prologue waits behind the story cards, then plays.
	UI.director.force = true
	main.new_game(1)
	await frames(60)
	check(UI.cine.visible and UI.director.active and UI.director.index == 0, "director waits behind the opening cards")
	UI.cine.finish()
	await frames(5)
	UI.director.skip_all()
	UI.director.force = false
	await frames(5)
	check(main.level.player.mode == "body" and main.level.player.cam.current, "skipping the prologue scene returns control")

## Steer the hand with the real movement input.
func crawl(to: Vector3, label: String) -> bool:
	var p = main.level.player
	var t := 0
	while p.mode == "hand" and t < 900:
		var d: Vector3 = to - p.hand.global_position
		d.y = 0
		if d.length() < 0.3:
			break
		p.hand.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await frames(1)
		t += 1
	Input.action_release("move_forward")
	await frames(2)
	return check(p.mode == "hand" and t < 900, "crawl " + label)

func gallery() -> void:
	print("== The Relay Gallery")
	await enter("i5")
	var l = main.level
	var p = l.player
	check(Game.has("has_hand"), "hand is available")
	await walk(Vector3(9, 0, 23.2), "to the hatch")
	await use("hatch")
	check(p.mode == "hand", "hand is through")
	# A live strip throws it back.
	while not l.powered(0):
		await frames(1)
	p.hand.global_position = Vector3(9, 0.05, 18)
	await frames(3)
	check(p.mode == "body", "live floor returns the hand")
	await use("hatch")
	for i in 2:
		var z: float = float(l.STRIPS[i])
		await crawl(Vector3(9, 0, z + 1.1), "to strip %d" % i)
		var guard := 0
		while guard < 600 and not (not l.powered(i) and fmod(l._clock + i * 1.6, 3.2) < 2.0):
			await frames(1)
			guard += 1
		await crawl(Vector3(9, 0, z - 1.1), "over strip %d" % i)
	await crawl(Vector3(16.8, 0, 13.4), "to relay A")
	await use("relay_power")
	check(Game.has("i5_a") and not l.powered(0) and not l.powered(1), "relay A cuts the floor power")
	# The unstalled scraper catches a hand left in its path.
	l._stall = 0.0
	p.hand.global_position = l.HUB + Vector3(cos(l._angle + 0.1), 0.02, sin(l._angle + 0.1)) * 2.5
	await frames(20)
	check(p.mode == "body", "scraper flicks the hand back")
	# Fetch the scraper stall from Morrow's side, then send the hand back.
	await walk(Vector3(15.0, 0, 24.6), "to the stall lever")
	await use("stall")
	await walk(Vector3(9, 0, 23.2), "back to the hatch")
	await use("hatch")
	await crawl(Vector3(9, 0, 13), "up the room")
	await crawl(Vector3(12, 0, 10.4), "to relay B")
	await use("relay_heart")
	await crawl(Vector3(7.0, 0, 11), "leave the hub")
	await crawl(Vector3(7.2, 0, 4.6), "to relay C")
	await use("relay_door")
	await frames(5)
	check(p.mode == "body" and Game.has("i5_c"), "door relay recalls the hand")
	await walk(Vector3(12, 0, 23.5), "to the open door")
	await walk(Vector3(12, 0, 20), "through the door")
	await walk(Vector3(15.5, 0, 12), "round the machinery")
	await walk(Vector3(12, 0, 3.6), "to the reservoir door")
	await use("exit")
	await frames(10)
	check(Game.level_id == "b1", "leads to the bell chamber")

## Every directed scene plays through to its end with the camera restored.
func scenes() -> void:
	print("== Directed scenes")
	var Scenes = load("res://scripts/levels/Scenes.gd")
	for spec in [["prologue", "intro"], ["ch1", "intro"], ["ch1", "pump_restart"], ["ch2", "intro"], ["ch3", "intro"], ["ch4", "intro"], ["ch4", "vale"], ["ch5", "intro"], ["ch6", "intro"], ["ch6", "final_talk"], ["ch6", "ending:return"], ["ch6", "ending:preserve"], ["ch6", "ending:purge"], ["i1", "opening"], ["i2", "opening"], ["i3", "opening"], ["i4", "opening"], ["i5", "opening"], ["b1", "opening"]]:
		main.start_chapter(spec[0])
		await frames(3)
		UI.flush_dialogue()
		var l = main.level
		var fn: String = spec[1]
		var shots: Array
		if fn == "opening":
			shots = l.opening()
		elif fn == "intro":
			shots = Scenes.intro(l)
		elif fn.begins_with("ending"):
			shots = Scenes.ending(l, fn.get_slice(":", 1))
		else:
			shots = Scenes.call(fn, l)
		var done := [false]
		UI.director.force = true
		UI.director.play(l, shots, func(): done[0] = true)
		var guard := 0
		while UI.directing() and guard < 60 * 120:
			await frames(1)
			guard += 1
		UI.director.force = false
		check(done[0] and shots.size() > 0 and l.player.cam.current and l.player.mode == "body", "%s %s plays and hands back control" % spec)
