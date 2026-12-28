"""Generates the UI textures, icons and FontVariation resources.  python3 tools/ui_art.py  (needs numpy, pillow)"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
UI = os.path.join(ROOT, "assets", "ui")
FONTS = os.path.join(ROOT, "theme", "fonts")
os.makedirs(UI, exist_ok=True)
os.makedirs(FONTS, exist_ok=True)
rng = np.random.default_rng(7)


def noise(w, h, cell):
    small = (rng.random((h // cell + 2, w // cell + 2)) * 255).astype(np.uint8)
    return np.asarray(Image.fromarray(small).resize((w, h), Image.BICUBIC), float) / 255.0 - 0.5


# Aged ledger paper: fibre, foxing and one dried water stain.
W, H = 1024, 768
base = np.array([232, 223, 198], float)
a = base + (noise(W, H, 2) * 12 + noise(W, H, 24) * 9 + noise(W, H, 160) * 16)[..., None]
yy, xx = np.mgrid[0:H, 0:W]
for cx, cy, r, k in [(930, 690, 190, 1.0), (40, 60, 110, 0.6)]:
    d = np.hypot(xx - cx, yy - cy) + noise(W, H, 40) * 50
    a -= (np.exp(-((d - r) / 5.0) ** 2) * 24 * k + (d < r) * 7 * k)[..., None] * np.array([0.6, 0.8, 1.1])
edge = np.minimum.reduce([xx, W - 1 - xx, yy, H - 1 - yy])
a -= (np.clip(1 - edge / 60.0, 0, 1) ** 2 * 38)[..., None]
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(UI, "paper.png"))

# Painted enamel plate: nearly flat, with a little mottling and a few scratches.
W, H = 512, 512
a = np.array([20, 31, 35], float) + (noise(W, H, 3) * 6 + noise(W, H, 48) * 8)[..., None]
img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
dr = ImageDraw.Draw(img)
for _ in range(26):
    x, y = rng.integers(0, W), rng.integers(0, H)
    dr.line([x, y, x + rng.integers(-40, 40), y + rng.integers(-8, 8)], fill=(34, 49, 53))
img.save(os.path.join(UI, "enamel.png"))


def svg(name, w, h, body):
    with open(os.path.join(UI, name + ".svg"), "w") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>\n' % (w, h, w, h, body))


def knob(ring):
    ticks = "".join('<rect x="13" y="1" width="2" height="5" fill="%s" transform="rotate(%d 14 14)"/>' % (ring, i * 45) for i in range(8))
    return ticks + '<circle cx="14" cy="14" r="10" fill="#1d2b2f" stroke="%s" stroke-width="3"/><circle cx="14" cy="14" r="3" fill="%s"/>' % (ring, ring)


svg("knob", 28, 28, knob("#b39455"))
svg("knob_hi", 28, 28, knob("#f2b42c"))
for name, on in [("switch_on", True), ("switch_off", False)]:
    svg(name, 62, 28, '<rect x="1" y="1" width="60" height="26" rx="3" fill="%s" stroke="%s" stroke-width="2"/>'
        '<rect x="%d" y="4" width="28" height="20" rx="2" fill="%s"/>'
        '<path d="M%d 9v10M%d 9v10M%d 9v10" stroke="#0d1417" stroke-width="2"/>' % (
            "#5a4214" if on else "#0b1214", "#f2b42c" if on else "#55676a", 30 if on else 4,
            "#f2b42c" if on else "#7d8e8c", *( (39, 44, 49) if on else (13, 18, 23))))
svg("arrow", 16, 16, '<path d="M3 6l5 5 5-5" fill="none" stroke="#f2b42c" stroke-width="2"/>')
svg("radio_on", 20, 20, '<circle cx="10" cy="10" r="8" fill="none" stroke="#f2b42c" stroke-width="2"/><circle cx="10" cy="10" r="4" fill="#f2b42c"/>')
svg("radio_off", 20, 20, '<circle cx="10" cy="10" r="8" fill="none" stroke="#55676a" stroke-width="2"/>')

# Font roles. Every role falls back to IBM Plex Sans Arabic for Arabic glyph coverage.
WGHT, OPSZ = 2003265652, 1869640570
roles = {
    "display": ("BigShouldersStencil", {WGHT: 800, OPSZ: 72}, 2),
    "heading": ("BigShoulders", {WGHT: 750, OPSZ: 36}, 1),
    "body": ("Barlow-Regular", None, 0),
    "medium": ("Barlow-Medium", None, 0),
    "strong": ("Barlow-SemiBold", None, 0),
    "mono": ("IBMPlexMono-Regular", None, 0),
    "mono_bold": ("IBMPlexMono-SemiBold", None, 1),
    "type": ("CourierPrime-Regular", None, 0),
    "type_bold": ("CourierPrime-Bold", None, 0),
    "hand": ("Caveat", {WGHT: 600}, 0),
}
for role, (file, axes, spacing) in roles.items():
    out = '[gd_resource type="FontVariation" load_steps=3 format=3]\n\n'
    out += '[ext_resource type="FontFile" path="res://assets/fonts/%s.ttf" id="1"]\n' % file
    out += '[ext_resource type="FontFile" path="res://assets/fonts/IBMPlexSansArabic-Regular.ttf" id="2"]\n\n'
    out += '[resource]\nbase_font = ExtResource("1")\nfallbacks = Array[Font]([ExtResource("2")])\n'
    if axes:
        out += 'variation_opentype = {%s}\n' % ", ".join("%d: %d" % kv for kv in axes.items())
    if spacing:
        out += 'spacing_glyph = %d\n' % spacing
    open(os.path.join(FONTS, role + ".tres"), "w").write(out)
print("ui art written")
