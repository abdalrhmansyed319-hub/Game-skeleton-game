extends Control
## Title screen laid over the live pump-hall scene (scripts/levels/Backdrop.gd).
const T := preload("res://scripts/ui/style/Tokens.gd")
const LogoMark := preload("res://scripts/ui/components/LogoMark.gd")
const Gauge := preload("res://scripts/ui/components/Gauge.gd")
const Stamp := preload("res://scripts/ui/components/Stamp.gd")

var ui
var menus
var _logo: Control
var _logo_box: Control
var _nav: Array = []

func _init(u, m) -> void:
	ui = u
	menus = m
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	# Darken only the menu side so the pump hall stays visible.
	var g := Gradient.new()
	g.set_color(0, Color(T.INK, 0.97))
	g.set_color(1, Color(T.INK, 0.0))
	g.add_point(0.55, Color(T.INK, 0.82))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 4
	var shade := TextureRect.new()
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.66
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var col := VBoxContainer.new()
	col.anchor_bottom = 1.0
	col.offset_left = 84
	col.offset_top = 40
	col.offset_right = 660
	col.offset_bottom = -34
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var tape := Control.new()
	tape.custom_minimum_size = Vector2(44, 9)
	tape.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tape.draw.connect(func(): T.hazard(tape, Rect2(0, 0, 44, 9)))
	head.add_child(tape)
	T.label(head, "BRINDLEWICK MUNICIPAL WATERWORKS  ·  NIGHT MAINTENANCE", T.MONO, 14, T.AMBER)
	_logo_box = Control.new()
	_logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_logo_box)
	_logo = LogoMark.new()
	_logo_box.add_child(_logo)
	T.label(col, "Nothing troubles us for long.", T.TYPE, 18, T.MUTED)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)

	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 1)
	nav.custom_minimum_size.x = 430
	nav.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(nav)
	var saved := Game.has_save("auto")
	var items: Array = []
	if saved:
		items.append(["Continue", func(): ui.main.load_slot("auto")])
	items.append(["New Shift", menus.new_game_menu])
	items.append(["Load", menus.load_menu])
	items.append(["Chapter Select", menus.chapter_menu])
	items.append(["Settings", menus.settings_menu])
	items.append(["Credits", menus.credits_menu])
	items.append(["Quit", func(): ui.confirm("Clock off?", "Close Last Shift Below.", "Quit game", func(): Sfx.quit_game())])
	for i in items.size():
		var b: Button = ui.button(nav, items[i][0], items[i][1], i == 0, "Nav")
		b.index = i + 1
		_nav.append(b)
		if not Settings.get_v("reduce_motion"):
			b.modulate.a = 0.0
			var tw := b.create_tween()
			tw.tween_interval(0.08 + i * 0.055)
			tw.tween_property(b, "modulate:a", 1.0, 0.22)

	_corner(saved)
	resized.connect(_fit)
	_fit()

## Short views (large UI scale, small windows) get a smaller lock-up and tighter rows.
func _fit() -> void:
	var compact := get_viewport_rect().size.y < 840.0
	var k := 0.7 if compact else 1.0
	_logo.scale = Vector2(k, k)
	_logo.size = Vector2(560, 266)
	_logo_box.custom_minimum_size = Vector2(560, 266) * k
	for b in _nav:
		b.add_theme_font_size_override("font_size", 24 if compact else 31)

## Bottom right: the save record and the build plate.
func _corner(saved: bool) -> void:
	var box := VBoxContainer.new()
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -400
	box.offset_right = -30
	box.offset_bottom = -28
	box.offset_top = -28
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var gauge := Gauge.new()
	row.add_child(gauge)
	if saved:
		var d := Game.read_save("auto")
		var card := PanelContainer.new()
		var s := StyleBoxTexture.new()
		s.texture = preload("res://assets/ui/paper.png")
		s.set_content_margin_all(16)
		card.add_theme_stylebox_override("panel", s)
		box.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		card.add_child(v)
		var top := HBoxContainer.new()
		v.add_child(top)
		var h := T.label(top, "SHIFT ON RECORD", T.MONO_BOLD, 13, T.PAPER_MUTED)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Stamp.make(top, "OPEN", T.STAMP_TEAL, -0.08, 14)
		T.wrapped(v, Game.LEVEL_NAMES.get(d.get("level_id", ""), "?"), T.TYPE_BOLD, 18, T.PAPER_INK)
		T.label(v, "%s  ·  %d/18 found" % [["Story", "Standard", "Night Shift"][clampi(int(d.get("difficulty", 1)), 0, 2)], d.get("collectibles", []).size()], T.TYPE, 15, T.PAPER_INK)
		if d.has("saved_at"):
			T.label(v, "Logged " + str(d["saved_at"]).left(16), T.TYPE, 14, T.PAPER_MUTED)
	var build := T.label(box, "BUILD %s  ·  PUMP HALL CAMERA 3" % ProjectSettings.get_setting("application/config/version"), T.MONO, 12, T.MUTED)
	build.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
