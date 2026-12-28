extends RefCounted
## Shared design tokens: "Brindlewick Municipal Waterworks". Every UI colour, font and size lives here.

const INK := Color("0b1114")          # deepest shadow
const PANEL := Color("141f23")        # painted enamel plate
const PANEL_HI := Color("21333a")     # raised / hovered plate
const LINE := Color("3b4d50")         # hairlines
const BRASS := Color("9a7d44")        # fittings, frames
const AMBER := Color("f2b42c")        # safety paint: focus, primary action
const RUST := Color("b9582f")         # destructive, warnings
const RED := Color("d9483b")          # danger / damage
const TEAL := Color("3fc4ae")         # verdigris: water, echoes
const BONE := Color("e6e1cf")         # primary text
const MUTED := Color("9aaaa7")        # secondary text
const PAPER := Color("e8dfc6")
const PAPER_INK := Color("232b2a")
const PAPER_MUTED := Color("625f52")
const STAMP_RED := Color("9c3524")
const STAMP_TEAL := Color("1d6a60")

const SPEAKERS := {"Morrow": AMBER, "Dot": Color("a5dc8c"), "Vale": Color("cfcdee"), "Undertone": TEAL}

const DISPLAY := preload("res://theme/fonts/display.tres")
const HEADING := preload("res://theme/fonts/heading.tres")
const BODY := preload("res://theme/fonts/body.tres")
const MEDIUM := preload("res://theme/fonts/medium.tres")
const STRONG := preload("res://theme/fonts/strong.tres")
const MONO := preload("res://theme/fonts/mono.tres")
const MONO_BOLD := preload("res://theme/fonts/mono_bold.tres")
const TYPE := preload("res://theme/fonts/type.tres")
const TYPE_BOLD := preload("res://theme/fonts/type_bold.tres")
const HAND := preload("res://theme/fonts/hand.tres")

static func label(parent: Node, text: String, font: Font = BODY, size := 19, color := BONE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l

static func wrapped(parent: Node, text: String, font: Font = BODY, size := 19, color := BONE, min_w := 200.0) -> Label:
	var l := label(parent, text, font, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = min_w
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## A riveted screw head.
static func rivet(on: CanvasItem, at: Vector2, color := BRASS) -> void:
	on.draw_circle(at, 4.5, color.darkened(0.45))
	on.draw_circle(at, 3.2, color)
	on.draw_line(at + Vector2(-2.2, -1.4), at + Vector2(2.2, 1.4), color.darkened(0.6), 1.2)

## Diagonal hazard paint.
static func hazard(on: CanvasItem, rect: Rect2, a := AMBER, b := INK) -> void:
	on.draw_rect(rect, b)
	var x := rect.position.x - rect.size.y
	while x < rect.end.x:
		var pts := PackedVector2Array([Vector2(x, rect.end.y), Vector2(x + rect.size.y, rect.position.y),
			Vector2(x + rect.size.y + 6.0, rect.position.y), Vector2(x + 6.0, rect.end.y)])
		var clip := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		for poly in Geometry2D.intersect_polygons(pts, clip):
			on.draw_colored_polygon(poly, a)
		x += 14.0
