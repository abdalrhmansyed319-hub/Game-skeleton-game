extends Node
## Renders one frame of each story scene:  godot --path . res://tests/Cine.tscn -- <dir> [keys...]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var keys: Array = Array(args.slice(1)) if args.size() > 1 else ["city", "black", "water", "hearing", "office", "festival", "locker"]
	for k in keys:
		UI.cine.play([{"art": k, "text": "Morrow opens the sluices a quarter turn at a time.", "time": 999.0}])
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0] + "/cine_" + k + ".png")
		print("saved ", k)
		UI.cine.finish()
	Sfx.quit_game()
