extends "res://scripts/world/Level.gd"
## The City We Forgot: resonance tuner, signal box, the Listener, the photograph.

var _doors := {}
var _window: Node3D
var _demo_door: Node3D
var _exit_gate: Node3D
var _fan_time := 0.0
var _fan_pulse := 0.0
var _fan_blades: Node3D
var _demo_time := -1.0
var _listener: Node3D

func build() -> void:
	style["ambient"] = Color(0.34, 0.32, 0.3)
	style["pipes"] = Color("b88a3a")
	style["tile"] = 0.42
	style["rough"] = 0.34
	style["wall_a"] = Color("7d5718")
	start_yaw = -PI / 2.0
	init_grid(34, 27)
	room(1, 1, 7, 4)               # old street
	room(9, 1, 7, 4)               # inspection office
	room(8, 3, 1, 2)
	room(4, 5, 2, 1)
	room(1, 6, 21, 3)              # signal hall
	room(2, 9, 2, 1)
	room(12, 9, 2, 1)
	room(17, 9, 2, 1)
	room(1, 10, 9, 3)              # loop A
	room(7, 9, 2, 1)
	room(16, 10, 8, 3)             # loop C
	room(20, 9, 2, 1)
	room(11, 10, 4, 3)             # corridor B
	room(12, 13, 3, 1)
	room(8, 14, 12, 2)             # viewing room
	room(8, 16, 11, 1)             # glass + door row
	room(6, 17, 23, 7)             # listener room
	room(14, 20, 9, 2, "#")
	room(29, 21, 4, 3)             # photo room
	room(30, 24, 2, 2)             # tram tunnel
	room(1, 2, 3, 2, "~")
	room(9, 17, 4, 7, "~")
	mark("start", 2, 2)
	mark("station", 6, 1)
	mark("tuner", 12, 1)
	mark("sp_a", 4, 8)
	mark("sp_b", 11, 8)
	mark("sp_c", 16, 8)
	mark("job", 20, 6)
	mark("phone", 10, 18)
	mark("fan", 7, 23)
	mark("target", 27, 18)
	mark("vent", 18, 17)
	mark("photo", 32, 22)
	mark("exit", 31, 25)
	mark("sign", 15, 1)
	mark("locket", 1, 12)
	mark("skate", 23, 12)
	mark("tape", 22, 10)
	mark("tape2", 6, 23)
	mark("can", 9, 15)
	mark("can2", 2, 11)
	bake()
	auto_lamps(8.0)
	# Optional: something in the dead loops guards the keepsakes.
	lurk_nest([Vector3(9.0, 0, 23.0), Vector3(43.0, 0, 23.0), Vector3(3.0, 0, 21.0)])
	station("station")
	sign_at(Vector3(6.0, 3.3, 2.1), "LANTERN ST. HABERDASHERY", Color("e8d9a8"), 34, false)
	sign_at(Vector3(10.0, 2.6, 9.9), "OPEN ALWAYS", Color("3fe0c8"), 34, false).rotation.y = PI
	for i in 4:
		M.box(self, Vector3(1.3, 1.5, 0.05), M.flat(Color(0.35, 0.5, 0.45, 0.35), 0.02, 0.5, 0.2), Vector3(4.0 + i * 3.0, 1.7, 2.03))

	var desk := prop("tuner", 0.55)
	Models.piece(desk, "desk")
	M.box(desk, Vector3(0.3, 0.2, 0.3), M.flat(Color("b88a3a"), 0.3, 0.7, 0.2), Vector3(0, 1.05, 0))
	solid(desk, Vector3(1.5, 1.0, 0.8), Vector3(0, 0.5, 0))
	sign_at(desk.position + Vector3(0, 2.2, 0), "DIAGRAM - MUNICIPAL SIGNAL\nLOW: steady\nMIDDLE: pulsing\nHIGH: silent", Color("eee4c8"), 30)
	interact("tuner", desk.position + desk.basis * Vector3(0, 0, -0.75), "Take the resonance tuner", func():
		Game.give_tool("tuner")
		Sfx.play("pickup")
		stage("got_tuner", false)
		Game.add_echo("Training Message", "'Echoes interfere with radio signals. A true municipal transmitter reads: low steady, middle pulsing, high silent. Trust the pattern, not the voice.'")
		UI.say([["", "Recording: 'Echoes interfere with radio signals. A true municipal transmitter reads low steady, middle pulsing, high silent. Trust the pattern, not the voice.'"], ["", "RESONANCE TUNER unlocked. Select it with [%s] and stand near a speaker." % Settings.key_label("tool_3")]]),
		{"cond": func(): return not Game.has_tool("tuner")})

	var spec := {
		"a": [["steady", "steady", "silent"], "'Morrow, love, it's Dot. Door A. Quickly now.'"],
		"b": [["steady", "pulsing", "silent"], "'It's Dot. Door B. And take your time, the floor's slick.'"],
		"c": [["silent", "silent", "silent"], "'This is Dot. This is Dot. Door C. This is Dot.'"],
	}
	var door_cells := {"a": [Vector2i(2, 9), Vector2i(3, 9)], "b": [Vector2i(12, 9), Vector2i(13, 9)], "c": [Vector2i(17, 9), Vector2i(18, 9)]}
	for key in ["a", "b", "c"]:
		var up: String = key.to_upper()
		var sp := prop("sp_" + key, 0.85)
		M.cyl(sp, 0.3, 0.16, M.flat(Color("2d3033"), 0.3, 0.9), Vector3(0, 1.7, 0), Vector3(90, 0, 0))
		M.ring(sp, 0.12, 0.2, M.flat(Color("b88a3a"), 0.3, 0.85), Vector3(0, 1.7, -0.1), Vector3(90, 0, 0))
		sign_at(sp.position + Vector3(0, 2.4, 0), "SPEAKER " + up, Color("ffc52f"), 36)
		var dp := to_world(door_cells[key][0]) + Vector3(1.0, 0, 0)
		sign_at(dp + Vector3(0, 3.9, -1.1), "DOOR " + up, Color("ffc52f"), 56, false).rotation.y = PI
		add_signal(sp.position, spec[key][0], Loc.translate("Speaker %s is transmitting.") % up, 3.4)
		var line: String = spec[key][1]
		interact("listen_" + key, sp.position + sp.basis * Vector3(0, 0, -0.45), "Listen to speaker " + up, func():
			UI.say([["Dot?", line], ["", "Tuner check: stand here with the tuner selected."]]))
		_doors[key] = gate("door_" + key, door_cells[key], "door")
		interact("open_" + key, dp + Vector3(0, 0, -1.3), "Open door " + up, func():
			if not Game.has_tool("tuner"):
				UI.say([["Morrow", "Three Dots. I want a second opinion. The inspection office had equipment."]])
				return
			stage("door_" + key, false)
			if key == "b":
				UI.say([["Dot", "That's the one. The others weren't me. Sorry. It's learned how I say 'love'."]])
			else:
				UI.say([["Morrow", "That wasn't Dot. Dot has never told me to hurry without adding a complaint."]]),
			{"cond": func(): return not Game.has("door_" + key)})

	collectible("sign", "sign")
	collectible("locket", "locket")
	collectible("skate", "skate")
	tape("tape")
	tape("tape2")
	can_pickup("can")
	can_pickup("can2")
	job("tram_signal", "job", "Restore the old tram signal")
	var sig := prop("job", 0.8)
	for i in 2:
		M.ball(sig, 0.13, M.flat(Color("3bff7a") if "tram_signal" in Game.jobs else Color("552222"), 0.2, 0.0, 2.0), Vector3(0.55, 2.2 - i * 0.35, -0.05))
	# Knucklers waiting behind wrong door A.
	for k in [Vector3(7.0, 0, 23.0), Vector3(15.0, 0, 23.0)]:
		spawn("knuckler", [k, k + Vector3(2.0, 0, 1.0), k + Vector3(-2.0, 0, 1.5)])

	# Viewing glass and the Listener's stage.
	var glass: Array = []
	for x in range(8, 17):
		glass.append(Vector2i(x, 16))
	_window = gate("glass", glass, "glass")
	_demo_door = gate("demo_door", [Vector2i(17, 16), Vector2i(18, 16)], "door")
	var ph := pos("phone")
	M.box(self, Vector3(0.8, 0.9, 0.5), M.flat(Color("5a3a1c"), 0.5), ph + Vector3(0, 0.45, 0))
	Models.piece(self, "phone", ph + Vector3(0, -0.12, 0.08))
	trigger(Vector3(29.0, 0, 30.0), 4.0, _demo, "", func(): return not Game.has("demo_done") and _demo_time < 0)

	var fn := prop("fan", 0.75)
	Models.piece(fn, "fan", Vector3(0, 1.5, 0.15), 0.0, Vector3.ONE * 1.1)
	_fan_blades = M.node(fn, Vector3(0, 1.5, 0))
	Models.piece(_fan_blades, "blades", Vector3(0, 0, -0.02))
	sign_at(fn.position + Vector3(0, 2.6, 0), "VENT FAN (NOISY)", Color("c7352b"), 30)
	lever("fan", fn.position + fn.basis * Vector3(1.0, 0, -0.4), "Start the noisy ventilation fan", func():
		_fan_time = 20.0
		_fan_pulse = 0.0
		UI.toast("The fan shrieks. Something turns to look."), {"cond": func(): return _fan_time <= 0})
	var t := pos("target")
	M.ring(self, 0.5, 0.65, M.flat(Color("ffc52f"), 0.4, 0.0, 1.0), t + Vector3(0, 0.03, 0))
	sign_at(t + Vector3(0, 1.0, 0), "throw a can here", Color("ffc52f"), 24)
	if Game.has("demo_done"):
		_spawn_listener()

	var photo := prop("photo", 0.9)
	M.box(photo, Vector3(1.0, 0.75, 0.05), M.flat(Color("5a3a1c"), 0.4), Vector3(0, 1.6, 0))
	M.box(photo, Vector3(0.85, 0.6, 0.02), M.flat(Color("cbb88a"), 0.6, 0.0, 0.35), Vector3(0, 1.6, -0.03))
	for x in [-0.18, 0.18]:
		M.ball(photo, 0.09, M.flat(Color("6b543a"), 0.8), Vector3(x, 1.7, -0.04), Vector3(1, 1, 0.2))
		M.box(photo, Vector3(0.22, 0.25, 0.01), M.flat(Color("6b543a"), 0.8), Vector3(x, 1.47, -0.045))
	lamp(photo.position + photo.basis * Vector3(0, 2.8, -1.2), 1.0, Color("ffe2a8"))
	interact("photo", photo.position + photo.basis * Vector3(0, 0, -0.55), "Look at the photograph", _read_photo)
	_exit_gate = gate("tram", [Vector2i(30, 24), Vector2i(31, 24)], "bars")
	sign_at(Vector3(62.0, 3.4, 47.8), "TRAM TUNNEL - QUIET PLANT", Color("c7352b"), 34, false).rotation.y = PI
	interact("exit", pos("exit"), "Follow the tram tunnel to the Quiet Plant", func(): main.next_level("ch4"),
		{"radius": 2.6, "cond": func(): return Game.has("photo_seen")})

func _spawn_listener() -> void:
	_listener = spawn("listener", [Vector3(21.0, 0, 37.0), Vector3(49.0, 0, 37.0), Vector3(53.0, 0, 45.0), Vector3(25.0, 0, 47.0), Vector3(17.0, 0, 39.0)], Vector3(35.0, 0, 31.0))

func _demo() -> void:
	Game.flags["heard_voice"] = true
	_demo_time = 11.0
	_spawn_listener()
	_listener.position = Vector3(49.0, 0, 37.0)
	UI.say([["", "Beyond the glass, a telephone rings."], ["Dot", "Don't move. Watch. It's blind. It goes where the noise is."]])

func _read_photo() -> void:
	if Game.has("photo_seen"):
		UI.say([["", "MORROW BELL - SENIOR MAINTENANCE ENGINEER."]])
		return
	Game.add_echo("The Photograph", "A living man with a chipped front tooth stands beside a younger Dot outside the Quiet Plant. 'MORROW BELL - SENIOR MAINTENANCE ENGINEER.'")
	stage("photo_seen")
	UI.say([["", "A man and a woman outside the Quiet Plant. He has a chipped front tooth."], ["", "MORROW BELL - SENIOR MAINTENANCE ENGINEER."], ["Morrow", "...Dot. That's my tooth."], ["", "The radio hisses for a long time."], ["Dot", "I knew you. Before you died. Come to the Plant and I'll... I'll try to say it properly."]])

func refresh() -> void:
	for key in _doors:
		_doors[key].set_open(Game.has("door_" + key))
	_demo_door.set_open(Game.has("demo_done"))
	_exit_gate.set_open(Game.has("photo_seen"))
	if not Game.has_tool("tuner"):
		objective("Reach the Quiet Plant. Search the inspection office for equipment.", "tuner")
	elif not Game.has("door_b"):
		objective("Signal box: find the door whose speaker reads true.", "sp_b")
	elif not Game.has("demo_done"):
		objective("Continue south through door B.", Vector3(29.0, 0, 30.0))
	elif not Game.has("photo_seen"):
		objective("Cross past the Listener. Walk the edge, start the fan, or throw a can.", "photo")
	else:
		objective("Take the tram tunnel to the Quiet Plant.", "exit")

func _physics_process(delta: float) -> void:
	super(delta)
	if _demo_time > 0:
		_demo_time -= delta
		if fmod(_demo_time, 3.0) < delta:
			Sfx.play_at(self, pos("phone", 1.0), "phone", 2.0, 40.0)
			UI.caption("telephone ringing beyond the glass")
			Game.make_noise(pos("phone"), 17.0)
		if _demo_time <= 0:
			stage("demo_done", false)
			UI.say([["Dot", "Walking is safe unless you brush past it. Running isn't. There's a fan on the west wall, and cans carry nicely. Door's open."]])
	if _fan_time > 0:
		_fan_time -= delta
		_fan_pulse -= delta
		_fan_blades.rotation.z += delta * 14.0
		if _fan_pulse <= 0:
			_fan_pulse = 2.5
			Sfx.play_at(self, pos("fan", 1.5), "gate", 0.0, 40.0)
			UI.caption("ventilation fan shrieking")
			Game.make_noise(pos("fan"), 45.0)

func intro() -> void:
	UI.say([["", "Abandoned streets under the streets. Shop signs behind glass."], ["Dot", "Old City Drains. There's a tram tunnel to the Quiet Plant, past the signal box."], ["Morrow", "Somebody bricked up a whole high street and didn't mention it."]])
