"""Renders the parallax backdrops of Haldighati (transparent PNG strips).

python -I render_layers.py -- <far|mid|near_a|near_b> <out.png> [scale]
  far    1300 m: the high Aravallis with a Mewar hill fort   (6144x576)
  mid    1100 m: scrub hills, an outwork and watchtowers     (8192x480)
  near_*  200 m: rocky slopes with babool trees, tileable by mirroring (4096x384)
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

which, out = sys.argv[sys.argv.index("--") + 1:][:2]
scale = float(sys.argv[-1]) if len(sys.argv) > sys.argv.index("--") + 3 else 1.0
sc = reset(int(36 if scale > .6 else 16))
light(sc, energy=5.2, elev=21, azim=-64, amb_e=0.5)
stone = tex_mat("stone", WALL, 0.13, (1.0, 0.86, 0.68), 0.6, 0.5)
dark = flat("window", (0.035, 0.022, 0.015))
bark = flat("bark", (0.12, 0.075, 0.045))
leafs = [flat("leaf_a", (0.115, 0.125, 0.03), .8), flat("leaf_b", (0.15, 0.135, 0.035), .8), flat("leaf_c", (0.085, 0.105, 0.03), .8)]


def res(w, h):
    return int(w * scale), int(h * scale)


if which == "far":
    W, H = 1300.0, 1300.0 * 576 / 6144
    FX = 120.0            # the fort hill

    def z(x, y):
        base = 26 * ridged(x / 210, y / 170, 11, 7) + 40 * ridged(x / 95 + 3, y / 80, 21, 7) ** 1.6
        base *= np.clip((y + 60) / 120, 0.12, 1.0)
        hill = np.zeros_like(base)
        for cx, cy, r, h in ((FX, 20, 105, 62), (FX - 95, 35, 80, 38), (FX + 110, 40, 85, 42), (-420, 60, 130, 56), (520, 70, 140, 60)):
            d = np.sqrt((x - cx) ** 2 + ((y - cy) * 1.3) ** 2) / r
            hill = np.maximum(hill, h * np.clip(1.15 - d ** 1.35, 0, 1) ** 0.9)
        crag = 1 + 0.35 * (ridged(x / 28, y / 28, 5, 5) - 0.5)
        s = np.maximum(base * 0.8, hill * crag)
        # level terraces under the fort
        d = np.sqrt((x - FX) ** 2 + ((y - 20) * 1.3) ** 2)
        k = np.clip(1.25 - d / 48, 0, 1)
        s = 74 * np.tanh(s / 74)
        s = s * (1 - k) + 60 * k
        return s * np.clip((y + 60) / 34, 0, 1) - 6
    heightfield("mtn", -660, 660, -60, 240, 1.5, z, terrain_mat(0.022, 0.03, 0.75))
    Z = lambda x, y: float(z(np.array([[x]], float), np.array([[y]], float))[0, 0])
    b, win = Builder(), []
    # long walls climbing down the ridge, a bastion at every turn
    path = [(FX - 150, -6), (FX - 118, -10), (FX - 88, -8), (FX - 62, -14), (FX - 38, -18), (FX - 12, -20), (FX + 16, -19), (FX + 42, -16), (FX + 68, -12), (FX + 98, -10), (FX + 130, -8), (FX + 158, -4)]
    pts = [Vector((x, y, Z(x, y) + 1)) for x, y in path]
    for p, q in zip(pts, pts[1:]):
        b.wall(p, q, 8.5, 3, 2.6, 12)
    for i, p in enumerate(pts):
        b.bastion(p, 5.6 if i % 2 else 4.6, 11.5, 16, 2.3)
    # inner enclosure and palace on the summit
    top = [(FX - 47, 6, 52), (FX - 30, 0, 56), (FX - 6, -3, 57), (FX + 22, -1, 55), (FX + 44, 5, 50)]
    tp = [Vector(p) for p in top]
    for p, q in zip(tp, tp[1:]):
        b.wall(p, q, 10, 3, 2.4, 16)
    for p in tp:
        b.bastion(p, 5.2, 14, 20, 2.2)
    for cx, cy, w, d, n, zz in ((FX - 27, 12, 20, 14, 2, 62), (FX - 5, 15, 27, 16, 4, 62), (FX + 16, 13, 16, 12, 2, 63), (FX + 30, 14, 14, 12, 3, 62)):
        t, w2 = b.palace((cx, cy, zz), w, d, n)
        win += w2
        if n == 4:
            b.chhatri((cx, cy, t), 2.6)
        elif n == 3:
            b.chhatri((cx, cy, t), 2.9)
        else:
            for sx in (-1, 1):
                b.chhatri((cx + sx * w * 0.3, cy - 1, t), 1.8)
    b.obj("fort", stone)
    windows("win", win, dark)
    # distant scrub as dark dots
    tm = make_trees(4, 5, bark, leafs, 500, 0.5)
    rnd = random.Random(4)
    P = []
    while len(P) < 2600:
        x, y = rnd.uniform(-650, 650), rnd.uniform(-55, 90)
        h = Z(x, y)
        if h < 46 and rnd.random() < 1.1 - h / 50:
            P.append(Vector((x, y, h - .3)))
    scatter(tm, P, .5, 1.1)
    ortho(sc, 0, H / 2 - 8, W, res(6144, 576), 4)
elif which == "mid":
    W, H = 1100.0, 1100.0 * 480 / 8192

    def z(x, y):
        s = 20 * ridged(x / 90, y / 60, 31, 7) ** 1.5 + 13 * ridged(x / 38, y / 30, 41, 6) ** 2
        s *= 0.55 + 0.75 * np.clip(0.5 + gnoise(x / 160, y * 0 + 3.3, 9), 0, 1)
        s = 21 * np.tanh(s / 21)
        return s * np.clip((y + 45) / 60, 0.0, 1.0) - 3
    heightfield("hill", -560, 560, -45, 80, 0.8, z, terrain_mat(0.05, 0.07, 0.6))
    Z = lambda x, y: float(z(np.array([[x]], float), np.array([[y]], float))[0, 0])
    b, win = Builder(), []

    def outwork(x0, n, sp, h):
        ps = []
        for i in range(n):
            x = x0 + i * sp
            y = -4 + 4 * math.sin(i * 1.3)
            ps.append(Vector((x, y, Z(x, y) + .4)))
        for p, q in zip(ps, ps[1:]):
            b.wall(p, q, h, 1.8, 1.5, 7)
        for i, p in enumerate(ps):
            b.bastion(p, 3.0, h + 2.2, 9, 1.4)
            if i % 3 == 1:
                b.chhatri((p.x, p.y, p.z + h + 2.2), 1.5)
        return ps
    outwork(-300, 6, 17, 5)
    ps = outwork(20, 7, 16, 6)
    t, w2 = b.palace((ps[3].x, 9, Z(ps[3].x, 9) + 3), 22, 10, 3, 4)
    win += w2
    b.chhatri((ps[3].x - 5, 9, t), 1.8); b.chhatri((ps[3].x + 5, 9, t), 1.8)
    outwork(330, 5, 18, 5)
    for x in (-460, -130, 210, 470):       # lone watchtowers
        p = (x, 4, Z(x, 4))
        b.bastion(p, 3.1, 9, 8, 1.4)
        b.chhatri((x, 4, p[2] + 9), 1.7)
    b.obj("outworks", stone)
    windows("win", win, dark)
    tm = make_trees(6, 5.2, bark, leafs, 1300, 0.26)
    rnd = random.Random(8)
    P = []
    while len(P) < 1500:
        x, y = rnd.uniform(-555, 555), rnd.uniform(-44, 30)
        if gnoise(np.array([x / 30]), np.array([y / 25]), 77)[0] > -0.15:
            P.append(Vector((x, y, Z(x, y) - .15)))
    scatter(tm, P, .55, 1.2)
    ortho(sc, 0, H / 2 - 5, W, res(8192, 480), 4)
else:
    sd = {"near_a": 100, "near_b": 200}[which]
    W, H = 200.0, 200.0 * 384 / 4096

    def z(x, y):
        s = 4.2 * ridged(x / 24 + sd, y / 18, sd, 7) ** 1.4 + 7.5 * (0.5 + 0.5 * fbm(x / 34 + sd, y / 22, sd + 5, 6)) ** 1.6 + 1.6 * ridged(x / 7, y / 6, sd + 9, 5)
        s *= 0.35 + 1.0 * np.clip(0.5 + 1.1 * gnoise(x / 40 + sd, y * 0 + 1.7, sd + 2), 0, 1)
        return 9.5 * np.tanh(s / 9.5) * np.clip((y + 16) / 22, 0.0, 1.0) - 1.2
    heightfield("slope", -104, 104, -16, 26, 0.16, z, terrain_mat(0.16, 0.2, 0.5))
    Z = lambda x, y: float(z(np.array([[x]], float), np.array([[y]], float))[0, 0])
    tm = make_trees(7, 5.4, bark, leafs, 5200, 0.12, sd)
    bush = make_trees(4, 1.9, bark, leafs, 1500, 0.09, sd + 50)
    rnd = random.Random(sd)
    scatter(tm, [Vector((x, y, Z(x, y) - .1)) for x, y in ((rnd.uniform(-98, 98), rnd.uniform(-13, 10)) for _ in range(30))], .6, 1.15, sd)
    scatter(bush, [Vector((x, y, Z(x, y) - .1)) for x, y in ((rnd.uniform(-100, 100), rnd.uniform(-15, 12)) for _ in range(190))], .5, 1.2, sd)
    ortho(sc, 0, H / 2 - 2.0, W, res(4096, 384), 4)
render(sc, out)
