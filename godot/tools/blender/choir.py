"""The Listener at full chorus (boss): one skinned mesh on an armature with authored actions.
Run:  python3 tools/blender/choir.py      -> assets/models/choir.glb   (needs bpy==4.2.0)
All coordinates and rotations below are Godot space: Y up, -Z forward; +X rotation swings a
hanging arm forward."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector as V, Euler, Matrix
from lib import B, MATS, spline, make_object, bake_ao, reset, to_b

MATS.update({
    "choir_skin": ((0.05, 0.22, 0.23), 0.25, 0.35, 0), "choir_dk": ((0.02, 0.09, 0.11), 0.35, 0.3, 0),
    "choir_pale": ((0.42, 0.55, 0.52), 0.4, 0.1, 0), "choir_maw": ((0.02, 0.008, 0.012), 0.9, 0.0, 0),
})

# name: (head, tail, parent)
BONES = {
    "root": ((0, 0, 0), (0, 0.3, 0), None),
    "hips": ((0, 1.35, 0), (0, 1.85, 0), "root"),
    "spine": ((0, 1.85, 0), (0, 2.45, -0.05), "hips"),
    "chest": ((0, 2.45, -0.05), (0, 3.0, -0.12), "spine"),
    "neck": ((0, 3.0, -0.12), (0, 3.3, -0.28), "chest"),
    "head": ((0, 3.3, -0.28), (0, 3.8, -0.3), "neck"),
}
for s, n in ((-1, "l"), (1, "r")):
    BONES["upper_" + n] = ((0.42 * s, 2.92, -0.08), (0.9 * s, 2.1, 0.0), "chest")
    BONES["fore_" + n] = ((0.9 * s, 2.1, 0.0), (1.0 * s, 1.25, -0.22), "upper_" + n)
    BONES["hand_" + n] = ((1.0 * s, 1.25, -0.22), (1.02 * s, 0.85, -0.34), "fore_" + n)
    BONES["skirt_" + n] = ((0.22 * s, 1.35, 0), (0.55 * s, 0.1, 0), "hips")
BONES["skirt_f"] = ((0, 1.35, -0.2), (0, 0.1, -0.55), "hips")
BONES["skirt_b"] = ((0, 1.35, 0.2), (0, 0.1, 0.6), "hips")
for i, (p, q) in enumerate((((0, 2.62, -0.38), "chest"), ((-0.2, 2.1, -0.32), "spine"), ((0.2, 1.72, -0.3), "hips"))):
    BONES["mouth%d" % i] = (p, (p[0], p[1] - 0.16, p[2] - 0.06), q)


def build_mesh():
    rng = random.Random(19)
    parts = []  # (builder, candidate bones)

    def part(*bones):
        b = B()
        parts.append((b, bones))
        return b

    torso = part("hips", "spine", "chest", "neck")
    prof = [(1.15, 0.3), (1.45, 0.27), (1.85, 0.2), (2.2, 0.3), (2.55, 0.44), (2.85, 0.46), (3.05, 0.22), (3.3, 0.1)]
    zs = [0, 0, 0, -0.02, -0.06, -0.09, -0.14, -0.28]
    torso.tube(spline([(0, y, z) for (y, r), z in zip(prof, zs)], 6), [r for y, r in prof], "choir_skin", 26, True, (1.0, 0.72))
    # Ribs that open like a bellows.
    for i in range(6):
        y = 2.82 - i * 0.13
        for s in (-1, 1):
            torso.tube(spline([(0.04 * s, y + 0.05, -0.4), (0.34 * s, y, -0.3), (0.45 * s - i * 0.02 * s, y - 0.08, 0.0)], 6), [0.03, 0.022, 0.012], "bone_dk", 7)
    # Many voices: pale half-faces pressing out of the trunk.
    for i in range(11):
        a = rng.uniform(-1.3, 1.3)
        y = rng.uniform(1.55, 2.9)
        r = 0.2 + 0.2 * max(0, (y - 1.9))
        p = V((math.sin(a) * r, y, -math.cos(a) * r * 0.72 - 0.05))
        torso.sphere(tuple(p), (0.075, 0.1, 0.05), "choir_pale", 12, 9)
        for s in (-1, 1):
            torso.sphere(tuple(p + V((0.027 * s, 0.025, -0.048))), (0.017, 0.012, 0.012), "choir_maw", 8, 6)
        torso.sphere(tuple(p + V((0, -0.04, -0.045))), (0.024, 0.032 * rng.uniform(.6, 1.5), 0.012), "choir_maw", 8, 6)
    for i in range(26):
        torso.sphere((rng.uniform(-.35, .35), rng.uniform(1.5, 3.0), rng.uniform(-.3, .25)), rng.uniform(.012, .035), "teal_glow" if i % 3 == 0 else "choir_dk", 8, 6)
    for k in range(3):
        head_at = BONES["mouth%d" % k][0]
        m = part("mouth%d" % k)
        m.sphere((head_at[0], head_at[1] - 0.09, head_at[2] - 0.02), (0.12, 0.08, 0.06), "choir_pale", 16, 10)
        m.sphere((head_at[0], head_at[1] - 0.04, head_at[2] - 0.05), (0.095, 0.045, 0.04), "choir_maw", 14, 8)
        for t in range(6):
            x = head_at[0] - 0.06 + t * 0.024
            m.tube([(x, head_at[1] - 0.055, head_at[2] - 0.085), (x, head_at[1] - 0.012, head_at[2] - 0.075)], [0.009, 0.002], "brass", 6)
        lip = part(BONES["mouth%d" % k][2])
        lip.torus((head_at[0], head_at[1] + 0.02, head_at[2] - 0.02), 0.11, 0.022, "choir_dk", (0, 0.2, -1), 22, 6)

    h = part("head")
    h.sphere((0, 3.55, -0.3), (0.2, 0.36, 0.22), "choir_skin", 32, 26)
    h.sphere((0, 3.42, -0.46), (0.11, 0.16, 0.07), "choir_maw", 18, 12)
    for k in range(7):
        x = (k - 3) * 0.028
        h.tube([(x, 3.55, -0.5), (x, 3.43, -0.52)], [0.011, 0.002], "brass", 6)
        h.tube([(x, 3.29, -0.48), (x, 3.39, -0.52)], [0.011, 0.002], "brass", 6)
    for s in (-1, 1):  # the listening horns of the lesser Listener, grown enormous
        d = V((s, 0.35, -0.22)).normalized()
        base = V((0.17 * s, 3.62, -0.28))
        h.lathe(tuple(base), tuple(d), [(0, 0.07), (0.12, 0.055), (0.26, 0.1), (0.4, 0.2), (0.52, 0.36)], "verdigris", 30, False)
        for dist, r in ((0.12, 0.062), (0.26, 0.105), (0.52, 0.365)):
            h.torus(tuple(base + d * dist), r, 0.018, "brass", tuple(d), 34, 6)
        h.lathe(tuple(base + V((0.02 * s, 0, 0))), tuple(d), [(0, 0.05), (0.3, 0.06)], "choir_maw", 14)
    for i in range(14):  # a crown of broken pipe
        a = math.tau * i / 14
        p = V((math.sin(a) * 0.16, 3.82, -0.3 + math.cos(a) * 0.16))
        h.tube([tuple(p), tuple(p + V((math.sin(a) * 0.12, rng.uniform(0.1, 0.34), math.cos(a) * 0.12)))], [0.022, 0.006], "rust", 7)

    for s, n in ((-1, "l"), (1, "r")):
        sh, el, wr, tip = (V(BONES["upper_" + n][0]), V(BONES["fore_" + n][0]), V(BONES["hand_" + n][0]), V(BONES["hand_" + n][1]))
        up = part("chest", "upper_" + n, "fore_" + n)
        up.sphere(tuple(sh), (0.18, 0.17, 0.16), "choir_skin", 18, 12)
        up.tube(spline([tuple(sh), tuple(sh.lerp(el, 0.5) + V((0.05 * s, 0, 0))), tuple(el)], 8), [0.14, 0.09, 0.075], "choir_skin", 16)
        up.sphere(tuple(el), (0.1, 0.1, 0.1), "choir_dk", 14, 10)
        fo = part("upper_" + n, "fore_" + n, "hand_" + n)
        fo.tube(spline([tuple(el), tuple(el.lerp(wr, 0.55) + V((0.04 * s, 0, 0.02))), tuple(wr)], 8), [0.085, 0.11, 0.06], "choir_skin", 16)
        for k in range(3):
            y = el.lerp(wr, 0.3 + k * 0.22)
            fo.torus(tuple(y), 0.1, 0.012, "brass", tuple(wr - el), 20, 6)
        ha = part("hand_" + n)
        ha.sphere(tuple(wr.lerp(tip, 0.25)), (0.11, 0.13, 0.07), "choir_dk", 14, 10)
        for k in range(4):
            base = wr.lerp(tip, 0.4) + V(((k - 1.5) * 0.06, 0, 0))
            mid = base + V(((k - 1.5) * 0.06, -0.28, -0.05))
            end = mid + V(((k - 1.5) * 0.02, -0.24, -0.16))
            ha.tube([tuple(base), tuple(mid)], [0.034, 0.025], "choir_skin", 8)
            ha.tube([tuple(mid), tuple(end)], [0.025, 0.003], "bone", 8)

    # A skirt of drowned cloth and roots, weighted to four bones so it swings as it glides.
    for i in range(34):
        a = math.tau * i / 34 + rng.uniform(-0.08, 0.08)
        out = V((math.sin(a), 0, -math.cos(a)))
        bone = "skirt_f" if out.z < -0.7 else ("skirt_b" if out.z > 0.7 else ("skirt_l" if out.x < 0 else "skirt_r"))
        top = V((out.x * 0.26, rng.uniform(1.3, 1.75), out.z * 0.2))
        low = V((out.x * rng.uniform(0.5, 0.85), rng.uniform(0.02, 0.3), out.z * rng.uniform(0.5, 0.85)))
        mid = top.lerp(low, 0.5) + out * 0.05
        c = part("hips", bone)
        c.tube(spline([tuple(top), tuple(mid), tuple(low)], 7), [0.085, 0.07, 0.008], rng.choice(["choir_dk", "choir_dk", "rag_c", "choir_skin"]), 8, True, (1.0, 0.45))
    return parts


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def rig_up():
    reset()
    parts = build_mesh()
    merged = B()
    owners = []
    for b, bones in parts:
        merged.merge(b)
        owners += [bones] * len(b.v)
    mesh = make_object("choir_mesh", merged)
    bake_ao([mesh], 0.25, 12, 0.7)

    arm_data = bpy.data.armatures.new("choir_rig")
    arm = bpy.data.objects.new("choir_rig", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail, parent) in BONES.items():
        eb = arm_data.edit_bones.new(name)
        eb.head = to_b(V(head))
        eb.tail = to_b(V(tail))
        if parent:
            eb.parent = arm_data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")

    groups = {n: mesh.vertex_groups.new(name=n) for n in BONES}
    for i, bones in enumerate(owners):
        p = merged.v[i]
        if len(bones) == 1:
            groups[bones[0]].add([i], 1.0, "REPLACE")
            continue
        w = {n: 1.0 / (seg_dist(p, V(BONES[n][0]), V(BONES[n][1])) ** 4 + 1e-5) for n in bones}
        total = sum(w.values())
        for n, x in w.items():
            if x / total > 0.02:
                groups[n].add([i], x / total, "REPLACE")
    mesh.parent = arm
    mod = mesh.modifiers.new("skin", "ARMATURE")
    mod.object = arm
    return arm


C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # Godot -> Blender


def key(arm, frame, pose):
    """pose: bone -> (x, y, z) degrees in Godot axes; "lift": root translation."""
    for name in BONES:
        pb = arm.pose.bones[name]
        pb.rotation_mode = "QUATERNION"
        rest = arm.data.bones[name].matrix_local.to_3x3()
        q = Euler([math.radians(a) for a in pose.get(name, (0, 0, 0))], "XYZ").to_matrix()
        qb = C @ q @ C.inverted()
        pb.rotation_quaternion = (rest.inverted() @ qb @ rest).to_quaternion()
        pb.keyframe_insert("rotation_quaternion", frame=frame)
    root = arm.pose.bones["root"]
    lift = V(pose.get("lift", (0, 0, 0)))
    rest = arm.data.bones["root"].matrix_local.to_3x3()
    root.location = rest.inverted() @ V(to_b(lift))
    root.keyframe_insert("location", frame=frame)


def both(upper=(0, 0, 0), fore=(0, 0, 0), hand=(0, 0, 0)):
    mirror = lambda r: (r[0], -r[1], -r[2])
    return {"upper_l": upper, "upper_r": mirror(upper), "fore_l": fore, "fore_r": mirror(fore), "hand_l": hand, "hand_r": mirror(hand)}


def mouths(a):
    return {"mouth0": (a, 0, 0), "mouth1": (a * 0.8, 0, 0), "mouth2": (a * 1.1, 0, 0)}


def merge(*ds):
    out = {}
    for d in ds:
        out.update(d)
    return out


def actions():
    idle = []
    for i in range(9):
        t = math.tau * i / 8
        idle.append((i * 9, merge(both((4 * math.sin(t), 0, -3 * math.sin(t)), (10 + 6 * math.sin(t + 1), 0, 0)), mouths(8 + 8 * math.sin(t * 2)),
            {"spine": (2 * math.sin(t), 0, 0), "chest": (3 * math.sin(t + 0.7), 3 * math.sin(t), 0), "head": (4 * math.sin(t), 8 * math.sin(t), 9 * math.sin(t + 2)),
             "skirt_l": (3 * math.sin(t), 0, 0), "skirt_r": (-3 * math.sin(t), 0, 0), "lift": (0, 0.05 * math.sin(t), 0)})))
    glide = []
    for i in range(9):
        t = math.tau * i / 8
        glide.append((i * 6, merge(mouths(10),
            {"upper_l": (22 * math.sin(t) - 8, 0, -6), "upper_r": (-22 * math.sin(t) - 8, 0, 6), "fore_l": (18 + 14 * math.sin(t), 0, 0), "fore_r": (18 - 14 * math.sin(t), 0, 0),
             "hips": (-6, 7 * math.sin(t), 4 * math.cos(t)), "spine": (-10, -5 * math.sin(t), 0), "chest": (-6, -8 * math.sin(t), -3 * math.cos(t)), "head": (14, 6 * math.sin(t), 0),
             "skirt_f": (22 * math.sin(t), 0, 0), "skirt_b": (-18 * math.sin(t) + 14, 0, 0), "skirt_l": (18 * math.cos(t), 0, -5), "skirt_r": (-18 * math.cos(t), 0, 5),
             "lift": (0, 0.07 * abs(math.cos(t)), 0)})))
    rest = merge(both((0, 0, 0), (10, 0, 0)), mouths(5))
    listen = [(0, rest), (10, merge(rest, {"chest": (-8, 25, 0), "neck": (0, 20, 0), "head": (0, 25, 32)})), (36, merge(rest, {"chest": (-8, -20, 0), "neck": (0, -18, 0), "head": (0, -22, -30)})),
              (60, merge(rest, {"head": (-10, 0, 14)})), (72, rest)]
    # Sweep: coils far to its right (long, readable), then whips across.
    coil = merge(mouths(22), {"spine": (5, -25, 0), "chest": (10, -45, 0), "head": (0, 35, 12), "upper_r": (35, 0, 105), "fore_r": (35, 0, 10), "hand_r": (25, 0, 0), "upper_l": (50, 0, -25), "fore_l": (50, 0, 0)})
    cut = merge(mouths(45), {"spine": (-18, 25, 0), "chest": (-22, 45, 0), "head": (10, -20, 0), "upper_r": (85, 0, -35), "fore_r": (10, 0, 0), "upper_l": (-20, 0, -45), "lift": (0, -0.12, -0.3)})
    follow = merge(mouths(30), {"spine": (-15, 35, 0), "chest": (-20, 60, 0), "upper_r": (45, 0, -70), "fore_r": (40, 0, 0), "lift": (0, -0.1, -0.2)})
    windup = [(0, rest), (10, merge(coil, {"chest": (6, -30, 0)})), (26, coil)]
    sweep = [(0, coil), (5, cut), (10, follow), (20, rest)]
    gather = merge(both((-30, 0, -55), (35, 0, 0), (20, 0, 0)), mouths(-12), {"spine": (14, 0, 0), "chest": (26, 0, 0), "neck": (18, 0, 0), "head": (25, 0, 0), "lift": (0, 0.22, 0.1)})
    inhale = [(0, rest), (20, merge(gather, {"chest": (16, 0, 0)})), (48, gather)]
    yell = merge(both((35, 0, -100), (15, 0, 0), (-25, 0, 0)), mouths(75), {"spine": (-14, 0, 0), "chest": (-26, 0, 0), "neck": (-12, 0, 0), "head": (-14, 0, 0), "lift": (0, -0.15, -0.15)})
    shout = [(0, gather), (4, yell), (8, merge(yell, {"head": (-14, 8, 6)})), (12, merge(yell, {"head": (-14, -8, -6)})), (16, yell), (30, rest)]
    reel = merge(both((-25, 0, -40), (60, 0, 0)), mouths(55), {"spine": (18, 0, 8), "chest": (22, 15, 12), "head": (30, -20, 25), "lift": (0, -0.1, 0.2)})
    stagger = [(0, rest), (6, reel), (22, merge(reel, {"chest": (-12, -14, -10), "head": (-20, 20, -20)})), (40, rest)]
    trapped = []
    for i in range(9):
        k = (-1) ** i
        trapped.append((i * 5, merge(mouths(35 + 30 * (i % 2)), both((95, 0, -20 - 25 * (i % 2)), (45, 0, 0)),
            {"spine": (-8, 14 * k if i < 8 else 14, 0), "chest": (-4, 10 * k if i < 8 else 10, 6 * k if i < 8 else 6), "head": (-8, -15 * k if i < 8 else -15, 0), "lift": (0, -0.45 + 0.08 * (i % 2), 0)})))
    crouched = merge(both((20, 0, -10), (80, 0, 0)), mouths(10), {"spine": (-30, 0, 0), "chest": (-35, 0, 0), "head": (-20, 0, 0), "lift": (0, -0.6, 0)})
    burst = [(0, crouched), (12, merge(crouched, {"chest": (-42, 8, 0)})), (18, merge(yell, {"lift": (0, 0.3, 0)})), (32, yell), (45, rest)]
    quiet = [(0, crouched), (20, merge(crouched, both((5, 0, -4), (20, 0, 0)), {"head": (-32, 0, 14), "lift": (0, -0.75, 0)})),
             (60, merge(both((0, 0, 0), (5, 0, 0)), mouths(-8), {"spine": (-42, 0, 0), "chest": (-48, 0, 0), "neck": (-20, 0, 0), "head": (-30, 0, 10), "skirt_f": (-35, 0, 0), "skirt_b": (35, 0, 0), "skirt_l": (0, 0, -40), "skirt_r": (0, 0, 40), "lift": (0, -0.95, 0)}))]
    return {"idle": idle, "glide": glide, "listen": listen, "windup": windup, "sweep": sweep, "inhale": inhale, "shout": shout,
            "stagger": stagger, "trapped": trapped, "burst": burst, "quiet": quiet}


def main():
    arm = rig_up()
    arm.animation_data_create()
    bpy.context.scene.render.fps = 30
    for name, keys in actions().items():
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        arm.animation_data.action = act
        for frame, pose in keys:
            key(arm, frame, pose)
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, act)
        arm.animation_data.action = None
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "choir.glb")
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False,
                              export_vertex_color="ACTIVE", export_normals=True, export_texcoords=False,
                              export_materials="EXPORT", export_skins=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True)
    print("BUILT choir", len(bpy.data.meshes["choir_mesh"].vertices), "vertices")


main()
