extends Node
## 0.8.0 checks: perception, memory, combat, environment, the stalker and the Bell Chamber.
##   godot --headless --fixed-fps 60 --path . res://tests/Combat.tscn
const Senses := preload("res://scripts/actors/ai/Senses.gd")
var main
var checks := 0
var fails := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	await perception()
	await defence()
	await environment()
	await navigation()
	await stalker()
	await boss_rules()
	await boss_phases()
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

## The only live creature of the given kind, placed and reset; the rest are cleared away.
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

## Step physics until `cond` is true. Returns false on timeout.
func until(cond: Callable, limit := 600) -> bool:
	for i in limit:
		if cond.call():
			return true
		await frames(1)
		UI.flush_dialogue()
	return false

func rag_setup():
	await enter("ch2")
	main.level._spawn_rag()
	await frames(3)
	var p = main.level.player
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p.lamp_on = false
	return solo("ragpicker", Vector3(37.0, 0, 9.0))

func perception() -> void:
	print("== perception and memory")
	var e = await rag_setup()
	var l = main.level
	var p = l.player
	check(Senses.hears(l, e.global_position, p.global_position, 8.0), "open air carries sound")
	check(not Senses.hears(l, e.global_position, p.global_position, 3.0), "out of range is unheard")
	# A creature that loses Morrow goes to where he was, not to where he went.
	p.teleport(Vector3(45.0, 0, 9.0), PI / 2.0)
	e = solo("ragpicker", Vector3(49.0, 0, 9.0))
	e.rig.rotation.y = PI / 2.0
	check(await until(func(): return e.state in ["chase", "windup"], 240), "seen Morrow is chased (%s)" % e.state)
	var seen_at: Vector3 = e.goal
	p.teleport(Vector3(7.0, 0, 21.0))
	await frames(30)
	check(e.goal.distance_to(seen_at) < 2.5 and e.goal.distance_to(p.global_position) > 10.0, "keeps the last known position, not the true one")
	check(await until(func(): return e.state == "search", 900), "searches where it lost him (%s)" % e.state)
	check(e._search.size() > 0 or e._look_t > 0, "has places to look")
	check(await until(func(): return e.state == "patrol", 1200), "gives up and returns to patrol (%s)" % e.state)

func defence() -> void:
	print("== attacks, guard, parry, dodge")
	var e = await rag_setup()
	var p = main.level.player
	# Telegraph and damage.
	Game.health = 4
	e = solo("ragpicker", Vector3(34.2, 0, 9.0))
	check(await until(func(): return e.state == "windup", 300), "winds up before striking")
	check(Game.health == 4, "no damage during the wind-up")
	check(await until(func(): return Game.health < 4, 120) and Game.health == 3, "the blow lands: health %d" % Game.health)
	# Out of reach when it lands: a miss.
	Game.health = 4
	p._iframes = 0.0
	e = solo("ragpicker", Vector3(34.2, 0, 9.0))
	await until(func(): return e.state == "windup", 300)
	p.teleport(Vector3(29.0, 0, 9.0), -PI / 2.0)
	await frames(90)
	check(Game.health == 4, "a blow from out of range misses")
	# Dodge.
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p._iframes = 0.0
	p._dodge_cd = 0.0
	e = solo("ragpicker", Vector3(34.2, 0, 9.0))
	await until(func(): return e.state == "strike", 300)
	Input.action_press("dodge")
	await frames(2)
	Input.action_release("dodge")
	await frames(30)
	check(Game.health == 4, "a dodge through the strike avoids it, health %d" % Game.health)
	# Parry: raise the guard just before impact.
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p.yaw = -PI / 2.0
	p._iframes = 0.0
	Game.select_tool("wrench")
	e = solo("ragpicker", Vector3(34.2, 0, 9.0))
	await until(func(): return e.state == "strike", 300)
	Input.action_press("aim")
	await frames(20)
	Input.action_release("aim")
	check(Game.health == 4 and e.state == "stagger", "a late guard parries and staggers (%s, hp %d)" % [e.state, Game.health])
	# Block: hold the guard early.
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p._iframes = 0.0
	Input.action_press("aim")
	await frames(40)
	e = solo("ragpicker", Vector3(34.2, 0, 9.0))
	await until(func(): return e.state == "recover", 300)
	check(Game.health == 4, "a held guard blocks one blow")
	await until(func(): return Game.health < 4 or p._guard_broken > 0, 400)
	check(p._guard_broken > 0, "the second blow on a held guard breaks it")
	Input.action_release("aim")
	# Guard does nothing against the Listener.
	p._iframes = 0.0
	p.guarding = true
	p._guard_age = 1.0
	check(p.receive_attack(1, p.global_position + p.facing(), true) == "hit", "unblockable blows pass the guard")
	# The wrench: anticipation, then contact.
	p._iframes = 0.0
	p._stagger = 0.0
	Game.health = 4
	p.teleport(Vector3(33.0, 0, 9.0), -PI / 2.0)
	p.yaw = -PI / 2.0
	e = solo("ragpicker", Vector3(34.6, 0, 9.0))
	e._attack_cd = 99.0
	p._use_cd = 0.0
	Input.action_press("use")
	await frames(3)
	Input.action_release("use")
	check(e.state != "stagger", "no damage at the start of the swing")
	await frames(20)
	check(e.state == "stagger", "the swing connects (%s)" % e.state)
	p._use_cd = 0.0
	p.swing_wrench()
	await frames(30)
	check(e.state == "dispersed", "a second blow disperses it (%s)" % e.state)
	e = solo("ragpicker", Vector3(30.5, 0, 9.0))
	e._attack_cd = 99.0
	p._use_cd = 0.0
	p.swing_wrench()
	await frames(30)
	check(e.state != "stagger", "a swing does not hit what is behind him")

func environment() -> void:
	print("== environment")
	var e = await rag_setup()
	var l = main.level
	var p = l.player
	var g: Dictionary = l.purges[0]
	var jet: Vector3 = g["pos"]
	p.teleport(Vector3(31.0, 0, 13.0))
	e = solo("ragpicker", jet + Vector3(-5.0, 0, 0))
	check(l.use("purge_turbine_hall"), "purge lever works")
	check(e.state == "investigate", "the blast is heard (%s)" % e.state)
	check(l.masked(jet), "the blast drowns other noise at the jet")
	g["t"] = 8.0       # hold the cloud long enough for it to walk in
	check(await until(func(): return e.state == "stunned", 420), "walking into steam stuns it (%s)" % e.state)
	check(not l.use("purge_turbine_hall"), "purge needs to recover before reuse")
	g["t"] = 0.0
	check(await until(func(): return e.state != "stunned", 420), "it recovers from the stun")
	# The hose knocks it down.
	e = solo("ragpicker", Vector3(37.0, 0, 9.0))
	for i in 90:
		e.push(Vector3(1, 0, 0) * 4.0 / 60.0)
		await frames(1)
		if e.state == "stunned":
			break
	check(e.state == "stunned", "a sustained jet waterlogs it (%s)" % e.state)
	# The locker.
	Game.health = 4
	check(l.use("hide_hall") or l.find_interact("hide_hall") != null, "there is somewhere to hide")

func navigation() -> void:
	print("== navigation recovery")
	var e = await rag_setup()
	var l = main.level
	l.player.teleport(Vector3(7.0, 0, 21.0))
	# Send it somewhere it cannot walk to: it must give up rather than grind forever.
	e = solo("ragpicker", Vector3(37.0, 0, 9.0))
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 3, 8)
	s.shape = box
	wall.add_child(s)
	wall.position = Vector3(38.2, 1.5, 9.0)
	l.add_child(wall)
	e.state = "investigate"
	e.goal = Vector3(43.0, 0, 9.0)
	e._timer = 30.0
	check(await until(func(): return e._stuck_n >= 1, 300), "notices it is not moving")
	check(await until(func(): return e.state == "patrol" or e.position.distance_to(e.goal) < 1.5, 1500), "recovers or abandons the goal (%s at %s)" % [e.state, e.position])
	wall.queue_free()

func stalker() -> void:
	print("== lurker")
	await enter("ch3")
	var l = main.level
	var p = l.player
	var e = null
	for x in l.enemies:
		if x.kind == "lurker":
			e = x
		else:
			x.disperse(9999.0)
	check(e != null and e.state == "lurk", "a heap lies in wait")
	var spot: Vector3 = e.position
	var toward: Vector3 = (Vector3(spot.x, 0, spot.z) - l.to_world(l.to_cell(spot)))
	var side := Vector3(3.0, 0, 0)
	if not l.walkable(l.to_cell(spot + side)):
		side = Vector3(-3.0, 0, 0)
	var away := atan2(side.x * -1.0, 0.0)
	# Looking at it keeps it still.
	p.teleport(spot + side, atan2(side.x, side.z))
	await frames(60)
	check(e.state == "lurk", "it will not rise while watched (%s)" % e.state)
	p.yaw = atan2(-side.x, -side.z)
	check(await until(func(): return e.state == "chase", 90), "it rises behind a turned back (%s)" % e.state)
	Game.flags["has_hat"] = true
	p.teleport(spot + side, atan2(side.x, side.z))
	p.lamp_on = true
	p.rig.rotation.y = atan2(side.x, side.z)
	check(await until(func(): return e.state == "retreat", 240), "the lamp held on it drives it off (%s)" % e.state)
	check(await until(func(): return e.state == "lurk", 300), "it folds back into a heap elsewhere")
	check(e.patrol.any(func(s): return s.distance_to(e.position) < 0.1), "at one of its nests")
	check(e.hit() and e.state == "dispersed", "a heap found in time can be scattered")

func boss_setup():
	await enter("b1")
	var l = main.level
	for k in ["b1_w", "b1_e", "b1_t1", "b1_n", "b1_trapped", "b1_rung"]:
		Game.flags.erase(k)
	l.boss.set_phase(1)
	l.refresh()
	l._apply_cascades()
	l.boss.global_position = Vector3(16, 0, 6)
	l.boss.state = "idle"
	l.boss._memory = 0.0
	return l

func boss_rules() -> void:
	print("== boss: rules")
	var l = await boss_setup()
	var b = l.boss
	var p = l.player
	check(l.phase() == 1 and b.anim.get_animation_list().size() >= 11, "boss has its animation set")
	p.teleport(Vector3(16, 0, 26))
	Game.make_noise(Vector3(16, 0, 26), 2.5)
	check(b.state == "idle", "soft steps far away are not heard")
	Game.make_noise(Vector3(8, 0, 14), 18.0)
	check(b.state == "listen" and b.goal.distance_to(Vector3(8, 0, 14)) < 0.5, "it turns to a loud noise")
	check(not b.hit(), "the wrench passes through it")
	Game.set_flag("b1_w")
	b.state = "idle"
	b.goal = Vector3.ZERO
	Game.make_noise(Vector3(5.0, 0, 15), 18.0)
	check(b.state == "idle", "noise beside a cascade is drowned")
	# Sweep: telegraphed, and dodgeable.
	Game.health = 4
	p.teleport(Vector3(16, 0, 26))
	b.global_position = Vector3(16, 0, 24.5)
	b.state = "idle"
	b._sweep_cd = 0.0
	b.rig.rotation.y = PI
	check(await until(func(): return b.state == "windup", 60), "it coils before sweeping")
	check(Game.health == 4, "nothing lands during the coil")
	check(await until(func(): return Game.health < 4, 120), "the sweep lands on someone who stays")
	# Shout: cover and water.
	Game.set_flag("b1_e")
	b.set_phase(2)
	b.global_position = Vector3(9, 0, 5)
	check(b.exposed(Vector3(9, 0, 6.5)), "open line: exposed")
	check(not b.exposed(Vector3(9, 0, 12.5)), "behind a pillar: safe")
	check(not b.exposed(Vector3(5.0, 0, 15.0)), "beside a cascade: safe")
	b.global_position = Vector3(16, 0, 8)
	p.teleport(Vector3(16, 0, 20))
	p._iframes = 0.0
	Game.health = 4
	b.state = "idle"
	b._shout_cd = 0.0
	check(await until(func(): return b.state == "inhale", 30), "it draws breath first")
	check(await until(func(): return b.state == "shout", 200) and Game.health == 3, "the shout catches the exposed")
	b.state = "inhale"
	b._t = 2.0
	check(b.hit() and b.state == "reel", "striking the horns as it inhales interrupts it")
	# A missed drop re-arms.
	b.global_position = Vector3(5, 0, 5)
	b.state = "idle"
	p.teleport(Vector3(16, 0, 10.6))
	check(l.use("release"), "release is armed in phase two")
	check(await until(func(): return l.bell_state == "raised", 600), "a miss hauls the bell back up")
	check(not Game.has("b1_t1"), "a miss does not advance the fight")
	# Standing under it is a mistake, not a death trap.
	p.teleport(Vector3(16, 0, 15.5))
	p._iframes = 0.0
	Game.health = 4
	l.drop_bell()
	await frames(50)
	check(Game.health == 3 and p.global_position.distance_to(l.C) > 2.6, "the bell throws Morrow clear")

## Stand, hold interact, and let the real prompt and hold timer do the work.
func hold(iid: String, at: Vector3, flag: String) -> bool:
	var p = main.level.player
	var target: Vector3 = main.level.find_interact(iid).global_position
	p.teleport(at, atan2(-(target.x - at.x), -(target.z - at.z)))
	await frames(5)
	Input.action_press("interact")
	var ok := await until(func(): return Game.has(flag), 300)
	Input.action_release("interact")
	return ok

func boss_phases() -> void:
	print("== boss: phases, lures and saves")
	var l = await boss_setup()
	var b = l.boss
	var p = l.player
	var park := func():
		var boss = main.level.boss
		boss.global_position = Vector3(27, 0, 25)
		boss.state = "idle"
		boss._memory = 0.0
		main.level._idle_t = 0.0
		main.level.player._iframes = 99.0
	park.call()
	check(await hold("sluice_w", Vector3(3.9, 0, 12.6), "b1_w"), "west sluice opens with a held interaction")
	park.call()
	check(await hold("sluice_e", Vector3(28.1, 0, 12.6), "b1_e"), "east sluice opens")
	UI.flush_dialogue()
	check(l.phase() == 2 and b.phase == 2, "phase two starts")
	await frames(150)
	check(l.water_y > 0.2, "the floor floods (%.2f)" % l.water_y)
	main.reload_checkpoint()
	await frames(10)
	l = main.level
	b = l.boss
	p = l.player
	check(l.phase() == 2 and l.water_y > 0.2 and l.flowing("e"), "a phase-two save reloads in phase two")
	# Lure it with the clapper chain and drop the bell: real walking, real AI.
	b.global_position = Vector3(16, 0, 7)
	b.state = "idle"
	b._shout_cd = 99.0
	p.teleport(Vector3(20.2, 0, 10.9))
	p._iframes = 99.0
	await frames(3)
	check(l.use("cord_dais"), "haul the clapper chain")
	check(await until(func(): return Vector2(b.global_position.x - l.C.x, b.global_position.z - l.C.z).length() < 1.6, 600), "it walks onto the ring (%s %s)" % [b.state, b.global_position])
	p.teleport(Vector3(16, 0, 10.4))
	check(l.use("release"), "pull the release")
	check(await until(func(): return b.state == "trapped", 90), "the bell takes it (%s)" % b.state)
	check(await until(func(): return Game.has("b1_t1"), 600), "it breaks out into phase three")
	UI.flush_dialogue()
	check(l.phase() == 3 and b.phase == 3, "phase three")
	check(not l.flowing("e") and l.flowing("w"), "one cascade is choked")
	check(not l.find_interact("cord_dais").enabled() and not l.find_interact("release").enabled(), "cords torn, winch run out")
	check(await until(func(): return l.bell_state == "raised", 600), "bell back on the gantry")
	park.call()
	b._shout_cd = 99.0
	b.state = "idle"
	check(await hold("sluice_n", Vector3(12.6, 0, 3.9), "b1_n"), "north sluice re-winds the winch")
	UI.flush_dialogue()
	# Be the bait: make noise on the ring, then leave.
	b.global_position = Vector3(16, 0, 6.5)
	b.state = "idle"
	b._shout_cd = 99.0
	b._lure = 0.0
	p.teleport(Vector3(16, 0, 16.0))
	p._iframes = 99.0
	Game.make_noise(p.global_position, 16.0)
	check(b.state in ["listen", "stalk"], "it hears the bait")
	p.teleport(Vector3(12.0, 0, 10.0))
	check(await until(func(): return Vector2(b.global_position.x - l.C.x, b.global_position.z - l.C.z).length() < 1.8, 600), "it comes to where the noise was (%s)" % b.global_position)
	p.teleport(Vector3(16, 0, 10.4))
	check(l.use("release"), "pull the release again")
	check(await until(func(): return Game.has("b1_trapped"), 90), "it is held for good")
	UI.flush_dialogue()
	main.reload_checkpoint()
	await frames(10)
	l = main.level
	check(l.phase() == 4 and l.boss.state == "trapped" and l.bell.position.y < 0.1, "a save after the trap reloads with it held")
	check(l.find_interact("exit").enabled() == false, "door shut until the bell is rung")
	l.player.teleport(l.C + Vector3(0, 0, 3.0), 0.0)
	await frames(5)
	check(l.use("ring_bell"), "strike the bell")
	await frames(10)
	UI.flush_dialogue()
	check(Game.has("b1_rung") and l.boss.state == "quiet", "it goes quiet")
	check(l.use("exit"), "the way down is open")
	await frames(10)
	check(Game.level_id == "ch6", "on to chapter six (%s)" % Game.level_id)
	check(Game.has("b1_done"), "completion is recorded")
