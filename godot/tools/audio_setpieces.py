"""Sounds for the set-piece locations.  python3 tools/audio_setpieces.py  (writes only these files)."""
import os
import numpy as np
import soundfile as sf

R = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(77)


def t(d):
    return np.arange(int(d * R)) / R


def band(n, lo, hi):
    f = np.fft.rfftfreq(n, 1 / R)
    s = np.fft.rfft(rng.standard_normal(n))
    s *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(s, n)
    return x / (np.abs(x).max() + 1e-9)


def save(name, x, peak=0.8):
    x = x / (np.abs(x).max() + 1e-9) * peak
    sf.write(os.path.join(OUT, name + ".ogg"), x.astype(np.float32), R, format="OGG", subtype="VORBIS")


def bubbles(d, count, lo=300, hi=1400):
    out = np.zeros(int(d * R))
    for _ in range(count):
        x = t(rng.uniform(0.02, 0.09))
        f = rng.uniform(lo, hi)
        b = np.sin(2 * np.pi * (f * x + f * 4 * x * x)) * np.exp(-x * 40) * np.minimum(1, x / 0.003)
        i = rng.integers(0, len(out))
        idx = (np.arange(len(b)) + i) % len(out)   # wraps, so loops stay seamless
        np.add.at(out, idx, b * rng.uniform(0.2, 1.0))
    return out


# Seamless loop of falling and churning water (noise from an inverse FFT is periodic).
d = 4.0
swell = 0.8 + 0.2 * np.sin(2 * np.pi * t(d) * 0.75)
save("flood", band(int(d * R), 90, 2400) * swell + band(int(d * R), 1500, 7000) * 0.35 + bubbles(d, 260) * 0.12, 0.7)

d = 0.9
x = t(d)
save("splash", band(len(x), 500, 6500) * np.minimum(1, x / 0.01) * np.exp(-x * 7) + bubbles(d, 40, 250, 900) * np.exp(-x * 4) * 0.35, 0.75)

d = 1.3
x = t(d)
f = 140 + 90 * np.sin(x * 4.1) + 40 * np.sin(x * 17)
ph = 2 * np.pi * np.cumsum(f) / R
stick = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(18 + 30 * x) / R))
save("creak", (np.sin(ph * 3) + 0.6 * np.sin(ph * 7.3) + 0.3 * np.sin(ph * 11.9)) * stick * np.sin(np.pi * x / d) ** 0.6, 0.6)

d = 1.2
x = t(d)
ring = sum(a * np.sin(2 * np.pi * fr * x) * np.exp(-x * k) for fr, a, k in [(52, 1.0, 5), (131, 0.6, 7), (367, 0.35, 9), (811, 0.2, 14)])
save("stamp", ring + band(len(x), 40, 2500) * np.exp(-x * 22) * 1.2, 0.9)

d = 2.2
x = t(d)
save("sluice", (band(len(x), 30, 220) * 1.4 + band(len(x), 400, 3000) * 0.4) * np.sin(np.pi * x / d) ** 0.5
     + np.sin(2 * np.pi * 44 * x) * np.sin(2 * np.pi * 7 * x) * np.exp(-x * 1.2) * 0.5, 0.8)
print("done")

d = 2.4
x = t(d)
bell = sum(a * np.sin(2 * np.pi * fr * x + p) * np.exp(-x * k) for fr, a, k, p in [(740, 1.0, 2.2, 0), (1482, 0.55, 3.0, 1), (2117, 0.35, 4.0, 2), (2960, 0.2, 6.0, 3)])
strike = 0.6 + 0.4 * np.exp(-((x % 0.42) * 18))
save("bell", bell * strike, 0.7)
