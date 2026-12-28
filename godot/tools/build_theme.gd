extends SceneTree
## Writes theme/lsb_theme.tres from the design tokens.
##   godot --headless --path . -s res://tools/build_theme.gd
const T := preload("res://scripts/ui/style/Tokens.gd")

var th := Theme.new()

func box(bg: Color, border := Color.TRANSPARENT, widths := [0, 0, 0, 0], pad := [12, 8, 12, 8], radius := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = widths[0]
	s.border_width_top = widths[1]
	s.border_width_right = widths[2]
	s.border_width_bottom = widths[3]
	s.content_margin_left = pad[0]
	s.content_margin_top = pad[1]
	s.content_margin_right = pad[2]
	s.content_margin_bottom = pad[3]
	s.set_corner_radius_all(radius)
	return s

func focus_ring(color := T.AMBER) -> StyleBoxFlat:
	var s := box(Color.TRANSPARENT, color, [2, 2, 2, 2])
	s.draw_center = false
	s.set_expand_margin_all(2)
	return s

## One button family: base type or a type variation of it.
func buttons(type: String, base: String, styles: Dictionary, colors: Array, font: Font, size: int) -> void:
	if base != "":
		th.set_type_variation(type, base)
	for state in styles:
		th.set_stylebox(state, type, styles[state])
	var names := ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]
	for i in names.size():
		th.set_color(names[i], type, colors[i])
	th.set_font("font", type, font)
	th.set_font_size("font_size", type, size)

func _init() -> void:
	th.default_font = T.BODY
	th.default_font_size = 19
	th.set_color("font_color", "Label", T.BONE)

	var w := [3, 0, 0, 1]
	var p := [20, 10, 20, 10]
	buttons("Button", "", {
		"normal": box(Color("1a282d"), T.LINE, w, p), "hover": box(T.PANEL_HI, T.AMBER, w, p),
		"pressed": box(Color("3a2e12"), T.AMBER, w, p), "focus": focus_ring(),
		"disabled": box(Color("10181b"), Color("26333a"), w, p),
	}, [T.BONE, Color.WHITE, T.AMBER, Color.WHITE, Color("5d6b6b"), T.AMBER], T.STRONG, 19)
	buttons("Primary", "Button", {
		"normal": box(T.AMBER, Color("7a5608"), [0, 0, 0, 3], p), "hover": box(Color("ffc94d"), Color("7a5608"), [0, 0, 0, 3], p),
		"pressed": box(Color("c88f14"), Color("7a5608"), [0, 3, 0, 0], p), "focus": focus_ring(T.BONE),
		"disabled": box(Color("4a4230"), Color.TRANSPARENT, [0, 0, 0, 0], p),
	}, [T.INK, T.INK, T.INK, T.INK, Color("22251f"), T.INK], T.STRONG, 20)
	buttons("Danger", "Button", {
		"normal": box(Color("2a1a16"), T.RUST, [3, 1, 1, 1], p), "hover": box(Color("4d2517"), T.RED, [3, 1, 1, 1], p),
		"pressed": box(T.RUST, T.RED, [3, 1, 1, 1], p), "focus": focus_ring(), "disabled": box(Color("161313"), T.LINE, [3, 1, 1, 1], p),
	}, [T.BONE, Color.WHITE, Color.WHITE, Color.WHITE, Color("5d6b6b"), Color.WHITE], T.STRONG, 19)
	var clear := box(Color.TRANSPARENT, Color.TRANSPARENT, [0, 0, 0, 0], [54, 5, 20, 5])
	buttons("Nav", "Button", {
		"normal": clear, "hover": box(Color(0.95, 0.7, 0.17, 0.11), Color.TRANSPARENT, [0, 0, 0, 0], [54, 5, 20, 5]),
		"pressed": box(Color(0.95, 0.7, 0.17, 0.25), Color.TRANSPARENT, [0, 0, 0, 0], [54, 5, 20, 5]),
		"focus": box(Color.TRANSPARENT, Color.TRANSPARENT), "disabled": clear,
	}, [Color("cfcab9"), Color.WHITE, T.AMBER, Color.WHITE, Color("5d6b6b"), T.AMBER], T.HEADING, 34)
	var tab := [18, 9, 12, 9]
	buttons("SideTab", "Button", {
		"normal": box(Color.TRANSPARENT, Color.TRANSPARENT, [4, 0, 0, 0], tab), "hover": box(Color("22343a"), T.BRASS, [4, 0, 0, 0], tab),
		"pressed": box(Color("2b3f45"), T.AMBER, [4, 0, 0, 0], tab), "focus": focus_ring(),
		"disabled": box(Color.TRANSPARENT, Color.TRANSPARENT, [4, 0, 0, 0], tab),
	}, [T.MUTED, T.BONE, T.AMBER, T.BONE, Color("5d6b6b"), T.AMBER], T.STRONG, 18)

	th.set_stylebox("panel", "PanelContainer", box(T.PANEL, T.BRASS, [1, 1, 1, 1], [28, 22, 28, 24], 3))
	th.set_stylebox("panel", "Panel", box(T.PANEL, T.LINE, [1, 1, 1, 1]))
	th.set_stylebox("panel", "TooltipPanel", box(T.PAPER, T.BRASS, [1, 1, 1, 3], [10, 6, 10, 6]))
	th.set_color("font_color", "TooltipLabel", T.PAPER_INK)
	th.set_font("font", "TooltipLabel", T.TYPE)
	th.set_font_size("font_size", "TooltipLabel", 16)

	# Sliders read as graduated gauge rails with a brass hand-wheel.
	var rail := box(T.INK, T.LINE, [1, 1, 1, 1], [0, 4, 0, 4])
	th.set_stylebox("slider", "HSlider", rail)
	th.set_stylebox("grabber_area", "HSlider", box(Color("8a6a22"), Color.TRANSPARENT, [0, 0, 0, 0], [0, 4, 0, 4]))
	th.set_stylebox("grabber_area_highlight", "HSlider", box(T.AMBER, Color.TRANSPARENT, [0, 0, 0, 0], [0, 4, 0, 4]))
	th.set_icon("grabber", "HSlider", load("res://assets/ui/knob.svg"))
	th.set_icon("grabber_highlight", "HSlider", load("res://assets/ui/knob_hi.svg"))
	th.set_icon("grabber_disabled", "HSlider", load("res://assets/ui/knob.svg"))
	th.set_stylebox("focus", "HSlider", focus_ring())

	for type in ["CheckButton", "CheckBox"]:
		var empty := box(Color.TRANSPARENT, Color.TRANSPARENT, [0, 0, 0, 0], [4, 4, 4, 4])
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			th.set_stylebox(state, type, empty)
		th.set_stylebox("focus", type, focus_ring())
		th.set_color("font_color", type, T.BONE)
		for c in ["font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]:
			th.set_color(c, type, T.AMBER)
		for icon in ["checked", "checked_disabled", "unchecked", "unchecked_disabled"]:
			th.set_icon(icon, type, load("res://assets/ui/switch_%s.svg" % ("on" if icon.begins_with("checked") else "off")))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		th.set_stylebox(state, "OptionButton", th.get_stylebox(state, "Button"))
	th.set_icon("arrow", "OptionButton", load("res://assets/ui/arrow.svg"))
	th.set_color("font_color", "OptionButton", T.BONE)
	th.set_stylebox("panel", "PopupMenu", box(T.PANEL, T.BRASS, [1, 1, 1, 1], [6, 6, 6, 6]))
	th.set_stylebox("hover", "PopupMenu", box(T.PANEL_HI, T.AMBER, [3, 0, 0, 0]))
	th.set_color("font_color", "PopupMenu", T.BONE)
	th.set_color("font_hover_color", "PopupMenu", T.AMBER)
	th.set_icon("radio_checked", "PopupMenu", load("res://assets/ui/radio_on.svg"))
	th.set_icon("radio_unchecked", "PopupMenu", load("res://assets/ui/radio_off.svg"))

	th.set_stylebox("normal", "LineEdit", box(T.INK, T.LINE, [0, 0, 0, 2], [10, 6, 10, 6]))
	th.set_stylebox("focus", "LineEdit", focus_ring())
	th.set_color("font_color", "LineEdit", T.BONE)
	th.set_font("font", "LineEdit", T.MONO)

	for bar in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", bar, box(Color(0, 0, 0, 0.25), Color.TRANSPARENT, [0, 0, 0, 0], [3, 3, 3, 3]))
		th.set_stylebox("grabber", bar, box(T.BRASS.darkened(0.2), Color.TRANSPARENT, [0, 0, 0, 0], [3, 3, 3, 3]))
		th.set_stylebox("grabber_highlight", bar, box(T.BRASS, Color.TRANSPARENT, [0, 0, 0, 0], [3, 3, 3, 3]))
		th.set_stylebox("grabber_pressed", bar, box(T.AMBER, Color.TRANSPARENT, [0, 0, 0, 0], [3, 3, 3, 3]))
	th.set_stylebox("background", "ProgressBar", box(T.INK, T.LINE, [1, 1, 1, 1], [0, 0, 0, 0], 0))
	th.set_stylebox("fill", "ProgressBar", box(T.AMBER, Color.TRANSPARENT, [0, 0, 0, 0], [0, 0, 0, 0], 0))
	var err := ResourceSaver.save(th, "res://theme/lsb_theme.tres")
	print("theme saved: ", err)
	quit()
