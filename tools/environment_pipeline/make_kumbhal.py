"""Kumbhalgarh's night sky, and the soft top edge of its sea of cloud.
python3 make_kumbhal.py sky <out dir>            -> sky_night.jpg
python3 make_kumbhal.py clouds <out dir>         -> clouds.webp"""
import sys, os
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


lerp = lambda a, b, t: a + (b - a) * t[..., None]
if sys.argv[1] == "sky":
    W, H = 2048, 1024
    flat = lambda c: np.ones((H, W, 3), np.float32) * np.array(c, np.float32)
    v = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); u = np.ones((H, 1)) * np.linspace(0, 1, W)[None]
    stops = [(0, (13, 22, 52)), (.35, (22, 38, 78)), (.62, (42, 66, 112)), (.82, (78, 108, 150)), (1, (120, 148, 178))]
    c = np.stack([np.interp(v, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], 2).astype(np.float32)
    r = np.random.default_rng(1583)
    stars = np.zeros((H, W, 3), np.float32)
    for _ in range(1500):                                    # fewer and fainter toward the haze
        y = int(r.random() ** 1.5 * H * .86); x = r.integers(1, W - 2)
        k = r.random() ** 5 * 190 + 26; tint = np.array(r.choice([(1, .93, .84), (.86, .93, 1), (1, 1, 1)]))
        fade = 1 - y / (H * .9)
        stars[y, x] += k * tint * fade
        if k > 120:
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): stars[max(0, y + dy), x + dx] += k * .32 * tint * fade
    MX, MY, MR = .27, .735, 27 / W                            # the moon, three days short of full
    dx = (u - MX) * 1.737; dy = (v - MY) * H / W        # the game stretches the picture sideways this much
    d = np.sqrt(dx ** 2 + dy ** 2)
    halo = np.exp(-(d / .085) ** 1.1) * .42 + np.exp(-(d / .30) ** 1.5) * .22
    warp = noise(W, H, 4, 4, 33, 4)
    n = noise(W, H, 4, 13, 71, 7, .55)                       # long thin bands of cloud
    q = np.abs((np.arange(H)[:, None] + (warp - .5) * 150).astype(int)); q = np.where(q > H - 1, 2 * H - 2 - q, q)
    n = n[q, np.arange(W)[None]]
    m = (1 - np.exp(-np.clip((n - .505) / .15, 0, 9) ** 1.2)) * np.clip((v - .10) / .25, 0, 1)
    c = c + stars * (1 - np.clip(m * 1.8, 0, 1))[..., None]
    c = lerp(c, flat((172, 196, 226)), halo)
    lit = np.clip(.35 + (m - np.roll(np.roll(m, -10, 0), 8, 1)) * 1.5 + halo * 1.7, 0, 1)
    c = lerp(c, lerp(flat((46, 62, 100)), flat((196, 212, 232)), lit), m * .72)
    disc = np.clip((MR - d) * W / 1.6 + .5, 0, 1)
    ph = np.clip((MR * 1.02 - np.sqrt((dx - MR * .24) ** 2 + (dy + MR * .10) ** 2)) * W / 7 + .55, 0, 1)
    mare = noise(W, H, 60, 30, 5, 4)
    moon = flat((250, 246, 232)) * (.86 + .22 * mare)[..., None]
    c = lerp(c, moon, disc * ph * (1 - .28 * m))
    c += r.normal(0, 1.1, (H, W, 1))
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(sys.argv[2] + "/sky_night.jpg", quality=92)
else:                                                        # banks of cloud, one behind the other, their tops catching the light
    W, H = 3072, 420
    r = np.random.default_rng(12)
    x = np.arange(W)[None]; y = np.arange(H)[:, None].astype(np.float32)
    out = np.full((H, W, 3), .80, np.float32); al = np.zeros((H, W), np.float32)
    N = 14
    for j in range(N):
        t = j / (N - 1)                                      # 0 = farthest
        base = 70 + 270 * t ** 1.3; size = 9 + 46 * t
        warp = (noise(W, H, 34 - 18 * t, 7, 100 + j, 6) - .5) * size * 5.0
        wy = (noise(W, H, 40 - 22 * t, 9, 200 + j, 7, .62) - .5) * size * 2.6
        top = np.full((1, W), 1e4, np.float32)
        for _ in range(int(80 - 50 * t)):                    # long low heads, wider than high
            cx, q = r.random() * W, size * (.3 + .9 * r.random() ** 2)
            cy = base + size * .5 * np.sin(cx / W * 2 * np.pi * (2 + j % 3) + j) + size * .3 * r.normal()
            dx = np.abs(x - cx); dx = np.minimum(dx, W - dx) / 4.2
            top = np.where(dx < q, np.minimum(top, cy + q * .9 - np.sqrt(np.maximum(q * q - dx * dx, 0))), top)
        top = np.minimum(top, base + size * .7)
        k_ = np.exp(-np.linspace(-2, 2, 41) ** 2); k_ /= k_.sum()
        top = np.convolve(np.concatenate([top[0, -20:], top[0], top[0, :20]]), k_, "valid")
        xi = (x + warp).astype(int) % W
        d = y - (top[xi] + wy)                               # how far below this bank's top
        n = noise(W, H, 22 - 12 * t, 12, 300 + j, 7, .6)
        soft = 10 + 34 * t
        a = np.clip(d / soft + .25 + (n - .5) * 1.1, 0, 1) ** 1.3 * (.80 + .20 * t)
        if j == 0: a = np.clip(d / 9, 0, 1)
        glow = np.exp(-np.maximum(d - soft * .35, 0) / (14 + 40 * t))
        k = .60 + .16 * (1 - t) + .24 * glow + (n - .5) * .20
        c = np.stack([k * .985, k, k * 1.03], 2)
        out = lerp(out, c, a); al = np.maximum(al, a)
    out = np.concatenate([np.clip(out, 0, 1), al[..., None]], 2)
    lo = np.asarray(Image.fromarray((out * 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255
    Image.fromarray((lo * 255).astype(np.uint8), "RGBA").save(sys.argv[2] + "/clouds.webp", quality=90, exact=True)
