"""Character models. Joint nodes are named to match the animation code in Rig.gd."""
import math, random
from lib import *


def g(x, s):
    return math.exp(-(x / s) ** 2)


# ---------------------------------------------------------------- shared anatomy
def skull_fn(p):
    """Sculpts a UV sphere (radii .14/.155/.16) into a skull facing -Z."""
    x, y, z = p
    front = max(0.0, -z / 0.16)
    if y < -0.02:
        k = min(1.0, (-y - 0.02) / 0.13)
        x *= 1.0 - 0.34 * k
        if z > 0:
            z *= 1.0 - 0.45 * k
            y *= 1.0 - 0.18 * k
    if front > 0.35:
        z = max(z, -0.142 - 0.008 * g(y - 0.05, 0.03))
        for s in (-1, 1):
            d = math.hypot((x - 0.054 * s) / 1.12, y - 0.002)
            if d < 0.05:
                z += 0.072 * (1 - (d / 0.05) ** 4)
        dn = math.hypot(x * (1.7 + max(0, y + 0.05) * 14), y + 0.055)
        if dn < 0.027:
            z += 0.04 * (1 - (dn / 0.027) ** 2)
        z -= 0.014 * g(y - 0.047, 0.014) * g(abs(x) - 0.052, 0.045)  # brow
        z -= 0.012 * g(y + 0.045, 0.02) * g(abs(x) - 0.085, 0.025)   # cheekbone
        z -= 0.006 * g(y + 0.098, 0.018) * g(x, 0.06)                # maxilla
    x *= 1.0 - 0.13 * g(abs(y + 0.005), 0.04) * g(z + 0.045, 0.05)   # temples
    return V((x, y, z))


def skull(glow=True, mat="bone"):
    b = B()
    b.sphere((0, 0.125, 0), (0.14, 0.15, 0.16), mat, 64, 48, skull_fn)
    for s in (-1, 1):
        b.sphere((0.054 * s, 0.127, -0.074), (0.043, 0.038, 0.012), "socket", 16, 10)
    b.sphere((0, 0.07, -0.108), (0.011, 0.018, 0.008), "socket", 10, 8)
    for i in range(8):
        a = (i - 3.5) * 0.16
        x, z = math.sin(a) * 0.074, -0.066 - math.cos(a) * 0.07
        b.box((x, 0.0, z), (0.0125, 0.026, 0.011), "tooth", (0, -math.degrees(a), 0), 0.0035)
    for s in (-1, 1):  # zygomatic arch
        b.tube(spline([(0.075 * s, 0.075, -0.122), (0.125 * s, 0.083, -0.075), (0.128 * s, 0.09, 0.0)], 5), 0.011, mat, 8)
    return b


def jaw_mesh(mat="bone"):
    b = B()
    path = spline([(-0.092, 0.075, 0.035), (-0.082, -0.01, 0.0), (-0.062, -0.028, -0.08), (-0.03, -0.038, -0.122),
                   (0, -0.04, -0.132), (0.03, -0.038, -0.122), (0.062, -0.028, -0.08), (0.082, -0.01, 0.0), (0.092, 0.075, 0.035)], 6)
    b.tube(path, lambda t: 0.015 + 0.004 * g(t - 0.5, 0.12), mat, 10, True, (0.75, 1.5))
    for i in range(8):
        a = (i - 3.5) * 0.155
        x, z = math.sin(a) * 0.066, -0.058 - math.cos(a) * 0.066
        b.box((x, -0.012, z), (0.012, 0.022 if i != 2 else 0.01, 0.01), "tooth", (0, -math.degrees(a), 0), 0.003)
    return b


def bone(b, a, c, r, mat="bone", knob=1.7):
    a, c = V(a), V(c)
    d = c - a
    b.tube([a + d * t for t in (0, .04, .1, .18, .3, .5, .7, .82, .9, .96, 1.0)],
           [r * k for k in (knob * .6, knob, knob * .95, 1.05, .85, .78, .85, 1.05, knob * .9, knob, knob * .55)], mat, 12)


def finger(b, base, direction, length, r, curl=0.35, mat="bone"):
    p = V(base)
    d = V(direction).normalized()
    for i, frac in enumerate((0.44, 0.33, 0.23)):
        n = p + d * length * frac
        bone(b, p, n - d * 0.003, r * (1 - i * 0.14), mat, 1.45)
        p = n
        d = (d + V((0, 0, -curl))).normalized()
    b.sphere(p, r * 0.9, mat, 8, 6)


def bone_hand(side, fingers=4):
    b = B()
    for i in range(4):
        x = (i - 1.5) * 0.02
        bone(b, (x * 0.45, 0.0, 0), (x, -0.055, 0), 0.0065, "bone", 1.4)
        if i < fingers or side > 0:
            finger(b, (x, -0.058, 0), (x * 0.5, -1, 0), 0.085 - abs(i - 1.5) * 0.007, 0.0068, 0.18)
    finger(b, (-0.028 * side, -0.01, -0.008), (-0.6 * side, -0.8, -0.35), 0.062, 0.0078, 0.15)
    b.sphere((0, 0.0, 0), (0.034, 0.018, 0.018), "bone", 12, 8)
    return b


def boot():
    b = B()
    b.tube(spline([(0, 0.075, 0.015), (0, -0.02, 0.012), (0, -0.075, -0.005)], 6), [0.072, 0.066, 0.075], "leather", 18)
    b.tube(spline([(0, -0.07, 0.065), (0, -0.075, -0.02), (0, -0.087, -0.11), (0, -0.092, -0.16)], 8),
           [0.052, 0.072, 0.078, 0.066, 0.02], "leather", 18, True, (1.05, 0.72))
    b.box((0, -0.127, -0.04), (0.156, 0.028, 0.25), "rubber", None, 0.012)
    for i in range(6):
        b.box((0, -0.143, -0.14 + i * 0.04), (0.15, 0.012, 0.016), "rubber", None, 0.003)
    b.torus((0, 0.078, 0.015), 0.069, 0.013, "leather")
    for i in range(3):
        y, z = -0.005 - i * 0.027, -0.056 - i * 0.016
        b.tube([(-0.04, y, z + 0.008), (0, y - 0.004, z - 0.006), (0.04, y, z + 0.008)], 0.0055, "cream_paint", 6)
        for s in (-1, 1):
            b.sphere((0.04 * s, y, z + 0.008), 0.008, "brass", 8, 6)
    return b


# ---------------------------------------------------------------- Morrow
def vest_shell(b, y0, y1, rx, rz, mat, gap=0.42, offset=0.0, rows=14, cols=40):
    """Open-fronted shell around the torso; front is -Z."""
    grid = []
    for j in range(rows + 1):
        t = j / rows
        y = y0 + (y1 - y0) * t
        row = []
        for i in range(cols + 1):
            open_ = gap * (1.0 + 0.45 * t * t - 0.25 * (1 - t))
            a = open_ + (math.tau - 2 * open_) * i / cols  # 0 = front
            sh = math.sin(a) ** 2
            top_cut = 0.0
            if t > 0.55:
                top_cut = ((t - 0.55) / 0.45) ** 2
            wx = rx * (1.0 + 0.10 * t) * (1 - 0.22 * top_cut * sh) + offset
            wz = rz * (1.0 - 0.12 * t * t) + offset
            fold = 0.007 * math.sin(a * 9 + y * 21) * (1 - t) + 0.004 * math.sin(y * 70 + a * 3)
            yy = y - 0.085 * top_cut * sh
            row.append((math.sin(a) * (wx + fold), yy, -math.cos(a) * (wz + fold)))
        grid.append(row)
    b.sheet(grid, mat, 0.012)


def morrow():
    reset()
    root = make_object("morrow_root", None)
    hips = make_object("hips", pelvis(), root, (0, 0.86, 0))
    t = B()
    for i in range(11):  # spine
        y = 0.015 + i * 0.049
        z = 0.052 - 0.03 * math.sin(i / 10 * math.pi)
        t.lathe((0, y, z), (0, 1, 0), [(0, 0.018), (0.006, 0.03), (0.03, 0.028), (0.038, 0.018)], "bone", 12)
        t.tube([(0, y + 0.02, z), (0, y + 0.008, z + 0.052)], [0.012, 0.007], "bone", 7)
    for i in range(7):  # ribs
        y = 0.20 + i * 0.043
        w = 0.108 + 0.045 * math.sin((i + 1.2) / 8.0 * math.pi)
        for s in (-1, 1):
            t.tube(spline([(0.02 * s, y + 0.035, 0.045), (w * 0.82 * s, y + 0.02, 0.062), (w * s, y - 0.008, -0.01),
                           (w * 0.68 * s, y - 0.028, -0.085), (0.018 * s, y - 0.012 + i * 0.002, -0.105)], 7),
                   [0.0095, 0.0085, 0.008, 0.007, 0.006], "bone", 7, True, (1.0, 1.0))
    t.tube([(0, 0.17, -0.102), (0, 0.33, -0.108), (0, 0.49, -0.094)], [0.012, 0.022, 0.028], "bone", 8, True, (1.0, 0.4))
    for s in (-1, 1):
        t.tube(spline([(0.012 * s, 0.50, -0.085), (0.11 * s, 0.53, -0.07), (0.205 * s, 0.515, 0.0)], 6), 0.012, "bone", 8)
        t.sheet([[(0.04 * s, 0.50, 0.075), (0.17 * s, 0.51, 0.055)], [(0.05 * s, 0.38, 0.082), (0.09 * s, 0.40, 0.078)]], "bone", 0.012)
    t.tube([(0, 0.5, 0.03), (0, 0.58, 0.015), (0, 0.65, 0.0)], 0.022, "bone_dk", 10)
    vest_shell(t, 0.08, 0.565, 0.188, 0.142, "vest", 0.62)
    for y in (0.17, 0.255):
        vest_shell(t, y, y + 0.042, 0.188 * (1 + 0.1 * (y - 0.08) / 0.485), 0.142, "reflect", 0.62, 0.008, 2)
    vest_shell(t, 0.08, 0.105, 0.19, 0.144, "vest_dk", 0.62, 0.006, 2)
    for s in (-1, 1):
        # Shoulder yoke, braces of reflective tape and hem trim.
        t.tube(spline([(0.108 * s, 0.38, -0.142), (0.125 * s, 0.52, -0.105), (0.14 * s, 0.572, 0.0), (0.12 * s, 0.52, 0.11), (0.095 * s, 0.34, 0.147)], 8), 0.034, "vest", 8, True, (1.0, 0.18))
        t.tube(spline([(0.11 * s, 0.27, -0.149), (0.116 * s, 0.40, -0.147), (0.128 * s, 0.525, -0.114), (0.142 * s, 0.583, 0.0), (0.122 * s, 0.53, 0.118), (0.096 * s, 0.34, 0.157)], 8), 0.016, "reflect", 8, True, (1.0, 0.25))
        t.box((0.128 * s, 0.135, -0.132), (0.08, 0.072, 0.022), "vest_dk", (0, -34 * s, 0), 0.008)
        t.box((0.128 * s, 0.168, -0.14), (0.084, 0.018, 0.022), "vest", (0, -34 * s, 0), 0.006)
    # Shoulder radio, pen and the number 7 patch.
    t.box((-0.135, 0.43, -0.158), (0.058, 0.095, 0.035), "black", (0, 12, 6), 0.01)
    t.cyl((-0.153, 0.47, -0.155), (-0.16, 0.55, -0.15), 0.006, "black", 8)
    t.sphere((-0.122, 0.458, -0.178), 0.007, "green_glow", 8, 6)
    for k in range(3):
        t.box((-0.135, 0.42 - k * 0.012, -0.178), (0.036, 0.004, 0.006), "steel", (0, 12, 6), 0.001)
    t.box((0.125, 0.44, -0.158), (0.062, 0.05, 0.006), "paper", (0, -24, -4), 0.002)
    t.tube([(0.112, 0.457, -0.165), (0.138, 0.457, -0.155), (0.12, 0.425, -0.165)], 0.0035, "black", 6)
    torso = make_object("torso", t, hips, (0, 0.06, 0))
    head = make_object("head", skull(), torso, (0, 0.63, -0.005))
    make_object("jaw", jaw_mesh(), head, (0, 0.012, 0))
    for s, side in ((-1, "l"), (1, "r")):
        e = B()
        e.sphere((0, 0, 0), 0.0115, "eye", 12, 8)
        make_object("eye_" + side, e, head, (0.052 * s, 0.128, -0.094))
    make_object("hat", hard_hat(), head, (0, 0.212, 0.004))

    for s, side in ((-1, "l"), (1, "r")):
        a = B()
        a.sphere((0, 0, 0), 0.042, "bone", 16, 10)
        bone(a, (0, -0.012, 0), (0.008 * s, -0.285, 0), 0.0195)
        a.tube(spline([(0, 0.02, 0.0), (0.012 * s, -0.04, 0), (0.008 * s, -0.09, 0)], 5), [0.052, 0.048, 0.033], "vest_dk", 14, False)
        arm = make_object("arm_" + side, a, torso, (0.228 * s, 0.505, 0.004))
        f = B()
        f.sphere((0, 0, 0), 0.029, "bone_dk", 12, 8)
        bone(f, (-0.015, -0.01, -0.004), (-0.022, -0.265, 0), 0.0115)
        bone(f, (0.015, -0.01, 0.006), (0.02, -0.265, 0), 0.0105)
        if side == "r":
            f.torus((0, -0.235, 0), 0.033, 0.009, "leather")
            f.lathe((0, -0.235, -0.034), (0, 0, -1), [(0, 0.022), (0.012, 0.022)], "brass", 16)
        fore = make_object("fore_" + side, f, arm, (0.008 * s, -0.29, 0))
        make_object("hand_" + side, bone_hand(s, 2 if side == "l" else 4), fore, (0, -0.285, 0))
        l = B()
        l.sphere((0.012 * s, 0.0, 0), 0.04, "bone", 14, 10)
        bone(l, (0.014 * s, -0.02, 0), (0, -0.375, 0), 0.025)
        leg = make_object("leg_" + side, l, hips, (0.092 * s, -0.03, 0))
        sh = B()
        sh.sphere((0, 0.0, -0.032), (0.028, 0.034, 0.018), "bone", 10, 8)
        bone(sh, (-0.008, -0.01, 0), (-0.005, -0.34, 0.005), 0.021)
        bone(sh, (0.026 * s, -0.04, 0.012), (0.022 * s, -0.33, 0.012), 0.008)
        sh.tube([(0, -0.235, 0.004), (0, -0.28, 0.004), (0, -0.315, 0.008)], [0.074, 0.066, 0.064], "shirt", 16, False)
        sh.torus((0, -0.235, 0.004), 0.072, 0.012, "shirt")
        sh.merge(boot(), (0, -0.375, 0))
        make_object("shin_" + side, sh, leg, (0, -0.385, 0))
    objs = list(bpy.data.objects)
    bake_ao(objs, 0.14, 14, 0.68)


def pelvis():
    b = B()
    for s in (-1, 1):
        grid = []
        for j in range(6):
            v = j / 5
            row = []
            for i in range(8):
                u = i / 7
                a = -0.5 + u * 2.6
                r = 0.055 + 0.085 * v
                row.append((s * (0.025 + math.sin(a) * r * 0.9), -0.05 + 0.135 * v - 0.015 * math.sin(u * 3.1) * (1 - v),
                            0.035 + math.cos(a) * 0.055 - 0.02 * v))
            grid.append(row)
        b.sheet(grid, "bone", 0.014)
        b.torus((0.07 * s, -0.045, -0.01), 0.033, 0.013, "bone", (0.9 * s, 0, -0.4), 16, 6)
    b.lathe((0, -0.06, 0.055), (0, 1, 0.1), [(0, 0.012), (0.04, 0.028), (0.13, 0.042), (0.14, 0.02)], "bone", 10)
    # Work shorts, belt and pouches.
    b.tube([(0, -0.085, 0.004), (0, -0.02, 0.006), (0, 0.075, 0.008)], [0.125, 0.15, 0.135], "trousers", 24, False, (1.08, 0.78))
    for s in (-1, 1):
        b.tube([(0.078 * s, -0.06, 0.0), (0.095 * s, -0.17, 0.0)], [0.072, 0.056], "trousers", 16, False)
        b.torus((0.095 * s, -0.17, 0), 0.055, 0.008, "vest_dk")
    b.tube([(0, 0.052, 0.008), (0, 0.098, 0.008)], 0.141, "leather", 28, False, (1.08, 0.79))
    b.box((0, 0.075, -0.112), (0.062, 0.052, 0.016), "brass", None, 0.006)
    b.box((0, 0.075, -0.12), (0.032, 0.026, 0.008), "leather", None, 0.003)
    b.box((0.152, 0.005, -0.03), (0.045, 0.12, 0.09), "leather", (0, 0, 6), 0.012)
    b.box((0.162, 0.045, -0.03), (0.04, 0.035, 0.095), "leather", (0, 0, 6), 0.008)
    b.box((-0.15, 0.015, 0.03), (0.042, 0.09, 0.07), "leather", (0, 0, -5), 0.012)
    b.torus((-0.155, -0.02, -0.055), 0.038, 0.016, "steel", (1, 0, 0.2), 18, 8)
    return b


def hard_hat():
    b = B()
    b.lathe((0, -0.035, 0), (0, 1, 0), [(0, 0.162), (0.035, 0.160), (0.08, 0.145), (0.118, 0.112), (0.142, 0.068), (0.153, 0.02)], "hat", 36, True, (1.0, 1.06))
    n = 40
    inner, outer = [], []
    for i in range(n + 1):
        a = math.tau * i / n
        front = max(0.0, math.cos(a))
        inner.append((math.sin(a) * 0.158, -0.032, -math.cos(a) * 0.167))
        outer.append((math.sin(a) * (0.19 + 0.01 * front), -0.042 - 0.008 * front, -math.cos(a) * (0.194 + 0.04 * front ** 2)))
    b.sheet([inner, outer], "hat", 0.012)
    b.torus((0, -0.022, 0), 0.165, 0.007, "iron", (0, 1, 0), 36, 6)
    for x, h in ((0, 0.122), (-0.062, 0.102), (0.062, 0.102)):
        b.tube(spline([(x, h - 0.085, -0.15), (x, h - 0.022, -0.095), (x * 0.95, h + 0.004, 0), (x, h - 0.022, 0.095), (x, h - 0.085, 0.15)], 8), 0.012, "hat", 8)
    b.box((0, 0.025, -0.172), (0.072, 0.062, 0.04), "iron", None, 0.012)
    b.lathe((0, 0.025, -0.19), (0, 0, -1), [(0, 0.03), (0.022, 0.036), (0.028, 0.033)], "brass", 18)
    b.bolts((0, 0.025, -0.218), (0, 0, -1), 0.031, 4, 0.004)
    b.sphere((0, 0.025, -0.216), (0.025, 0.025, 0.01), "lens", 14, 8)
    for s in (-1, 1):
        b.tube(spline([(0.158 * s, -0.035, 0.015), (0.142 * s, -0.12, -0.02), (0.105 * s, -0.2, -0.045)], 6), 0.007, "leather", 6, True, (1.0, 0.3))
        b.sphere((0.162 * s, -0.012, 0.0), 0.012, "steel", 8, 6)
    return b


# ---------------------------------------------------------------- humans
def face_fn(p):
    x, y, z = p
    if y < 0:
        k = min(1.0, -y / 0.14)
        x *= 1 - 0.34 * k * k
        if z > 0:
            z *= 1 - 0.5 * k
    if z < -0.05:
        z = max(z, -0.125)
        for s in (-1, 1):
            z += 0.018 * g(x - 0.043 * s, 0.024) * g(y - 0.012, 0.018)
        z -= 0.026 * g(x, 0.014 + max(0, -y) * 0.12) * g(y + 0.022, 0.028)
        z -= 0.008 * g(y - 0.038, 0.012) * g(x, 0.07)
        z -= 0.010 * g(y + 0.095, 0.02) * g(x, 0.03)
    return V((x, y, z))


def shifted(b, pivot):
    """Re-express absolute geometry relative to a joint pivot."""
    return B().merge(b, (-pivot[0], -pivot[1], -pivot[2]))


def human(kind):
    """Jointed person: shoulders, elbows, hips and knees bend; eyes, brows and mouth move."""
    reset()
    dot = kind == "dot"
    skin = "skin" if dot else "skin2"
    coat = "cardigan" if dot else "suit"
    shoe = "leather" if dot else "black"
    root = make_object(kind + "_root", None)
    body = B()
    prof = [(0.82 if dot else 0.62, 0.2), (0.92, 0.18), (1.05, 0.158), (1.2, 0.178), (1.35, 0.2), (1.44, 0.18), (1.49, 0.075)]
    body.tube(spline([(0, y, 0) for y, r in prof], 6), [r for y, r in prof], coat, 30, True, (1.12, 0.74))
    body.sphere((0, 0.89, 0), (0.165, 0.085, 0.115), "trousers", 24, 14)
    body.sheet([[(-0.05, 1.47, -0.075), (0.05, 1.47, -0.075)], [(-0.025, 1.34, -0.149), (0.025, 1.34, -0.149)], [(-0.004, 1.18, -0.136), (0.004, 1.18, -0.136)]], "shirt", 0.008)
    for s in (-1, 1):
        body.sheet([[(0.05 * s, 1.49, -0.07), (0.075 * s, 1.475, -0.08)], [(0.03 * s, 1.37, -0.15), (0.105 * s, 1.37, -0.14)], [(0.006 * s, 1.18, -0.142), (0.012 * s, 1.18, -0.142)]], coat, 0.012)
        body.box((0.095 * s, 0.99, -0.128), (0.1, 0.09 if dot else 0.015, 0.014), coat, (0, -16 * s, 0), 0.006)
        body.sphere((0.175 * s, 1.39, 0), (0.07, 0.062, 0.066), coat, 18, 12)
    for k in range(4):
        body.sphere((0.012, 1.15 - k * 0.075, -0.128 - 0.004 * k), 0.012, "brass", 10, 6)
    if dot:
        body.torus((0, 1.495, 0), 0.072, 0.02, "shirt", (0, 1, 0.1))
        body.box((-0.12, 1.3, -0.146), (0.07, 0.04, 0.008), "brass", (0, 18, 0), 0.003)
    else:
        body.tube([(0, 1.44, -0.11), (0, 1.3, -0.156), (0, 1.14, -0.15)], [0.014, 0.022, 0.014], "red_paint", 8, True, (1.0, 0.35))
        body.torus((0, 0.9, 0), 0.165, 0.012, "black")
    body.tube([(0, 1.46, 0.005), (0, 1.57, -0.005)], [0.052, 0.046], skin, 16)
    make_object("body", body, root)

    for s, side in ((-1, "l"), (1, "r")):
        shoulder, elbow = (0.2 * s, 1.39, 0.0), (0.268 * s, 1.14, 0.008)
        up = B()
        up.tube(spline([shoulder, (0.248 * s, 1.27, 0.0), elbow], 6), [0.064, 0.052, 0.047], coat, 16)
        up.sphere(elbow, 0.047, coat, 14, 10)
        arm = make_object("arm_" + side, shifted(up, shoulder), root, shoulder)
        lo = B()
        lo.tube(spline([elbow, (0.284 * s, 1.02, 0.0), (0.29 * s, 0.9, -0.02)], 6), [0.047, 0.043, 0.038], coat, 16)
        lo.torus((0.29 * s, 0.9, -0.02), 0.035, 0.012, "shirt", (0.05 * s, 1, 0))
        hm = "glove" if not dot else skin
        lo.sphere((0.292 * s, 0.855, -0.022), (0.022, 0.042, 0.036), hm, 12, 10)
        for i in range(4):
            x, z = 0.292 * s, -0.047 + i * 0.017
            lo.tube([(x, 0.825, z), (x - 0.004 * s, 0.79, z - 0.002), (x - 0.014 * s, 0.765, z - 0.003)], [0.0095, 0.0085, 0.0075], hm, 8)
        lo.tube([(0.285 * s, 0.868, -0.045), (0.268 * s, 0.83, -0.065), (0.264 * s, 0.805, -0.068)], 0.01, hm, 8)
        make_object("fore_" + side, shifted(lo, elbow), arm, (elbow[0] - shoulder[0], elbow[1] - shoulder[1], elbow[2] - shoulder[2]))

        hip, knee = (0.09 * s, 0.9, 0.0), (0.096 * s, 0.5, 0.0)
        th = B()
        th.tube([hip, (0.094 * s, 0.7, 0), knee], [0.086, 0.072, 0.062], "trousers", 16)
        th.sphere(knee, 0.062, "trousers", 14, 10)
        leg = make_object("leg_" + side, shifted(th, hip), root, hip)
        sh = B()
        sh.tube([knee, (0.099 * s, 0.3, 0.004), (0.1 * s, 0.09, 0.01)], [0.062, 0.056, 0.048], "trousers", 16)
        sh.sphere((0.1 * s, 0.045, -0.035), (0.068, 0.05, 0.135), shoe, 18, 10, lambda p: V((p.x, max(p.y, -0.038), p.z)))
        make_object("shin_" + side, shifted(sh, knee), leg, (knee[0] - hip[0], knee[1] - hip[1], knee[2] - hip[2]))

    h = B()
    h.sphere((0, 0, 0), (0.108, 0.135, 0.12), skin, 56, 40, face_fn)
    for s in (-1, 1):
        h.sphere((0.106 * s, 0.0, 0.01), (0.012, 0.03, 0.022), skin, 12, 10)
    h.tube(spline([(-0.028, -0.057, -0.104), (0, -0.054 if dot else -0.058, -0.119), (0.028, -0.057, -0.104)], 6), [0.002, 0.0065, 0.002], "lips", 8)
    hair = "hair_grey" if dot else "hair_dark"

    def cap(p):
        x, y, z = p
        line = 0.066 if z < -0.04 else (-0.02 if z < 0.03 else -0.085)
        if y < line:
            return V((x * 0.82, line, z * 0.82 if z < 0 else z * 0.9))
        wave = 1 + 0.035 * math.sin(x * 190 + y * 40) * math.sin(z * 60 + 1)
        return V((x * wave, y * wave, z * wave))
    h.sphere((0, 0.012, 0.006), (0.12, 0.146, 0.133), hair, 72, 40, cap)
    if dot:
        h.sphere((0, 0.085, 0.118), (0.062, 0.058, 0.055), hair, 24, 16)
        h.torus((0, 0.085, 0.092), 0.043, 0.008, "red_paint", (0, 0.3, 1))
        for s in (-1, 1):
            h.torus((0.043 * s, 0.01, -0.124), 0.027, 0.0036, "brass", (0, 0, 1), 26, 6)
            h.tube([(0.07 * s, 0.015, -0.122), (0.115 * s, 0.022, -0.06), (0.118 * s, 0.012, 0.02)], 0.003, "brass", 6)
        h.tube([(-0.016, 0.015, -0.128), (0, 0.022, -0.132), (0.016, 0.015, -0.128)], 0.0032, "brass", 6)
        h.tube(spline([(-0.12, 0.03, 0.01), (-0.085, 0.14, 0.01), (0, 0.175, 0.01), (0.085, 0.14, 0.01), (0.12, 0.03, 0.01)], 6), 0.011, "iron", 8)
        for s in (-1, 1):
            h.lathe((0.108 * s, 0.0, 0.01), (s, 0, 0), [(0, 0.038), (0.02, 0.042), (0.033, 0.026)], "iron", 18)
        h.tube(spline([(-0.135, -0.01, -0.005), (-0.12, -0.06, -0.09), (-0.05, -0.072, -0.135)], 7), 0.0045, "iron", 6)
        h.sphere((-0.048, -0.072, -0.137), 0.012, "black", 10, 8)
    head_at = (0, 1.665, -0.005)
    head = make_object("head", h, root, head_at)

    for s, side in ((-1, "l"), (1, "r")):
        eye_at = (0.041 * s, 0.01, -0.092)
        e = B()
        e.sphere(eye_at, (0.019, 0.013, 0.012), "eyewhite", 14, 10)
        e.sphere((0.041 * s, 0.01, -0.1035), 0.0068, "cardigan" if dot else "blue_paint", 10, 8)
        e.sphere((0.041 * s, 0.01, -0.109), 0.0032, "black", 8, 6)
        e.tube(spline([(0.02 * s, 0.022, -0.108), (0.041 * s, 0.027, -0.113), (0.064 * s, 0.02, -0.102)], 5), 0.0045, skin, 6)
        make_object("eye_" + side, shifted(e, eye_at), head, eye_at)
        brow_at = (0.044 * s, 0.046, -0.114)
        br = B()
        br.tube(spline([(0.017 * s, 0.04, -0.119), (0.043 * s, 0.05, -0.119), (0.072 * s, 0.038, -0.105)], 5), [0.0045, 0.0065, 0.002], "hair_grey" if dot else "hair_dark", 6)
        make_object("brow_" + side, shifted(br, brow_at), head, brow_at)
    jaw_at = (0, -0.045, -0.05)
    j = B()
    j.tube(spline([(-0.024, -0.064, -0.105), (0, -0.069, -0.116), (0.024, -0.064, -0.105)], 6), [0.002, 0.0065, 0.002], "lips", 8)
    j.sphere((0, -0.088, -0.085), (0.034, 0.022, 0.028), skin, 14, 10)
    make_object("jaw", shifted(j, jaw_at), head, jaw_at)
    bake_ao(list(bpy.data.objects), 0.12, 14, 0.6)


# ---------------------------------------------------------------- creatures
def cloth_strip(b, rng, top, width, length, out, mat):
    top = V(top)
    out = V(out).normalized()
    side = out.cross(V((0, 1, 0))).normalized()
    grid = []
    ph = rng.uniform(0, 6)
    for j in range(7):
        t = j / 6
        row = []
        for i in range(4):
            u = i / 3 - 0.5
            w = width * (1.0 - 0.45 * t)
            p = top + side * u * w + out * (0.09 * t * t + 0.025 * math.sin(t * 7 + ph + u * 4))
            p.y -= length * t + (rng.uniform(0, 0.08) if j == 6 else 0)
            row.append(tuple(p))
        grid.append(row)
    b.sheet(grid, mat, 0.008)


def ragpicker():
    reset()
    rng = random.Random(11)
    root = make_object("ragpicker_root", None)
    body = B()
    body.tube(spline([(0, 0.3, 0.02), (0, 0.8, 0.06), (0, 1.2, 0.05), (0, 1.48, -0.08)], 8), [0.2, 0.17, 0.25, 0.14], "rag_a", 20)
    for ring_y, rad, n, length in ((1.46, 0.2, 11, 0.55), (1.2, 0.27, 13, 0.62), (0.9, 0.24, 13, 0.66), (0.62, 0.23, 11, 0.55)):
        for i in range(n):
            a = math.tau * i / n + rng.uniform(-0.2, 0.2)
            o = (math.sin(a), 0, math.cos(a))
            cloth_strip(body, rng, (o[0] * rad, ring_y + rng.uniform(-0.05, 0.05), o[2] * rad * 0.8 - 0.02), rng.uniform(0.11, 0.2), length * rng.uniform(0.7, 1.15), o, rng.choice(["rag_a", "rag_b", "rag_c", "rag_d"]))
    # Scrap bundle on the back: pipes, a bucket, rope and tins.
    for i in range(7):
        a = V((rng.uniform(-0.22, 0.22), rng.uniform(0.9, 1.2), 0.3))
        d = V((rng.uniform(-0.35, 0.35), rng.uniform(0.45, 0.85), rng.uniform(-0.05, 0.25)))
        body.cyl(a, a + d, rng.uniform(0.018, 0.038), rng.choice(["rust", "copper", "iron"]), 10)
        body.torus(a + d, 0.035, 0.012, "rust", d, 14, 6)
    body.lathe((0.14, 0.95, 0.36), (0.2, 1, 0.15), [(0, 0.09), (0.19, 0.12)], "iron", 16)
    body.torus((0.18, 1.15, 0.39), 0.12, 0.008, "steel", (0.2, 1, 0.15))
    for y in (1.02, 1.17):
        body.torus((0, y, 0.08), 0.26, 0.014, "leather", (0.15, 1, 0), 30, 6)
    for i in range(5):
        x = rng.uniform(-0.25, 0.25)
        body.cyl((x, 0.72, -0.2), (x, 0.81, -0.2), 0.04, "steel", 10)
        body.tube([(x, 0.81, -0.2), (x * 0.8, 0.98, -0.17)], 0.005, "leather", 5)
    for i, s in enumerate((-1, 1)):  # arms hang from their own shoulder joints
        arm = B()
        sh = V((0.22 * s, 1.35, -0.02))
        arm.tube([p - sh for p in spline([(0.22 * s, 1.35, -0.02), (0.4 * s, 1.05, -0.08), (0.36 * s, 0.72, -0.24)], 8)], [0.07, 0.05, 0.028], "rag_a", 12)
        for k in range(3):
            cloth_strip(arm, rng, (0.1 * s, -0.12 - k * 0.08, -0.02), 0.09, 0.3, (s, 0, 0), rng.choice(["rag_b", "rag_c", "rag_d"]))
        for k in range(4):
            finger(arm, V((0.36 * s + (k - 1.5) * 0.028, 0.71, -0.245)) - sh, ((k - 1.5) * 0.2, -1, -0.35), 0.19, 0.009, 0.2, "bone_dk")
        make_object("arm%d" % i, arm, root, tuple(sh))
    for s in (-1, 1):
        body.tube([(0.11 * s, 0.55, 0.04), (0.15 * s, 0.28, -0.04), (0.14 * s, 0.05, 0.02)], [0.075, 0.05, 0.04], "rag_c", 10)
        body.sphere((0.14 * s, 0.04, -0.04), (0.07, 0.045, 0.14), "rubber", 12, 8)
    make_object("body", body, root)
    h = B()

    def hood(p):
        x, y, z = p
        if z < -0.08 and y < 0.12:
            return V((x * 0.82, y * 0.86, -0.08 + (z + 0.08) * -0.15))
        return V((x, y + 0.04 * max(0, z / 0.2), z * (1.25 if z > 0 else 1.05))) * (1 + 0.04 * math.sin(x * 70) * math.sin(y * 55))
    h.sphere((0, 0, 0), (0.19, 0.2, 0.19), "rag_d", 40, 28, hood)
    h.sphere((0, -0.015, -0.06), (0.12, 0.14, 0.07), "socket", 24, 16)
    for s in (-1, 1):
        h.sphere((0.047 * s, 0.015, -0.128), (0.02, 0.012, 0.012), "teal_glow", 12, 8)
    for i in range(30):
        a = rng.uniform(-1.6, 1.6)
        x, z = math.sin(a) * 0.14, -math.cos(a) * 0.1
        L = rng.uniform(0.25, 0.55)
        h.tube(spline([(x, 0.1, z), (x * 1.25 + rng.uniform(-.03, .03), -0.08, z - 0.04), (x * 1.2 + rng.uniform(-.08, .08), -L, z - rng.uniform(-.02, .09))], 6), [0.006, 0.004, 0.0015], "hair_dark", 5)
    make_object("head", h, root, (0, 1.58, -0.14))
    bake_ao(list(bpy.data.objects), 0.2, 12, 0.75)


def knuckler():
    reset()
    root = make_object("knuckler_root", None)
    b = B()
    rng = random.Random(4)
    b.sphere((0, 0.19, 0.01), (0.12, 0.07, 0.13), "bone_dk", 24, 16, lambda p: p * (1 + 0.16 * noise.noise(p * 40)))
    for i in range(9):
        a = math.tau * i / 9
        b.sphere((math.cos(a) * 0.07, 0.235 - 0.02 * (i % 2), math.sin(a) * 0.08), rng.uniform(0.027, 0.04), "bone", 12, 8)
    for x in (-0.042, 0.042):
        b.sphere((x, 0.215, -0.122), 0.017, "red_glow", 10, 8)
        b.torus((x, 0.215, -0.118), 0.022, 0.007, "socket", (0, 0, 1), 14, 6)
    for i in range(5):
        x = (i - 2) * 0.026
        b.lathe((x, 0.165, -0.11), (x * 2, -1, -0.5), [(0, 0.009), (0.045, 0.001)], "tooth", 8)
    make_object("body", b, root)
    for i in range(6):
        a = math.tau * i / 6.0
        leg = B()
        bone(leg, (0.01, 0.0, 0), (0.12, 0.1, 0), 0.016)
        bone(leg, (0.125, 0.1, 0), (0.23, -0.03, 0.0), 0.0125)
        bone(leg, (0.232, -0.035, 0), (0.262, -0.17, 0.0), 0.009)
        leg.lathe((0.262, -0.165, 0), (0.1, -1, 0), [(0, 0.009), (0.035, 0.0)], "socket", 7)
        j = make_object("leg%d" % i, leg, root, (math.cos(a) * 0.09, 0.18, math.sin(a) * 0.09))
        j.rotation_euler = (0, 0, -a)
    bake_ao(list(bpy.data.objects), 0.08, 12, 0.6)


def listener():
    reset()
    rng = random.Random(7)
    root = make_object("listener_root", None)
    b = B()
    prof = [(0.02, 0.45), (0.25, 0.27), (0.7, 0.15), (1.2, 0.115), (1.6, 0.19), (1.95, 0.25), (2.2, 0.17), (2.45, 0.07)]
    b.tube(spline([(0, y, 0) for y, r in prof], 8), [r for y, r in prof], "deep_skin", 32, True, (1.0, 0.75))
    for i in range(16):  # trailing folds
        a = math.tau * i / 16
        cloth_strip(b, rng, (math.sin(a) * 0.17, 0.82, math.cos(a) * 0.13), 0.12, rng.uniform(0.62, 0.8), (math.sin(a), 0, math.cos(a)), "deep_dk")
    for i in range(6):
        y = 1.92 - i * 0.1
        for s in (-1, 1):
            b.tube(spline([(0.02 * s, y + 0.03, -0.18), (0.2 * s, y, -0.14), (0.25 * s - i * 0.012 * s, y - 0.035, 0.02)], 6), 0.012, "bone_dk", 7)
    for i in range(22):
        b.sphere((rng.uniform(-.14, .14), rng.uniform(1.0, 1.8), -rng.uniform(.11, .18)), rng.uniform(.008, .022), "teal_glow" if i % 4 == 0 else "deep_dk", 8, 6)
    b.torus((0, 2.3, 0), 0.085, 0.02, "verdigris", (0, 1, 0))
    make_object("body", b, root)
    h = B()

    def head_fn(p):
        x, y, z = p
        z2 = z
        if z < 0:
            z2 = z * (1 - 0.3 * g(y - 0.02, 0.05)) + 0.02 * g(y + 0.13, 0.04)
        return V((x * (1 - 0.3 * max(0, -y / 0.3)), y, z2))
    h.sphere((0, 0, 0), (0.17, 0.3, 0.18), "deep_skin", 40, 32, head_fn)
    for k in range(9):
        x = (k - 4) * 0.018
        h.tube([(x, -0.09, -0.145), (x, -0.17, -0.12)], 0.0035, "brass", 6)
    h.tube([(-0.08, -0.09, -0.135), (0, -0.095, -0.158), (0.08, -0.09, -0.135)], 0.007, "brass", 6)
    h.tube([(-0.07, -0.17, -0.11), (0, -0.175, -0.138), (0.07, -0.17, -0.11)], 0.007, "brass", 6)
    for s in (-1, 1):  # listening horns
        h.lathe((0.13 * s, 0.03, 0), (s, 0.18, -0.18), [(0, 0.045), (0.07, 0.04), (0.14, 0.07), (0.21, 0.13), (0.27, 0.21)], "verdigris", 28, False)
        for d, r in ((0.07, 0.042), (0.14, 0.072), (0.27, 0.212)):
            a = V((0.13 * s, 0.03, 0)) + V((s, 0.18, -0.18)).normalized() * d
            h.torus(a, r, 0.01, "brass", (s, 0.18, -0.18), 30, 6)
        h.lathe((0.14 * s, 0.033, -0.002), (s, 0.18, -0.18), [(0, 0.035), (0.1, 0.03)], "socket", 14)
    make_object("head", h, root, (0, 2.68, 0))
    for idx, s in ((0, -1), (1, 1)):
        a = B()
        a.tube(spline([(0, 0, 0), (0.22 * s, -0.45, 0.04), (0.2 * s, -0.95, -0.02), (0.27 * s, -1.55, -0.08)], 10), [0.075, 0.035, 0.045, 0.022], "deep_skin", 14)
        a.sphere((0.2 * s, -0.95, -0.02), 0.052, "verdigris", 14, 10)
        for f in range(4):
            base = V((0.27 * s + (f - 1.5) * 0.026, -1.56, -0.08))
            mid = base + V(((f - 1.5) * 0.05, -0.2, -0.04))
            end = mid + V(((f - 1.5) * 0.02, -0.2, 0.02))
            a.tube(spline([base, mid, end], 5), [0.012, 0.009, 0.002], "deep_dk", 8)
            a.sphere(end, 0.009, "teal_glow", 8, 6)
        make_object("arm%d" % idx, a, root, (0.23 * s, 2.14, 0))
    bake_ao(list(bpy.data.objects), 0.25, 12, 0.7)


def mask(scale=1.0):
    b = B()

    def fn(p):
        x, y, z = p
        if z > 0:
            return V((x, y, z * 0.2))
        for s in (-1, 1):
            d = math.hypot(x - 0.13 * s, (y - 0.09) * 1.5)
            if d < 0.09:
                z += 0.16 * (1 - (d / 0.09) ** 2)
        d = math.hypot(x * 1.15, (y + 0.19) * 0.85)
        if d < 0.11:
            z += 0.2 * (1 - (d / 0.11) ** 2)
        z -= 0.08 * g(x, 0.045) * g(y + 0.03, 0.09)
        z -= 0.035 * g(y - 0.16, 0.035)
        return V((x, y, z))
    b.sphere((0, 0, 0), (0.3, 0.4, 0.22), "cream_paint", 48, 36, fn)
    for s in (-1, 1):
        b.sphere((0.13 * s, 0.09, -0.04), 0.045, "teal_glow", 14, 10)
    b.sphere((0, -0.19, 0.0), (0.07, 0.09, 0.03), "teal_glow", 14, 10)
    out = B()
    return out.merge(b, scale=(scale,) * 3)


def undertone():
    reset()
    rng = random.Random(5)
    root = make_object("undertone_root", None)

    def lumpy(seed, amp=0.22):
        return lambda p: p * (1 + amp * noise.noise(p * 2.6 + V((seed, 0, 0))) + amp * 0.45 * noise.noise(p * 7.0 + V((0, seed, 0))))
    for i in range(16):
        b = B()
        r = (1.75 - i * 0.075) * 0.55
        b.sphere((0, 0, 0), (r * 1.15, r * 0.8, r * 0.85), "deep_skin", 40, 28, lumpy(i * 3.1))
        for k in range(14):
            a, e = rng.uniform(0, math.tau), rng.uniform(-0.6, 0.6)
            p = V((math.sin(a) * r * 1.12, e * r * 0.7, math.cos(a) * r * 0.82))
            b.sphere(p, rng.uniform(0.04, 0.12), "teal_glow" if k % 6 == 0 else "deep_dk", 10, 8)
        make_object("lump%d" % i, b, root, (rng.uniform(-0.35, 0.35), i * 0.31 + 0.2, rng.uniform(-0.25, 0.3)))
    junk = B()
    for i in range(26):
        a = V((rng.uniform(-1.1, 1.1), rng.uniform(0.3, 4.2), rng.uniform(-0.5, 0.6)))
        d = V((rng.uniform(-1, 1), rng.uniform(-0.3, 0.9), rng.uniform(-0.8, 0.6))).normalized() * rng.uniform(0.9, 1.9)
        mid = a + d * 0.55 + V((rng.uniform(-.3, .3), rng.uniform(-.3, .3), 0))
        junk.tube(spline([a, mid, a + d], 7), 0.065, rng.choice(["rust", "iron", "copper", "verdigris"]), 10)
        junk.torus(a + d, 0.08, 0.028, "rust", a + d - mid, 16, 6)
        junk.bolts(a + d, a + d - mid, 0.08, 6, 0.016)
    for i in range(9):  # drowned furniture and doors
        c = (rng.uniform(-1.5, 1.5), rng.uniform(0.8, 3.8), rng.uniform(-0.9, 0.5))
        r = (rng.uniform(-40, 40), rng.uniform(0, 180), rng.uniform(-40, 40))
        w, hh = rng.uniform(0.35, 0.7), rng.uniform(0.5, 1.0)
        junk.box(c, (w, hh, 0.07), "wood_dk", r, 0.015)
        junk.merge(B().box((0, 0, 0), (w * 0.7, hh * 0.35, 0.1), "wood", None, 0.015), c, r)
    for i in range(14):  # reaching arms
        a = rng.uniform(0, math.tau)
        base = V((math.sin(a) * 0.8, rng.uniform(0.8, 3.6), math.cos(a) * 0.5 - 0.2))
        tip = base + V((math.sin(a) * rng.uniform(.5, 1.1), rng.uniform(-.6, .7), math.cos(a) * 0.5 - 0.3))
        junk.tube(spline([base, (base + tip) * 0.5 + V((0, 0.25, 0)), tip], 8), [0.13, 0.08, 0.035], "deep_skin", 10)
        for f in range(4):
            finger(junk, tip, ((f - 1.5) * 0.45, rng.uniform(-.5, .5), -1), 0.24, 0.014, -0.1, "deep_skin")
    make_object("junk", junk, root)
    for i, (p, s) in enumerate((((0, 4.75, -0.6), 1.15), ((-1.0, 3.0, -0.85), 0.85), ((0.85, 2.0, -1.05), 0.9))):
        o = make_object("face%d" % i, mask(s), root, p)
    bake_ao([o for o in bpy.data.objects], 0.6, 8, 0.7)


def pip():
    reset()
    root = make_object("pip_root", None)
    b = B()
    b.sphere((0, 0.14, 0.02), (0.11, 0.105, 0.17), "brass", 32, 24)
    for z in (-0.03, 0.05, 0.12):
        b.torus((0, 0.14, z), 0.11 * math.sqrt(max(0.05, 1 - ((z - 0.02) / 0.17) ** 2)), 0.006, "copper", (0, 0, 1), 30, 6)
        b.bolts((0, 0.245 - abs(z - 0.02) * 0.35, z), (0, 1, 0), 0.018, 2, 0.006)
    for x in (-0.085, 0.085):
        for z in (-0.07, 0.11):
            b.tube([(x * 0.8, 0.11, z), (x * 1.15, 0.065, z - 0.02), (x * 1.05, 0.02, z - 0.035)], [0.028, 0.018, 0.015], "copper", 10)
            for t in (-1, 0, 1):
                b.tube([(x * 1.05, 0.015, z - 0.035), (x * 1.05 + t * 0.016, 0.008, z - 0.075)], 0.006, "steel", 6)
    b.cyl((0.0, 0.25, 0.05), (0.0, 0.29, 0.05), 0.012, "steel", 8)
    b.torus((0, 0.315, 0.05), 0.027, 0.008, "brass", (0, 0, 1))
    tail = spline([(0, 0.13, 0.18), (0.05, 0.07, 0.28), (-0.04, 0.045, 0.36), (0.02, 0.1, 0.46)], 8)
    b.tube(tail, lambda t: 0.018 - 0.012 * t, "leather", 8)
    for i in range(2, len(tail) - 1, 3):
        b.torus(tail[i], 0.017 - 0.011 * i / len(tail), 0.004, "brass", tail[i + 1] - tail[i - 1], 12, 5)
    make_object("body", b, root)
    h = B()
    h.lathe((0, 0, 0.06), (0, -0.12, -1), [(0, 0.075), (0.05, 0.09), (0.1, 0.066), (0.16, 0.03), (0.19, 0.012)], "brass", 24)
    h.sphere((0, -0.022, -0.132), 0.017, "black", 10, 8)
    for s in (-1, 1):
        h.sphere((0.062 * s, 0.075, 0.015), (0.052, 0.055, 0.012), "copper", 20, 12)
        h.sphere((0.062 * s, 0.075, 0.004), (0.033, 0.036, 0.008), "lips", 16, 10)
        h.torus((0.048 * s, 0.035, -0.066), 0.024, 0.007, "steel", (0.45 * s, 0.35, -1), 18, 6)
        for k in range(3):
            h.tube([(0.018 * s, -0.02, -0.12), (0.12 * s, -0.01 - k * 0.022, -0.12 + k * 0.01)], 0.0018, "steel", 4)
    h.sphere((0.047, 0.035, -0.066), 0.02, "blue_glow", 14, 10)
    h.sphere((-0.047, 0.035, -0.066), 0.017, "black", 12, 8)
    make_object("head", h, root, (0, 0.19, -0.17))
    bake_ao(list(bpy.data.objects), 0.07, 14, 0.65)


def crawling_hand():
    reset()
    root = make_object("hand_root", None)
    b = B()
    b.sphere((0, 0.1, 0.005), (0.062, 0.022, 0.05), "bone", 24, 14, lambda p: p * (1 + 0.15 * noise.noise(p * 60)))
    for i in range(4):
        x = -0.055 + i * 0.037
        bone(b, (x * 0.45, 0.105, 0.05), (x, 0.11, -0.055), 0.009, "bone", 1.4)
    finger(b, (0.05, 0.095, 0.02), (1, -0.25, -0.5), 0.11, 0.013, 0.1)
    b.cyl((0, 0.1, 0.045), (0, 0.108, 0.11), 0.03, "bone_dk", 12)
    b.torus((0, 0.107, 0.095), 0.036, 0.009, "leather", (0, 0.1, 1))
    b.sphere((0.012, 0.135, 0.095), 0.01, "green_glow", 8, 6)
    make_object("body", b, root)
    for i in range(4):
        x = -0.055 + i * 0.037
        f = B()
        bone(f, (0, 0, 0), (0, 0.012, -0.06), 0.01)
        bone(f, (0, 0.012, -0.062), (0, -0.04, -0.112), 0.0088)
        bone(f, (0, -0.042, -0.114), (0, -0.095, -0.128), 0.0072)
        make_object("leg%d" % i, f, root, (x, 0.105, -0.057))
    bake_ao(list(bpy.data.objects), 0.05, 12, 0.6)


ALL = {"morrow": morrow, "dot": lambda: human("dot"), "vale": lambda: human("vale"), "pip": pip,
       "ragpicker": ragpicker, "knuckler": knuckler, "listener": listener, "undertone": undertone, "hand": crawling_hand}
