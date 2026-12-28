extends Node
## Screenshots and render statistics for the side wings:  -- <out_dir> [ids...]
const Wings := preload("res://scripts/levels/Wings.gd")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	for id in Array(args.slice(1)):
		Game.new_game(1)
		main.start_chapter(id)
		await wait(6)
		var l = main.level
		var rect: Rect2i = Wings.LAYOUT[id]["rect"]
		var manifold: bool = Wings.MANIFOLDS.has(id)
		var at: Vector2i = rect.position + (Vector2i(rect.size.x / 2 - 1, 3) if manifold else Vector2i(10, 9))
		l.player.teleport(l.to_world(at), 0.0 if manifold else 0.35)
		l.player.pitch = -0.12
		for e in l.enemies:
			e.set_physics_process(false)
		await wait(30)
		UI.cine.visible = false
		get_tree().paused = false
		UI.flush_dialogue()
		await wait(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0] + "/wing_" + id + ".png")
		print(id, " primitives ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			" draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" video MB ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	Sfx.quit_game()

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
