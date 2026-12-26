#!/usr/bin/env python3
"""Surfaces of the men and of what flies about them. Computed, original.
  men.png   512 px, repeats: R creased cotton, G worn steel, B hide, A skin
  puff.png  2 x 2 clouds of dust, drop.png 2 x 2 specks thrown by a cut
"""
import os
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/3d/surface/")
rng = np.random.default_rng(1576)
N = 512


def noise(n, lo, hi, beta=1.0, ax=1.0, ay=1.0):
    """Repeating noise with waves of lo..hi to the tile; ax, ay stretch it."""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    k = np.hypot(np.fft.fftfreq(n)[None] * n * ax, np.fft.fftfreq(n)[:, None] * n * ay)
    a = np.where((k >= lo) & (k <= hi), np.maximum(k, 1e-6) ** -beta, 0)
    r = np.fft.ifft2(f * a).real
    return r / r.std()


def bend(a, dx, dy):
    n = len(a)
    y, x = np.mgrid[:n, :n]
    return a[(y + dy).astype(int) % n, (x + dx).astype(int) % n]


def lines(n, count, long, depth):
    """Scratches, wrapped round the edges."""
    a = np.zeros((n, n))
    for _ in range(count):
        x, y, t, L = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(0, np.pi), rng.exponential(long)
        s = np.arange(0, L, 0.5)
        c = rng.uniform(-0.004, 0.004)
        px, py = x + np.cos(t + c * s) * s, y + np.sin(t + c * s) * s
        a[py.astype(int) % n, px.astype(int) % n] = np.maximum(a[py.astype(int) % n, px.astype(int) % n], rng.uniform(0.3, 1) * depth)
    return a


def fit(a, lo=1.0, hi=99.0):
    p, q = np.percentile(a, [lo, hi])
    return np.clip((a - p) / (q - p), 0, 1)


# creased cotton: soft hollows, sharp creases mostly down the cloth, slubs in the thread
warp = noise(N, 1, 6, 1.6) * 14, noise(N, 1, 6, 1.6) * 14
crease = 1 - np.abs(bend(noise(N, 2, 9, 1.0, 1.0, 2.4), *warp)) ** 0.6
crease2 = 1 - np.abs(bend(noise(N, 5, 20, 1.0, 1.0, 1.7), *warp)) ** 0.6
thread = noise(N, 60, 180, 0.0, 1.0, 9.0) + noise(N, 60, 180, 0.0, 9.0, 1.0)
cotton = fit(noise(N, 1, 7, 1.7) * 0.8 + crease * 0.8 + crease2 * 0.4 + thread * 0.10)

# steel: hammered low, stained in clouds, scratched, pitted
hammer = noise(N, 14, 26, 0.0) * 0.30
stain = noise(N, 2, 40, 1.5) * 0.8
pits = np.clip(noise(N, 40, 160, 0.4) - 2.0, 0, 2) * 1.2
steel = fit(hammer + stain - pits + lines(N, 420, 60, 1.6) - lines(N, 260, 40, 1.3), 0.5, 99.5)

# hide: grain cells, long cracks, rubbed patches
cells = np.abs(noise(N, 28, 60, 0.3))
crack = np.clip(0.10 - np.abs(bend(noise(N, 5, 26, 0.9), *warp)), 0, 0.1) * 12
hide = fit(np.minimum(cells, 1.0) * 0.8 + noise(N, 1, 10, 1.4) * 0.6 - crack + lines(N, 90, 50, 0.8))

# skin: pores and fine lines over uneven colour
skin = fit(noise(N, 3, 40, 1.0) * 0.35 - np.clip(noise(N, 50, 120, 0.0) - 0.7, 0, 3) * 0.8 - np.clip(0.12 - np.abs(noise(N, 18, 50, 0.4)), 0, 1) * 4)

Image.fromarray((np.dstack([cotton, steel, hide, skin]) * 255).astype(np.uint8), "RGBA").save(OUT + "men.png")

# ---- dust: billows lit from above, ragged at the edge
P = 128
y, x = np.mgrid[:P, :P] / (P / 2) - 1 + 1 / P
sheet = np.zeros((2 * P, 2 * P, 4))
for k in range(4):
    a, b = noise(P, 1, 30, 2.0), noise(P, 2, 30, 1.7)
    r = np.hypot(x * rng.uniform(1.0, 1.15), y * rng.uniform(1.0, 1.25)) + a * 0.13
    al = np.clip((0.86 - r) / 0.62, 0, 1) ** 1.3 * np.clip(0.72 + b * 0.30, 0.1, 1)
    al *= np.clip((1 - np.hypot(x, y)) / 0.12, 0, 1)
    gy, gx = np.gradient(b * 0.3 + al * 2.0)
    li = np.clip(0.84 + (gy * 2.6 + gx * 1.2) - y * 0.10, 0.6, 1.0)
    i, j = divmod(k, 2)
    sheet[i * P:(i + 1) * P, j * P:(j + 1) * P] = np.dstack([li, li, li, al])
Image.fromarray((sheet * 255).astype(np.uint8), "RGBA").save(OUT + "puff.png")

# ---- specks of a cut: a few drops, each with a tail
D = 64
y, x = np.mgrid[:D, :D] / (D / 2) - 1 + 1 / D
sheet = np.zeros((2 * D, 2 * D, 4))
for k in range(4):
    al = np.zeros((D, D))
    for _ in range(7):
        cx, cy, s = rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(0.04, 0.13)
        t = np.arctan2(cy, cx) + rng.uniform(-0.3, 0.3)
        u, v = (x - cx) * np.cos(t) + (y - cy) * np.sin(t), -(x - cx) * np.sin(t) + (y - cy) * np.cos(t)
        al = np.maximum(al, np.clip((1 - np.hypot(u / (s * rng.uniform(1.2, 2.6)), v / s)) * 4, 0, 1))
    al *= np.clip((1 - np.hypot(x, y)) / 0.1, 0, 1)
    i, j = divmod(k, 2)
    sheet[i * D:(i + 1) * D, j * D:(j + 1) * D] = np.dstack([np.ones((D, D))] * 3 + [al])
Image.fromarray((sheet * 255).astype(np.uint8), "RGBA").save(OUT + "drop.png")
