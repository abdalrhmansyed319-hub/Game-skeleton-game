"""Environment kit and hand tools. Pieces face -Z; floor pieces sit on y=0, wall pieces have their back at z=0."""
import math, random
from lib import *

PIECES = {}


def piece(fn):
    PIECES[fn.__name__] = fn
    return fn


def flange(b, p, axis, r, mat="rust"):
    a = V(axis).normalized()
    p = V(p)
    b.cyl(p - a * 0.045, p + a * 0.045, r * 1.5, mat, 18)
    b.bolts(p + a * 0.045, a, r * 1.24, 8, r * 0.11)
    b.bolts(p - a * 0.045, -a, r * 1.24, 8, r * 0.11)


# ------------------------------------------------ masonry
def arch(width):
    b = B()
    rng = random.Random(width)
    half = width / 2.0
    spring = 2.75
    crown = 4.34
    d = 0.5
    for s in (-1, 1):
        y = 0.0
        b.box((s * (half - 0.12), 0.18, 0), (0.3, 0.36, d + 0.14), "stone", None, 0.035)
        y = 0.36
        i = 0
        while y < spring - 0.12:
            h = 0.235
            w = 0.24 if i % 2 == 0 else 0.2
            b.box((s * (half - w / 2 + 0.01), y + h / 2, rng.uniform(-.008, .008)), (w, h - 0.014, d - (0.04 if i % 2 else 0.0)), "stone", None, 0.022)
            y += h
            i += 1
        b.box((s * (half - 0.16), spring, 0), (0.36, 0.17, d + 0.12), "stone", None, 0.035)
    n = int(9 + width * 3.2)
    rise = crown - spring
    for k in range(n):
        a0 = math.pi * k / n
        am = math.pi * (k + 0.5) / n
        rx, ry = half - 0.13, rise - 0.08
        x, y = -math.cos(am) * rx, spring + 0.08 + math.sin(am) * ry
        tx, ty = math.sin(am) * rx, math.cos(am) * ry
        ang = math.degrees(math.atan2(ty, tx))
        seg = math.hypot(tx, ty) * math.pi / n
        key = k == n // 2
        b.box((x, y, rng.uniform(-.008, .008)), (seg - 0.016, 0.36 if key else 0.26, d + (0.08 if key else 0.0)), "stone", (0, 0, ang), 0.022)
    return b


for w in (2, 4, 6, 8):
    PIECES["arch%d" % w] = (lambda w=w: arch(w))


@piece
def column():
    b = B()
    b.box((0, 0.2, 0), (0.62, 0.4, 0.62), "stone", None, 0.05)
    b.lathe((0, 0.4, 0), (0, 1, 0), [(0, 0.27), (0.08, 0.22), (0.14, 0.2), (3.4, 0.18), (3.46, 0.23), (3.56, 0.25), (3.7, 0.3)], "stone", 12)
    b.box((0, 4.25, 0), (0.64, 0.32, 0.64), "stone", None, 0.05)
    for y in (0.9, 2.7):
        b.torus((0, y, 0), 0.205, 0.022, "iron", (0, 1, 0), 24, 8)
        b.bolts((0, y, -0.22), (0, 0, -1), 0.0, 1, 0.02)
    return b


# ------------------------------------------------ pipework
@piece
def pipe2():
    b = B()
    b.cyl((-1.0, 0, -0.2), (1.0, 0, -0.2), 0.11, "copper", 18, bevel=False)
    flange(b, (-0.78, 0, -0.2), (1, 0, 0), 0.11)
    b.box((0.45, 0, -0.09), (0.07, 0.27, 0.2), "iron")
    b.torus((0.45, 0, -0.2), 0.118, 0.018, "iron", (1, 0, 0), 22, 6)
    b.box((0.45, 0, -0.008), (0.16, 0.34, 0.016), "iron")
    return b


@piece
def pipes_small():
    b = B()
    for y, r, m in ((0.0, 0.045, "verdigris"), (0.14, 0.032, "iron"), (-0.12, 0.028, "rust")):
        b.cyl((-1.0, y, -0.09), (1.0, y, -0.09), r, m, 10, bevel=False)
        b.cyl((-0.3 - y, y, -0.09), (-0.2 - y, y, -0.09), r * 1.35, "rust", 10)
    for x in (-0.6, 0.6):
        b.box((x, 0.01, -0.035), (0.05, 0.36, 0.07), "iron")
    return b


@piece
def pipe_riser():
    b = B()
    b.cyl((0, 0.0, -0.22), (0, 4.4, -0.22), 0.15, "iron", 20, bevel=False)
    for y in (0.25, 1.9, 3.5):
        flange(b, (0, y, -0.22), (0, 1, 0), 0.15, "rust")
    for y in (1.0, 2.7):
        b.torus((0, y, -0.22), 0.16, 0.022, "rust", (0, 1, 0), 24, 6)
        b.box((0, y, -0.05), (0.1, 0.07, 0.12), "rust")
    b.tube(spline([(0.0, 1.45, -0.22), (0.28, 1.45, -0.22), (0.4, 1.6, -0.2), (0.4, 2.3, -0.12), (0.4, 2.45, 0.02)], 8), 0.06, "copper", 12)
    b.torus((0.4, 1.95, -0.16), 0.085, 0.014, "red_paint", (0, 0, 1), 20, 6)
    for k in range(3):
        b.box((0.4, 1.95, -0.16), (0.165, 0.012, 0.012), "red_paint", (0, 0, k * 60), 0.002)
    return b


@piece
def valve_body():
    b = B()
    b.cyl((-0.55, 1.0, -0.22), (0.55, 1.0, -0.22), 0.12, "iron", 18, bevel=False)
    for s in (-1, 1):
        flange(b, (0.42 * s, 1.0, -0.22), (1, 0, 0), 0.12)
        b.tube(spline([(0.55 * s, 1.0, -0.22), (0.72 * s, 0.97, -0.2), (0.78 * s, 0.8, -0.16), (0.78 * s, 0.0, -0.16)], 8), 0.12, "iron", 16)
        flange(b, (0.78 * s, 0.14, -0.16), (0, 1, 0), 0.12)
    b.sphere((0, 1.0, -0.22), (0.21, 0.19, 0.19), "rust", 24, 16)
    b.cyl((0, 1.0, -0.22), (0, 1.0, -0.5), 0.075, "rust", 14)
    b.cyl((0, 1.0, -0.5), (0, 1.0, -0.56), 0.035, "steel", 10)
    return b


@piece
def valve_handle():
    b = B()
    b.torus((0, 0, 0), 0.27, 0.032, "red_paint", (0, 0, 1), 36, 10)
    b.cyl((0, 0, -0.035), (0, 0, 0.035), 0.065, "red_paint", 16)
    for k in range(5):
        a = math.tau * k / 5
        b.tube([(0, 0, 0), (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.012), (math.cos(a) * 0.26, math.sin(a) * 0.26, 0)], 0.017, "red_paint", 8)
    b.bolts((0, 0, -0.035), (0, 0, -1), 0.0, 1, 0.022, "steel")
    return b


@piece
def gauge():
    b = B()
    b.cyl((0, 0, 0.0), (0, 0, -0.07), 0.17, "brass", 28)
    b.cyl((0, 0, -0.068), (0, 0, -0.076), 0.14, "paper", 28, bevel=False)
    b.torus((0, 0, -0.078), 0.152, 0.018, "brass", (0, 0, 1), 32, 8)
    for i in range(9):
        a = math.radians(225 - i * 33.75)
        b.box((math.cos(a) * 0.115, math.sin(a) * 0.115, -0.079), (0.028, 0.007, 0.003), "red_paint" if i >= 7 else "black", (0, 0, math.degrees(a)), 0)
    b.cyl((0, -0.16, -0.035), (0, -0.3, -0.035), 0.022, "brass", 10)
    return b


@piece
def needle():
    b = B()
    b.tube([(0, -0.03, 0), (0, 0.0, 0), (0, 0.11, 0)], [0.012, 0.01, 0.002], "black", 6, True, (1.0, 0.4))
    b.cyl((0, 0, 0.006), (0, 0, -0.01), 0.018, "brass", 10)
    return b


@piece
def outlet():
    b = B()
    b.box((0, 0.9, -0.04), (0.6, 0.6, 0.08), "blue_paint", None, 0.03)
    b.bolts((0, 0.9, -0.08), (0, 0, -1), 0.33, 4, 0.025)
    b.cyl((0, 0.9, -0.08), (0, 0.9, -0.3), 0.13, "blue_paint", 20)
    b.torus((0, 0.9, -0.3), 0.14, 0.032, "brass", (0, 0, 1), 28, 8)
    b.cyl((0, 0.9, -0.29), (0, 0.9, -0.31), 0.085, "black", 18)
    b.cyl((0, 1.2, -0.08), (0, 4.0, -0.08), 0.06, "blue_paint", 12, bevel=False)
    return b


@piece
def pump():
    b = B()
    b.box((0, 0.11, 0), (2.0, 0.22, 0.95), "concrete", None, 0.03)
    b.box((0, 0.26, 0), (1.85, 0.08, 0.72), "iron")
    b.lathe((0.42, 0.78, 0.17), (0, 0, -1), [(0, 0.2), (0.02, 0.45), (0.1, 0.5), (0.24, 0.5), (0.32, 0.45), (0.34, 0.2)], "green_paint", 40)
    b.bolts((0.42, 0.78, -0.17), (0, 0, -1), 0.4, 12, 0.027)
    b.cyl((0.42, 0.78, -0.17), (0.42, 0.78, -0.3), 0.16, "green_paint", 24)
    flange(b, (0.42, 0.78, -0.3), (0, 0, 1), 0.11)
    b.box((0.42, 0.4, 0), (0.55, 0.3, 0.34), "green_paint", None, 0.04)
    b.cyl((0.42, 1.2, 0.0), (0.42, 2.0, 0.0), 0.16, "iron", 20, bevel=False)
    flange(b, (0.42, 1.42, 0.0), (0, 1, 0), 0.16)
    b.cyl((-0.95, 0.72, 0), (-0.2, 0.72, 0), 0.33, "blue_paint", 32)
    for i in range(12):
        b.torus((-0.87 + i * 0.05, 0.72, 0), 0.335, 0.012, "blue_paint", (1, 0, 0), 32, 6)
    b.cyl((-1.08, 0.72, 0), (-0.95, 0.72, 0), 0.24, "iron", 24)
    b.cyl((-0.2, 0.72, 0), (0.25, 0.72, 0), 0.075, "steel", 16)
    b.torus((0.02, 0.72, 0), 0.11, 0.035, "iron", (1, 0, 0), 24, 8)
    b.box((-0.58, 1.09, 0), (0.26, 0.13, 0.22), "blue_paint", None, 0.02)
    b.tube(spline([(-0.58, 1.14, 0), (-0.58, 1.5, 0.1), (-0.9, 1.45, 0.3), (-1.0, 0.3, 0.42)], 10), 0.025, "rubber", 8)
    b.box((-0.45, 0.34, 0), (0.4, 0.1, 0.4), "iron")
    return b


@piece
def turbine():
    b = B()
    b.box((0, 0.15, 0.1), (2.9, 0.3, 1.3), "concrete", None, 0.04)
    b.torus((0, 1.55, 0.1), 1.12, 0.17, "green_paint", (0, 0, 1), 56, 14)
    b.torus((0, 1.55, -0.14), 1.14, 0.05, "rust", (0, 0, 1), 56, 8)
    b.bolts((0, 1.55, -0.19), (0, 0, -1), 1.14, 24, 0.035)
    b.cyl((0, 1.55, 0.48), (0, 1.55, 0.6), 1.15, "iron", 48)
    for s in (-1, 1):
        b.box((1.0 * s, 0.7, 0.15), (0.42, 0.9, 0.62), "green_paint", None, 0.05)
        b.tube(spline([(1.2 * s, 1.9, 0.2), (1.55 * s, 2.3, 0.2), (1.55 * s, 3.6, 0.3), (1.55 * s, 4.4, 0.3)], 10), 0.17, "iron", 18)
        flange(b, (1.55 * s, 3.0, 0.255), (0, 1, 0), 0.17)
    for a in (0, 90, 45, 135):
        b.box((0, 1.55, -0.2), (2.18, 0.035, 0.03), "iron", (0, 0, a), 0.008)
    return b


@piece
def rotor():
    b = B()
    b.cyl((0, 0, -0.12), (0, 0, 0.2), 0.22, "brass", 24)
    b.sphere((0, 0, -0.12), (0.17, 0.17, 0.14), "brass", 20, 12)
    for k in range(9):
        a = math.tau * k / 9
        grid = []
        for j in range(5):
            t = j / 4
            r = 0.2 + 0.75 * t
            w = 0.14 + 0.13 * t
            tw = a + 0.28 * t
            row = []
            for i in (-1, 0, 1):
                row.append((math.cos(tw + i * w / r * 0.5) * r, math.sin(tw + i * w / r * 0.5) * r, 0.04 + i * 0.09 * (1 - 0.4 * t)))
            grid.append(row)
        b.sheet(grid, "steel", 0.022)
    return b


# ------------------------------------------------ fixtures
@piece
def lamp_hang():
    b = B()
    b.lathe((0, 0.02, 0), (0, 1, 0), [(0, 0.3), (0.02, 0.29), (0.11, 0.17), (0.17, 0.08), (0.24, 0.06)], "green_paint", 28, False)
    b.torus((0, 0.02, 0), 0.3, 0.012, "brass", (0, 1, 0), 32, 6)
    b.sphere((0, -0.035, 0), (0.075, 0.095, 0.075), "amber_glow", 14, 10)
    for k in range(4):
        b.torus((0, -0.01, 0), 0.115, 0.006, "iron", (math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4)), 24, 5)
    b.cyl((0, 0.24, 0), (0, 1.3, 0), 0.012, "black", 6, bevel=False)
    return b


@piece
def lamp_wall():
    b = B()
    b.box((0, 0, -0.025), (0.2, 0.32, 0.05), "iron", None, 0.02)
    b.tube(spline([(0, 0.06, -0.05), (0, 0.16, -0.16), (0, 0.1, -0.22)], 6), 0.022, "iron", 8)
    b.lathe((0, 0.1, -0.22), (0, -1, 0), [(0, 0.04), (0.04, 0.09), (0.06, 0.09)], "iron", 18)
    b.sphere((0, -0.02, -0.22), (0.06, 0.085, 0.06), "amber_glow", 14, 10)
    b.cyl((0, -0.12, -0.22), (0, -0.14, -0.22), 0.045, "iron", 14)
    for k in range(6):
        a = math.tau * k / 6
        b.tube(spline([(math.cos(a) * 0.085, 0.04, -0.22 + math.sin(a) * 0.085), (math.cos(a) * 0.09, -0.04, -0.22 + math.sin(a) * 0.09), (math.cos(a) * 0.03, -0.13, -0.22 + math.sin(a) * 0.03)], 5), 0.006, "iron", 5)
    return b


@piece
def drain():
    b = B()
    b.torus((0, 0.012, 0), 0.34, 0.026, "rust", (0, 1, 0), 32, 6)
    b.cyl((0, -0.02, 0), (0, 0.006, 0), 0.33, "black", 28, bevel=False)
    for i in range(-3, 4):
        x = i * 0.085
        b.box((x, 0.012, 0), (0.03, 0.022, 2 * math.sqrt(0.1 - x * x)), "rust", None, 0.006)
    return b


@piece
def cable():
    b = B()
    rng = random.Random(2)
    for i in range(4):
        y = rng.uniform(-0.05, 0.08)
        sag = rng.uniform(0.08, 0.3)
        b.tube(spline([(-1.0, y, -0.05 - i * 0.012), (-0.5, y - sag * 0.75, -0.08), (0, y - sag, -0.09), (0.5, y - sag * 0.75, -0.08), (1.0, y, -0.05 - i * 0.012)], 8), 0.014 + 0.004 * (i % 2), "black" if i != 2 else "red_paint", 6)
    for x in (-0.98, 0.98):
        b.box((x, 0.02, -0.035), (0.07, 0.2, 0.07), "iron")
    return b


@piece
def junction():
    b = B()
    b.box((0, 0, -0.07), (0.46, 0.6, 0.14), "cream_paint", None, 0.025)
    b.box((0, 0, -0.145), (0.38, 0.5, 0.012), "cream_paint", None, 0.005)
    b.bolts((0, 0, -0.15), (0, 0, -1), 0.22, 4, 0.012)
    b.box((0, 0.12, -0.155), (0.22, 0.1, 0.006), "amber_glow" if False else "red_paint", None, 0.002)
    b.sphere((-0.1, -0.1, -0.16), 0.022, "green_glow", 8, 6)
    b.cyl((0.08, -0.1, -0.15), (0.08, -0.1, -0.2), 0.025, "black", 10)
    for x in (-0.12, 0.02, 0.14):
        b.tube(spline([(x, -0.3, -0.07), (x, -0.55, -0.06), (x * 1.5, -0.8, -0.03)], 5), 0.018, "iron", 6)
    b.cyl((0, 0.3, -0.07), (0, 2.0, -0.07), 0.028, "iron", 8, bevel=False)
    return b


# ------------------------------------------------ clutter and furniture
@piece
def barrel():
    b = B()
    b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.25), (0.02, 0.29), (0.3, 0.325), (0.45, 0.33), (0.6, 0.325), (0.88, 0.29), (0.9, 0.25)], "green_paint", 28)
    for y in (0.03, 0.27, 0.63, 0.87):
        r = 0.295 if y in (0.03, 0.87) else 0.327
        b.torus((0, y, 0), r, 0.018, "rust", (0, 1, 0), 32, 6)
    b.cyl((0.1, 0.9, 0.05), (0.1, 0.93, 0.05), 0.045, "iron", 10)
    return b


@piece
def crate():
    b = B()
    s = 0.72
    b.box((0, s / 2, 0), (s - 0.07, s - 0.07, s - 0.07), "wood_dk", None, 0.008)
    for side in range(4):
        q = B()
        for i in range(4):
            q.box((-0.27 + i * 0.18, s / 2, -s / 2 + 0.02), (0.17, s - 0.1, 0.035), "wood", None, 0.008)
        for y in (0.06, s - 0.06):
            q.box((0, y, -s / 2 + 0.005), (s, 0.11, 0.045), "wood", None, 0.01)
            q.bolts((-0.3, y, -s / 2 - 0.02), (0, 0, -1), 0.0, 1, 0.012)
            q.bolts((0.3, y, -s / 2 - 0.02), (0, 0, -1), 0.0, 1, 0.012)
        q.box((0, s / 2, -s / 2), (0.09, s * 1.18, 0.022), "wood", (0, 0, 45), 0.006)
        b.merge(q, (0, 0, 0), (0, side * 90, 0))
    for i in range(4):
        b.box((-0.27 + i * 0.18, s - 0.015, 0), (0.17, 0.03, s - 0.02), "wood", None, 0.008)
    return b


@piece
def bucket():
    b = B()
    b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.11), (0.28, 0.16)], "steel", 20, False)
    b.cyl((0, 0.0, 0), (0, 0.02, 0), 0.11, "steel", 20, bevel=False)
    b.torus((0, 0.28, 0), 0.16, 0.012, "steel", (0, 1, 0), 24, 6)
    b.torus((0, 0.28, 0), 0.155, 0.008, "iron", (0.3, 0.1, 1), 20, 5, 0.5)
    b.cyl((0, 0.19, 0), (0, 0.2, 0), 0.143, "sludge", 20, bevel=False)
    return b


@piece
def debris():
    b = B()
    rng = random.Random(8)
    for i in range(22):
        r = rng.random() ** 0.7 * 0.5
        a = rng.uniform(0, math.tau)
        p = (math.cos(a) * r, 0.035 + 0.1 * (1 - r * 2) * rng.random(), math.sin(a) * r * 0.6)
        if i % 3 == 0:
            b.box(p, (0.2, 0.065, 0.1), "brick", (rng.uniform(-25, 25), rng.uniform(0, 180), rng.uniform(-25, 25)), 0.012)
        else:
            q = B().sphere((0, 0, 0), rng.uniform(0.03, 0.09), "stone", 9, 6).jitter(0.035, 14, i)
            b.merge(q, p)
    b.tube([(-0.4, 0.05, 0.1), (0.35, 0.07, -0.18)], 0.024, "rust", 8)
    return b


@piece
def sludge():
    b = B()
    rng = random.Random(3)
    for i in range(26):
        p = (rng.uniform(-0.7, 0.7), rng.uniform(0.0, 1.05), rng.uniform(-0.24, 0.24))
        r = rng.uniform(0.17, 0.36) * (1.25 - p[1] * 0.45)
        q = B().sphere((0, 0, 0), r, "sludge", 18, 12).jitter(r * 0.3, 5, i)
        b.merge(q, p)
    for i in range(16):
        x = rng.uniform(-0.8, 0.8)
        b.tube(spline([(x, rng.uniform(0.4, 1.1), -0.3), (x + 0.04, 0.35, -0.4), (x * 1.15, 0.01, -0.5 - rng.random() * 0.2)], 6), [0.035, 0.025, 0.04], "sludge", 7)
    for i in range(7):
        a = (rng.uniform(-0.7, 0.7), rng.uniform(0.2, 1.0), -0.33)
        b.tube([a, (a[0] + rng.uniform(-.4, .4), a[1] + rng.uniform(-.3, .4), -0.45)], 0.018, rng.choice(["rust", "wood", "rag_b"]), 6)
    return b


@piece
def chain():
    b = B()
    for i in range(24):
        b.torus((0, -i * 0.085, 0), 0.045, 0.011, "rust" if i % 3 else "iron", (1, 0, 0) if i % 2 else (0, 0, 1), 14, 5)
    b.torus((0, -2.08, 0), 0.085, 0.022, "iron", (0, 0, 1), 20, 6, 0.75)
    return b


@piece
def shelf():
    b = B()
    rng = random.Random(6)
    for x in (-0.76, 0.76):
        for z in (-0.25, 0.25):
            b.box((x, 1.05, z), (0.05, 2.1, 0.05), "iron", None, 0.006)
    for y in (0.3, 0.95, 1.6, 2.08):
        b.box((0, y, 0), (1.6, 0.04, 0.56), "steel", None, 0.008)
        x = -0.6
        while x < 0.55 and y < 2.0:
            k = rng.randrange(4)
            if k == 0:
                b.box((x, y + 0.14, 0), (0.32, 0.24, 0.38), "wood", (0, rng.uniform(-10, 10), 0), 0.012)
            elif k == 1:
                for d in (-0.07, 0.07):
                    b.cyl((x + d, y + 0.02, rng.uniform(-.1, .1)), (x + d, y + 0.24, 0.0), 0.065, rng.choice(["rust", "red_paint", "blue_paint"]), 12)
            elif k == 2:
                b.torus((x, y + 0.07, 0), 0.13, 0.045, "rubber", (0, 1, 0), 24, 8)
            else:
                for d in range(3):
                    b.cyl((x - 0.14, y + 0.06 + 0.075 * d, -0.05), (x + 0.14, y + 0.06 + 0.075 * d, 0.05), 0.035, "copper", 10)
            x += 0.4
    return b


@piece
def locker():
    b = B()
    for i in range(3):
        x = (i - 1) * 0.47
        b.box((x, 1.1, 0.02), (0.46, 2.2, 0.5), "green_paint", None, 0.012)
        b.box((x, 1.12, -0.242), (0.41, 2.04, 0.022), "green_paint", None, 0.008)
        for k in range(5):
            b.box((x, 1.85 - k * 0.055, -0.257), (0.24, 0.016, 0.01), "black", None, 0.003)
            b.box((x, 0.5 - k * 0.055, -0.257), (0.24, 0.016, 0.01), "black", None, 0.003)
        b.box((x + 0.14, 1.15, -0.265), (0.03, 0.13, 0.025), "steel", None, 0.008)
        b.box((x, 1.62, -0.258), (0.16, 0.07, 0.006), "paper", None, 0.002)
    b.box((0, 2.24, 0.02), (1.46, 0.06, 0.54), "iron")
    return b


@piece
def desk():
    b = B()
    b.box((0, 0.88, 0), (1.7, 0.07, 0.85), "wood", None, 0.018)
    for x in (-0.74, 0.74):
        for z in (-0.33, 0.33):
            b.box((x, 0.43, z), (0.08, 0.86, 0.08), "wood_dk")
    b.box((0.48, 0.6, 0), (0.5, 0.48, 0.74), "wood", None, 0.015)
    for y in (0.72, 0.5):
        b.box((0.48, y, -0.38), (0.44, 0.18, 0.02), "wood_dk")
        b.sphere((0.48, y, -0.4), 0.025, "brass", 8, 6)
    b.box((-0.22, 0.922, -0.05), (0.42, 0.006, 0.54), "paper", (0, 8, 0), 0.001)
    b.box((-0.16, 0.927, -0.02), (0.36, 0.006, 0.46), "paper", (0, -6, 0), 0.001)
    for k in range(6):
        b.box((-0.16, 0.932, -0.17 + k * 0.055), (0.26 - (k % 3) * 0.05, 0.002, 0.012), "black", (0, -6, 0), 0)
    b.cyl((0.3, 0.92, 0.1), (0.3, 1.04, 0.1), 0.05, "cream_paint", 16)
    b.torus((0.355, 0.98, 0.1), 0.03, 0.009, "cream_paint", (0, 0, 1), 16, 6)
    b.cyl((-0.65, 0.91, 0.25), (-0.65, 0.95, 0.25), 0.1, "brass", 20)
    b.tube(spline([(-0.65, 0.95, 0.25), (-0.66, 1.3, 0.25), (-0.5, 1.38, 0.12)], 6), 0.016, "brass", 8)
    b.lathe((-0.5, 1.38, 0.12), (0.5, -0.8, -0.4), [(0, 0.04), (0.14, 0.11)], "green_paint", 20, False)
    b.sphere((-0.45, 1.3, 0.08), 0.035, "amber_glow", 10, 8)
    return b


@piece
def bench():
    b = B()
    for i in range(3):
        b.box((0, 0.46, -0.15 + i * 0.15), (1.6, 0.05, 0.13), "wood", None, 0.012)
    for x in (-0.65, 0.65):
        for z in (-0.16, 0.16):
            b.cyl((x, 0, z * 1.15), (x, 0.44, z), 0.03, "iron", 8)
        b.box((x, 0.2, 0), (0.04, 0.04, 0.34), "iron")
    return b


@piece
def workbench():
    b = B()
    b.box((0, 0.9, 0), (1.9, 0.1, 0.8), "wood", None, 0.02)
    for x in (-0.85, 0.85):
        for z in (-0.3, 0.3):
            b.box((x, 0.43, z), (0.09, 0.86, 0.09), "iron")
    b.box((0, 0.3, 0.05), (1.75, 0.04, 0.6), "steel")
    b.box((0, 1.55, 0.37), (1.9, 1.0, 0.05), "wood_dk")
    rng = random.Random(9)
    for i in range(8):
        x = -0.75 + i * 0.21
        h = rng.uniform(0.2, 0.42)
        b.cyl((x, 1.85 - h, 0.32), (x, 1.85, 0.32), 0.016, "steel", 8)
        if i % 3 == 0:
            b.torus((x, 1.87 - h, 0.32), 0.04, 0.014, "steel", (0, 0, 1), 16, 6, 0.75)
        elif i % 3 == 1:
            b.box((x, 1.86 - h, 0.32), (0.12, 0.06, 0.05), "iron")
        else:
            b.cyl((x, 1.85 - h * 0.45, 0.32), (x, 1.85, 0.32), 0.034, "red_paint", 10)
    b.box((-0.65, 1.02, -0.1), (0.2, 0.14, 0.26), "blue_paint", None, 0.03)
    b.cyl((-0.65, 1.06, -0.3), (-0.65, 1.06, -0.1), 0.02, "steel", 8)
    for i in range(5):
        b.torus((rng.uniform(-.2, .7), 0.962, rng.uniform(-.25, .2)), rng.uniform(.03, .06), 0.012, "brass", (0, 1, 0), 16, 6)
    b.box((0.6, 1.05, 0.15), (0.38, 0.2, 0.22), "red_paint", None, 0.03)
    return b


@piece
def console():
    b = B()
    b.box((0, 0.48, 0.05), (1.3, 0.96, 0.6), "green_paint", None, 0.04)
    b.box((0, 1.08, -0.04), (1.36, 0.1, 0.66), "steel", (-22, 0, 0), 0.025)
    b.box((0, 1.4, 0.2), (1.3, 0.55, 0.22), "green_paint", None, 0.03)
    for i in range(4):
        x = -0.45 + i * 0.3
        b.cyl((x, 1.44, 0.09), (x, 1.44, 0.06), 0.09, "brass", 24)
        b.cyl((x, 1.44, 0.065), (x, 1.44, 0.052), 0.072, "paper", 20, bevel=False)
        b.box((x + 0.02, 1.46, 0.048), (0.007, 0.075, 0.003), "black", (0, 0, -35 + i * 27), 0)
        b.sphere((x, 1.61, 0.08), 0.022, ["green_glow", "amber_glow", "amber_glow", "red_glow"][i], 8, 6)
    for i in range(6):
        x = -0.48 + i * 0.19
        b.tube([(x, 1.09, -0.08), (x, 1.25, -0.16 - (i % 2) * 0.03)], 0.016, "steel", 8)
        b.sphere((x, 1.26, -0.165 - (i % 2) * 0.03), 0.033, "red_paint" if i % 3 == 0 else "black", 12, 8)
    for i in range(7):
        b.box((-0.4 + i * 0.13, 0.55 - 0.0, -0.262), (0.07, 0.42, 0.012), "black", None, 0.003)
    b.bolts((0, 0.5, -0.255), (0, 0, -1), 0.55, 4, 0.02)
    return b


@piece
def cabinet():
    b = B()
    b.box((0, 1.0, 0.0), (0.9, 2.0, 0.42), "cream_paint", None, 0.025)
    for x in (-0.22, 0.22):
        b.box((x, 1.02, -0.22), (0.41, 1.88, 0.018), "cream_paint", None, 0.006)
        b.box((x * 0.3, 1.1, -0.245), (0.03, 0.16, 0.03), "steel")
    for i in range(3):
        b.sphere((-0.3 + i * 0.1, 1.78, -0.235), 0.022, ["green_glow", "amber_glow", "red_glow"][i], 8, 6)
    b.box((0.22, 1.7, -0.235), (0.24, 0.16, 0.008), "black")
    for k in range(7):
        b.box((0.0, 0.5 - k * 0.04, -0.234), (0.6, 0.012, 0.006), "black", None, 0.002)
    b.cyl((0.25, 2.0, 0), (0.25, 4.4, 0), 0.04, "iron", 10, bevel=False)
    b.cyl((-0.2, 2.0, 0), (-0.2, 4.4, 0), 0.025, "iron", 8, bevel=False)
    return b


@piece
def ladder():
    b = B()
    for x in (-0.3, 0.3):
        b.cyl((x, 0, -0.14), (x, 4.4, -0.14), 0.035, "rust", 12, bevel=False)
        for y in (0.5, 2.0, 3.5):
            b.box((x, y, -0.07), (0.04, 0.06, 0.14), "iron")
    for i in range(13):
        b.cyl((-0.3, 0.3 + i * 0.3, -0.14), (0.3, 0.3 + i * 0.3, -0.14), 0.022, "steel", 8, bevel=False)
    return b


@piece
def hatch_ring():
    b = B()
    b.torus((0, 0.02, 0), 0.88, 0.075, "iron", (0, 1, 0), 48, 10)
    b.bolts((0, 0.075, 0), (0, 1, 0), 0.9, 16, 0.032, "rust")
    b.cyl((0, -0.02, 0), (0, 0.012, 0), 0.84, "black", 40, bevel=False)
    return b


@piece
def hatch_lid():
    b = B()
    b.cyl((0, -0.03, 0), (0, 0.06, 0), 0.8, "rust", 48)
    b.torus((0, 0.065, 0), 0.62, 0.025, "iron", (0, 1, 0), 48, 8)
    for a in range(0, 180, 30):
        b.box((0, 0.07, 0), (1.18, 0.018, 0.04), "iron", (0, a, 0), 0.006)
    b.bolts((0, 0.06, 0), (0, 1, 0), 0.71, 12, 0.03)
    return b


@piece
def tank():
    b = B()
    b.lathe((0, 0.35, 0), (0, 1, 0), [(0, 0.3), (0.12, 0.68), (0.25, 0.75), (2.6, 0.75), (2.75, 0.66), (2.92, 0.3)], "rust", 36)
    for y in (0.8, 1.75, 2.7):
        b.torus((0, y, 0), 0.755, 0.028, "iron", (0, 1, 0), 48, 8)
        b.bolts((0, y, -0.78), (0, 0, -1), 0.0, 1, 0.025)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b.cyl((math.cos(a) * 0.62, 0, math.sin(a) * 0.62), (math.cos(a) * 0.55, 0.6, math.sin(a) * 0.55), 0.07, "iron", 10)
    b.cyl((0, 3.25, 0), (0, 4.4, 0), 0.14, "iron", 16, bevel=False)
    flange(b, (0, 3.5, 0), (0, 1, 0), 0.14)
    b.cyl((0, 1.1, -0.72), (0, 1.1, -0.86), 0.16, "brass", 24)
    b.cyl((0, 1.1, -0.855), (0, 1.1, -0.87), 0.12, "teal_glow", 24, bevel=False)
    return b


@piece
def fan():
    b = B()
    b.torus((0, 0, -0.06), 0.62, 0.075, "iron", (0, 0, 1), 40, 10)
    b.cyl((0, 0, -0.01), (0, 0, 0.0), 0.62, "black", 40, bevel=False)
    b.bolts((0, 0, -0.14), (0, 0, -1), 0.64, 8, 0.03, "rust")
    for r in (0.2, 0.38, 0.54):
        b.torus((0, 0, -0.15), r, 0.01, "rust", (0, 0, 1), 40, 5)
    for a in (0, 90):
        b.box((0, 0, -0.155), (1.2, 0.022, 0.012), "rust", (0, 0, a + 45), 0.003)
    return b


@piece
def blades():
    b = B()
    b.cyl((0, 0, 0.02), (0, 0, -0.05), 0.1, "rust", 16)
    for k in range(5):
        a = math.tau * k / 5
        c, s = math.cos(a), math.sin(a)
        grid = [[(c * r - s * w * (0.3 + r), s * r + c * w * (0.3 + r), w * 0.12) for w in (-0.13, 0.0, 0.13)] for r in (0.08, 0.3, 0.53)]
        b.sheet(grid, "iron", 0.014)
    return b


@piece
def niche():
    """A barred drainage opening with darkness behind it."""
    b = B()
    n = 14
    for k in range(n):
        a = math.pi * (k + 0.5) / n
        x, y = -math.cos(a) * 0.66, 1.15 + math.sin(a) * 0.66
        b.box((x, y, -0.07), (0.15, 0.2, 0.14), "stone", (0, 0, math.degrees(a) - 90), 0.02)
    for s in (-1, 1):
        for i in range(5):
            b.box((0.66 * s, 0.11 + i * 0.22, -0.07), (0.2, 0.205, 0.14), "stone", None, 0.022)
    b.box((0, 0.04, -0.09), (1.54, 0.1, 0.2), "stone", None, 0.025)
    b.box((0, 0.8, -0.004), (1.14, 1.45, 0.008), "black", None, 0)
    b.cyl((0, 1.45, -0.0), (0, 1.45, -0.008), 0.58, "black", 32, bevel=False)
    for i in range(-3, 4):
        x = i * 0.16
        b.cyl((x, 0.08, -0.06), (x, 1.15 + math.sqrt(max(0, 0.36 - x * x)), -0.06), 0.018, "rust", 8, bevel=False)
    b.cyl((-0.58, 0.75, -0.06), (0.58, 0.75, -0.06), 0.022, "rust", 8)
    return b


@piece
def deposit():
    """Mineral drips hanging from a ceiling joint."""
    b = B()
    rng = random.Random(12)
    for i in range(16):
        x, z = rng.uniform(-0.55, 0.55), rng.uniform(-0.14, 0.14)
        L = rng.random() ** 2 * 0.55 + 0.05
        b.lathe((x, 0.02, z), (0, -1, 0), [(0, rng.uniform(.035, .075)), (L * 0.4, 0.024), (L, 0.003)], "concrete", 8)
    return b


@piece
def roots():
    b = B()
    rng = random.Random(14)
    for i in range(11):
        x = rng.uniform(-0.5, 0.5)
        L = rng.uniform(0.5, 1.7)
        b.tube(spline([(x, 0, -0.03), (x + rng.uniform(-.2, .2), -L * 0.4, -0.07), (x + rng.uniform(-.3, .3), -L * 0.75, -0.05), (x + rng.uniform(-.3, .3), -L, -0.1)], 7), [0.022, 0.012, 0.007, 0.002], "wood_dk", 6)
    return b


@piece
def hose_reel():
    b = B()
    b.box((0, 1.2, -0.03), (0.75, 0.75, 0.06), "red_paint")
    for r in (0.27, 0.22, 0.17):
        b.torus((0, 1.2, -0.12), r, 0.028, "blue_paint", (0, 0, 1), 36, 8)
    b.cyl((0, 1.2, -0.06), (0, 1.2, -0.19), 0.09, "red_paint", 20)
    b.torus((0, 1.2, -0.19), 0.3, 0.016, "iron", (0, 0, 1), 36, 6)
    b.tube(spline([(0.27, 1.2, -0.12), (0.3, 0.7, -0.15), (0.18, 0.5, -0.14)], 6), 0.028, "blue_paint", 8)
    b.cyl((0.18, 0.5, -0.14), (0.1, 0.35, -0.14), 0.035, "brass", 10)
    return b


@piece
def station():
    b = B()
    b.box((0, 1.15, -0.1), (0.95, 1.25, 0.2), "green_paint", None, 0.035)
    b.box((0, 1.15, -0.212), (0.82, 1.1, 0.02), "green_paint", None, 0.008)
    b.box((0, 1.42, -0.228), (0.34, 0.1, 0.012), "green_glow", None, 0.003)
    b.box((0, 1.42, -0.229), (0.1, 0.34, 0.012), "green_glow", None, 0.003)
    b.box((0, 0.82, -0.25), (0.6, 0.04, 0.12), "steel")
    b.torus((-0.15, 0.9, -0.25), 0.05, 0.025, "steel", (0, 1, 0), 20, 8)
    b.cyl((0.16, 0.84, -0.25), (0.16, 0.99, -0.25), 0.045, "brass", 14)
    b.cyl((0.3, 1.78, -0.1), (0.3, 1.95, -0.1), 0.015, "iron", 8)
    b.sphere((0.3, 1.98, -0.1), 0.05, "green_glow", 10, 8)
    return b


@piece
def phone():
    b = B()
    b.box((0, 1.3, -0.08), (0.36, 0.52, 0.16), "black", None, 0.04)
    b.cyl((0, 1.24, -0.16), (0, 1.24, -0.185), 0.09, "brass", 28)
    for i in range(10):
        a = math.tau * i / 12 + 0.6
        b.cyl((math.cos(a) * 0.062, 1.24 + math.sin(a) * 0.062, -0.185), (math.cos(a) * 0.062, 1.24 + math.sin(a) * 0.062, -0.19), 0.014, "black", 8)
    b.tube(spline([(-0.16, 1.52, -0.2), (-0.08, 1.6, -0.21), (0.08, 1.6, -0.21), (0.16, 1.52, -0.2)], 8), 0.035, "black", 10)
    for s in (-1, 1):
        b.sphere((0.17 * s, 1.51, -0.2), (0.055, 0.04, 0.055), "black", 12, 8)
    b.tube(spline([(0.17, 1.48, -0.2), (0.25, 1.15, -0.15), (0.12, 0.95, -0.14), (0.05, 1.04, -0.1)], 8), 0.01, "black", 6)
    return b


@piece
def tram():
    b = B()
    b.box((0, 1.55, 0), (6.4, 2.0, 1.9), "green_paint", None, 0.28, 4)
    b.box((0, 0.85, 0), (6.5, 0.5, 1.98), "cream_paint", None, 0.08)
    b.box((0, 2.68, 0), (5.8, 0.3, 1.7), "iron", None, 0.13)
    for s in (-1, 1):
        for i in range(7):
            x = -2.55 + i * 0.85
            lit = "amber_glow" if (i * 3 + s) % 5 == 0 else "black"
            b.box((x, 1.9, 0.955 * s), (0.62, 0.78, 0.03), lit, None, 0.012)
            b.box((x, 1.9, 0.975 * s), (0.02, 0.78, 0.02), "brass")
            b.box((x, 1.48, 0.975 * s), (0.7, 0.05, 0.06), "brass")
        b.box((0, 1.12, 0.985 * s), (6.2, 0.05, 0.02), "brass")
    for x in (-2.2, 2.2):
        for z in (-0.75, 0.75):
            b.cyl((x, 0.36, z - 0.09), (x, 0.36, z + 0.09), 0.36, "iron", 28)
            b.cyl((x, 0.36, z - 0.11), (x, 0.36, z + 0.11), 0.09, "rust", 14)
        b.box((x, 0.55, 0), (1.1, 0.16, 1.4), "iron")
    b.sphere((-3.2, 1.15, -0.55), (0.06, 0.13, 0.13), "amber_glow", 12, 10)
    b.tube([(-0.5, 2.8, 0), (0.6, 3.6, 0), (1.4, 4.1, 0)], 0.025, "iron", 8)
    return b


@piece
def lantern_post():
    b = B()
    b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.16), (0.1, 0.12), (0.2, 0.06), (2.5, 0.04), (2.55, 0.08), (2.6, 0.05)], "iron", 14)
    b.lathe((0, 2.6, 0), (0, 1, 0), [(0, 0.09), (0.35, 0.17)], "amber_glow", 4)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b.tube([(math.cos(a) * 0.1, 2.6, math.sin(a) * 0.1), (math.cos(a) * 0.185, 2.96, math.sin(a) * 0.185)], 0.012, "iron", 5)
    b.lathe((0, 2.95, 0), (0, 1, 0), [(0, 0.23), (0.14, 0.05), (0.2, 0.03)], "iron", 4)
    return b


@piece
def jar():
    b = B()
    b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.11), (0.04, 0.14), (0.3, 0.14), (0.37, 0.09), (0.4, 0.09)], "glass", 24)
    b.cyl((0, 0.4, 0), (0, 0.45, 0), 0.1, "brass", 20)
    b.sphere((0, 0.19, -0.02), (0.06, 0.09, 0.06), "teal_glow", 12, 10)
    b.box((0, 0.13, -0.142), (0.13, 0.07, 0.006), "paper", None, 0.001)
    return b


@piece
def terminal():
    b = B()
    b.box((0, 0.5, 0.0), (0.5, 1.0, 0.36), "cream_paint", None, 0.04)
    b.box((0, 1.25, -0.04), (0.78, 0.56, 0.3), "cream_paint", (-8, 0, 0), 0.06)
    b.box((0, 1.265, -0.195), (0.62, 0.42, 0.012), "teal_glow", (-8, 0, 0), 0.004)
    for k in range(6):
        b.box((-0.05 - (k % 3) * 0.02, 1.4 - k * 0.055, -0.212 + k * 0.008), (0.45 - (k % 4) * 0.07, 0.018, 0.004), "black", (-8, 0, 0), 0)
    b.box((0, 0.93, -0.26), (0.7, 0.045, 0.24), "steel", (-12, 0, 0), 0.008)
    for r in range(3):
        for i in range(11):
            b.box((-0.28 + i * 0.056, 0.952 + r * 0.012, -0.32 + r * 0.055), (0.04, 0.022, 0.04), "black", None, 0.006)
    return b


@piece
def cot():
    b = B()
    for x in (-0.95, 0.95):
        for z in (-0.38, 0.38):
            b.cyl((x, 0, z), (x, 0.62, z), 0.028, "iron", 8)
        b.cyl((x, 0.6, -0.38), (x, 0.6, 0.38), 0.022, "iron", 8)
    for z in (-0.38, 0.38):
        b.cyl((-0.95, 0.4, z), (0.95, 0.4, z), 0.025, "iron", 8)
    b.box((0, 0.48, 0), (1.86, 0.14, 0.72), "shirt", None, 0.05)
    b.box((0.3, 0.565, 0), (1.15, 0.05, 0.76), "rag_c", None, 0.02)
    b.box((-0.68, 0.6, 0), (0.38, 0.11, 0.55), "shirt", None, 0.05)
    return b


@piece
def frame():
    b = B()
    for x in (-0.37, 0.37):
        b.box((x, 0, -0.03), (0.07, 0.96, 0.05), "brass", None, 0.012)
    for y in (-0.47, 0.47):
        b.box((0, y, -0.03), (0.81, 0.07, 0.05), "brass", None, 0.012)
    b.box((0, 0, -0.012), (0.7, 0.9, 0.012), "paper", None, 0)
    b.sphere((0, 0.08, -0.025), (0.15, 0.19, 0.035), "skin", 24, 16)
    b.sphere((0, 0.19, -0.02), (0.19, 0.15, 0.03), "hair_grey", 20, 12)
    for x in (-0.055, 0.055):
        b.torus((x, 0.09, -0.062), 0.038, 0.006, "black", (0, 0, 1), 16, 5)
    b.sphere((0, -0.27, -0.02), (0.27, 0.17, 0.028), "cardigan", 20, 12)
    b.sphere((0, 0.005, -0.06), (0.04, 0.011, 0.008), "lips", 10, 6)
    return b


@piece
def signplate():
    b = B()
    b.box((0, 0, -0.02), (1.5, 0.42, 0.035), "green_paint", None, 0.012)
    for x in (-0.76, 0.76):
        b.box((x, 0, -0.025), (0.03, 0.46, 0.045), "brass")
    for y in (-0.22, 0.22):
        b.box((0, y, -0.025), (1.54, 0.03, 0.045), "brass")
    b.bolts((0, 0, -0.045), (0, 0, -1), 0.72, 2, 0.018)
    return b


@piece
def brace():
    b = B()
    b.box((0, 0.06, 0), (0.5, 0.12, 0.5), "iron", None, 0.02)
    b.cyl((0, 0.1, 0), (0, 1.5, 0), 0.11, "red_paint", 20)
    b.cyl((0, 1.5, 0), (0, 2.45, 0), 0.075, "steel", 18)
    for i in range(14):
        b.torus((0, 1.55 + i * 0.06, 0), 0.082, 0.012, "steel", (0, 1, 0.06), 20, 5)
    b.cyl((-0.35, 1.5, 0), (0.35, 1.5, 0), 0.03, "iron", 10)
    b.box((0, 2.5, 0), (0.55, 0.1, 0.4), "iron", None, 0.02)
    return b


@piece
def beam():
    b = B()
    for y in (-0.19, 0.19):
        b.box((0, y, 0), (3.8, 0.06, 0.4), "rust", None, 0.012)
    b.box((0, 0, 0), (3.8, 0.34, 0.07), "rust", None, 0.008)
    for i in range(-6, 7):
        b.bolts((i * 0.28, 0.225, -0.13), (0, 1, 0), 0.0, 1, 0.026)
        b.bolts((i * 0.28, 0.225, 0.13), (0, 1, 0), 0.0, 1, 0.026)
    rng = random.Random(3)
    for s in (-1, 1):
        for i in range(5):
            q = B().sphere((0, 0, 0), rng.uniform(.09, .2), "concrete", 9, 7).jitter(.06, 8, i)
            b.merge(q, (s * (1.55 + rng.uniform(-.2, .3)), rng.uniform(-.2, .25), rng.uniform(-.2, .2)))
        b.tube(spline([(1.85 * s, 0.1, 0.1), (2.1 * s, 0.2, 0.15), (2.2 * s, -0.05, 0.1)], 5), 0.018, "rust", 6)
    return b


# ------------------------------------------------ doors (2 m cell, centred)
@piece
def gate_bars():
    b = B()
    for i in range(7):
        x = -0.84 + i * 0.28
        b.cyl((x, 0.06, 0), (x, 3.35, 0), 0.036, "iron", 10, bevel=False)
        b.lathe((x, 3.35, 0), (0, 1, 0), [(0, 0.05), (0.18, 0.002)], "rust", 8)
    for y in (0.3, 1.5, 2.85):
        b.box((0, y, 0), (2.0, 0.1, 0.11), "rust", None, 0.012)
        for i in range(7):
            b.bolts((-0.84 + i * 0.28, y, -0.058), (0, 0, -1), 0.0, 1, 0.022)
            b.bolts((-0.84 + i * 0.28, y, 0.058), (0, 0, 1), 0.0, 1, 0.022)
    return b


@piece
def gate_metal():
    b = B()
    b.box((0, 1.75, 0), (2.0, 3.5, 0.16), "iron", None, 0.02)
    for side in (-1, 1):
        for y in (0.12, 1.15, 2.3, 3.38):
            b.box((0, y, 0.11 * side), (1.96, 0.18, 0.07), "rust", None, 0.015)
            for i in range(9):
                b.bolts((-0.88 + i * 0.22, y, 0.145 * side), (0, 0, side), 0.0, 1, 0.026)
        for x in (-0.9, 0.9):
            b.box((x, 1.75, 0.1 * side), (0.17, 3.45, 0.06), "rust", None, 0.012)
        b.box((0, 1.72, 0.12 * side), (0.11, 2.3, 0.05), "rust", (0, 0, 36), 0.01)
        b.torus((0, 1.72, 0.19 * side), 0.25, 0.03, "brass", (0, 0, 1), 32, 8)
        for a in (0, 60, 120):
            b.box((0, 1.72, 0.19 * side), (0.48, 0.035, 0.03), "brass", (0, 0, a), 0.006)
    return b


@piece
def gate_door():
    b = B()
    b.box((0, 1.7, 0), (2.0, 3.4, 0.14), "green_paint", None, 0.02)
    for side in (-1, 1):
        for y in (0.75, 2.6):
            b.box((0, y, 0.08 * side), (1.6, 1.25, 0.03), "green_paint", None, 0.015)
        b.torus((0, 2.55, 0.105 * side), 0.27, 0.035, "brass", (0, 0, 1), 32, 8)
        b.cyl((0, 2.55, 0.05 * side), (0, 2.55, 0.098 * side), 0.25, "glass", 28, bevel=False)
        b.bolts((0, 2.55, 0.13 * side), (0, 0, side), 0.27, 8, 0.016, "brass")
        b.cyl((0.7, 1.3, 0.07 * side), (0.7, 1.3, 0.17 * side), 0.03, "brass", 10)
        b.cyl((0.7, 1.3, 0.17 * side), (0.48, 1.3, 0.17 * side), 0.025, "brass", 10)
    return b


@piece
def bridge():
    b = B()
    rng = random.Random(21)
    for x in (-0.75, 0.75):
        b.box((x, -0.2, 0), (0.14, 0.22, 2.0), "rust", None, 0.012)
    for i in range(8):
        z = -0.875 + i * 0.25
        b.box((rng.uniform(-.02, .02), -0.05, z), (1.98, 0.09, 0.23), "wood" if i % 3 else "wood_dk", (0, rng.uniform(-1.5, 1.5), 0), 0.012)
        for x in (-0.75, 0.75):
            b.bolts((x, -0.004, z), (0, 1, 0), 0.0, 1, 0.022)
    return b


# ------------------------------------------------ collectibles (centred on the origin)
def paper_sheet(b, w, h, lines=6, stamp=None):
    b.box((0, 0, 0), (w, h, 0.012), "paper", (-12, 0, 4), 0.002)
    for i in range(lines):
        b.box((-0.01 * (i % 2), h * 0.32 - i * h * 0.11, -0.009 - 0.02 * (h * 0.32 - i * h * 0.11)), (w * (0.7 - 0.1 * (i % 3)), 0.007, 0.003), "black", (-12, 0, 4), 0)
    if stamp:
        b.torus((w * 0.22, -h * 0.3, -0.008), 0.032, 0.007, stamp, (0, 0, 1), 18, 5)
    return b


@piece
def item_lunch_tin():
    b = B().box((0, 0, 0), (0.28, 0.09, 0.19), "steel", None, 0.035, 3)
    b.box((0, 0.047, 0), (0.29, 0.012, 0.2), "brass", None, 0.004)
    b.box((0, 0.058, 0), (0.16, 0.008, 0.1), "paper", None, 0.002)
    for k in range(3):
        b.tube([(-0.05 + k * 0.05, 0.068, -0.02), (-0.04 + k * 0.05, 0.068, 0.025)], 0.01, "bone", 8)
    return b


@piece
def item_crown():
    b = B().lathe((0, -0.07, 0), (0, 1, 0), [(0, 0.12), (0.09, 0.13)], "amber_glow" if False else "hat", 30, False)
    for i in range(7):
        a = math.tau * i / 7
        b.lathe((math.cos(a) * 0.125, 0.015, math.sin(a) * 0.125), (0, 1, 0), [(0, 0.035), (0.09, 0.002)], "hat", 8)
        b.sphere((math.cos(a) * 0.132, -0.025, math.sin(a) * 0.132), 0.018, "red_paint" if i % 2 else "blue_paint", 8, 6)
    return b


@piece
def item_badge():
    b = B().cyl((0, 0, 0.012), (0, 0, -0.012), 0.11, "brass", 32)
    b.torus((0, 0, -0.015), 0.092, 0.011, "brass", (0, 0, 1), 32, 8)
    b.box((0, -0.015, -0.017), (0.13, 0.032, 0.006), "iron", None, 0.002)
    for k in range(5):
        a = math.tau * k / 5 + math.pi / 2
        b.tube([(0, 0.035, -0.016), (math.cos(a) * 0.04, 0.035 + math.sin(a) * 0.04, -0.016)], [0.012, 0.002], "steel", 5)
    return b


@piece
def item_ring():
    b = B().torus((0, 0, 0), 0.095, 0.022, "brass", (0.25, 0.3, 1), 40, 12)
    b.sphere((0, 0.1, 0), 0.028, "glass", 10, 8)
    return b


@piece
def item_duck():
    b = B().sphere((0, 0, 0), (0.1, 0.085, 0.14), "hat", 28, 18)
    b.sphere((0, 0.11, -0.07), 0.07, "hat", 24, 16)
    b.sphere((0, 0.095, -0.145), (0.04, 0.016, 0.035), "vest", 12, 8)
    b.tube([(0, 0.02, 0.11), (0, 0.075, 0.165)], [0.04, 0.005], "hat", 10)
    for s in (-1, 1):
        b.sphere((0.033 * s, 0.13, -0.128), 0.01, "black", 8, 6)
        b.sphere((0.09 * s, 0.01, 0.02), (0.025, 0.05, 0.08), "hat", 12, 8)
    b.lathe((0, 0.16, -0.065), (0, 1, 0), [(0, 0.07), (0.012, 0.055), (0.05, 0.035), (0.062, 0.005)], "vest", 18)
    return b


@piece
def item_ticket():
    b = paper_sheet(B(), 0.3, 0.16, 4, "red_paint")
    b.box((-0.11, 0, -0.01), (0.008, 0.15, 0.004), "rag_b", (-12, 0, 4), 0)
    return b


@piece
def item_recipe():
    b = paper_sheet(B(), 0.26, 0.3, 7, "red_paint")
    b.sphere((0.05, -0.05, -0.012), (0.06, 0.045, 0.003), "deep_dk", 12, 8)
    return b


@piece
def item_form():
    b = paper_sheet(B(), 0.25, 0.33, 7, "blue_paint")
    b.box((0, 0.17, -0.035), (0.1, 0.035, 0.022), "steel", (-12, 0, 4), 0.006)
    return b


@piece
def item_letter():
    b = paper_sheet(B(), 0.3, 0.2, 3)
    b.tube([(-0.15, 0.1, -0.03), (0, -0.01, -0.012), (0.15, 0.1, -0.02)], 0.004, "cream_paint", 5)
    b.sphere((0, -0.01, -0.016), (0.03, 0.03, 0.008), "teal_glow", 12, 8)
    return b


@piece
def item_photo():
    b = B().box((0, 0, 0), (0.34, 0.26, 0.012), "paper", (-12, 0, 0), 0.002)
    b.box((0, 0.012, -0.008), (0.29, 0.19, 0.004), "wood_dk", (-12, 0, 0), 0)
    for i in range(4):
        x = -0.1 + i * 0.067
        h = 0.055 if i == 2 else 0.035
        b.sphere((x, h - 0.01, -0.016), (0.02, 0.023, 0.005), "bone" if i == 2 else "skin", 10, 8)
        b.sphere((x, -0.04, -0.012), (0.03, 0.045, 0.005), "shirt" if i % 2 else "vest_dk", 10, 8)
    return b


@piece
def item_whistle():
    b = B().cyl((-0.14, 0, 0), (0.08, 0, 0), 0.035, "steel", 18)
    b.cyl((0.1, -0.02, -0.035), (0.1, -0.02, 0.035), 0.065, "steel", 24)
    b.box((0.065, 0.035, 0), (0.05, 0.018, 0.045), "black", None, 0.003)
    b.torus((0.17, -0.02, 0), 0.028, 0.006, "brass", (0, 0, 1), 16, 5)
    return b


@piece
def item_glove():
    b = B().sphere((0, 0, 0), (0.085, 0.1, 0.04), "leather", 20, 14)
    for i in range(4):
        x = -0.057 + i * 0.038
        b.tube([(x, 0.06, 0), (x * 1.1, 0.15 + (0.02 if i in (1, 2) else 0), -0.01)], [0.022, 0.017], "leather", 10)
        b.sphere((x * 1.1, 0.15 + (0.02 if i in (1, 2) else 0), -0.01), 0.017, "black", 8, 6)
    b.tube([(0.07, -0.02, 0), (0.14, 0.05, -0.01)], [0.03, 0.018], "leather", 10)
    b.cyl((0, -0.16, 0), (0, -0.075, 0), 0.065, "vest_dk", 18)
    b.sphere((0.0, 0.0, -0.038), (0.045, 0.05, 0.008), "black", 12, 8)
    return b


@piece
def item_sign():
    b = B().lathe((0, -0.08, 0), (0, 1, 0), [(0, 0.15), (0.03, 0.125), (0.1, 0.085), (0.16, 0.05), (0.175, 0.01)], "brass", 32, False)
    b.torus((0, 0.115, 0), 0.028, 0.009, "brass", (0, 0, 1), 18, 6)
    b.sphere((0, -0.085, 0), 0.032, "iron", 12, 8)
    b.tube(spline([(0, 0.14, 0), (0.08, 0.17, 0), (0.17, 0.14, 0), (0.17, 0.05, 0)], 6), 0.012, "iron", 8)
    return b


@piece
def item_locket():
    b = B()
    for s in (-1, 1):
        x = 0.075 * s
        b.sphere((x, 0, 0.012), (0.075, 0.095, 0.018), "brass", 24, 14)
        b.sphere((x, 0, -0.006), (0.052, 0.07, 0.006), "paper", 20, 10)
    b.cyl((0, -0.035, 0), (0, 0.035, 0), 0.012, "brass", 8)
    for i in range(12):
        b.torus((-0.08 - 0.01 * math.sin(i), 0.1 + i * 0.012, 0), 0.01, 0.0025, "brass", (1, 0, 0) if i % 2 else (0, 0, 1), 10, 4)
    return b


@piece
def item_skate():
    b = B().box((0, 0.02, 0.01), (0.12, 0.09, 0.24), "red_paint", None, 0.04, 3)
    b.tube([(0, 0.04, 0.07), (0, 0.17, 0.085)], [0.062, 0.055], "red_paint", 14)
    b.torus((0, 0.17, 0.085), 0.052, 0.012, "shirt")
    b.box((0, -0.032, 0), (0.11, 0.018, 0.25), "iron", None, 0.004)
    for z in (-0.085, 0.085):
        for x in (-0.066, 0.066):
            if not (x > 0 and z > 0):
                b.cyl((x - 0.018, -0.07, z), (x + 0.018, -0.07, z), 0.036, "wood", 18)
        b.cyl((-0.066, -0.07, z), (0.066, -0.07, z), 0.007, "steel", 8)
    for k in range(3):
        b.tube([(-0.035, 0.068 + k * 0.022, -0.02 + k * 0.026), (0.035, 0.068 + k * 0.022, -0.02 + k * 0.026)], 0.006, "shirt", 6)
    return b


@piece
def item_mug():
    b = B().lathe((0, -0.1, 0), (0, 1, 0), [(0, 0.085), (0.015, 0.1), (0.2, 0.1)], "cream_paint", 30, False)
    b.cyl((0, -0.1, 0), (0, -0.085, 0), 0.092, "cream_paint", 30, bevel=False)
    b.torus((0, 0.1, 0), 0.096, 0.008, "cream_paint")
    b.torus((0.11, 0, 0), 0.052, 0.018, "cream_paint", (0, 0, 1), 24, 8)
    b.cyl((0, 0.06, 0), (0, 0.065, 0), 0.092, "leather", 30, bevel=False)
    b.box((0, -0.005, -0.102), (0.1, 0.06, 0.004), "blue_paint", None, 0.001)
    return b


@piece
def item_horse():
    b = B().sphere((0, 0.02, 0.02), (0.052, 0.066, 0.13), "wood", 20, 14)
    b.tube([(0, 0.04, -0.07), (0, 0.16, -0.13)], [0.045, 0.03], "wood", 12)
    b.tube([(0, 0.17, -0.11), (0, 0.13, -0.21)], [0.036, 0.022], "wood", 12)
    for s in (-1, 1):
        b.lathe((0.022 * s, 0.19, -0.115), (s * 0.3, 1, 0), [(0, 0.016), (0.05, 0.001)], "wood", 8)
        for z in (-0.06, 0.1):
            b.tube([(0.032 * s, 0.0, z), (0.038 * s, -0.11, z + (0.015 if z > 0 else -0.015))], [0.022, 0.015], "wood", 10)
        b.tube(spline([(0.038 * s, -0.135, -0.14), (0.038 * s, -0.105, 0), (0.038 * s, -0.135, 0.17)], 8), 0.012, "wood_dk", 8)
    for i in range(6):
        b.sphere((0, 0.19 - i * 0.022, -0.09 + i * 0.016), 0.018, "wood_dk", 8, 6)
    b.tube([(0, 0.05, 0.14), (0, -0.03, 0.2)], [0.022, 0.004], "wood_dk", 8)
    return b


@piece
def item_watch():
    b = B().cyl((0, 0, 0.018), (0, 0, -0.018), 0.11, "steel", 36)
    b.cyl((0, 0, -0.017), (0, 0, -0.022), 0.092, "paper", 36, bevel=False)
    b.torus((0, 0, -0.022), 0.099, 0.012, "brass", (0, 0, 1), 36, 8)
    for i in range(12):
        a = math.tau * i / 12
        b.box((math.cos(a) * 0.074, math.sin(a) * 0.074, -0.024), (0.016, 0.004, 0.002), "black", (0, 0, math.degrees(a)), 0)
    b.tube([(0, 0, -0.025), (0.012, 0.052, -0.025)], 0.0045, "black", 5)
    b.tube([(0, 0, -0.026), (-0.036, 0.06, -0.026)], 0.003, "black", 5)
    b.cyl((0, 0.11, 0), (0, 0.145, 0), 0.018, "brass", 12)
    b.torus((0, 0.17, 0), 0.027, 0.007, "brass", (0, 0, 1), 16, 6)
    return b


# ------------------------------------------------ hand tools (grip at origin, pointing -Z)
@piece
def tool_wrench():
    b = B()
    b.box((0, 0, -0.09), (0.028, 0.038, 0.32), "red_paint", None, 0.012)
    b.box((0, 0, 0.03), (0.036, 0.048, 0.1), "rubber", None, 0.015)
    b.box((0, 0.01, -0.27), (0.034, 0.09, 0.07), "steel", None, 0.012)
    b.box((0, 0.07, -0.315), (0.032, 0.035, 0.12), "steel", (8, 0, 0), 0.008)
    b.box((0, -0.005, -0.335), (0.032, 0.03, 0.08), "steel", None, 0.008)
    b.cyl((-0.022, 0.035, -0.27), (0.022, 0.035, -0.27), 0.02, "brass", 14)
    return b


@piece
def tool_hose():
    b = B()
    b.lathe((0, 0, 0.1), (0, 0, -1), [(0, 0.03), (0.1, 0.034), (0.13, 0.048), (0.3, 0.038), (0.4, 0.026), (0.42, 0.042), (0.46, 0.042)], "brass", 18)
    b.tube(spline([(0, 0, 0.1), (0, -0.06, 0.2), (0, -0.25, 0.22), (0, -0.45, 0.1)], 8), 0.03, "blue_paint", 10)
    b.torus((0, 0.052, -0.04), 0.04, 0.009, "red_paint", (1, 0, 0), 20, 6, 0.5)
    b.torus((0, 0, -0.08), 0.05, 0.008, "steel", (0, 0, 1), 20, 6)
    return b


@piece
def tool_tuner():
    b = B()
    b.box((0, 0.0, -0.07), (0.15, 0.085, 0.2), "wood", None, 0.022)
    b.box((0, 0.047, -0.05), (0.12, 0.01, 0.12), "brass", None, 0.004)
    b.box((0, 0.055, -0.045), (0.09, 0.008, 0.075), "teal_glow", None, 0.002)
    for i in range(3):
        b.cyl((-0.04 + i * 0.04, 0.045, -0.145), (-0.04 + i * 0.04, 0.072, -0.145), 0.014, "black", 10)
    b.cyl((0.055, 0.03, -0.15), (0.09, 0.24, -0.2), 0.005, "steel", 6)
    b.sphere((0.09, 0.24, -0.2), 0.012, "teal_glow", 8, 6)
    b.lathe((0, 0, -0.17), (0, 0, -1), [(0, 0.022), (0.06, 0.055)], "brass", 18, False)
    return b


@piece
def tool_sealant():
    b = B()
    b.cyl((0, 0.035, 0.04), (0, 0.035, -0.2), 0.052, "cream_paint", 20)
    for z in (0.02, -0.17):
        b.torus((0, 0.035, z), 0.054, 0.009, "iron", (0, 0, 1), 24, 6)
    b.lathe((0, 0.035, -0.2), (0, 0, -1), [(0, 0.028), (0.04, 0.018), (0.17, 0.008)], "steel", 12)
    b.box((0, -0.035, 0.0), (0.032, 0.1, 0.045), "rubber", (-14, 0, 0), 0.01)
    b.box((0, -0.02, -0.055), (0.012, 0.055, 0.015), "red_paint", (20, 0, 0), 0.003)
    b.cyl((0, 0.035, 0.04), (0, 0.035, 0.13), 0.012, "steel", 8)
    b.torus((0, 0.035, 0.14), 0.028, 0.008, "steel", (1, 0, 0), 16, 6)
    return b


@piece
def tool_can():
    b = B()
    b.cyl((0, -0.07, -0.05), (0, 0.07, -0.05), 0.048, "steel", 20)
    for y in (-0.07, -0.025, 0.025, 0.07):
        b.torus((0, y, -0.05), 0.049, 0.005, "steel", (0, 1, 0), 24, 5)
    b.cyl((0, -0.04, -0.05), (0, 0.04, -0.05), 0.05, "red_paint", 20, bevel=False)
    return b


GROUNDED = ("arch", "column", "pump", "turbine", "barrel", "crate", "bucket", "debris", "sludge", "shelf", "locker", "desk", "bench",
            "workbench", "console", "gate", "cabinet", "tank", "niche", "pipe_riser", "valve_body", "tram", "lantern_post", "cot", "brace")


def build():
    reset()
    x = 0.0
    for name, fn in PIECES.items():
        o = make_object(name, fn(), None, (x, 0, 0))
        bake_ao([o], 0.3 if name.startswith(("arch", "tram", "turbine")) else 0.16, 10, 0.66, name.startswith(GROUNDED))
        x += 12.0
    for o in bpy.data.objects:
        o.location = (0, 0, 0)
