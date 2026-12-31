extends "res://scripts/levels/annex/Room.gd"
## Chapter 2 wing, "The Float Works". Shove ballast crates into moving water and use what the
## water does with them: ride it, stop it with a sluice bar, or stop one crate with another.

const Rules := preload("res://scripts/levels/annex/FloatRules.gd")
const TITLE := "THE FLOAT WORKS"

var crates: Array = []      # Vector2i
var bars := [false, false]
var _nodes: Array = []
var _blocks := {}           # cell -> barrier shape
var _bar_nodes: Array = []
var _crate_uses: Array = []
var busy := 0.0

static func map_rows() -> Array:
	var out: Array = []
	for row in Rules.MAP:
		out.append(row)
	return out

func build() -> void:
	_load()
	var iron := M.flat(Color("2d3033"), 0.45, 0.8)
	var wood := M.surface("plank", Color("8a6030"), Color("5a3c20"), 0.5, {"grime": 0.4})
	# Deep water blocks Morrow everywhere a crate is not.
	for y in Rules.H:
		for x in Rules.W:
			var c := Vector2i(x, y)
			if Rules.water(c):
				_blocks[c] = blocker(c, 2.0)
				level.astar.set_point_solid(origin + c, true)
				if y % 2 == 0:
					var a: Vector3 = at(c)
					level._arrow(a, Vector3(0, 0, Rules.FLOW[x]))
	for i in crates.size():
		var n := M.node(self)
		M.box(n, Vector3(1.8, 0.9, 1.8), wood)
		for h in [-0.3, 0.3]:
			M.box(n, Vector3(1.86, 0.1, 1.86), iron, Vector3(0, h, 0))
		# A painted hazard frame so a crate never reads as a patch of floor.
		var paint := M.flat(Color("e8a21c"), 0.5, 0.2, 0.6)
		for side in [-0.78, 0.78]:
			M.box(n, Vector3(0.16, 0.03, 1.72), paint, Vector3(side, 0.46, 0))
			M.box(n, Vector3(1.4, 0.03, 0.16), paint, Vector3(0, 0.46, side))
		n.set_meta("shape", blocker(crates[i], 1.8))
		_nodes.append(n)
		_crate_uses.append(device("crate%d" % i, Vector3.ZERO, "Shove the ballast crate", shove.bind(i),
			func(): return can_shove(i), 2.3))
	for k in 2:
		var bar := M.node(self, at(Rules.BARS[k]))
		# The bar sits on the upstream face of the cell it protects.
		var face := -float(Rules.FLOW[Rules.BARS[k].x]) * 0.95
		for x in [-0.6, 0.0, 0.6]:
			M.cyl(bar, 0.07, 1.4, M.flat(Color("c7352b"), 0.35, 0.5, 0.5), Vector3(x, 0.0, face))
		M.box(bar, Vector3(2.0, 0.14, 0.14), iron, Vector3(0, 0.75, face))
		_bar_nodes.append(bar)
		var lp := at(Rules.LEVERS[k])
		level.lever("bar%d" % k, lp, "Throw sluice bar %s" % ["A", "B"][k], func(): toggle(k),
			{"cond": func(): return not solved() and not _riding(), "radius": 1.6})
		level.sign_at(lp + Vector3(0, 1.8, 0), "BAR " + ["A", "B"][k], Color("ff8a70"), 30)
		level.sign_at(at(Rules.BARS[k], 2.0), ["A", "B"][k], Color("ff8a70"), 44)
	level.lever("float_reset", at(Rules.RESET), "Recall the crates (restart this puzzle)", reset,
		{"cond": func(): return not solved() and not _riding(), "radius": 2.3, "hold": 0.8})
	level.sign_at(at(Rules.RESET, 1.8), "CRATE RECALL", Color("ddd9c9"), 24)
	radio(Vector2i(1, 1), [
		"Ballast crates float, and whatever floats goes where the water goes. It only stops when something stops it.",
		"Your only door through that wall is level with one bar. The bar stops a crate. Further on there's no bar there, so what else can stop a crate?",
		"Bar A up first, then shove the west crate into the near channel. On the far channel, the first crate you send becomes the stopper for the second."])
	winch(Rules.GOAL, "Throw the interlock", func(): return true, [
		["Morrow", "Built a bridge out of rubbish and bad current. That's the job, really."],
		["Dot", "Lift interlock just cleared. Water has a way. Today it was yours."]])
	secret("float", Rules.SECRET, "Foreman's Tin", "A pay slip for M. BELL, Float Works, night rate. Pencilled on the back: 'Taught the new lad to let the water do the carrying.'", [
		["Morrow", "My handwriting. I don't remember writing it."]])
	level.lamp(at(Vector2i(1, 4), 3.4), 1.8, Color("ffc97a"), false, 11.0)
	level.lamp(at(Vector2i(5, 4), 3.4), 1.8, Color("9fe8ff"), false, 11.0)
	level.lamp(at(Vector2i(9, 4), 3.4), 1.8, Color("ffc97a"), false, 11.0)
	_place(true)

func _load() -> void:
	var saved: Array = Game.flags.get("float_crates", [])
	crates = []
	for i in Rules.CRATES.size():
		crates.append(Vector2i(int(saved[i * 2]), int(saved[i * 2 + 1])) if saved.size() == Rules.CRATES.size() * 2 else Rules.CRATES[i])
	var b: Array = Game.flags.get("float_bars", [false, false])
	bars = [bool(b[0]), bool(b[1])]

func _store() -> void:
	var flat: Array = []
	for c: Vector2i in crates:
		flat.append_array([c.x, c.y])
	Game.flags["float_crates"] = flat
	Game.flags["float_bars"] = bars.duplicate()

func _riding() -> bool:
	return player_cell() in crates and Rules.water(player_cell())

func can_shove(i: int) -> bool:
	return not solved() and busy <= 0.0 and Rules.can_push(player_cell(), crates, bars, i)

func shove(i: int) -> void:
	if not can_shove(i):
		return
	var p := player_cell()
	var target: Vector2i = 2 * crates[i] - p
	var into_water := Rules.water(target)
	crates = Rules.push(p, crates, bars, i)
	_store()
	Sfx.play("splash" if into_water else "drag")
	Game.make_noise(at(crates[i]), 8.0)
	if into_water:
		level.water_fx.splash(at(target, -0.05), 2.5)
	_place(false, i, target)

func toggle(k: int) -> void:
	bars[k] = not bars[k]
	crates = Rules.release(crates, bars)
	_store()
	Sfx.play("gate", -6.0)
	UI.toast(Loc.translate("Sluice bar %s %s.") % [["A", "B"][k], Loc.translate("raised" if bars[k] else "lowered")])
	_place(false)

func reset() -> void:
	crates = Rules.CRATES.duplicate()
	bars = [false, false]
	_store()
	Sfx.play("surge")
	level.main.fade_blink()
	_place(true)

## Moves the visuals and colliders to match the rules. Floating crates sit flush with the floor.
func _place(instant: bool, pushed := -1, entry := Vector2i.ZERO) -> void:
	level.decks.clear()
	for c in _blocks:
		_blocks[c].set_deferred("disabled", c in crates)
	for i in crates.size():
		var c: Vector2i = crates[i]
		var floating := Rules.water(c)
		var target := at(c, -0.42 if floating else 0.45)
		var shape: CollisionShape3D = _nodes[i].get_meta("shape")
		shape.set_deferred("disabled", floating)
		shape.position = at(c, 1.0)
		if floating:
			level.decks[origin + c] = true
		_crate_uses[i].position = at(c, 0.9)
		if instant or _nodes[i].position.distance_to(target) < 0.05:
			_nodes[i].position = target
			continue
		var tw := create_tween()
		var time := 0.35
		if i == pushed and floating:
			tw.tween_property(_nodes[i], "position", at(entry, -0.42), 0.35)
			time = 0.3 * absf(c.y - entry.y) + 0.05
		elif floating:
			time = 0.3 * _nodes[i].position.distance_to(target) / 2.0 + 0.1
		tw.tween_property(_nodes[i], "position", target, time)
		busy = maxf(busy, time + 0.4)
	for k in 2:
		var y := 0.1 if bars[k] else -1.3
		if instant:
			_bar_nodes[k].position.y = y
		else:
			create_tween().tween_property(_bar_nodes[k], "position:y", y, 0.5)

func _physics_process(delta: float) -> void:
	busy = maxf(0.0, busy - delta)
	# While a crate is still drifting it is not yet a deck.
	if busy > 0.0:
		for i in crates.size():
			var c: Vector2i = crates[i]
			if Rules.water(c):
				_blocks[c].disabled = _nodes[i].position.distance_to(at(c, -0.42)) < 0.3
