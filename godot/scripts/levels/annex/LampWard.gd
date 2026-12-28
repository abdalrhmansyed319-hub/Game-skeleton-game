extends "res://scripts/levels/annex/Room.gd"
## Chapter 4 wing, "The Lamp Ward". The light that solves the puzzle is also the only shelter:
## things nest here that move only in the dark, so every mirror you turn redraws the safe ground.

const Rules := preload("res://scripts/levels/annex/LampRules.gd")
const TITLE := "THE LAMP WARD"
const NESTS := [Vector2i(3, 0), Vector2i(3, 7)]

var lamps: Array = []
var mirrors: Array = []
var lit := {}
var _lamp_nodes: Array = []
var _mirror_nodes: Array = []
var _eye_balls: Array = []
var _beams: Node3D
var _grace := 0.0
var _count := 0

static func map_rows() -> Array:
	var out: Array = []
	for y in Rules.H:
		var row := ""
		for x in Rules.W:
			row += "#" if Vector2i(x, y) in Rules.WALLS else "."
		out.append(row)
	return out

func build() -> void:
	lamps = Game.flags.get("lamp_dirs", Rules.START_LAMPS).map(func(v): return int(v))
	mirrors = Game.flags.get("lamp_mirrors", Rules.START_MIRRORS).map(func(v): return int(v))
	var iron := M.flat(Color("2d3033"), 0.45, 0.8)
	var brass := M.flat(Color("b88a3a"), 0.3, 0.9)
	for i in Rules.LAMPS.size():
		var c: Vector2i = Rules.LAMPS[i]
		blocker(c)
		level.astar.set_point_solid(origin + c, true)
		var n := M.node(self, at(c))
		M.cyl(n, 0.22, 1.0, iron, Vector3(0, 0.5, 0))
		var head := M.node(n, Vector3(0, 1.2, 0))
		M.cyl(head, 0.36, 0.55, brass, Vector3.ZERO, Vector3(90, 0, 0))
		M.ball(head, 0.24, M.flat(Color("fff2b0"), 0.2, 0.0, 5.0), Vector3(0, 0, -0.3))
		_lamp_nodes.append(head)
		level.sign_at(at(c, 2.2), "LAMP %d" % (i + 1), Color("ffe08a"), 28)
		device("lamp%d" % i, at(c, 1.0), "Swing floodlight %d" % (i + 1), turn.bind(i), func(): return _adjacent(c), 2.4)
	for i in Rules.MIRRORS.size():
		var c: Vector2i = Rules.MIRRORS[i]
		blocker(c, 1.5)
		level.astar.set_point_solid(origin + c, true)
		var n := M.node(self, at(c))
		M.cyl(n, 0.08, 0.7, iron, Vector3(0, 0.35, 0))
		var plate := M.node(n, Vector3(0, 1.2, 0))
		M.box(plate, Vector3(1.5, 0.9, 0.08), M.flat(Color("bfe9f5"), 0.04, 1.0, 0.15))
		M.box(plate, Vector3(1.6, 0.08, 0.12), brass, Vector3(0, 0.5, 0))
		_mirror_nodes.append(plate)
		device("mirror%d" % i, at(c, 1.0), "Flip the mirror", flip.bind(i), func(): return _adjacent(c), 2.4)
	for c: Vector2i in Rules.EYES:
		floor_mark(c, Color("2a3b40"), 1.0)
		var ball := M.ball(self, 0.2, M.flat(Color("40302a"), 0.2, 0.3), at(c, 1.2))
		M.cyl(self, 0.04, 1.1, iron, at(c, 0.55))
		_eye_balls.append(ball)
		M.ring(self, 0.62, 0.8, M.flat(Color("ff9a3a"), 0.3, 0.4, 1.4), at(c, 0.06))
		level.sign_at(at(c, 1.75), "EYE", Color("ff9a3a"), 26)
	_beams = M.node(self)
	radio(Vector2i(10, 0), [
		"Those clickers will not set foot in a floodlight. Stand in a beam and they can look all they like.",
		"Three light-eyes, two lamps. One beam has to pass through two eyes. Which two sit side by side in a straight line?",
		"Feed the middle pair from the lamp beside them by way of the two mirrors on the east wall. The third eye belongs to the far west lamp."])
	level.sign_at(at(Vector2i(10, 3), 2.8), "THREE EYES OPEN THE INTERLOCK", Color("ffc52f"), 28)
	level.lamp(at(Vector2i(10, 2), 3.2), 1.0, Color("ffc97a"), false, 7.0)
	spawn_crawlers(NESTS)
	secret("lamp", Vector2i(10, 7), "Ward Ledger", "A night ledger. 'Lamps stay lit for the sleepers. M.B. says they are not sleepers, they are waiting.'", [
		["Morrow", "Waiting for what?"]])
	_update(true)
	if solved():
		_quiet()

func _adjacent(c: Vector2i) -> bool:
	var d := player_cell() - c
	return not solved() and absi(d.x) + absi(d.y) == 1

func turn(i: int) -> void:
	lamps[i] = (lamps[i] + 1) % 4
	Game.flags["lamp_dirs"] = lamps.duplicate()
	Sfx.play("valve", -6.0)
	_update(false)

func flip(i: int) -> void:
	mirrors[i] = 1 - mirrors[i]
	Game.flags["lamp_mirrors"] = mirrors.duplicate()
	Sfx.play("clank", -8.0)
	_update(false)

func _update(instant: bool) -> void:
	lit = Rules.lit(lamps, mirrors)
	for i in _lamp_nodes.size():
		# DIRS run clockwise from north; the head's nose points to -Z at zero.
		var yaw: float = -PI / 2.0 * lamps[i]
		if instant:
			_lamp_nodes[i].rotation.y = yaw
		else:
			create_tween().tween_property(_lamp_nodes[i], "rotation:y", lerp_angle(_lamp_nodes[i].rotation.y, yaw, 1.0), 0.25)
	for i in _mirror_nodes.size():
		var yaw := PI / 4.0 if mirrors[i] == 0 else -PI / 4.0
		_mirror_nodes[i].rotation.y = yaw
	for child in _beams.get_children():
		child.queue_free()
	var beam_mat := M.flat(Color(1.0, 0.93, 0.6, 0.55), 1.0, 0.0, 2.2)
	var floor_mat := M.flat(Color(1.0, 0.88, 0.5, 0.3), 1.0, 0.0, 0.9)
	var traced := Rules.trace(lamps, mirrors)
	for i in traced.size():
		var from: Vector2i = Rules.LAMPS[i]
		for c: Vector2i in traced[i]:
			var a := at(from, 1.2)
			var b := at(c, 1.2)
			var size := Vector3(absf(b.x - a.x) + 0.09, 0.09, absf(b.z - a.z) + 0.09)
			M.box(_beams, size, beam_mat, (a + b) / 2.0)
			if Rules.open_cell(c):
				M.box(_beams, Vector3(1.8, 0.02, 1.8), floor_mat, at(c, 0.03))
			from = c
	var n := 0
	for i in Rules.EYES.size():
		var on: bool = lit.has(Rules.EYES[i])
		n += 1 if on else 0
		_eye_balls[i].material_override = M.flat(Color("6dff9a"), 0.2, 0.0, 4.0) if on else M.flat(Color("40302a"), 0.2, 0.3)
	if not instant and n != _count and not solved():
		Sfx.play("ui" if n < _count else "stamp", -4.0)
		UI.toast("Light-eyes open: %d of 3" % n)
	_count = n
	if n == 3 and not solved() and not instant:
		_quiet()
		finish([
			["Morrow", "All three looking at the light. Everything else looking at the floor."],
			["Vale", "We built the ward so the memories would never be left in the dark."],
			["Morrow", "Somebody turned the lamps away."]])

func _quiet() -> void:
	for c in crawlers:
		c["rig"].visible = false

func _physics_process(delta: float) -> void:
	if solved() or level.player == null or UI.directing():
		return
	var p: Vector3 = level.player.global_position
	var pc := player_cell()
	var inside := pc.x >= 0 and pc.y >= 0 and pc.x < Rules.W and pc.y < Rules.H
	# A moment to read the room on first stepping in.
	_grace = _grace + delta if inside else 0.0
	tick_crawlers(delta, lit, inside and _grace > 2.5, inside, pc, Rules.open_cell)
