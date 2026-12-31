extends Control
## Restrained HUD: spine integrity and held tool appear when relevant, then fade.
const T := preload("res://scripts/ui/style/Tokens.gd")

var noise_level := 0       # 1 noticeable, 2 loud
var noise_time := 0.0
var surge_time := 0.0
var flash := 0.0
var hit_marker := 0.0   # a short cross at centre when a blow connects
var marker_screen := Vector2.ZERO
var marker_visible := false
var marker_dist := 0.0
var tuner_bands: Array = []   # ["steady","pulsing","silent"] or empty
var tuner_note := ""
var hand_mode := false
var hose_attached := false
var crosshair := false
var _t := 0.0

var _show_health := 6.0
var _show_tool := 6.0
var _last := []

func _ready() -> void:
	Game.noise_made.connect(_on_noise)
	Game.health_changed.connect(func(): _show_health = 5.0)
	Game.inventory_changed.connect(_on_inventory)

func wake() -> void:
	_show_health = 6.0
	_show_tool = 6.0

func _on_inventory() -> void:
	var now := [Game.current_tool, Game.charges, Game.cans, Game.tape, Game.parts]
	if now != _last:
		if not _last.is_empty() and (now[3] != _last[3] or now[4] != _last[4]):
			_show_health = 5.0
		_show_tool = 5.0
		_last = now

func _on_noise(_pos: Vector3, radius: float) -> void:
	if radius >= 8.0:
		var lvl := 2 if radius >= 16.0 else 1
		if lvl >= noise_level or noise_time <= 0:
			noise_level = lvl
		noise_time = 1.2

func _process(delta: float) -> void:
	_t += delta
	noise_time -= delta
	surge_time -= delta
	flash = maxf(0.0, flash - delta * 2.0)
	hit_marker = maxf(0.0, hit_marker - delta)
	_show_health -= delta
	_show_tool -= delta
	if crosshair:
		_show_tool = maxf(_show_tool, 1.0)
	queue_redraw()

func _text(pos: Vector2, s: String, size_ := 18, col := T.BONE, f: Font = T.MEDIUM, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	s = Loc.translate(s)
	draw_string_outline(f, pos, s, align, width, size_, 5, Color(T.INK, col.a * 0.9))
	draw_string(f, pos, s, align, width, size_, col)

func _width(s: String, f: Font, size_: int) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x

func _draw() -> void:
	_draw_condition()
	_draw_tool()
	if noise_time > 0:
		var p := Vector2(size.x - 74, size.y - 150)
		var col := T.RED if noise_level == 2 else T.AMBER
		col.a = clampf(noise_time * 3.0, 0.0, 1.0)
		for i in 9:
			var h: float = (4.0 + 10.0 * noise_level * absf(sin(i * 1.7 + _t * 11.0))) * (1.0 - absf(i - 4) / 6.0)
			draw_rect(Rect2(p.x - 36 + i * 8.0, p.y - h, 4, h * 2.0), col)
		_text(p + Vector2(-50, -26), "LOUD" if noise_level == 2 else "NOISE", 13, col, T.MONO_BOLD, HORIZONTAL_ALIGNMENT_CENTER, 100)
	_draw_awareness()
	if crosshair:
		var c := size / 2.0
		for i in 4:
			draw_arc(c, 11, i * PI / 2.0 + 0.35, (i + 1) * PI / 2.0 - 0.35, 8, T.AMBER, 2.0, true)
		draw_circle(c, 1.8, T.BONE)
	if marker_visible and Settings.get_v("objective_marker"):
		var m := marker_screen
		var pts := PackedVector2Array([m + Vector2(0, -11), m + Vector2(9, 0), m + Vector2(0, 11), m + Vector2(-9, 0), m + Vector2(0, -11)])
		draw_polyline(pts, T.INK, 5.0, true)
		draw_polyline(pts, T.AMBER, 2.0, true)
		draw_circle(m, 2.5, T.AMBER)
		_text(m + Vector2(-30, 29), Loc.translate("%d m") % int(marker_dist), 13, T.BONE, T.MONO_BOLD, HORIZONTAL_ALIGNMENT_CENTER, 60)
	if not tuner_bands.is_empty():
		_draw_tuner()
	if hand_mode:
		var s := Loc.translate("HAND CONTROL     [%s] recall     [%s] use") % [Settings.key_label("hand"), Settings.key_label("interact")]
		var w := _width(s, T.MONO_BOLD, 16) + 44.0
		var r := Rect2((size.x - w) / 2.0, 58, w, 36)
		draw_rect(r, Color(T.INK, 0.85))
		draw_rect(r, T.BRASS, false, 1.0)
		_text(r.position + Vector2(22, 24), s, 16, T.AMBER, T.MONO_BOLD)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.5), false, 60.0)
	var strength := float(Settings.get_v("flash_strength"))
	if surge_time > 0:
		var a := clampf(surge_time, 0.0, 1.0) * 0.25 * strength
		var off := sin(_t * 30.0) * 8.0 * strength
		draw_rect(Rect2(Vector2(off, 0), size), Color(0.0, 0.66, 0.58, a * 0.6))
		for i in 9:
			var y := fmod(i * 131.0 + _t * 200.0, size.y)
			draw_rect(Rect2(0, y, size.x, 3), Color(1, 0.2, 0.2, a))
			draw_rect(Rect2(0, y + 5, size.x, 3), Color(0.1, 0.8, 1, a))
		_text(Vector2(0, 196), "ECHO SURGE", 26, T.TEAL, T.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if hit_marker > 0:
		var c := size / 2.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * 8.0, c + d * 18.0, Color(1.0, 0.86, 0.4, minf(1.0, hit_marker * 5.0)), 3.0)
	if flash > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(T.RED, flash * 0.5 * strength))

## Bottom left: one vertebra per health segment, repair tape beneath. Hidden while all is well.
func _draw_condition() -> void:
	var hurt := Game.health < Game.max_health()
	var a := 1.0 if hurt else clampf(_show_health, 0.0, 1.0)
	if a <= 0.0:
		return
	var base := Vector2(42, size.y - 70)
	_text(base + Vector2(-12, -24), "SPINE", 12, Color(T.MUTED, a), T.MONO_BOLD)
	for i in Game.max_health():
		var p := base + Vector2(i * 31, 0)
		var on := i < Game.health
		var c := Color(T.BONE, a) if on else Color(T.RED, 0.45 * a)
		var shape := PackedVector2Array()
		for v in [Vector2(-12, -5), Vector2(-6, -11), Vector2(6, -11), Vector2(12, -5), Vector2(7, 1), Vector2(10, 10), Vector2(0, 6), Vector2(-10, 10), Vector2(-7, 1)]:
			shape.append(p + v)
		if on:
			draw_colored_polygon(shape, c)
		shape.append(shape[0])
		draw_polyline(shape, Color(T.INK, a) if on else c, 1.5, true)
	_text(base + Vector2(-12, 36), Loc.translate("TAPE %d/%d  [%s]    BRASS %d") % [Game.tape, Game.max_tape(), Settings.key_label("heal"), Game.parts], 14, Color(T.BONE, a), T.MONO)

## Bottom right: equipment tag for the tool in hand.
func _draw_tool() -> void:
	if Game.current_tool == "":
		return
	var a := clampf(_show_tool, 0.0, 1.0) * 0.55 + 0.45
	var name_: String = Loc.translate(Game.TOOL_NAMES[Game.current_tool]).to_upper()
	var sub := "EQ-%02d" % (Game.TOOL_ORDER.find(Game.current_tool) + 1)
	match Game.current_tool:
		"sealant": sub += Loc.translate("  CHARGE %d/%d") % [Game.charges, Game.max_charges()]
		"can": sub += "  x%d" % Game.cans
		"hose": sub += Loc.translate("  CONNECTED") if hose_attached else Loc.translate("  NEEDS BLUE OUTLET")
	var w := maxf(_width(name_, T.HEADING, 26), _width(sub, T.MONO, 13)) + 36.0
	var r := Rect2(size.x - w - 30, size.y - 92, w, 62)
	draw_rect(r, Color(T.INK, 0.72 * a))
	draw_rect(Rect2(r.end.x - 3, r.position.y, 3, r.size.y), Color(T.AMBER, a))
	T.rivet(self, r.position + Vector2(10, 10), Color(T.BRASS, a))
	_text(r.position + Vector2(20, 27), name_, 26, Color(T.BONE, a), T.HEADING)
	_text(r.position + Vector2(20, 49), sub, 13, Color(T.AMBER, a), T.MONO)

## An eye that opens as something notices Morrow.
func _draw_awareness() -> void:
	var lvl = UI.main.level
	if lvl == null or lvl.player == null:
		return
	var best := 0.0
	for e in lvl.enemies:
		if e.state != "dispersed" and e.global_position.distance_to(lvl.player.global_position) < 16.0:
			best = maxf(best, 1.0 if e.hunting() else e.awareness)
	var player_hidden: bool = lvl.player.mode == "hidden"
	if best <= 0.02 and not player_hidden:
		return
	var c := Vector2(size.x / 2.0, 120.0)
	draw_circle(c + Vector2(0, 10), 44.0, Color(T.INK, 0.45))
	var col := T.TEAL if player_hidden else T.AMBER.lerp(Color("ff4a30"), best)
	var open := 0.12 if player_hidden else 0.15 + 0.85 * best
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 17:
		var x := -28.0 + i * 3.5
		var y := 15.0 * open * (1.0 - pow(x / 28.0, 2.0))
		top.append(c + Vector2(x, -y))
		bottom.append(c + Vector2(x, y))
	draw_polyline(top, col, 3.0, true)
	draw_polyline(bottom, col, 3.0, true)
	draw_circle(c, 6.0 * open, col)
	draw_rect(Rect2(c + Vector2(-30, 24), Vector2(60.0 * best, 4)), col)
	var word := "HIDDEN" if player_hidden else ("SEEN" if best >= 1.0 else "noticed")
	_text(c + Vector2(-60, 48), word.to_upper(), 13, col, T.MONO_BOLD, HORIZONTAL_ALIGNMENT_CENTER, 120)

## Tuner panel rect: kept fully on screen at any window size.
func tuner_rect() -> Rect2:
	var w := clampf(size.x - 24.0, 240.0, 390.0)
	var origin := Vector2(size.x - w - 24.0, size.y - 320.0)
	origin.x = maxf(12.0, origin.x)
	origin.y = maxf(12.0, origin.y)
	return Rect2(origin, Vector2(w, 198.0))

func _draw_tuner() -> void:
	var names := ["LOW", "MIDDLE", "HIGH"]
	var r := tuner_rect()
	# Draw in the authored 390x198 space, scaled down on narrow windows.
	var k := r.size.x / 390.0
	draw_set_transform(r.position, 0.0, Vector2(k, k))
	var origin := Vector2.ZERO
	r = Rect2(Vector2.ZERO, Vector2(390, 198))
	draw_rect(r, Color(T.INK, 0.93))
	draw_rect(r, T.BRASS, false, 2.0)
	for p in [Vector2(9, 9), Vector2(381, 9), Vector2(9, 189), Vector2(381, 189)]:
		T.rivet(self, origin + p)
	_text(origin + Vector2(22, 30), "RESONANCE TUNER", 20, T.TEAL, T.HEADING)
	for i in 3:
		var y := origin.y + 64 + i * 38
		var mode: String = tuner_bands[i]
		_text(Vector2(origin.x + 18, y + 5), names[i], 13, T.BONE, T.MONO)
		draw_rect(Rect2(origin.x + 86, y - 14, 180, 28), Color("0d2427"))
		if Settings.get_v("tuner_visual"):
			var pts := PackedVector2Array()
			for x in 60:
				var amp := 0.0
				match mode:
					"steady": amp = 1.0
					"pulsing": amp = 1.0 if fmod(x / 60.0 * 3.0 + _t * 1.5, 1.0) < 0.5 else 0.0
					"noisy": amp = absf(sin(x * 12.9898 + _t * 9.0))
				pts.append(Vector2(origin.x + 88 + x * 2.95, y + sin(x * 0.9 + _t * 10.0) * 11.0 * amp))
			draw_polyline(pts, T.TEAL, 2.0, true)
			_text(Vector2(origin.x + 278, y + 5), mode.to_upper(), 14, T.AMBER, T.MONO_BOLD)
		else:
			var level := 0.0 if mode == "silent" else (1.0 if mode == "steady" else (1.0 if fmod(_t, 0.66) < 0.33 else 0.1))
			draw_rect(Rect2(origin.x + 90, y - 8, 172 * level, 16), T.TEAL)
	_text(origin + Vector2(22, 182), tuner_note, 14)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
