extends "res://scripts/levels/SetPiece.gd"
## Interlude after Chapter 1: the burst main floods a surge shaft. Climb before it fills.

const CENTRE := Vector3(20, 0, 20)
const CORNERS := [Vector3(-5.7, 0, -5.7), Vector3(5.7, 0, -5.7), Vector3(5.7, 0, 5.7), Vector3(-5.7, 0, 5.7)]
const STEP := 2.2
const TOP := 6

var rising := false
var reached := 0
var _pause := 0.0
var _bridge: Node3D
var _bridge_shape: CollisionShape3D
var _grate: Node3D
var _grate_shape: CollisionShape3D
var _spouts: Array = []
var _warn := 0.0

## Standing point of landing k (0 is the shaft floor).
func landing(k: int) -> Vector3:
	return CENTRE + CORNERS[k % 4] + Vector3(0, STEP * k, 0)

func build() -> void:
	next_chapter = "ch2"
	style["ambient"] = Color(0.3, 0.36, 0.42)
	style["ambient_energy"] = 1.35
	style["fog"] = Color(0.04, 0.07, 0.09)
	style["lamp"] = Color("ffb648")
	setup(20, 20)
	start_yaw = -PI / 2.0
	env.fog_density = 0.012
	mark("start", 7, 7)
	var brick := stone("7a4a30", "4d2f22", "brick")
	var rock := stone("77705f", "5b5548")
	var deck := stone("6f6450", "4c4638", "flag", true)
	var iron := M.flat(Color("3b4146"), 0.45, 0.8)
	# Shaft floor and walls, with stone bands every few metres.
	slab(CENTRE + Vector3(0, -0.5, 0), Vector3(14, 1, 14), deck)
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var size := Vector3(1.0, 24, 16) if side.x != 0 else Vector3(16, 24, 1.0)
		slab(CENTRE + side * 7.5 + Vector3(0, 11.5, 0), size, brick)
		for h in [4.0, 8.6, 13.0, 17.5]:
			slab(CENTRE + side * 6.92 + Vector3(0, h, 0), Vector3(0.2, 0.28, 14) if side.x != 0 else Vector3(14, 0.28, 0.2), rock, false)
		for off in [-3.5, 3.5]:
			var along: Vector3 = Vector3(side.z, 0, side.x) * off
			slab(CENTRE + side * 6.9 + along + Vector3(0, 11, 0), Vector3(0.24, 22, 0.55) if side.x != 0 else Vector3(0.55, 22, 0.24), rock, false)
	lamp(landing(0) + Vector3(-0.8, 3.2, -0.8), 2.2, null, true, 11.0)
	lamp(landing(2) * Vector3(1, 0, 1) + Vector3(0.8, 3.0, 0.8), 1.6, null, false, 10.0)
	lamp(CENTRE + Vector3(-5.0, 5.0, 4.0), 1.4, Color("9fd8ff"), false, 12.0)
	# Central riser main and its branches.
	pillar(CENTRE, 1.1, 22.0, M.flat(Color("5f4a2a"), 0.4, 0.85))
	for h in [3.4, 7.8, 12.2]:
		M.cyl(self, 1.35, 0.35, iron, CENTRE + Vector3(0, h, 0))
		var d := Vector3(cos(h), 0, sin(h))
		pipe(CENTRE + d * 1.0 + Vector3(0, h + 1.0, 0), CENTRE + d * 7.0 + Vector3(0, h + 1.0, 0), 0.22)
	# Landings and the ramps that spiral between them.
	for k in range(1, TOP + 1):
		var at := landing(k)
		slab(at + Vector3(0, -0.15, 0), Vector3(2.6, 0.3, 2.6), deck)
		M.box(self, Vector3(2.7, 0.1, 2.7), iron, at + Vector3(0, -0.34, 0))
		var out := Vector3(signf(at.x - CENTRE.x), 0, signf(at.z - CENTRE.z))
		slab(at + Vector3(out.x * 1.05, -0.9, out.z * 1.05), Vector3(0.25, 1.6, 0.25), iron, false)
		lamp(at + Vector3(out.x * 0.9, 3.0, out.z * 0.9), 1.5, null, k % 2 == 1, 9.0)
	for k in TOP:
		var a := landing(k)
		var b := landing(k + 1)
		var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var from := a + dir * 1.3
		var to := b - dir * 1.3
		var inward := Vector3(CENTRE.x - (a.x + b.x) / 2.0, 0, CENTRE.z - (a.z + b.z) / 2.0).normalized()
		if k == 1:
			# The second flight has lost its middle: a cranked bridge swings in.
			var m1 := from.lerp(to, 0.33)
			var m2 := from.lerp(to, 0.67)
			ramp(from, m1, 2.2, deck)
			ramp(m2, to, 2.2, deck)
			rail(from + inward * 1.1, m1 + inward * 1.1)
			rail(m2 + inward * 1.1, to + inward * 1.1)
			_bridge = ramp(m1, m2, 2.0, M.flat(Color("8a6a30"), 0.4, 0.8), 0.18)
			_bridge_shape = world_body.get_child(world_body.get_child_count() - 1)
		else:
			ramp(from, to, 2.2, deck)
			rail(from + inward * 1.1, to + inward * 1.1)
	rail(landing(TOP) + Vector3(-1.3, 0, -1.3), landing(TOP) + Vector3(-1.3, 0, 1.3))
	# Jammed grating across the foot of the fourth flight.
	var g3 := landing(3).lerp(landing(4), 0.17)
	_grate = M.node(self, g3)
	var along: Vector3 = landing(4) - landing(3)
	_grate.rotation.y = atan2(along.x, along.z)
	for i in 9:
		M.cyl(_grate, 0.04, 2.3, iron, Vector3(-1.05 + i * 0.26, 1.15, 0))
	for y in [0.3, 1.9]:
		M.box(_grate, Vector3(2.3, 0.1, 0.1), iron, Vector3(0, y, 0))
	_grate_shape = _collider(world_body, g3 + Vector3(0, 1.2, 0), Vector3(2.4, 2.4, 0.2))
	_grate_shape.rotation.y = _grate.rotation.y
	# Spouts pouring in.
	for s in [[Vector3(-6.8, 13.0, 1.5), Vector3(1, 0, 0)], [Vector3(2.0, 9.0, -6.8), Vector3(0, 0, 1)], [Vector3(6.8, 16.0, -2.0), Vector3(-1, 0, 0)]]:
		_spout(CENTRE + s[0], s[1])
	for p in [Vector2(-3, 2), Vector2(2.5, -3), Vector2(3, 3.4), Vector2(-2.6, -3.3)]:
		floater(CENTRE + Vector3(p.x, 0, p.y), "crate" if p.x > 0 else "barrel", 0.65)
	make_water(Vector2(CENTRE.x, CENTRE.z), Vector2(14, 14), -0.4)

	interact("bridge", landing(1) + Vector3(-0.6, 0.0, 0.6), "Crank the swing bridge", func():
		Sfx.play("gate")
		stage("i1_bridge")
		UI.caption("the bridge groans into place"), {"hold": 1.2, "radius": 2.0, "cond": func(): return not Game.has("i1_bridge")})
	M.ring(self, 0.22, 0.3, M.flat(Color("c7352b"), 0.35, 0.5), landing(1) + Vector3(-0.6, 1.0, 0.6))
	M.cyl(self, 0.07, 1.0, iron, landing(1) + Vector3(-0.6, 0.5, 0.6))
	interact("grate", g3 - along.normalized() * 0.7, "Wrench the jammed grating free", func():
		Sfx.play("clank", 4.0)
		stage("i1_grate"), {"hold": 1.4, "radius": 1.7, "cond": func(): return not Game.has("i1_grate")})
	for k in [2, 4]:
		var out := Vector3(signf(landing(k).x - CENTRE.x), 0, signf(landing(k).z - CENTRE.z))
		var vp: Vector3 = landing(k) + out * 0.8
		M.cyl(self, 0.09, 1.0, iron, vp + Vector3(0, 0.5, 0))
		M.ring(self, 0.24, 0.32, M.flat(Color("ffc52f"), 0.35, 0.6, 0.4), vp + Vector3(0, 1.05, 0))
		var flag := "i1_bleed%d" % k
		sign_at(vp + Vector3(0, 1.7, 0), "BLEED VALVE", Color("ffc52f"), 26)
		interact(flag, vp, "Open the bleed valve (holds the water back)", func():
			Sfx.play("valve")
			Sfx.play("steam", -4.0)
			_pause = 9.0
			stage(flag, false)
			UI.toast("The water stops rising - for a moment."), {"hold": 1.0, "radius": 1.6, "cond": func(): return not Game.has(flag)})
	door(landing(TOP) + Vector3(0.2, 0, 1.2), 0.0, "FLOODWORKS SERVICE DOOR")
	interact("exit", landing(TOP) + Vector3(0, 0, 0.5), "Get through the service door", func():
		rising = false
		Sfx.play("gate", 4.0)
		UI.director.play(self, [Scenes.morrow(self, "Door. Shut. Stay shut. Thank you.", "slump", "worried")], finish),
		{"radius": 1.8, "cond": func(): return absf(player.global_position.y - STEP * TOP) < 1.0})
	for k in range(1, TOP + 1):
		var h := STEP * k
		trigger(landing(k), 1.6, _arrive.bind(k), "", func(): return absf(player.global_position.y - h) < 0.8)

func _spout(p: Vector3, out: Vector3) -> void:
	var mouth := M.cyl(self, 0.5, 0.7, M.flat(Color("5f4a2a"), 0.4, 0.85), p)
	mouth.quaternion = Quaternion(Vector3.UP, out)
	var fx := CPUParticles3D.new()
	fx.position = p + out * 0.4
	fx.amount = 700
	fx.lifetime = 1.5
	fx.local_coords = false
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = 0.24
	fx.direction = out
	fx.spread = 5.0
	fx.initial_velocity_min = 2.0
	fx.initial_velocity_max = 2.8
	fx.gravity = Vector3(0, -9.0, 0)
	var q := SphereMesh.new()
	q.radius = 0.028
	q.height = 0.26
	q.radial_segments = 5
	q.rings = 2
	q.material = M.flat(Color(0.5, 0.75, 0.78, 0.4), 0.15, 0.0, 0.12)
	fx.mesh = q
	fx.emitting = false
	add_child(fx)
	_spouts.append([fx, p + out * 1.4, emitter(p + out, "flood", -6.0)])

func speed() -> float:
	return [0.2, 0.29, 0.37][Game.difficulty]

func _arrive(k: int) -> void:
	if k <= reached:
		return
	reached = k
	Game.flags["i1_landing"] = k
	main.checkpoint()
	match k:
		2:
			UI.say([["Dot", "I can hear it on the line. Bleed valves on the landings - they'll buy you seconds, if you can spare them."]])
		3:
			UI.say([["Morrow", "Something grabbed this grating from the other side. It's bent downward."]])
		5:
			UI.say([["Undertone", "Stay. It is quiet under the water."], ["Morrow", "Tempting. No."]])

func refresh() -> void:
	var open := Game.has("i1_bridge")
	_bridge.visible = open
	_bridge_shape.disabled = not open
	_grate.visible = not Game.has("i1_grate")
	_grate_shape.disabled = Game.has("i1_grate")
	objective("Climb out of the surge shaft before it fills.", landing(TOP))

func intro() -> void:
	# Reloads resume with the water a safe distance below the last landing reached.
	reached = int(Game.flags.get("i1_landing", 0))
	UI.director.play(self, opening(), start_flood)

func opening() -> Array:
	return [
		{"cam": CENTRE + Vector3(-4.5, 1.4, 2.5), "cam_to": CENTRE + Vector3(-4.0, 3.0, 3.5), "look": CENTRE + Vector3(2.0, 2.0, -3.0), "look_to": CENTRE + Vector3(0, 13.0, 0), "fov": 72.0, "time": 5.0,
			"text": "The burst main has found the old surge shaft. Morrow is standing at the bottom of it."},
		{"cam": CENTRE + Vector3(3.0, 11.0, 3.0), "cam_to": CENTRE + Vector3(3.5, 14.0, 4.0), "look": CENTRE + Vector3(-5.0, 7.0, -3.0), "fov": 70.0,
			"text": "Every spillway in the district is emptying into it at once.", "do": func():
				for s in _spouts:
					s[0].emitting = true
				Sfx.play("surge", 2.0)},
		Scenes.dot(self, "Up! Service door at the top. Don't argue with the water, Morrow - just go up!", "both", "surprised", true),
	]

func start_flood() -> void:
	rising = true
	for s in _spouts:
		s[0].emitting = true
		if not s[2].playing:
			s[2].play()
	set_water(maxf(-0.4, STEP * int(Game.flags.get("i1_landing", 0)) - 3.2))

func begin() -> void:
	super()
	if Game.has("intro_" + id):
		reached = int(Game.flags.get("i1_landing", 0))
		start_flood.call_deferred()

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or UI.directing() or not rising:
		return
	_pause -= delta
	if _pause <= 0.0:
		set_water(minf(water_y + speed() * delta, STEP * TOP - 0.6))
	for s in _spouts:
		if randf() < delta * 5.0:
			water_fx.ripple(Vector3(s[1].x, water_y, s[1].z), 1.2)
	_warn -= delta
	var gap: float = player.global_position.y - water_y
	if _warn <= 0.0 and gap < 1.2:
		_warn = 2.5
		Sfx.play("splash", -4.0, 0.6)
		UI.caption("water roaring close below")
		player.shake = 0.3
	if submerged():
		sweep_away()

## Caught by the flood: back to the last landing, with a little more time.
func sweep_away() -> void:
	var k := int(Game.flags.get("i1_landing", 0))
	water_fx.splash(Vector3(player.global_position.x, water_y, player.global_position.z), 2.0)
	player.teleport(landing(k) if k > 0 else pos("start"))
	set_water(maxf(-0.4, STEP * k - 3.2))
	_pause = 3.0
	Sfx.play("bones", 2.0)
	UI.toast("The water takes Morrow apart. He reassembles on the last landing.", 4.0)
