extends "res://scripts/levels/annex/Room.gd"
## Chapter 5 wing, "The Echo Archive". The drowned recorders keep whatever you do, and play it back.
## Three lessons: an echo can hold a plate; an echo keeps your timing; two echoes can help each other.

const TITLE := "THE ECHO ARCHIVE"
const LIMIT := 25.0
const MAP := [
	"....................",
	"....................",
	"....................",
	"....................",
	"####.###############",
	"......#..#.#...#....",
	"......#..#.#...#....",
	"....................",
	"......#..#.....#....",
	"......#..#.....#....",
]
## Gates: cell, the plates that must all be held, and whether walking through jams it open.
const GATES := {
	"g1": {"cell": Vector2i(4, 4), "needs": ["p1"], "latch": true},
	"g2": {"cell": Vector2i(6, 7), "needs": ["p2"], "latch": false},
	"g3": {"cell": Vector2i(9, 7), "needs": ["p3"], "latch": true},
	"g4": {"cell": Vector2i(10, 6), "needs": ["p5"], "latch": false},
	"g5": {"cell": Vector2i(15, 7), "needs": ["p4", "p5"], "latch": true},
}
const PLATES := {"p1": Vector2i(18, 1), "p2": Vector2i(0, 9), "p3": Vector2i(5, 5), "p4": Vector2i(10, 5), "p5": Vector2i(14, 9), "p6": EYE_PLATE}
const COLOURS := {"p1": Color("ffc52f"), "p2": Color("ff7a4a"), "p3": Color("8dff9a"), "p4": Color("7ab8ff"), "p5": Color("d58cff"), "p6": Color("fff2c0")}
## id: recorder cell and how many echoes it can hold.
const RECORDERS := {"r1": [Vector2i(8, 2), 1], "r2": [Vector2i(2, 6), 1], "r3": [Vector2i(12, 8), 2]}
const RECALL := Vector2i(8, 5)
## The last hall: a floodlight that burns only while something stands on the white plate next door.
const EYE_PLATE := Vector2i(14, 5)
const BEAM := [Vector2i(19, 7), Vector2i(18, 7), Vector2i(17, 7), Vector2i(16, 7)]
const NESTS := [Vector2i(19, 5), Vector2i(16, 9)]

var recording := ""          # recorder id while Morrow is being recorded
var owner_id := ""           # recorder the current echoes belong to
var tape: Array = []         # [position, yaw] per physics frame
var echoes: Array = []       # {tape, rig}
var frame := 0
var held := {}
var _gates := {}
var _plate_nodes := {}
var _stop_use: Node3D
var _left := 0.0
var lit := {}
var _beam: Node3D
var _grace := 0.0

static func map_rows() -> Array:
	return MAP.duplicate()

func build() -> void:
	var iron := M.flat(Color("2d3033"), 0.45, 0.8)
	for id in GATES:
		var spec: Dictionary = GATES[id]
		var c: Vector2i = spec["cell"]
		var across: bool = not (level.cell(origin.x + c.x, origin.y + c.y - 1) == "#" and level.cell(origin.x + c.x, origin.y + c.y + 1) == "#")
		var n := M.node(self, at(c))
		n.rotation.y = 0.0 if across else PI / 2.0
		for i in 7:
			M.cyl(n, 0.05, 3.0, iron, Vector3(-0.84 + i * 0.28, 1.5, 0))
		var lamps: Array = []
		for k in spec["needs"].size():
			var col: Color = COLOURS[spec["needs"][k]]
			M.box(n, Vector3(2.0, 0.14, 0.14), M.flat(col, 0.3, 0.4, 1.2), Vector3(0, 2.2 + k * 0.3, 0))
			# A sill in the same colour stays on the floor when the gate lifts.
			var off: float = 0.5 * (k - (spec["needs"].size() - 1) / 2.0)
			M.box(self, Vector3(1.9, 0.03, 0.3) if across else Vector3(0.3, 0.03, 1.9), M.flat(col, 0.3, 0.4, 1.0),
				at(c, 0.02) + (Vector3(0, 0, off) if across else Vector3(off, 0, 0)))
		var shape: CollisionShape3D = level._collider(level.world_body, at(c, 1.6), Vector3(2.0, 3.2, 0.3) if across else Vector3(0.3, 3.2, 2.0))
		_gates[id] = {"node": n, "shape": shape, "open": false, "spec": spec, "cell": c}
	for id in PLATES:
		var col: Color = COLOURS[id]
		floor_mark(PLATES[id], Color("2d3033"), 1.5, 0.015)
		_plate_nodes[id] = M.box(self, Vector3(1.1, 0.09, 1.1), M.flat(col, 0.3, 0.6, 0.5), at(PLATES[id], 0.06))
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 0.7
		l.omni_range = 3.0
		l.position = at(PLATES[id], 1.0)
		add_child(l)
	for id in RECORDERS:
		var p := at(RECORDERS[id][0])
		M.cyl(self, 0.42, 0.9, iron, p + Vector3(0, 0.45, 0))
		M.cyl(self, 0.32, 0.08, M.flat(Color("3fe0c8"), 0.2, 0.4, 1.8), p + Vector3(0, 0.95, 0))
		M.ring(self, 0.16, 0.22, M.flat(Color("b88a3a"), 0.3, 0.9), p + Vector3(0, 1.02, 0))
		level._collider(level.barrier_body, p + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8))
		level.sign_at(p + Vector3(0, 1.8, 0), "RECORDER" if RECORDERS[id][1] == 1 else "TWIN RECORDER", Color("3fe0c8"), 28)
		device(id, p, _record_prompt.bind(id), record.bind(id), func(): return recording == "" and not solved(), 2.3)
	_stop_use = device("stop_echo", Vector3(0, -50, 0), "Stop recording (leave the echo here)", stop, func(): return recording != "", 1.0)
	level.lever("echo_recall", at(RECALL), "Recall: silence the echoes and return to the recorder", func():
		clear()
		level.main.fade_blink()
		level.player.teleport(at(RECORDERS["r2"][0]) + Vector3(0, 0, 1.4), PI), {"cond": func(): return not Game.has("echo_g3"), "radius": 2.3})
	level.sign_at(at(RECALL, 1.8), "RECALL", Color("ddd9c9"), 24)
	level.sign_at(at(Vector2i(6, 4), 2.6), "A MEMORY STANDS AS WELL AS YOU DO", Color("3fe0c8"), 30)
	level.sign_at(at(Vector2i(2, 9), 2.6), "IT KEEPS YOUR PAUSES TOO", Color("3fe0c8"), 30)
	level.sign_at(at(Vector2i(13, 7), 3.0), "NOBODY OPENS THIS ALONE", Color("3fe0c8"), 30)
	radio(Vector2i(10, 0), [
		"That door wants weight on the yellow plate, and you can't be in two places. The recorder thinks otherwise.",
		"An echo repeats your timing exactly. In the second hall it must stand on orange long enough for you to get through, then walk to green by itself.",
		"Twin recorder: first echo goes to violet and stays. While it replays, violet holds the small gate, so record a second walk in to blue.",
		"Last hall: the doors are jammed open now, so your echoes are free for other work. Leave one on the white plate and the lamp will keep the clickers off the winch."])
	_beam = M.node(self)
	M.box(_beam, Vector3(7.6, 0.08, 0.08), M.flat(Color(1.0, 0.93, 0.6, 0.6), 1.0, 0.0, 2.2), (at(BEAM[0], 2.3) + at(BEAM[-1], 2.3)) / 2.0)
	for c in BEAM:
		M.box(_beam, Vector3(1.8, 0.02, 1.8), M.flat(Color(1.0, 0.88, 0.5, 0.3), 1.0, 0.0, 0.9), at(c, 0.03))
	_beam.visible = false
	M.ball(self, 0.28, M.flat(Color("fff2b0"), 0.2, 0.0, 1.5), at(BEAM[0], 2.3) + Vector3(0.7, 0, 0))
	level.sign_at(at(Vector2i(17, 5), 3.0), "THE INTERLOCK ONLY READS IN LIGHT\nWHITE PLATE, NEXT DOOR, FEEDS THE LAMP", Color("fff2c0"), 26)
	spawn_crawlers(NESTS)
	if solved():
		for c in crawlers:
			c["rig"].visible = false
	winch(Vector2i(18, 7), "Release the archive cores", func(): return Game.has("echo_g5") and held.get("p6", false), [
		["Morrow", "Three of me down here, and I was the slow one."],
		["Undertone", "You always came back for yourself. Never for us."],
		["Dot", "Console's listening, Morrow. Come on up."]])
	secret("echo", Vector2i(19, 9), "Elly's Recording", "A girl counting to ten, then: 'You stand there, and I'll be you, and you can go.' A man laughs. It is Morrow's laugh.", [
		["Elly", "You stand there, and I'll be you, and you can go."], ["Morrow", "...She was teaching me this."]])
	for c in [Vector2i(4, 1), Vector2i(15, 1), Vector2i(2, 7), Vector2i(8, 7), Vector2i(12, 7), Vector2i(18, 6)]:
		level.lamp(at(c, 3.4), 1.3, Color("7fd8d0"), false, 10.0)
	for id in GATES:
		if Game.has("echo_" + id):
			_set_gate(id, true, true)

func _record_prompt(id: String) -> String:
	if owner_id == id and echoes.size() >= RECORDERS[id][1]:
		return "Erase and record again"
	if owner_id == id and echoes.size() > 0:
		return "Record a second echo"
	return "Record yourself"

func record(id: String) -> void:
	if recording != "" or solved():
		return
	if owner_id != id or echoes.size() >= RECORDERS[id][1]:
		clear()
	owner_id = id
	recording = id
	tape = []
	_left = LIMIT
	frame = 0
	Sfx.play("radio")
	UI.toast("Recording. Walk it through, then press interact to leave the echo there.")

func stop() -> void:
	if recording == "":
		return
	var id := recording
	recording = ""
	_stop_use.position = Vector3(0, -50, 0)
	if tape.size() > 0:
		var rig: Node3D = Rig.make("morrow")
		add_child(rig)
		_ghostly(rig)
		rig.position = tape[0][0]
		echoes.append({"tape": tape.duplicate(), "rig": rig})
	tape = []
	frame = 0
	level.main.fade_blink()
	level.player.teleport(at(RECORDERS[id][0]) + Vector3(0, 0, 1.4), level.player.yaw)
	Sfx.play("whisper")
	UI.toast("The echo begins again from the recorder.")

func clear() -> void:
	for e in echoes:
		e["rig"].queue_free()
	echoes = []
	recording = ""
	owner_id = ""
	tape = []
	if _stop_use:
		_stop_use.position = Vector3(0, -50, 0)

func _ghostly(n: Node) -> void:
	if n is MeshInstance3D:
		n.material_override = M.flat(Color(0.3, 0.95, 0.85, 0.42), 0.3, 0.0, 1.1)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_ghostly(c)

func _set_gate(id: String, open: bool, instant := false) -> void:
	var g: Dictionary = _gates[id]
	if g["open"] == open:
		return
	g["open"] = open
	g["shape"].set_deferred("disabled", open)
	var y := 3.1 if open else 0.0
	if instant:
		g["node"].position.y = y
	else:
		create_tween().tween_property(g["node"], "position:y", y, 0.45)
		Sfx.play_at(level, at(g["cell"], 1.0), "clank", 2.0)

func gate_open(id: String) -> bool:
	return _gates[id]["open"]

func _physics_process(delta: float) -> void:
	if level.player == null or UI.directing():
		return
	var p: Vector3 = level.player.global_position
	if recording != "":
		tape.append([p, level.player.rig.rotation.y])
		_stop_use.position = p
		_left -= delta
		if int(_left * 2.0) != int((_left + delta) * 2.0):
			UI.toast("RECORDING  %ds" % ceili(_left))
		if _left <= 0.0:
			stop()
			return
	var people: Array = [p]
	for e in echoes:
		var t: Array = e["tape"]
		var i := mini(frame, t.size() - 1)
		var rig: Node3D = e["rig"]
		var next: Vector3 = t[i][0]
		rig.speed = Vector2(next.x - rig.position.x, next.z - rig.position.z).length() / maxf(delta, 0.001) if frame < t.size() else 0.0
		rig.position = next
		rig.rotation.y = t[i][1]
		people.append(next)
	frame += 1
	for id in PLATES:
		var plate := at(PLATES[id])
		var on := people.any(func(q: Vector3): return Vector2(q.x - plate.x, q.z - plate.z).length() < 0.85)
		if on != held.get(id, false):
			held[id] = on
			_plate_nodes[id].position.y = 0.02 if on else 0.06
			Sfx.play_at(level, plate, "stamp", -2.0)
	var pc := player_cell()
	var powered: bool = held.get("p6", false)
	_beam.visible = powered
	lit.clear()
	if powered:
		for c in BEAM:
			lit[c] = true
	if not solved():
		var in_hall := pc.x >= 16 and pc.x < 20 and pc.y >= 5 and pc.y < 10
		_grace = _grace + delta if in_hall else 0.0
		tick_crawlers(delta, lit, _grace > 2.0, in_hall, pc,
			func(c: Vector2i): return c.x >= 16 and c.x < 20 and c.y >= 5 and c.y < 10)
	else:
		for c in crawlers:
			c["rig"].visible = false
	for id in _gates:
		var g: Dictionary = _gates[id]
		var spec: Dictionary = g["spec"]
		if Game.has("echo_" + id):
			continue
		var want: bool = spec["needs"].all(func(k): return held.get(k, false))
		var through: bool = pc == g["cell"]
		if through and g["open"] and spec["latch"] and recording == "":
			Game.set_flag("echo_" + id)
			UI.toast("The gate jams open behind him.")
			level.main.checkpoint()
			continue
		# A gate never closes on Morrow.
		_set_gate(id, want or (through and g["open"]))
