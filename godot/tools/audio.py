"""Generates every sound effect and ambience bed in assets/audio (no music).  python3 tools/audio.py"""
import os
import numpy as np
import soundfile as sf

R = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(31)


def t(d):
    return np.arange(int(d * R)) / R


def band(n, lo, hi):
    """Band-limited noise with soft edges (periodic, so loops are seamless)."""
    f = np.fft.rfftfreq(n, 1 / R)
    s = np.fft.rfft(rng.standard_normal(n))
    s *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(s, n)
    return x / (np.abs(x).max() + 1e-9)


def env(d, attack=0.002, decay=6.0):
    x = t(d)
    return np.minimum(1, x / attack) * np.exp(-x * decay)


def modes(d, freqs, amps, decays):
    """Struck object: a sum of damped inharmonic partials."""
    x = t(d)
    return sum(a * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * np.exp(-x * k) for f, a, k in zip(freqs, amps, decays))


def metal(d, base, decay, bright=1.0):
    ratios = [1, 2.76, 5.40, 8.93, 13.34]
    return modes(d, [base * r for r in ratios], [1, 0.6 * bright, 0.4 * bright, 0.25 * bright, 0.12 * bright], [decay * (1 + i * 0.5) for i in range(5)])


def add(buf, x, at):
    i = int(at * R) % len(buf)
    idx = (np.arange(len(x)) + i) % len(buf)
    np.add.at(buf, idx, x)


def drip(f=None):
    f = f or rng.uniform(600, 1500)
    x = t(0.12)
    return np.sin(2 * np.pi * (f * x + f * 4.5 * x * x)) * env(0.12, 0.001, 45)


def reverb(x, secs, wet, tail=True):
    n = int(secs * R)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / R * (6.0 / secs))
    ir = np.convolve(ir, np.ones(6) / 6, "same")
    ir /= np.sqrt((ir ** 2).sum())
    size = len(x) + (n if tail else 0)
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir[:size], size), size)
    dry = np.zeros(size)
    dry[:len(x)] = x
    return dry + y * wet


def save(name, x, peak=0.8, verb=(0.9, 0.35)):
    if verb:
        x = reverb(x, *verb)
    x = x / (np.abs(x).max() + 1e-9) * peak
    sf.write(os.path.join(OUT, name + ".ogg"), x.astype(np.float32), R, format="OGG", subtype="VORBIS")


for v in range(3):
    s = "" if v == 0 else "_%d" % v
    d = 0.22
    save("step_tile" + s, band(int(d * R), 300, 3500) * env(d, 0.001, 38) + band(int(d * R), 40, 220) * env(d, 0.002, 30) * 1.6, 0.6, (0.7, 0.3))
    save("step_metal" + s, metal(0.4, rng.uniform(190, 240), 14) * 0.5 + band(int(0.4 * R), 800, 5000) * env(0.4, 0.001, 45), 0.6, (0.9, 0.35))
    d = 0.45
    x = band(int(d * R), 500, 4500) * env(d, 0.02, 11) + band(int(d * R), 120, 700) * env(d, 0.008, 9)
    for k in range(4):
        add(x, drip() * 0.25, 0.06 + rng.uniform(0, 0.22))
    save("step_water" + s, x, 0.65, (0.7, 0.25))
    x = np.zeros(int(0.2 * R))
    for k in range(3):
        add(x, modes(0.07, [rng.uniform(900, 1600), rng.uniform(2100, 3000)], [1, 0.5], [70, 110]), k * rng.uniform(0.02, 0.055))
    save("bones" + s, x, 0.5, (0.5, 0.2))

save("clank", metal(1.0, 330, 6) + band(R, 1000, 6000) * env(1.0, 0.001, 60), 0.8, (1.4, 0.4))
x = np.zeros(int(1.0 * R))
for i in range(11):
    add(x, metal(0.15, 420 + i * 9, 45, 0.6) * rng.uniform(0.4, 1), i * 0.07)
x += band(len(x), 200, 900) * (0.25 + 0.2 * np.sin(2 * np.pi * 7 * t(1.0))) * np.sin(np.pi * t(1.0))
save("valve", x, 0.7)
x = band(int(1.6 * R), 40, 400) * np.sin(np.pi * t(1.6) / 1.6) ** 0.5 + band(int(1.6 * R), 600, 2500) * 0.25 * np.clip(np.sin(2 * np.pi * 9 * t(1.6)), 0, 1)
add(x, metal(0.6, 120, 9) * 1.5, 1.25)
save("gate", x, 0.85, (1.8, 0.5))
save("steam", band(R, 1800, 11000) * np.minimum(1, t(1.0) / 0.05) * np.exp(-t(1.0) * 2.2) + band(R, 300, 1200) * env(1.0, 0.01, 6) * 0.4, 0.7, (1.0, 0.3))
save("spray", band(int(0.35 * R), 1200, 9000) * np.sin(np.pi * t(0.35) / 0.35) ** 0.3, 0.55, None)
x = np.zeros(int(0.5 * R))
add(x, metal(0.3, 1150, 18, 0.7), 0.0)
add(x, metal(0.35, 1530, 16, 0.7) * 0.7, 0.09)
save("pickup", x, 0.55, (0.8, 0.3))
save("ui", metal(0.12, 700, 50, 0.4) + band(int(0.12 * R), 2000, 6000) * env(0.12, 0.001, 90), 0.35, None)
x = np.zeros(int(1.4 * R))
add(x, metal(0.3, 160, 16) + band(int(0.3 * R), 200, 2500) * env(0.3, 0.001, 30), 0.0)
add(x, metal(1.2, 880, 3.5, 0.5) * 0.7, 0.18)
save("solve", x, 0.65, (1.6, 0.45))
x = np.zeros(int(0.5 * R))
for at in (0.0, 0.16):
    add(x, metal(0.14, 95, 24) + band(int(0.14 * R), 80, 700) * env(0.14, 0.002, 30), at)
save("wrong", x, 0.75, (0.9, 0.3))
x = band(int(0.6 * R), 50, 300) * env(0.6, 0.002, 9) * 2 + band(int(0.6 * R), 600, 3000) * env(0.6, 0.001, 22)
for k in range(7):
    add(x, modes(0.09, [rng.uniform(800, 2400)], [0.6], [55]), 0.04 + k * 0.035)
save("hit", x, 0.9)
x = t(0.14)
s1 = np.sin(2 * np.pi * (2100 * x + 4200 * x * x)) * np.sin(np.pi * x / 0.14)
buf = np.zeros(int(0.4 * R))
add(buf, s1, 0.0)
add(buf, s1[::-1] * 0.8, 0.19)
save("squeak", buf, 0.45, (0.6, 0.2))
x = np.zeros(int(0.7 * R))
for k in range(12):
    add(x, modes(0.04, [rng.uniform(1700, 3600), rng.uniform(4000, 6500)], [1, 0.4], [150, 200]), k * 0.05 + rng.uniform(0, 0.02))
save("clicks", x, 0.55, (0.9, 0.35))
d = 1.8
x = band(int(d * R), 120, 1100) * (np.clip(np.sin(2 * np.pi * 0.9 * t(d)), 0, 1) ** 1.5)
for k in range(9):
    add(x, drip(rng.uniform(200, 500)) * 0.5, rng.uniform(0, 1.6))
save("drag", x, 0.65)
x = np.zeros(int(2.4 * R))
for burst in (0.0, 0.55):
    for k in range(9):
        add(x, metal(0.12, 1260, 30, 0.8), burst + k * 0.045)
save("phone", x, 0.7, (1.5, 0.4))


def murmur(d, voices):
    """Breathy wordless voices: formant-filtered noise with syllable-rate swells."""
    n = int(d * R)
    out = np.zeros(n)
    x = np.arange(n) / R
    for v in range(voices):
        f1 = rng.uniform(350, 800)
        src = band(n, f1 * 0.85, f1 * 1.18) + 0.5 * band(n, f1 * 2.3, f1 * 2.7)
        rate = rng.integers(2, 7) / d * 3
        gate = np.clip(np.sin(2 * np.pi * rate * x + rng.uniform(0, 6)) + 0.3 * np.sin(2 * np.pi * rate * 2.0 * x), 0, None)
        out += src * gate * (0.5 + 0.5 * np.sin(2 * np.pi * rng.integers(1, 3) / d * x + v))
    return out


save("whisper", murmur(3.0, 5) * np.sin(np.pi * t(3.0) / 3.0), 0.6, (1.8, 0.7))
x = t(2.4)
save("surge", (band(len(x), 25, 140) * 1.5 + murmur(2.4, 6) * 0.8) * np.sin(np.pi * x / 2.4) ** 0.7, 0.85, (2.0, 0.6))
x = band(int(0.8 * R), 700, 2600) * 0.3
for k in range(7):
    add(x, band(int(0.07 * R), 400, 2200) * np.sin(np.pi * t(0.07) / 0.07), 0.05 + k * 0.095)
save("radio", np.tanh(x * 3), 0.4, None)
for i in range(3):
    save("drip_%d" % i, drip(700 + i * 300), 0.5, (1.8, 0.8))
save("knock", metal(0.8, 140, 7, 0.5), 0.6, (2.2, 0.8))
x = t(2.5)
save("groan", (np.sin(2 * np.pi * (62 * x + 5 * x * x)) + 0.5 * np.sin(2 * np.pi * (171 * x - 8 * x * x))) * band(len(x), 1, 14) * np.sin(np.pi * x / 2.5), 0.55, (2.5, 0.8))

# ---------------------------------------------------------------- ambience beds (seamless loops)
L = 24.0
N = int(L * R)
x = np.arange(N) / R


def swell(cycles, phase=0.0):
    return 0.65 + 0.35 * np.sin(2 * np.pi * cycles / L * x + phase)


def bed(name, rumble=0.0, water=0.0, air=0.0, hum=0.0, drips=0, knocks=0, voices=0.0, ticks=0, wind=0.0):
    b = band(N, 20, 110) * rumble * swell(2)
    b += (band(N, 300, 2200) * swell(5, 1) + 0.6 * band(N, 1500, 5000) * swell(7)) * water * 0.22
    b += band(N, 150, 700) * air * 0.2 * swell(3, 2)
    b += band(N, 250, 520) * wind * 0.5 * swell(1) * swell(4, 3)
    b += (np.sin(2 * np.pi * 100 * x) + 0.4 * np.sin(2 * np.pi * 200 * x) + 0.2 * np.sin(2 * np.pi * 300 * x)) * hum * 0.08 * swell(9)
    for _ in range(drips):
        add(b, drip() * rng.uniform(0.05, 0.28), rng.uniform(0, L))
    for _ in range(knocks):
        add(b, metal(0.6, rng.uniform(90, 200), 9, 0.4) * rng.uniform(0.05, 0.18), rng.uniform(0, L))
    for i in range(ticks):
        add(b, modes(0.04, [2300, 3700], [0.08, 0.04], [130, 180]), i * L / ticks)
    if voices:
        b += murmur(L, 5) * voices * 0.12
    # Circular convolution keeps the loop point inaudible.
    n = int(2.2 * R)
    ir = np.zeros(N)
    ir[:n] = rng.standard_normal(n) * np.exp(-np.arange(n) / R * 3.0)
    ir /= np.sqrt((ir ** 2).sum())
    b = b + 0.45 * np.fft.irfft(np.fft.rfft(b) * np.fft.rfft(ir), N)
    save(name, b, 0.6, None)


bed("amb_prologue", rumble=0.25, air=0.5, hum=0.8, drips=5, ticks=24)
bed("amb_ch1", rumble=0.4, water=0.7, air=0.4, drips=46, knocks=7)
bed("amb_ch2", rumble=0.9, water=1.6, air=0.3, hum=0.5, drips=30, knocks=10)
bed("amb_ch3", rumble=0.3, water=0.25, wind=0.8, drips=30, knocks=4, voices=0.35)
bed("amb_ch4", rumble=0.3, air=0.8, hum=1.3, drips=8, knocks=3, ticks=12)
bed("amb_ch5", rumble=0.8, water=0.6, wind=0.5, drips=55, knocks=5, voices=0.7)
bed("amb_ch6", rumble=1.2, water=1.1, drips=40, knocks=14, voices=1.0)
b = np.zeros(N)
beat = band(int(0.16 * R), 30, 90) * env(0.16, 0.004, 24)
for i in range(int(L / 0.75)):
    add(b, beat, i * 0.75)
    add(b, beat * 0.6, i * 0.75 + 0.2)
b += band(N, 60, 240) * 0.18 * swell(8) + band(N, 2500, 6000) * 0.02 * swell(12)
save("mood_threat", b, 0.75, None)
b = band(N, 2500, 7000) * 0.015 * swell(4) + band(N, 90, 260) * 0.03
for i in range(24):
    add(b, modes(0.05, [1900, 3100], [0.12, 0.06], [110, 160]) * (1 if i % 2 else 0.7), i * L / 24)
save("mood_safe", b, 0.35, None)
print("audio written")
