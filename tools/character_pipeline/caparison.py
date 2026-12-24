"""Chetak's saddle cloth: vermilion with a brass-thread border. python3 caparison.py out.jpg"""
import sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
W, H, K = 1024, 512, 2
im = Image.new("RGB", (W * K, H * K), (126, 26, 22)); d = ImageDraw.Draw(im)
G, D, I = (190, 146, 74), (66, 14, 14), (30, 36, 74)
def E(x, y, rx, ry, f): d.ellipse([(x - rx) * K, (y - ry) * K, (x + rx) * K, (y + ry) * K], fill=f)
def R(a, b, c, e, f): d.rectangle([a * K, b * K, c * K, e * K], fill=f)
def lotus(x, y, r, f, c):
    for k in range(8):
        a = k * math.pi / 4; E(x + math.cos(a) * r * .55, y + math.sin(a) * r * .55, r * .34, r * .34, f)
    E(x, y, r * .3, r * .3, c)
for j in range(6):                                   # field of small lotus buti
    for i in range(17):
        lotus(66 + i * 56 + (28 if j % 2 else 0), 34 + j * 56, 9, G, D)
bh = 104
R(0, H - bh, W, H, I); R(0, H - bh, W, H - bh + 7, G); R(0, H - bh + 12, W, H - bh + 15, G); R(0, H - 26, W, H - 19, G); R(0, H - 12, W, H, G)
for x in range(0, W, 64):
    lotus(x + 32, H - 58, 23, G, (150, 40, 28)); E(x, H - 58, 5, 11, G)
for x0, s in ((0, 1), (W, -1)):                     # end borders
    for a, b, c in ((0, 46, I), (0, 7, G), (40, 47, G)):
        R(min(x0 + s * a, x0 + s * b), 0, max(x0 + s * a, x0 + s * b), H, c)
    for y in range(20, H - bh, 44): lotus(x0 + s * 23, y, 13, G, (150, 40, 28))
im = im.resize((W, H), Image.LANCZOS)
a = np.asarray(im, np.float32); y, x = np.mgrid[0:H, 0:W]
rng = np.random.default_rng(1)
a *= (.93 + .05 * np.sin(x * math.pi / 2) * np.sin(y * math.pi / 2) + .05 * rng.random((H, W)))[..., None]
fold = np.asarray(Image.fromarray((rng.random((3, 26)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32) / 255
a *= (.82 + .34 * fold)[..., None]
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(sys.argv[1], quality=90)
