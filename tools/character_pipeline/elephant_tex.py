"""Paints the elephant's two pictures: python3 elephant_tex.py outdir
elephant_skin.jpg   tiles; creased hide (our own cells and folds, no photograph)
elephant_cloth.jpg  left 3/4 the housing (jhool), right 1/4 the brow cloth"""
import sys, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]
rng = np.random.default_rng(1576)
N = 1024

def cells(n, squash=1.0):
    """F1, F2 distances of a tiling point set."""
    g = int(round(math.sqrt(n)))
    px = (np.arange(g)[None, :] + rng.random((g, g)) * .92) / g
    py = (np.arange(g)[:, None] + rng.random((g, g)) * .92) / g
    y, x = np.mgrid[0:N, 0:N] / N
    ci, cj = (x * g).astype(int), (y * g).astype(int)
    f1 = np.full((N, N), 9.); f2 = f1.copy()
    for dj in (-2, -1, 0, 1, 2):
        for di in (-1, 0, 1):
            i, j = (ci + di) % g, (cj + dj) % g
            dx = x - px[j, i]; dx -= np.round(dx); dy = (y - py[j, i]); dy -= np.round(dy); dy *= squash
            d = np.hypot(dx, dy) * g
            f2 = np.where(d < f1, f1, np.minimum(f2, d)); f1 = np.minimum(f1, d)
    return f1, f2

def noise(f, octaves=4):
    r = np.zeros((N, N)); a = 1.
    for o in range(octaves):
        k = f * 2 ** o; g = rng.random((k, k)); im = np.pad(g, 1, mode="wrap")
        y, x = np.mgrid[0:N, 0:N] / N * k
        i, j = x.astype(int), y.astype(int); u, v = x - i, y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        i2, j2 = (i + 1) % k, (j + 1) % k
        r += a * ((g[j, i] * (1 - u) + g[j, i2] * u) * (1 - v) + (g[j2, i] * (1 - u) + g[j2, i2] * u) * v); a *= .5
    return (r - r.min()) / (r.max() - r.min())

w = noise(4)
f1, f2 = cells(900, .62); crease = np.clip((f2 - f1) / .20, 0, 1)
g1, g2 = cells(110, .38); fold = np.clip((g2 - g1) / .13, 0, 1)
h = .55 * crease ** .6 + .22 * fold ** .5 + .35 * w                      # height
gy = np.roll(h, 1, 0) - np.roll(h, -1, 0)                                # lit a little from above
v = .80 + .12 * (h - h.mean()) + .55 * np.clip(gy, -.3, .3) + .16 * (w - .5) + .05 * (noise(64, 2) - .5)
v *= .94 + .06 * crease ** .5
v *= .955 + .045 * fold ** .6
long = noise(3, 3); lines = np.abs(np.sin((np.mgrid[0:N, 0:N][0] / N * 34 + 5.5 * long + 2.2 * w) * np.pi)); v *= .90 + .10 * lines ** .45     # skin that hangs in soft level folds
v = np.clip(v, .12, 1)
rgb = np.stack([v, v * .955, v * .915], -1)
Image.fromarray((np.clip(rgb, 0, 1) * 255).astype("uint8")).save(os.path.join(out, "elephant_skin.jpg"), quality=88)

# ---------------------------------------------------------------- the cloths
im = Image.new("RGB", (N, N), (24, 58, 42)); d = ImageDraw.Draw(im)
GOLD, DARK, RED, IVORY, GREEN = (212, 164, 74), (58, 14, 16), (134, 26, 24), (226, 208, 168), (24, 58, 42)
def flower(cx, cy, r, c=GOLD, heart=RED):
    for a in range(6):
        q = a * math.pi / 3 + .52; x, y = cx + math.cos(q) * r * .62, cy + math.sin(q) * r * .62
        d.ellipse([x - r * .36, y - r * .36, x + r * .36, y + r * .36], fill=c)
    d.ellipse([cx - r * .34, cy - r * .34, cx + r * .34, cy + r * .34], fill=heart)
def buta(cx, cy, s, c=GOLD, inner=RED):                                    # the bent-tipped leaf of the region's cloth
    pts = []
    for k in range(40):
        t = k / 39 * 2 * math.pi; r = s * (1 - .55 * math.sin(t / 2) ** 6)
        x = cx + r * .62 * math.sin(t); y = cy - r * math.cos(t) * .95 + s * .18
        pts.append((x + (s * .34 * max(0, (cy - y) / s) ** 2), y))
    d.polygon(pts, fill=c)
    d.ellipse([cx - s * .24, cy - s * .10, cx + s * .24, cy + s * .62], fill=inner)
    d.ellipse([cx - s * .10, cy + s * .10, cx + s * .10, cy + s * .42], fill=c)
W = 768
for j in range(7):                                                         # the field
    for i in range(12):
        x = 32 + i * 64 + (32 if j % 2 else 0); y = 48 + j * 84
        if 60 < x < W - 60 and y < 640: buta(x, y, 21)
        if j < 6 and 60 < x + 32 < W - 60: d.ellipse([x + 29, y + 39, x + 35, y + 45], fill=IVORY)
for x0, s in ((0, 1), (W - 1, -1)):                                        # bands down the two ends
    for a, b, c in ((0, 58, RED), (0, 8, GOLD), (50, 58, GOLD), (12, 15, IVORY), (42, 45, IVORY)):
        d.rectangle(sorted([x0 + s * a, x0 + s * b]) and [min(x0 + s * a, x0 + s * b), 0, max(x0 + s * a, x0 + s * b), N], fill=c)
    for y in range(24, N, 48): flower(x0 + s * 29, y, 12)
y0 = 690                                                                   # the deep border at the hem
d.rectangle([0, y0, W, N], fill=RED)
for a, b, c in ((0, 12, GOLD), (18, 23, IVORY), (206, 212, IVORY), (218, 232, GOLD), (232, 334, DARK)): d.rectangle([0, y0 + a, W, y0 + b], fill=c)
for i in range(9):
    x = 48 + i * 84
    d.pieslice([x - 40, y0 + 34, x + 40, y0 + 250], 180, 360, fill=GOLD); d.pieslice([x - 33, y0 + 43, x + 33, y0 + 240], 180, 360, fill=GREEN)
    flower(x, y0 + 104, 24, GOLD, RED); d.line([(x, y0 + 122), (x, y0 + 150)], fill=GOLD, width=5)
    for s in (-1, 1): d.ellipse([x + s * 14 - 8, y0 + 126, x + s * 14 + 8, y0 + 142], fill=GOLD)
    d.rectangle([x - 40, y0 + 150, x + 40, y0 + 156], fill=GOLD)
    flower(x, y0 + 182, 17, IVORY, RED); flower(x + 42, y0 + 182, 11, GOLD, DARK)
for x in range(0, W, 9): d.line([(x, y0 + 236), (x, N)], fill=GOLD if (x // 9) % 3 else IVORY, width=4)     # fringe
X = 768                                                                    # brow cloth
d.rectangle([X, 0, N, N], fill=RED)
for a, c in ((0, GOLD), (12, DARK), (18, GOLD), (24, RED)): d.rectangle([X + a, a, N - 1 - a, N - 1 - a], fill=c)
for k in range(6):
    y = 110 + k * 160; flower(X + 128, y, 58, GOLD, GREEN); flower(X + 128, y, 26, IVORY, RED)
    for s in (-1, 1): buta(X + 128 + s * 70, y + 80, 22, GOLD, GREEN)
a = np.asarray(im).astype(float) / 255
t = np.tile(np.array([[1, .90], [.93, 1.03]]), (N // 2, N // 2))            # weave
t = np.kron(np.ones((1, 1)), t); a *= t[..., None]
a *= (.80 + .28 * noise(6))[..., None]                                     # worn and dusty
a[..., 0] += .015; im = Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.6))
im.save(os.path.join(out, "elephant_cloth.jpg"), quality=88)
