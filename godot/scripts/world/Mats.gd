extends RefCounted
## Cached materials and small mesh helpers shared by levels and character rigs.

const SURFACE := preload("res://shaders/surface.gdshader")
const WATER := preload("res://shaders/water.gdshader")
const WATER_LITE := preload("res://shaders/water_lite.gdshader")

static var cache := {}

static func flat(color: Color, rough := 0.6, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var key := "f%s%f%f%f" % [color.to_html(), rough, metal, emit]
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if emit > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emit
		elif color.a >= 1.0:
			# Every solid prop picks up wear and surface relief.
			m.albedo_texture = load("res://assets/textures/wear.png")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 1.6
			m.normal_enabled = true
			m.normal_texture = load("res://assets/textures/metal_n.png")
			m.normal_scale = 0.45
		cache[key] = m
	return cache[key]

static func surface(set_name: String, a: Color, b: Color, ratio := 0.3, params := {}) -> ShaderMaterial:
	var key := "s%s%s%s%f%s" % [set_name, a.to_html(), b.to_html(), ratio, params]
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = SURFACE
		m.set_shader_parameter("data_tex", load("res://assets/textures/%s_d.png" % set_name))
		m.set_shader_parameter("normal_tex", load("res://assets/textures/%s_n.png" % set_name))
		m.set_shader_parameter("grime_tex", load("res://assets/textures/grime.png"))
		m.set_shader_parameter("color_a", a)
		m.set_shader_parameter("color_b", b)
		m.set_shader_parameter("b_ratio", ratio)
		m.set_shader_parameter("tex_scale", {"tile": 0.62, "brick": 0.5, "ceramic": 0.55, "block": 0.5, "plank": 0.6, "flag": 0.34}[set_name])
		for p in params:
			m.set_shader_parameter(p, params[p])
		cache[key] = m
	return cache[key]

static func masonry(a: Color, b: Color, tile := 0.5, rough := 0.28, _mottling := 0.55) -> ShaderMaterial:
	return surface("tile" if tile < 0.6 else "block", a, b, 0.45, {"rough_mul": clampf(rough * 3.0, 0.6, 1.4)})

static func water(flow := Vector2(0.05, 0.12), alpha := 0.8, dark := false, body := false) -> ShaderMaterial:
	var key := "w%s%f%s%s" % [flow, alpha, dark, body]
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = WATER
		m.set_shader_parameter("normal_tex", load("res://assets/textures/water_n.png"))
		m.set_shader_parameter("grime_tex", load("res://assets/textures/grime.png"))
		m.set_shader_parameter("flow", flow)
		m.set_shader_parameter("alpha", alpha)
		m.set_shader_parameter("use_vertex_flow", body)
		if dark:
			m.set_shader_parameter("shallow", Color(0.0, 0.2, 0.22))
			m.set_shader_parameter("deep", Color(0.0, 0.015, 0.025))
			m.set_shader_parameter("glow", 0.08)
		cache[key] = m
	style_water(cache[key])
	return cache[key]

## Very Low swaps in a water shader that never copies the screen; otherwise reflections toggle.
static func style_water(m: ShaderMaterial) -> void:
	var want: Shader = WATER_LITE if Settings.get_v("water_lite") else WATER
	if m.shader != want:
		m.shader = want
	m.set_shader_parameter("reflections", bool(Settings.get_v("high_quality")) or OS.get_environment("LSB_FX") == "refl")

static func set_water_ripples(data: PackedVector4Array) -> void:
	for key in cache:
		if key.begins_with("w"):
			cache[key].set_shader_parameter("ripples", data)

static func add(parent: Node, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func box(parent: Node, size: Vector3, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, mat, pos, rot)

static func cyl(parent: Node, radius: float, height: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, top := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0.0 else top
	m.height = height
	m.radial_segments = 14
	m.rings = 1
	return add(parent, m, mat, pos, rot)

static func ball(parent: Node, radius: float, mat: Material, pos := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 20
	m.rings = 10
	return add(parent, m, mat, pos, Vector3.ZERO, scl)

static func ring(parent: Node, inner: float, outer: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.ring_segments = 8
	return add(parent, m, mat, pos, rot)

static func node(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n
