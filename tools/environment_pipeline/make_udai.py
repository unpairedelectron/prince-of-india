"""Udaipur's two skies: the last of the afternoon, and the same clouds after sunset.
python3 make_udai.py <out dir>     -> sky_lake.jpg, sky_eve.jpg"""
import sys
import numpy as np
from PIL import Image, ImageFilter


def noise(w, h, fx, fy, seed, oct=6, gain=.55):
    s = np.zeros((h, w), np.float32); amp = 1; tot = 0
    r = np.random.default_rng(seed)
    for o in range(oct):
        gx, gy = max(2, int(fx * 2 ** o)), max(2, int(fy * 2 ** o))
        g = r.random((gy + 1, gx)).astype(np.float32)
        x = np.arange(w) / w * gx; y = np.arange(h) / h * gy
        xi, yi = x.astype(int), y.astype(int)
        xf, yf = x - xi, y - yi
        xf = xf * xf * (3 - 2 * xf); yf = yf * yf * (3 - 2 * yf)
        a = g[yi][:, xi % gx]; b = g[yi][:, (xi + 1) % gx]
        c = g[yi + 1][:, xi % gx]; d = g[yi + 1][:, (xi + 1) % gx]
        s += amp * ((a * (1 - xf) + b * xf) * (1 - yf)[:, None] + (c * (1 - xf) + d * xf) * yf[:, None])
        tot += amp; amp *= gain
    return s / tot


W, H = 2048, 1024
lerp = lambda a, b, t: a + (b - a) * t[..., None]
flat = lambda c: np.ones((H, W, 3), np.float32) * np.array(c, np.float32)
v = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); u = np.ones((H, 1)) * np.linspace(0, 1, W)[None]
grad = lambda st: np.stack([np.interp(v, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], 2).astype(np.float32)
rng = np.random.default_rng(1559)
# long feathered bands, thicker toward the horizon, and a few high ripples
warp, warp2 = noise(W, H, 5, 4, 91, 4), noise(W, H, 9, 7, 92, 4)
q = np.clip(np.abs((np.arange(H)[:, None] + (warp - .5) * 210).astype(int)), 0, H - 1)
p_ = ((np.arange(W)[None] + (warp2 - .5) * 260).astype(int)) % W
bands = noise(W, H, 3, 15, 14, 7, .57)[q, p_]
m = 1 - np.exp(-np.clip((bands - .50 - .035 * (1 - v)) / .12, 0, 9) ** 1.25)
rip = noise(W, H, 30, 46, 15, 5, .5)[q, p_] * noise(W, H, 3, 4, 16, 3)
m2 = np.clip((rip - .27) / .10, 0, 1) * np.clip((.55 - v) / .3, 0, 1) * .42
m = np.clip(m * np.clip((v - .04) / .2, 0, 1) + m2 * (1 - m), 0, 1)
SX, SY = .33, .72
dx = np.minimum(np.abs(u - SX), 1 - np.abs(u - SX)) * 1.737
dist = np.sqrt(dx ** 2 + ((v - SY) * H / W * 1.15) ** 2)
edge = np.clip(.46 + (m - np.roll(np.roll(m, -12, 0), int(8), 1)) * 1.7, 0, 1)            # lit from below, on the sun's side

# the last of the afternoon: a pale turquoise vault, apricot low down
c = grad([(0, (86, 128, 160)), (.30, (136, 166, 178)), (.56, (206, 198, 172)), (.76, (246, 208, 146)), (1, (255, 226, 170))])
glow = np.exp(-(dist / .20) ** 1.25)
c = lerp(c, flat((255, 232, 172)), glow * .72)
cloud = lerp(flat((168, 142, 146)), flat((255, 228, 182)), np.clip(edge * .9 + glow * .5, 0, 1))
c = lerp(c, cloud, m * .78)
c = lerp(c, flat((255, 246, 214)), np.exp(-(dist / .030) ** 2.2) * .96)
Image.fromarray(np.clip(c + rng.normal(0, .9, (H, W, 1)), 0, 255).astype(np.uint8)).save(sys.argv[1] + "/sky_lake.jpg", quality=92)

# after sunset: indigo, rose, a band of ember on the hills; the first stars
c = grad([(0, (22, 30, 70)), (.34, (48, 54, 104)), (.58, (112, 84, 128)), (.76, (196, 112, 112)), (.90, (240, 150, 96)), (1, (250, 178, 104))])
for _ in range(260):
    y = int(rng.random() ** 1.7 * H * .5); x = rng.integers(1, W - 2); k = rng.random() ** 4 * 170 + 20
    c[y, x] += k * (1 - y / (H * .56)) * (1 - m[y, x])
glow = np.exp(-(np.sqrt(dx ** 2 + ((v - .96) * H / W * 1.6) ** 2) / .26) ** 1.4)
c = lerp(c, flat((255, 176, 92)), glow * .62)
cloud = lerp(flat((58, 46, 88)), flat((244, 122, 92)), np.clip(edge * 1.15 * np.clip((v - .18) / .5, 0, 1) + glow * .55, 0, 1))
c = lerp(c, cloud, m * .82)
Image.fromarray(np.clip(c + rng.normal(0, 1.0, (H, W, 1)), 0, 255).astype(np.uint8)).save(sys.argv[1] + "/sky_eve.jpg", quality=92)
