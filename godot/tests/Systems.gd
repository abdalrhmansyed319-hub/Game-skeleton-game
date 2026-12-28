extends "res://tests/Playthrough.gd"
## Enemies, damage, death, tools, menus and settings.
## Run:  godot --headless --fixed-fps 60 --path godot res://tests/Systems.tscn

func fresh(id: String) -> void:
	main.start_chapter(id)
	await frames(10)
	await settle()

## The story enemy of a kind (side-wing patrols are spawned first).
func enemy(kind: String):
	var found = null
	for e in main.level.enemies:
		if e.kind == kind:
			found = e
	return found

func isolate(e, p: Vector3) -> void:
	for o in main.level.enemies:
		if o != e:
			o.disperse(9999.0)
	e.visible = true
	e.collision_layer = 8
	e.state = "patrol"
	e.position = p
	e.patrol = [p]
	e._index = 0
	e._path = []
	e._tele = 0.0
	e._attack_cd = 0.0

func key_event(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(3)

func run() -> void:
	Game.new_game(1)
	print("== Ragpicker")
	await fresh("ch2")
	main.level._spawn_rag()
	await frames(5)
	var e = enemy("ragpicker")
	var player = main.level.player
	isolate(e, Vector3(49.0, 0, 9.0))
	player.teleport(Vector3(31.0, 0, 9.0))
	player.lamp_on = false
	await frames(10)
	Game.make_noise(Vector3(45.0, 0, 15.0), 16.0)
	await frames(2)
	check(e.state == "investigate" and e.rig.head_tilt != 0.0, "hears noise and tilts head")
	var before: Vector3 = e.position
	await frames(30)
	check(e.position.distance_to(before) < 0.05, "telegraphs before moving")
	await frames(240)
	check(e.position.distance_to(before) > 2.0, "walks to the sound")
	await frames(60 * 17)
	check(e.state == "patrol", "returns to patrol after investigating: " + e.state)
	isolate(e, player.global_position + Vector3(1.4, 0, 0))
	check(e.hit() and e.state == "stagger", "one hit staggers")
	check(e.hit() and e.state == "dispersed", "second hit disperses")
	isolate(e, player.global_position + Vector3(0.8, 0, 0))
	Game.health = 4
	await frames(120)
	check(Game.health == 3, "contact removes one segment, health %d" % Game.health)

	print("== Knuckler")
	await fresh("ch3")
	player = main.level.player
	e = enemy("knuckler")
	player.teleport(Vector3(5.0, 0, 23.0), -PI / 2.0)
	isolate(e, Vector3(10.0, 0, 23.0))
	player.rig.rotation.y = -PI / 2.0
	player.toggle_lamp()
	Game.health = 4
	await frames(120)
	check(Game.health == 4 and e.position.x >= 9.8, "lamp holds knuckler back, x=%.1f hp=%d" % [e.position.x, Game.health])
	player.toggle_lamp()
	await frames(200)
	check(Game.health < 4, "knuckler attacks in the dark")

	print("== Listener")
	await fresh("ch3")
	Game.flags["demo_done"] = true
	main.level._spawn_listener()
	main.level.refresh()
	await frames(5)
	player = main.level.player
	e = enemy("listener")
	player.teleport(Vector3(29.0, 0, 37.0))
	isolate(e, Vector3(35.0, 0, 37.0))
	Game.make_noise(player.global_position, 2.5)
	await frames(2)
	check(e.state == "patrol", "walking at distance is safe: " + e.state)
	Game.make_noise(player.global_position, 11.0)
	await frames(2)
	check(e.state == "investigate", "running is heard")
	Game.health = 4
	await frames(400)
	check(Game.health == 2, "catch removes two segments, hp=%d" % Game.health)
	check(player.global_position.distance_to(Vector3(35.0, 0, 31.0)) < 1.0, "thrown to safe point")
	Game.make_noise(Vector3(21.0, 0, 37.0), 45.0)
	check(e._timer == 20.0, "loud machinery attracts for 20 s")

	print("== Can, tape, death")
	await fresh("ch3")
	player = main.level.player
	for o in main.level.enemies:
		o.disperse(999.0)
	Game.cans = 1
	await tap("tool_5")
	check(Game.current_tool == "can", "can selected")
	var heard := [0]
	var cb := func(_p, r):
		if r >= 16.0:
			heard[0] += 1
	Game.noise_made.connect(cb)
	await tap("use")
	await frames(60)
	check(heard[0] == 1 and Game.cans == 0, "thrown can makes noise")
	Game.noise_made.disconnect(cb)
	Game.health = 2
	Game.tape = 1
	await tap("heal")
	check(Game.health == 3 and Game.tape == 0, "repair tape")
	main.checkpoint()
	Game.damage(9)
	await frames(10)
	check(main.playing() and Game.health >= 2 and Game.level_id == "ch3", "death reloads checkpoint")

	print("== Hand keys")
	await fresh("ch1")
	Game.flags["has_hand"] = true
	player = main.level.player
	player.teleport(main.level.pos("pump_port"), PI)
	await tap("hand")
	await frames(10)
	check(player.mode == "hand", "hand button deploys at a port")
	await tap("hand")
	await frames(10)
	check(player.mode == "body", "hand button recalls")
	Game.health = 4
	await tap("hand")
	await frames(10)
	player.hand.catch_hand()
	await frames(60 * 11)
	check(player.mode == "body" and Game.health == 3, "caught hand returns after 10 s and costs a segment")

	print("== Menus and settings")
	await key_event("pause")
	check(UI.modal_open() and get_tree().paused, "pause menu opens")
	await key_event("pause")
	check(not UI.modal_open() and not get_tree().paused, "pause menu closes")
	await key_event("journal")
	check(UI.modal_open(), "journal opens")
	await key_event("journal")
	check(not UI.modal_open(), "journal closes")
	UI.menus.settings_menu()
	await frames(3)
	UI.close_all()
	UI.menus.station_menu()
	await press_button("Difficulty")
	check(Game.difficulty == 2, "difficulty cycles")
	await press_button("Difficulty")
	check(Game.difficulty == 0 and Game.max_health() == 6, "story mode has six segments")
	await press_button("Back to work")
	UI.menus.load_menu()
	await frames(2)
	await press_button("Back")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_G
	Settings.rebind("interact", ev)
	check(Settings.key_label("interact") == "G", "rebinding")
	Settings.reset_bindings()
	check(Settings.key_label("interact") == "E", "restore defaults")
	Settings.set_v("outlines", true)
	Settings.set_v("nav_assist", true)
	await frames(60)
	check(not main.level._nav_dots.is_empty(), "navigation path drawn")
	Settings.set_v("outlines", false)
	Settings.set_v("nav_assist", false)
	main.to_title()
	await frames(5)
	await press_button("Chapter Select")
	await press_button("Chapter 4")
	await press_button("Start new shift")
	await frames(5)
	check(Game.level_id == "ch4", "chapter select button")
	main.to_title()
	await frames(5)
	await press_button("New Shift")
	await press_button("Standard")
	await press_button("Start new shift")
	await frames(5)
	check(Game.level_id == "prologue" and UI.cine.visible, "new game shows opening")
	await key_event("pause")
	check(UI.cine.paused, "cinematic can be paused")
