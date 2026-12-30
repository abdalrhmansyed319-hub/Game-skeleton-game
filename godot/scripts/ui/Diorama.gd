extends SubViewportContainer
## Real-time 3D scenes behind the story cards: the city in the rain, the reservoir,
## the hearings, the returns office, the festival and Morrow's locker.

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")
const Rig := preload("res://scripts/actors/Rig.gd")

var view: SubViewport
var scene: Node3D
var cam: Camera3D
var env: Environment
var key := ""
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _look := Vector3.ZERO
var _t := 0.0

func _init() -> void:
	stretch = true
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	view = SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	visible = false
	add_child(view)

func clear() -> void:
	if scene:
		scene.queue_free()
		scene = null
	key = ""
	visible = false
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _process(delta: float) -> void:
	if scene == null or not is_visible_in_tree():
		return
	_sync_view()
	_t += delta
	var k := smoothstep(0.0, 1.0, minf(1.0, _t / 11.0))
	cam.position = _from.lerp(_to, k)
	cam.look_at(_look)

func show_scene(scene_name: String) -> void:
	if scene_name == key and scene:
		return
	clear()
	key = scene_name
	_t = 0.0
	var full: Vector2 = get_parent().size if get_parent().size.x > 64 else Vector2(1280, 720)
	position = Vector2.ZERO
	size = full
	visible = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	scene = Node3D.new()
	view.add_child(scene)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.025, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.36, 0.48)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_bloom = 0.06
	env.ssao_enabled = Settings.get_v("ssao") and Perf.forward_plus()
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color(0.05, 0.09, 0.12)
	var we := WorldEnvironment.new()
	we.environment = env
	scene.add_child(we)
	cam = Camera3D.new()
	cam.fov = 48.0
	scene.add_child(cam)
	cam.current = true
	_sync_view()
	match scene_name:
		"city": _city(false, false)
		"festival": _city(true, false)
		"hearing": _city(false, true)
		"office": _office()
		"water": _water()
		"locker": _locker()
		_: _tunnel()

# ---------------------------------------------------------------- helpers
## The sub-viewport renders at the container's own size (capped at 1920x1080), so the
## story scenes keep the window's aspect instead of stretching a fixed 16:9 frame.
func _sync_view() -> void:
	var target := Vector2i(maxi(int(size.x), 160), maxi(int(size.y), 90))
	if target.x > 1920:
		target = Vector2i(1920, maxi(90, int(1920.0 * float(target.y) / float(maxi(target.x, 1)))))
	if target.y > 1080:
		target = Vector2i(maxi(160, int(1080.0 * float(target.x) / float(maxi(target.y, 1)))), 1080)
	if view.size != target:
		view.size = target
	if cam:
		cam.fov = _fit_fov(48.0)

## Same narrow-screen widening as the player camera (see Player._fit_fov).
func _fit_fov(base: float) -> float:
	var view_size := view.size
	if view_size.y <= 0:
		return base
	var aspect := float(view_size.x) / float(view_size.y)
	var ref := 16.0 / 9.0
	if aspect >= ref:
		return base
	var tan_h := tan(deg_to_rad(base * 0.5)) * ref
	return clampf(rad_to_deg(atan(tan_h / aspect)) * 2.0, base, 110.0)

func _light(p: Vector3, color: Color, energy: float, light_range := 12.0, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = shadow
	scene.add_child(l)

func _sun(rot: Vector3, color: Color, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot
	l.light_color = color
	l.light_energy = energy
	l.shadow_enabled = true
	scene.add_child(l)

func _actor(kind: String, p: Vector3, yaw := PI) -> Node3D:
	var r := Rig.make(kind)
	r.position = p
	r.rotation.y = yaw
	scene.add_child(r)
	return r

func _kit(kit_name: String, p: Vector3, yaw := 0.0, s := 1.0) -> MeshInstance3D:
	return Models.piece(scene, kit_name, p, yaw, Vector3.ONE * s)

func _cam(from: Vector3, to: Vector3, look: Vector3) -> void:
	_from = from
	_to = to
	_look = look - Vector3(0, 0.55, 0)   # keeps subjects clear of the subtitles
	cam.position = from
	cam.look_at(_look)

func _particles(p: Vector3, extents: Vector3, amount: int, vel: Vector3, mesh_size: Vector3, color: Color, life: float) -> void:
	var fx := CPUParticles3D.new()
	fx.position = p
	fx.amount = amount
	fx.lifetime = life
	fx.preprocess = life
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fx.emission_box_extents = extents
	fx.direction = vel.normalized()
	fx.spread = 2.0
	fx.initial_velocity_min = vel.length() * 0.8
	fx.initial_velocity_max = vel.length() * 1.2
	fx.gravity = Vector3.ZERO
	var q := BoxMesh.new()
	q.size = mesh_size
	q.material = M.flat(color, 0.3, 0.0, 0.8)
	fx.mesh = q
	scene.add_child(fx)

func _ground(ground_size: Vector2, surf_name: String, a: Color, b: Color, wet: float, y := 0.0) -> void:
	M.box(scene, Vector3(ground_size.x, 0.4, ground_size.y), M.surface(surf_name, a, b, 0.4, {"wetness": wet, "moss": 0.1}), Vector3(0, y - 0.2, 0))

# ---------------------------------------------------------------- scenes
func _city(fireworks: bool, day: bool) -> void:
	if day:
		env.background_color = Color(0.45, 0.5, 0.52)
		env.ambient_light_color = Color(0.75, 0.75, 0.72)
		env.fog_light_color = Color(0.55, 0.55, 0.52)
		_sun(Vector3(-38, 35, 0), Color(1.0, 0.9, 0.72), 1.2)
	else:
		_sun(Vector3(-55, -30, 0), Color(0.45, 0.6, 0.95), 0.35)
	_ground(Vector2(60, 50), "flag", Color("575552"), Color("3e3c3a"), 0.0 if day else 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var walls := [["8a4a30", "66331f"], ["a89068", "8a744f"], ["5b6a6a", "45534f"], ["7d5a42", "5f412e"]]
	var lit := M.flat(Color("ffc264"), 0.4, 0.0, 1.6)
	var dark := M.flat(Color("18232b"), 0.1, 0.5)
	var roof := M.flat(Color("2b2e35"), 0.55, 0.3)
	var trim := M.flat(Color("8d8576"), 0.8)
	for row in 2:
		var x := -24.0
		while x < 24.0:
			var w := rng.randf_range(3.2, 5.4)
			var h := rng.randf_range(5.0, 8.5) + row * 4.0
			var z := -9.0 - row * 7.0 - rng.randf_range(0.0, 1.2)
			var c: Array = walls[rng.randi() % walls.size()]
			M.box(scene, Vector3(w - 0.15, h, 4.0), M.surface("brick", Color(c[0]), Color(c[1]), 0.4, {"grime": 0.5}), Vector3(x + w / 2, h / 2, z))
			var gable := PrismMesh.new()
			gable.size = Vector3(w + 0.3, rng.randf_range(1.2, 2.6), 4.4)
			M.add(scene, gable, roof, Vector3(x + w / 2, h + gable.size.y / 2, z))
			M.box(scene, Vector3(0.4, 1.2, 0.4), M.surface("brick", Color("7a3a28"), Color("552a1c"), 0.4, {}), Vector3(x + w * 0.72, h + 1.2, z))
			M.box(scene, Vector3(w, 0.18, 4.25), trim, Vector3(x + w / 2, h, z))
			if row == 0:
				M.box(scene, Vector3(w - 0.5, 0.18, 0.3), trim, Vector3(x + w / 2, 2.8, z + 2.05))
			var floor_y := 1.3
			while floor_y < h - 1.0:
				for k in int((w - 0.8) / 1.1):
					var wx := x + 0.8 + k * 1.1
					var glow := rng.randf() < (0.08 if day else 0.36)
					M.box(scene, Vector3(0.6, 1.05, 0.06), lit if glow else dark, Vector3(wx, floor_y, z + 2.03))
					M.box(scene, Vector3(0.05, 1.05, 0.08), trim, Vector3(wx, floor_y, z + 2.04))
					M.box(scene, Vector3(0.76, 0.1, 0.18), trim, Vector3(wx, floor_y - 0.58, z + 2.06))
				floor_y += 1.85
			x += w
	for x in [-9.0, -3.2, 3.2, 9.0]:
		_kit("lantern_post", Vector3(x, 0, -4.5), 0.0, 1.15)
		if not day:
			_light(Vector3(x, 3.2, -4.2), Color(1.0, 0.68, 0.3), 2.2, 9.0, absf(x) < 4.0)
	# Festival bunting.
	var cols := [Color("00a995"), Color("ffc52f"), Color("c7352b")]
	for line in 2:
		for i in 46:
			var bx := -13.0 + i * 0.58
			var by := 4.6 + line * 1.5 + pow((fmod(i, 15.0) - 7.0) / 7.0, 2.0) * 0.7
			var flag := PrismMesh.new()
			flag.size = Vector3(0.34, 0.42, 0.02)
			var f := M.add(scene, flag, M.flat(cols[i % 3], 0.7, 0.0, 0.25), Vector3(bx, by - 0.2, -5.0 - line * 1.3), Vector3(0, 0, 180))
			f.rotation.y = sin(i * 1.7) * 0.4
	# Fountain.
	M.cyl(scene, 1.9, 0.55, M.surface("block", Color("8d8a7c"), Color("73705f"), 0.5, {}), Vector3(1.4, 0.27, -1.5))
	M.cyl(scene, 1.7, 0.06, M.water(Vector2(0.03, 0.04), 0.9), Vector3(1.4, 0.56, -1.5))
	M.cyl(scene, 0.25, 1.5, M.flat(Color("6d8f80"), 0.5, 0.7), Vector3(1.4, 0.9, -1.5))
	_particles(Vector3(1.4, 1.75, -1.5), Vector3(0.12, 0.05, 0.12), 70, Vector3(0, 1.4, 0), Vector3(0.02, 0.09, 0.02), Color(0.55, 0.95, 0.95), 0.8)
	if day:
		_actor("morrow", Vector3(-1.1, 0, -0.6), PI - 0.6)
		_actor("dot", Vector3(-2.6, 0, -1.4), PI - 0.4)
		_actor("vale", Vector3(4.6, 0, -2.2), PI + 0.5)
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 4
		for i in 60:
			var p := Vector3(rng2.randf_range(-0.8, 3.6), 0.05, rng2.randf_range(0.4, 1.4))
			M.cyl(scene, 0.008, 0.2, M.flat(Color("4a7a3a"), 0.8), p + Vector3(0, 0.05, 0), Vector3(rng2.randf_range(-50, 50), 0, rng2.randf_range(-50, 50)))
			M.ball(scene, 0.045, M.flat([Color("e8d65a"), Color("d8607a"), Color("eee8da"), Color("7aa6e8")][i % 4], 0.7), p + Vector3(0, 0.15, 0))
		_cam(Vector3(-2.5, 2.0, 6.5), Vector3(1.0, 1.8, 5.6), Vector3(0.4, 1.7, -2.0))
	else:
		if not fireworks:
			_particles(Vector3(0, 9, -2), Vector3(14, 0.2, 9), 900, Vector3(0.5, -11, 0), Vector3(0.008, 0.28, 0.008), Color(0.55, 0.68, 0.85), 0.9)
		if fireworks:
			for i in 7:
				var fx := CPUParticles3D.new()
				fx.position = Vector3(-10.0 + i * 3.3, 10.0 + (i % 3) * 1.6, -14.0)
				fx.amount = 90
				fx.lifetime = 2.2
				fx.explosiveness = 0.95
				fx.preprocess = i * 0.3
				fx.spread = 180.0
				fx.initial_velocity_min = 2.6
				fx.initial_velocity_max = 3.4
				fx.gravity = Vector3(0, -0.9, 0)
				var q := SphereMesh.new()
				q.radius = 0.06
				q.height = 0.12
				q.radial_segments = 6
				q.rings = 3
				q.material = M.flat(Color.from_hsv(i / 7.0, 0.65, 1.0), 0.5, 0.0, 3.5)
				fx.mesh = q
				scene.add_child(fx)
			_actor("morrow", Vector3(-1.6, 0, 0.6), 0.25)
			_actor("dot", Vector3(-0.6, 0, 0.8), -0.1)
		_cam(Vector3(-4.0, 1.3, 8.0), Vector3(0.0, 3.0, 9.5), Vector3(0.0, 3.6, -6.0))

func _room(width: float, depth: float, surf_name: String, a: Color, b: Color) -> void:
	_ground(Vector2(width, depth), "plank", Color("5a3d22"), Color("43301c"), 0.0)
	var wall := M.surface(surf_name, a, b, 0.3, {"grime": 0.45})
	M.box(scene, Vector3(width, 6, 0.4), wall, Vector3(0, 3, -depth / 2))
	for x in [-width / 2, width / 2]:
		M.box(scene, Vector3(0.4, 6, depth), wall, Vector3(x, 3, 0))

func _office() -> void:
	env.ambient_light_color = Color(0.55, 0.48, 0.38)
	_room(12.0, 9.0, "tile", Color("1e5a48"), Color("b9ac84"))
	_kit("signplate", Vector3(0, 3.3, -4.25), 0.0, 2.6)
	var l := Label3D.new()
	l.text = "MEMORY INQUIRIES AND RETURNS"
	l.font_size = 52
	l.pixel_size = 0.0052
	l.position = Vector3(0, 3.3, -4.1)
	l.modulate = Color("ffe3a0")
	scene.add_child(l)
	_kit("desk", Vector3(0, 0, -1.6), 0.0, 1.25)
	_actor("pip", Vector3(-0.35, 1.13, -1.6), 0.7)
	_actor("dot", Vector3(0.7, 0, -2.6), PI + 0.15)
	_actor("morrow", Vector3(-1.9, 0, -0.3), -PI / 2.0 + 0.4)
	_actor("vale", Vector3(-3.1, 0, 0.2), -PI / 2.0 + 0.2)
	_kit("terminal", Vector3(2.5, 0, -3.4), -0.4)
	_kit("shelf", Vector3(-4.2, 0, -4.0), PI)
	for i in 5:
		_kit("jar", Vector3(3.3 + (i % 3) * 0.4, 1.0 + int(i / 3.0) * 0.65, -4.0))
	_kit("bench", Vector3(3.8, 0, -0.6), PI / 2.0)
	_light(Vector3(0, 3.6, -0.5), Color(1.0, 0.8, 0.52), 2.6, 11.0, true)
	_light(Vector3(-4, 2.6, -2), Color(0.9, 0.65, 0.4), 1.0, 7.0)
	_cam(Vector3(2.6, 2.1, 4.6), Vector3(0.6, 1.9, 3.6), Vector3(-0.2, 1.5, -2.0))

func _water() -> void:
	env.fog_light_color = Color(0.0, 0.09, 0.09)
	env.fog_density = 0.03
	_ground(Vector2(60, 60), "block", Color("2f3d3a"), Color("222d2b"), 0.0, -1.0)
	M.box(scene, Vector3(60, 0.02, 60), M.water(Vector2(0.03, 0.05), 0.85, true), Vector3(0, 0.02, 0))
	M.box(scene, Vector3(5.0, 1.0, 2.4), M.surface("block", Color("66736a"), Color("525e57"), 0.5, {}), Vector3(0, -0.4, 2.2))
	for i in 5:
		for x in [-7.0, 7.0]:
			_kit("arch8", Vector3(x * 0.4 * 0.0, -0.4, -4.0 - i * 4.0), 0.0, 1.5)
			_kit("column", Vector3(x, -0.4, -2.0 - i * 4.0), 0.0, 1.5)
	_actor("morrow", Vector3(-0.8, 0.1, 2.0), 0.35)
	var u := _actor("undertone", Vector3(1.4, -1.4, -9.0), PI)
	u.scale = Vector3.ONE * 1.15
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in 26:
		_kit("jar", Vector3(rng.randf_range(-7, 7), rng.randf_range(0.1, 3.5), rng.randf_range(-12, -1)), rng.randf_range(0, 6), rng.randf_range(0.5, 0.9))
	_particles(Vector3(0, 0.2, -4), Vector3(7, 0.1, 7), 140, Vector3(0, 0.45, 0), Vector3(0.025, 0.025, 0.025), Color(0.3, 1.0, 0.85), 7.0)
	_light(Vector3(0, 4.0, -6.0), Color(0.2, 0.95, 0.85), 3.0, 16.0, true)
	_light(Vector3(-2.0, 2.4, 4.0), Color(1.0, 0.72, 0.36), 1.4, 7.0)
	_cam(Vector3(-2.8, 1.5, 6.4), Vector3(0.4, 2.6, 7.2), Vector3(0.4, 1.9, -5.0))

func _locker() -> void:
	env.ambient_light_color = Color(0.4, 0.4, 0.42)
	_room(10.0, 7.0, "tile", Color("1e5a48"), Color("b9ac84"))
	_kit("locker", Vector3(0, 0, -2.9), PI, 1.1)
	_kit("bench", Vector3(0.2, 0, -1.4))
	var wrench := _kit("tool_wrench", Vector3(0.1, 0.52, -1.35), PI / 2.0, 1.4)
	wrench.rotation.z = PI / 2.0
	_actor("pip", Vector3(0.62, 0.49, -1.45), 2.4)
	_kit("bucket", Vector3(-2.0, 0, -2.6))
	_light(Vector3(0.5, 3.0, -0.6), Color(1.0, 0.78, 0.45), 2.0, 8.0, true)
	_cam(Vector3(1.4, 1.9, 2.4), Vector3(0.5, 1.2, 0.6), Vector3(0.1, 0.7, -1.6))

func _tunnel() -> void:
	env.background_color = Color(0.0, 0.0, 0.0)
	env.fog_light_color = Color(0.08, 0.06, 0.03)
	env.fog_density = 0.05
	_ground(Vector2(8, 40), "flag", Color("6a5434"), Color("3c3226"), 0.85)
	var lower := M.surface("tile", Color("b07a1a"), Color("1c1a17"), 0.42, {})
	var upper := M.surface("brick", Color("8a4a26"), Color("5c2e1a"), 0.45, {})
	for x in [-3.2, 3.2]:
		M.box(scene, Vector3(0.6, 1.5, 40), lower, Vector3(x, 0.75, 0))
		M.box(scene, Vector3(0.6, 3.4, 40), upper, Vector3(x, 3.2, 0))
	for i in 9:
		var z := 4.0 - i * 3.4
		_kit("arch6", Vector3(0, 0, z))
		_kit("pipe2", Vector3(-2.9, 2.5, z - 1.7), -PI / 2.0, 1.6)
		if i % 2 == 0:
			_kit("lamp_hang", Vector3(0, 3.3, z - 1.7))
			_light(Vector3(0, 3.0, z - 1.7), Color(1.0, 0.72, 0.3), 1.8, 8.0, i < 4)
	_kit("barrel", Vector3(2.4, 0, -3.0))
	_kit("crate", Vector3(-2.3, 0, -6.0), 0.4)
	_actor("morrow", Vector3(0.3, 0, -1.0), 0.0)
	_cam(Vector3(0.9, 1.6, 4.2), Vector3(0.2, 1.8, 2.2), Vector3(0.1, 1.4, -5.0))
