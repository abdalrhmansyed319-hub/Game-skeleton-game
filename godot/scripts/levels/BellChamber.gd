extends "res://scripts/levels/SetPiece.gd"
## Chapter 5, Part Three: the Bell Chamber. The boss encounter.
##
## Rules, all visible before they are needed:
##   it is blind; falling water drowns what is made beside it; the great bell keeps what it covers.
## Phase 1  Open the two sluices. Their cascades drive the winch and are the first safe noise.
## Phase 2  The floor floods (wading is loud). It starts to shout. Lure it under the bell and drop it.
## Phase 3  It breaks out. The cords are torn, one cascade is choked. Open the north sluice to
##          re-wind the winch, then be the bait yourself.
## Then     Ring the bell.
## Flags: b1_w, b1_e, b1_t1 (first trap), b1_n, b1_trapped, b1_rung.

const Choir := preload("res://scripts/actors/Choir.gd")
const C := Vector3(16, 0, 15)
const BELL_UP := 5.4
const TRAP_RADIUS := 2.2
const FLOOD := 0.3
const BOARDS := [Rect2(2, 14.2, 11, 1.6), Rect2(19, 14.2, 11, 1.6), Rect2(15.2, 19, 1.6, 9)]
const WANDER := [Vector3(8, 0, 7), Vector3(24, 0, 7), Vector3(24, 0, 23), Vector3(8, 0, 23), Vector3(16, 0, 7)]

var boss
var bell: Node3D
var bell_state := "raised"      # raised, falling, down, rising
var _bell_t := 0.0
var _bell_shapes: Array = []
var _shadow: MeshInstance3D
var _cascades := {}             # "w"/"e"/"n" -> {fx, column, pos, snd}
var _wheels := {}
var _gauges: Array = []
var _cord_cd := {}
var _cord_rings := {}          # cord id -> times rung: the Choir learns each bell voice
var _wade_t := 0.0
var _creak_t := 0.0
var _idle_t := 0.0
var _trap_t := -1.0
var _wander := 0
var _door_shape: CollisionShape3D
var _door: Node3D

func phase() -> int:
	if Game.has("b1_trapped"):
		return 4
	if Game.has("b1_t1"):
		return 3
	if Game.has("b1_w") and Game.has("b1_e"):
		return 2
	return 1

func build() -> void:
	next_chapter = "ch6"
	style["ambient"] = Color(0.3, 0.46, 0.5)
	style["ambient_energy"] = 1.25
	style["fog"] = Color(0.01, 0.08, 0.09)
	style["lamp"] = Color("bfe6da")
	setup(16, 18)
	env.fog_density = 0.01
	env.volumetric_fog_density = 0.012
	start_yaw = 0.0
	mark("start", 7, 16)
	mark("station", 10, 16)
	var deck := stone("57675f", "384540", "flag", true)
	var wall := stone("3e524e", "273735", "brick")
	var iron := M.flat(Color("30363a"), 0.4, 0.85)
	var brass := M.flat(Color("9a7434"), 0.35, 0.9)
	slab(Vector3(16, -0.5, 18), Vector3(30, 1, 36), deck)
	for w in [[Vector3(1.5, 5, 18), Vector3(1, 12, 36)], [Vector3(30.5, 5, 18), Vector3(1, 12, 36)], [Vector3(16, 5, 1.5), Vector3(30, 12, 1)], [Vector3(16, 5, 34.5), Vector3(30, 12, 1)],
		[Vector3(7.5, 2.5, 28.5), Vector3(11, 5, 1)], [Vector3(24.5, 2.5, 28.5), Vector3(11, 5, 1)]]:
		slab(w[0], w[1], wall)
	slab(Vector3(16, 11.4, 18), Vector3(30, 0.5, 36), stone("222c2a", "151b1a", "brick"), false)
	sign_at(Vector3(16, 4.3, 27.9), "THE BELL CHAMBER", Color("ffc52f"), 44, false)
	sign_at(Vector3(20.6, 2.7, 27.9), "IT CANNOT SEE.\nFALLING WATER DROWNS ITS HEARING.\nWHAT THE BELL COVERS, THE BELL KEEPS.", Color("e8dfc4"), 26, false)
	sign_at(Vector3(11.0, 2.5, 27.9), "SHEETS OF WATER POWER\nTHE WINCH. OPEN SLUICES:\nWEST  +  EAST", Color("7ad7ff"), 26, false)

	for p in [Vector3(9, 0, 9), Vector3(23, 0, 9), Vector3(9, 0, 21), Vector3(23, 0, 21)]:
		pillar(p, 0.95, 11.0, wall)
		astar.set_point_solid(to_cell(p), true)
	# Brass ring marking where the bell will land.
	M.ring(self, TRAP_RADIUS + 0.1, TRAP_RADIUS + 0.35, brass, C + Vector3(0, 0.02, 0))
	for i in 12:
		var a := TAU * i / 12.0
		M.box(self, Vector3(0.14, 0.03, 0.55), brass, C + Vector3(sin(a) * 2.9, 0.015, cos(a) * 2.9), Vector3(0, rad_to_deg(a), 0))
	# Gantry that carries the bell.
	for z in [-1.2, 1.2]:
		slab(Vector3(16, 10.4, C.z + z), Vector3(29, 0.35, 0.35), iron, false)
	for x in [-4.0, 4.0]:
		slab(Vector3(16 + x, 10.7, C.z), Vector3(0.4, 0.4, 3.0), iron, false)
	_build_bell()

	for b in BOARDS:
		var wood := M.surface("plank", Color("7a5a34"), Color("553c22"), 0.5, {"grime": 0.5})
		var long_x: bool = b.size.x > b.size.y
		var n := int(maxf(b.size.x, b.size.y) / 0.55)
		for i in n:
			var at: Vector2 = b.position + (Vector2((i + 0.5) * b.size.x / n, b.size.y / 2.0) if long_x else Vector2(b.size.x / 2.0, (i + 0.5) * b.size.y / n))
			var plank := M.node(self, Vector3(at.x, 0.03, at.y))
			M.box(plank, Vector3(0.48, 0.07, 1.6) if long_x else Vector3(1.6, 0.07, 0.48), wood)
			floaters_boards.append(plank)

	_sluice("w", Vector3(3.0, 0, 12.6), Vector3(4.4, 0, 15), "WEST")
	_sluice("e", Vector3(29.0, 0, 12.6), Vector3(27.6, 0, 15), "EAST")
	_sluice("n", Vector3(12.6, 0, 3.0), Vector3(16, 0, 4.4), "NORTH")
	for i in 2:
		_gauges.append(M.ball(self, 0.16, M.flat(Color("2a2f30"), 0.3, 0.4), Vector3(17.4 + i * 0.5, 1.75, 10.5)))

	lever("release", Vector3(16, 0, 10.5), "Pull the bell release", drop_bell,
		{"cond": func(): return bell_state == "raised" and _armed(), "radius": 1.6})
	sign_at(Vector3(16, 2.15, 10.5), "BELL RELEASE", Color("ffc52f"), 30)
	_cord("nw", Vector3(5, 0, 5), Vector3(5, 3.2, 3.0), "Ring the north-west bell")
	_cord("ne", Vector3(27, 0, 5), Vector3(27, 3.2, 3.0), "Ring the north-east bell")
	_cord("s", Vector3(20, 0, 26), Vector3(20, 3.2, 27.4), "Ring the south bell")
	_cord("dais", Vector3(20.2, 0, 11.6), C + Vector3(0, 4.6, 0), "Haul the clapper chain (rings over the bell ring)")

	station("station")
	# Exit, behind a shutter that the ringing opens.
	door(Vector3(25, 0, 2.1), PI, "TO THE RESERVOIR")
	_door = M.node(self, Vector3(25, 0, 2.5))
	M.box(_door, Vector3(2.4, 3.0, 0.2), M.flat(Color("2c4a40"), 0.4, 0.6), Vector3(0, 1.5, 0))
	for y in [0.5, 1.5, 2.5]:
		M.box(_door, Vector3(2.42, 0.16, 0.26), brass, Vector3(0, y, 0))
	_door_shape = _collider(barrier_body, Vector3(25, 1.5, 2.5), Vector3(2.4, 3.0, 0.3))
	interact("exit", Vector3(25, 0, 3.4), "Go down to the reservoir", finish, {"radius": 1.6, "cond": func(): return Game.has("b1_rung")})
	interact("ring_bell", C + Vector3(0, 0, 2.9), "Strike the drowned bell", _ring,
		{"radius": 1.6, "cond": func(): return Game.has("b1_trapped") and not Game.has("b1_rung")})

	for p in [Vector3(4, 3.4, 4), Vector3(28, 3.4, 4), Vector3(4, 3.4, 24), Vector3(28, 3.4, 24), Vector3(16, 3.6, 32), Vector3(16, 4.0, 3.0)]:
		lamp(p, 2.2, Color("ffc97a"), false, 13.0)
	for side in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = C + Vector3(side * 7.0, 9.5, 5.0)
		spot.light_color = Color("bfeee6")
		spot.light_energy = 7.0
		spot.spot_range = 18.0
		spot.spot_angle = 30.0
		spot.light_volumetric_fog_energy = 2.0
		spot.shadow_enabled = true
		add_child(spot)
		spot.look_at_from_position(spot.position, C + Vector3(0, 1.0, 0))
	make_water(Vector2(16, 14.75), Vector2(28, 26.5), -0.25)
	_tape(Vector3(3.2, 0.4, 26.5), "tape_b1_a")
	_tape(Vector3(28.8, 0.4, 3.5), "tape_b1_b")
	trigger(Vector3(16, 0, 27), 2.5, func(): main.checkpoint(), "b1_entered")

	boss = Choir.new()
	boss.level = self
	boss.position = Vector3(16, 0, 6)
	add_child(boss)
	enemies.append(boss)

var floaters_boards: Array = []

func _tape(p: Vector3, flag: String) -> void:
	if Game.has(flag):
		return
	var n := M.node(self, p)
	M.ring(n, 0.07, 0.17, M.flat(Color("b8b8b0"), 0.25, 0.5, 0.25), Vector3.ZERO, Vector3(60, 0, 0))
	interact(flag, p, "Take repair tape", func():
		if Game.add_tape():
			Game.set_flag(flag)
			Sfx.play("pickup")
			n.queue_free(), {"cond": func(): return not Game.has(flag)})

func _build_bell() -> void:
	bell = M.node(self, C + Vector3(0, BELL_UP, 0))
	var brass := M.flat(Color("8a6a2e"), 0.32, 0.92)
	var dark := M.flat(Color("2d3a36"), 0.45, 0.85)
	# A caged diving bell: solid crown, open ribs, so whatever it holds stays visible.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(0.01, 4.9), Vector2(0.7, 4.8), Vector2(1.45, 4.45), Vector2(1.95, 3.9), Vector2(2.15, 3.45)]
	for i in 28:
		for j in profile.size() - 1:
			var quad: Array = []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(k[0]) / 28.0
				var q: Vector2 = profile[k[1]]
				quad.append(Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
			for v in quad:
				st.add_vertex(v)
	st.generate_normals()
	var shell := M.flat(Color("7a5c28"), 0.3, 0.9).duplicate() as StandardMaterial3D
	shell.cull_mode = BaseMaterial3D.CULL_DISABLED
	M.add(bell, st.commit(), shell)
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var top := Vector3(cos(a) * 2.12, 3.45, sin(a) * 2.12)
		var low := Vector3(cos(a) * 2.35, 0.15, sin(a) * 2.35)
		var rib := M.cyl(bell, 0.075, top.distance_to(low), brass, (top + low) / 2.0)
		rib.quaternion = Quaternion(Vector3.UP, (top - low).normalized())
	for r in [[2.15, 3.45], [2.25, 1.8], [2.36, 0.18]]:
		M.ring(bell, r[0] - 0.1, r[0] + 0.1, dark if r[1] > 1.0 else brass, Vector3(0, r[1], 0))
	M.ring(bell, 0.2, 0.42, dark, Vector3(0, 5.2, 0), Vector3(90, 0, 0))
	M.cyl(bell, 0.08, 6.0, dark, Vector3(0, 8.2, 0))
	sign_at(C + Vector3(0, 10.0, 0), "", Color.WHITE, 10)
	for i in 14:
		var a := TAU * i / 14.0
		var s := _collider(world_body, C + Vector3(cos(a) * 2.35, 1.6, sin(a) * 2.35), Vector3(1.1, 3.2, 0.2))
		s.rotation.y = PI / 2.0 - a
		s.disabled = true
		_bell_shapes.append(s)
	_shadow = M.ring(self, TRAP_RADIUS - 0.1, TRAP_RADIUS + 0.1, M.flat(Color("ff5a3a"), 0.4, 0.0, 2.0), C + Vector3(0, 0.05, 0))
	_shadow.visible = false

func _sluice(k: String, wheel_at: Vector3, fall: Vector3, label: String) -> void:
	var n := M.node(self, wheel_at)
	n.rotation.y = -PI / 2.0 if k == "w" else (PI / 2.0 if k == "e" else PI)
	Models.piece(n, "valve_body")
	var w := M.node(n, Vector3(0, 1.0, -0.56))
	Models.piece(w, "valve_handle")
	_wheels[k] = w
	sign_at(wheel_at + Vector3(0, 1.95, 0), Loc.translate(label) + " " + Loc.translate("SLUICE"), Color("7ad7ff"), 30)
	# The spout and the sheet of water it lets go.
	var iron := M.flat(Color("3b4146"), 0.4, 0.85)
	var toward := Vector3(1, 0, 0) if k == "w" else (Vector3(-1, 0, 0) if k == "e" else Vector3(0, 0, 1))
	var edge := Vector3(2.0, 7.0, fall.z) if k == "w" else (Vector3(30.0, 7.0, fall.z) if k == "e" else Vector3(fall.x, 7.0, 2.0))
	var lip := Vector3(fall.x, 7.0, fall.z)
	pipe(edge, lip + toward * 0.2, 0.45, Color("5a6a62"))
	M.box(self, Vector3(1.0, 0.25, 3.0) if toward.x != 0 else Vector3(3.0, 0.25, 1.0), iron, lip + Vector3(0, -0.35, 0))
	var fx := CPUParticles3D.new()
	fx.position = lip + Vector3(0, -0.5, 0)
	fx.amount = 320
	fx.lifetime = 1.0
	fx.preprocess = 1.0
	fx.emitting = false
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fx.emission_box_extents = Vector3(0.12, 0.1, 1.4) if toward.x != 0 else Vector3(1.4, 0.1, 0.12)
	fx.direction = Vector3.DOWN
	fx.spread = 3.0
	fx.gravity = Vector3(0, -9.0, 0)
	fx.initial_velocity_min = 1.5
	fx.initial_velocity_max = 2.5
	var q := BoxMesh.new()
	q.size = Vector3(0.035, 0.42, 0.035)
	q.material = M.flat(Color(0.62, 0.9, 0.95, 0.55), 0.1, 0.0, 0.5)
	fx.mesh = q
	add_child(fx)
	var column := M.box(self, Vector3(0.14, 6.4, 2.8) if toward.x != 0 else Vector3(2.8, 6.4, 0.14), M.flat(Color(0.35, 0.75, 0.82, 0.22), 0.05, 0.2, 0.25), Vector3(fall.x, 3.3, fall.z))
	column.visible = false
	var snd := emitter(fall + Vector3(0, 1.0, 0), "flood", 0.0)
	_cascades[k] = {"fx": fx, "column": column, "pos": fall, "snd": snd}
	maskers.append({"pos": fall, "radius": 3.6, "active": func(): return flowing(k)})
	var flag := "b1_" + k
	interact("sluice_" + k, wheel_at + n.basis * Vector3(0, 0, -0.75), "Open the %s sluice" % label.to_lower(), func():
		Sfx.play("valve")
		Sfx.play("sluice", 2.0)
		create_tween().tween_property(w, "rotation:z", w.rotation.z + TAU * 2.0, 1.4)
		Game.make_noise(wheel_at, 34.0)
		_sluice_opened(flag),
		{"hold": 2.4, "radius": 1.6, "cond": func(): return not Game.has(flag) and (phase() == 3 if k == "n" else phase() == 1)})

func flowing(k: String) -> bool:
	# The east cascade chokes when the bell is thrown off.
	if k == "e" and Game.has("b1_t1"):
		return false
	return Game.has("b1_" + k)

func _armed() -> bool:
	return phase() == 2 or (phase() == 3 and Game.has("b1_n"))

## The Choir learns a bell the way the Listener does: each cord lures it fully once,
## then less. The clapper chain (dais) is exempt - it rings directly over the brass ring.
func cord_radius(cid: String) -> float:
	if cid == "dais":
		return 34.0
	return [34.0, 18.0, 9.0][mini(int(_cord_rings.get(cid, 0)), 2)]

func cord_cooldown(cid: String) -> float:
	if cid == "dais":
		return 9.0
	return [9.0, 13.0, 18.0][mini(int(_cord_rings.get(cid, 0)), 2)]

func _cord(cid: String, at: Vector3, sound_at: Vector3, prompt: String) -> void:
	var n := M.node(self, at)
	var iron := M.flat(Color("2d3033"), 0.45, 0.8)
	M.cyl(n, 0.05, 2.4, iron, Vector3(0, 1.2, 0))
	M.cyl(n, 0.018, 1.2, M.flat(Color("c7352b"), 0.5, 0.0, 0.5), Vector3(0, 1.7, -0.14))
	var b := M.node(self, sound_at)
	Models.piece(b, "tool_can", Vector3.ZERO, 0.0, Vector3.ONE * 0.01)
	M.cyl(b, 0.34, 0.5, M.flat(Color("b88a3a"), 0.28, 0.9), Vector3.ZERO)
	M.ring(b, 0.3, 0.46, M.flat(Color("b88a3a"), 0.28, 0.9), Vector3(0, -0.26, 0))
	_cord_cd[cid] = 0.0
	interact("cord_" + cid, at + Vector3(0, 0, -0.1), prompt, func():
		var radius := cord_radius(cid)
		_cord_cd[cid] = cord_cooldown(cid)
		if cid != "dais":
			_cord_rings[cid] = int(_cord_rings.get(cid, 0)) + 1
		Sfx.play_at(self, sound_at, "bell", 12.0, 60.0)
		UI.caption("a bell tolls")
		if cid != "dais" and int(_cord_rings.get(cid, 0)) == 2:
			UI.caption("that bell again - it hesitates")
		create_tween().tween_property(b, "rotation:z", 0.5, 0.2).from(-0.5)
		Game.make_noise(Vector3(sound_at.x, 0, sound_at.z), radius),
		{"radius": 1.5, "cond": func(): return _cord_cd[cid] <= 0.0 and (phase() == 2 if cid == "dais" else phase() < 3)})

# ------------------------------------------------------------ progress
func _sluice_opened(flag: String) -> void:
	Game.set_flag(flag)
	Sfx.play("solve", -6.0)
	_apply_cascades()
	if flag == "b1_n":
		UI.say([["Morrow", "Winch is turning. No cords left, though. If it wants a noise under that bell, it'll have to be me."]])
	elif phase() == 2:
		_start_phase_two(true)
	else:
		UI.say([["Morrow", "One sheet running. Stand beside that and it can't hear a thing. One more for the winch."]])
	refresh()
	main.checkpoint()

func _apply_cascades() -> void:
	for k in _cascades:
		var c: Dictionary = _cascades[k]
		var on := flowing(k)
		c["fx"].emitting = on
		c["column"].visible = on
		if on and not c["snd"].playing:
			c["snd"].play()
		elif not on:
			c["snd"].stop()

func _start_phase_two(staged: bool) -> void:
	boss.set_phase(2)
	Game.rest()
	if staged:
		Sfx.play("surge", 2.0)
		UI.toast("The floor floods. Wading is loud; the duckboards and the cascades are not.", 6.0)
		UI.say([["Morrow", "Winch is wound. And the drains are shut, naturally."], ["Morrow", "Get it onto the brass ring, then pull the release. The clapper chain rings right over it."]])

## The release lever: the bell falls. Whatever is inside the brass ring stays inside.
func drop_bell() -> void:
	bell_state = "falling"
	_bell_t = 0.0
	_shadow.visible = true
	Sfx.play("clank", 4.0, 0.6)

func _bell_landed() -> void:
	bell_state = "down"
	Sfx.play("bell_slam", 6.0)
	_shadow.visible = false
	for s in _bell_shapes:
		s.disabled = false
	player.shake = 0.9
	var pp: Vector3 = player.global_position
	var away := (pp - C) * Vector3(1, 0, 1)
	if away.length() < 2.6:
		# Morrow was under it: he is thrown clear, and it hurts.
		var out := away.normalized() if away.length() > 0.1 else Vector3(0, 0, 1)
		player.teleport(C + out * 3.2)
		Game.death_cause = "bell"
		player.hurt(1, C)
	var inside: bool = Vector2(boss.global_position.x - C.x, boss.global_position.z - C.z).length() < TRAP_RADIUS
	if inside and boss.state != "quiet":
		boss.trap(C)
		if phase() == 2:
			_trap_t = 4.0
			UI.caption("the voices hammer the inside of the bell")
		else:
			_final_trap()
	else:
		_trap_t = 2.0
		UI.toast("It wasn't under the bell. The winch hauls it back up.")
		Game.make_noise(C, 34.0)

func _break_out() -> void:
	UI.director.play(self, [
		{"cam": C + Vector3(5.5, 2.2, 6.5), "cam_to": C + Vector3(4.5, 2.6, 5.0), "look": C + Vector3(0, 2.0, 0), "fov": 48.0, "time": 3.0,
			"text": "Inside the cage the voices stop arguing, and pull the same way.", "do": func(): Sfx.play("choir_inhale", 6.0)},
		{"cam": C + Vector3(-6.0, 1.0, 5.0), "cam_to": C + Vector3(-7.0, 1.4, 6.0), "look": C + Vector3(0, 3.0, 0), "fov": 55.0, "time": 3.2,
			"text": "The bell goes up like a thrown hat. The east channel chokes. The bell cords come down.", "do": _throw_bell},
	], _start_phase_three)

func _throw_bell() -> void:
	bell_state = "rising"
	_bell_t = 0.0
	for s in _bell_shapes:
		s.disabled = true
	Sfx.play("choir_shout", 8.0)
	Sfx.play("bell_slam", 2.0, 1.3)
	boss.burst()

func _start_phase_three() -> void:
	if bell_state == "down":
		_throw_bell()
	Game.set_flag("b1_t1")
	boss.set_phase(3)
	Game.rest()
	_apply_cascades()
	UI.say([["Morrow", "It learns. Cords are down, east water's gone, and the winch has run out."], ["Morrow", "North sluice. Then I stand on the ring, make a racket, and don't be there when it arrives."]])
	refresh()
	main.checkpoint()

func _final_trap() -> void:
	Game.set_flag("b1_trapped")
	refresh()
	main.checkpoint()
	UI.director.play(self, [
		{"cam": C + Vector3(4.5, 3.6, 6.5), "cam_to": C + Vector3(3.5, 2.6, 5.5), "look": C + Vector3(0, 1.8, 0), "fov": 46.0, "time": 4.0,
			"text": "This time the bell holds. Inside, a great many people are talking at once.", "do": func(): Sfx.play("whisper", 4.0)},
	], func(): UI.say([["Morrow", "A bell's for calling people home. Let's see if it still works."]]))

func _ring() -> void:
	Game.set_flag("b1_rung")
	player.swing_wrench()
	Sfx.play("bell", 10.0, 0.45)
	Sfx.play("bell_slam", -2.0, 0.8)
	boss.fall_silent()
	refresh()
	UI.director.play(self, [
		{"cam": C + Vector3(2.0, 1.6, 6.0), "cam_to": C + Vector3(1.0, 1.4, 4.6), "look": C + Vector3(0, 1.4, 0), "fov": 44.0, "time": 4.5,
			"text": "One long note. The voices stop talking over one another to listen to it."},
		{"cam": C + Vector3(-3.0, 3.0, 4.0), "cam_to": C + Vector3(-4.5, 4.5, 6.0), "look": C + Vector3(0, 1.0, 0), "fov": 50.0, "time": 4.5,
			"text": "It folds itself down under the brass, the way people sit when they have been walking a long time."},
		Scenes.morrow(self, "Stay there. Someone will come and ask your names. Properly, this time.", "chest", "sad"),
	], func():
		UI.toast("The reservoir door is open.")
		main.checkpoint())

func opening() -> Array:
	return [
		{"cam": Vector3(16, 3.0, 31), "cam_to": Vector3(16, 4.2, 27), "look": C + Vector3(0, 4.0, 0), "fov": 55.0, "time": 4.5,
			"text": "A drowned bell, big enough to stand a tram in, hangs over a ring of brass.", "do": func(): boss.position.y = -4.6},
		{"cam": Vector3(11, 1.2, 14), "cam_to": Vector3(12.5, 1.5, 12.5), "look": Vector3(16, 2.2, 6), "fov": 50.0, "time": 4.5,
			"text": "Under it, something that has followed every noise Morrow ever made stands up out of the floor.",
			"do": func():
				Sfx.play("choir_inhale", 2.0)
				boss.create_tween().tween_property(boss, "position:y", 0.0, 3.0)},
		{"cam": Vector3(18.0, 1.6, 11.0), "cam_to": Vector3(17.2, 2.8, 9.6), "look": Vector3(16, 3.2, 6), "fov": 42.0, "time": 4.0,
			"text": "The Listener. All of it, this time. It has no eyes. It doesn't need them.",
			"do": func(): Sfx.play("choir_shout", 4.0)},
		Scenes.morrow(self, "No signal, no Dot. All right. It hears. So the trick is what it hears.", "think", "worried"),
	]

func intro() -> void:
	UI.director.play(self, opening(), func():
		boss.position.y = 0.0)

func begin() -> void:
	super()
	Sfx.ambient(true, "ch5")
	Sfx.mood("threat")
	boss.set_phase(mini(phase(), 3))
	if phase() >= 2:
		set_water(FLOOD)
	_apply_cascades()
	if Game.has("b1_trapped"):
		bell_state = "down"
		bell.position.y = 0.0
		for s in _bell_shapes:
			s.disabled = false
		boss.trap(C)
		if Game.has("b1_rung"):
			boss.fall_silent()

func refresh() -> void:
	var p := phase()
	if p == 1:
		var next := Vector3(29, 0, 12.6) if Game.has("b1_w") else Vector3(3, 0, 12.6)
		objective("Open the west and east sluices — both are needed to wind the bell winch. It hunts by ear: stay quiet.", next)
	elif p == 2:
		objective("Get it onto the brass ring and pull the bell release.", Vector3(16, 0, 10.5))
	elif p == 3 and not Game.has("b1_n"):
		objective("Open the north sluice to re-wind the winch.", Vector3(12.6, 0, 3.0))
	elif p == 3:
		objective("Lure it off: bang the big ring to draw the Listener away, slip out, then pull the bell release.", Vector3(16, 0, 10.5))
	elif not Game.has("b1_rung"):
		objective("Strike the bell.", C + Vector3(0, 0, 2.9))
	else:
		objective("Go down to the reservoir.", Vector3(25, 0, 3.4))
	var open := Game.has("b1_rung")
	_door.position.y = 3.2 if open else 0.0
	_door_shape.disabled = open
	for i in _gauges.size():
		var lit: bool = (Game.has("b1_w") if i == 0 else Game.has("b1_e")) if p < 3 else Game.has("b1_n")
		_gauges[i].material_override = M.flat(Color("3fe0c8"), 0.3, 0.0, 2.5) if lit else M.flat(Color("2a2f30"), 0.3, 0.4)

func on_board(p: Vector3) -> bool:
	for b in BOARDS:
		if b.has_point(Vector2(p.x, p.z)):
			return true
	return false

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or boss == null:
		return
	# Water rises in phase two and stays.
	var target := FLOOD if phase() >= 2 else -0.25
	if water_y != target:
		set_water(move_toward(water_y, target, delta * 0.3))
	for b in floaters_boards:
		b.position.y = maxf(0.02, water_y - 0.02)
	for k in _cord_cd:
		_cord_cd[k] = maxf(0.0, _cord_cd[k] - delta)
	_update_bell(delta)
	if UI.directing():
		return
	var pp: Vector3 = player.global_position
	var moving: bool = Vector2(player.velocity.x, player.velocity.z).length() > 0.6
	_wade_t -= delta
	if water_y > 0.1 and moving and player.mode == "body" and _wade_t <= 0.0 and not on_board(pp) and pp.z < 28.0:
		_wade_t = 0.45
		Sfx.play("splash", -14.0, randf_range(1.1, 1.4))
		Game.make_noise(pp, 5.0 if player.crouching else (18.0 if player.running else 10.0))
	# A wheel groans while it is being turned: lure the thing away first, or turn it under cover.
	_creak_t -= delta
	if player._holding and player.target != null and String(player.target.id).begins_with("sluice") and _creak_t <= 0.0:
		_creak_t = 0.8
		Sfx.play("creak", -4.0)
		Game.make_noise(pp, 14.0)
	if boss.state == "idle" and not Game.has("b1_trapped"):
		_idle_t += delta
		if _idle_t > 3.5:
			_idle_t = 0.0
			_wander = (_wander + 1 + randi() % 2) % WANDER.size()
			boss.goal = WANDER[_wander]
			boss._memory = 7.0
			boss.state = "stalk"
	else:
		_idle_t = 0.0

func _update_bell(delta: float) -> void:
	match bell_state:
		"falling":
			_bell_t += delta
			bell.position.y = maxf(0.0, BELL_UP - 0.5 * 30.0 * _bell_t * _bell_t)
			if bell.position.y <= 0.0:
				_bell_landed()
		"down":
			if _trap_t > 0.0 and not UI.directing():
				_trap_t -= delta
				if _trap_t <= 0.0:
					if boss.state == "trapped" and phase() == 2:
						_break_out()
					else:
						bell_state = "rising"
						for s in _bell_shapes:
							s.disabled = true
		"rising":
			bell.position.y = minf(BELL_UP, bell.position.y + delta * 2.6)
			if bell.position.y >= BELL_UP:
				bell_state = "raised"
