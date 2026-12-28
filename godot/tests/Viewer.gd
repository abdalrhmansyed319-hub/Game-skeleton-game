extends Node3D
## Art review: godot --path . res://tests/Viewer.tscn -- <out.png> [chars|kit0|kit1]
const Rig := preload("res://scripts/actors/Rig.gd")
const Models := preload("res://scripts/world/Models.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[1] if args.size() > 1 else "chars"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.12, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for d in [[-35, -35, 1.3, Color(1, 0.93, 0.82)], [-20, 140, 0.9, Color(0.5, 0.8, 0.9)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(d[0], d[1], 0)
		l.light_energy = d[2]
		l.light_color = d[3]
		l.shadow_enabled = true
		add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	if mode == "chars":
		var list := [["morrow", -2.4], ["dot", -1.2], ["vale", -0.25], ["ragpicker", 0.9], ["listener", 2.6], ["undertone", 6.5]]
		for e in list:
			var r := Rig.make(e[0])
			r.position.x = e[1]
			r.rotation.y = PI - 0.25
			if e[0] == "undertone":
				r.position = Vector3(5.2, -0.5, -3.5)
				r.scale = Vector3.ONE * 0.75
			add_child(r)
		var i := 0
		for e in ["pip", "knuckler", "hand"]:
			var r := Rig.make(e)
			r.position = Vector3(-1.9 + i * 0.7, 0, 1.3)
			r.rotation.y = PI - 0.6
			add_child(r)
			i += 1
		cam.position = Vector3(0.2, 1.6, 5.2)
		cam.look_at(Vector3(0.2, 1.15, 0))
		cam.fov = 52
	elif mode == "face":
		var r := Rig.make("morrow")
		r.rotation.y = PI - 0.45
		add_child(r)
		var d := Rig.make("dot")
		d.position.x = 1.0
		d.rotation.y = PI
		add_child(d)
		cam.position = Vector3(0.35, 1.55, 2.0)
		cam.look_at(Vector3(0.35, 1.25, 0))
		cam.fov = 48
	else:
		Models.mesh("barrel")
		var names: Array = Models.meshes.keys()
		names.sort()
		var half := int(ceil(names.size() / 2.0))
		var slice: Array = names.slice(0, half) if mode == "kit0" else names.slice(half)
		for i in slice.size():
			var mi := Models.piece(self, slice[i])
			var box := mi.mesh.get_aabb()
			var s := 1.7 / maxf(box.size.x, maxf(box.size.y, box.size.z * 0.6))
			mi.scale = Vector3.ONE * s
			mi.rotation.y = PI + 0.5
			mi.position = Vector3((i % 7) * 2.1 - 6.3, -(i / 7) * 2.1 + 3.0, 0) - (mi.basis * box.get_center())
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 10.0
		cam.position = Vector3(0, 1.0, 10)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	Sfx.quit_game()
