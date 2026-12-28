extends Node
## Pip as exploration's guide: he runs ahead to lost things (keepsakes, unread scenes) and
## waits by them, along walkable routes only, never further than a short leash from Morrow.
## No map markers; the player chooses whether to follow. Petting him asks him to look further.

const SNIFF := 16.0      # walking distance at which he notices something unasked
const LEASH := 7.0       # how far ahead he will run before waiting
const SPEED := 5.2       # a little faster than Morrow's run
const ASKED := 20.0      # seconds a petted Pip keeps searching the whole district
const SQUEAK := 7.0
const CALLS := 3           # then he waits quietly; an ignored find must not nag

var level
var target := ""         # id of the lost thing he is leading to
var asked := 0.0
var _goal := Vector3.ZERO
var _repath := 0.0
var _squeak := 0.0
var calls := 0           # times he has called from the current find
var _path: Array = []

## id -> position of everything in this district still waiting to be found.
func lost_things() -> Dictionary:
	var out := {}
	for cid in level.collect_nodes:
		out[cid] = level.collect_nodes[cid].global_position
	for i in level.interacts:
		if i.id.begins_with("scene_") and not Game.has(i.id):
			out[i.id] = i.global_position
	return out

## Walkable route as [length, points]; empty when a wall, gate or drop is really in the way.
func route(from: Vector3, to: Vector3) -> Array:
	var points: Array = level.find_path(from, to)
	if points.is_empty():
		return []
	var end: Vector3 = points[-1]
	if Vector2(end.x - to.x, end.z - to.z).length() > 2.2:
		return []
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
	return [length, points]

func _threatened() -> bool:
	for e in level.enemies:
		if e.hunting():
			return true
	return false

func _nearest(from: Vector3, limit: float) -> Array:   # [id, position, length]
	var best: Array = []
	var current: Array = []
	var things := lost_things()
	for id in things:
		var r := route(from, things[id])
		if r.is_empty() or r[0] > limit:
			continue
		if id == target:
			current = [id, things[id], r[0]]
		if best.is_empty() or r[0] < best[2]:
			best = [id, things[id], r[0]]
	# Stick with what he is already leading to unless something is clearly closer.
	if not current.is_empty() and current[2] <= best[2] + 3.0:
		return current
	return best

func _choose() -> void:
	if _threatened():
		target = ""
		return
	var found := _nearest(level.player.global_position, INF if asked > 0.0 else SNIFF)
	if found.is_empty():
		target = ""
		return
	_goal = found[1]
	if found[0] == target:
		return
	target = found[0]
	calls = 0
	_squeak = 1.0
	_call_out("Pip squeaks and scurries off: something lost this way")
	if not Game.has("pip_led"):
		Game.set_flag("pip_led")
		UI.toast("Pip has found something. Follow him - or pet him to make him look further.", 5.0)

func _call_out(text: String) -> void:
	Sfx.play_at(level, level.pip.global_position, "squeak", 6.0, 40.0)
	UI.caption(text)

## Petting: search the whole district for a while, or say why there is nothing to lead to.
func ask() -> void:
	Sfx.play("squeak")
	if _threatened():
		UI.caption("Pip flattens himself: not now")
		return
	if not _nearest(level.player.global_position, INF).is_empty():
		asked = ASKED
		calls = 0
		_repath = 0.0
		UI.caption("Pip squeaks happily and starts sniffing")
	elif lost_things().is_empty():
		UI.caption("Pip squeaks happily: nothing left lost here")
	else:
		UI.caption("Pip sniffs at the walls: something is past a way that is still shut")

func _process(delta: float) -> void:
	var pip: Node3D = level.pip
	var player = level.player
	if pip == null or player == null or UI.directing():
		return
	asked = maxf(0.0, asked - delta)
	var pp: Vector3 = player.global_position
	_repath -= delta
	if _repath <= 0.0:
		_repath = 0.5
		_choose()
		_path = []
		var to: Vector3 = _goal if target != "" else pp - player.facing() * 1.3 + player.facing().cross(Vector3.UP) * 0.8
		if not level.walkable(level.to_cell(to)):
			to = pp
		var r := route(pip.position, to)
		if not r.is_empty():
			_path = r[1]
			_path.pop_front()
			if _path.is_empty():
				_path = [to]
			else:
				_path[-1] = to
	# Left far behind (a ladder, a lift, a reload): he finds his own way through the pipes.
	if pip.position.distance_to(pp) > 22.0:
		pip.position = Vector3(pp.x, 0.05, pp.z) - player.facing() * 1.0
		_path = []
	var waiting := false
	if target != "":
		var there := Vector2(pip.position.x - _goal.x, pip.position.z - _goal.z).length() < 0.9
		var ahead: bool = pip.position.distance_to(pp) > LEASH and pp.distance_to(_goal) > pip.position.distance_to(_goal)
		waiting = there or ahead
		_squeak -= delta
		if there and _squeak <= 0.0 and calls < CALLS:
			calls += 1
			_squeak = SQUEAK * calls
			_call_out("Pip squeaks: it's here")
	else:
		waiting = pip.position.distance_to(pp) < 2.2
	if waiting:
		_face(pip, pp - pip.position, delta)
	elif not _path.is_empty():
		var step := Vector3(_path[0].x, 0.05, _path[0].z)
		_face(pip, step - pip.position, delta)
		pip.position = pip.position.move_toward(step, SPEED * delta)
		if pip.position.distance_to(step) < 0.12:
			_path.pop_front()
	var prompt = level.find_interact("pip")
	if prompt:
		prompt.position = pip.position

func _face(pip: Node3D, d: Vector3, delta: float) -> void:
	if Vector2(d.x, d.z).length() > 0.1:
		pip.rotation.y = lerp_angle(pip.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 8.0))
