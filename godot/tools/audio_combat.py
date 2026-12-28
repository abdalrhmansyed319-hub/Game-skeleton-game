"""Synthesised combat and boss sounds (not recordings).  python3 tools/audio_combat.py"""
import os
import numpy as np
import soundfile as sf

R = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(108)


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


# Wrench through air, then a ringing parry, then a boot scuff for the dodge.
x = t(0.3)
save("whoosh", band(len(x), 250, 1800) * np.sin(np.pi * x / 0.3) ** 3, 0.55)
x = t(0.8)
save("parry", sum(a * np.sin(2 * np.pi * f * x) * np.exp(-x * k) for f, a, k in [(620, 1, 7), (1710, .7, 9), (2930, .4, 13)]) + band(len(x), 900, 6000) * np.exp(-x * 45), 0.8)
x = t(0.35)
save("scuff", band(len(x), 300, 3500) * np.exp(-x * 11) * np.minimum(1, x / 0.015), 0.5)


def choir(d, f0, sweep, env, breath):
    x = t(d)
    out = np.zeros(len(x))
    for ratio in (1.0, 1.19, 1.5, 2.02, 2.38, 3.01):
        f = f0 * ratio * (1 + sweep * x / d) * (1 + 0.012 * np.sin(2 * np.pi * rng.uniform(4, 7) * x))
        ph = 2 * np.pi * np.cumsum(f) / R
        out += (np.sin(ph) + 0.4 * np.sin(ph * 2) + 0.2 * np.sin(ph * 3)) / ratio
    return out * env(x) + band(len(x), 400, 3000) * env(x) * breath


# A rising intake (2.2 s, matching the telegraph) and the shout it releases.
save("choir_inhale", choir(2.2, 90, 1.1, lambda x: (x / 2.2) ** 2 * np.minimum(1, (2.2 - x) / 0.05), 2.5), 0.75)
save("choir_shout", choir(1.4, 190, -0.45, lambda x: np.minimum(1, x / 0.02) * np.exp(-x * 2.2), 1.6), 0.95)
# The great bell landing: low inharmonic partials and a slam.
x = t(3.2)
save("bell_slam", sum(a * np.sin(2 * np.pi * f * x) * np.exp(-x * k) for f, a, k in [(65, 1, 1.0), (131, .7, 1.3), (187, .5, 1.6), (331, .35, 2.2), (557, .2, 3)]) + band(len(x), 40, 2000) * np.exp(-x * 16) * 1.5, 0.95)
