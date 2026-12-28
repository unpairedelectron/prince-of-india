"""The creak of a fort gate's hinge (assets/audio/sfx/creak_1..3.wav -> ogg).

Made, not recorded: a hinge pin under two tonnes sticks and slips. Each slip is a
short knock that sets the timber ringing; the slips come quicker as the leaf gets
going, and slower as it comes to rest."""
import sys, wave
import numpy as np

SR = 32000


def creak(seed, secs):
    r = np.random.default_rng(seed)
    n = int(SR * secs)
    x = np.zeros(n)
    t = 0.05
    while t < secs - 0.25:
        u = t / secs
        rate = 26 + 62 * np.sin(np.pi * u) ** 1.3 * r.uniform(0.8, 1.2)
        i = int(t * SR)
        x[i] += r.uniform(0.5, 1.0) * (0.35 + 0.65 * np.sin(np.pi * u))
        t += 1.0 / rate * r.uniform(0.82, 1.18)
    out = np.zeros(n)
    k = np.arange(int(SR * 0.12)) / SR
    for f, q, g in [(118, 9, .9), (231, 11, .8), (412, 14, .75), (655, 18, .55), (1040, 24, .34), (1730, 30, .16), (2600, 34, .07)]:
        f *= r.uniform(0.95, 1.05)
        ring = np.exp(-k * np.pi * f / q) * np.sin(2 * np.pi * f * k)
        out += g * np.convolve(x, ring)[:n]
    low = r.normal(size=n)                      # the leaf's foot dragging on grit
    low = np.convolve(low, np.ones(24) / 24, 'same') * np.sin(np.pi * np.arange(n) / n) ** 1.5
    out = out / np.abs(out).max() + 0.35 * low
    out *= np.minimum(1, np.arange(n) / (SR * .04)) * np.minimum(1, (n - np.arange(n)) / (SR * .2))
    return out / np.abs(out).max() * 0.7


for i, (s, d) in enumerate([(3, 1.7), (8, 1.5), (21, 1.9)], 1):
    a = (creak(s, d) * 32767).astype('<i2')
    with wave.open(f"{sys.argv[1]}/creak_{i}.wav", 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.tobytes())
