"""Mesh building helpers for Last Shift Below assets. All coordinates are Godot space
(Y up, -Z forward); conversion to Blender space happens when the mesh is created."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree

V = Vector
MATS = {
    # name: (rgb, roughness, metallic, emission)
    "bone": ((0.82, 0.78, 0.66), 0.55, 0.0, 0), "bone_dk": ((0.45, 0.40, 0.30), 0.7, 0.0, 0),
    "socket": ((0.035, 0.025, 0.02), 0.9, 0.0, 0), "eye": ((1.0, 0.72, 0.25), 0.3, 0.0, 4.0),
    "tooth": ((0.93, 0.91, 0.82), 0.35, 0.0, 0), "vest": ((0.86, 0.33, 0.07), 0.8, 0.0, 0),
    "vest_dk": ((0.50, 0.19, 0.06), 0.85, 0.0, 0), "reflect": ((0.82, 0.90, 0.62), 0.22, 0.55, 0.35),
    "hat": ((0.95, 0.66, 0.06), 0.34, 0.1, 0), "lens": ((1.0, 0.95, 0.75), 0.1, 0.0, 3.0),
    "leather": ((0.23, 0.13, 0.06), 0.65, 0.0, 0), "rubber": ((0.075, 0.062, 0.05), 0.55, 0.0, 0),
    "steel": ((0.45, 0.47, 0.48), 0.36, 0.9, 0), "iron": ((0.16, 0.15, 0.14), 0.55, 0.75, 0),
    "rust": ((0.36, 0.17, 0.07), 0.75, 0.45, 0), "brass": ((0.70, 0.50, 0.18), 0.32, 0.92, 0),
    "copper": ((0.55, 0.27, 0.14), 0.4, 0.9, 0), "verdigris": ((0.18, 0.42, 0.34), 0.7, 0.3, 0),
    "green_paint": ((0.10, 0.27, 0.20), 0.45, 0.35, 0), "red_paint": ((0.55, 0.07, 0.045), 0.4, 0.3, 0),
    "blue_paint": ((0.07, 0.24, 0.45), 0.4, 0.35, 0), "cream_paint": ((0.72, 0.68, 0.52), 0.5, 0.2, 0),
    "wood": ((0.33, 0.19, 0.09), 0.65, 0.0, 0), "wood_dk": ((0.17, 0.095, 0.05), 0.7, 0.0, 0),
    "paper": ((0.85, 0.80, 0.65), 0.9, 0.0, 0.04), "concrete": ((0.35, 0.34, 0.31), 0.85, 0.0, 0),
    "brick": ((0.36, 0.14, 0.07), 0.7, 0.0, 0), "brick2": ((0.22, 0.10, 0.06), 0.55, 0.0, 0),
    "glaze": ((0.55, 0.34, 0.07), 0.16, 0.05, 0), "stone": ((0.24, 0.22, 0.19), 0.7, 0.0, 0),
    "black": ((0.015, 0.015, 0.018), 0.4, 0.1, 0), "glass": ((0.55, 0.80, 0.80), 0.05, 0.2, 0.15),
    "teal_glow": ((0.10, 0.95, 0.82), 0.25, 0.0, 2.6), "amber_glow": ((1.0, 0.62, 0.18), 0.3, 0.0, 3.0),
    "red_glow": ((1.0, 0.16, 0.08), 0.3, 0.0, 3.0), "green_glow": ((0.3, 1.0, 0.55), 0.3, 0.0, 2.5),
    "blue_glow": ((0.15, 0.55, 1.0), 0.15, 0.0, 4.0), "skin": ((0.66, 0.43, 0.31), 0.62, 0.0, 0),
    "skin2": ((0.72, 0.52, 0.39), 0.62, 0.0, 0), "lips": ((0.45, 0.19, 0.16), 0.5, 0.0, 0),
    "hair_grey": ((0.55, 0.56, 0.60), 0.45, 0.15, 0), "hair_dark": ((0.07, 0.05, 0.04), 0.45, 0.1, 0),
    "eyewhite": ((0.85, 0.84, 0.80), 0.2, 0.0, 0), "cardigan": ((0.10, 0.30, 0.17), 0.9, 0.0, 0),
    "shirt": ((0.80, 0.77, 0.66), 0.8, 0.0, 0), "suit": ((0.045, 0.06, 0.095), 0.65, 0.0, 0),
    "trousers": ((0.06, 0.055, 0.06), 0.8, 0.0, 0), "glove": ((0.82, 0.82, 0.78), 0.6, 0.0, 0),
    "rag_a": ((0.11, 0.105, 0.075), 0.95, 0.0, 0), "rag_b": ((0.16, 0.07, 0.055), 0.95, 0.0, 0),
    "rag_c": ((0.06, 0.11, 0.12), 0.95, 0.0, 0), "rag_d": ((0.19, 0.16, 0.11), 0.95, 0.0, 0),
    "deep_skin": ((0.015, 0.17, 0.17), 0.08, 0.45, 0.05), "deep_dk": ((0.01, 0.07, 0.08), 0.15, 0.3, 0),
    "sludge": ((0.045, 0.065, 0.02), 0.12, 0.25, 0), "moss": ((0.09, 0.16, 0.05), 0.95, 0.0, 0),
}


def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    rgb, rough, metal, emit = MATS[name]
    lin = tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb)
    rgb = lin
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*rgb, 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def rot(deg):
    return Euler([math.radians(a) for a in deg], "XYZ").to_matrix()


def spline(pts, n=8):
    """Catmull-Rom through pts."""
    pts = [V(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out


class B:
    """Accumulates geometry with per-face material names."""

    def __init__(self):
        self.v = []
        self.f = []
        self.m = []

    def add(self, verts, faces, mat):
        o = len(self.v)
        self.v += [V(p) for p in verts]
        for fc in faces:
            self.f.append([o + i for i in fc])
            self.m.append(mat)

    def merge(self, other, offset=(0, 0, 0), r=None, scale=(1, 1, 1)):
        o = len(self.v)
        R = rot(r) if r else Matrix.Identity(3)
        for p in other.v:
            self.v.append(R @ V((p.x * scale[0], p.y * scale[1], p.z * scale[2])) + V(offset))
        self.f += [[o + i for i in fc] for fc in other.f]
        self.m += other.m
        return self

    def box(self, c, s, mat, r=None, bevel=None, seg=2):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co.x *= s[0]; v.co.y *= s[1]; v.co.z *= s[2]
        bv = min(s) * 0.12 if bevel is None else bevel
        if bv > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bv, offset_type="OFFSET", segments=seg, profile=0.5, affect="EDGES")
        bm.verts.index_update()
        R = rot(r) if r else Matrix.Identity(3)
        self.add([R @ v.co + V(c) for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], mat)
        bm.free()
        return self

    def sphere(self, c, radii, mat, u=20, w=12, fn=None, r=None):
        if isinstance(radii, (int, float)):
            radii = (radii,) * 3
        R = rot(r) if r else Matrix.Identity(3)
        verts = [V((0, radii[1], 0))]
        for j in range(1, w):
            a = math.pi * j / w
            for i in range(u):
                b = math.tau * i / u
                verts.append(V((math.sin(a) * math.sin(b) * radii[0], math.cos(a) * radii[1], math.sin(a) * math.cos(b) * radii[2])))
        verts.append(V((0, -radii[1], 0)))
        if fn:
            verts = [fn(p) for p in verts]
        faces = []
        for i in range(u):
            faces.append([0, 1 + i, 1 + (i + 1) % u])
        for j in range(w - 2):
            a0, a1 = 1 + j * u, 1 + (j + 1) * u
            for i in range(u):
                faces.append([a0 + i, a1 + i, a1 + (i + 1) % u, a0 + (i + 1) % u])
        last = len(verts) - 1
        base = 1 + (w - 2) * u
        for i in range(u):
            faces.append([base + i, last, base + (i + 1) % u])
        self.add([R @ p + V(c) for p in verts], faces, mat)
        return self

    def tube(self, pts, radius, mat, seg=10, caps=True, flat=(1.0, 1.0)):
        """Sweep an ellipse along pts. radius: number, list, or f(t)."""
        pts = [V(p) for p in pts]
        n = len(pts)
        rad = []
        for i in range(n):
            t = i / max(1, n - 1)
            if callable(radius):
                rad.append(radius(t))
            elif isinstance(radius, (list, tuple)):
                k = t * (len(radius) - 1)
                a = int(min(k, len(radius) - 2))
                rad.append(radius[a] + (radius[a + 1] - radius[a]) * (k - a))
            else:
                rad.append(radius)
        tang = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
        up = V((0, 0, 1)) if abs(tang[0].z) < 0.9 else V((1, 0, 0))
        side = tang[0].cross(up).normalized()
        verts = []
        for i in range(n):
            side = (side - tang[i] * side.dot(tang[i])).normalized()
            other = tang[i].cross(side)
            for k in range(seg):
                a = math.tau * k / seg
                verts.append(pts[i] + side * math.cos(a) * rad[i] * flat[0] + other * math.sin(a) * rad[i] * flat[1])
        faces = []
        for i in range(n - 1):
            for k in range(seg):
                a, b = i * seg, (i + 1) * seg
                faces.append([a + k, a + (k + 1) % seg, b + (k + 1) % seg, b + k])
        if caps:
            faces.append([k for k in range(seg)][::-1])
            faces.append([(n - 1) * seg + k for k in range(seg)])
        self.add(verts, faces, mat)
        return self

    def cyl(self, a, b, r, mat, seg=14, r2=None, bevel=True):
        a, b = V(a), V(b)
        r2 = r if r2 is None else r2
        d = (b - a).normalized()
        e = min(min(r, r2) * 0.18, (b - a).length * 0.2) if bevel else 0.0
        if e > 0:
            return self.tube([a, a + d * e * 0.02, a + d * e, b - d * e, b - d * e * 0.02, b], [r - e, r, r, r2, r2, r2 - e] if r == r2 else
                             None, mat, seg) if False else self.lathe(a, d, [(0, r - e), (e * 0.3, r - e * 0.3), (e, r), ((b - a).length - e, r2), ((b - a).length - e * 0.3, r2 - e * 0.3), ((b - a).length, r2 - e)], mat, seg)
        return self.lathe(a, d, [(0, r), ((b - a).length, r2)], mat, seg)

    def lathe(self, origin, axis, profile, mat, seg=16, caps=True, flat=(1.0, 1.0)):
        """Surface of revolution. profile: [(distance along axis, radius)]."""
        origin, axis = V(origin), V(axis).normalized()
        up = V((0, 0, 1)) if abs(axis.z) < 0.9 else V((0, 1, 0))
        s = axis.cross(up).normalized()
        o = axis.cross(s)
        verts = []
        for h, r in profile:
            for k in range(seg):
                a = math.tau * k / seg
                verts.append(origin + axis * h + s * math.cos(a) * r * flat[0] + o * math.sin(a) * r * flat[1])
        faces = []
        for i in range(len(profile) - 1):
            a, b = i * seg, (i + 1) * seg
            for k in range(seg):
                faces.append([a + k, a + (k + 1) % seg, b + (k + 1) % seg, b + k])
        if caps:
            faces.append([k for k in range(seg)][::-1])
            faces.append([(len(profile) - 1) * seg + k for k in range(seg)])
        self.add(verts, faces, mat)
        return self

    def torus(self, c, R, r, mat, axis=(0, 1, 0), seg=28, rs=8, arc=1.0):
        axis = V(axis).normalized()
        up = V((0, 0, 1)) if abs(axis.z) < 0.9 else V((0, 1, 0))
        s = axis.cross(up).normalized()
        o = axis.cross(s)
        n = int(seg * arc) + (0 if arc >= 1.0 else 1)
        pts = [V(c) + (s * math.cos(math.tau * i / seg) + o * math.sin(math.tau * i / seg)) * R for i in range(n)]
        if arc >= 1.0:
            verts = []
            for i in range(seg):
                rd = (pts[i] - V(c)).normalized()
                for k in range(rs):
                    a = math.tau * k / rs
                    verts.append(pts[i] + rd * math.cos(a) * r + axis * math.sin(a) * r)
            faces = []
            for i in range(seg):
                a, b = i * rs, ((i + 1) % seg) * rs
                for k in range(rs):
                    faces.append([a + k, b + k, b + (k + 1) % rs, a + (k + 1) % rs])
            self.add(verts, faces, mat)
        else:
            self.tube(pts, r, mat, rs)
        return self

    def sheet(self, grid, mat, thickness=0.006):
        """grid[j][i] points -> double sided cloth/plate."""
        rows, cols = len(grid), len(grid[0])
        normals = []
        for j in range(rows):
            for i in range(cols):
                a = V(grid[j][min(i + 1, cols - 1)]) - V(grid[j][max(i - 1, 0)])
                b = V(grid[min(j + 1, rows - 1)][i]) - V(grid[max(j - 1, 0)][i])
                normals.append(a.cross(b).normalized())
        front = [V(grid[j][i]) + normals[j * cols + i] * thickness * 0.5 for j in range(rows) for i in range(cols)]
        back = [V(grid[j][i]) - normals[j * cols + i] * thickness * 0.5 for j in range(rows) for i in range(cols)]
        n = rows * cols
        faces = []
        for j in range(rows - 1):
            for i in range(cols - 1):
                q = [j * cols + i, j * cols + i + 1, (j + 1) * cols + i + 1, (j + 1) * cols + i]
                faces.append(q)
                faces.append([n + k for k in q][::-1])
        ring = [i for i in range(cols)] + [j * cols + cols - 1 for j in range(1, rows)] + [(rows - 1) * cols + i for i in range(cols - 2, -1, -1)] + [j * cols for j in range(rows - 2, 0, -1)]
        for k in range(len(ring)):
            a, b = ring[k], ring[(k + 1) % len(ring)]
            faces.append([b, a, n + a, n + b])
        self.add(front + back, faces, mat)
        return self

    def bolts(self, c, axis, R, n, r, mat="iron"):
        axis = V(axis).normalized()
        up = V((0, 0, 1)) if abs(axis.z) < 0.9 else V((0, 1, 0))
        s = axis.cross(up).normalized()
        o = axis.cross(s)
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            p = V(c) + (s * math.cos(a) + o * math.sin(a)) * R
            self.lathe(p, axis, [(0, r), (r * 0.8, r), (r * 1.1, r * 0.55)], mat, 6)
        return self

    def jitter(self, amount, scale=6.0, seed=0.0):
        for i, p in enumerate(self.v):
            n = noise.noise_vector(p * scale + V((seed, seed, seed)))
            self.v[i] = p + n * amount
        return self


def to_b(p):
    return (p.x, -p.z, p.y)


def make_object(name, builder, parent=None, location=(0, 0, 0), sharp=38.0):
    obj = None
    if builder is None or not builder.v:
        obj = bpy.data.objects.new(name, None)
    else:
        me = bpy.data.meshes.new(name)
        me.from_pydata([to_b(p) for p in builder.v], [], builder.f)
        names = []
        for m in builder.m:
            if m not in names:
                names.append(m)
        for n in names:
            me.materials.append(material(n))
        for i, poly in enumerate(me.polygons):
            poly.material_index = names.index(builder.m[i])
            poly.use_smooth = True
        me.update()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        me.set_sharp_from_angle(angle=math.radians(sharp))
        obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = to_b(V(location))
    if parent:
        obj.parent = parent
    return obj


def bake_ao(objects, dist=0.18, samples=14, strength=0.72, ground=False):
    """Ray-cast ambient occlusion plus subtle grime into a vertex colour layer."""
    bpy.context.view_layer.update()
    verts, polys = [], []
    for o in objects:
        if o.type != "MESH":
            continue
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(verts, polys)
    rng = random.Random(3)
    dirs = []
    while len(dirs) < samples:
        d = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        if 0.1 < d.length <= 1:
            dirs.append(d.normalized())
    for o in objects:
        if o.type != "MESH":
            continue
        me = o.data
        M3 = o.matrix_world.to_3x3()
        normals = [V(n.vector) for n in me.corner_normals] if False else None
        vn = [v.normal.copy() for v in me.vertices]
        cols = []
        for i, v in enumerate(me.vertices):
            p = o.matrix_world @ v.co
            n = (M3 @ vn[i]).normalized()
            hit, tot = 0.0, 0.0
            for d in dirs:
                k = d.dot(n)
                if k < 0:
                    d = d - n * (2 * k)
                    k = -k
                tot += 1.0
                loc, _, _, dd = tree.ray_cast(p + n * 0.004, d, dist)
                if loc is not None:
                    hit += 1.0 - 0.5 * dd / dist
            ao = 1.0 - strength * hit / tot
            g = 1.0 + 0.13 * noise.noise(p * 9.0) + 0.07 * noise.noise(p * 31.0)
            if ground:
                g *= 0.68 + 0.32 * min(1.0, max(0.0, p.z / 0.55))
            c = max(0.06, min(1.0, ao * g))
            cols.append(c)
        layer = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(cols):
            layer.data[i].color = (c, c, c, 1.0)
        me.color_attributes.active_color = layer


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_texcoords=False, export_materials="EXPORT")
