extends Control
## Survey drawing of the explored part of the current level grid, on blueprint stock.
const T := preload("res://scripts/ui/style/Tokens.gd")

const SHEET := Color("173a4a")
const LINE := Color("a9d3da")

var level

func _draw() -> void:
	if level == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), SHEET)
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(LINE, 0.09), 1.0)
		x += 24.0
	var gy := 0.0
	while gy < size.y:
		draw_line(Vector2(0, gy), Vector2(size.x, gy), Color(LINE, 0.09), 1.0)
		gy += 24.0
	draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color(LINE, 0.5), false, 1.0)
	if not level.sunk_floor:
		# Set pieces are multi-level: a flat grid would be meaningless.
		draw_string(T.TYPE, Vector2(0, size.y / 2.0), "Uncharted. There is no survey map for this part of the works.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, LINE)
		return
	var rows: int = level.height
	var cols: int = level.width
	var s := minf((size.x - 40) / cols, (size.y - 70) / rows)
	var off := Vector2((size.x - s * cols) / 2.0, 20)
	for y in rows:
		for cx in cols:
			if not Game.explored.has("%d,%d" % [cx, y]):
				continue
			var ch: String = level.cell(cx, y)
			if ch == "#":
				continue
			var col := Color("3f6d7c")
			if ch in ["~", ">", "<", "^", "v", "e"]:
				col = T.TEAL.darkened(0.15)
			elif ch == "_":
				col = Color("0c222d")
			elif ch == "c":
				col = Color("566a62")
			var r := Rect2(off + Vector2(cx, y) * s, Vector2(s, s))
			draw_rect(r, col)
			draw_rect(r, Color(LINE, 0.22), false, 1.0)
	for gate in level.gates:
		if is_instance_valid(gate) and not gate.is_open:
			for c in gate.cells:
				if Game.explored.has("%d,%d" % [c.x, c.y]):
					var r := Rect2(off + Vector2(c) * s, Vector2(s, s))
					draw_rect(r, T.RED)
					draw_line(r.position, r.end, T.PAPER, 1.5)
	for st in level.stations:
		_mark(off, s, st, Color("a5dc8c"), "+")
	if level.marker != Vector3.INF:
		_mark(off, s, level.marker, T.AMBER, "!")
	if is_instance_valid(level.player):
		var p: Vector3 = level.player.global_position
		var c: Vector2 = off + Vector2(p.x, p.z) / level.CELL * s
		var fwd: Vector3 = level.player.facing()
		var f := Vector2(fwd.x, fwd.z).normalized()
		var n := f.orthogonal()
		var r := maxf(7.0, s * 0.6)
		draw_colored_polygon(PackedVector2Array([c + f * r * 1.4, c - f * r + n * r * 0.8, c - f * r - n * r * 0.8]), Color.WHITE)
	draw_string(T.MONO, Vector2(18, size.y - 18), "+ STATION    ! OBJECTIVE    RED = LOCKED ROUTE    ▲ YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, LINE)

func _mark(off: Vector2, s: float, pos: Vector3, col: Color, glyph: String) -> void:
	var c: Vector2 = off + Vector2(pos.x, pos.z) / level.CELL * s
	draw_circle(c, maxf(9.0, s * 0.6), col)
	draw_string(T.MONO_BOLD, c + Vector2(-20, 6), glyph, HORIZONTAL_ALIGNMENT_CENTER, 40, 17, T.INK)
