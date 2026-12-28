extends Node
## Evidence screenshots from the running game, with live AI and the real gameplay camera.
## 3D drawing is switched off except for the frames that are saved, so it also works on a slow GPU.
##   godot --path . --fixed-fps 60 res://tests/Capture.tscn -- <out_dir> [group...]
## Groups: combat, stalker, boss
var main
var out := "user://"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().disable_3d = true
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	var groups := Array(args.slice(1)) if args.size() > 1 else ["combat", "stalker", "boss"]
	for g in groups:
		await call(g)
	Sfx.quit_game()

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await frames(1)
	print("timeout")
	return false

func snap(name: String) -> void:
	get_viewport().disable_3d = false
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	get_viewport().disable_3d = true
	print("saved ", name, " ", Time.get_ticks_msec() / 1000)

func enter(id: String) -> void:
	main.start_chapter(id)
	await frames(10)
	if UI.directing():
		UI.director.skip_all()
	await frames(360)        # let the title card and toasts fade
	UI.flush_dialogue()
	Game.difficulty = 1

func stand(at: Vector3, look: Vector3, pitch := -0.16) -> void:
	var p = main.level.player
	var d := look - at
	var yaw := atan2(-d.x, -d.z)
	p.teleport(at, yaw)
	p.pitch = pitch
	p._iframes = 0.0
	Game.health = 4
	UI.hud.flash = 0.0

func solo(kind: String, at: Vector3, face: Vector3):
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
	var d: Vector3 = face - at
	found.rig.rotation.y = atan2(-d.x, -d.z)
	return found

func combat() -> void:
	await enter("ch2")
	main.level._spawn_rag()
	Game.flags["rag_demo"] = true
	await frames(5)
	UI.flush_dialogue()
	var l = main.level
	var p = l.player
	Game.select_tool("wrench")
	var a := Vector3(45.0, 0, 9.6)
	# Investigating a thrown sound.
	stand(Vector3(43.0, 0, 9.0), Vector3(51, 0, 10.5))
	p.crouching = true
	var e = solo("ragpicker", Vector3(51.5, 0, 9.0), Vector3(55, 0, 9))
	Game.make_noise(Vector3(47.0, 0, 11.0), 12.0)
	await frames(95)
	await snap("01_enemy_investigating_sound")
	# Chase.
	stand(Vector3(43.0, 0, 9.3), Vector3(50, 0, 9.3))
	e = solo("ragpicker", Vector3(50.0, 0, 9.3), a)
	await until(func(): return e.state == "chase")
	await frames(75)
	await snap("02_enemy_chasing")
	# Attack wind-up, Morrow guarding.
	stand(Vector3(45.0, 0, 9.4), Vector3(47, 0, 9.4))
	Input.action_press("aim")
	await frames(30)
	e = solo("ragpicker", Vector3(46.5, 0, 9.4), a)
	await until(func(): return e.state == "windup")
	await frames(30)
	await snap("03_enemy_attack_windup_morrow_guarding")
	await until(func(): return e.state == "recover")
	await frames(4)
	await snap("04_blocked_blow")
	Input.action_release("aim")
	# Morrow's swing connecting, and the reaction.
	stand(Vector3(45.0, 0, 9.4), Vector3(47, 0, 9.0))
	await frames(40)
	e = solo("ragpicker", Vector3(46.6, 0, 9.1), a)
	e._attack_cd = 99.0
	p._use_cd = 0.0
	p.swing_wrench()
	await frames(8)
	await snap("05_morrow_swing_windup")
	await frames(8)
	await snap("06_morrow_swing_contact_enemy_hit")
	await frames(14)
	await snap("07_enemy_staggered")
	# An unguarded hit.
	await frames(60)
	stand(Vector3(45.0, 0, 9.4), Vector3(47, 0, 9.4))
	e = solo("ragpicker", Vector3(46.4, 0, 9.4), a)
	await until(func(): return Game.health < 4)
	await frames(6)
	await snap("08_morrow_hurt")
	# Dodge.
	stand(Vector3(45.0, 0, 9.4), Vector3(47, 0, 9.4))
	await frames(100)
	e = solo("ragpicker", Vector3(46.5, 0, 9.4), a)
	await until(func(): return e.state == "strike")
	p._dodge_cd = 0.0
	p.dodge(Vector3(0, 0, 1))
	await frames(9)
	await snap("09_morrow_dodge")
	# Steam purge against it.
	var g: Dictionary = l.purges[0]
	var jet: Vector3 = g["pos"]
	stand(jet + Vector3(-4.5, 0, -1.5), jet, -0.2)
	e = solo("ragpicker", jet + Vector3(3.5, 0, 0), jet)
	g["cool"] = 0.0
	l.use("purge_turbine_hall")
	g["t"] = 8.0
	await until(func(): return e.state == "stunned")
	await frames(20)
	await snap("10_environment_steam_stuns_enemy")

func stalker() -> void:
	await enter("ch3")
	var l = main.level
	var p = l.player
	var e = null
	for x in l.enemies:
		if x.kind == "lurker":
			e = x
		else:
			x.disperse(9999.0)
	var spot: Vector3 = e.position
	var side := Vector3(3.6, 0, 0)
	if not l.walkable(l.to_cell(spot + side)):
		side = Vector3(-3.6, 0, 0)
	stand(spot + side, spot, -0.3)
	p.lamp_on = true
	p.lamp.visible = true
	await frames(30)
	await snap("11_lurker_heap")
	p.lamp_on = false
	p.lamp.visible = false
	p.yaw = atan2(side.x * -1.0, 0.0) + PI
	p.yaw = atan2(-side.x, -side.z)
	await until(func(): return e.state == "chase")
	await frames(40)
	p.yaw = atan2(side.x, side.z)
	p.rig.rotation.y = p.yaw
	await frames(8)
	await snap("12_lurker_risen")

func boss() -> void:
	main.start_chapter("b1")
	await frames(30)
	var l = main.level
	var b = l.boss
	var p = l.player
	# The introduction, as it plays.
	await frames(300)
	await snap("13_boss_introduction")
	await frames(280)
	await snap("14_boss_introduction_horns")
	UI.director.skip_all()
	await frames(300)
	UI.flush_dialogue()
	b.position.y = 0.0
	Game.flags["b1_w"] = true
	l._apply_cascades()
	l.refresh()
	# Phase one: stalking a sound, the first cascade running.
	stand(Vector3(10.0, 0, 20.0), Vector3(12, 0, 8), -0.02)
	p.crouching = true
	b.global_position = Vector3(16, 0, 8)
	b.state = "idle"
	b._memory = 0.0
	Game.make_noise(Vector3(13.0, 0, 15.0), 18.0)
	await frames(100)
	await snap("15_boss_phase1_hunting_by_ear")
	stand(Vector3(10.5, 0, 17.5), Vector3(4, 0, 15), -0.02)
	await frames(20)
	await snap("16_sluice_cascade_cover")
	# Sweep.
	stand(Vector3(16.0, 0, 22.0), Vector3(16, 0, 14), 0.02)
	b.global_position = Vector3(16, 0, 19.2)
	b.state = "idle"
	b._sweep_cd = 0.0
	b.rig.rotation.y = PI
	p._iframes = 99.0
	await until(func(): return b.state == "windup")
	await frames(45)
	await snap("17_boss_sweep_windup")
	await until(func(): return b.state == "sweep")
	await frames(14)
	await snap("18_boss_sweep")
	# Phase two: flooded, shouting.
	Game.flags["b1_e"] = true
	l._apply_cascades()
	l.boss.set_phase(2)
	l.refresh()
	l.set_water(l.FLOOD)
	b._shout_cd = 99.0
	stand(Vector3(16.0, 0, 26.0), Vector3(16, 0, 10), 0.04)
	b.global_position = Vector3(16, 0, 15.5)
	b.state = "idle"
	b.rig.rotation.y = PI
	UI.flush_dialogue()
	await frames(240)
	b.global_position = Vector3(16, 0, 17)
	b.state = "idle"
	b._shout_cd = 0.0
	await until(func(): return b.state == "inhale")
	await frames(96)
	await snap("19_boss_phase2_drawing_breath")
	p._iframes = 99.0
	await until(func(): return b.state == "shout")
	await frames(14)
	await snap("20_boss_phase2_shout")
	# The bell.
	await frames(90)
	b._shout_cd = 99.0
	stand(Vector3(16.0, 0, 8.6), Vector3(16, 0, 15), 0.12)
	b.global_position = Vector3(16, 0, 15)
	b.state = "idle"
	b.rig.rotation.y = 0.0
	p._iframes = 99.0
	l.drop_bell()
	await frames(14)
	await snap("21_bell_falling")
	await until(func(): return b.state == "trapped")
	await frames(40)
	await snap("22_boss_trapped")
	await until(func(): return UI.directing())
	await frames(240)
	await snap("23_boss_breaks_out")
	UI.director.skip_all()
	await frames(300)
	UI.flush_dialogue()
	await frames(200)
	# Phase three.
	Game.flags["b1_n"] = true
	l._apply_cascades()
	l.refresh()
	b._shout_cd = 99.0
	stand(Vector3(16.0, 0, 25.0), Vector3(16, 0, 10), 0.04)
	b.global_position = Vector3(12, 0, 10)
	b.state = "idle"
	Game.make_noise(Vector3(16, 0, 18.0), 34.0)
	await frames(110)
	await snap("24_boss_phase3_takes_the_bait")
	await frames(200)
	stand(Vector3(16.0, 0, 10.4), Vector3(16, 0, 15), 0.1)
	b.global_position = l.C
	b.state = "idle"
	l.drop_bell()
	await until(func(): return Game.has("b1_trapped"))
	await frames(10)
	if UI.directing():
		UI.director.skip_all()
	await frames(300)
	UI.flush_dialogue()
	stand(l.C + Vector3(0, 0, 3.6), l.C, 0.14)
	await frames(100)
	await snap("25_boss_held_for_good")
	l.use("ring_bell")
	await frames(400)
	await snap("26_boss_conclusion_rung")
	await frames(270)
	await snap("27_boss_conclusion_folds_down")
