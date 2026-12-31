extends Control
const T := preload("res://scripts/ui/style/Tokens.gd")
const Diorama := preload("res://scripts/ui/Diorama.gd")
## Story card sequences over live 3D scenes (opening, epilogues, credits). Pausable and skippable.
## card: {"art": String, "speaker": String, "text": String, "time": float}

var cards: Array = []
var index := 0
var on_done := Callable()
var paused := false
var _t := 0.0
var _card_t := 0.0
var _card_len := 7.0
var stage: SubViewportContainer

func _ready() -> void:
	stage = Diorama.new()
	add_child(stage)


func play(list: Array, done := Callable()) -> void:
	Sfx.stop_dialogue()
	cards = list
	index = 0
	on_done = done
	paused = false
	_card_t = 0.0
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_start_card()

func finish() -> void:
	Sfx.stop_dialogue()
	visible = false
	if stage:
		stage.clear()
	get_tree().paused = false
	var cb := on_done
	on_done = Callable()
	if cb.is_valid():
		cb.call()

func next() -> void:
	index += 1
	_card_t = 0.0
	if index >= cards.size():
		finish()
		return
	_start_card()

func _start_card() -> void:
	_card_t = 0.0
	if index >= cards.size():
		return
	var card: Dictionary = cards[index]
	var text := str(card.get("text", ""))
	var speaker := str(card.get("speaker", ""))
	_card_len = float(card.get("time", 7.0))
	var voice_length := Sfx.voice_duration(text, speaker)
	if Sfx.play_dialogue(text, speaker):
		_card_len = maxf(_card_len, voice_length + 0.25)

func _process(delta: float) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed("pause"):
		paused = not paused
	if not paused:
		_t += delta
		_card_t += delta
		if index < cards.size() and _card_t > _card_len:
			next()
		if visible and _card_t > 0.3 and (Input.is_action_just_pressed("skip") or Input.is_action_just_pressed("use") or Input.is_action_just_pressed("interact")):
			next()
	if visible and index < cards.size():
		stage.show_scene(cards[index].get("art", "black"))
	queue_redraw()

func _draw() -> void:
	if index >= cards.size():
		return
	var card: Dictionary = cards[index]
	var w := size.x
	var h := size.y
	var f: Font = T.MEDIUM
	var fs := int(Settings.get_v("subtitle_size")) + 4
	var speaker: String = card.get("speaker", "")
	# Display follows the Arabic layer; _start_card still voices the English card text.
	var body_text := Loc.translate(str(card.get("text", "")))
	# Measure the card text first so the backing band always covers every line,
	# then outline the text so it stays readable on bright scenes.
	var tw := minf(maxf(w * 0.76, 200.0), 1100.0)
	tw = minf(tw, maxf(w - 24.0, 120.0))
	var block_h := f.get_multiline_string_size(body_text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs).y
	if speaker != "":
		block_h += fs + 8.0
	var top := h - 44.0 - block_h - 14.0
	var grad_top := maxf(top - 18.0, h * 0.3)
	# Letterbox and a short fade between cards.
	draw_rect(Rect2(0, 0, w, h * 0.07), Color.BLACK)
	draw_rect(Rect2(0, grad_top, w, h - grad_top), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(1.0 - _card_t * 1.6, 0.0, 1.0)))
	var x := (w - tw) * 0.5
	var y := maxf(top, grad_top + 18.0)
	if speaker != "":
		var who_shown := Loc.speaker_name(speaker).to_upper()
		draw_string_outline(T.HEADING, Vector2(x, y + T.HEADING.get_ascent(fs)), who_shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 7, Color.BLACK)
		draw_string(T.HEADING, Vector2(x, y + T.HEADING.get_ascent(fs)), who_shown, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, T.AMBER)
		y += fs + 8.0
	draw_multiline_string_outline(f, Vector2(x, y + f.get_ascent(fs)), body_text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 6, 7, Color.BLACK)
	draw_multiline_string(f, Vector2(x, y + f.get_ascent(fs)), body_text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 6, T.BONE)
	var hint := "PAUSED - press %s to resume" % Settings.key_label("pause") if paused else "[%s] continue    [%s] pause" % [Settings.key_label("skip"), Settings.key_label("pause")]
	var hw := minf(520.0, w - 24.0)
	draw_string_outline(T.MONO, Vector2(w - 12.0 - hw, h - 14), hint, HORIZONTAL_ALIGNMENT_RIGHT, hw, 13, 4, Color.BLACK)
	draw_string(T.MONO, Vector2(w - 12.0 - hw, h - 14), hint, HORIZONTAL_ALIGNMENT_RIGHT, hw, 13, T.MUTED)
	T.hazard(self, Rect2(w * 0.5 - 40, grad_top - 3, 80, 6))
