extends CanvasLayer
## HUD, subtitles, notifications, chapter cards and the modal screen stack. Autoloaded as `UI`.
const T := preload("res://scripts/ui/style/Tokens.gd")
const Director := preload("res://scripts/ui/Director.gd")
const HudDraw := preload("res://scripts/ui/HudDraw.gd")
const Menus := preload("res://scripts/ui/Menus.gd")
const Cinematic := preload("res://scripts/ui/Cinematic.gd")
const Plate := preload("res://scripts/ui/components/Plate.gd")
const FxButton := preload("res://scripts/ui/components/FxButton.gd")
const PromptBar := preload("res://scripts/ui/components/PromptBar.gd")
const Toast := preload("res://scripts/ui/components/Toast.gd")
const ObjectiveTag := preload("res://scripts/ui/components/ObjectiveTag.gd")
const TransitionCard := preload("res://scripts/ui/components/TransitionCard.gd")

const YELLOW := T.AMBER
const BONE := T.BONE
const RED := T.RED
const TEAL := T.TEAL

var main: Node                     # set by Main.gd
var root: Control
var hud: Control
var screens: Control
var menus
var cine
var director
var transition
var theme_res: Theme

var _sub_panel: PanelContainer
var _sub_label: RichTextLabel
var _caption: Label
var _toast
var _prompt
var _objective
var _queue: Array = []
var _line_time := 0.0
var _current: Array = []
var _caption_time := 0.0
var _modals: Array = []
var _sub_half := 420.0        # subtitle half-width, fitted to the window by _fit_adaptive()
var _sub_h := 0.0             # measured subtitle panel height (0 when no line is showing)

func _full(node: Control, parent: Node = null) -> Control:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else root).add_child(node)
	return node

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme_res = load("res://theme/lsb_theme.tres")
	root = Control.new()
	root.theme = theme_res
	_full(root, self)

	hud = _full(HudDraw.new())
	hud.visible = false
	_objective = _full(ObjectiveTag.new())
	_objective.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_objective.position = Vector2(26, 24)
	_prompt = _full(PromptBar.new())
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -520
	_prompt.offset_right = 520
	_prompt.offset_top = 48
	_prompt.offset_bottom = 108

	_caption = T.label(root, "", T.MONO, 17, T.TEAL)
	_caption.add_theme_color_override("font_outline_color", T.INK)
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.offset_left = -500
	_caption.offset_right = 500
	_caption.offset_top = -224
	_caption.offset_bottom = -196
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_sub_panel = PanelContainer.new()
	_sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub_panel.offset_left = -420
	_sub_panel.offset_right = 420
	_sub_panel.offset_top = -180
	_sub_panel.offset_bottom = -90
	_sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_label = RichTextLabel.new()
	_sub_label.bbcode_enabled = true
	_sub_label.fit_content = true
	_sub_label.custom_minimum_size.x = 792
	_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_label.add_theme_font_override("normal_font", T.MEDIUM)
	_sub_label.add_theme_font_override("bold_font", T.HEADING)
	_sub_label.add_theme_color_override("default_color", T.BONE)
	_sub_panel.add_child(_sub_label)
	_sub_panel.visible = false
	root.add_child(_sub_panel)

	cine = _full(Cinematic.new())
	cine.visible = false
	director = _full(Director.new())
	director.visible = false
	transition = _full(TransitionCard.new())
	screens = _full(Control.new())
	_toast = _full(Toast.new())

	menus = Menus.new(self)
	add_child(menus)
	root.resized.connect(_fit_adaptive)
	_fit_adaptive.call_deferred()

## Sizes the subtitle panel exactly to its text — so the backing always covers every
## line on any background — and stacks the sound caption right above the panel
## instead of letting the two overlap on long lines or short screens.
func _layout_sub_panel() -> void:
	if _sub_label == null:
		return
	var bottom := 56.0
	if _current.is_empty():
		_sub_h = 0.0
	else:
		_sub_h = _sub_label.get_combined_minimum_size().y + 24.0
	_sub_panel.offset_left = -_sub_half
	_sub_panel.offset_right = _sub_half
	_sub_panel.offset_bottom = -bottom
	_sub_panel.offset_top = -bottom - maxf(_sub_h, 2.0)
	var cap_bottom := bottom + _sub_h + (12.0 if _sub_h > 0.0 else 0.0)
	_caption.offset_bottom = -cap_bottom
	_caption.offset_top = -cap_bottom - 28.0

## Centred HUD strips (subtitles, captions, prompt) follow the window width: capped on
## ultrawide screens so they stay readable, pulled inside the edges on small ones.
func _fit_adaptive() -> void:
	var vw := root.size.x
	if vw <= 0.0:
		return
	_sub_half = clampf(vw * 0.42, 200.0, 480.0)
	_sub_half = minf(_sub_half, maxf(140.0, (vw - 24.0) * 0.5))
	_sub_panel.offset_left = -_sub_half
	_sub_panel.offset_right = _sub_half
	_sub_label.custom_minimum_size.x = _sub_half * 2.0 - 48.0
	var cap_half: float = minf(clampf(vw * 0.44, 180.0, 500.0), maxf(140.0, (vw - 24.0) * 0.5))
	_caption.offset_left = -cap_half
	_caption.offset_right = cap_half
	var prompt_half: float = minf(clampf(vw * 0.44, 180.0, 520.0), maxf(140.0, (vw - 24.0) * 0.5))
	_prompt.offset_left = -prompt_half
	_prompt.offset_right = prompt_half
	_layout_sub_panel()

# ---------------------------------------------------------------- dialogue
## lines: Array of [speaker, text]. on_done is called after the last line.
func say(lines: Array, on_done := Callable()) -> void:
	for i in lines.size():
		_queue.append([lines[i][0], lines[i][1], on_done if i == lines.size() - 1 else Callable()])

func clear_dialogue() -> void:
	_queue.clear()
	_current = []
	_line_time = 0.0
	_sub_panel.visible = false
	_layout_sub_panel()
	Sfx.stop_dialogue()

## Who is speaking right now ("" when nobody is).
func directing() -> bool:
	return director != null and director.active

func speaker() -> String:
	if directing():
		return director.speaker()
	return "" if _current.is_empty() else str(_current[0])

func dialogue_active() -> bool:
	return not _current.is_empty() or not _queue.is_empty()

## Finish every queued line immediately, running callbacks (used by tests).
func flush_dialogue() -> void:
	var guard := 0
	while dialogue_active() and guard < 200:
		guard += 1
		_advance()

func _advance() -> void:
	Sfx.stop_dialogue()
	var done := Callable()
	if not _current.is_empty():
		done = _current[2]
		_current = []
	_sub_panel.visible = false
	_layout_sub_panel()
	if not _queue.is_empty():
		_show_line(_queue.pop_front())
	if done.is_valid():
		done.call()

func _show_line(line: Array) -> void:
	_fit_adaptive()
	_current = line
	var who: String = line[0]
	var text: String = line[1]
	var size: int = Settings.get_v("subtitle_size")
	_sub_label.add_theme_font_size_override("normal_font_size", size)
	_sub_label.add_theme_font_size_override("bold_font_size", size)
	var accent: Color = T.SPEAKERS.get(who, T.BONE)
	# Display text follows the optional Arabic layer; voice lookup below keeps the English line.
	var shown := Loc.translate(text)
	var prefix := ""
	if who != "" and Settings.get_v("speaker_names"):
		prefix = "[color=#%s][b]%s[/b][/color]  " % [accent.to_html(false), Loc.speaker_name(who).to_upper()]
	_sub_label.text = "[center]%s%s[/center]" % [prefix, shown]
	var bg := StyleBoxFlat.new()
	# Never near-transparent: subtitles must stay readable on bright scenes too.
	bg.bg_color = Color(T.INK, 1.0 if Settings.get_v("high_contrast") else clampf(float(Settings.get_v("subtitle_bg")), 0.72, 1.0))
	bg.border_color = Color(accent, 0.75)
	bg.border_width_left = 3
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.shadow_color = Color(0, 0, 0, 0.4)
	bg.shadow_size = 8
	bg.shadow_offset = Vector2(0, 2)
	bg.content_margin_left = 22
	bg.content_margin_right = 22
	bg.content_margin_top = 12
	bg.content_margin_bottom = 12
	_sub_panel.add_theme_stylebox_override("panel", bg)
	_layout_sub_panel()
	_layout_sub_panel.call_deferred()
	_sub_panel.visible = true
	_line_time = 1.8 + shown.length() * 0.055
	if who != "" and who != "Morrow":
		Sfx.play("radio" if who == "Dot" else ("whisper" if who == "Undertone" else "ui"), -10.0)
	var voice_length := Sfx.voice_duration(text, who)
	var voice_started := Sfx.play_dialogue(text, who)
	if voice_started:
		_line_time = maxf(_line_time, voice_length + 0.25)

# ---------------------------------------------------------------- HUD messages
func toast(text: String, time := 3.5) -> void:
	_toast.post(Loc.translate(text), time)

func title_card(text: String, code := "") -> void:
	transition.play(text, code)

func caption(text: String) -> void:
	if Settings.get_v("sound_captions"):
		_caption.text = "[ %s ]" % Loc.translate(text)
		_caption_time = 2.5

func prompt(text: String) -> void:
	_prompt.show_text(text)

func objective(text: String) -> void:
	_objective.set_order(text)

func show_hud(on: bool) -> void:
	hud.visible = on
	_objective.visible = on
	_prompt.visible = on
	if on:
		hud.wake()
		_objective.wake()
	else:
		_toast.clear()
		_caption.text = ""

func _process(delta: float) -> void:
	var covered: bool = modal_open() or cine.visible or directing()
	_objective.visible = hud.visible and not modal_open()
	# Notices wait underneath while a menu is open instead of covering its heading.
	_toast.visible = not modal_open()
	if covered:
		_prompt.visible = false
		_sub_panel.visible = false
		return
	_prompt.visible = hud.visible
	_sub_panel.visible = not _current.is_empty()
	_caption_time -= delta
	if _caption_time <= 0:
		_caption.text = ""
	if not _current.is_empty():
		_line_time -= delta
		if _line_time <= 0 or Input.is_action_just_pressed("skip"):
			_advance()
	elif not _queue.is_empty():
		_show_line(_queue.pop_front())

# ---------------------------------------------------------------- screen stack
func modal_open() -> bool:
	return not _modals.is_empty()

## Puts a full-screen control on the stack and pauses the game. Overlays keep the screen below visible.
func push(screen: Control, overlay := false) -> void:
	if not _modals.is_empty():
		var below: Control = _modals.back()
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner and below.is_ancestor_of(focus_owner):
			below.set_meta("focus", focus_owner)
		below.visible = overlay
	screens.add_child(screen)
	_modals.append(screen)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not Settings.get_v("reduce_motion"):
		screen.modulate.a = 0.0
		screen.create_tween().tween_property(screen, "modulate:a", 1.0, 0.16)

func scrim(alpha := 0.72) -> ColorRect:
	var shade := ColorRect.new()
	shade.color = Color(T.INK, 1.0 if alpha >= 1.0 else alpha)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	return shade

## A centred riveted plate. Returns the VBox to fill. The plate is clamped to the window
## (see _fit_modal) and its body scrolls when the content is taller than the screen.
func open_modal(title: String, width := 620, code := "", overlay := false) -> VBoxContainer:
	var shade := scrim(0.55 if overlay else 0.74)
	var panel := Plate.new()
	panel.set_meta("target_w", float(width))
	shade.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	panel.add_child(scroll)
	var outer := VBoxContainer.new()
	# Fill the plate. Without this the column shrinks to its minimum width: headings wrap,
	# and the height measured from that narrow layout leaves the plate far too tall.
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 12)
	scroll.add_child(outer)
	header(outer, title, code)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	outer.add_child(box)
	shade.resized.connect(_fit_modal.bind(panel))
	# Wrapped text only knows its height once it has its real width: measure again then.
	outer.minimum_size_changed.connect(_fit_modal.bind(panel), CONNECT_DEFERRED)
	_fit_modal(panel)
	_fit_modal.call_deferred(panel)
	push(shade, overlay)
	return box

## Sizes a modal plate to the window: never wider or taller than the screen, scrolling
## instead. Runs at open, deferred once the caller has built the content, and on resize.
func _fit_modal(panel: Control) -> void:
	if not is_instance_valid(panel) or panel.get_child_count() == 0:
		return
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0:
		return
	var target_w := float(panel.get_meta("target_w", 620))
	var eff_w := clampf(minf(target_w, view.x - 48.0), 240.0, target_w)
	var scroll: Control = panel.get_child(0)
	if scroll.get_child_count() == 0:
		return
	var outer: Control = scroll.get_child(0)
	var pad := panel.get_theme_stylebox("panel").get_minimum_size()
	var content_h := outer.get_combined_minimum_size().y + pad.y
	var eff_h := minf(content_h, maxf(view.y - 48.0, 160.0))
	eff_h = minf(eff_h, maxf(view.y - 16.0, 120.0))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -eff_w * 0.5
	panel.offset_right = eff_w * 0.5
	panel.offset_top = -eff_h * 0.5
	panel.offset_bottom = eff_h * 0.5

## Screen title with its form number and a brass rule.
func header(parent: Node, title: String, code := "") -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var head := T.label(row, Loc.translate(title).to_upper(), T.DISPLAY, 40, T.BONE)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if code != "":
		var c := T.label(row, code, T.MONO, 13, T.MUTED)
		c.size_flags_vertical = Control.SIZE_SHRINK_END
	var rule := ColorRect.new()
	rule.color = Color(T.BRASS, 0.7)
	rule.custom_minimum_size.y = 2
	parent.add_child(rule)

func close_modal() -> void:
	if _modals.is_empty():
		return
	var m: Control = _modals.pop_back()
	screens.remove_child(m)
	m.queue_free()
	if _modals.is_empty():
		get_tree().paused = false
		if main and main.playing():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		var top: Control = _modals.back()
		top.visible = true
		if top.has_meta("focus"):
			var f = top.get_meta("focus")
			if is_instance_valid(f) and f.is_visible_in_tree():
				f.grab_focus()

func close_all() -> void:
	while modal_open():
		close_modal()

func button(box: Node, text: String, cb: Callable, focus := false, variation := "") -> Button:
	var b := FxButton.new()
	b.text = Loc.translate(text)
	b.theme_type_variation = variation
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		Sfx.play("ui", -6.0)
		cb.call())
	box.add_child(b)
	if focus:
		grab_later(b)
	return b

func grab_later(c: Control) -> void:
	(func():
		if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
			c.grab_focus()).call_deferred()

func text_line(box: Node, text: String, size := 19, color := BONE, font: Font = T.BODY) -> Label:
	return T.wrapped(box, Loc.translate(text), font, size, color, 320.0)

## Simple choice dialog. options: Array of [label, Callable].
func choice(title: String, body: String, options: Array, width := 720, code := "") -> void:
	var box := open_modal(title, width, code)
	if body != "":
		text_line(box, body, 19, T.MUTED)
	var first := true
	for o in options:
		var cb: Callable = o[1]
		button(box, o[0], func():
			close_modal()
			if cb.is_valid():
				cb.call(), first)
		first = false

## Confirmation for anything that loses progress. The safe answer has focus.
func confirm(title: String, body: String, yes_text: String, cb: Callable, variation := "Danger") -> void:
	var box := open_modal(title, 560, "CONFIRM", true)
	text_line(box, body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var no := button(row, "Cancel", close_modal, true)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var yes := button(row, yes_text, func():
		close_modal()
		cb.call(), false, variation)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
