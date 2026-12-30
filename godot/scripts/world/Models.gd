extends RefCounted
## Loads the Blender-built models and swaps their materials for textured PBR versions.

const DIR := "res://assets/models/"
const TEX := "res://assets/textures/"

const METALS := ["steel", "iron", "rust", "brass", "copper", "verdigris", "green_paint", "red_paint", "blue_paint", "cream_paint", "hat"]
const CLOTH := ["vest", "vest_dk", "cardigan", "shirt", "suit", "trousers", "leather", "rag_a", "rag_b", "rag_c", "rag_d", "rubber", "glove", "wood", "wood_dk", "paper"]
const DETAIL_SCALE := {"wood": 1.4, "wood_dk": 1.4, "bone": 4.0, "bone_dk": 4.0}

static var mats := {}
static var meshes := {}

static func material(src: Material) -> Material:
	var name := src.resource_name
	if mats.has(name):
		return mats[name]
	var m: StandardMaterial3D = src.duplicate()
	m.vertex_color_use_as_albedo = true
	if m.emission_enabled:
		m.emission_energy_multiplier = maxf(1.0, m.emission_energy_multiplier)
	elif not name in ["black", "socket", "eyewhite", "deep_skin", "deep_dk", "sludge", "glass", "choir_skin", "choir_dk", "choir_maw"]:
		m.albedo_texture = load(TEX + "wear.png")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * float(DETAIL_SCALE.get(name, 2.2))
		m.normal_enabled = true
		var cloth: bool = name in CLOTH
		m.normal_texture = load(TEX + ("cloth_n.png" if cloth else "metal_n.png"))
		m.normal_scale = 0.35 if cloth else (0.55 if name in METALS else 0.4)
		if name.begins_with("wood"):
			m.albedo_texture = load(TEX + "wear.png")
			m.uv1_scale = Vector3(0.7, 4.0, 4.0)
	if name in ["deep_skin", "deep_dk"]:
		m.normal_enabled = true
		m.normal_texture = load(TEX + "water_n.png")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 1.6
		m.rim_enabled = true
		m.rim = 0.7
		m.rim_tint = 0.2
		m.emission_enabled = true
		m.emission = Color(0.0, 0.25, 0.23)
		m.emission_energy_multiplier = 0.12
	if name.begins_with("choir"):
		# Skinned: no triplanar detail (it would swim); a wet rim keeps the silhouette readable.
		m.rim_enabled = true
		m.rim = 0.65 if name == "choir_skin" else 0.3
		m.rim_tint = 0.25
		if name == "choir_skin":
			m.emission_enabled = true
			m.emission = Color(0.0, 0.3, 0.27)
			m.emission_energy_multiplier = 0.18
	if name in ["bone", "vest", "hat"]:
		m.rim_enabled = true
		m.rim = 0.18
	mats[name] = m
	return m

static func _dress(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var src: Material = n.mesh.surface_get_material(i)
			if src:
				n.set_surface_override_material(i, material(src))
	for c in n.get_children():
		_dress(c)

## Instance of a whole model file (characters).
static func scene(name: String) -> Node3D:
	var n: Node3D = load(DIR + name + ".glb").instantiate()
	_dress(n)
	return n

## Mesh of one environment-kit piece, with materials already applied.
static func mesh(kit_piece: String) -> Mesh:
	if meshes.is_empty():
		var root: Node = load(DIR + "kit.glb").instantiate()
		for c in root.find_children("*", "MeshInstance3D", true, false):
			var me: Mesh = c.mesh
			for i in me.get_surface_count():
				var src: Material = me.surface_get_material(i)
				if src:
					me.surface_set_material(i, material(src))
			meshes[str(c.name)] = me
		root.free()
	assert(meshes.has(kit_piece), "Missing kit piece " + kit_piece)
	return meshes[kit_piece]

static func piece(parent: Node, name: String, pos := Vector3.ZERO, yaw := 0.0, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(name)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = scl
	parent.add_child(mi)
	return mi
