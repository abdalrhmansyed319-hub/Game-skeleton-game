extends Node3D
## A barrier filling one or more grid cells. kinds: bars, metal, door, glass, bridge.
## A "bridge" starts as a chasm and becomes a walkway when opened.

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")

var level
var cells: Array = []
var kind := "bars"
var is_open := false
var _visual: Node3D
var _shapes: Array = []
var _floors: Array = []      # bridge only: enabled while open

func build() -> void:
	_visual = M.node(self)
	for c in cells:
		var p: Vector3 = level.to_world(c)
		if kind == "bridge":
			var plank := M.node(_visual, p)
			Models.piece(plank, "bridge")
			var deck: CollisionShape3D = level._collider(level.world_body, p + Vector3(0, -0.25, 0), Vector3(2, 0.5, 2))
			deck.disabled = true
			_floors.append(deck)
			_shapes.append(level.chasm_shapes[c])
			continue
		# Thin across the direction of travel.
		var thin_x: bool = (c + Vector2i(0, 1)) in cells or (c - Vector2i(0, 1)) in cells
		if not thin_x and not ((c + Vector2i(1, 0)) in cells or (c - Vector2i(1, 0)) in cells):
			thin_x = level.cell(c.x, c.y - 1) == "#" and level.cell(c.x, c.y + 1) == "#"
		var holder := M.node(_visual, p)
		if thin_x:
			holder.rotation.y = PI / 2.0
		match kind:
			"bars": Models.piece(holder, "gate_bars")
			"metal": Models.piece(holder, "gate_metal")
			"door": Models.piece(holder, "gate_door")
			"glass":
				M.box(holder, Vector3(2.0, 3.6, 0.08), M.flat(Color(0.55, 0.85, 0.9, 0.14), 0.02, 0.4), Vector3(0, 1.8, 0))
				M.box(holder, Vector3(2.0, 0.5, 0.2), M.flat(Color("17191a"), 0.3, 0.7), Vector3(0, 0.25, 0))
				M.box(holder, Vector3(0.1, 3.6, 0.14), M.flat(Color("17191a"), 0.3, 0.7), Vector3(-0.95, 1.8, 0))
		var size := Vector3(0.4, 4.4, 2.0) if thin_x else Vector3(2.0, 4.4, 0.4)
		_shapes.append(level._collider(level.world_body, p + Vector3(0, 2.2, 0), size))
	if kind == "bridge":
		_visual.position.y = -2.6
	_apply_nav()

func _apply_nav() -> void:
	for c in cells:
		level.astar.set_point_solid(c, not is_open)

func set_open(open: bool, instant := false) -> void:
	if open == is_open:
		return
	is_open = open
	for s in _shapes:
		s.set_deferred("disabled", open)
	for s in _floors:
		s.set_deferred("disabled", not open)
	_apply_nav()
	var y := (3.7 if open else 0.0)
	if kind == "bridge":
		y = 0.0 if open else -2.6
	if instant or not is_inside_tree():
		_visual.position.y = y
		_visual.visible = not (open and kind != "bridge")
	else:
		_visual.visible = true
		var tw := create_tween()
		tw.tween_property(_visual, "position:y", y, 1.3).set_trans(Tween.TRANS_QUAD)
		if open and kind != "bridge":
			tw.tween_callback(func(): _visual.visible = false)
		Sfx.play_at(level, level.to_world(cells[0], 1.0), "gate", 2.0)
		UI.caption("heavy machinery grinds")
