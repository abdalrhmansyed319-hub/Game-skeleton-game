extends Control
## Notification slip that drops in from the top. Drawn above dialogs so puzzle feedback is visible.
const T := preload("res://scripts/ui/style/Tokens.gd")

var text := ""
var left := 0.0
var _age := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func post(value: String, time: float) -> void:
	text = value
	left = time
	_age = 0.0

func clear() -> void:
	left = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if left > 0.0 or _age > 0.0:
		left -= delta
		_age = _age + delta if left > 0.0 else 0.0
		queue_redraw()

func _draw() -> void:
	if left <= 0.0:
		return
	var k := 1.0 if Settings.get_v("reduce_motion") else minf(1.0, minf(_age * 6.0, left * 4.0))
	var max_w := minf(760.0, maxf(80.0, size.x - 170.0))
	var sz := T.MEDIUM.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, max_w, 20)
	var w := sz.x + 76.0
	var r := Rect2((size.x - w) / 2.0, 26.0 - (1.0 - k) * 16.0, w, sz.y + 22.0)
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.35 * k))
	draw_rect(r, Color(T.PAPER, k))
	T.hazard(self, Rect2(r.position, Vector2(14, r.size.y)), Color(T.AMBER, k), Color(T.INK, k))
	T.rivet(self, r.position + Vector2(r.size.x - 14, r.size.y / 2.0), Color(T.BRASS, k))
	draw_multiline_string(T.MEDIUM, r.position + Vector2(38, 11 + T.MEDIUM.get_ascent(20)), text, HORIZONTAL_ALIGNMENT_LEFT, max_w, 20, -1, Color(T.PAPER_INK, k))
