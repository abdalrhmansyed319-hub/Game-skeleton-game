extends ColorRect
## The work journal: a case file with a binder spine of sections and a paper page.
const T := preload("res://scripts/ui/style/Tokens.gd")
const Stamp := preload("res://scripts/ui/components/Stamp.gd")
const JournalMap := preload("res://scripts/ui/JournalMap.gd")
const PAPER := preload("res://assets/ui/paper.png")

const SECTIONS := ["Work Order", "Survey Map", "Personnel", "Recovered", "Echo Log", "Field Manual", "Equipment"]

static var last_section := "Work Order"

var ui
var menus
var level
var _page: VBoxContainer
var _scroll: ScrollContainer
var _book: Control
var _title: Label
var _code: Label
var _tabs := {}

func _init(u, m, lvl) -> void:
	ui = u
	menus = m
	level = lvl
	color = Color(T.INK, 0.84)
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var book := HBoxContainer.new()
	_book = book
	book.custom_minimum_size = Vector2(1180, 672)
	book.add_theme_constant_override("separation", 0)
	center.add_child(book)
	resized.connect(_fit_book)
	_fit_book.call_deferred()

	var spine := PanelContainer.new()
	spine.custom_minimum_size.x = 232
	var cover := StyleBoxFlat.new()
	cover.bg_color = T.PANEL
	cover.border_color = T.BRASS
	cover.border_width_right = 5
	cover.set_content_margin_all(16)
	spine.add_theme_stylebox_override("panel", cover)
	book.add_child(spine)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 3)
	spine.add_child(rail)
	T.label(rail, Loc.translate("WORK JOURNAL"), T.DISPLAY, 28, T.BONE)
	T.label(rail, Loc.translate("M. BELL · NIGHT SHIFT"), T.MONO, 12, T.AMBER)
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	rail.add_child(sp)
	for s in SECTIONS:
		var b: Button = ui.button(rail, s, show_section.bind(s), false, "SideTab")
		b.toggle_mode = true
		_tabs[s] = b
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_child(fill)
	ui.button(rail, "Close", ui.close_modal)

	var sheet := PanelContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var paper := StyleBoxTexture.new()
	paper.texture = PAPER
	paper.content_margin_left = 62
	paper.content_margin_right = 34
	paper.content_margin_top = 24
	paper.content_margin_bottom = 26
	sheet.add_theme_stylebox_override("panel", paper)
	book.add_child(sheet)
	sheet.draw.connect(func():
		# Ring-binder holes and the red ledger margin.
		for i in 6:
			var p := Vector2(20, 56 + i * (sheet.size.y - 112) / 5.0)
			sheet.draw_circle(p, 8, Color(T.INK, 0.9))
			sheet.draw_arc(p, 9, 0, TAU, 20, Color(T.PAPER_MUTED, 0.7), 1.5, true)
		sheet.draw_line(Vector2(44, 6), Vector2(44, sheet.size.y - 6), Color(T.STAMP_RED, 0.35), 1.5))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	sheet.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title = T.label(head, "", T.DISPLAY, 40, T.PAPER_INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code = T.label(head, "", T.MONO, 13, T.PAPER_MUTED)
	var rule := ColorRect.new()
	rule.color = Color(T.PAPER_INK, 0.8)
	rule.custom_minimum_size.y = 2
	col.add_child(rule)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	col.add_child(_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 6)
	_scroll.add_child(_page)
	show_section(last_section)
	ui.grab_later(_tabs[last_section])

## The book never grows past the window; the page inside scrolls instead.
func _fit_book() -> void:
	if _book == null or size.x <= 0.0:
		return
	_book.custom_minimum_size = Vector2(
		clampf(minf(1180.0, size.x - 32.0), 280.0, 1180.0),
		clampf(minf(672.0, size.y - 32.0), 200.0, 672.0))

func show_section(s: String) -> void:
	last_section = s
	for k in _tabs:
		_tabs[k].set_pressed_no_signal(k == s)
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	_title.text = Loc.translate(s).to_upper()
	_code.text = Loc.translate("FILE NS-%02d / %s") % [SECTIONS.find(s) + 1, str(Game.level_id).to_upper()]
	call("_sec_" + s.to_lower().replace(" ", "_"))
	if not Settings.get_v("reduce_motion"):
		_page.modulate.a = 0.0
		_page.create_tween().tween_property(_page, "modulate:a", 1.0, 0.18)

# ---------------------------------------------------------------- paper helpers
func _head(text: String, col := T.PAPER_INK, parent: Node = null) -> Label:
	return T.wrapped(parent if parent else _page, Loc.translate(text), T.TYPE_BOLD, 21, col)

func _text(text: String, col := T.PAPER_INK, font: Font = T.TYPE, font_size := 18, parent: Node = null) -> Label:
	return T.wrapped(parent if parent else _page, Loc.translate(text), font, font_size, col)

func _rule(parent: Node = null) -> void:
	var r := ColorRect.new()
	r.color = Color(T.PAPER_INK, 0.2)
	r.custom_minimum_size.y = 1
	(parent if parent else _page).add_child(r)

## A record block with a stamp in its margin. Returns the text column.
func _entry(stamp := "", col := T.STAMP_TEAL, parent: Node = null) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	(parent if parent else _page).add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	if stamp != "":
		var s := Stamp.make(row, stamp, col, -0.07, 15)
		s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return v

## Search box over a list of [haystack, node] pairs.
func _search(rows: Array) -> void:
	var q := LineEdit.new()
	q.placeholder_text = Loc.translate("Search these records…")
	q.clear_button_enabled = true
	_page.add_child(q)
	q.text_changed.connect(func(t: String):
		for r in rows:
			r[1].visible = t == "" or r[0].to_lower().contains(t.to_lower()))

# ---------------------------------------------------------------- sections
func _sec_work_order() -> void:
	_text("DISTRICT", T.PAPER_MUTED, T.MONO_BOLD, 13)
	_head(Game.LEVEL_NAMES[Game.level_id], T.STAMP_TEAL)
	_rule()
	_text("TONIGHT'S JOB", T.PAPER_MUTED, T.MONO_BOLD, 13)
	_text(Game.BRIEFS.get(Game.level_id, "Follow the current order below. The amber diamond marks the way."), T.PAPER_INK, T.TYPE, 19)
	_rule()
	_text("CURRENT ORDER", T.PAPER_MUTED, T.MONO_BOLD, 13)
	_text(level.objective_text, T.PAPER_INK, T.TYPE_BOLD, 24)
	_rule()
	_text("OPTIONAL JOB", T.PAPER_MUTED, T.MONO_BOLD, 13)
	var job: String = level.job_status()
	var done := job.ends_with("[DONE]")
	var v := _entry("DONE" if done else ("OPEN" if job.ends_with("[open]") else ""), T.STAMP_TEAL if done else T.STAMP_RED)
	_text(job.trim_suffix("  [DONE]").trim_suffix("  [open]"), T.PAPER_INK, T.TYPE, 19, v)
	_rule()
	_text(Loc.translate("Jobs signed off this run: %d of %d") % [Game.jobs.size(), Game.JOBS.size()], T.PAPER_MUTED, T.HAND, 27)

func _sec_survey_map() -> void:
	var map := JournalMap.new()
	map.level = level
	map.custom_minimum_size.y = 540
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(map)

func _sec_personnel() -> void:
	var i := 0
	for ch in menus.CHARACTERS:
		if ch[2] == "" or Game.has(ch[2]) or Game.LEVEL_IDS.find(Game.level_id) >= 4:
			i += 1
			var v := _entry()
			_text(Loc.translate("CARD %02d") % i, T.PAPER_MUTED, T.MONO, 12, v)
			_head(ch[0], T.PAPER_INK, v)
			_text(ch[1], T.PAPER_INK, T.TYPE, 18, v)
			_rule()

func _sec_recovered() -> void:
	_text(Loc.translate("%d of %d recovered") % [Game.collectibles.size(), Game.COLLECTIBLES.size()], T.STAMP_TEAL, T.MONO_BOLD, 15)
	var rows: Array = []
	var box := VBoxContainer.new()
	for id in Game.COLLECTIBLES:
		var item: Array = Game.COLLECTIBLES[id]
		var block := VBoxContainer.new()
		if id in Game.collectibles:
			var v := _entry("FOUND", T.STAMP_TEAL, block)
			_head(item[1], T.PAPER_INK, v)
			_text(item[2], T.PAPER_INK, T.TYPE, 18, v)
			var note: String = item[3]
			if note.begins_with("Note: "):
				_text(note.trim_prefix("Note: "), Color("2b3f66"), T.HAND, 26, v)
			else:
				_text(note, T.PAPER_MUTED, T.TYPE, 16, v)
			rows.append(["%s %s %s" % [item[1], item[2], item[3]], block])
		else:
			_text(Loc.translate("— unrecorded —   %s") % Loc.translate(Game.LEVEL_NAMES[item[0]]), T.PAPER_MUTED, T.TYPE, 16, block)
			rows.append([Game.LEVEL_NAMES[item[0]], block])
		_rule(block)
		box.add_child(block)
	_search(rows)
	_page.add_child(box)

func _sec_echo_log() -> void:
	if Game.echoes.is_empty():
		_text("No echoes recorded yet.")
		return
	var rows: Array = []
	var box := VBoxContainer.new()
	var n := 0
	for entry in Game.echoes:
		n += 1
		var block := VBoxContainer.new()
		_text(Loc.translate("TRANSCRIPT %03d") % n, T.PAPER_MUTED, T.MONO, 12, block)
		_head(entry[0], T.STAMP_TEAL, block)
		_text(entry[1], T.PAPER_INK, T.TYPE, 18, block)
		_rule(block)
		box.add_child(block)
		rows.append(["%s %s" % [entry[0], entry[1]], block])
	_search(rows)
	_page.add_child(box)

func _sec_field_manual() -> void:
	var n := 0
	for tut in menus.TUTORIALS:
		if tut[2] == "" or Game.has_tool(tut[2]) or (tut[2] == "hand" and Game.has("has_hand")):
			n += 1
			_head(Loc.translate("§%d   %s") % [n, Loc.translate(tut[0])])
			_text(tut[1])
			_rule()

func _sec_equipment() -> void:
	_text(Loc.translate("Supplies:  repair tape %d/%d   ·   sealant %d/%d   ·   cans %d   ·   brass fittings %d") % [
		Game.tape, Game.max_tape(), Game.charges, Game.max_charges(), Game.cans, Game.parts], T.PAPER_INK, T.MONO_BOLD, 15)
	_rule()
	for i in Game.TOOL_ORDER.size():
		var t: String = Game.TOOL_ORDER[i]
		var owned: bool = Game.has_tool(t) or (t == "can" and Game.cans > 0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		_page.add_child(row)
		var tag := T.label(row, "EQ-%02d\n[%s]" % [i + 1, Settings.key_label("tool_%d" % (i + 1))], T.MONO_BOLD, 15, T.PAPER_INK if owned else T.PAPER_MUTED)
		tag.custom_minimum_size.x = 76
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		_head(Game.TOOL_NAMES[t] if owned else "Not yet issued", T.PAPER_INK if owned else T.PAPER_MUTED, v)
		if owned:
			for tut in menus.TUTORIALS:
				if tut[2] == t:
					_text(tut[1], T.PAPER_INK, T.TYPE, 16, v)
			if Game.current_tool == t:
				Stamp.make(row, "IN HAND", T.STAMP_RED, -0.07, 15)
			else:
				var b: Button = ui.button(row, "Equip", func():
					Game.select_tool(t)
					show_section("Equipment"))
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_rule()
	_head("Workbench fittings")
	if Game.upgrades.is_empty():
		_text("None fitted. Spend brass at a maintenance station.", T.PAPER_MUTED)
	for u in Game.upgrades:
		_text(Loc.translate("✓  %s — %s") % [Loc.translate(Game.UPGRADES[u][0]), Loc.translate(Game.UPGRADES[u][2])])
