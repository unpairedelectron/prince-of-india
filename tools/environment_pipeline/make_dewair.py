"""Dewair's own sky and paving.  python3 make_dewair.py <out dir>
sky_dawn.jpg: clear after the rains, the sun just up on the right.
wall_n.jpg, paving.jpg: relief for the fort's stone, flags for its courtyard."""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
out = sys.argv[1]
TEX = os.environ.get("AJEYA_TEX", "/home/user/zuujis-cc0") + "/polyhaven-textures-brick-and-block-4/"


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


lerp = lambda a, b, t: a + (b - a) * t[..., None]
flat = lambda c, H, W: np.ones((H, W, 3), np.float32) * np.array(c, np.float32)
W, H = 2048, 1024
v = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); u = np.ones((H, 1)) * np.linspace(0, 1, W)[None]
stops = [(0, (58, 96, 142)), (.35, (104, 142, 178)), (.62, (164, 186, 200)), (.80, (218, 206, 190)), (1, (244, 214, 176))]
c = np.stack([np.interp(v, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], 2).astype(np.float32)
dx = np.abs(u - .66); dx = np.minimum(dx, 1 - dx) * 2.2
dist = np.sqrt(dx ** 2 + ((v - .84) * 1.2) ** 2)
glow = np.exp(-(dist / .36) ** 1.4)
warp = noise(W, H, 4, 4, 33, 4)
n = noise(W, H, 4, 12, 44, 7, .54)                              # long flat streaks: a washed sky
n = n[np.clip((np.arange(H)[:, None] + (warp - .5) * 130).astype(int), 0, H - 1), np.arange(W)[None]]
d = np.clip((n - .505) / .16, 0, 1) * np.clip((v - .04) / .2, 0, 1) * np.clip((1 - v) / .16, 0, 1)
lit = np.clip(.5 + (d - np.roll(np.roll(d, -14, 0), -10, 1)) * 1.6, 0, 1)
cloud = lerp(flat((150, 158, 176), H, W), flat((255, 232, 206), H, W), np.clip(lit * .8 + .5 * glow, 0, 1))
c = lerp(c, flat((255, 226, 182), H, W), glow * .6)
c = lerp(c, cloud, d * .72)
c = lerp(c, flat((255, 244, 218), H, W), np.exp(-(dist / .07) ** 2) * .9)
c += np.random.default_rng(1582).normal(0, .9, (H, W, 1))
Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(out + "/sky_dawn.jpg", quality=92)

Image.open(TEX + "yellow_stone_wall/2k/yellow_stone_wall_nor_gl_2k.jpg").convert("RGB").resize((1024, 1024), Image.LANCZOS).save(out + "/wall_n.jpg", quality=88)
im = np.asarray(Image.open(TEX + "sandstone_blocks_05/2k/sandstone_blocks_05_diff_2k.jpg").convert("RGB").resize((1024, 1024), Image.LANCZOS), np.float32)
lo = np.asarray(Image.fromarray(np.tile(im.astype(np.uint8), (3, 3, 1))).filter(ImageFilter.GaussianBlur(150)), np.float32)[1024:2048, 1024:2048]
im = im + (im.mean((0, 1)) - lo) * .7
g = im.mean(2, keepdims=True)
Image.fromarray(np.clip((g + (im - g) * .8) * np.array((1.02, .97, .88)), 0, 255).astype(np.uint8)).save(out + "/paving.jpg", quality=86)
