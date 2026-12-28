extends RefCounted
## The Float Works as pure rules, shared by the room and by the solver in tests/Wings2.gd.
##   '.' floor   '~' channel (moving water)   '#' wall
## A shoved crate that enters water drifts until a wall, a raised bar or another crate stops it.

const W := 11
const H := 9
const MAP := [
	"...~#..##..",
	"...~#..##..",
	"...~#..##..",
	"...~#..~#..",
	"...~...~...",
	"...~#..~#..",
	"...~#..~#..",
	"...~#..~###",
	"...~#..~..."]
const FLOW := {3: 1, 7: -1}                    # channel column -> drift along z
const BARS := [Vector2i(3, 5), Vector2i(7, 7)]  # a raised bar keeps crates out of this cell
const LEVERS := [Vector2i(0, 6), Vector2i(5, 0)]
const RESET := Vector2i(1, 7)
const CRATES := [Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6)]
const DOORS := [Vector2i(4, 4), Vector2i(8, 4)]  # crates will not wedge into a doorway
const START := Vector2i(0, 4)
const GOAL := Vector2i(10, 4)
const SECRET := Vector2i(10, 8)
const STEPS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

static func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H and MAP[c.y][c.x] != "#"

static func water(c: Vector2i) -> bool:
	return inside(c) and MAP[c.y][c.x] == "~"

static func barred(c: Vector2i, bars: Array) -> bool:
	return (bars[0] and c == BARS[0]) or (bars[1] and c == BARS[1])

static func walkable(c: Vector2i, crates: Array) -> bool:
	if not inside(c):
		return false
	return c in crates if water(c) else not c in crates

static func drift(c: Vector2i, others: Array, bars: Array) -> Vector2i:
	while true:
		var n := c + Vector2i(0, FLOW[c.x])
		if not water(n) or n in others or barred(n, bars):
			return c
		c = n
	return c

## Morrow at p shoves crate i straight away from himself.
static func can_push(p: Vector2i, crates: Array, bars: Array, i: int) -> bool:
	var c: Vector2i = crates[i]
	var d := c - p
	if water(c) or absi(d.x) + absi(d.y) != 1 or not inside(p):
		return false
	var t := c + d
	if not inside(t) or t in crates or t in LEVERS or t == RESET or t in DOORS:
		return false
	return not (water(t) and barred(t, bars))

static func push(p: Vector2i, crates: Array, bars: Array, i: int) -> Array:
	var out := crates.duplicate()
	var t: Vector2i = 2 * crates[i] - p
	if water(t):
		var others := out.duplicate()
		others.remove_at(i)
		t = drift(t, others, bars)
	out[i] = t
	return out

## After a bar moves, waiting crates drift on; the one furthest downstream goes first.
static func release(crates: Array, bars: Array) -> Array:
	var out := crates.duplicate()
	var order := range(out.size())
	order.sort_custom(func(a, b): return out[a].y * FLOW.get(out[a].x, 0) > out[b].y * FLOW.get(out[b].x, 0))
	for i in order:
		if water(out[i]):
			var others := out.duplicate()
			others.remove_at(i)
			out[i] = drift(out[i], others, bars)
	return out
