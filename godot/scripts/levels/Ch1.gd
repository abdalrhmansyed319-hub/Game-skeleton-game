extends "res://scripts/world/Level.gd"
const Scenes := preload("res://scripts/levels/Scenes.gd")
## Routine Blockage: the detachable hand, three valves, Pip, the first horror.

var _pump_wheel: Node3D
var _blockage: Node3D
var _grate: Node3D
var _flood_gate: Node3D
var _fan: Node3D
var _pip_trapped: Node3D
var _gauges: Label3D
var _fan_t := 0.0
var _silhouette: Node3D
var _dimming := false
var _light_tween: Tween

func build() -> void:
	start_yaw = -PI / 2.0
	init_grid(26, 20)
	room(10, 1, 7, 4)              # blocked pipe room
	room(18, 2, 2, 1)              # Pip's alcove
	room(17, 4, 3, 1, "c")         # duct to the grate switch
	room(19, 5, 1, 1, "c")
	room(17, 2, 1, 1)              # grate
	room(13, 5, 2, 2)
	room(1, 7, 17, 3)              # Lantern Junction
	room(8, 8, 9, 2, "~")
	room(18, 7, 1, 3)              # floodworks gate
	room(19, 7, 5, 3)
	room(1, 10, 2, 2)              # west loop
	room(1, 12, 11, 2)
	room(12, 12, 10, 4)            # pump room
	room(12, 14, 10, 2, "~")
	room(14, 10, 2, 2)
	room(13, 16, 1, 2, "c")        # duct to the pump latch
	room(14, 17, 4, 1, "c")
	room(17, 18, 1, 1, "c")
	mark("start", 2, 8)
	mark("entry", 1, 7)
	mark("station", 5, 9)
	mark("valve_a", 8, 7)
	mark("valve_b", 11, 7)
	mark("valve_c", 16, 7)
	mark("panel", 18, 12)
	mark("pump_port", 13, 15)
	mark("pump_duct", 13, 16)
	mark("fan", 15, 17)
	mark("latch", 17, 18)
	mark("grate_port", 16, 4)
	mark("grate_duct", 17, 4)
	mark("switch", 19, 5)
	mark("pip", 19, 2)
	mark("block", 13, 1)
	mark("job", 3, 7)
	mark("ring", 1, 13)
	mark("duck", 21, 15)
	mark("ticket", 10, 1)
	mark("tape", 16, 1)
	mark("tape2", 21, 12)
	mark("steam", 5, 12)
	mark("pipe1", 14, 11)
	mark("pipe2", 15, 11)
	mark("exit", 22, 8)
	bake()
	auto_lamps(7.5)
	station("station")
	ladder_prop()
	obstacle("pipe1")
	obstacle("pipe2")
	steam("steam")

	valve("valve_a", "valve_a", "VALVE A\nfeeds BLOCKED PIPE", func(): _toggle("a_closed"), _valves_live)
	valve("valve_b", "valve_b", "VALVE B\nfeeds OVERFLOW", func(): _toggle("b_open"), _valves_live)
	valve("valve_c", "valve_c", "VALVE C\nfeeds PUMP", func(): _toggle("c_open"), _valves_live)
	_gauges = sign_at(Vector3(23.0, 3.5, 14.3), "", Color("ddd9c9"), 36, false)
	sign_at(Vector3(23.0, 2.2, 19.9), "PAINTED ON THE WALL:  A -> blockage   B -> overflow   C -> pump\n'Starve the clog, open the spill, feed the pump.'", Color("ffc52f"), 32, false).rotation.y = PI

	# Pump 3 and its locked inspection panel.
	var pump := prop("panel", 0.45)
	Models.piece(pump, "pump")
	_pump_wheel = M.node(pump, Vector3(0.42, 0.78, -0.42))
	Models.piece(_pump_wheel, "valve_handle", Vector3.ZERO, 0.0, Vector3.ONE * 1.5)
	solid(pump, Vector3(1.6, 1.8, 1.4), Vector3(0, 0.9, 0))
	astar.set_point_solid(marks["panel"][0], true)
	sign_at(pump.position + Vector3(0, 2.3, -1.0), "PUMP 3", Color("ffc52f"), 48)
	var panel_pos := pump.position + pump.basis * Vector3(0, 0, -1.3)
	interact("panel", panel_pos, func(): return "Look inside the panel" if Game.has("panel_open") else "Inspect Pump 3", _inspect_pump,
		{"cond": func(): return not Game.has("shoe_removed")})
	interact("restart", panel_pos, "Restart Pump 3", _restart_pump,
		{"hold": 1.0, "cond": func(): return Game.has("lights_out") and not Game.has("pump_restarted")})

	port("pump", "pump_port", "pump_duct", func(): return not Game.has("panel_open"))
	var lp := pos("latch")
	M.box(self, Vector3(0.3, 0.35, 0.1), M.flat(Color("c7352b"), 0.3, 0.4, 0.6), lp + Vector3(0, 0.3, 0.7))
	interact("latch", lp, "Pull the interior latch", func():
		Sfx.play("clank")
		stage("panel_open")
		UI.say([["Morrow", "Latch pulled. Come on home."], ["", "Press [%s] to recall your hand." % Settings.key_label("hand")]]),
		{"body": false, "hand": true, "radius": 1.3, "cond": func(): return not Game.has("panel_open")})
	_fan = M.node(self, pos("fan", 0.35))
	Models.piece(_fan, "blades").rotation.x = PI / 2.0
	M.ball(_fan, 0.1, M.flat(Color("c7352b"), 0.3, 0.3, 1.0))

	port("grate", "grate_port", "grate_duct", func(): return not Game.has("grate_open"))
	var sp := pos("switch")
	M.box(self, Vector3(0.3, 0.35, 0.1), M.flat(Color("ffc52f"), 0.3, 0.4, 0.8), sp + Vector3(0, 0.3, 0.8))
	interact("switch", sp, "Flip the grate switch", func():
		Sfx.play("clank")
		stage("grate_open")
		player.exit_hand()
		UI.say([["Morrow", "Grate's up. Hello? Small squeaky colleague?"]]),
		{"body": false, "hand": true, "radius": 1.3, "cond": func(): return Game.has("junction_clear") and not Game.has("grate_open")})
	_grate = gate("grate", [Vector2i(17, 2)], "bars")

	_blockage = M.node(self, pos("block"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	M.cyl(_blockage, 0.55, 3.6, M.flat(style["pipes"], 0.3, 0.85), Vector3(0, 1.0, -0.4), Vector3(0, 0, 90))
	var clog := M.node(_blockage)
	for i in 20:
		M.ball(clog, rng.randf_range(0.15, 0.35), M.flat(Color("2c3314"), 0.12, 0.2), Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(0.1, 1.2), rng.randf_range(-0.2, 0.4)))
	_blockage.set_meta("clog", clog)

	_pip_trapped = npc("pip", pos("pip"), PI / 2.0)
	interact("rescue", pos("pip"), "Free the little brass rat", func():
		Game.flags["pip_rescued"] = true
		_pip_trapped.visible = false
		Sfx.play("squeak")
		pip_spot(pos("pip"))
		UI.say([["", "A rat made of plumbing fittings blinks one blue eye."], ["Morrow", "Pip. It says Pip on your... tail."], ["", "Pip squeaks near anything lost. Pip cannot fight, and never needs protecting."], ["Dot", "Lovely. Now go and check that pump."]])
		stage("pip_rescued_stage"), {"cond": func(): return Game.has("grate_open") and not Game.has("pip_rescued")})
	pip_spot(pos("pip"))

	_flood_gate = gate("flood", [Vector2i(18, 7), Vector2i(18, 8), Vector2i(18, 9)], "metal")
	sign_at(Vector3(36.9, 3.6, 17.0), "FLOODWORKS  ->", Color("c7352b"), 40)
	interact("exit", pos("exit"), "Head into the Floodworks", func(): main.next_level("ch2"),
		{"radius": 2.6, "cond": func(): return Game.has("pump_restarted")})

	trigger(pos("panel") + Vector3(0, 0, 4.0), 6.0, _lights_out, "",
		func(): return Game.has("pip_rescued") and not Game.has("lights_out"))
	trigger(pos("pip") + Vector3(-12, 0, 2), 3.0, func():
		if Game.has("junction_clear"):
			UI.say([["Morrow", "Something is squeaking behind that grate. The switch must be down the duct."]]))

	collectible("ring", "ring")
	collectible("duck", "duck")
	collectible("ticket", "ticket")
	tape("tape")
	tape("tape2")
	job("junction_leak", "job", "Repair the leaking junction")
	_drip(pos("job") + Vector3(0, 2.6, -0.7))

func ladder_prop() -> void:
	Models.piece(self, "ladder", pos("entry") + Vector3(-0.98, 0, 0), -PI / 2.0)

func _drip(p: Vector3) -> void:
	var fx := CPUParticles3D.new()
	fx.position = p
	fx.amount = 8
	fx.lifetime = 0.7
	fx.direction = Vector3.DOWN
	fx.spread = 4.0
	fx.initial_velocity_max = 0.5
	var q := SphereMesh.new()
	q.radius = 0.03
	q.height = 0.09
	q.material = M.flat(Color("00d9bd"), 0.1, 0.0, 1.0)
	fx.mesh = q
	fx.emitting = not "junction_leak" in Game.jobs
	add_child(fx)
	find_interact("job_junction_leak").cb = _wrap_job(find_interact("job_junction_leak").cb, fx)

func _wrap_job(original: Callable, fx: CPUParticles3D) -> Callable:
	return func():
		fx.emitting = false
		original.call()

func _valves_live() -> bool:
	return Game.has("shoe_removed") and not Game.has("junction_clear")

func _toggle(flag: String) -> void:
	Game.set_flag(flag, not Game.has(flag))
	if Game.has("a_closed") and Game.has("b_open") and Game.has("c_open"):
		stage("junction_clear")
		Game.make_noise(pos("block"), 20.0)
		UI.say([["Morrow", "Clog's starved, spill's open, pump's fed. The pipe has stopped screaming."], ["", "Something squeaks from behind a grate in the pipe room, north of the junction."]])
	else:
		Sfx.play("gate", -12.0)
		UI.toast(Loc.translate("Water sloshes. The gauges settle: ") + _gauge_text().replace("\n", "  "))
	refresh()

func _gauge_text() -> String:
	return Loc.translate("A: %s -> blockage %s\nB: %s -> overflow %s    C: %s -> pump %s") % [
		Loc.translate("CLOSED" if Game.has("a_closed") else "OPEN"), Loc.translate("starved" if Game.has("a_closed") else "FEEDING"),
		Loc.translate("OPEN" if Game.has("b_open") else "CLOSED"), Loc.translate("draining" if Game.has("b_open") else "dry"),
		Loc.translate("OPEN" if Game.has("c_open") else "CLOSED"), Loc.translate("fed" if Game.has("c_open") else "starved")]

func _inspect_pump() -> void:
	if not Game.has("panel_open"):
		Game.flags["pump_seen"] = true
		if not Game.has("has_hand"):
			Game.flags["has_hand"] = true
			UI.say([["Morrow", "Pump 3 is running backwards. Panel's locked. From the inside."], ["Dot", "There's a narrow maintenance port in the south wall. You could... you know. Send a hand."], ["Morrow", "You make it sound so normal."], ["", "DETACHABLE HAND unlocked. Use the marked port. Crawl past the fan and pull the latch. Morrow's body stays where it is."]])
		else:
			UI.say([["Morrow", "Still locked from inside. Port's in the south wall."]])
		main.checkpoint()
		refresh()
	else:
		Sfx.play("whisper")
		surge(2.0)
		Game.add_echo("The Red Shoe", "A child laughing. Then someone calling, again and again: 'Elly? Elly.'")
		stage("shoe_removed")
		UI.say([["", "A child's red shoe is lodged in the mechanism. Morrow eases it free."], ["", "A child laughs. Someone calls: 'Elly.'"], ["Morrow", "...That wasn't the pipe."], ["Dot", "Pipes carry sound. Bag it and clear Lantern Junction: three valves, painted markings."]])

func _lights_out() -> void:
	Game.flags["heard_voice"] = true
	Game.set_flag("lights_out")
	_dimming = true
	var tw := create_tween()
	_light_tween = tw
	var ordered := lamps.duplicate()
	ordered.sort_custom(func(a, b): return a.position.x < b.position.x)
	for n in ordered:
		tw.tween_callback(func():
			set_lamp(n, false)
			Sfx.play("clank", -14.0, 0.5))
		tw.tween_interval(0.18)
	_silhouette = npc("listener", pos("panel") + Vector3(-5, -3.2, 3.0), PI)
	tw.tween_property(_silhouette, "position:y", -0.9, 2.5)
	tw.tween_callback(func(): Sfx.play("whisper", 4.0))
	UI.say([["", "One by one, the lights go out."], ["Undertone", "You left me here."], ["Morrow", "Dot. Who else is on shift?"], ["Dot", "Nobody. There is no one else underground. Restart the pump and get the lights back."]])
	refresh()
	main.checkpoint()

func _restart_pump() -> void:
	Sfx.play("gate", 4.0)
	Game.set_flag("pump_restarted")
	_dimming = false
	if _light_tween:
		_light_tween.kill()
	if _silhouette:
		_silhouette.queue_free()
		_silhouette = null
	for n in lamps:
		set_lamp(n, true)
	surge(3.0)
	Game.make_noise(pos("panel"), 25.0)
	stage("pump_restarted")
	UI.director.play(self, Scenes.pump_restart(self))

func refresh() -> void:
	_grate.set_open(Game.has("grate_open"))
	_flood_gate.set_open(Game.has("pump_restarted"))
	_blockage.get_meta("clog").visible = not Game.has("junction_clear")
	_pip_trapped.visible = not Game.has("pip_rescued")
	_gauges.text = _gauge_text()
	if Game.has("lights_out") and not Game.has("pump_restarted") and not _dimming:
		for n in lamps:
			set_lamp(n, false)
	if not Game.has("pump_seen") and not Game.has("panel_open"):
		objective("Inspect Pump 3, south-east of the junction.", "panel")
	elif not Game.has("panel_open"):
		objective("Send your hand through the port beside Pump 3 and pull the latch.", "pump_port")
	elif not Game.has("shoe_removed"):
		objective("Look inside the pump panel.", "panel")
	elif not Game.has("junction_clear"):
		objective("Clear Lantern Junction: close A, open B, open C.", "valve_b")
	elif not Game.has("grate_open"):
		objective("Open the grate in the pipe room with your hand.", "grate_port")
	elif not Game.has("pip_rescued"):
		objective("See what was trapped behind the grate.", "pip")
	elif not Game.has("lights_out"):
		objective("Return to Pump 3.", "panel")
	elif not Game.has("pump_restarted"):
		objective("Restart Pump 3.", "panel")
	else:
		objective("NEW PRIORITY: CONTAIN FLOODING. Go through the broken gate.", "exit")

func _physics_process(delta: float) -> void:
	super(delta)
	_fan_t += delta
	var fp := pos("fan", 0.35)
	_fan.position = fp + Vector3(0, 0, sin(_fan_t * 1.3) * 0.75)
	_fan.rotation.y += delta * 5.0
	_pump_wheel.rotation.z += delta * (4.0 if Game.has("pump_restarted") else -1.6)
	if player and player.mode == "hand" and is_instance_valid(player.hand):
		var h: Vector3 = player.hand.global_position
		if absf(h.x - _fan.position.x) < 0.4 and absf(h.z - _fan.position.z) < 0.4:
			player.hand.catch_hand()

func intro() -> void:
	UI.say([["Dot", "Service Tunnels. Pump 3 is past the junction, south-east. Station's by the ladder if you need it."], ["Morrow", "Right. That pipe is screaming. I'll mark it urgent."]])
