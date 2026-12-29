extends Node3D
## The ragpicker's coats: the visible half of the openings rule. Collar flaps stand up around
## the head while a blow would be swallowed, and hang open while one would fold it.
## Purely visual; the rule itself lives in Enemy.braced().
const M := preload("res://scripts/world/Mats.gd")

const RISE := 0.2    # seconds to close up
const DROP := 0.12   # an opening has to read at once

var raised := false
var amount := 0.0    # 0 hanging open .. 1 fully up
var _hinges: Array = []   # [node, lowered rotation, raised rotation]

func _ready() -> void:
	var cloth := M.flat(Color("5c4a2e"), 0.95, 0.0, 0.3)
	var lining := M.flat(Color("52261f"), 0.95, 0.0, 0.3)
	var trim := M.flat(Color("c9ab70"), 0.8, 0.0, 0.7)
	# Back hood: tallest, frames the whole head.
	_flap(Vector3(0, 1.38, 0.21), 0.0, [0.4, 0.52, 0.6, 0.54, 0.42], cloth, trim,
		Vector3(3.0, 0, 0), Vector3(-0.2, 0, 0))
	for side in [-1.0, 1.0]:
		# Cheek guards.
		_flap(Vector3(side * 0.29, 1.38, -0.02), PI / 2.0, [0.34, 0.47, 0.4], cloth, trim,
			Vector3(0, 0, -side * 2.9), Vector3(0, 0, side * 0.16))
		# Lapels that close over the jaw: from the front only the eyes are left.
		_flap(Vector3(side * 0.12, 1.22, -0.31), 0.0, [0.3, 0.36] if side < 0.0 else [0.36, 0.29], lining, trim,
			Vector3(-3.05, 0, side * 0.3), Vector3(0.1, 0, side * 0.1))
	_apply()

## A ragged flap: tapering strips side by side on one hinge, each tipped with a pale stitch.
func _flap(at: Vector3, yaw: float, lengths: Array, mat: Material, trim: Material, low: Vector3, high: Vector3) -> void:
	var hinge := M.node(self, at)
	var face := M.node(hinge)
	face.rotation.y = yaw
	var width := 0.12
	for i in lengths.size():
		var h: float = lengths[i]
		var x: float = (i - (lengths.size() - 1) / 2.0) * width * 0.92
		var strip := M.cyl(face, width * 0.68, h, mat, Vector3(x, h / 2.0, 0), Vector3(0, 0, (i % 3 - 1) * 3.0), width * 0.34)
		strip.scale.z = 0.3
		M.box(face, Vector3(width * 0.5, 0.03, 0.045), trim, Vector3(x - (i % 3 - 1) * 0.026 * h, h, 0), Vector3(0, 0, (i % 3 - 1) * 9.0))
	_hinges.append([hinge, low, high])

func _process(delta: float) -> void:
	var goal := 1.0 if raised else 0.0
	if amount == goal:
		return
	amount = move_toward(amount, goal, delta / (RISE if raised else DROP))
	_apply()

func _apply() -> void:
	for h in _hinges:
		(h[0] as Node3D).rotation = (h[1] as Vector3).lerp(h[2], smoothstep(0.0, 1.0, amount))
