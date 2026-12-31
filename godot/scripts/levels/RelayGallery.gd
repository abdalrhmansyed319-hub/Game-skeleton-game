extends "res://scripts/levels/SetPiece.gd"
## Interlude after Chapter 5: Morrow is shut out of a live relay room. Only the hand fits through
## the hatch - and the machinery has to be worked from both sides of the glass.

const STRIPS := [18.0, 15.0]          # z of each live floor strip
const HUB := Vector3(12, 0, 9)
const ARM := 4.4
const HATCH := Vector3(9, 0, 22)
const PAD := Rect2(16.2, 14.2, 2.0, 1.6)  # insulated parking pad over the east end of strip 1

var _strips: Array = []      # [bars node, spark light]
var _arm: Node3D
var _angle := 0.0
var _stall := 0.0
var _clock := 0.0
var _route_alt := false        # power routing switch: shifts both strips by half a cycle
var _door_shape: CollisionShape3D
var _door: Node3D
var _lamps_relay := {}
var _zap_count := 0              # repeated hand failures unlock one contextual hint
var _zap_hint_shown := false

func build() -> void:
	next_chapter = "b1"
	style["ambient"] = Color(0.3, 0.42, 0.4)
	style["ambient_energy"] = 1.1
	style["fog"] = Color(0.01, 0.07, 0.06)
	style["lamp"] = Color("c4ecd4")
	setup(12, 16)
	env.fog_density = 0.012
	start_yaw = 0.0
	mark("start", 5, 13)
	var deck := stone("4a5a54", "303c38", "ceramic", true)
	var wall := stone("465048", "303830", "brick")
	var iron := M.flat(Color("30363a"), 0.4, 0.85)
	var brass := M.flat(Color("9a7434"), 0.35, 0.9)
	slab(Vector3(12, -0.5, 16), Vector3(12, 1, 30), deck)
	for w in [[Vector3(5.5, 2.5, 16), Vector3(1, 6, 30)], [Vector3(18.5, 2.5, 16), Vector3(1, 6, 30)], [Vector3(12, 2.5, 30.5), Vector3(14, 6, 1)], [Vector3(12, 2.5, 1.5), Vector3(14, 6, 1)]]:
		slab(w[0], w[1], wall)
	slab(Vector3(12, 5.8, 16), Vector3(14, 0.5, 30), stone("232b28", "171d1c", "brick"), false)
	# Blast window: glass either side of a heavy door.
	var glass := M.flat(Color(0.45, 0.8, 0.8, 0.16), 0.03, 0.2)
	for x in [8.0, 16.0]:
		slab(Vector3(x, 2.4, 22), Vector3(4.0, 4.0, 0.14), glass)
		for off in [-2.0, -0.7, 0.7, 2.0]:
			M.box(self, Vector3(0.1, 4.0, 0.22), iron, Vector3(x + off, 2.4, 22))
		M.box(self, Vector3(4.1, 0.45, 0.3), iron, Vector3(x, 0.22, 22))
	_door = M.node(self, Vector3(12, 0, 22))
	M.box(_door, Vector3(4.0, 4.4, 0.4), M.flat(Color("2c4a40"), 0.4, 0.6), Vector3(0, 2.2, 0))
	for y in [0.8, 2.2, 3.6]:
		M.box(_door, Vector3(4.02, 0.22, 0.46), brass, Vector3(0, y, 0))
	_door_shape = _collider(world_body, Vector3(12, 2.2, 22), Vector3(4.0, 4.4, 0.4))
	slab(Vector3(12, 5.0, 22), Vector3(12, 1.2, 0.6), wall)
	M.ring(self, 0.24, 0.34, brass, HATCH + Vector3(0, 0.3, 0.12), Vector3(90, 0, 0))
	sign_at(HATCH + Vector3(0, 1.3, 0.3), "HAND HATCH", Color("ffc52f"), 30)
	for i in STRIPS.size():
		var bars := M.node(self, Vector3(12, 0.02, STRIPS[i]))
		var live := M.flat(Color("2fb8ff"), 0.2, 0.3, 1.5)
		for k in 5:
			M.box(bars, Vector3(12, 0.03, 0.05), live, Vector3(0, 0, -0.5 + k * 0.25))
		M.box(self, Vector3(12, 0.015, 1.3), M.flat(Color("14181a"), 0.3, 0.9), Vector3(12, 0.005, STRIPS[i]))
		var light := OmniLight3D.new()
		light.light_color = Color("7fdcff")
		light.omni_range = 5.0
		light.position = Vector3(12, 0.5, STRIPS[i])
		add_child(light)
		_strips.append([bars, light])
	# The scraper that sweeps the middle of the room.
	pillar(HUB, 0.45, 1.4, iron)
	_arm = M.node(self, HUB + Vector3(0, 0.22, 0))
	M.box(_arm, Vector3(ARM, 0.2, 0.22), M.flat(Color("b0392c"), 0.4, 0.6, 0.25), Vector3(ARM / 2.0, 0, 0))
	for i in 7:
		M.box(_arm, Vector3(0.12, 0.3, 0.45), iron, Vector3(0.9 + i * 0.55, -0.05, 0))
	# Machinery filling the upper room.
	for z in [6.0, 11.0, 16.5]:
		pipe(Vector3(6, 4.6, z), Vector3(18, 4.6, z), 0.3, Color("5f4a2a"))
	for p in [Vector3(6.6, 0, 6), Vector3(17.4, 0, 6), Vector3(17.4, 0, 19)]:
		var cab := M.node(self, p)
		Models.piece(cab, "cabinet", Vector3.ZERO, PI / 2.0 if p.x < 12 else -PI / 2.0, Vector3(1.3, 1.4, 1.0))
	for p in [Vector3(8, 4.0, 27), Vector3(16, 4.0, 27), Vector3(8, 4.0, 17), Vector3(16, 4.0, 12), Vector3(9, 4.0, 5)]:
		lamp(p, 1.7, null, p.z > 20, 10.0)
	door(Vector3(12, 0, 2.2), PI, "THE RESERVOIR")
	_relay("relay_power", Vector3(16.8, 0, 12.8), "Throw relay A (cuts the floor power)", "i5_a", [
		["", "A memory comes up the wire: rice in someone's hair, and a voice saying 'Don't you dare forget this.'"],
		["Undertone", "Somebody asked us to keep that one. Then they forgot they had asked."]])
	_relay("relay_heart", Vector3(12, 0, 9.9), "Throw relay B (under the scraper)", "i5_b", [
		["", "A small shoe on wet stone. 'Elly? Elly.' Over and over, getting further away."],
		["Morrow", "...I was running. I remember I was running."]])
	_relay("relay_door", Vector3(7.2, 0, 4.2), "Throw relay C (opens the blast door)", "i5_c", [
		["", "Eight minutes. A door held against the water with a skeleton's whole weight. A woman on the radio, crying, saying 'Come back up.'"],
		["Undertone", "You did not leave. That is why there was nothing left of you to leave with."]])
	# Insulated parking pad over the east end of the second strip: park the hand on it
	# and it is safe from strip and scraper while Morrow plans from the other side.
	M.box(self, Vector3(2.0, 0.06, 1.6), M.flat(Color("17181c"), 0.2, 0.95), Vector3(17.2, 0.05, 15.0))
	for px in [16.3, 18.1]:
		for pz in [14.3, 15.7]:
			M.cyl(self, 0.035, 0.5, brass, Vector3(px, 0.25, pz))
	sign_at(Vector3(17.2, 1.5, 15.0), "INSULATED PAD\nPARK THE HAND HERE", Color("ffc52f"), 24)
	interact("route_switch", Vector3(17.2, 0, 19.0), "Reroute the floor power (swap strip timing)", func():
		_route_alt = not _route_alt
		Sfx.play("clank", -2.0, 1.2)
		UI.toast("The strips change their rhythm." if _route_alt else "The strips fall back to their old rhythm."), {"body": false, "hand": true, "radius": 1.3, "cond": func(): return not Game.has("i5_c")})
	sign_at(Vector3(17.2, 1.6, 19.0), "POWER ROUTING", Color("7ad7ff"), 24)
	lever("stall", Vector3(15.6, 0, 24.2), "Pull the scraper stall (holds it for a while)", func():
		_stall = [16.0, 12.0, 9.0][Game.difficulty]
		Sfx.play("sluice", -4.0)
		UI.toast("The scraper grinds to a halt. Not for long."), {"radius": 1.6})
	sign_at(Vector3(15.6, 2.0, 24.2), "SCRAPER STALL", Color("ffc52f"), 28)
	interact("hatch", HATCH + Vector3(0, 0, 0.8), "Send the hand through the hatch", func():
		player.enter_hand(Vector3(HATCH.x, 0, HATCH.z - 1.0), 0.0), {"radius": 1.7, "cond": func(): return not Game.has("i5_c")})
	interact("exit", Vector3(12, 0, 3.2), "Go down toward the reservoir", finish, {"radius": 1.8, "cond": func(): return Game.has("i5_c")})

func _relay(iid: String, p: Vector3, prompt: String, flag: String, memory: Array) -> void:
	var n := M.node(self, p)
	M.box(n, Vector3(0.5, 0.42, 0.3), M.flat(Color("2c4a40"), 0.4, 0.6), Vector3(0, 0.21, 0))
	var bulb := M.ball(n, 0.09, M.flat(Color("ff3a2a"), 0.2, 0.0, 4.0), Vector3(0, 0.55, 0))
	var done := M.ball(n, 0.1, M.flat(Color("5affb0"), 0.2, 0.0, 4.0), Vector3(0, 0.55, 0))
	_lamps_relay[flag] = [bulb, done]
	interact(iid, p, prompt, func():
		Sfx.play("clank", -2.0, 1.4)
		surge(1.5)
		stage(flag)
		UI.say(memory)
		if flag == "i5_c":
			player.exit_hand(), {"body": false, "hand": true, "radius": 1.0, "cond": func(): return not Game.has(flag) and (flag != "i5_c" or (Game.has("i5_a") and Game.has("i5_b")))})

func powered(i: int) -> bool:
	if Game.has("i5_a") or Game.has("i5_c"):
		return false
	var shift := 1.6 if _route_alt else 0.0
	return fmod(_clock + i * 1.6 + shift, 3.2) < 1.7

func refresh() -> void:
	for f in _lamps_relay:
		_lamps_relay[f][0].visible = not Game.has(f)
		_lamps_relay[f][1].visible = Game.has(f)
	var open := Game.has("i5_c")
	_door.position.y = 3.9 if open else 0.0
	_door_shape.disabled = open
	if open:
		objective("Walk through to the reservoir.", Vector3(12, 0, 3))
	else:
		objective(Loc.translate("Use the hand to throw the three relays (%d/3).") % (int(Game.has("i5_a")) + int(Game.has("i5_b"))), HATCH)

func intro() -> void:
	UI.director.play(self, opening())

func opening() -> Array:
	return [
		{"through": true, "cam": Vector3(17, 3.8, 20.5), "cam_to": Vector3(14, 3.0, 17), "look": Vector3(11, 0.3, 10), "fov": 66.0, "time": 6.0,
			"text": "The relay gallery. Everything the reservoir holds is wired through this room, and the room is still live."},
		{"through": true, "cam": Vector3(10.0, 0.7, 19.6), "cam_to": Vector3(9.4, 0.6, 20.6), "look": HATCH + Vector3(0, 0.3, 0), "fov": 55.0,
			"text": "The blast door has not moved in years. The inspection hatch is exactly one hand wide."},
		Scenes.morrow(self, "You know what I'm going to ask you. I know what you're going to say. Off you go.", "explain", "worried"),
	]

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or UI.directing():
		return
	_clock += delta * [0.85, 1.0, 1.15][Game.difficulty]
	_stall -= delta
	var running := not Game.has("i5_c")
	if running and _stall <= 0.0:
		_angle += delta * [0.8, 1.05, 1.3][Game.difficulty]
	_arm.rotation.y = -_angle
	for i in _strips.size():
		var on := powered(i)
		var soon := not on and not Game.has("i5_a") and running and fmod(_clock + i * 1.6 + (1.6 if _route_alt else 0.0), 3.2) > 2.6
		_strips[i][0].visible = on or (soon and fmod(_clock, 0.16) < 0.08)
		_strips[i][1].light_energy = randf_range(0.6, 2.4) if on else 0.0
	if player.mode != "hand" or not is_instance_valid(player.hand):
		return
	var h: Vector3 = player.hand.global_position
	if PAD.has_point(Vector2(h.x, h.z)):
		return  # parked on the insulated pad: strip and scraper cannot touch it
	for i in _strips.size():
		if powered(i) and absf(h.z - STRIPS[i]) < 0.65:
			zap("The floor bites. The hand comes home smoking.")
			return
	if running and _stall <= 0.0:
		var dir := Vector3(cos(_angle), 0, sin(_angle))
		var rel := Vector3(h.x - HUB.x, 0, h.z - HUB.z)
		var t := clampf(rel.dot(dir), 0.6, ARM)
		# The relay sits in the hub's lee on neither side: only timing or the stall gets it there.
		if rel.distance_to(dir * t) < 0.3:
			zap("The scraper flicks the hand straight back through the hatch.")

func zap(message: String) -> void:
	_zap_count += 1
	Sfx.play("hit", -4.0)
	Sfx.play("bones")
	player.exit_hand()
	var text := message
	if _zap_count >= 2 and not _zap_hint_shown:
		_zap_hint_shown = true
		text += " Watch for the pale flicker before a strip wakes; the insulated pad by the east cabinet is safe."
	UI.toast(text, 5.0)
