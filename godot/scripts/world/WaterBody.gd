extends RefCounted
## Builds continuous water meshes. Neighbouring cells share one surface: flow is blended between
## cell centres and each vertex knows how far it is from a bank, so there are no tile seams.

const M := preload("res://scripts/world/Mats.gd")
const SUB := 8

## cells: Dictionary Vector2i -> flow Vector2. Cells in `solid` are banks even if listed.
static func from_cells(cells: Dictionary, cell: float, y: float, solid := {}) -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var lookup := {}
	var step := cell / SUB
	for c: Vector2i in cells:
		var base := Vector2i(c.x * SUB, c.y * SUB)
		for j in SUB:
			for i in SUB:
				var quad: Array = []
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var g: Vector2i = base + Vector2i(i, j) + d
					if not lookup.has(g):
						var p := Vector2(g) * step
						var f := _flow_at(cells, p, cell)
						var s := _shore_at(cells, solid, p, cell)
						lookup[g] = verts.size()
						verts.append(Vector3(p.x, y, p.y))
						normals.append(Vector3.UP)
						colors.append(Color(f.x * 0.5 + 0.5, f.y * 0.5 + 0.5, clampf(s / 1.2, 0.0, 1.0), 1.0))
					quad.append(lookup[g])
				indices.append_array(PackedInt32Array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]]))
	return _mesh(verts, normals, colors, indices)

## A free rectangle of water (set pieces). `flow` is uniform; banks are the rectangle's edges.
static func rect(size: Vector2, flow := Vector2.ZERO, spacing := 0.3) -> ArrayMesh:
	var nx := maxi(2, int(size.x / spacing))
	var nz := maxi(2, int(size.y / spacing))
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			var p := Vector2(size.x * i / nx, size.y * j / nz) - size / 2.0
			var s := minf(size.x / 2.0 - absf(p.x), size.y / 2.0 - absf(p.y))
			verts.append(Vector3(p.x, 0, p.y))
			normals.append(Vector3.UP)
			colors.append(Color(flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5, clampf(s / 1.2, 0.0, 1.0), 1.0))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + nx + 1
			indices.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))
	return _mesh(verts, normals, colors, indices)

static func _mesh(verts, normals, colors, indices) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m

static func instance(parent: Node, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Waves move vertices: keep the bounds generous.
	mi.extra_cull_margin = 1.0
	parent.add_child(mi)
	return mi

static func _flow_at(cells: Dictionary, p: Vector2, cell: float) -> Vector2:
	var g := p / cell - Vector2(0.5, 0.5)
	var i := Vector2i(floori(g.x), floori(g.y))
	var f := g - Vector2(i)
	var sum := Vector2.ZERO
	var total := 0.0
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var c: Vector2i = i + d
		if not cells.has(c):
			continue
		var w: float = (f.x if d.x == 1 else 1.0 - f.x) * (f.y if d.y == 1 else 1.0 - f.y) + 0.001
		sum += cells[c] * w
		total += w
	return sum / total if total > 0.0 else Vector2.ZERO

static func _shore_at(cells: Dictionary, solid: Dictionary, p: Vector2, cell: float) -> float:
	var home := Vector2i(floori(p.x / cell), floori(p.y / cell))
	var best := 1.2
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var c: Vector2i = home + Vector2i(dx, dy)
			if cells.has(c) and not solid.has(c):
				continue
			var lo := Vector2(c) * cell
			var q := p.clamp(lo, lo + Vector2(cell, cell))
			best = minf(best, p.distance_to(q))
	return best
