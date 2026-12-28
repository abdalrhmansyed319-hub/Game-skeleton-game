extends Node
## Renders reference screenshots.  godot --path godot res://tests/Shots.tscn -- <out_dir> [names...]
var main
var out := "user://"
var only: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
		only = Array(args.slice(1))
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await wait(12)
	await snap("title")
	# [name, level, cell, yaw, flags, tool]
	var views := [
		["prologue", "prologue", Vector2i(3, 4), -1.9, {}, ""],
		["ch1", "ch1", Vector2i(4, 8), -1.57, {"has_hand": true}, "wrench"],
		["ch1_pump", "ch1", Vector2i(15, 14), -1.0, {}, "wrench"],
		["ch2", "ch2", Vector2i(19, 9), -1.0, {"got_hose": true}, "hose"],
		["ch3", "ch3", Vector2i(3, 7), -1.45, {}, "tuner"],
		["ch3_listener", "ch3", Vector2i(13, 17), 2.6, {"demo_done": true}, "tuner"],
		["ch4", "ch4", Vector2i(3, 8), -1.75, {"orient_done": true}, "sealant"],
		["ch5", "ch5", Vector2i(8, 10), -1.45, {}, "sealant"],
		["ch6", "ch6", Vector2i(12, 11), 0.0, {"brace": true, "beam_up": true, "vale_safe": true}, "wrench"],
	]
	for v in views:
		if not only.is_empty() and not v[0] in only:
			continue
		main.start_chapter(v[1])
		for f in v[4]:
			Game.flags[f] = v[4][f]
		if v[5] != "":
			if not v[5] in Game.tools:
				Game.tools.append(v[5])
			Game.current_tool = v[5]
		main.level.refresh()
		main.level.player.teleport(main.level.to_world(v[2]), v[3])
		main.level.player.pitch = -0.16
		await wait(45)
		UI.cine.visible = false
		if UI.directing():
			UI.director.skip_all()
		get_tree().paused = false
		UI.flush_dialogue()
		Game.health = 4
		await wait(5)
		await snap(v[0])
	if only.is_empty() or "hand" in only:
		main.start_chapter("ch1")
		Game.flags["has_hand"] = true
		await wait(10)
		UI.flush_dialogue()
		main.level.player.teleport(main.level.pos("pump_port"), PI)
		main.level.use("port_pump")
		await wait(30)
		await snap("hand")
	if only.is_empty() or "cine" in only:
		UI.cine.play(load("res://scripts/levels/Endings.gd").epilogue("return").slice(3))
		await wait(10)
		await snap("cine")
		UI.cine.finish()
	if only.is_empty() or "journal" in only:
		main.start_chapter("ch1")
		await wait(20)
		UI.flush_dialogue()
		UI.menus.journal()
		await wait(3)
		var book: Control = UI.screens.get_child(UI.screens.get_child_count() - 1)
		book.show_section("Survey Map")
		await wait(5)
		await snap("journal")
	Sfx.quit_game()

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(name: String) -> void:
	if not only.is_empty() and not name in only:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved ", name)
