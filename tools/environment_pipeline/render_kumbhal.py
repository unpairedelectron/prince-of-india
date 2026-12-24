"""Backdrops for Kumbhalgarh: ridges standing out of a sea of cloud, and the
great wall going over them. Lit from behind on the right, so that the same
strips serve under the moon and at sunrise (the game tints them).

python -I render_kumbhal.py -- <kumbh_far|kumbh_wall> <out.png> [scale]
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

which, out = sys.argv[sys.argv.index("--") + 1:][:2]
scale = float(sys.argv[-1]) if len(sys.argv) > sys.argv.index("--") + 3 else 1.0
sc = reset(int(26 if scale > .5 else 10))
light(sc, sun=(1.0, 0.93, 0.84), energy=3.6, elev=26, azim=112, amb=(0.55, 0.62, 0.74), amb_e=0.80)
bark = flat("bark", (0.10, 0.07, 0.045))
leafs = [flat("leaf_a", (0.055, 0.095, 0.040), .8), flat("leaf_b", (0.080, 0.110, 0.045), .8), flat("leaf_c", (0.042, 0.075, 0.040), .8)]
res = lambda w, h: (int(w * scale), int(h * scale))
at = lambda z: (lambda x, y: float(z(np.array([[x]], float), np.array([[y]], float))[0, 0]))


def glow(name, c, e):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs[0].default_value = (*c, 1); em.inputs[1].default_value = e
    nt.links.new(em.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return m


if which == "kumbh_far":                                # ranks of ridges, each a little paler
    W, H = 1300.0, 1300.0 * 640 / 6144

    def z(x, y):
        s = 0
        for y0, h, f, sd in ((0, 46, 150, 21), (90, 74, 210, 33), (190, 104, 300, 57)):
            crest = h * (.34 + .95 * ridged(x / f + sd, y * 0 + 1.3, sd, 5) ** 1.5) * (1 + .22 * gnoise(x / 30 + sd, y / 36, sd + 3))
            s = np.maximum(s, crest * np.clip(1 - np.abs(y - y0) / 74, 0, 1) ** .85 + 6 * ridged(x / 30, y / 24, sd + 1, 6) * (np.abs(y - y0) < 74))
        return s - 8
    heightfield("mtn", -660, 660, -74, 262, 1.7, z, terrain_mat(0.022, 0.03, 1.0, (.62, .72, .62)))
    tm = make_trees(4, 6, bark, leafs, 380, 0.62)
    Z, rnd, P = at(z), random.Random(4), []
    while len(P) < 9000:
        x, y = rnd.uniform(-650, 650), rnd.uniform(-70, 210)
        P.append(Vector((x, y, Z(x, y) - .5)))
    scatter(tm, P, .5, 1.25)
    ortho(sc, 0, H / 2 - 8, W, res(6144, 640), 4)
else:                                                  # a nearer ridge, the wall going over its crest
    W, H = 300.0, 300.0 * 1080 / 5120
    path = lambda x: 9 * math.sin(x / 21.0) + 5 * math.sin(x / 9.0 + 1.0)            # how the wall wanders in depth

    def z(x, y):
        crest = 21 + 13 * np.sin(x / 47.0 + .6) + 7.5 * np.sin(x / 19.0 + 2.0) + 2.0 * gnoise(x / 6.0, x * 0 + 3, 9)
        p = 9 * np.sin(x / 21.0) + 5 * np.sin(x / 9.0 + 1.0)
        fall = np.clip(np.abs(y - p) - 3.0, 0, 80)
        s = crest - fall * (.62 + .16 * gnoise(x / 13, y / 13, 5)) + (2.6 * ridged(x / 12, y / 11, 71, 6) + 1.2 * fbm(x / 5, y / 5, 8, 5)) * np.clip(fall / 5, 0, 1)
        return np.maximum(s, -4) - 2
    heightfield("ridge", -154, 154, -52, 44, 0.24, z, terrain_mat(0.12, 0.16, 1.0, (.70, .76, .62)))
    Z, rnd = at(z), random.Random(12)
    stone = flat("fort_stone", (0.40, 0.31, 0.24), .95)
    dark = flat("dark", (0.02, 0.016, 0.018), 1.0)
    b, d = Builder(), Builder()
    fires = []
    xs = np.arange(-152, 152.1, 3.8)
    pts = [Vector((x, path(x), Z(x, path(x)) + 0.2)) for x in xs]
    for a, c in zip(pts, pts[1:]):
        b.wall(a, c, 3.9, 2.6, 1.15, 4.0)
    for i in range(3, len(pts), 7):                      # pot-shaped bastions stand out toward us
        p = pts[i] + Vector((0, -2.0, 0))
        r = 3.1 + .5 * (i % 3)
        b.lathe((p.x, p.y, p.z - 9), [(r * 1.62, 0), (r * 1.52, 4), (r * 1.34, 8), (r * 1.14, 11.2), (r * 1.10, 12.4), (r * 1.18, 12.6), (r * 1.18, 13.1), (r * 1.08, 13.2), (r * 1.08, 14.2), (0, 14.2)], 24)
        n = 14
        for k in range(n):
            t = 2 * math.pi * k / n
            b.merlon((p.x + r * math.cos(t), p.y + r * math.sin(t), p.z + 5.2), 1.05, 1.15, .5, t + math.pi / 2)
        fires.append(p + Vector((0, -r * .2, 6.3)))
    top = max(range(len(pts)), key=lambda i: pts[i].z)   # the palace on the highest point
    q = pts[top] + Vector((0, 7, 1.5))
    zt, win = b.palace((q.x, q.y, q.z), 26, 9, 3, 4.2)
    for sx in (-9, 0, 9):
        b.chhatri((q.x + sx * .8, q.y, zt), 1.5 if sx else 2.3)
    b.palace((q.x - 19, q.y + 2, q.z - 3), 13, 7, 2, 4.0); b.palace((q.x + 20, q.y + 2, q.z - 4), 15, 7, 2, 4.0)
    b.obj("fort", stone)
    lit, unlit = [], []
    for k, w_ in enumerate(win):
        (lit if (k * 7) % 5 in (0, 2) else unlit).append(w_)
    windows("lit", lit, glow("lamp", (1.0, .52, .16), 5.0)); windows("unlit", unlit, dark)
    f = Builder()
    for p in fires + [Vector((p.x, p.y - 1.4, p.z + 4.6)) for p in pts[1::9]]:
        f.lathe((p.x, p.y, p.z), [(0, -.42), (.34, -.1), (.26, .3), (0, .85)], 8)
    f.obj("fires", glow("fire", (1.0, .45, .10), 14.0))
    tm = make_trees(6, 5.2, bark, leafs, 2400, 0.17, 7)
    bush = make_trees(4, 2.0, bark, leafs, 900, 0.11, 50)
    P, B = [], []
    while len(P) < 620:
        x, y = rnd.uniform(-150, 150), rnd.uniform(-46, 30)
        if abs(y - path(x)) > 7.5: P.append(Vector((x, y, Z(x, y) - .2)))
    while len(B) < 1700:
        x, y = rnd.uniform(-151, 151), rnd.uniform(-48, 20)
        if abs(y - path(x)) > 5.5: B.append(Vector((x, y, Z(x, y) - .1)))
    scatter(tm, P, .5, 1.15, 3); scatter(bush, B, .5, 1.3, 3)
    ortho(sc, 0, H / 2 - 4.0, W, res(5120, 1080), 5)
render(sc, out)
