extends CanvasLayer
## JAMAMI STUDIOS intro. Everything is drawn in code, so it stays sharp at any resolution.
## Set "Next Scene" in the Inspector, or connect to the "finished" signal.

signal finished

@export_file("*.tscn", "*.scn") var next_scene: String = ""
@export var skippable := true
@export_range(-40.0, 6.0) var volume_db := 0.0

const LENGTH := 7.5
const INK := Color("0d0b0a")
const PAPER := Color("f1e9d8")
const WHITE := Color("fbfaf4")
const GOLD := Color("d6992f")
const RED := Color("d23a26")
const GREEN := Color("85b125")
const GREY := Color("8d8d8d")

# Logo coordinates match the original 1024x1536 artwork.
const LOGO_CENTER := Vector2(509, 667)
const LOGO_SCALE := 0.86
const BLOB_CENTER := Vector2(505, 660)
const FEET := Vector2(505, 890)
const LENS := Vector2(458, 500)

const BLOB := [468,394, 508,395, 542,412, 572,438, 596,468, 598,515, 610,555, 633,587, 662,605, 700,609, 742,601, 768,611, 779,635, 768,658, 738,673, 690,683, 645,687, 620,700, 614,720, 624,745, 650,772, 675,805, 687,838, 677,860, 650,871, 620,861, 585,843, 545,836, 515,841, 492,860, 468,895, 442,922, 410,931, 383,920, 370,895, 372,865, 383,825, 391,775, 393,720, 386,678, 366,660, 330,647, 292,623, 260,592, 247,565, 256,543, 278,537, 308,548, 345,573, 375,583, 398,577, 407,558, 402,532, 393,500, 397,470, 411,443, 426,417, 446,401]
const SHADES := [385,474, 402,465, 435,458, 482,457, 507,462, 525,452, 560,443, 595,436, 619,436, 625,450, 624,482, 612,512, 592,531, 567,535, 547,524, 532,503, 520,490, 511,494, 505,515, 488,537, 463,548, 440,546, 421,532, 407,508, 398,485, 386,484]
const FRAME := [166,133, 300,130, 520,134, 700,131, 852,132, 855,400, 851,700, 854,1000, 851,1203, 600,1200, 400,1205, 170,1202, 166,900, 169,600, 164,350]
const GOLD_BOX := [193,158, 420,154, 640,158, 828,156, 826,250, 828,338, 720,341, 640,334, 500,343, 360,336, 270,347, 195,346]
const DARK_BOX := [195,352, 420,356, 829,352, 830,960, 520,966, 196,962]
const WHITE_BOX := [519,358, 640,354, 700,360, 829,357, 827,600, 830,800, 828,961, 690,965, 610,958, 519,957]
const RED_BOX := [196,977, 300,973, 450,983, 640,978, 827,982, 825,1090, 826,1176, 600,1179, 400,1174, 196,1177]

# Hand-lettering: one entry per letter, each a list of brush strokes.
const JAMAMI := [
	[[248,190, 290,189], [279,190, 281,268, 275,296, 256,307, 235,296]],
	[[316,301, 345,192, 360,191, 390,301], [330,264, 376,263]],
	[[417,302, 424,192, 457,262, 490,190, 500,301]],
	[[527,301, 562,191, 577,190, 610,301], [545,263, 594,262]],
	[[636,302, 645,192, 681,262, 718,189, 732,301]],
	[[770,192, 775,300]],
]
const STUDIOS := [
	[[301,1037, 283,1022, 255,1027, 244,1047, 255,1068, 285,1082, 299,1100, 292,1124, 268,1139, 244,1137, 231,1121]],
	[[318,1029, 388,1023], [351,1028, 355,1144]],
	[[398,1022, 397,1095, 406,1128, 429,1140, 452,1125, 457,1090, 456,1020]],
	[[490,1020, 493,1145], [490,1022, 525,1026, 553,1050, 562,1085, 551,1122, 525,1142, 493,1145]],
	[[592,1017, 590,1070, 592,1122, 610,1143, 645,1147, 683,1135]],
	[], # the spiral "O", generated below
	[[784,1029, 765,1014, 739,1018, 729,1040, 740,1062, 768,1082, 784,1103, 780,1128, 760,1141, 732,1134]],
]

var _t := 0.0
var _done := false
var _canvas: Node2D
var _audio: AudioStreamPlayer
var _cam := Transform2D.IDENTITY
var _size := Vector2(1920, 1080)
var _blob := PackedVector2Array()
var _splat := PackedVector2Array()
var _spiral := PackedVector2Array()
var _specks: Array = []
var _boil := 0


func _ready() -> void:
	layer = 100
	_blob = _resample(_smooth(_pts(BLOB), 6), 150)
	for i in _blob.size():
		var a := -1.75 + TAU * i / _blob.size()
		var r := 128.0 + 24.0 * sin(a * 5.0 + 1.0) + 62.0 * pow(maxf(0.0, sin(a * 9.0)), 4.0)
		_splat.append(BLOB_CENTER + Vector2.from_angle(a) * r)
	for i in 70:
		var k := i / 69.0
		var a := PI + k * TAU * 2.25
		_spiral.append(Vector2(668, 1076) + Vector2(cos(a) * 50.0, sin(a) * 66.0) * (0.08 + 0.92 * k))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1987
	for i in 420:
		_specks.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.8, 3.2), rng.randf_range(0.05, 0.22)])

	_canvas = Node2D.new()
	add_child(_canvas)
	_canvas.draw.connect(_draw_intro)

	_audio = AudioStreamPlayer.new()
	_audio.stream = preload("intro.ogg")
	_audio.volume_db = volume_db
	add_child(_audio)
	_audio.play()


func _process(delta: float) -> void:
	if _done:
		return
	# Clamp so a loading hitch on the first frame can't skip the opening, but
	# keep it generous: on a slow machine (very low fps while shaders compile)
	# a tight clamp makes the intro crawl and sit on its black fade-out tail.
	_t += minf(delta, 0.25)
	_canvas.queue_redraw()
	if _t >= LENGTH:
		_finish()


func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey or event is InputEventMouseButton \
		or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed()
	if not pressed or _done:
		return
	get_viewport().set_input_as_handled()
	if skippable and _t > 0.4 and _t < 6.9:
		_t = 6.9 # jump to the fade-out
		create_tween().tween_property(_audio, "volume_db", -60.0, 0.5)


func _finish() -> void:
	_done = true
	# Check first: changing scene removes the old one from the tree immediately.
	var is_main := get_tree().current_scene == self
	finished.emit()
	if next_scene != "" and is_inside_tree():
		get_tree().change_scene_to_file(next_scene) # frees us if we're the main scene
	# As the main scene with no "next_scene", stay black for your own code to take over.
	if not is_main:
		queue_free()


# ---------------------------------------------------------------- drawing

func _draw_intro() -> void:
	var t := _t
	_boil = int(t * 8.0)
	_size = _canvas.get_viewport_rect().size
	var fit := minf(_size.x / 1920.0, _size.y / 1080.0)

	# Camera: fit the logo, add impact shake, then dive into the left lens.
	var shake := Vector2.ZERO
	for hit in [[0.65, 22.0], [1.2, 18.0], [1.9, 14.0], [3.0, 14.0], [4.55, 20.0]]:
		var d: float = t - hit[0]
		if d >= 0.0 and d < 0.3:
			shake += Vector2(sin(d * 95.0), cos(d * 77.0)) * hit[1] * (1.0 - d / 0.3)
	var zoom := _seg(t, 6.15, 7.1)
	var z := pow(48.0, zoom * zoom)
	var focus := LOGO_CENTER.lerp(LENS, _ease_io(_seg(t, 6.05, 6.6)))
	var push := 1.0 + 0.035 * _seg(t, 4.6, 6.15)
	var s := LOGO_SCALE * fit * z * push
	_cam = Transform2D(0.0, Vector2(s, s), 0.0, _size * 0.5 + shake * fit - focus * s)

	# Backdrop: dark, then paper bursts out of the splat.
	_screen_rect(INK)
	var burst := _ease_out(_seg(t, 0.65, 1.15))
	if burst > 0.0:
		_use(Transform2D.IDENTITY)
		_fill(_blobby(BLOB_CENTER, burst * 2100.0, 0.06), PAPER)
		for sp in _specks:
			var p: Vector2 = sp[0] * _size
			if p.distance_to(_cam * BLOB_CENTER) < burst * 2000.0 * s:
				_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
				_canvas.draw_circle(p, sp[1] * fit, Color(INK, sp[2]))

	_draw_poster(t)
	_draw_drop(t)
	if t >= 0.65:
		_draw_blob(t)
	_draw_shades(t)
	_draw_bits(t)

	# Sunglasses flash, then the lens swallows the screen.
	var flash := _seg(t, 4.55, 4.6) - _seg(t, 4.6, 4.9)
	if flash > 0.0:
		_screen_rect(Color(WHITE, flash * 0.7))
	var out := _seg(t, 6.85, 7.15)
	if out > 0.0:
		_screen_rect(Color(0, 0, 0, out))


func _draw_poster(t: float) -> void:
	# 1. Black frame is stamped down.
	var k := _seg(t, 1.02, 1.2)
	if k <= 0.0:
		return
	_use(_about(LOGO_CENTER, Vector2.ONE * lerpf(2.4, 1.0, k * k), (1.0 - k) * -0.12))
	_fill(_wobble(_pts(FRAME), 1.8), Color(INK, k))
	if k < 1.0:
		return
	_fill(_wobble(_pts(DARK_BOX), 1.5), INK)

	# 2. White panel is rolled on like ink.
	var roll := _ease_out(_seg(t, 1.45, 1.8))
	if roll > 0.0:
		var panel := PackedVector2Array()
		for p in _pts(WHITE_BOX):
			panel.append(Vector2(p.x, 358.0 + (p.y - 358.0) * roll))
		_fill(_wobble(panel, 1.8), WHITE)
		if roll < 1.0:
			_stroke(PackedVector2Array([Vector2(510, 358 + 605 * roll), Vector2(838, 358 + 605 * roll)]), INK, 34)

	# 3. Banners slam in from above and below, then letters are stamped on.
	_banner(t, 1.68, GOLD_BOX, GOLD, -900.0, Vector2(510, 250))
	_banner(t, 2.78, RED_BOX, RED, 900.0, Vector2(510, 1078))
	for i in JAMAMI.size():
		_letter(t - (2.08 + i * 0.12), JAMAMI[i], WHITE, 31.0)
	for i in STUDIOS.size():
		if i == 5:
			var draw_in := _seg(t, 3.75, 4.2)
			if draw_in > 0.0:
				_use(_about(Vector2(668, 1076), Vector2.ONE, (1.0 - _ease_out(draw_in)) * -4.0))
				_stroke(_wobble(_spiral.slice(0, maxi(2, int(draw_in * _spiral.size()))), 0.6), INK, 13)
		else:
			_letter(t - (3.12 + i * 0.1), STUDIOS[i], INK, 25.0)


func _banner(t: float, start: float, box: Array, color: Color, from: float, mid: Vector2) -> void:
	var k := _seg(t, start, start + 0.22)
	if k <= 0.0:
		return
	var after := t - start - 0.22
	var sq := sin(after * 28.0) * exp(-after * 11.0) * 0.18 if after > 0.0 else 0.0
	var m := _about(mid, Vector2(1.0 + sq, 1.0 - sq))
	m.origin.y += from * (1.0 - k * k)
	_use(m)
	_fill(_wobble(_pts(box), 1.8), color)


func _letter(age: float, strokes: Array, color: Color, width: float) -> void:
	if age < 0.0 or strokes.is_empty():
		return
	var mid := Vector2.ZERO
	var count := 0
	for st in strokes:
		for p in _pts(st):
			mid += p
			count += 1
	mid /= count
	var k := _seg(age, 0.0, 0.3)
	_use(_about(mid, Vector2.ONE * maxf(0.01, _back(k)), (1.0 - _ease_out(k)) * 0.5))
	for st in strokes:
		var line := _pts(st)
		if line.size() >= 6: # curvy letters (J S U D L)
			line = _smooth(line, 5, false)
		_stroke(_wobble(line, 0.9), color, width)


func _draw_drop(t: float) -> void:
	var k := _seg(t, 0.15, 0.65)
	if k <= 0.0 or t >= 0.65:
		return
	var y := lerpf(-260.0, BLOB_CENTER.y, k * k)
	var stretch := 1.0 + k * 1.4
	var drop := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var p := Vector2(cos(a), sin(a)) * 46.0
		if p.y < 0.0:
			p.y *= stretch * (1.0 + pow(maxf(0.0, -sin(a)), 6.0))
			p.x *= 1.0 - 0.45 * pow(-sin(a), 2.0)
		drop.append(Vector2(BLOB_CENTER.x, y) + p)
	_use(Transform2D.IDENTITY)
	_fill(drop, GREEN)


func _draw_blob(t: float) -> void:
	# Splat -> wobbling puddle -> character.
	var morph := _elastic(_seg(t, 1.15, 2.05))
	var grow := _back(_seg(t, 0.65, 0.9))
	var pts := PackedVector2Array()
	var wave_l := sin(t * 13.0) * 0.32 * (_seg(t, 5.0, 5.2) - _seg(t, 5.9, 6.1))
	var wave_r := sin(t * 6.0) * 0.07 * _seg(t, 2.0, 2.3) * (1.0 - _seg(t, 6.0, 6.2))
	for i in _blob.size():
		var splat := BLOB_CENTER + (_splat[i] - BLOB_CENTER) * grow
		var p := splat.lerp(_blob[i], morph)
		var wl := 1.0 - smoothstep(60.0, 175.0, _blob[i].distance_to(Vector2(258, 560)))
		p = p.lerp(Vector2(395, 645) + (p - Vector2(395, 645)).rotated(wave_l), wl)
		var wr := 1.0 - smoothstep(60.0, 175.0, _blob[i].distance_to(Vector2(775, 632)))
		p = p.lerp(Vector2(610, 650) + (p - Vector2(610, 650)).rotated(wave_r), wr)
		var jelly := sin(i * TAU * 6.0 / _blob.size() + t * 18.0) * 16.0 * (1.0 - _seg(t, 0.9, 1.9))
		pts.append(p + (p - BLOB_CENTER).normalized() * jelly)

	var m := _blob_motion(t)
	_use(m)
	var shape := _wobble(pts, 1.4)
	if t > 1.2:
		var closed := shape.duplicate()
		closed.append(shape[0])
		closed.append(shape[1])
		_stroke(closed, Color(INK, _seg(t, 1.2, 1.5)), 40, false)
	_fill(shape, GREEN)

	# Ink grain on his skin.
	for i in 46:
		var p := BLOB_CENTER + Vector2(_hash(i) * 190.0 - 95.0, _hash(i + 99) * 300.0 - 150.0)
		if Geometry2D.is_point_in_polygon(p, shape):
			_dot(p, 1.5 + _hash(i + 7) * 2.5, Color(INK, 0.12))

	# Bare-faced eyes, until the shades arrive.
	var eyes := _seg(t, 1.85, 2.0)
	if eyes > 0.0 and t < 4.55:
		var blink := 0.12 if (t > 2.55 and t < 2.65) or (t > 3.5 and t < 3.6) else 1.0
		var look := Vector2(0, 0)
		if t > 2.1: look = Vector2(0, -9)     # watching JAMAMI appear
		if t > 3.05: look = Vector2(6, 10)    # watching STUDIOS
		if t > 4.1: look = Vector2(0, -12)    # uh oh, incoming
		for x in [462.0, 540.0]:
			_use(m * _about(Vector2(x, 490), Vector2(eyes, eyes * blink)))
			_dot(Vector2(x, 490), 25, WHITE)
			_dot(Vector2(x, 490) + look, 12, INK)
		# Little mouth.
		_use(m)
		if t > 4.2:
			_dot(Vector2(502, 555), 14, INK)
		else:
			_stroke(PackedVector2Array([Vector2(482, 546), Vector2(500, 556), Vector2(522, 544)]), INK, 9)
	elif t >= 4.75:
		# Smug grin.
		_stroke(_smooth(_pts([470,578, 505,596, 548,572]), 8, false), INK, 10)


func _blob_motion(t: float) -> Transform2D:
	var sq := 0.0
	for hit in [[1.2, 0.12], [1.9, 0.08], [3.0, 0.1], [4.55, 0.22]]:
		var d: float = t - hit[0]
		if d > 0.0:
			sq += sin(d * 22.0) * exp(-d * 8.0) * hit[1]
	var bop := 0.0
	var tilt := 0.0
	var on := _seg(t, 4.9, 5.1) * (1.0 - _seg(t, 5.9, 6.1))
	bop = absf(sin((t - 5.0) * PI * 4.0)) * on
	tilt = sin((t - 5.0) * PI * 2.0) * 0.06 * on
	var m := _about(FEET, Vector2(1.0 + sq, 1.0 - sq), tilt)
	m.origin.y -= bop * 16.0
	return m


func _shade_motion(t: float) -> Transform2D:
	var k := _seg(t, 4.08, 4.55)
	var m := _about(Vector2(505, 488), Vector2.ONE * lerpf(1.5, 1.0, k), (1.0 - k) * TAU)
	m.origin.y += -900.0 * (1.0 - k * k)
	return _blob_motion(t) * m


func _draw_shades(t: float) -> void:
	if t < 4.08:
		return
	_use(_shade_motion(t))
	var shape := _wobble(_pts(SHADES), 1.2)
	_fill(shape, INK)
	var closed := shape.duplicate()
	closed.append(shape[0])
	_stroke(closed, INK, 9, false)
	var a := 1.0 - _seg(t, 6.1, 6.35)
	if a > 0.0:
		var grey := Color(GREY, a)
		_stroke(_pts([421,505, 427,518, 439,527]), grey, 8)
		_stroke(_pts([533,495, 540,506, 550,512]), grey, 8)
		_stroke(_pts([410,470, 436,467]), grey, 6)
		_stroke(_pts([537,466, 558,456, 578,452]), grey, 7)
	# A shine sweeps across the lenses, ending in a twinkle.
	var sweep := _seg(t, 4.75, 5.05)
	if sweep > 0.0 and sweep < 1.0:
		var x := lerpf(380.0, 640.0, sweep)
		var bar := PackedVector2Array([Vector2(x, 420), Vector2(x + 26, 420), Vector2(x - 34, 570), Vector2(x - 60, 570)])
		for piece in Geometry2D.intersect_polygons(bar, shape):
			_fill(piece, Color(WHITE, 0.8))
	var tw := _seg(t, 4.98, 5.45)
	if tw > 0.0 and tw < 1.0:
		_star(Vector2(618, 440), sin(tw * PI) * 62.0, tw * 2.0, WHITE)


func _draw_bits(t: float) -> void:
	_use(Transform2D.IDENTITY)
	# Ink droplets flung by the splat, and confetti when the shades land.
	var d := t - 0.65
	if d > 0.0 and d < 0.7:
		for i in 22:
			var dir := Vector2.from_angle(TAU * i / 22.0 + _hash(i))
			var p := BLOB_CENTER + dir * (120.0 + _ease_out(d / 0.7) * (260.0 + 420.0 * _hash(i + 3)))
			_dot(p + Vector2(0, d * d * 500.0), (10.0 + 22.0 * _hash(i + 5)) * (1.0 - d / 0.7), GREEN)
	d = t - 4.55
	if d > 0.0 and d < 1.5:
		var colors := [GOLD, RED, GREEN, INK]
		for i in 44:
			var dir := Vector2.from_angle(TAU * _hash(i + 11))
			var p := Vector2(505, 490) + dir * (700.0 + 600.0 * _hash(i + 23)) * (1.0 - exp(-d * 3.5)) / 1.4
			p.y += d * d * 420.0
			_use(_about(p, Vector2(1.0, absf(cos(d * 9.0 + i))), d * 7.0 + i))
			var r := (11.0 + 10.0 * _hash(i + 31)) * (1.0 - _seg(d, 1.0, 1.5))
			if r > 0.5:
				_fill(PackedVector2Array([p + Vector2(-r, -r * 0.6), p + Vector2(r, -r * 0.4), p + Vector2(0, r)]), colors[i % 4])
	# Impact lines where things slam.
	for hit in [[1.2, 510.0, 1215.0], [1.9, 510.0, 135.0], [3.0, 510.0, 1200.0]]:
		var a: float = t - hit[0]
		if a > 0.0 and a < 0.25:
			_use(Transform2D.IDENTITY)
			for side in [-1.0, 1.0]:
				for j in [-1.0, 0.0, 1.0]:
					var from := Vector2(hit[1] + side * (370.0 + a * 300.0), hit[2] + j * 45.0)
					_stroke(PackedVector2Array([from, from + Vector2(side * 80.0 * (1.0 - a * 3.0), j * 25.0)]), INK, 12)


# ---------------------------------------------------------------- helpers

func _use(local: Transform2D) -> void:
	_canvas.draw_set_transform_matrix(_cam * local)


func _screen_rect(color: Color) -> void:
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_canvas.draw_rect(Rect2(Vector2.ZERO, _size), color)


func _fill(pts: PackedVector2Array, color: Color) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	_canvas.draw_colored_polygon(pts, color)
	if color.a >= 1.0:
		var edge := pts.duplicate()
		edge.append(pts[0])
		_canvas.draw_polyline(edge, color, 1.2, true)


## Thick brush stroke with rounded ends and joints.
func _stroke(pts: PackedVector2Array, color: Color, width: float, caps := true) -> void:
	if pts.size() < 2:
		return
	# Separate segments + round joints: a single polyline spikes at sharp corners.
	for i in pts.size() - 1:
		_canvas.draw_line(pts[i], pts[i + 1], color, width, true)
	for i in pts.size():
		if caps or (i > 0 and i < pts.size() - 1):
			_canvas.draw_circle(pts[i], width * 0.5, color, true, -1.0, color.a >= 1.0)


func _dot(p: Vector2, r: float, color: Color) -> void:
	if r > 0.3:
		_canvas.draw_circle(p, r, color, true, -1.0, true)


func _star(c: Vector2, r: float, rot: float, color: Color) -> void:
	if r < 2.0:
		return
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(c + Vector2.from_angle(rot + TAU * i / 8.0) * (r if i % 2 == 0 else r * 0.2))
	_fill(pts, color)


func _blobby(c: Vector2, r: float, rough: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 180:
		var a := TAU * i / 180.0
		pts.append(c + Vector2.from_angle(a) * r * (1.0 + rough * sin(a * 7.0) + rough * 0.5 * sin(a * 13.0)))
	return pts


## "Line boil": edges are re-inked 8 times a second, like a hand-printed cartoon.
func _wobble(pts: PackedVector2Array, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		out.append(pts[i] + Vector2(_hash(i * 2 + _boil * 131) - 0.5, _hash(i * 2 + 1 + _boil * 131) - 0.5) * amount * 2.0)
	return out


func _hash(n: int) -> float:
	return fposmod(sin(n * 12.9898 + 4.1414) * 43758.5453, 1.0)


func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


func _smooth(p: PackedVector2Array, steps: int, loop := true) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in (n if loop else n - 1):
		var a := p[posmod(i - 1, n) if loop else maxi(i - 1, 0)]
		var d := p[(i + 2) % n if loop else mini(i + 2, n - 1)]
		for s in steps:
			out.append(p[i].cubic_interpolate(p[(i + 1) % n], a, d, float(s) / steps))
	if not loop:
		out.append(p[n - 1])
	return out


func _resample(p: PackedVector2Array, count: int) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 2.0
	for v in p:
		curve.add_point(v)
	curve.add_point(p[0])
	var out := PackedVector2Array()
	for i in count:
		out.append(curve.sample_baked(curve.get_baked_length() * i / count))
	return out


## Scale and rotate around a pivot point.
func _about(pivot: Vector2, scale_by: Vector2, rot := 0.0) -> Transform2D:
	return Transform2D(rot, pivot) * Transform2D().scaled(scale_by) * Transform2D(0.0, -pivot)


func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_io(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


func _back(x: float) -> float:
	return 1.0 + 2.9 * pow(x - 1.0, 3.0) + 1.9 * pow(x - 1.0, 2.0)


func _elastic(x: float) -> float:
	if x <= 0.0 or x >= 1.0:
		return x
	return 1.0 - pow(2.0, -8.0 * x) * cos(x * 14.0)
