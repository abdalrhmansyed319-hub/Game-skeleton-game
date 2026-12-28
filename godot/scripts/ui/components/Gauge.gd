extends Control
## Brass pressure gauge with a restless needle. Decorative on the title, a progress dial elsewhere.
const T := preload("res://scripts/ui/style/Tokens.gd")

var value := 0.62
var jitter := 0.025
var caption := "MAIN 3"

func _ready() -> void:
	custom_minimum_size = Vector2(110, 110)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(c, r, T.BRASS.darkened(0.35))
	draw_circle(c, r - 4, T.BRASS)
	draw_circle(c, r - 8, T.PAPER.darkened(0.08))
	for i in 25:
		var a := PI * 0.75 + PI * 1.5 * i / 24.0
		var long := 9.0 if i % 4 == 0 else 5.0
		draw_line(c + Vector2.from_angle(a) * (r - 11), c + Vector2.from_angle(a) * (r - 11 - long), T.PAPER_INK, 1.5 if i % 4 == 0 else 1.0, true)
	draw_arc(c, r - 13, PI * 0.75 + PI * 1.5 * 0.78, PI * 2.25, 16, T.STAMP_RED, 4.0, true)
	var t := 0.0 if Settings.get_v("reduce_motion") else Time.get_ticks_msec() / 1000.0
	var v := value + (sin(t * 7.3) * 0.6 + sin(t * 2.1)) * jitter
	var n := Vector2.from_angle(PI * 0.75 + PI * 1.5 * v)
	draw_line(c - n * 8.0, c + n * (r - 16), T.INK, 2.5, true)
	draw_circle(c, 5, T.BRASS.darkened(0.2))
	draw_string(T.MONO, Vector2(0, c.y + r * 0.55), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, T.PAPER_INK)
