"""Backdrops for Udaipur: the hills round the lake, and the white town above its
ghats. Lit from the left and behind, by a low sun.

python -I render_udai.py -- <udai_far|udai_city> <out.png> [scale]
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

which, out = sys.argv[sys.argv.index("--") + 1:][:2]
scale = float(sys.argv[-1]) if len(sys.argv) > sys.argv.index("--") + 3 else 1.0
sc = reset(int(28 if scale > .5 else 10))
light(sc, sun=(1.0, 0.80, 0.56), energy=4.4, elev=22, azim=-64, amb=(0.56, 0.58, 0.74), amb_e=0.85)
bark = flat("bark", (0.10, 0.07, 0.045))
leafs = [flat("leaf_a", (0.070, 0.110, 0.036), .8), flat("leaf_b", (0.105, 0.125, 0.042), .8), flat("leaf_c", (0.050, 0.085, 0.036), .8)]
res = lambda w, h: (int(w * scale), int(h * scale))
at = lambda z: (lambda x, y: float(z(np.array([[x]], float), np.array([[y]], float))[0, 0]))

if which == "udai_far":                                 # three ranks of low hills coming down to the water
    W, H = 1100.0, 1100.0 * 560 / 6144

    def z(x, y):
        s = 0
        for y0, h, f, sd in ((0, 26, 120, 11), (80, 50, 190, 27), (180, 82, 270, 63)):
            crest = h * (.46 + .30 * np.sin(x / f * 2.1 + sd) * np.sin(x / f * .83 + sd * 2) + .34 * ridged(x / f * .8 + sd, y * 0 + 2.1, sd, 4) + .10 * gnoise(x / 26 + sd, y / 30, sd + 3))
            s = np.maximum(s, crest * np.clip(1 - np.abs(y - y0) / 74, 0, 1) ** .8 + 4 * ridged(x / 26, y / 20, sd + 1, 6) * (np.abs(y - y0) < 74))
        return s - 5
    heightfield("hills", -560, 560, -74, 254, 1.5, z, terrain_mat(0.022, 0.03, 1.0, (.62, .68, .50)))
    tm = make_trees(4, 6, bark, leafs, 380, 0.62)
    Z, rnd, P = at(z), random.Random(4), []
    while len(P) < 9500:
        x, y = rnd.uniform(-550, 550), rnd.uniform(-70, 200)
        if Z(x, y) > .5: P.append(Vector((x, y, Z(x, y) - .4)))
    scatter(tm, P, .5, 1.2)
    b = Builder()                                       # a few white shrines and walls among the trees
    for x, y in ((-410, -40), (-262, -46), (-120, 24), (36, -44), (190, 30), (300, -42), (455, -38)):
        q = Z(x, y)
        b.box((x, y, q - 3), (7, 5, 7)); b.lathe((x, y, q + 4), [(2.6, 0), (2.5, 1.5), (1.2, 3.4), (0, 4.6)], 12); b.box((x + 8, y, q - 3), (8, 4, 5))
    b.obj("white", flat("lime", (.80, .76, .68), .95))
    ortho(sc, 0, H / 2 - 4, W, res(6144, 560), 4)
else:                                                   # the town: tier over tier of white houses, the palace on the ridge
    W, H = 210.0, 210.0 * 1180 / 5120
    hill = lambda x: 15.5 * math.exp(-((x - 18) / 62) ** 2) + 5.0 * math.exp(-((x + 52) / 30) ** 2)
    ground = lambda x, y: max(0.0, hill(x) * min(1, max(0, (y + 2) / 34)) - .2)
    Hx = lambda x: 15.5 * np.exp(-((x - 18) / 62) ** 2) + 5.0 * np.exp(-((x + 52) / 30) ** 2)
    heightfield("bank", -112, 112, -6, 60, .8, lambda x, y: Hx(x) * np.clip((y + 2) / 34, 0, 1) - .4 + .5 * gnoise(x / 6, y / 6, 4), terrain_mat(0.10, 0.12, .6, (.90, .82, .66)))
    rnd = random.Random(21)
    lime = [flat("lime_a", (.82, .78, .70), .95), flat("lime_b", (.74, .69, .60), .95), flat("lime_c", (.80, .70, .58), .95)]
    sand = flat("sand", (.46, .36, .27), .95)
    dark = flat("dark", (.045, .035, .040), 1.0)
    door = flat("door", (.05, .13, .15), .9)
    gold = flat("gilt", (.70, .46, .14), .5)
    bs = [Builder() for _ in lime]; s, g = Builder(), Builder()
    win, win2 = [], []
    for i in range(13):                                 # the ghats
        s.box((0, -7.5 + i * .55, -1.5), (216, .56, 1.5 + i * .22))

    def house(x, y, w, d, n, b):
        z0 = ground(x, y) + 1.0
        h = 3.1
        b.box((x, y, z0 - 9), (w, d, 9 + h * n))
        for k in range(n):
            s.box((x, y, z0 + h * (k + 1) - .16), (w + .5, d + .5, .16))
            m = max(2, int(w / 1.7))
            for i in range(m):
                if rnd.random() < .82:
                    (win if rnd.random() < .8 else win2).append(((x - w / 2 + (i + .5) * w / m, y - d / 2 - .02, z0 + h * k + .9), .62, 1.35, 0))
        t = z0 + h * n
        for sx in (-1, 1): b.box((x + sx * (w / 2 - .1), y, t), (.2, d, .55))
        b.box((x, y - d / 2 + .1, t), (w, .2, .55))
        if rnd.random() < .34: b.chhatri((x + rnd.uniform(-w / 4, w / 4), y, t), rnd.uniform(.85, 1.25), 6)
        elif rnd.random() < .4: b.box((x + rnd.uniform(-w / 5, w / 5), y + .6, t), (w * .4, d * .5, 2.3))

    for row in range(8):
        y = 1.0 + row * 4.4
        x = -100 + rnd.uniform(0, 5)
        while x < 104:
            w = rnd.uniform(4.6, 8.6)
            if ground(x + w / 2, y) > .3 + row * .5 or row < 2:
                if rnd.random() < .93: house(x + w / 2, y, w, 4.4, rnd.choice([1, 2, 2, 3]) if row else rnd.choice([1, 2, 2]), rnd.choice(bs))
            x += w + rnd.uniform(-.1, 1.0)
    for x, r in ((-82, 1.4), (-60, 1.8), (-31, 1.5), (-6, 2.1), (22, 1.6), (47, 2.0), (70, 1.5), (93, 1.7)):   # pavilions on the ghats
        bs[0].box((x, -3.6, -1), (r * 2.9, r * 2.9, 3.6)); bs[0].chhatri((x, -3.6, 2.6), r)
    for x, y, h in ((-46, 6, 9), (6, 10, 11), (62, 7, 10)):                                                  # temple towers
        z0 = ground(x, y) + 1
        bs[1].box((x, y, z0 - 5), (5, 5, 9)); bs[1].lathe((x, y, z0 + 4), [(2.5, 0), (2.5, h * .2), (2.2, h * .5), (1.5, h * .8), (.8, h * .95), (1.1, h), (.3, h * 1.06), (0, h * 1.18)], 16)
    z0 = ground(20, 30) + 1.5                             # the palace of Udai Singh's time: two storeys and corner pavilions, no more
    for x, w, n, y in ((20, 38, 3, 33), (-6, 16, 2, 31), (46, 18, 2, 31)):
        t, dk = bs[0].palace((x, y, z0 - (0 if n == 3 else 1.5)), w, 9, n, 4.4)
        win += dk
        for k in ((-.42, -.21, 0, .21, .42) if n == 3 else (-.36, .36)): bs[0].chhatri((x + k * w * .74, y - 1, t), 1.5 if k else 2.3)
    for i, b in enumerate(bs): b.obj("town%d" % i, lime[i])
    s.obj("sills", sand); windows("win", win, dark); windows("doors", win2, door)
    tm = make_trees(6, 6.5, bark, leafs, 2600, 0.20, 7)
    P = [Vector((rnd.uniform(-104, 104), y, 0)) for y in [rnd.choice([-1, 3, 8, 12.8, 17, 21.6, 26, 36, 42]) + rnd.uniform(-.8, .8) for _ in range(150)]]
    scatter(tm, [Vector((p.x, p.y, ground(p.x, p.y) + .6)) for p in P], .55, 1.15, 3)
    ortho(sc, 0, H / 2 - 1.2, W, res(5120, 1180), 5)
render(sc, out)
