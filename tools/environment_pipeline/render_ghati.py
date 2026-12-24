"""The walls of the pass of Haldighati: steep yellow hillsides with tilted ribs
of rock, low round dhok trees and clumps of thor (PNG strips, mirrored to tile).

python -I render_ghati.py -- <ghati_a|ghati_b|ghati_mid> <out.png> [scale]
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

which, out = sys.argv[sys.argv.index("--") + 1:][:2]
scale = float(sys.argv[-1]) if len(sys.argv) > sys.argv.index("--") + 3 else 1.0
sc = reset(int(30 if scale > .6 else 14))
light(sc, sun=(1.0, 0.83, 0.58), energy=4.8, elev=23, azim=-62, amb=(0.44, 0.47, 0.62), amb_e=0.55)
bark = flat("bark", (0.10, 0.07, 0.045))
leafs = [flat("leaf_a", (0.105, 0.125, 0.032), .8), flat("leaf_b", (0.145, 0.140, 0.040), .8), flat("leaf_c", (0.075, 0.100, 0.030), .8), flat("leaf_d", (0.185, 0.150, 0.045), .8)]
flesh = [flat("thor_a", (0.085, 0.120, 0.045), .7), flat("thor_b", (0.115, 0.135, 0.050), .7)]
EARTH = (1.14, 1.08, 0.66)
res = lambda w, h: (int(w * scale), int(h * scale))


def dhok(seed, h, leaves, leaf):
    """Anogeissus: several thin crooked stems, a round crown that hangs over to near the ground."""
    r = random.Random(seed); tv, tf, lv, lf = [], [], [], []; tops = []
    for s in range(r.randint(2, 4)):
        a = r.uniform(0, 6.28); lean = r.uniform(.08, .30); p = Vector((0, 0, -.2)); prev = None
        for k in range(5):
            q = h * .020 * (1.25 - .2 * k); ring = len(tv)
            for j in range(5): b = j / 5 * 6.2832; tv.append(p + Vector((math.cos(b) * q, math.sin(b) * q, 0)))
            if prev is not None:
                for j in range(5): m = (j + 1) % 5; tf.append((prev + j, prev + m, ring + m, ring + j))
            prev = ring; p = p + Vector((math.cos(a) * lean * h * .2, math.sin(a) * lean * h * .2, h * .13)) + Vector((r.gauss(0, 1), r.gauss(0, 1), 0)) * h * .014
        tops.append(p)
    cen = sum(tops, Vector()) / len(tops); W = h * r.uniform(.40, .52); masses = [(cen + Vector((0, 0, h * .10)), h * .26)]
    for k in range(11):
        a = k * 2.4 + r.uniform(-.3, .3); q = r.uniform(.45, 1.0); z = .34 * (1 - q ** 2) - .22 * q + r.uniform(-.05, .05)
        masses.append((cen + Vector((math.cos(a) * W * q, math.sin(a) * W * q, h * z)), h * r.uniform(.13, .19)))
    for c, R in masses:
        for _ in range(leaves // len(masses)):
            u = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(.1, 1))).normalized() * R * r.random() ** .3; u.z *= .85
            p = c + u; n = (u.normalized() + Vector((r.gauss(0, .5), r.gauss(0, .5), r.gauss(.4, .5)))).normalized(); s = n.orthogonal().normalized() * leaf * r.uniform(.6, 1.25); q = n.cross(s) * .55; k = len(lv)
            lv += [p - s, p + q, p + s, p - q]; lf.append((k, k + 1, k + 2, k + 3))
    k = len(tv); me = bpy.data.meshes.new("dhok%d" % seed); me.from_pydata([tuple(v) for v in tv + lv], [], tf + [tuple(a + k for a in f) for f in lf])
    me.materials.append(bark); me.materials.append(leafs[seed % len(leafs)]); me.polygons.foreach_set("material_index", [0] * len(tf) + [1] * len(lf)); me.update()
    return me


def thor(seed, h):
    """Euphorbia caducifolia: a cushion of upright fleshy stems."""
    r = random.Random(seed); V, F = [], []
    for s in range(34):
        a = r.uniform(0, 6.28); d = r.random() ** .6 * h * .55; L = h * r.uniform(.6, 1.0) * (1 - .45 * (d / (h * .55)) ** 2); q = h * .035
        p = Vector((math.cos(a) * d, math.sin(a) * d, -.1)); o = Vector((math.cos(a) * d * .35, math.sin(a) * d * .35, 0)); prev = None
        for k in range(5):
            t = k / 4; c = p + o * (t ** .7) + Vector((0, 0, L * t)); rr = q * (1.0 if k < 4 else .35); ring = len(V)
            for j in range(5): b = j / 5 * 6.2832; V.append(c + Vector((math.cos(b) * rr, math.sin(b) * rr, 0)))
            if prev is not None:
                for j in range(5): m = (j + 1) % 5; F.append((prev + j, prev + m, ring + m, ring + j))
            prev = ring
    me = bpy.data.meshes.new("thor%d" % seed); me.from_pydata([tuple(v) for v in V], [], F); me.materials.append(flesh[seed % 2]); me.update()
    return me


def spread(z, n, x0, x1, y0, y1, seed, sink, keep=lambda x, y, h: True):
    r = np.random.default_rng(seed); x, y = r.uniform(x0, x1, n), r.uniform(y0, y1, n); h = z(x, y)
    return [Vector((float(a), float(b), float(c) - sink)) for a, b, c in zip(x, y, h) if keep(a, b, c)]


if which == "ghati_mid":                                # ranks of bare ridges behind the pass
    W, H = 760.0, 760.0 * 640 / 6144

    def z(x, y):
        s = 0
        for k, (y0, h, f, sd) in enumerate(((0, 13, 105, 71), (70, 22, 150, 87), (150, 33, 210, 99))):
            crest = h * (.38 + .85 * ridged(x / f + sd, y * 0 + 2.2, sd, 5) ** 1.4) * (1 + .22 * gnoise(x / 23 + sd, y / 30, sd + 3))
            s = np.maximum(s, crest * np.clip(1 - np.abs(y - y0) / 60, 0, 1) ** .85 + 6 * ridged(x / 24, y / 18, sd + 1, 6) ** 1.5 * (np.abs(y - y0) < 60))
        return s - 6
    heightfield("mtn", -390, 390, -60, 205, 1.1, z, terrain_mat(0.035, 0.045, 0.7, EARTH))
    scatter([dhok(k, 3.4, 220, .36) for k in range(6)], spread(z, 5200, -385, 385, -58, 170, 4, .5), .5, 1.2)
    ortho(sc, 0, H / 2 - 7, W, res(6144, 640), 4)
else:
    sd = {"ghati_a": 910, "ghati_b": 1040}[which]
    W, H = 200.0, 200.0 * 640 / 4096

    def z(x, y):
        # spurs come down to the road; between them the pass opens and one sees far
        open_ = np.clip(0.5 + 1.25 * gnoise(x / 46 + sd, y * 0 + 1.7, sd + 2), 0, 1)
        s = np.clip((100 - np.abs(x)) / 24, 0, 1) ** .8 * (4.5 + 16.5 * open_ ** 1.2) * np.clip((y + 15) / 26, 0, 1) ** .85
        dip = x * .62 + y * .9                              # the beds stand on edge and lean one way
        rib = np.clip(np.abs(((dip + 5 * gnoise(x / 13, y / 11, sd)) / 6.5) % 1 - .5) * 2 - .55, 0, 1) / .45
        s = s + 2.6 * rib * np.clip(s / 7, 0, 1) + 2.4 * ridged(x / 8, y / 7, sd + 9, 6) ** 1.4 * np.clip(s / 5, .2, 1)
        return s * np.clip((y + 16) / 8, 0.0, 1.0) - 1.2
    heightfield("slope", -104, 104, -16, 30, 0.15, z, terrain_mat(0.15, 0.2, 0.42, EARTH))
    low = lambda x, y, h: h < 17
    scatter([dhok(sd + k, 4.4, 2600, .13) for k in range(7)], spread(z, 250, -101, 101, -14, 16, sd, .15, low), .55, 1.2, sd)
    scatter([dhok(sd + 40 + k, 1.7, 700, .09) for k in range(4)], spread(z, 520, -101, 101, -15.5, 18, sd + 1, .3), .5, 1.3, sd)
    scatter([thor(sd + k, 1.9) for k in range(5)], spread(z, 260, -101, 101, -15.5, 14, sd + 2, .1), .6, 1.3, sd)
    ortho(sc, 0, H / 2 - 2.0, W, res(4096, 640), 4)
render(sc, out)
