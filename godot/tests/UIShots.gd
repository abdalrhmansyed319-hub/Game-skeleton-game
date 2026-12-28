extends Node
## Captures the real rendered interface.  godot --path . --resolution 1600x900 res://tests/UIShots.tscn -- <out_dir> [shot,shot]
var main
var out := ""
var only: PackedStringArray = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://shots"
	if args.size() > 1:
		only = args[1].split(",")
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/Main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	_run.call_deferred()

func want(n: String) -> bool:
	return only.is_empty() or n in only

func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout

func shot(n: String, settle := 0.5) -> void:
	if not want(n):
		return
	await wait(settle)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("shot ", n)

func top() -> Control:
	return UI.screens.get_child(UI.screens.get_child_count() - 1)

func _run() -> void:
	# A believable record so Continue and the journal have something to show.
	Game.new_game(1)
	Game.level_id = "ch2"
	Game.collectibles = ["lunch_tin", "crown", "ring", "duck"]
	Game.save_to("auto")
	# Captures show settled layouts, not half-finished entrance tweens (not written to disk).
	Settings.values["reduce_motion"] = true
	main.to_title()
	await shot("01_main_menu", 4.0)
	if want("02_settings_display") or want("03_settings_graphics"):
		UI.menus.settings_menu()
		await shot("02_settings_display")
		top().show_page("Graphics")
		await shot("03_settings_graphics")
		top().show_page("Controls")
		await shot("04_settings_controls")
		UI.close_modal()
	if want("05_chapter_select"):
		UI.menus.chapter_menu()
		await shot("05_chapter_select")
		UI.close_modal()
	if want("06_new_shift"):
		UI.menus.new_game_menu()
		await shot("06_new_shift")
		UI.close_modal()
	Game.new_game(1)
	main.start_chapter("ch2")
	UI.director.on_done = Callable()
	await shot("07_chapter_transition", 0.05)
	UI.director.finish()
	UI.transition.visible = false
	UI.clear_dialogue()
	for t in ["hose", "tuner"]:
		Game.give_tool(t)
	Game.select_tool("wrench")
	Game.tape = 2
	Game.parts = 7
	Game.health = 3
	Game.health_changed.emit()
	for id in ["ring", "duck", "ticket", "recipe", "glove"]:
		Game.collect(id)
	var lvl = main.level
	for y in lvl.height:
		for x in lvl.width:
			Game.explored["%d,%d" % [x, y]] = true
	UI.hud.wake()
	await wait(2.0)
	await shot("08_gameplay_hud", 0.3)
	if want("09_interaction_prompt"):
		# Walk Morrow up to the nearest usable thing so the prompt is the game's own.
		var best = null
		var best_d := 1e9
		for it in lvl.interacts:
			if is_instance_valid(it) and it.enabled() and it.global_position.distance_to(lvl.player.global_position) < best_d:
				best = it
				best_d = it.global_position.distance_to(lvl.player.global_position)
		if best:
			var from: Vector3 = lvl.player.global_position
			var dir: Vector3 = (from - best.global_position) * Vector3(1, 0, 1)
			lvl.player.teleport(Vector3(best.global_position.x, from.y, best.global_position.z) + dir.normalized() * 0.9, atan2(dir.x, dir.z))
		await wait(1.0)
		UI.say([["Dot", "Pump three is sulking again. Be gentle with the valve - it remembers."]])
		await shot("09_interaction_prompt", 0.6)
		UI.clear_dialogue()
	if want("10_pause_menu"):
		UI.menus.pause_menu()
		await shot("10_pause_menu")
		UI.confirm("Return to main menu?", "Progress since the last checkpoint will be lost.", "Leave shift", func(): pass)
		await shot("11_confirm_dialog")
		UI.close_all()
	if want("12_journal_order") or want("13_journal_map") or want("14_journal_recovered") or want("15_inventory_equipment"):
		UI.menus.journal()
		for pair in [["Work Order", "12_journal_order"], ["Survey Map", "13_journal_map"], ["Recovered", "14_journal_recovered"], ["Equipment", "15_inventory_equipment"]]:
			top().show_section(pair[0])
			await shot(pair[1])
		UI.close_all()
	if want("16_station"):
		UI.menus.station_menu()
		UI.toast("Shift recorded in slot 1.", 20.0)
		await shot("16_station")
		UI.close_all()
	if want("17_tuner"):
		Game.select_tool("tuner")
		UI.hud.tuner_bands = ["steady", "pulsing", "silent"]
		UI.hud.tuner_note = "Municipal transmitter, 4 m"
		await shot("17_tuner", 0.4)
	if want("18_subtitle"):
		UI.clear_dialogue()
		UI.say([["Dot", "Pump three is sulking again. Be gentle with the valve - it remembers."]])
		UI.caption("water moving through sluices")
		await shot("18_subtitle", 0.3)
		print("sub ", UI._sub_panel.visible, " ", UI._sub_panel.get_global_rect(), " ", UI._sub_panel.modulate, UI._current.size(), " q", UI._queue.size())
	Sfx.quit_game()
