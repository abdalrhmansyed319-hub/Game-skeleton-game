extends Node3D
## Base for the three designed side wings. A room owns a local cell map inside the chapter grid.
## Each subclass supplies MAP via map_rows(), builds its devices in build() and keeps all progress
## in Game.flags so that checkpoints and saves restore it exactly.

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")
const Rig := preload("res://scripts/actors/Rig.gd")
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var level
var origin := Vector2i.ZERO
var _hint := 0
var crawlers: Array = []   # {rig, home, cool, path, repath}: clickers that shun light

func flag() -> String:
	return "wing_" + str(level.id)

func solved() -> bool:
	return Game.has(flag())

## World position of the centre of a local cell.
func at(c: Vector2i, y := 0.0) -> Vector3:
	return level.to_world(origin + c, y)

func local_cell(p: Vector3) -> Vector2i:
	return level.to_cell(p) - origin

func player_cell() -> Vector2i:
	return local_cell(level.player.global_position)

func build() -> void:
	pass

## A solid box on the body-barrier layer: stops Morrow, never the camera.
func blocker(c: Vector2i, size := 1.9) -> CollisionShape3D:
	return level._collider(level.barrier_body, at(c, 1.0), Vector3(size, 2.0, size))

func device(iid: String, p: Vector3, prompt, cb: Callable, cond := Callable(), radius := 2.3, hold := 0.0) -> Node3D:
	return level.interact(iid, p, prompt, cb, {"cond": cond, "radius": radius, "hold": hold})

## A field radio. Three hints: what to notice, how the parts relate, then the first move.
## They are never volunteered, so players who want to work it out are left alone.
func radio(c: Vector2i, hints: Array) -> void:
	var p := at(c)
	M.box(self, Vector3(0.36, 0.5, 0.22), M.flat(Color("1f4d44"), 0.4, 0.5), p + Vector3(0, 1.05, 0))
	M.cyl(self, 0.05, 0.8, M.flat(Color("2d3033"), 0.45, 0.8), p + Vector3(0, 0.4, 0))
	M.ball(self, 0.04, M.flat(Color("7dffb0"), 0.3, 0.0, 3.0), p + Vector3(0.1, 1.36, 0))
	level.sign_at(p + Vector3(0, 1.75, 0), "RADIO", Color("9bd68a"), 24)
	device("hint_" + str(level.id), p, "Ask Dot for a hint", func():
		Sfx.play("radio", -6.0)
		UI.clear_dialogue()
		UI.say([["Dot", hints[mini(_hint, hints.size() - 1)]]])
		_hint += 1, func(): return not solved(), 1.7)

## A winch that finishes the room.
func winch(c: Vector2i, prompt: String, cond: Callable, lines: Array) -> void:
	var p := at(c)
	var wheel := M.node(self, p + Vector3(0, 1.0, 0))
	Models.piece(wheel, "valve_handle", Vector3.ZERO, 0.0, Vector3.ONE * 1.5)
	M.cyl(self, 0.08, 1.0, M.flat(Color("2d3033"), 0.45, 0.8), p + Vector3(0, 0.5, 0))
	level.sign_at(p + Vector3(0, 1.9, 0), "INTERLOCK", Color("ffc52f"), 28)
	device("winch_" + str(level.id), p, prompt, func():
		create_tween().tween_property(wheel, "rotation:z", TAU * 2.0, 1.2)
		finish(lines), func(): return not solved() and bool(cond.call()), 2.3, 0.8)

func finish(lines: Array) -> void:
	Game.add_parts(4)
	Sfx.play("solve")
	UI.toast("Wing secured. +4 brass fittings. The route onward is released.")
	level.stage(flag())
	UI.say(lines)

## Optional keepsake: a story echo and some fittings for going further than required.
func secret(iid: String, c: Vector2i, title: String, text: String, lines: Array) -> void:
	var key := "secret_" + iid
	if Game.has(key):
		return
	var p := at(c)
	var n := M.node(self, p + Vector3(0, 0.45, 0))
	M.box(n, Vector3(0.34, 0.2, 0.24), M.flat(Color("b88a3a"), 0.3, 0.9, 0.4))
	var glow := OmniLight3D.new()
	glow.light_color = Color("7ffff0")
	glow.light_energy = 0.7
	glow.omni_range = 2.2
	n.add_child(glow)
	device(key, p, "Open the forgotten tin", func():
		Game.set_flag(key)
		Game.add_echo(title, text)
		Game.add_parts(6)
		Sfx.play("pickup")
		n.queue_free()
		UI.toast("Secret found. +6 brass fittings. Added to the journal.")
		UI.say(lines), func(): return not Game.has(key), 1.7)

## A plain low marker plate on the floor.
func floor_mark(c: Vector2i, color: Color, size := 1.3, y := 0.02) -> MeshInstance3D:
	return M.box(self, Vector3(size, 0.04, size), M.flat(color, 0.3, 0.5, 0.6), at(c, y))

# ------------------------------------------------------------ clickers
func spawn_crawlers(nests: Array) -> void:
	for n: Vector2i in nests:
		var rig: Node3D = Rig.make("knuckler")
		add_child(rig)
		rig.position = at(n)
		crawlers.append({"rig": rig, "home": n, "cool": 0.0, "path": [], "repath": 0.0})

## They hunt through unlit cells, scatter when light falls on them and go home when Morrow leaves.
func tick_crawlers(delta: float, lit: Dictionary, hunting: bool, inside: bool, pc: Vector2i, open: Callable) -> void:
	var p: Vector3 = level.player.global_position
	var speed: float = [1.2, 1.7, 2.2][Game.difficulty]
	for c in crawlers:
		var rig: Node3D = c["rig"]
		c["cool"] = maxf(0.0, c["cool"] - delta)
		c["repath"] -= delta
		var here := local_cell(rig.position)
		var caught: bool = lit.has(here)
		var goal: Vector3 = rig.position
		var s := speed
		if caught:
			# Scuttle for the nearest dark cell.
			var path := _path(here, func(x: Vector2i): return not lit.has(x), lit, false, open)
			goal = at(path[0]) if not path.is_empty() else at(c["home"])
			s = 3.2
		elif hunting and c["cool"] <= 0.0:
			if c["repath"] <= 0.0:
				c["repath"] = 0.3
				c["path"] = _path(here, func(x: Vector2i): return x == pc, lit, true, open)
			if here == pc and not lit.has(pc):
				goal = Vector3(p.x, 0, p.z)
			elif not c["path"].is_empty():
				if Vector2(at(c["path"][0]).x - rig.position.x, at(c["path"][0]).z - rig.position.z).length() < 0.2:
					c["path"].pop_front()
				if not c["path"].is_empty():
					goal = at(c["path"][0])
		else:
			var back := _path(here, func(x: Vector2i): return x == c["home"], lit, true, open)
			if not back.is_empty():
				goal = at(back[0])
		var move := goal - rig.position
		move.y = 0
		var moving := move.length() > 0.08
		rig.speed = s if moving else 0.0
		if moving:
			rig.position += move.normalized() * minf(s * delta, move.length())
			rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-move.x, -move.z), minf(1.0, delta * 8.0))
		var d := Vector2(p.x - rig.position.x, p.z - rig.position.z).length()
		if inside and d < 0.75 and c["cool"] <= 0.0 and not lit.has(pc) and not caught:
			c["cool"] = 4.0
			Game.death_cause = "dark"
			level.player.hurt(1, rig.position)
		if randf() < delta * 0.4 and d < 12.0:
			Sfx.play_at(level, rig.position + Vector3.UP * 0.3, "clicks", 0.0, 16.0)

## Breadth-first over open cells; returns the steps after `from` to the first cell that satisfies done.
func _path(from: Vector2i, done: Callable, lit: Dictionary, dark_only: bool, open: Callable) -> Array:
	var prev := {from: from}
	var queue: Array = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if done.call(c):
			var out: Array = []
			while c != from:
				out.push_front(c)
				c = prev[c]
			return out
		for d in DIRS:
			var n: Vector2i = c + d
			if not prev.has(n) and open.call(n) and not (dark_only and lit.has(n)):
				prev[n] = c
				queue.append(n)
	return []
