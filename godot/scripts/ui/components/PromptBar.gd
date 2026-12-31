extends Control
## Interaction prompt: a key cap, the verb, and a fill bar while a hold action runs.
## Reads the prompt strings the actors already send: "[E]  Label", "Hold [E]  Label  ||||".
const T := preload("res://scripts/ui/style/Tokens.gd")

var text := ""
var _key := ""
var _label := ""
var _hold := false
var _fill := 0.0
var _k := 0.0
var _re := RegEx.create_from_string("^(Hold )?\\[([^\\]]+)\\]\\s+(.*?)(\\s{2}(\\|*))?$")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Loc.language_changed.connect(_apply)

func show_text(value: String) -> void:
	if value == text:
		return
	text = value
	_apply()

## Re-parses the stored raw prompt so a language switch re-renders it in place.
## The key cap stays as-is; only the label follows the Arabic layer.
func _apply() -> void:
	if text != "":
		var m := _re.search(text)
		if m:
			_hold = m.get_string(1) != ""
			_key = m.get_string(2)
			_label = Loc.translate(m.get_string(3))
			_fill = m.get_string(5).length() / 16.0
		else:
			_hold = false
			_key = ""
			_label = Loc.translate(text)
			_fill = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	var to := 0.0 if text == "" else 1.0
	if _k != to:
		_k = to if Settings.get_v("reduce_motion") else move_toward(_k, to, delta * 9.0)
		queue_redraw()

func _draw() -> void:
	if _k <= 0.0 or _label == "":
		return
	var fs := 22
	var lw := T.STRONG.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var kw := 0.0
	if _key != "":
		kw = maxf(36.0, T.MONO_BOLD.get_string_size(_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0)
	var hw := 52.0 if _hold else 0.0
	var total := hw + kw + (14.0 if kw > 0 else 0.0) + lw + 36.0
	var origin := Vector2((size.x - total) / 2.0, (1.0 - _k) * 8.0)
	# Long prompts shrink to fit narrow windows instead of spilling off both edges.
	var k := 1.0
	if total > size.x and total > 0.0:
		k = size.x / total
		origin = Vector2(0.0, origin.y)
	draw_set_transform(origin, 0.0, Vector2(k, k))
	var plate := Rect2(Vector2.ZERO, Vector2(total, 52))
	draw_rect(plate, Color(T.INK, 0.86 * _k))
	draw_rect(Rect2(Vector2.ZERO, Vector2(3, plate.size.y)), Color(T.AMBER, _k))
	draw_rect(plate, Color(T.BRASS, 0.55 * _k), false, 1.0)
	var x := 18.0
	if _hold:
		draw_string(T.MONO, Vector2(x, 31), Loc.translate("HOLD"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(T.AMBER, _k))
		x += hw
	if _key != "":
		var cap := Rect2(x, 9, kw, 33)
		draw_rect(cap, Color(T.PAPER, _k))
		draw_rect(Rect2(cap.position + Vector2(0, cap.size.y - 4), Vector2(kw, 4)), Color(T.BRASS, _k))
		draw_string(T.MONO_BOLD, Vector2(x, 31), _key, HORIZONTAL_ALIGNMENT_CENTER, kw, 18, Color(T.INK, _k))
		x += kw + 14.0
	draw_string(T.STRONG, Vector2(x, 34), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(T.BONE, _k))
	if _hold and _fill > 0.0:
		draw_rect(Rect2(0, 52, total * minf(_fill, 1.0), 4), T.AMBER)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
