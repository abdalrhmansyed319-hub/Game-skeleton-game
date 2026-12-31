extends Control
## The title lock-up. A waterline cuts through BELOW: what is under it turns verdigris and ripples.
const T := preload("res://scripts/ui/style/Tokens.gd")

const SHADER := "shader_type canvas_item;
uniform float waterline = 0.745;
uniform float motion = 1.0;
uniform vec4 deep : source_color;
uniform float height = 250.0;
varying float y;
void vertex() { y = VERTEX.y / height; }
void fragment() {
	vec4 c = COLOR;
	if (y > waterline) {
		float d = (y - waterline) / (1.0 - waterline);
		vec2 off = vec2(sin(TIME * 1.7 * motion + y * 90.0) * 3.0 * d * TEXTURE_PIXEL_SIZE.x, 0.0);
		c.a *= texture(TEXTURE, UV + off).a / max(texture(TEXTURE, UV).a, 0.001);
		c.rgb = mix(c.rgb, deep.rgb, 0.55 + 0.45 * d);
		c.a = clamp(c.a, 0.0, 1.0) * (1.0 - d * 0.35);
	}
	COLOR = c;
}"

var _line: Control

func _ready() -> void:
	custom_minimum_size = Vector2(560, 266)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("deep", T.TEAL)
	m.set_shader_parameter("height", 266.0)
	m.set_shader_parameter("motion", 0.0 if Settings.get_v("reduce_motion") else 1.0)
	material = m
	_line = Control.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_line)
	_line.draw.connect(_draw_line)

func _process(_d: float) -> void:
	_line.queue_redraw()

func _draw() -> void:
	draw_string(T.DISPLAY, Vector2(0, 104), Loc.translate("LAST SHIFT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 118, T.BONE)
	draw_string(T.DISPLAY, Vector2(0, 242), Loc.translate("BELOW"), HORIZONTAL_ALIGNMENT_LEFT, -1, 148, T.BONE)

func _draw_line() -> void:
	var t := 0.0 if Settings.get_v("reduce_motion") else Time.get_ticks_msec() / 1000.0
	var y := 266.0 * 0.745
	var pts := PackedVector2Array()
	for i in 71:
		var x := i * 8.0 - 6.0
		pts.append(Vector2(x, y + sin(t * 1.8 + i * 0.55) * 1.6))
	_line.draw_polyline(pts, Color(T.TEAL, 0.75), 1.5, true)
	var w := T.DISPLAY.get_string_size(Loc.translate("BELOW"), HORIZONTAL_ALIGNMENT_LEFT, -1, 148).x
	_line.draw_string(T.MONO, Vector2(w + 22, y - 6), Loc.translate("WATER LEVEL"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, T.TEAL)
	_line.draw_string(T.MONO, Vector2(w + 22, y + 14), "-38.6 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, T.MUTED)
