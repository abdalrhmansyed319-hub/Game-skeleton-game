extends Control
## Rubber inspection stamp, slightly off square like a real one.
const T := preload("res://scripts/ui/style/Tokens.gd")

var text := "FILED"
var color := T.STAMP_RED
var font_size := 17

static func make(parent: Node, text_: String, color_: Color, tilt := -0.06, size_ := 17) -> Control:
	var s: Control = load("res://scripts/ui/components/Stamp.gd").new()
	var shown := Loc.translate(text_)
	s.text = shown
	s.color = color_
	s.font_size = size_
	var w := T.DISPLAY.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x + 22
	s.custom_minimum_size = Vector2(w, size_ + 16)
	s.pivot_offset = s.custom_minimum_size / 2.0
	s.rotation = tilt
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(s)
	return s

func _draw() -> void:
	var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	draw_rect(r, Color(color, 0.85), false, 2.5)
	draw_rect(r.grow(-4), Color(color, 0.5), false, 1.0)
	draw_string(T.DISPLAY, Vector2(0, size.y * 0.5 + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(color, 0.92))
