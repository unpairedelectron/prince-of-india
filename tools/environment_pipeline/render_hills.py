"""Backdrops for the Aravalli hills in the rains: steep wooded ridges under
cloud, lit softly from above with a little sun from the left (PNG strips).

python -I render_hills.py -- <nal_far|nal_a|nal_b> <out.png> [scale]
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

which, out = sys.argv[sys.argv.index("--") + 1:][:2]
scale = float(sys.argv[-1]) if len(sys.argv) > sys.argv.index("--") + 3 else 1.0
sc = reset(int(24 if scale > .5 else 10))
light(sc, sun=(1.0, 0.95, 0.80), energy=2.6, elev=48, azim=-50, amb=(0.52, 0.62, 0.68), amb_e=0.95)
bark = flat("bark", (0.09, 0.07, 0.05))
leafs = [flat("leaf_a", (0.050, 0.120, 0.028), .8), flat("leaf_b", (0.085, 0.155, 0.036), .8), flat("leaf_c", (0.034, 0.088, 0.030), .8), flat("leaf_d", (0.110, 0.165, 0.040), .8)]


def wood_tree(seed, h, leaves, leaf):
    """A forest tree: a tall stem and a deep, round crown built of leafy masses."""
    r = random.Random(seed); tv, tf = [], []; pts = [Vector((r.uniform(-.1, .1) * k, r.uniform(-.1, .1) * k, h * .16 * k)) for k in range(5)]
    for i, p in enumerate(pts):
        for j in range(6): a = j / 6 * 6.2832; q = h * .024 * (1.25 - .2 * i); tv.append(p + Vector((math.cos(a) * q, math.sin(a) * q, 0)))
    for i in range(4):
        for j in range(6): m = (j + 1) % 6; tf.append((i * 6 + j, i * 6 + m, (i + 1) * 6 + m, (i + 1) * 6 + j))
    top = pts[-1]; W = h * r.uniform(.24, .32); masses = []
    for k in range(13):
        a = k * 2.4; q = r.uniform(.2, 1) ** .6; z = r.uniform(-.42, .50)
        masses.append((top + Vector((math.cos(a) * W * q * (1 - .5 * max(0, z)), math.sin(a) * W * q * (1 - .5 * max(0, z)), h * z * .72)), h * r.uniform(.105, .165)))
    lv, lf = [], []
    for c, R in masses:
        for _ in range(leaves // len(masses)):
            u = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(.15, 1))).normalized() * R * r.random() ** .28; u.z *= .82
            p = c + u; n = (u.normalized() + Vector((r.gauss(0, .5), r.gauss(0, .5), r.gauss(.4, .5)))).normalized(); s = n.orthogonal().normalized() * leaf * r.uniform(.6, 1.25); q = n.cross(s) * .6; k = len(lv)
            lv += [p - s, p + q, p + s, p - q]; lf.append((k, k + 1, k + 2, k + 3))
    k = len(tv); me = bpy.data.meshes.new("wood%d" % seed); me.from_pydata([tuple(v) for v in tv + lv], [], tf + [tuple(a + k for a in f) for f in lf])
    me.materials.append(bark); me.materials.append(leafs[seed % len(leafs)]); me.polygons.foreach_set("material_index", [0] * len(tf) + [1] * len(lf)); me.update()
    return me


def green_ground(scale):
    """Turf and undergrowth everywhere, wet dark rock only where it is steep."""
    m = terrain_mat(scale, scale * 1.3, 1.0, (.62, .74, .60)); nt = m.node_tree
    for n in nt.nodes:
        if n.type == "VALTORGB" and abs(n.color_ramp.elements[0].position - .45) < .01: n.color_ramp.elements[0].position, n.color_ramp.elements[1].position = .10, .26
        if n.type == "MIX_RGB" and abs(n.inputs[2].default_value[0] - .105) < .01: n.inputs[2].default_value = (.070, .135, .034, 1)
        if n.type == "VALTORGB" and abs(n.color_ramp.elements[0].position - .55) < .01: n.color_ramp.elements[0].position, n.color_ramp.elements[1].position = .30, .62
    return m


res = lambda w, h: (int(w * scale), int(h * scale))


def spread(z, n, x0, x1, y0, y1, seed, sink):
    r = np.random.default_rng(seed); x, y = r.uniform(x0, x1, n), r.uniform(y0, y1, n); h = z(x, y)
    return [Vector((float(a), float(b), float(c) - sink)) for a, b, c in zip(x, y, h)]



if which == "nal_far":                                  # three ranks of steep ridges, one behind the other
    W, H = 900.0, 900.0 * 768 / 5120

    def z(x, y):
        s = 0
        for k, (y0, h, f, sd) in enumerate(((0, 34, 120, 31), (75, 60, 170, 47), (160, 86, 230, 59))):
            crest = h * (.50 + .75 * ridged(x / f + sd, y * 0 + 2.2, sd, 5) ** 1.3) * (1 + .25 * gnoise(x / 23 + sd, y / 30, sd + 3))
            s = np.maximum(s, crest * np.clip(1 - np.abs(y - y0) / 62, 0, 1) ** .9 + 5 * ridged(x / 26, y / 20, sd + 1, 5) * (np.abs(y - y0) < 62))
        return s - 7
    heightfield("mtn", -460, 460, -62, 215, 1.4, z, green_ground(0.03))
    scatter([wood_tree(k, 7.5, 420, .75) for k in range(6)], spread(z, 21000, -455, 455, -60, 175, 4, .8), .6, 1.3)
    ortho(sc, 0, H / 2 - 7, W, res(5120, 768), 4)
else:                                                   # the wood on the far side of the ravine, thick to the ground
    sd = {"nal_a": 510, "nal_b": 640}[which]
    W, H = 150.0, 150.0 * 768 / 4096

    def z(x, y):
        s = 7.5 * (0.5 + 0.5 * fbm(x / 30 + sd, y / 24, sd + 5, 5)) + 4.5 * ridged(x / 20 + sd, y / 17, sd, 6) ** 1.6 + np.clip(y, 0, 30) * .16
        return s * np.clip((y + 16) / 22, 0.0, 1.0) - 1.5
    heightfield("slope", -78, 78, -16, 34, 0.16, z, green_ground(0.16))
    scatter([wood_tree(sd + k, 9.0, 5200, .19) for k in range(8)], spread(z, 330, -76, 76, -11, 26, sd, .2), .62, 1.25, sd)
    scatter([wood_tree(sd + 20 + k, 2.6, 900, .12) for k in range(4)], spread(z, 900, -76, 76, -15.5, 22, sd + 1, .75), .6, 1.4, sd)
    ortho(sc, 0, H / 2 - 2.0, W, res(4096, 768), 4)
render(sc, out)
