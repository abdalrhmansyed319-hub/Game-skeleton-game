extends Node
## Proves occlusion culling hides nothing visible: freezes each level, looks in four directions and
## compares pixels with culling on and off. Needs a real renderer (not headless).
##   godot --path godot --fixed-fps 60 --resolution 640x360 res://tests/OcclusionCheck.tscn

var main

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func grab(cull: bool) -> Image:
	get_tree().root.use_occlusion_culling = cull
	await frames(2)
	await RenderingServer.frame_post_draw
	return get_tree().root.get_texture().get_image()

## Percentage of pixels that differ noticeably.
func diff(a: Image, b: Image) -> float:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.15:
				n += 1
	return 100.0 * n / (a.get_width() * a.get_height())

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var chapters := ["prologue", "ch2", "ch3", "ch6", "b1"] if args.is_empty() else Array(args)
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(2)
	Settings.apply_preset(1)
	var bad := 0
	for id in chapters:
		main.start_chapter(id)
		await frames(3)
		if UI.directing():
			UI.director.skip_all()
		UI.close_all()
		await frames(3)
		get_tree().paused = true
		UI.visible = false
		var cam := Camera3D.new()
		cam.fov = 68.0
		add_child(cam)
		cam.global_position = main.level.player.global_position + Vector3(0, 1.9, 0)
		cam.make_current()
		for i in 4:
			cam.rotation = Vector3(-0.12, main.level.start_yaw + i * PI / 2.0, 0)
			var on: Image = await grab(true)
			var draws_on := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var off: Image = await grab(false)
			var draws_off := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var again: Image = await grab(true)
			var noise := diff(on, again)
			var effect := diff(on, off)
			var ok := effect <= noise + 0.3
			bad += int(not ok)
			print("OCC %s view %d: changed %.2f%% (noise %.2f%%), draws %d on / %d off %s" % [id, i, effect, noise, draws_on, draws_off, "" if ok else "FAIL"])
			if not ok:
				on.save_png("user://occ_%s_%d_on.png" % [id, i])
				off.save_png("user://occ_%s_%d_off.png" % [id, i])
		cam.queue_free()
		UI.visible = true
		get_tree().paused = false
	print("OCC %d views differ" % bad)
	Sfx.quit_game(1 if bad > 0 else 0)
