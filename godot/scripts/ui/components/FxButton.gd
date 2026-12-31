extends Button
## Button with a safety-paint tick that slides in on hover or keyboard focus.
## `index` > 0 prints a work-order line number (used by the title menu).
const T := preload("res://scripts/ui/style/Tokens.gd")

var index := 0
var _k := 0.0
var _hot := false

func _ready() -> void:
	mouse_entered.connect(_grab_on_hover)
	focus_entered.connect(_heat.bind(true))
	focus_exited.connect(_heat.bind(false))
	set_process(false)

func _grab_on_hover() -> void:
	if not disabled:
		grab_focus()

func _heat(on: bool) -> void:
	_hot = on
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	var to := 1.0 if _hot else 0.0
	_k = to if Settings.get_v("reduce_motion") else move_toward(_k, to, delta * 8.0)
	queue_redraw()
	if _k == to:
		set_process(false)

func _draw() -> void:
	var h := size.y
	if theme_type_variation == &"Nav":
		var f := T.MONO
		draw_string(f, Vector2(2, h * 0.5 + 5), "%02d" % index, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, T.AMBER if _hot else T.MUTED.darkened(0.25))
		draw_line(Vector2(28, h * 0.5), Vector2(28 + 18.0 * _k, h * 0.5), T.AMBER, 3.0)
		draw_line(Vector2(0, h - 1), Vector2(size.x * (0.35 + 0.65 * _k), h - 1), Color(T.AMBER if _hot else T.LINE, 0.55), 2.0)
	elif _k > 0.0:
		var c := T.INK if theme_type_variation == &"Primary" else T.AMBER
		var x := size.x - 18.0 + 4.0 * (1.0 - _k)
		draw_polyline(PackedVector2Array([Vector2(x, h * 0.5 - 5), Vector2(x + 6, h * 0.5), Vector2(x, h * 0.5 + 5)]), Color(c, _k), 2.0)
