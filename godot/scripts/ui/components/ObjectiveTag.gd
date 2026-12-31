extends Control
## Current work order, top left. Bright when it changes, then recedes so it does not crowd the view.
const T := preload("res://scripts/ui/style/Tokens.gd")

var text := ""
var _head := false
var _age := 0.0

## Display text follows the Arabic layer; the stored order stays the English source string.
func _shown() -> String:
	return Loc.translate(text)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_order(value: String) -> void:
	var v := value.trim_prefix("WORK ORDER: ").trim_prefix("MANIFOLD:  ")
	var head := value.begins_with("MANIFOLD")
	_head = head
	if v != text:
		_age = 3.0 if head else 0.0
		text = v
	queue_redraw()

func wake() -> void:
	_age = 0.0

func _process(delta: float) -> void:
	_age += delta
	queue_redraw()

## Plate size at the current window width: narrower on small screens so the tag
## never reaches across the view.
func plate_size() -> Vector2:
	var vw := get_viewport_rect().size.x
	var w := clampf(vw * 0.36, 170.0, 420.0)
	w = minf(w, maxf(140.0, vw - 72.0))
	return Vector2(w + 34.0, T.MEDIUM.get_multiline_string_size(_shown(), HORIZONTAL_ALIGNMENT_LEFT, w, 18).y + 40.0)

func _draw() -> void:
	if text == "":
		return
	var a := clampf(1.0 - (_age - 9.0) / 2.0, 0.75, 1.0)
	var w := plate_size().x - 34.0
	var shown := _shown()
	var sz := T.MEDIUM.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, w, 18)
	var h := sz.y + 40.0
	var fill := 0.82 if Settings.get_v("high_contrast") else 0.62 * a
	draw_rect(Rect2(0, 0, w + 34, h), Color(T.INK, fill))
	draw_rect(Rect2(0, 0, 3, h), Color(T.AMBER, a))
	draw_string(T.MONO_BOLD, Vector2(18, 22), Loc.translate("MANIFOLD") if _head else Loc.translate("WORK ORDER"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(T.AMBER, a))
	draw_line(Vector2(122, 18), Vector2(w + 18, 18), Color(T.BRASS, 0.5 * a), 1.0)
	draw_multiline_string(T.MEDIUM, Vector2(18, 32 + T.MEDIUM.get_ascent(18)), shown, HORIZONTAL_ALIGNMENT_LEFT, w, 18, -1, Color(T.BONE, maxf(a, 0.72)))
