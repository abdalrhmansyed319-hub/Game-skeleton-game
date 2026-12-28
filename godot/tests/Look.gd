extends Node
## Renders chosen views and story shots:  godot --path . res://tests/Look.tscn -- <dir> name...
var main
var out := "user://"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0]
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await wait(2)
	for spec in args.slice(1):
		var bits: PackedStringArray = spec.split(":")
		await view(bits[0], bits[1], bits)
	Sfx.quit_game()

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## "dome" finds the largest raised hall in a chapter and looks across it.
## name:level:cellx:celly:yaw[:pitch]   or   name:level:scene:fn:index
func view(name: String, id: String, b: PackedStringArray) -> void:
	main.start_chapter(id)
	var level = main.level
	if UI.directing():
		UI.director.on_done = Callable()
		UI.director.finish()
	UI.cine.visible = false
	get_tree().paused = false
	UI.flush_dialogue()
	level.player.lamp_on = false
	if b[2] == "scene":
		var Scenes = load("res://scripts/levels/Scenes.gd")
		if b[3] in ["pump_restart", "vale", "final_talk"] and b[3] == "vale":
			level.player.teleport(Vector3(44, 0, 37.6), PI)
		var shots: Array
		if b[3] == "opening":
			shots = level.opening()
		elif b[3] == "intro":
			shots = Scenes.intro(level)
		else:
			shots = Scenes.call(b[3], level)
		UI.director.force = true
		UI.director.play(level, shots)
		for i in int(b[4]):
			UI.director._next()
		UI.director._t = float(UI.director._len) * 0.5
	elif b[2] == "dome":
		var Arch = load("res://scripts/world/Architecture.gd")
		var tall: Dictionary = Arch._tall_cells(level)
		var best := Vector2i(-1, -1)
		var best_n := -1
		for c in tall:
			var n := 0
			for y in range(-2, 3):
				for x in range(-2, 3):
					if tall.has(c + Vector2i(x, y)):
						n += 1
			if n > best_n:
				best_n = n
				best = c
		print(id, " tall cells ", tall.size(), " best ", best)
		var from: Vector2i = best + Vector2i(-3, 0)
		while not level.walkable(from) and from.x < best.x:
			from.x += 1
		level.player.teleport(level.to_world(from), -PI / 2.0)
		level.player.pitch = 0.12
	elif b[2] == "mark":
		var at: Vector3 = level.landmarks[0]
		var c: Vector2i = level.to_cell(at)
		var from := c
		while from.x > c.x - 3 and level.walkable(from + Vector2i(-1, 0)):
			from.x -= 1
		level.player.teleport(level.to_world(from), -PI / 2.0)
		level.player.pitch = 0.32
	elif b[2] != "start":
		level.player.teleport(level.to_world(Vector2i(int(b[2]), int(b[3]))), float(b[4]))
		level.player.pitch = float(b[5]) if b.size() > 5 else -0.16
	if name == "flood":
		level.rising = false
		level.set_water(3.4)
		for s in level._spouts:
			s[0].emitting = true
		level.player.teleport(level.landing(3), -PI / 4.0)
		level.player.pitch = -0.55
		await wait(8)
	level.refresh()
	await wait(5)
	UI.flush_dialogue()
	Game.health = 4
	await wait(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved ", name)
	if UI.directing():
		UI.director.on_done = Callable()
		UI.director.finish()
