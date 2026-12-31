extends Control
## Title screen laid over the live pump-hall scene (scripts/levels/Backdrop.gd).
## The whole lock-up scales with the viewport so it fills the screen on large monitors
## and stays readable on small ones, instead of staying pinned to a fixed corner.
const T := preload("res://scripts/ui/style/Tokens.gd")
const LogoMark := preload("res://scripts/ui/components/LogoMark.gd")
const Gauge := preload("res://scripts/ui/components/Gauge.gd")
const Stamp := preload("res://scripts/ui/components/Stamp.gd")

## Design baseline the lock-up is authored against; the viewport scale is derived from it.
const DESIGN := Vector2(1280.0, 720.0)
const LOGO := Vector2(560.0, 266.0)
const NAV_W := 430.0
const COL_W := 576.0          # base content width (offset_right - offset_left)
const MIN_K := 0.3
const MAX_K := 1.5

var ui
var menus
var _logo: Control
var _logo_box: Control
var _nav: Array = []
var _col: Control
var _nav_box: Control
var _shade: TextureRect
var _corner_box: Control
var _head_label: Label
var _tag_label: Label
var _corner_labels: Array = []
var _corner_sizes: Array = []
## Raw English strings behind the corner card and nav, so a language switch can re-render.
var _nav_raw: Array = []
var _record_label: Label
var _chapter_label: Label
var _counts_label: Label
var _logged_label: Label
var _build_label: Label
var _corner_level_id := ""
var _corner_diff := 1
var _corner_count := 0
var _corner_logged := ""

## Create a corner label and remember its authored size so _fit can scale it.
func _clabel(parent: Node, text: String, font: Font, font_size: int, color: Color) -> Label:
	var l := T.label(parent, text, font, font_size, color)
	_corner_labels.append(l)
	_corner_sizes.append(font_size)
	return l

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
	_shade = TextureRect.new()
	_shade.texture = tex
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.anchor_bottom = 1.0
	_shade.anchor_right = 0.66
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	# Must stay a VBoxContainer: the header, logo, tagline and nav stack vertically
	# (commit a6cae56 changed this to a plain Control, which does not arrange its
	# children, so everything drew on top of everything else at the column origin).
	_col = VBoxContainer.new()
	_col.anchor_bottom = 1.0
	_col.add_theme_constant_override("separation", 0)
	add_child(_col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_col.add_child(head)
	var tape := Control.new()
	tape.custom_minimum_size = Vector2(44, 9)
	tape.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tape.draw.connect(func(): T.hazard(tape, Rect2(0, 0, 44, 9)))
	head.add_child(tape)
	_head_label = T.label(head, Loc.translate("BRINDLEWICK MUNICIPAL WATERWORKS  ·  NIGHT MAINTENANCE"), T.MONO, 14, T.AMBER)
	_logo_box = Control.new()
	_logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(_logo_box)
	_logo = LogoMark.new()
	_logo.size = LOGO
	_logo_box.add_child(_logo)
	_tag_label = T.label(_col, Loc.translate("Nothing troubles us for long."), T.TYPE, 18, T.MUTED)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(gap)

	_nav_box = VBoxContainer.new()
	_nav_box.add_theme_constant_override("separation", 1)
	_nav_box.custom_minimum_size.x = NAV_W
	_nav_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_col.add_child(_nav_box)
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
		var b: Button = ui.button(_nav_box, items[i][0], items[i][1], i == 0, "Nav")
		b.index = i + 1
		_nav.append(b)
		_nav_raw.append(items[i][0])
		if not Settings.get_v("reduce_motion"):
			b.modulate.a = 0.0
			var tw := b.create_tween()
			tw.tween_interval(0.08 + i * 0.055)
			tw.tween_property(b, "modulate:a", 1.0, 0.22)

	_corner_box = _corner(saved)
	resized.connect(_fit)
	_fit()
	Loc.language_changed.connect(func():
		_refresh_language()
		_fit.call_deferred())

## Re-renders every title string in the active language (nav buttons keep their callbacks).
func _refresh_language() -> void:
	_head_label.text = Loc.translate("BRINDLEWICK MUNICIPAL WATERWORKS  ·  NIGHT MAINTENANCE")
	_tag_label.text = Loc.translate("Nothing troubles us for long.")
	for i in _nav.size():
		_nav[i].text = Loc.translate(_nav_raw[i])
	if _record_label:
		_record_label.text = Loc.translate("SHIFT ON RECORD")
	if _chapter_label:
		_chapter_label.text = Loc.translate(Game.LEVEL_NAMES.get(_corner_level_id, "?"))
	if _counts_label:
		_counts_label.text = Loc.translate("%s  ·  %d/18 found") % [Loc.translate(["Story", "Standard", "Night Shift"][clampi(_corner_diff, 0, 2)]), _corner_count]
	if _logged_label and _corner_logged != "":
		_logged_label.text = Loc.translate("Logged ") + _corner_logged
	if _build_label:
		_build_label.text = Loc.translate("BUILD %s  ·  PUMP HALL CAMERA 3") % ProjectSettings.get_setting("application/config/version")

## Scale the lock-up to the viewport, centre it horizontally and grow the type with it.
## The width-derived scale can make the stacked column taller than the window (logo
## plus nav at grown font sizes), so measure the column and shrink until it fits —
## Quit must never fall off the bottom.
func _fit() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		return
	var k := clampf(minf(s.x / DESIGN.x, s.y / DESIGN.y), MIN_K, MAX_K)
	for attempt in 3:
		_apply_scale(s, k)
		var total := _col.get_combined_minimum_size().y
		var avail := s.y - 74.0 * k
		if total <= avail:
			break
		k = maxf(k * avail / total, MIN_K)

func _apply_scale(s: Vector2, k: float) -> void:

	# Left-aligned column, width proportional to the scale: Morrow and the lit pump hall
	# stay clear on the right, and the logo sits on the darkened side.
	var content_w := COL_W * k
	var left := clampf(84.0 * k, 16.0, maxf(16.0, s.x - content_w))
	_col.offset_left = left
	_col.offset_top = 40.0 * k
	_col.offset_right = left + content_w
	_col.offset_bottom = -34.0 * k

	_logo.scale = Vector2(k, k)
	_logo_box.custom_minimum_size = LOGO * k

	_nav_box.custom_minimum_size.x = NAV_W * k
	var nav_size := int(round(31.0 * k))
	for b in _nav:
		b.add_theme_font_size_override("font_size", nav_size)

	_head_label.add_theme_font_size_override("font_size", int(round(14.0 * k)))
	_tag_label.add_theme_font_size_override("font_size", int(round(18.0 * k)))
	for i in _corner_labels.size():
		_corner_labels[i].add_theme_font_size_override("font_size", int(round(float(_corner_sizes[i]) * k)))

	# Keep the darkening over the menu rather than a fixed left fraction of the screen.
	_shade.anchor_right = clampf(_col.offset_right / s.x, 0.0, 1.0)

	# The save record and build plate grow from the bottom-right corner.
	_corner_box.offset_left = -400.0 * k
	_corner_box.offset_right = -30.0 * k
	_corner_box.offset_top = -28.0 * k
	_corner_box.offset_bottom = -28.0 * k

## Bottom right: the save record and the build plate.
func _corner(saved: bool) -> Control:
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
		var h := _clabel(top, Loc.translate("SHIFT ON RECORD"), T.MONO_BOLD, 13, T.PAPER_MUTED)
		_record_label = h
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Stamp.make(top, "OPEN", T.STAMP_TEAL, -0.08, 14)
		_corner_level_id = str(d.get("level_id", ""))
		var chapter_name := T.wrapped(v, Loc.translate(Game.LEVEL_NAMES.get(_corner_level_id, "?")), T.TYPE_BOLD, 18, T.PAPER_INK)
		_chapter_label = chapter_name
		_corner_labels.append(chapter_name)
		_corner_sizes.append(18)
		_corner_diff = int(d.get("difficulty", 1))
		_corner_count = d.get("collectibles", []).size()
		_counts_label = _clabel(v, Loc.translate("%s  ·  %d/18 found") % [Loc.translate(["Story", "Standard", "Night Shift"][clampi(_corner_diff, 0, 2)]), _corner_count], T.TYPE, 15, T.PAPER_INK)
		if d.has("saved_at"):
			_corner_logged = str(d["saved_at"]).left(16)
			_logged_label = _clabel(v, Loc.translate("Logged ") + _corner_logged, T.TYPE, 14, T.PAPER_MUTED)
	var build := _clabel(box, Loc.translate("BUILD %s  ·  PUMP HALL CAMERA 3") % ProjectSettings.get_setting("application/config/version"), T.MONO, 12, T.MUTED)
	_build_label = build
	build.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return box
