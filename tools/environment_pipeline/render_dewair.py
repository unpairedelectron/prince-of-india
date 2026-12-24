"""Backdrops for Dewair: the Aravallis just after the rains, wooded and green,
lit by a low sun from the right (transparent PNG strips).

python -I render_dewair.py -- <hills_far|hills_a|hills_b> <out.png> [scale]
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

which, out = sys.argv[sys.argv.index("--") + 1:][:2]
scale = float(sys.argv[-1]) if len(sys.argv) > sys.argv.index("--") + 3 else 1.0
sc = reset(int(30 if scale > .5 else 12))
light(sc, sun=(1.0, 0.80, 0.60), energy=4.6, elev=17, azim=62, amb=(0.40, 0.50, 0.70), amb_e=0.62)
bark = flat("bark", (0.10, 0.07, 0.045))
leafs = [flat("leaf_a", (0.060, 0.105, 0.030), .8), flat("leaf_b", (0.090, 0.125, 0.035), .8), flat("leaf_c", (0.045, 0.085, 0.032), .8)]
res = lambda w, h: (int(w * scale), int(h * scale))
at = lambda z: (lambda x, y: float(z(np.array([[x]], float), np.array([[y]], float))[0, 0]))

if which == "hills_far":
    W, H = 1300.0, 1300.0 * 576 / 6144

    def z(x, y):
        s = 34 * ridged(x / 240 + 7, y / 190, 61, 7) + 46 * ridged(x / 110 + 9, y / 90, 71, 7) ** 1.7
        s *= np.clip((y + 60) / 130, 0.10, 1.0)
        for cx, cy, r, h in ((-380, 60, 190, 60), (60, 90, 240, 70), (430, 50, 170, 58)):     # long whale-backs
            d = np.sqrt((x - cx) ** 2 + ((y - cy) * 1.5) ** 2) / r
            s = np.maximum(s, h * np.clip(1.1 - d ** 1.5, 0, 1) ** .8 * (1 + .3 * (ridged(x / 34, y / 30, 15, 5) - .5)))
        return 78 * np.tanh(s / 78) * np.clip((y + 60) / 34, 0, 1) - 6
    heightfield("mtn", -660, 660, -60, 240, 1.5, z, terrain_mat(0.022, 0.03, 1.3, (.72, .86, .62)))
    tm = make_trees(4, 6, bark, leafs, 420, 0.62)
    Z, rnd, P = at(z), random.Random(4), []
    while len(P) < 7500:
        x, y = rnd.uniform(-650, 650), rnd.uniform(-55, 110)
        h = Z(x, y)
        if rnd.random() < 1.15 - h / 85:
            P.append(Vector((x, y, h - .4)))
    scatter(tm, P, .5, 1.25)
    ortho(sc, 0, H / 2 - 8, W, res(6144, 576), 4)
else:
    sd = {"hills_a": 310, "hills_b": 420}[which]
    W, H = 200.0, 200.0 * 480 / 4096

    def z(x, y):
        s = 5.5 * ridged(x / 26 + sd, y / 20, sd, 7) ** 1.4 + 9.5 * (0.5 + 0.5 * fbm(x / 38 + sd, y / 24, sd + 5, 6)) ** 1.5 + 1.4 * ridged(x / 7, y / 6, sd + 9, 5)
        s *= 0.45 + 1.0 * np.clip(0.5 + 1.1 * gnoise(x / 44 + sd, y * 0 + 1.7, sd + 2), 0, 1)
        return 12 * np.tanh(s / 12) * np.clip((y + 16) / 22, 0.0, 1.0) - 1.2
    heightfield("slope", -104, 104, -16, 26, 0.16, z, terrain_mat(0.16, 0.2, 1.2, (.74, .84, .62)))
    Z, rnd = at(z), random.Random(sd)
    tm = make_trees(7, 6.4, bark, leafs, 4200, 0.15, sd)
    bush = make_trees(4, 2.2, bark, leafs, 1300, 0.11, sd + 50)
    spot = lambda n, a, b, c, d: [Vector((x, y, Z(x, y) - .1)) for x, y in ((rnd.uniform(a, b), rnd.uniform(c, d)) for _ in range(n))]
    scatter(tm, spot(95, -99, 99, -13, 12), .6, 1.2, sd)
    scatter(bush, spot(420, -101, 101, -15, 14), .5, 1.3, sd)
    ortho(sc, 0, H / 2 - 2.0, W, res(4096, 480), 4)
render(sc, out)
