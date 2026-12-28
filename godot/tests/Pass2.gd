extends Node
## Checks for the second enjoyment pass: visible ragpicker openings, Pip as a guide, the
## finale relay, and that saves from before these changes still load.
##   godot --headless --fixed-fps 60 --path . res://tests/Pass2.tscn
const RelayRules := preload("res://scripts/levels/RelayRules.gd")
const HALL := Vector3(33.0, 0, 19.0)
var main
var checks := 0
var fails := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	await coats()
	await pip()
	relay_rules()
	await relay_panel()
	await old_save()
	print("%d checks, %d failures" % [checks, fails])
	Sfx.quit_game(1 if fails else 0)

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func start(id: String, diff := 1) -> void:
	if UI.modal_open():
		UI.close_all()
	Game.difficulty = diff
	main.start_chapter(id)
	await frames(4)
	if UI.directing():
		UI.director.skip_all()
	UI.flush_dialogue()
	await frames(2)

func ragpicker():
	main.level._spawn_rag()
	await frames(2)
	var found = null
	for e in main.level.enemies:
		if found == null and e.kind == "ragpicker":
			found = e
		else:
			e.disperse(9999.0)
	found.set_physics_process(false)
	return found

# ------------------------------------------------------------ openings are visible
func coats() -> void:
	print("== coats")
	await start("ch2")
	var e = await ragpicker()
	check(e.coats != null and e.coats.get_child_count() > 0, "a ragpicker wears coats")
	# [state, reaction pause, open after strike, raised]
	for c in [["patrol", 0.0, true, false], ["investigate", 0.0, true, false], ["search", 0.0, true, false],
			["chase", 0.5, true, false], ["chase", 0.0, true, true], ["windup", 0.0, true, true],
			["strike", 0.0, true, true], ["recover", 0.0, true, false], ["recover", 0.0, false, true],
			["stagger", 0.0, true, false], ["stunned", 0.0, true, false]]:
		e.state = c[0]
		e._tele = c[1]
		e._open = c[2]
		await frames(20)
		check(e.coats.raised == c[3] and e.coats.raised == e.braced(), "coats in %s (pause %.1f, open %s)" % [c[0], c[1], c[2]])
		check(absf(e.coats.amount - (1.0 if c[3] else 0.0)) < 0.01, "coats finish moving in %s" % c[0])
	e.state = "chase"
	e._tele = 0.0
	await frames(20)
	for i in 3:
		e.hit()
	check(e.state == "chase" and e._deflections == 3, "three swallowed blows are counted")
	e.state = "recover"
	e._open = true
	check(e.hit() and e._deflections == 0, "a landed blow resets the count")
	var advice: String = main.level._rag_advice()
	check(advice.contains("Coats") and not advice.contains("One wrench hit staggers"), "Standard advice states the real rule: " + advice)
	await start("ch2", 0)
	e = await ragpicker()
	e.state = "chase"
	e._tele = 0.0
	await frames(20)
	check(not e.coats.raised, "Story never raises the coats")
	check(main.level._rag_advice().contains("One wrench hit staggers"), "Story keeps the old advice, which is true there")

# ------------------------------------------------------------ Pip
func calm() -> void:
	for e in main.level.enemies:
		e.disperse(99999.0)

func pip() -> void:
	print("== pip")
	for id in ["ch2", "ch3", "ch4", "ch5"]:
		await start(id)
		check(main.level.pip != null and main.level.pip_guide != null, "Pip comes along in " + id)
		var reachable := 0
		var from: Vector3 = main.level.player.global_position
		var things: Dictionary = main.level.pip_guide.lost_things()
		for k in things:
			reachable += int(not main.level.pip_guide.route(from, things[k]).is_empty())
		check(reachable > 0, "%s: at least one lost thing has a walkable route from the start (%d/%d)" % [id, reachable, things.size()])
	await start("prologue")
	check(main.level.pip == null, "no Pip before he is rescued")

	await start("ch2")
	calm()
	var level = main.level
	var guide = level.pip_guide
	var p = level.player
	var things: Dictionary = guide.lost_things()
	check("whistle" in things and "scene_ch2_0" in things, "keepsakes and unread scenes both count as lost")
	# Stand somewhere a few metres of walking from a lost thing.
	var from: Vector3 = p.global_position
	var target := ""
	var far := 0.0
	for k in things:
		var r: Array = guide.route(from, things[k])
		if not r.is_empty() and r[0] > far:
			far = r[0]
			target = k
	var path: Array = guide.route(from, things[target])[1]
	var back: int = maxi(0, path.size() - 7)
	p.teleport(path[back])
	level.pip.position = path[back]
	await frames(60)
	check(guide.target != "", "Pip notices a lost thing within sniffing distance")
	var goal: Vector3 = guide.lost_things()[guide.target]
	var walls := 0
	var far_ahead := 0.0
	for i in 360:
		await frames(1)
		walls += int(not level.walkable(level.to_cell(level.pip.position)))
		far_ahead = maxf(far_ahead, level.pip.position.distance_to(p.global_position))
	check(walls == 0, "he keeps to walkable floor (%d frames off it)" % walls)
	check(far_ahead <= guide.LEASH + 1.0, "he waits instead of running off (%.1f m)" % far_ahead)
	check(Game.has("pip_led"), "the first lead explains itself once")
	p.teleport(goal + (p.global_position - goal).limit_length(2.0))
	await frames(240)
	check(Vector2(level.pip.position.x - goal.x, level.pip.position.z - goal.z).length() < 1.6, "he reaches the thing and waits by it (%.1f m)" % level.pip.position.distance_to(goal))

	await frames(60 * 45)
	check(guide.calls == guide.CALLS, "an ignored find stops being announced after %d calls (%d)" % [guide.CALLS, guide.calls])

	# Threats: no leading while something is after Morrow.
	var e = await ragpicker()
	e.state = "chase"
	await frames(40)
	check(guide.target == "", "he does not lead into trouble")
	e.disperse(9999.0)

	# Petting asks for more than he volunteers.
	await start("ch2")
	calm()
	guide = main.level.pip_guide
	guide.ask()
	check(guide.asked > 0.0, "petting sends him searching the whole district")
	await frames(40)
	check(guide.target != "", "a petted Pip leads somewhere")
	for cid in main.level.collect_nodes.keys():
		Game.collect(cid)
		main.level.collect_nodes[cid].queue_free()
		main.level.collect_nodes.erase(cid)
	for i in 4:
		Game.set_flag("scene_ch2_%d" % i)
	guide.asked = 0.0
	await frames(40)
	check(guide.lost_things().is_empty() and guide.target == "", "nothing lost, nothing to lead to")
	guide.ask()
	check(guide.asked == 0.0, "he says so instead of searching")

# ------------------------------------------------------------ relay
func relay_rules() -> void:
	print("== relay rules")
	check(not RelayRules.solved(RelayRules.START.duplicate()), "the relay does not start solved")
	var solutions: Array = []
	var seen := {}
	for a in 3:
		for b in 3:
			for c in 3:
				var s: Array = RelayRules.START.duplicate()
				for i in a:
					RelayRules.turn(s, 0)
				for i in b:
					RelayRules.turn(s, 1)
				for i in c:
					RelayRules.turn(s, 2)
				seen[str(s)] = true
				if RelayRules.solved(s):
					solutions.append([a, b, c])
	check(seen.size() == 27, "no position is a dead end (%d/27 reachable)" % seen.size())
	check(solutions == [[1, 2, 2]], "exactly one combination of coil turns works: %s" % [solutions])
	for coil in 3:
		var s: Array = RelayRules.START.duplicate()
		var found := false
		for i in 12:
			RelayRules.turn(s, coil)
			found = found or RelayRules.solved(s)
		check(not found, "hammering coil %s alone never solves it" % RelayRules.COILS[coil])
	check(RelayRules.false_voice([1, 1, 0]) == "A" and RelayRules.false_voice(RelayRules.TARGET) == "", "false voices are recognised, the true one is not one")

func buttons() -> Array:
	var out: Array = []
	var stack: Array = [UI.root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and n.is_visible_in_tree():
			out.append(n)
		stack.append_array(n.get_children())
	return out

func press(prefix: String) -> void:
	for b in buttons():
		if b.text.begins_with(prefix):
			b.pressed.emit()
			await frames(2)
			return
	check(false, "button " + prefix)

func card_shown() -> bool:
	var stack: Array = [UI.root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and n.text.begins_with("Training card") and n.is_visible_in_tree():
			return true
		stack.append_array(n.get_children())
	return false

func relay_panel() -> void:
	print("== relay panel")
	await start("ch6")
	var level = main.level
	Game.set_flag("vale_safe")
	level.refresh()
	var slow: float = level.sweep_pause()
	check(level.use("relay"), "the relay opens")
	await frames(3)
	check(not card_shown(), "Standard does not print the answer")
	await press("Transmit")
	check(not card_shown() and not Game.has("relay"), "one wrong send gets a nudge, not the answer")
	await press("Coil A")
	await press("Step away")
	check(level._relay["state"] != RelayRules.START, "coil positions survive stepping away")
	level.use("relay")
	await frames(3)
	await press("Transmit")
	check(card_shown(), "a second wrong send puts the training card up")
	await press("Reset coils")
	check(level._relay["state"] == RelayRules.START, "reset restores the start")
	for coil in ["Coil A", "Coil B", "Coil B", "Coil C", "Coil C"]:
		await press(coil)
	await press("Transmit")
	check(Game.has("relay") and not UI.modal_open(), "the true signal is accepted")
	check(level.sweep_pause() == slow + level.CALM, "the sweep slows once the relay is true")
	await start("ch6", 0)
	Game.set_flag("vale_safe")
	main.level.refresh()
	main.level.use("relay")
	await frames(3)
	check(card_shown(), "Story shows the training card from the start")
	UI.close_all()

# ------------------------------------------------------------ old saves
func old_save() -> void:
	print("== old save")
	await start("ch3")
	var snap: Dictionary = Game.snapshot()
	for k in ["pip_led", "openings_taught"]:
		snap["flags"].erase(k)
	var file := FileAccess.open(Game.slot_path("2"), FileAccess.WRITE)
	file.store_string(JSON.stringify(snap))
	file.close()
	Game.new_game(1)
	check(Game.load_from("2"), "a save in the unchanged format loads")
	main.start_level(Game.level_id, true)
	await frames(10)
	check(not Game.has("pip_led"), "the file really lacked the new flag")
	check(main.level.id == "ch3" and main.level.pip != null, "Pip is there after loading a mid-game save")
