extends PanelContainer
## Riveted enamel sign plate: the frame behind every dialog.
const T := preload("res://scripts/ui/style/Tokens.gd")
const GRAIN := preload("res://assets/ui/enamel.png")

var tab := true

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_texture_rect(GRAIN, Rect2(Vector2(2, 2), size - Vector2(4, 4)), true, Color(1, 1, 1, 1.0 if Settings.get_v("high_contrast") else 0.55))
	draw_rect(Rect2(Vector2(7, 7), size - Vector2(14, 14)), Color(T.BRASS, 0.28), false, 1.0)
	for p in [Vector2(14, 14), Vector2(size.x - 14, 14), Vector2(14, size.y - 14), Vector2(size.x - 14, size.y - 14)]:
		T.rivet(self, p)
	if tab:
		T.hazard(self, Rect2(30, -4, 76, 7))
