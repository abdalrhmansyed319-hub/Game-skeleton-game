"""Generates the tileable surface maps in assets/textures.  python3 tools/textures.py
Surface data maps pack: R tone, G mortar mask, B per-unit random id, A roughness."""
import os
import numpy as np
from PIL import Image

N = 768
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(12)
yy, xx = np.mgrid[0:N, 0:N] / N


def noise(freq, octaves=4, persist=0.55):
    out, amp, tot = 0, 1.0, 0
    for o in range(octaves):
        f = freq * 2 ** o
        g = rng.random((f, f))
        x, y = xx * f, yy * f
        xi, yi = x.astype(int) % f, y.astype(int) % f
        xf, yf = x % 1, y % 1
        xf, yf = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
        a, b = g[yi, xi], g[yi, (xi + 1) % f]
        c, d = g[(yi + 1) % f, xi], g[(yi + 1) % f, (xi + 1) % f]
        out = out + amp * ((a + (b - a) * xf) * (1 - yf) + (c + (d - c) * xf) * yf)
        tot += amp
        amp *= persist
    return out / tot


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save_normal(name, h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_n.png"), optimize=True)


def save_data(name, tone, mortar, ident, rough):
    d = np.dstack([tone, mortar, ident, rough])
    Image.fromarray((np.clip(d, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + "_d.png"), optimize=True)


def bricks(name, cols, rows, gap, bevel, rough, gloss_var, chip, offset=0.5, bump=14.0, grain=1.0):
    warp = (noise(8, 3) - 0.5) * 0.006 * grain
    y = (yy + warp) * rows
    row = np.floor(y).astype(int) % rows
    x = (xx + warp) * cols + offset * (row % 2)
    col = np.floor(x).astype(int) % cols
    fx, fy = x % 1, y % 1
    ex = np.minimum(fx, 1 - fx) / cols
    ey = np.minimum(fy, 1 - fy) / rows
    edge = np.minimum(ex, ey) - gap + (noise(24, 3) - 0.5) * chip
    face = smooth(0, bevel, edge)
    ids = rng.random((rows, cols))[row, col]
    tint = rng.random((rows, cols))[row, col]
    fine = noise(64, 3)
    blot = noise(6, 5)
    speck = smooth(0.66, 0.8, noise(96, 2))
    tone = (0.74 + 0.26 * tint) * (0.78 + 0.44 * blot) * (0.92 + 0.16 * fine) - 0.12 * speck * grain
    mortar = 1 - smooth(0.0, 0.0025, edge)
    tone = np.where(mortar > 0.5, 0.45 + 0.3 * noise(48, 3), tone)
    r = rough + (noise(12, 4) - 0.5) * gloss_var + 0.25 * speck
    r = r * (1 - mortar) + 0.92 * mortar
    tilt = (rng.random((rows, cols))[row, col] - 0.5) * (fx - 0.5) + (rng.random((rows, cols))[row, col] - 0.5) * (fy - 0.5)
    h = face * (1.0 + 0.22 * tilt) + fine * 0.07 * grain + noise(16, 3) * 0.14 * grain + mortar * fine * 0.25
    save_data(name, tone, mortar, ids, r)
    save_normal(name, h, bump)


def flagstones(name, cells):
    wx = xx + (noise(5, 4) - 0.5) * 0.06
    wy = yy + (noise(5, 4) - 0.5) * 0.06
    px = (np.arange(cells)[None, :] + 0.5 + (rng.random((cells, cells)) - 0.5) * 0.75)
    py = (np.arange(cells)[:, None] + 0.5 + (rng.random((cells, cells)) - 0.5) * 0.75)
    ids = rng.random((cells, cells))
    x, y = wx * cells, wy * cells
    best = np.full((N, N), 9.0)
    second = np.full((N, N), 9.0)
    bid = np.zeros((N, N))
    for dj in range(-2, 3):
        for di in range(-2, 3):
            ci = np.floor(x).astype(int) + di
            cj = np.floor(y).astype(int) + dj
            sx = px[cj % cells, ci % cells] + (ci - ci % cells)
            sy = py[cj % cells, ci % cells] + (cj - cj % cells)
            d = np.hypot(x - sx, y - sy)
            closer = d < best
            second = np.where(closer, best, np.minimum(second, d))
            bid = np.where(closer, ids[cj % cells, ci % cells], bid)
            best = np.where(closer, d, best)
    edge = (second - best) / cells - 0.006 + (noise(32, 3) - 0.5) * 0.006
    face = smooth(0, 0.02, edge)
    mortar = 1 - smooth(0, 0.004, edge)
    fine = noise(48, 4)
    tone = (0.7 + 0.3 * ((bid * 7) % 1)) * (0.72 + 0.56 * noise(7, 5)) * (0.9 + 0.2 * fine)
    tone = np.where(mortar > 0.5, 0.35 + 0.3 * noise(64, 2), tone)
    r = 0.52 + (noise(9, 4) - 0.5) * 0.6
    r = r * (1 - mortar) + 0.9 * mortar
    save_data(name, tone, mortar, bid, r)
    save_normal(name, face + noise(12, 5) * 0.45 + fine * 0.08, 13.0)


bricks("tile", 6, 10, 0.0022, 0.008, 0.16, 0.22, 0.004, 0.5, 9.0, 0.6)     # glazed wainscot
bricks("brick", 8, 20, 0.004, 0.009, 0.66, 0.3, 0.012, 0.5, 12.0, 1.6)     # old brick
bricks("ceramic", 8, 8, 0.002, 0.005, 0.2, 0.2, 0.003, 0.0, 9.0, 0.4)      # plant tile
bricks("block", 3, 5, 0.003, 0.012, 0.78, 0.2, 0.012, 0.5, 14.0, 2.2)      # concrete block
bricks("plank", 1, 7, 0.0025, 0.006, 0.6, 0.3, 0.003, 0.37, 9.0, 1.2)
flagstones("flag", 5)

# Grime / puddle noise: R large blotches, G vertical streaks, B fine speckle.
big = noise(4, 6, 0.62)
streak = np.repeat((noise(64, 3)[N // 3])[None, :], N, 0) * 0.7 + noise(8, 3) * 0.3
streak = np.clip((streak - 0.5) * 2.4 + 0.5, 0, 1)
fine = noise(48, 4, 0.7)
Image.fromarray((np.dstack([big, streak, fine]) * 255).astype(np.uint8)).save(os.path.join(OUT, "grime.png"), optimize=True)

# Neutral wear map and detail normals for props and characters.
scr = noise(10, 6, 0.65)
wear = np.clip(0.82 + (scr - 0.5) * 0.7 + (noise(80, 2) - 0.5) * 0.2, 0, 1)
Image.fromarray((np.dstack([wear] * 3) * 255).astype(np.uint8)).resize((512, 512)).save(os.path.join(OUT, "wear.png"), optimize=True)
save_normal("metal", noise(24, 4) * 0.6 + noise(128, 2) * 0.12, 5.0)
weave = (np.sin(xx * np.pi * 2 * 96) * np.sin(yy * np.pi * 2 * 96)) * 0.25 + noise(10, 4) * 1.2
save_normal("cloth", weave, 3.5)
save_normal("water", noise(6, 4, 0.5), 9.0)
print("textures written")
