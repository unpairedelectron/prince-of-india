"""Sky painting and ground/rock/wall textures for the levels.
python3 make_textures.py <out dir>   (needs numpy, Pillow and the CC0 textures)"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
out = sys.argv[1]
TEX = os.environ.get("AJEYA_TEX", "/home/user/zuujis-cc0")
rng = np.random.default_rng(1576)


def noise(w, h, fx, fy, seed, oct=6, gain=.55, wrap=True):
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


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def sky(path, W=2048, H=1024):
    """Golden-hour sky: indigo above, apricot at the horizon, lit cloud banks. Wraps in x."""
    v = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    u = np.ones((H, 1)) * np.linspace(0, 1, W)[None]
    stops = [(0, (74, 88, 128)), (.32, (122, 124, 152)), (.58, (198, 160, 142)), (.78, (238, 190, 134)), (1, (250, 214, 152))]
    c = np.zeros((H, W, 3), np.float32)
    for ch in range(3):
        c[..., ch] = np.interp(v[:, 0], [s[0] for s in stops], [s[1][ch] for s in stops])[:, None]
    sx, sy = .27, .74
    dx = np.minimum(np.abs(u - sx), 1 - np.abs(u - sx)) * 2.2
    dist = np.sqrt(dx ** 2 + ((v - sy) * 1.1) ** 2)
    glow = np.exp(-(dist / .34) ** 1.5)
    # clouds: warped, stretched sideways, thinning to the zenith
    warp = noise(W, H, 5, 4, 9, 4)
    n = noise(W, H, 5, 9, 21, 7, .56)
    yy = np.clip((np.arange(H)[:, None] + (warp - .5) * 190).astype(int), 0, H - 1)
    n = n[yy, np.arange(W)[None]]
    dens = np.clip((n - .515 - .05 * np.abs(v - .45)) / .13, 0, 1) * np.clip((v - .02) / .12, 0, 1) * np.clip((1.0 - v) / .2, 0, 1)
    dens = dens ** 1.1
    # light from the sun side: compare density with a shifted copy
    sh = 16
    lit = np.clip(.5 + (dens - np.roll(np.roll(dens, sh, 0), int(sh * .8), 1)) * 1.5, 0, 1)
    under = np.asarray(Image.fromarray((dens * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(22)), np.float32) / 255
    shade = np.array([136, 116, 134], np.float32); warm = np.array([255, 216, 164], np.float32)
    cloud = lerp(np.ones((H, W, 3), np.float32) * shade, warm, np.clip(lit * .85 + .45 * glow - .22 * under, 0, 1))
    c = lerp(c, np.ones_like(c) * np.array([255, 224, 160], np.float32), glow * .62)
    c = lerp(c, cloud, dens * .8)
    c = lerp(c, np.ones_like(c) * np.array([255, 238, 196], np.float32), np.exp(-(dist / .075) ** 2) * .85)
    c += rng.normal(0, .9, (H, W, 1))
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(path, quality=93)


def grade(src, dst, n, mul, sat=1.0, flat=0.0):
    im = np.asarray(Image.open(src).convert("RGB").resize((n, n), Image.LANCZOS), np.float32)
    if flat:       # remove large blotches so tiling does not show
        lo = np.asarray(Image.fromarray(np.tile(im.astype(np.uint8), (3, 3, 1))).filter(ImageFilter.GaussianBlur(n // 7)), np.float32)[n:2 * n, n:2 * n]
        im = im + (im.mean((0, 1)) - lo) * flat
    g = im.mean(2, keepdims=True)
    im = (g + (im - g) * sat) * np.array(mul, np.float32)
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(dst, quality=90)


G, B = TEX + "/polyhaven-textures-ground-and-terrain-2/", TEX + "/polyhaven-textures-brick-and-block-4/"
sky(out + "/sky_dusk.jpg")
grade(G + "dry_ground_rocks/2k/dry_ground_rocks_diff_2k.jpg", out + "/ground.jpg", 1024, (1.32, 1.16, .92), .95, .7)
Image.open(G + "dry_ground_rocks/2k/dry_ground_rocks_nor_gl_2k.jpg").convert("RGB").resize((1024, 1024), Image.LANCZOS).save(out + "/ground_n.jpg", quality=92)
grade(G + "excavated_soil_wall/2k/excavated_soil_wall_diff_2k.jpg", out + "/cliff.jpg", 1024, (1.18, 1.12, 1.02), .8, .5)
Image.open(G + "excavated_soil_wall/2k/excavated_soil_wall_nor_gl_2k.jpg").convert("RGB").resize((1024, 1024), Image.LANCZOS).save(out + "/cliff_n.jpg", quality=92)
grade(B + "yellow_stone_wall/2k/yellow_stone_wall_diff_2k.jpg", out + "/wall.jpg", 1024, (1.0, .92, .8), .9)
