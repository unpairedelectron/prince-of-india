"""Paints the campaign map of Mewar from real elevation data.
   python3 paint_mewar.py <folder of z10 terrarium tiles "x_y.png"> <out.jpg>
Tiles: https://registry.opendata.aws/terrain-tiles (Mapzen Terrain Tiles; SRTM courtesy of
the U.S. Geological Survey). Prints the bounds the game needs (Web Mercator)."""
import sys, glob, os, math, heapq, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, zoom, map_coordinates
src, out = sys.argv[1:3]
Z, LON, LAT = 10, (71.75, 76.95), (25.80, 23.70)
def merc(lon, lat): n = 2 ** Z * 256; return (lon + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
x0, y0 = map(int, merc(LON[0], LAT[0])); x1, y1 = map(int, merc(LON[1], LAT[1]))
H = np.zeros((y1 - y0, x1 - x0), np.float32)
for f in glob.glob(src + "/*_*.png"):
    tx, ty = (int(v) * 256 for v in os.path.basename(f)[:-4].split("_"))
    a = np.asarray(Image.open(f).convert("RGB")).astype(np.float32); a = a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768
    X0, Y0, X1, Y1 = max(tx, x0), max(ty, y0), min(tx + 256, x1), min(ty + 256, y1)
    if X1 > X0 and Y1 > Y0: H[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0] = a[Y0 - ty:Y1 - ty, X0 - tx:X1 - tx]
W = 2800; H = zoom(H, W / H.shape[1], order=1); h, w = H.shape; rng = np.random.default_rng(3)
def noise(s): n = blur(rng.standard_normal((h, w)).astype(np.float32), s); return n / n.std()
# hills rise from the country around them, whatever its height
base = blur(H, 90); rel = blur(H, 1.6) - base; hill = np.clip(blur(np.maximum(rel, 0), 5) / 170, 0, 1)
rough = blur(np.hypot(*np.gradient(blur(H, 1.2))), 7); hill = np.clip(hill * .7 + np.clip(rough / 9, 0, 1) * .65, 0, 1)
def shade(s, k):
    gy, gx = np.gradient(blur(H, s)); nx, ny, nz = -gx * k, -gy * k, 1.0
    L = np.array([-.72, -.42, .56]); return (nx * L[0] + ny * L[1] + nz * L[2]) / np.sqrt(nx * nx + ny * ny + 1)
sh = .5 * shade(1.2, .11) + .3 * shade(3.5, .22) + .2 * shade(9, .4)
sh = (sh - .56) * 1.9
def rgb(x): return np.array([int(x[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
def mix(a, b, t): return a + (b - a) * t[..., None]
t = np.clip((base - 180) / 500, 0, 1)
C = mix(rgb("#b98a5c"), rgb("#d2a873"), np.clip(.5 + noise(60) * .22 + noise(9) * .08, 0, 1))
C = mix(C, rgb("#a5643f"), np.clip(hill * 1.5, 0, 1) * .85)
C = mix(C, rgb("#77684a"), np.clip(hill * 1.2 - .1, 0, 1) * np.clip(.4 + noise(14) * .3, 0, 1) * .55)     # scrub
C = mix(C, rgb("#ffdca4"), np.clip(sh, 0, 1) * .75)
C = mix(C, rgb("#3a1c2b"), np.clip(-sh * 1.05, 0, 1) * .88)
# the rivers, found by letting rain run downhill
k = 2.5; G = zoom(H, 1 / k, order=1); gh, gw = G.shape; done = np.zeros((gh, gw), bool); to = np.full(gh * gw, -1); q = []; order = []
for i in range(gh):
    for j in ((0, gw - 1) if 0 < i < gh - 1 else range(gw)): heapq.heappush(q, (float(G[i, j]), i, j)); done[i, j] = True
while q:
    z, i, j = heapq.heappop(q); order.append(i * gw + j)
    for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
        y, x = i + a, j + b
        if 0 <= y < gh and 0 <= x < gw and not done[y, x]:
            done[y, x] = True; to[y * gw + x] = i * gw + j; heapq.heappush(q, (max(z + 1e-4, float(G[y, x])), y, x))
acc = np.ones(gh * gw)
for c in reversed(order):
    if to[c] >= 0: acc[to[c]] += acc[c]
acc = acc.reshape(gh, gw); R = np.zeros((h, w), np.float32)
for lim, r, a in ((1500, .9, .45), (6000, 1.5, .75), (25000, 2.4, 1.0)):
    m = blur(zoom((acc > lim).astype(np.float32), (h / gh, w / gw), order=1), r); R = np.maximum(R, np.clip(m * 2.2, 0, 1) * a)
C = mix(C, rgb("#5b7079"), R * .8)
# paper, brush and dusk
C *= (1 + .035 * noise(1.1) * .6 + .03 * noise(3.5))[..., None]
yy, xx = np.mgrid[0:h, 0:w]; C = mix(C, rgb("#f0bd84"), np.clip(1 - np.hypot((xx / w - .10) / .5, (yy / h - .15) / .8), 0, 1) * .30)
Image.fromarray((np.clip(C, 0, 1) ** 1.08 * 255).astype(np.uint8)).save(out, quality=84)
print("size", w, h, "lon", LON, "lat", LAT)
