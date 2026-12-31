extends "res://scripts/world/Level.gd"
const Scenes := preload("res://scripts/levels/Scenes.gd")
## The Quiet Plant: orientation, Dot's confession, sealant gun, the pipe order, Vale.

var _chamber_door: Node3D
var _glass: Node3D
var _vale: Node3D
var _dead_end: Node3D
var _purge := false
var _key: Node3D
var _held_key: Node3D

func build() -> void:
	style["wall_a"] = Color("c9cdc6")
	style["wall_b"] = Color("aeb4b0")
	style["floor_a"] = Color("9da39f")
	style["floor_b"] = Color("3a3f42")
	style["ceil_a"] = Color("70756f")
	style["ceil_b"] = Color("55595a")
	style["pipes"] = Color("202326")
	style["lamp"] = Color("e8f4ff")
	style["lamp_energy"] = 1.2
	style["ambient"] = Color(0.3, 0.33, 0.36)
	style["ambient_energy"] = 0.45
	style["fog"] = Color(0.07, 0.08, 0.09)
	start_yaw = -PI / 2.0
	electric_flag = "red_off"
	init_grid(32, 23)
	room(1, 1, 6, 4)               # arrivals
	room(8, 1, 10, 4)              # orientation
	room(7, 2, 1, 2)
	room(11, 5, 2, 1)
	room(1, 6, 30, 6)              # plant floor
	room(5, 7, 4, 3, "#")
	room(16, 7, 4, 3, "#")
	room(24, 7, 2, 3, "#")
	room(2, 10, 12, 1, "~")
	room(20, 9, 4, 3, "~")
	room(25, 12, 2, 1)
	room(14, 13, 17, 4)            # chamber room
	room(29, 14, 2, 2, "e")
	room(21, 17, 2, 1)
	room(14, 18, 16, 2)            # control room
	room(14, 20, 16, 1)            # glass
	room(14, 21, 16, 1)            # behind the glass
	room(22, 4, 1, 2, "c")         # key duct
	room(23, 4, 2, 1, "c")
	mark("start", 2, 2)
	mark("station", 4, 1)
	mark("orient", 14, 1)
	mark("job", 14, 6)
	mark("locker", 28, 11)
	mark("key_port", 22, 6)
	mark("key_duct", 22, 5)
	mark("key", 24, 4)
	mark("seal_water", 3, 11)
	mark("white", 17, 13)
	mark("red", 22, 13)
	mark("blue", 27, 13)
	mark("chamber", 19, 16)
	mark("vale", 21, 21)
	mark("console", 26, 18)
	mark("exit", 15, 19)
	mark("form", 1, 1)
	mark("photo", 1, 11)
	mark("mug", 30, 13)
	mark("tape", 30, 6)
	mark("tape2", 14, 16)
	mark("steam1", 25, 12)
	mark("steam2", 26, 12)
	mark("can", 12, 6)
	bake()
	auto_lamps(8.5)
	for x in [4.0, 30.0, 56.0]:
		lamp(Vector3(x, 3.0, 17.0), 0.9, Color("ff3a2a"))
	for p in [Vector3(20.0, 0, 16.0), Vector3(44.0, 0, 16.0), Vector3(58.0, 0, 22.0)]:
		Models.piece(self, "jar", p, 0.0, Vector3.ONE * 5.2)
		_collider(world_body, p + Vector3(0, 1.3, 0), Vector3(1.0, 2.6, 1.0))
	station("station")

	var term := prop("orient", 0.7)
	Models.piece(term, "terminal")
	solid(term, Vector3(1.0, 1.4, 0.4), Vector3(0, 0.7, 0))
	interact("orient", term.position + term.basis * Vector3(0, 0, -0.55), "Play the recorded orientation", _orientation)

	var lk := prop("locker", 0.65)
	Models.piece(lk, "locker", Vector3.ZERO, 0.0, Vector3(0.8, 0.95, 0.9))
	M.box(lk, Vector3(0.5, 0.18, 0.03), M.flat(Color("c7352b"), 0.3, 0.0, 0.8), Vector3(0, 1.5, -0.24))
	solid(lk, Vector3(1.1, 2.0, 0.45), Vector3(0, 1.0, 0))
	sign_at(lk.position + Vector3(0, 2.4, 0), "BREACH KIT", Color("c7352b"), 32)
	interact("sealant", lk.position + lk.basis * Vector3(0, 0, -0.55), "Take the sealant gun", func():
		Game.give_tool("sealant")
		Game.charges = Game.MAX_CHARGES
		Sfx.play("pickup")
		stage("got_sealant", false)
		UI.say([["", "SEALANT GUN unlocked. Six charges, refilled at any maintenance station. Aim at marked cracks and fire."], ["", "Sealing a marked water channel keeps the Undertone out for thirty seconds."]]),
		{"cond": func(): return not Game.has_tool("sealant") and Game.has("breach_key")})
	interact("locker_locked", lk.position + lk.basis * Vector3(0, 0, -0.55), "Try the breach kit", func():
		Game.set_flag("locker_seen")
		refresh()
		UI.say([["Morrow", "Locked. The key tag says it lives in the cabinet duct, west along the north wall."]]),
		{"cond": func(): return not Game.has_tool("sealant") and not Game.has("breach_key")})

	# The hand fetches the key and carries it home.
	port("key", "key_port", "key_duct", func(): return not Game.has("breach_key"))
	_key = M.node(self, pos("key", 0.12))
	var gold := M.flat(Color("ffcf4a"), 0.2, 0.9, 0.8)
	M.ring(_key, 0.05, 0.09, gold)
	M.box(_key, Vector3(0.04, 0.03, 0.2), gold, Vector3(0, 0, 0.17))
	_key.visible = not Game.has("breach_key")
	interact("key", pos("key"), "Pick up the small key", func():
		Game.set_flag("hand_has_key")
		_key.visible = false
		_held_key = _key.duplicate()
		_held_key.visible = true
		_held_key.position = Vector3(0, 0.19, 0)
		player.hand.add_child(_held_key)
		Sfx.play("pickup")
		UI.toast(Loc.translate("The hand has the key. Recall it with [%s].") % Settings.key_label("hand")),
		{"body": false, "hand": true, "radius": 1.3, "cond": func(): return not Game.has("hand_has_key") and not Game.has("breach_key")})

	crack("water_seal", pos("seal_water", 0.6), "WATER CHANNEL (seal: 30 s)", func():
		for e in enemies:
			if e.kind == "listener":
				e.disperse(30.0)
		UI.toast("Sealed. The Listener drains away for thirty seconds."), Callable(), true)

	var wp := pos("white")
	crack("white_sealed", wp + Vector3(0, 1.4, -0.75), "WHITE - ECHO FLOW", func():
		UI.toast("The echo flow is sealed."))
	M.cyl(self, 0.3, 4.4, M.flat(Color("eeeeea"), 0.2, 0.4), wp + Vector3(0, 2.2, -1.0))
	M.cyl(self, 0.3, 4.4, M.flat(Color("a52a22"), 0.2, 0.4), pos("red", 2.2) + Vector3(0, 0, -1.0))
	M.cyl(self, 0.3, 4.4, M.flat(Color("245a9a"), 0.2, 0.4), pos("blue", 2.2) + Vector3(0, 0, -1.0))
	sign_at(pos("red", 3.0) + Vector3(0, 0, -0.6), "RED - POWER", Color("ff6a5a"), 30)
	sign_at(pos("blue", 3.0) + Vector3(0, 0, -0.6), "BLUE - COOLANT", Color("6fb8ff"), 30)
	sign_at(Vector3(52.0, 3.2, 33.9), "DIAGRAM:  coolant keeps the chamber cold WHILE it has power.\nSeal the flow.  Kill the power.  THEN close the coolant.", Color("ffc52f"), 34, false).rotation.y = PI
	lever("red", pos("red") + Vector3(0, 0, -0.4), "Disable power (red)", func():
		if not Game.has("white_sealed"):
			_burst("red", "The echo flow is still open. The breaker snaps back.")
		else:
			stage("red_off")
			UI.toast("Power off."), {"cond": func(): return not Game.has("red_off")})
	valve("blue", "blue", "BLUE VALVE\ncoolant", func():
		if not Game.has("red_off"):
			_burst("blue", "No coolant with power on: it overheats. The valve spins back open.")
		else:
			stage("blue_closed")
			UI.toast("Coolant closed."), func(): return not Game.has("blue_closed"))

	_chamber_door = gate("chamber", [Vector2i(21, 17), Vector2i(22, 17)], "metal")
	interact("chamber", Vector3(44.0, 0, 33.4), "Open chamber access", func():
		if Game.has("white_sealed") and Game.has("red_off") and Game.has("blue_closed"):
			stage("chamber_open")
		else:
			UI.say([["Morrow", "Interlock. All three pipes need to be safe first."]]), {"radius": 2.4, "cond": func(): return not Game.has("chamber_open")})
	trigger(Vector3(44.0, 0, 38.0), 2.6, _meet_vale, "", func(): return Game.has("chamber_open") and not Game.has("met_vale"))

	var glass: Array = []
	for x in range(14, 30):
		glass.append(Vector2i(x, 20))
	_glass = gate("glass", glass, "glass")
	_vale = npc("vale", pos("vale"), 0.0)

	var con := prop("console", 0.6)
	Models.piece(con, "console")
	_collider(world_body, pos("console", 0.55), Vector3(1.6, 1.1, 0.7))
	interact("console", pos("console") + Vector3(0, 0, -0.8), "Check the Separator console", func():
		UI.say([["Morrow", "Purge sequence. Timed to the fireworks. Locked with a superintendent's key."]]))
	con.queue_free()
	interact("exit", pos("exit"), "Take the service ladder down to the reservoir", func(): main.next_level("ch5"),
		{"radius": 2.4, "cond": func(): return Game.has("met_vale")})
	var ex := pos("exit")
	M.ring(self, 0.7, 0.9, M.flat(Color("ffc52f"), 0.3, 0.8, 0.5), ex + Vector3(0, 0.04, 0))

	for n in ["steam1", "steam2"]:
		steam(n, 0.0)
		steams.back()["off_flag"] = "chamber_open"
	job("intercom", "job", "Reconnect the plant intercom", func():
		UI.say([["", "The intercom clicks. A small voice: '...did anyone ask us?'"], ["Morrow", "I'm asking. Give me the night."]]))
	collectible("form", "form")
	collectible("photo", "photo")
	collectible("mug", "mug")
	tape("tape")
	tape("tape2")
	can_pickup("can")
	trigger(Vector3(24.0, 0, 13.0), 3.0, func():
		if Game.has("orient_done"):
			UI.say([["Dot", "It's on the plant floor with you. Walk. If it crowds you, find the water channel by the west wall."]]),
		"ch4_warn")
	if Game.has("orient_done"):
		_spawn_listener()

func _spawn_listener() -> void:
	for e in enemies:
		if e.kind == "listener":
			return
	spawn("listener", [Vector3(21.0, 0, 21.0), Vector3(45.0, 0, 21.0), Vector3(45.0, 0, 15.0), Vector3(59.0, 0, 15.0), Vector3(59.0, 0, 21.0), Vector3(25.0, 0, 15.0), Vector3(5.0, 0, 15.0)], Vector3(25.0, 0, 7.0))

func _burst(which: String, msg: String) -> void:
	Sfx.play("steam", 4.0)
	UI.caption("a steam burst, harmless but rude")
	UI.hud.flash = 0.5
	if player:
		player.shake = 0.4
	UI.toast(msg)
	Game.make_noise(pos(which), 20.0)

func _orientation() -> void:
	if Game.has("orient_done"):
		UI.say([["", "'Welcome to the Quiet Plant. Nothing troubles you for long.'"]])
		return
	Game.add_echo("Plant Orientation", "'Citizens once volunteered to have traumatic memories removed. Under Order 14 the programme was extended for the public good. Consent is assumed.'")
	stage("orient_done")
	UI.say([
		["", "Recording: 'Citizens once volunteered to have painful memories removed.'"],
		["", "Recording: 'Under Order 14, the programme now serves everyone. Consent is assumed.'"],
		["Dot", "Years ago the Separator overloaded. You were alive. You went in."],
		["Dot", "You stopped it reaching the city. You didn't come out. The Undertone brought you back, with scraps."],
		["Dot", "I helped hide it. I was afraid they'd take you apart as evidence."],
		["Morrow", "You should have told me."],
		["Dot", "I know."],
		["Morrow", "You can start now."],
		["Dot", "...Breach kit's on the plant floor, east end. Three pipes feed an unstable chamber below."],
	], _spawn_listener)

func _meet_vale() -> void:
	Game.flags["met_vale"] = true
	UI.director.play(self, Scenes.vale(self), func():
		surge(4.0)
		Sfx.play("gate", 6.0)
		stage("met_vale", false)
		_purge = true
		var u := npc("undertone", Vector3(52.0, -2.0, 42.6), 0.0)
		u.scale = Vector3.ONE * 0.8
		UI.say([["", "The Undertone bursts through the glass piping. Vale runs for the reservoir."], ["Dot", "Morrow? Morr— the signal's— ...take the ladder—"], ["", "Static."]]))

func refresh() -> void:
	_chamber_door.set_open(Game.has("chamber_open"))
	_glass.set_open(Game.has("met_vale"))
	_vale.visible = not Game.has("met_vale")
	if not Game.has("orient_done"):
		objective("Reach the Separator control room. Play the orientation recording.", "orient")
	elif not Game.has("breach_key") and not Game.has_tool("sealant"):
		if Game.has("locker_seen"):
			objective("Send your hand into the duct to fetch the breach kit key.", "key_port")
		else:
			objective("Find the breach kit at the east end of the plant floor.", "locker")
	elif not Game.has_tool("sealant"):
		objective("Take the sealant gun from the breach kit at the east end.", "locker")
	elif not Game.has("white_sealed"):
		objective("Seal the crack in the white echo-flow pipe. If the Listener crowds you, the west water channel drives it off for 30 s.", "white")
	elif not Game.has("red_off"):
		objective("Disable the red power feed.", "red")
	elif not Game.has("blue_closed"):
		objective("Close the blue coolant valve.", "blue")
	elif not Game.has("chamber_open"):
		objective("Open the chamber access door.", Vector3(44.0, 0, 33.4))
	elif not Game.has("met_vale"):
		objective("Enter the Separator control room.", Vector3(44.0, 0, 38.0))
	else:
		objective("Follow Vale. Take the service ladder to the Deep Reservoir.", "exit")

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or not Game.has("hand_has_key") or Game.has("breach_key"):
		return
	if player.mode == "body":
		# A caught hand drops the key; a recalled one delivers it.
		if Game.has("key_dropped"):
			Game.flags.erase("key_dropped")
			Game.flags.erase("hand_has_key")
			_key.visible = true
		else:
			stage("breach_key")
			UI.toast("Small key received.")
	elif is_instance_valid(player.hand) and player.hand.caught_time > 0:
		Game.flags["key_dropped"] = true

func intro() -> void:
	UI.say([["", "White tile. Glass tanks. Turquoise liquid moving through clear tubes."], ["Dot", "The Quiet Plant. There's an orientation terminal in the next room. You should hear it from them before you hear it from me."]])
