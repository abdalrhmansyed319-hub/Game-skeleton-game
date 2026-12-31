extends Control
## Chapter transition: a full-screen route card shown while the new district settles.
const T := preload("res://scripts/ui/style/Tokens.gd")
const Gauge := preload("res://scripts/ui/components/Gauge.gd")
const HOLD := 1.6
const FADE := 0.6

var _head := ""
var _name := ""
var _code := ""
var _t := 99.0
var _gauge: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge = Gauge.new()
	add_child(_gauge)
	visible = false

func play(level_name: String, code: String) -> void:
	_gauge.caption = Loc.translate("PRESSURE")
	var parts := Loc.translate(level_name).split(": ", true, 1)
	_head = parts[0].to_upper()
	_name = parts[1].to_upper() if parts.size() > 1 else ""
	_code = code.to_upper()
	_t = 0.0
	visible = true
	modulate.a = 1.0

## True while the card still hides the scene.
func holding() -> bool:
	return visible and _t < HOLD

func dismiss() -> void:
	_t = maxf(_t, HOLD)

func _process(delta: float) -> void:
	if not visible:
		return
	# The frame after a level build can be very long: never let it eat the whole card.
	_t += minf(delta, 0.05)
	modulate.a = clampf(1.0 - (_t - HOLD) / FADE, 0.0, 1.0)
	_gauge.value = clampf(_t / HOLD, 0.0, 1.0) * 0.74
	_gauge.size = Vector2(120, 120)
	_gauge.position = Vector2(size.x - 190, size.y - 190)
	visible = _t < HOLD + FADE
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), T.INK)
	var x := size.x * 0.12
	var y := size.y * 0.42
	# Type scales with the window so long district names fit small screens.
	var k := clampf(minf(size.x / 1600.0, size.y / 900.0), 0.45, 1.15)
	for i in range(1, 9):
		draw_line(Vector2(0, size.y * i / 9.0), Vector2(size.x, size.y * i / 9.0), Color(T.LINE, 0.13), 1.0)
	T.hazard(self, Rect2(x, y - 78 * k, 120 * k, 10))
	draw_string(T.MONO, Vector2(x, y - 34 * k), Loc.translate("BRINDLEWICK MUNICIPAL WATERWORKS  /  ROUTE CARD %s") % _code, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.82, int(15 * k), T.MUTED)
	draw_string(T.HEADING, Vector2(x, y + 22 * k), _head, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.82, int(40 * k), T.AMBER)
	draw_string(T.DISPLAY, Vector2(x - 3, y + 112 * k), _name, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.82, int(82 * k), T.BONE)
	draw_line(Vector2(x, y + 142 * k), Vector2(x + (size.x * 0.6) * clampf(_t / HOLD, 0.0, 1.0), y + 142 * k), T.TEAL, 3.0)
