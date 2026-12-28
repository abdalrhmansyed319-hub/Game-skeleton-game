extends RefCounted
## The Lamp Ward as pure rules (shared with the solver in tests/Wings2.gd).
## Two floodlights turn in quarter steps, four mirrors flip, beams stop at walls and lamp housings.
## All three light-eyes must be lit at once: with two lamps, one beam has to cross two eyes.

const W := 11
const H := 8
const WALLS := [Vector2i(1, 0), Vector2i(6, 0), Vector2i(8, 0), Vector2i(2, 1), Vector2i(4, 2), Vector2i(5, 2),
	Vector2i(3, 3), Vector2i(4, 4), Vector2i(1, 5), Vector2i(8, 5), Vector2i(9, 5)]
const LAMPS := [Vector2i(0, 5), Vector2i(6, 4)]
const MIRRORS := [Vector2i(2, 6), Vector2i(8, 3), Vector2i(0, 6), Vector2i(8, 4)]
const EYES := [Vector2i(4, 3), Vector2i(5, 3), Vector2i(2, 5)]
const ENTRY := Vector2i(10, 2)
# The room opens with one eye already lit through two mirrors, so both rules are on show before
# anything is touched.
const START_LAMPS := [2, 2]                     # 0 north, 1 east, 2 south, 3 west
const START_MIRRORS := [0, 0, 1, 1]             # 0 is "/", 1 is "\"
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## One Array of lit cells per lamp, in the order the beam travels.
static func trace(lamps: Array, mirrors: Array) -> Array:
	var out: Array = []
	for i in LAMPS.size():
		var c: Vector2i = LAMPS[i]
		var d: Vector2i = DIRS[int(lamps[i])]
		var cells: Array = []
		for _step in 48:
			c += d
			if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H or c in WALLS or c in LAMPS:
				break
			cells.append(c)
			var m := MIRRORS.find(c)
			if m >= 0:
				d = Vector2i(-d.y, -d.x) if int(mirrors[m]) == 0 else Vector2i(d.y, d.x)
		out.append(cells)
	return out

static func lit(lamps: Array, mirrors: Array) -> Dictionary:
	var out := {}
	for beam in trace(lamps, mirrors):
		for c in beam:
			out[c] = true
	return out

static func eyes_lit(lamps: Array, mirrors: Array) -> int:
	var l := lit(lamps, mirrors)
	var n := 0
	for e in EYES:
		n += 1 if l.has(e) else 0
	return n

static func open_cell(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H and not c in WALLS and not c in LAMPS and not c in MIRRORS
