extends "res://scripts/levels/SetPiece.gd"
## Interlude after Chapter 4: the purge wakes the plant. Run the stamping line, then cross the
## rotten span over the drop - stepping only where the rivets still shine.

const Y := 6.0
const PRESSES := [46.0, 40.0, 34.0, 28.0]
## Safe column (0..2) for each plate row, south to north.
const SAFE := [1, 1, 0, 0, 1, 2, 2, 1]

var _press: Array = []      # [head, lamp mesh, z, phase]
var _belts: Array = []      # moving slat nodes
var _plates: Array = []     # [node, shape, row, col, timer, gone]
var _t := 0.0
var _belt_dir := 1.0           # conveyor: +1 drags toward the arrival platform, -1 reverses it
var _die_node: Node3D          # the loose die block on the arrival platform
var _jam_node: Node3D          # the block wedged under press 2 once it is jammed
var _press_hits := 0             # repeated panel failures unlock one contextual hint
var _press_hint_shown := false

func build() -> void:
	next_chapter = "ch5"
	style["ambient"] = Color(0.34, 0.3, 0.34)
	style["ambient_energy"] = 1.1
	style["fog"] = Color(0.09, 0.03, 0.03)
	style["lamp"] = Color("ff7a4a")
	setup(12, 31)
	start_height = Y
	env.fog_density = 0.014
	start_yaw = 0.0
	mark("start", 5, 29)
	var tile := stone("8d948f", "6d746f", "ceramic")
	var deck := stone("565b5e", "3b4042", "block")
	var dark := stone("34302c", "221f1c", "brick")
	var iron := M.flat(Color("34393d"), 0.4, 0.85)
	var brass := M.flat(Color("b88a3a"), 0.3, 0.9)
	# Hall shell over a long drop.
	slab(Vector3(1.5, 6, 31), Vector3(1, 16, 66), dark)
	slab(Vector3(20.5, 6, 31), Vector3(1, 16, 66), dark)
	slab(Vector3(11, 6, 63), Vector3(20, 16, 1), dark)
	slab(Vector3(11, 6, -0.5), Vector3(20, 16, 1), dark)
	make_water(Vector2(11, 31), Vector2(18, 62), -0.6)
	# Arrival platform and the press line.
	slab(Vector3(11, Y - 0.25, 57), Vector3(8, 0.5, 10), deck)
	slab(Vector3(11, Y - 0.25, 37), Vector3(4, 0.5, 30), deck)
	slab(Vector3(11, Y - 0.25, 19), Vector3(8, 0.5, 6), deck)
	for x in [9.0, 13.0]:
		rail(Vector3(x, Y, 52), Vector3(x, Y, 22))
	for r in [[7.0, 62.0, 7.0, 52.0], [15.0, 52.0, 15.0, 62.0], [7.0, 52.0, 9.0, 52.0], [13.0, 52.0, 15.0, 52.0], [7.0, 22.0, 9.0, 22.0], [13.0, 22.0, 15.0, 22.0], [7.0, 16.0, 7.0, 22.0], [15.0, 22.0, 15.0, 16.0]]:
		rail(Vector3(r[0], Y, r[1]), Vector3(r[2], Y, r[3]))
	for z in range(6, 60, 9):
		for x in [4.0, 18.0]:
			pillar(Vector3(x, -1, z), 0.45, 14.0, tile, false)
			pipe(Vector3(x, 11.0, z - 4.5), Vector3(x, 11.0, z + 4.5), 0.35, Color("6a4a3a"))
		slab(Vector3(11, 12.6, z), Vector3(18, 0.5, 0.6), iron, false)
	# Conveyor slats drag toward the arrival platform.
	for i in 44:
		var slat := M.box(self, Vector3(3.0, 0.05, 0.4), iron, Vector3(11, Y + 0.02, 22.3 + i * 0.67))
		_belts.append(slat)
	for i in PRESSES.size():
		var z: float = PRESSES[i]
		var head := M.node(self, Vector3(11, Y + 3.4, z))
		M.box(head, Vector3(3.6, 0.8, 2.0), tile)
		M.box(head, Vector3(3.62, 0.16, 2.02), M.flat(Color("ffc52f"), 0.4, 0.4, 0.3), Vector3(0, -0.3, 0))
		M.cyl(head, 0.45, 5.0, brass, Vector3(0, 2.9, 0))
		for x in [8.6, 13.4]:
			slab(Vector3(x, Y + 3.5, z), Vector3(0.45, 7.0, 0.6), iron, false)
		slab(Vector3(11, Y + 6.8, z), Vector3(5.2, 0.6, 1.0), iron, false)
		var lampm := M.ball(self, 0.16, M.flat(Color("ff2a1a"), 0.3, 0.0, 4.0), Vector3(8.6, Y + 2.4, z + 0.45))
		_press.append([head, lampm, z, i * 1.3])
		lamp(Vector3(14.6, Y + 2.8, z + 3.0), 1.0, null, false, 7.0)
	# The rotten span.
	for row in SAFE.size():
		for col in 3:
			_make_plate(row, col)
	for x in [8.4, 13.6]:
		pipe(Vector3(x, Y - 0.6, 16), Vector3(x, Y - 0.6, 4), 0.18, Color("4a3a2a"))
	slab(Vector3(11, Y - 0.25, 2.5), Vector3(8, 0.5, 3.5), deck)
	door(Vector3(11, Y, 1.0), PI, "SERVICE DESCENT")
	for p in [Vector3(8, Y + 3.0, 60), Vector3(14, Y + 3.0, 54), Vector3(8, Y + 3.0, 19), Vector3(14, Y + 3.2, 2.5)]:
		lamp(p, 1.8, Color("ffc97a"), true, 9.0)
	lamp(Vector3(11, Y + 4.5, 10), 0.8, Color("7ad7ff"), false, 9.0)
	sign_at(Vector3(11, Y + 2.0, 17.2), "CONDEMNED SPAN\nTRUST ONLY BRIGHT RIVETS", Color("ffc52f"), 30)
	# A loose die block on the arrival platform: carry it to the third press and jam it open.
	_die_node = M.node(self, Vector3(8.2, Y + 0.32, 58.5))
	M.box(_die_node, Vector3(0.85, 0.6, 0.85), brass)
	M.box(_die_node, Vector3(0.5, 0.22, 0.5), iron, Vector3(0, 0.4, 0))
	_die_node.visible = not Game.has("i3_die") and not Game.has("i3_jammed")
	sign_at(Vector3(8.2, Y + 1.5, 58.5), "DIE BLOCK", Color("ffc52f"), 24)
	interact("die_block", Vector3(8.2, Y, 58.5), "Take the die block", func():
		Sfx.play("pickup")
		Game.set_flag("i3_die")
		_die_node.visible = false
		UI.toast("Die block taken. Wedge it under a press head to jam that press open."), {"radius": 1.7, "cond": func(): return not Game.has("i3_die") and not Game.has("i3_jammed")})
	_jam_node = M.node(self, Vector3(11, Y + 0.28, 34.0))
	M.box(_jam_node, Vector3(0.9, 0.55, 0.9), brass)
	_jam_node.visible = Game.has("i3_jammed")
	interact("jam_press", Vector3(12.4, Y, 34.0), "Wedge the die block under this press", func():
		Sfx.play("clank", 4.0)
		Sfx.play("solve", -4.0)
		Game.set_flag("i3_jammed")
		Game.set_flag("i3_die", false)
		_jam_node.visible = true
		UI.toast("The press bites the block and locks open. That one will not stamp."), {"radius": 1.7, "cond": func(): return Game.has("i3_die") and not Game.has("i3_jammed")})
	lever("belt_rev", Vector3(14.3, Y, 61.0), "Reverse the belt", func():
		_belt_dir = -_belt_dir
		UI.toast("The belt reverses." if _belt_dir < 0.0 else "The belt runs the usual way."), {"radius": 1.6})
	sign_at(Vector3(11, Y + 2.1, 55.5), "RED LAMP: PRESS FALLS NEXT\nTHE LAST PRESS STAMPS TWICE", Color("ffc52f"), 24)
	lever("belt", Vector3(14.2, Y, 19.5), "Throw the line brake", func():
		Sfx.play("clank", 4.0)
		stage("i3_brake")
		UI.toast("The belt and presses shudder to a halt behind you."), {"radius": 1.6, "cond": func(): return not Game.has("i3_brake")})
	interact("exit", Vector3(11, Y, 1.9), "Take the service descent to the reservoir", finish, {"radius": 1.8})
	trigger(Vector3(11, 0, 19), 2.6, func():
		main.checkpoint()
		UI.say([["Morrow", "Half of these plates are more rust than plate."], ["Dot", "Maintenance rule: bright rivets were replaced this decade. The rest were not."]]),
		"i3_mid")

func _make_plate(row: int, col: int) -> void:
	var good: bool = SAFE[row] == col
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = Vector3(9.55 + col * 1.45, Y - 0.08, 15.25 - row * 1.5)
	add_child(body)
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.45, 0.16, 1.5)
	s.shape = b
	body.add_child(s)
	var shade := [Color("5a4636"), Color("4e3a2c"), Color("55483a")][(row + col) % 3] as Color
	M.box(body, Vector3(1.36, 0.14, 1.42), M.flat(Color("59626a") if good else shade, 0.45 if good else 0.85, 0.8 if good else 0.3))
	for x in [-0.55, 0.55]:
		for z in [-0.58, 0.58]:
			M.ball(body, 0.055, M.flat(Color("ffd978"), 0.15, 0.9, 1.6) if good else M.flat(Color("2e1c12"), 0.9, 0.2), Vector3(x, 0.08, z))
	if not good:
		for i in 3:
			M.box(body, Vector3(0.5 + 0.2 * i, 0.012, 0.035), M.flat(Color("140c08"), 1.0), Vector3(-0.2 + i * 0.18, 0.075, -0.3 + i * 0.28), Vector3(0, 30 + i * 55 + col * 20, 0))
	_plates.append([body, s, row, col, -1.0, false])

func reset_span() -> void:
	for p in _plates:
		p[4] = -1.0
		p[5] = false
		p[0].position = Vector3(9.55 + p[3] * 1.45, Y - 0.08, 15.25 - p[2] * 1.5)
		p[0].rotation = Vector3.ZERO
		p[0].visible = true
		p[1].disabled = false

## 0 raised .. 1 fully down, for press i. The last press (3) double-stamps: two short
## stamps per cycle. A wedged die block (flag i3_jammed) locks press 2 open for good.
func press_depth(i: int) -> float:
	if Game.has("i3_jammed") and i == 2:
		return 0.0
	var c := fmod(_t + _press[i][3], 3.6)
	if i == 3:
		if c < 1.5:
			return 0.0
		if c < 1.7:
			return (c - 1.5) / 0.2
		if c < 2.05:
			return 1.0
		if c < 2.35:
			return 1.0 - (c - 2.05) / 0.3
		if c < 2.75:
			return 0.0
		if c < 2.95:
			return (c - 2.75) / 0.2
		if c < 3.3:
			return 1.0
		return 1.0 - (c - 3.3) / 0.3
	if c < 2.4:
		return 0.0
	if c < 2.6:
		return (c - 2.4) / 0.2
	if c < 3.1:
		return 1.0
	return 1.0 - (c - 3.1) / 0.5

## True when press i is up and stays up long enough to walk under it.
func press_safe(i: int) -> bool:
	if press_depth(i) > 0.0:
		return false
	if Game.has("i3_jammed") and i == 2:
		return true
	var c := fmod(_t + _press[i][3], 3.6)
	var downs := [1.5, 2.75] if i == 3 else [2.4]
	var next := 3.6
	for d in downs:
		if d > c:
			next = d
			break
	return next - c >= 1.0

## After two crushes, name the readable pattern once instead of leaving the player to infer it.
func _note_press_hit() -> void:
	_press_hits += 1
	if _press_hits >= 2 and not _press_hint_shown:
		_press_hint_shown = true
		UI.toast("Wait for the long lift after the red lamp. The loose die block on the arrival platform can jam the third press open.", 5.0)

func refresh() -> void:
	if _die_node:
		_die_node.visible = not Game.has("i3_die") and not Game.has("i3_jammed")
	if _jam_node:
		_jam_node.visible = Game.has("i3_jammed")
	objective("Get through the press line and across the span.", Vector3(11, Y, 2))

func intro() -> void:
	UI.director.play(self, opening())

func opening() -> Array:
	return [
		{"cam": Vector3(16.5, Y + 4.5, 58), "cam_to": Vector3(14.0, Y + 3.0, 52), "look": Vector3(11, Y + 1.5, 38), "fov": 64.0, "time": 6.0,
			"text": "Vale's purge has woken the whole plant. The service line between the two of them is running flat out."},
		{"cam": Vector3(6.0, Y + 1.6, 44), "cam_to": Vector3(6.0, Y + 1.6, 38), "look": Vector3(11, Y + 0.8, 40), "look_to": Vector3(11, Y + 0.8, 34), "fov": 60.0,
			"text": "Red lamp. One breath. Then several tonnes of municipal equipment."},
		Scenes.morrow(self, "Dot? Still static. All right. Wait for the lamp, walk under, don't admire it.", "nod", "worried"),
	]

func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or UI.directing():
		return
	var p: Vector3 = player.global_position
	var live := not Game.has("i3_brake")
	if live:
		_t += delta * [0.8, 1.0, 1.15][Game.difficulty]
		for slat in _belts:
			slat.position.z += 0.9 * _belt_dir * delta
			if slat.position.z > 51.7:
				slat.position.z -= 29.4
			elif slat.position.z < 22.3:
				slat.position.z += 29.4
		if p.z > 22.0 and p.z < 52.0 and player.is_on_floor() and absf(p.x - 11.0) < 1.8 and absf(p.y - Y) < 0.5:
			player.move_and_collide(Vector3(0, 0, 0.9 * _belt_dir * delta))
	for i in _press.size():
		var d := press_depth(i) if live else 0.0
		var head: Node3D = _press[i][0]
		var was := head.position.y
		head.position.y = lerpf(Y + 3.4, Y + 0.45, d)
		var c := fmod(_t + _press[i][3], 3.6)
		_press[i][1].visible = live and c > 1.7 and not (i == 2 and Game.has("i3_jammed"))
		if live and was > Y + 0.6 and head.position.y <= Y + 0.6 and absf(p.z - _press[i][2]) < 14.0:
			Sfx.play_at(self, head.position, "stamp", 4.0, 34.0)
		if d > 0.55 and absf(p.z - _press[i][2]) < 1.15 and absf(p.y - Y) < 1.5:
			_note_press_hit()
			Game.death_cause = "press"
			player.hurt(1, head.position)
			UI.caption("the press catches him")
			player.teleport(Vector3(11, Y, minf(60.0, _press[i][2] + 2.6)), 0.0)
	for plate in _plates:
		var body: StaticBody3D = plate[0]
		if plate[5]:
			if body.visible:
				body.position.y -= delta * (2.0 + (Y - body.position.y) * 4.0)
				body.rotation.x += delta * 1.7
				if body.position.y < -0.6:
					body.visible = false
					water_fx.splash(Vector3(body.position.x, water_y, body.position.z), 2.0)
			continue
		var on := absf(p.x - body.position.x) < 0.72 and absf(p.z - body.position.z) < 0.75 and absf(p.y - Y) < 0.4
		if plate[4] < 0.0 and on and SAFE[plate[2]] != plate[3]:
			plate[4] = [0.9, 0.6, 0.4][Game.difficulty]
			Sfx.play("creak", 0.0, randf_range(0.9, 1.2))
			UI.caption("rotten metal shrieks")
		if plate[4] >= 0.0:
			plate[4] -= delta
			body.rotation.z = sin(plate[4] * 60.0) * 0.04
			if plate[4] < 0.0:
				plate[5] = true
				plate[1].disabled = true
				Sfx.play("clank", 3.0, 0.6)
	if p.y < Y - 2.0:
		var back := Vector3(11, Y, 19.0) if Game.has("i3_mid") else Vector3(11, Y, 58.0)
		player.teleport(back, 0.0)
		reset_span()
		Game.death_cause = "fall"
		player.hurt(1, back)
		UI.toast("A long way down. Morrow climbs back up, mostly assembled.")
