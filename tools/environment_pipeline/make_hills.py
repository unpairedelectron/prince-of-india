"""The sky of the rains.  python3 make_hills.py <out dir>
sky_rain.jpg: broken monsoon cloud, piled and dark-bellied, a pale gap where the sun is."""
import sys
import numpy as np
from PIL import Image
sys.argv, out = [sys.argv[0], sys.argv[1]], sys.argv[1]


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
        a = g[yi][:, xi % gx]; b = g[yi][:, (xi + 1) % gx]; c = g[yi + 1][:, xi % gx]; d = g[yi + 1][:, (xi + 1) % gx]
        s += amp * ((a * (1 - xf) + b * xf) * (1 - yf)[:, None] + (c * (1 - xf) + d * xf) * yf[:, None]); tot += amp; amp *= gain
    return s / tot


W, H = 2048, 1024
v = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); u = np.ones((H, 1)) * np.linspace(0, 1, W)[None]
lerp = lambda a, b, t: a + (b - a) * t[..., None]
flat = lambda c: np.ones((H, W, 3), np.float32) * np.array(c, np.float32)
stops = [(0, (92, 112, 128)), (.45, (138, 156, 164)), (.8, (190, 202, 200)), (1, (214, 220, 208))]
c = np.stack([np.interp(v, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], 2).astype(np.float32)
dx = np.abs(u - .40); dx = np.minimum(dx, 1 - dx) * 2.0; dist = np.sqrt(dx ** 2 + ((v - .46) * 1.1) ** 2); glow = np.exp(-(dist / .30) ** 1.6)
warp = noise(W, H, 5, 3, 12, 4); n = noise(W, H, 5, 6, 91, 7, .56)
n = n[np.clip((np.arange(H)[:, None] + (warp - .5) * 190).astype(int), 0, H - 1), np.arange(W)[None]]
d = np.clip((n - .44) / .17, 0, 1); d = d * d * (3 - 2 * d) * (1 - .55 * glow) * np.clip((1.04 - v) / .3, .15, 1)
rim = np.clip(.5 + (d - np.roll(d, 26, 0)) * .85 + (d - np.roll(d, 16, 1)) * .35, 0, 1)      # lit from above
cloud = lerp(flat((74, 88, 102)), flat((214, 220, 218)), np.clip(rim * .75 + .45 * glow + .16 * (v - .5), 0, 1))
c = lerp(c, flat((244, 240, 220)), glow * .7); c = lerp(c, cloud, d * .9)
fine = noise(W, H, 14, 14, 5, 6, .6); c *= (.955 + .09 * fine)[..., None]
c += np.random.default_rng(1576).normal(0, .9, (H, W, 1))
Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(out + "/sky_rain.jpg", quality=92)
