extends "res://scripts/world/Level.gd"
## Water Has a Way: pressure hose, three turbines, first Ragpicker, the lift.

var _lift_gate: Node3D
var _wheels: Array = []
var _lights: Array = []
var _channel_sign: Label3D
var _channel_needle: Node3D
var _coats: Node3D

func build() -> void:
	style["ambient"] = Color(0.24, 0.4, 0.4)
	style["fog"] = Color(0.02, 0.1, 0.09)
	start_yaw = -PI / 2.0
	electric_flag = "breaker_off"
	init_grid(31, 17)
	room(1, 5, 10, 6)              # control gallery
	room(3, 1, 4, 3)               # lift shaft
	room(3, 4, 2, 1)
	room(11, 6, 1, 2)              # observation window
	room(11, 9, 1, 2)
	room(12, 5, 6, 9)              # spillway walk
	room(14, 9, 2, 3, "~")
	room(13, 1, 4, 3)              # storage
	room(14, 4, 2, 1)
	room(18, 5, 2, 8)              # turbine hall
	room(20, 1, 10, 12)
	room(20, 5, 10, 2, "~")
	room(20, 12, 5, 1)
	room(25, 12, 5, 1, "#")
	room(18, 13, 12, 3)
	room(23, 13, 2, 3, "e")        # electrified puddle
	room(3, 12, 9, 1, "<")         # current channel
	room(1, 12, 2, 2)              # platform
	mark("start", 2, 7)
	mark("station", 3, 10)
	mark("lift", 4, 2)
	mark("console", 8, 5)
	mark("selector", 5, 10)
	mark("ledger", 9, 10)
	mark("hosecab", 7, 10)
	mark("cabinet", 15, 1)
	mark("outlet", 22, 1)
	mark("t1", 25, 1)
	mark("t2", 29, 7)
	mark("t3", 29, 14)
	mark("breaker", 20, 15)
	mark("job", 20, 1)
	mark("recipe", 13, 1)
	mark("whistle", 1, 13)
	mark("glove", 29, 1)
	mark("tape", 16, 3)
	mark("tape2", 18, 15)
	mark("ladder", 1, 12)
	mark("ladder_top", 2, 9)
	mark("can", 9, 6)
	mark("coats", 16, 6)
	bake()
	auto_lamps(7.5)
	station("station")
	_lift_gate = gate("lift", [Vector2i(3, 4), Vector2i(4, 4)], "bars")
	gate("window", [Vector2i(11, 6), Vector2i(11, 7)], "glass")
	sign_at(Vector3(8.0, 3.7, 8.2), "FLOOD-CONTROL LIFT", Color("ffc52f"), 48, false)
	var lp := pos("lift")
	M.box(self, Vector3(3.6, 0.15, 3.6), M.flat(Color("5b5348"), 0.3, 0.85), lp + Vector3(1.0, 0.08, 0))
	for x in [-1.0, 3.0]:
		M.cyl(self, 0.08, 4.4, M.flat(Color("b88a3a"), 0.3, 0.9), lp + Vector3(x, 2.2, -1.6))
	lamp(lp + Vector3(1.0, 3.2, 0), 1.4, Color("ffc52f"))

	# Hose cabinet.
	var hc := prop("hosecab", 0.65)
	Models.piece(hc, "hose_reel", Vector3(0, -0.1, 0.3))
	interact("hosecab", hc.position + hc.basis * Vector3(0, 0, -0.5), "Take the pressure hose", func():
		Game.give_tool("hose")
		Sfx.play("pickup")
		stage("got_hose", false)
		UI.say([["", "PRESSURE HOSE unlocked. Connect at a blue service outlet, then aim and use. 12 metre reach."]]),
		{"cond": func(): return not Game.has_tool("hose")})

	hose_outlet("outlet")
	# Turbines.
	var labels := ["TURBINE 1", "TURBINE 2", "TURBINE 3"]
	_wheels = []
	_lights = []
	for i in 3:
		var t := prop("t%d" % (i + 1), 0.55)
		var w := M.node(t, Vector3(0, 1.6, 0))
		var brass := M.flat(Color("8a6a30"), 0.3, 0.85)
		Models.piece(t, "turbine", Vector3(0, 0, 0.05))
		Models.piece(w, "rotor", Vector3(0, -0.05, -0.12))
		solid(t, Vector3(2.2, 2.6, 0.5), Vector3(0, 1.3, 0))
		_wheels.append(w)
		var led := M.ball(t, 0.14, M.flat(Color("c7352b"), 0.3, 0.0, 3.0), Vector3(0, 3.1, -0.2))
		_lights.append(led)
		sign_at(t.position + Vector3(0, 3.5, 0), labels[i], Color("ffc52f"), 40)
	sludge("t1_clear", pos("t1") + Vector3(0, 0.2, 0.3), Vector3(2.0, 2.0, 0.7), func():
		UI.say([["Morrow", "Turbine 1 is clear. Now it needs water: channel selector, control gallery."]]))

	var c := prop("cabinet", 0.65)
	Models.piece(c, "cabinet", Vector3.ZERO, 0.0, Vector3(1.3, 0.95, 1.0))
	solid(c, Vector3(1.2, 1.8, 0.45), Vector3(0, 0.9, 0))
	sign_at(c.position + Vector3(0, 2.2, 0), "STORES", Color("ddd9c9"), 30)
	interact("cabinet", c.position + c.basis * Vector3(0, 0, -0.55), "Take the drive coupling", func():
		Sfx.play("pickup")
		stage("has_coupling", false)
		UI.toast("Drive coupling collected."), {"cond": func(): return not Game.has("has_coupling")})

	var t2 := prop("t2", 0.55)
	interact("t2", t2.position + t2.basis * Vector3(0, 0, -0.8), func(): return "Install the coupling" if Game.has("has_coupling") else "Inspect the broken wheel connection", func():
		if not Game.has("has_coupling"):
			UI.say([["Morrow", "Coupling's sheared. There'll be a spare in stores, north of the spillway."]])
		else:
			Sfx.play("clank")
			stage("t2_fixed")
			_check_prime(), {"cond": func(): return not Game.has("t2_fixed")})

	var br := prop("breaker", 0.85)
	Models.piece(br, "junction", Vector3(0, 1.3, 0.1), 0.0, Vector3.ONE * 1.6)
	sign_at(br.position + Vector3(0, 2.2, 0), "BREAKER - TURBINE 3", Color("c7352b"), 34)
	lever("breaker", br.position + br.basis * Vector3(0, 0, -0.4), "Shut off power", func():
		stage("breaker_off")
		UI.toast("The sparks die. The puddle is just a puddle."), {"cond": func(): return not Game.has("breaker_off")})
	var t3 := prop("t3", 0.55)
	interact("t3", t3.position + t3.basis * Vector3(0, 0, -0.8), "Reset Turbine 3", func():
		Sfx.play("clank")
		stage("t3_reset")
		_check_prime(), {"hold": 1.0, "cond": func(): return not Game.has("t3_reset")})

	var sel := prop("selector", 0.75)
	M.cyl(sel, 0.45, 0.2, M.flat(Color("23211c"), 0.3, 0.8), Vector3(0, 1.3, 0), Vector3(90, 0, 0))
	M.cyl(sel, 0.08, 1.2, M.flat(Color("5b5348"), 0.3, 0.85), Vector3(0, 0.6, 0))
	_channel_needle = M.node(sel, Vector3(0, 1.3, -0.13))
	M.box(_channel_needle, Vector3(0.07, 0.42, 0.04), M.flat(Color("ffc52f"), 0.3, 0.5, 1.0), Vector3(0, 0.17, 0))
	_channel_sign = sign_at(sel.position + Vector3(0, 2.2, 0), "", Color("ffc52f"), 36)
	interact("selector", sel.position + sel.basis * Vector3(0, 0, -0.5), "Rotate the channel selector", func():
		Game.flags["channel"] = int(Game.flags.get("channel", 0)) % 3 + 1
		Sfx.play("valve")
		_check_prime()
		refresh()
		UI.toast(Loc.translate("Water now flows to channel %d.") % int(Game.flags["channel"])))

	var con := prop("console", 0.65)
	Models.piece(con, "console", Vector3.ZERO, 0.0, Vector3(1.35, 1.0, 1.0))
	for i in 3:
		M.ball(con, 0.08, M.flat(Color("ffc52f"), 0.3, 0.0, 1.5), Vector3(-0.5 + i * 0.5, 1.18, -0.2))
	solid(con, Vector3(1.8, 1.1, 0.6), Vector3(0, 0.55, 0))
	interact("console", con.position + con.basis * Vector3(0, 0, -0.65), "Activate all three turbines", func():
		if Game.has("p1") and Game.has("p2") and Game.has("p3"):
			Sfx.play("gate", 4.0)
			Game.make_noise(con.position, 30.0)
			stage("lift_powered")
			UI.say([["Dot", "All three turbines. The lift has power. Get in before it changes its mind."]])
		else:
			UI.say([["Morrow", "Primed turbines: %d of 3." % (int(Game.has("p1")) + int(Game.has("p2")) + int(Game.has("p3")))]]),
		{"cond": func(): return not Game.has("lift_powered")})

	interact("ride", pos("lift") + Vector3(1.0, 0, 0), "Ride the lift", func():
		Game.flags["heard_voice"] = true
		UI.cine.play([
			{"art": "water", "text": "The lift rises through a shaft full of hanging pipes."},
			{"art": "water", "text": "Faces surface in the water below, and sink, and surface."},
			{"art": "water", "speaker": "Undertone", "text": "Morrow."},
		], func(): main.next_level("ch3")), {"radius": 2.8, "cond": func(): return Game.has("lift_powered")})

	var ld := prop("ledger", 0.75)
	Models.piece(ld, "desk", Vector3(0, 0.02, 0), 0.0, Vector3(0.6, 1.0, 0.75))
	M.box(ld, Vector3(0.45, 0.08, 0.35), M.flat(Color("7a2f22"), 0.5, 0.0, 0.3), Vector3(0, 1.04, 0))
	interact("ledger", ld.position + ld.basis * Vector3(0, 0, -0.5), "Read the maintenance ledger", func():
		Game.add_echo("Maintenance Ledger", "Second set of pipes, labelled RECOLLECTION RETURN. Not to appear on public sewer maps. - by order, A.V.")
		UI.say([["", "A second set of pipes, labelled RECOLLECTION RETURN. The official sewer map does not show them."], ["Morrow", "Dot, what's a recollection return?"], ["Dot", "...An old name. Get that lift running."]]))

	# Workers' coats that stand up.
	_coats = M.node(self, pos("coats"))
	for i in 7:
		M.box(_coats, Vector3(0.7, 0.14, 0.5), M.flat([Color("3d3a2e"), Color("4b2f2a"), Color("26353a")][i % 3], 0.5), Vector3(sin(i) * 0.3, 0.1 + i * 0.07, cos(i * 2.0) * 0.3), Vector3(0, i * 47, 6))
	trigger(Vector3(19.0, 0, 14.0), 3.2, _wake_ragpicker, "rag_demo", func(): return Game.has_tool("hose"))
	if Game.has("rag_demo"):
		_spawn_rag()
	can_pickup("can")
	# The first Ragpicker can be fought, fled, hidden from or scalded.
	var jet := Vector3(41.0, 0, 18.0)
	var lever_cell := wall_cell(jet, 3.0)
	purge("turbine_hall", jet, to_world(lever_cell) + wall_dir(lever_cell) * 0.7)
	hide_locker("hide_hall", Vector3(31.0, 0, 13.0))
	ladder("ladder", "ladder", "ladder_top", "Climb back up to the gallery")
	sign_at(Vector3(22.0, 2.4, 25.1), "DEEP CURRENT - FOLLOW THE ARROWS", Color("ffc52f"), 30)
	collectible("recipe", "recipe")
	collectible("whistle", "whistle")
	collectible("glove", "glove")
	tape("tape")
	tape("tape2")
	job("turbine_intake", "job", "Clear the turbine intake (needs hose)", Callable())
	find_interact("job_turbine_intake").cond = func(): return false
	sludge("intake_clear", pos("job") + Vector3(0, 0.1, -0.3), Vector3(1.4, 1.0, 0.6), func():
		Game.complete_job("turbine_intake")
		UI.toast("Maintenance job complete: " + Game.JOBS["turbine_intake"][1] + " (+1 brass fitting)."))

func _spawn_rag() -> void:
	_coats.visible = false
	spawn("ragpicker", [pos("coats"), Vector3(29.0, 0, 17.0), Vector3(41.0, 0, 18.0), Vector3(53.0, 0, 18.0), Vector3(41.0, 0, 20.0), Vector3(29.0, 0, 21.0)])

## The rule as it actually works on this difficulty.
func _rag_advice() -> String:
	if Game.difficulty == 0:
		return "One wrench hit staggers. A second disperses. Guard as it swings, or step clear. Or I could simply be elsewhere."
	return "Coats up, it swallows a blow. Coats down, it folds: before it knows me, or after it misses. Or I could simply be elsewhere."

func _wake_ragpicker() -> void:
	_spawn_rag()
	var p := Vector3(27.0, 0, 13.0)
	var can := M.cyl(self, 0.1, 0.24, M.flat(Color("9aa0a5"), 0.25, 0.9), p + Vector3(0, 2.6, 0))
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(can, "position:y", 0.12, 0.5).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_callback(func():
		Sfx.play("clank", 2.0)
		UI.caption("a metal can falls")
		Game.make_noise(p, 16.0))
	UI.say([["", "Through the observation window, a heap of workers' coats stands up."], ["Dot", "I have a note here: 'Ragpickers. They see light and hear noise. Watch the head.'"], ["Morrow", _rag_advice()], ["Dot", "There's a locker back there, and a purge lever on the steam main. Creatures come to noise. Steam doesn't care what they're made of."]])

func _check_prime() -> void:
	var ch := int(Game.flags.get("channel", 0))
	var ready := {1: "t1_clear", 2: "t2_fixed", 3: "t3_reset"}
	if ch in ready and Game.has(ready[ch]) and not Game.has("p%d" % ch):
		stage("p%d" % ch)
		UI.toast(Loc.translate("Turbine %d is primed. It will stay primed.") % ch)

func refresh() -> void:
	_lift_gate.set_open(Game.has("lift_powered"))
	var ch := int(Game.flags.get("channel", 0))
	_channel_sign.text = Loc.translate("CHANNEL SELECTOR: %s") % (Loc.translate("closed") if ch == 0 else Loc.translate("-> TURBINE %d") % ch)
	_channel_needle.rotation.z = -(ch - 1) * 1.1 if ch > 0 else PI
	for i in 3:
		var primed := Game.has("p%d" % (i + 1))
		_lights[i].material_override = M.flat(Color("7dffb0") if primed else Color("c7352b"), 0.3, 0.0, 3.0)
	_check_prime()
	var goal := ""
	var target = null
	if not Game.has_tool("hose"):
		goal = "Take the pressure hose from the red cabinet in the gallery."
		target = "hosecab"
	elif not Game.has("t1_clear"):
		goal = "Restore the lift. Connect the hose in the Turbine Hall and clear Turbine 1."
		target = "outlet"
	elif not Game.has("p1"):
		goal = "Set the channel selector to Turbine 1."
		target = "selector"
	elif not Game.has("has_coupling") and not Game.has("t2_fixed"):
		goal = "Turbine 2 needs a coupling. Check stores, north of the spillway.%s" % (" Preset the selector to 2 first." if ch != 2 else "")
		target = "cabinet"
	elif not Game.has("t2_fixed"):
		goal = "Install the coupling on Turbine 2."
		target = "t2"
	elif not Game.has("p2"):
		goal = "Set the channel selector to Turbine 2."
		target = "selector"
	elif not Game.has("breaker_off"):
		goal = "Shut off power at the Turbine 3 breaker.%s" % (" Preset the selector to 3 first, and Turbine 3 primes on reset." if ch != 3 else "")
		target = "breaker"
	elif not Game.has("t3_reset"):
		goal = "Cross the puddle and reset Turbine 3."
		target = "t3"
	elif not Game.has("p3"):
		goal = "Set the channel selector to Turbine 3."
		target = "selector"
	elif not Game.has("lift_powered"):
		goal = "Activate all three turbines at the control gallery console."
		target = "console"
	else:
		goal = "Ride the flood-control lift."
		target = "lift"
	objective(goal, target)

func _physics_process(delta: float) -> void:
	super(delta)
	for i in _wheels.size():
		if Game.has("p%d" % (i + 1)):
			_wheels[i].rotation.z += delta * (3.0 if Game.has("lift_powered") else 0.8)

func intro() -> void:
	UI.say([["Dot", "Floodworks. You can see the lift from there. It's dead until three turbines say otherwise."], ["Morrow", "Three turbines, one channel. Classic."]])
