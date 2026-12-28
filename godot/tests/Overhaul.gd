extends Node
## 1.0.0 checks: locker memory, knuckler rallying, bell learning, the Press Line overhaul
## (die block, reversible belt, double-stamping press), Relay Gallery power routing and
## the insulated parking pad, and boss cord learning.
##   godot --headless --fixed-fps 60 --path . res://tests/Overhaul.tscn
var main
var checks := 0
var fails := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	await input_buffering()
	await interaction_stickiness()
	await locker_memory()
	await knuckler_rally()
	await bell_learning()
	await pressline_overhaul()
	await relay_overhaul()
	await boss_cords()
	await refinement_checks()
	print("%d checks, %d failures" % [checks, fails])
	Sfx.quit_game(1 if fails else 0)

func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)
	return ok

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func enter(id: String) -> void:
	main.start_chapter(id)
	await frames(3)
	UI.flush_dialogue()
	await frames(10)

func until(cond: Callable, limit := 600) -> bool:
	for i in limit:
		if cond.call():
			return true
		await frames(1)
		UI.flush_dialogue()
	return false

## The only live creature of the given kind, placed and reset (from tests/Combat.gd).
func solo(kind: String, at: Vector3):
	var found = null
	for e in main.level.enemies:
		if e.kind == kind and found == null:
			found = e
		else:
			e.disperse(9999.0)
	found.patrol = [at, at]
	found.visible = true
	found.collision_layer = 8
	found.reset()
	found._attack_cd = 0.0
	return found

func rag_setup():
	await enter("ch2")
	main.level._spawn_rag()
	await frames(3)
	var p = main.level.player
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p.lamp_on = false
	return solo("ragpicker", Vector3(37.0, 0, 9.0))

func input_buffering() -> void:
	print("== input buffering")
	await enter("ch1")
	var p = main.level.player
	p._clear_buffers()
	p._buffer_action("use")
	check(p._buffer_use > 0.0 and p._take_buffer("use") and not p._take_buffer("use"), "a buffered use press is consumed once")
	p._buffer_action("dodge", Vector3.RIGHT)
	check(p._buffer_dodge > 0.0 and p._buffer_dir == Vector3.RIGHT, "a buffered dodge remembers its direction")
	p._clear_buffers()
	check(p._buffer_use == 0.0 and p._buffer_dodge == 0.0, "teleports and the test reset clear stale buffers")
	Game.select_tool("wrench")
	p.mode = "body"
	p._stagger = 0.0
	p._hit_in = -1.0
	p._use_cd = 0.12
	p._clear_buffers()
	p._buffer_action("use")
	p._update_actions(0.0)
	check(p._hit_in < 0.0, "buffered wrench press waits out the swing cooldown")
	p._use_cd = 0.0
	p._update_actions(0.0)
	check(p._hit_in > 0.0, "buffered wrench press swings when the cooldown ends")
	p._hit_in = -1.0
	p._use_cd = 0.0
	# The first 0.12 s of a dodge is the invulnerable window; the rest is movement.
	Game.health = Game.max_health()
	p._iframes = 0.0
	p._stagger = 0.0
	p.guarding = false
	p._guard_broken = 0.0
	p._dodge_t = 0.24
	check(p.receive_attack(1, p.global_position + Vector3.RIGHT) == "dodged" and Game.health == Game.max_health(), "a dodge started for the strike contact is invulnerable")
	p._dodge_t = 0.18
	check(p.receive_attack(1, p.global_position + Vector3.RIGHT) == "hit" and Game.health < Game.max_health(), "a late dodge is movement only, not invulnerability")
	Game.health = Game.max_health()
	p._iframes = 0.0
	p._stagger = 0.0
	p._dodge_t = 0.0
	# Presses made while a vault owns the body are buffered instead of dropped.
	p.mode = "busy"
	p._clear_buffers()
	p._hit_in = -1.0
	p._use_cd = 0.0
	Input.action_press("dodge")
	Input.action_press("use")
	# A press only reads as "just pressed" on the next physics frame.
	await frames(2)
	Input.action_release("dodge")
	Input.action_release("use")
	check(p._buffer_dodge > 0.0 and p._buffer_use > 0.0, "dodge and use presses during a vault are buffered")
	p.mode = "body"
	p._update_actions(0.0)
	check(p._hit_in > 0.0, "a use press buffered during a vault swings afterwards")
	p.mode = "body"
	p._hit_in = -1.0
	p._use_cd = 0.0
	p._dodge_cd = 0.0
	p._dodge_t = 0.0
	p._stagger = 0.0
	p._clear_buffers()


func interaction_stickiness() -> void:
	print("== interaction target stickiness")
	await enter("ch2")
	var l = main.level
	var p = l.player
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p.yaw = -PI / 2.0
	p._clear_buffers()
	var saved_interacts: Array = l.interacts.duplicate()
	var interactable_script = load("res://scripts/world/Interactable.gd")
	var near_a = interactable_script.new()
	near_a.id = "test_near"
	near_a.prompt = "Near"
	near_a.radius = 2.5
	l.add_child(near_a)
	near_a.global_position = Vector3(34.0, 0, 9.0)
	var current_b = interactable_script.new()
	current_b.id = "test_current"
	current_b.prompt = "Current"
	current_b.radius = 2.5
	l.add_child(current_b)
	current_b.global_position = Vector3(34.25, 0, 9.0)
	l.interacts = [near_a, current_b]
	p.target = current_b
	p._update_interaction(0.001)
	check(p.target == current_b, "the current prompt survives a slightly closer candidate")
	current_b.global_position = Vector3(34.8, 0, 9.0)
	p._update_interaction(0.001)
	check(p.target == near_a, "the prompt moves to a clearly closer candidate")
	l.interacts = saved_interacts
	near_a.queue_free()
	current_b.queue_free()
	p.target = null

func locker_memory() -> void:
	print("== locker memory")
	var e = await rag_setup()
	var p = main.level.player
	# Open floor: the original spot has masonry between the two, so nothing could be "watched".
	p.teleport(Vector3(33.0, 0, 19.0), -PI / 2.0)
	e.global_position = Vector3(37.0, 0, 19.0)
	await frames(1)
	e.state = "patrol"
	e.rig.rotation.y = PI / 2.0
	e.awareness = 0.6
	e.saw_hide(p.global_position, Vector3(-2.7, 0, 0))
	check(e.state == "investigate", "a watched locker is investigated (%s)" % e.state)
	check(e.goal.distance_to(p.global_position) < 0.01, "goal is the locker it saw")
	check(e._wary_t > 0.0, "it stays wary after the locker")
	e._begin_search()
	check(not e._search.is_empty() and e._search[0].distance_to(p.global_position) < 0.6, "search checks the locker first (%s)" % str(e._search))

func knuckler_rally() -> void:
	print("== knuckler rally")
	await enter("ch3")
	var l = main.level
	var p = l.player
	var a = l.spawn("knuckler", [Vector3(20, 0, 20), Vector3(20, 0, 20)])
	var b = l.spawn("knuckler", [Vector3(24, 0, 20), Vector3(24, 0, 20)])
	await frames(3)
	a.goal = p.global_position
	a.heading = Vector3.ZERO
	a.state = "chase"
	a._call_cd = 0.0
	b.state = "patrol"
	b._call_cd = 0.0
	a._call_others()
	check(b.state == "investigate" and b.goal.distance_to(p.global_position) < 0.6, "the other knuckler comes to the call (%s)" % b.state)
	check(a._call_cd > 0.0, "rallying has a cooldown")
	a.disperse(9999.0)
	b.disperse(9999.0)

func bell_learning() -> void:
	print("== bell learning (Lantern Street)")
	await enter("i4")
	var l = main.level
	check(l.bell_radius("bell_north") == 60.0, "a fresh bell carries across the street")
	check(l.marker.distance_to(Vector3(2.0, 0, 34.0)) < 0.01, "the work order marks the nearest remaining fuse")
	l._bell_rings["bell_north"] = 1
	check(l.bell_radius("bell_north") == 26.0 and l.bell_cooldown("bell_north") == 14.0, "second ring is weaker and slower")
	l._bell_rings["bell_north"] = 5
	check(l.bell_radius("bell_north") == 10.0, "third ring barely carries")
	l._bell_rings["bell_north"] = 0
	var thing = l.enemies[0]
	thing.global_position = Vector3(16, 0, 24)
	thing.state = "patrol"
	l.player.teleport(Vector3(21.0, 0, 14.0), 0.0)
	check(l.use("bell_north"), "bell cord usable")
	check(thing.state == "investigate" and thing.goal.z > 40.0, "first ring lures it away (%s %s)" % [thing.state, thing.goal])
	check(l.bell_rings("bell_north") == 1, "the ring is remembered")

func depth_at(l, i: int, c: float) -> float:
	l._t = c - float(l._press[i][3])
	return l.press_depth(i)

func pressline_overhaul() -> void:
	print("== Press Line overhaul")
	await enter("i3")
	var l = main.level
	check(absi(depth_at(l, 3, 1.6) - 0.5) < 0.01, "last press: first stamp falling")
	check(depth_at(l, 3, 1.9) == 1.0, "last press: first stamp down")
	check(depth_at(l, 3, 2.5) == 0.0, "last press: brief lift between stamps")
	check(absi(depth_at(l, 3, 2.85) - 0.5) < 0.01, "last press: second stamp falling")
	check(depth_at(l, 3, 3.1) == 1.0, "last press: second stamp down")
	check(depth_at(l, 0, 1.0) == 0.0, "ordinary presses keep their rhythm")
	depth_at(l, 3, 0.2)
	check(l.press_safe(3), "the long lift of the double press is a safe window")
	Game.set_flag("i3_die")
	check(l.use("jam_press"), "die block wedges the third press")
	check(Game.has("i3_jammed") and not Game.has("i3_die"), "jam consumes the die block")
	check(depth_at(l, 2, 2.8) == 0.0 and depth_at(l, 2, 0.4) == 0.0, "jammed press never stamps")
	check(l.press_safe(2), "jammed press is safe to walk under")
	check(l._belt_dir == 1.0, "belt starts in its usual direction")
	check(l.use("belt_rev") and l._belt_dir == -1.0, "belt reverses")
	check(l.use("belt_rev") and l._belt_dir == 1.0, "belt reverses back")
	l._press_hits = 0
	l._press_hint_shown = false
	l._note_press_hit()
	check(not l._press_hint_shown, "first press crush has no extra hint")
	l._note_press_hit()
	check(l._press_hint_shown, "second press crush unlocks the pattern hint")
	l._press_hits = 0
	l._press_hint_shown = false

func relay_overhaul() -> void:
	print("== Relay Gallery overhaul")
	await enter("i5")
	var l = main.level
	var p = l.player
	l._clock = 1.8
	check(not l.powered(0), "strip 0 off at this clock by default")
	check(l.use("route_switch") and l._route_alt, "routing switch throws")
	check(l.powered(0), "rerouted strip 0 is live at the same clock")
	check(l.use("route_switch") and not l._route_alt, "routing toggles back")
	check(l.use("hatch") and p.mode == "hand", "hand is through the hatch")
	var guard := 0
	while not l.powered(1) and guard < 600:
		await frames(1)
		guard += 1
	p.hand.global_position = Vector3(17.2, 0.05, 15.0)
	await frames(10)
	check(p.mode == "hand", "parked hand survives a live strip on the pad")
	p.hand.global_position = Vector3(9, 0.05, 15.0)
	check(await until(func(): return p.mode == "body", 180), "unpadded hand is zapped off the strip")
	l.zap("test zap")
	check(l._zap_count >= 2 and l._zap_hint_shown, "repeated hand zaps unlock the strip hint")

func boss_cords() -> void:
	print("== boss cord learning")
	await enter("b1")
	var l = main.level
	check(l.cord_radius("nw") == 34.0 and l.cord_cooldown("nw") == 9.0, "a fresh cord lures fully")
	l._cord_rings["nw"] = 1
	check(l.cord_radius("nw") == 18.0 and l.cord_cooldown("nw") == 13.0, "second ring is weaker")
	l._cord_rings["nw"] = 9
	check(l.cord_radius("nw") == 9.0, "later rings barely lure")
	check(l.cord_radius("dais") == 34.0, "the clapper chain is exempt from learning")

func refinement_checks() -> void:
	print("== refinement cues")
	var parts_before: int = Game.parts
	Game.jobs.erase("depot_light")
	Game.complete_job("depot_light")
	check(Game.parts == parts_before + 1, "completing a job pays one brass fitting")
	Game.complete_job("depot_light")
	check(Game.parts == parts_before + 1 and Game.jobs.count("depot_light") == 1, "job reward is paid once")
	var e = await rag_setup()
	Game.flags.erase("combat_reminded")
	e._windup(main.level.player)
	check(Game.has("combat_reminded") and e.state == "windup", "first windup re-teaches dodge/guard once")
	await enter("ch2")
	Game.give_tool("hose")
	Game.set_flag("t1_clear")
	Game.set_flag("p1")
	Game.flags["channel"] = 1
	main.level.refresh()
	check("Preset the selector to 2" in main.level.objective_text, "Ch2 coupling objective offers the selector preset")
	Game.set_flag("has_coupling")
	Game.set_flag("t2_fixed")
	Game.set_flag("p2")
	Game.flags["channel"] = 2
	main.level.refresh()
	check("Preset the selector to 3" in main.level.objective_text, "Ch2 breaker objective offers the selector preset")
	await enter("ch4")
	Game.set_flag("orient_done")
	Game.give_tool("sealant")
	main.level.refresh()
	check("west water channel" in main.level.objective_text, "Ch4 white objective surfaces the water-channel choice")
	await enter("i2")
	UI.director.finish()
	await frames(3)
	var c = main.level
	Game.flags.erase("i2_low_seen")
	c.water_y = 0.8
	c.set_level(0)
	check(await until(func(): return Game.has("i2_low_seen"), 240), "draining to LOW registers the bottom cue once")
