"""The hidden camp in the Aravalli hills, a kit of parts in the manner of build_fort.py.
chest, chest_shut    a wooden chest bound with iron, open and heaped with coin; and one still shut
bags                 bags of coin, one of them spilled
chakki               a hand mill of two stones with flour round it
lean                 a shelter of branches under teak leaves, 4 m wide, open toward -y
hearth               three stones, a small fire's wood, and the iron plate bread is baked on
bedroll              grass, a rolled blanket, a folded one

python -I build_camp.py -- <out dir> [part ...]
Drawn from the general kind of thing, not from any one example.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_chavand import *
import build_fort as F

R = random.Random(1578)


def coin(b, x, y_, z, r=.034):
    a, t = R.uniform(0, TAU), R.uniform(-.55, .55)
    u = Vector((math.cos(a), math.sin(a), t)).normalized(); w = Vector((-math.sin(a), math.cos(a), R.uniform(-.3, .3))).normalized()
    n = 7
    v = [tuple(Vector((x, y_, z)) + u * math.cos(TAU * i / n) * r + w * math.sin(TAU * i / n) * r) for i in range(n)]
    b.add(v, [tuple(range(n)), tuple(range(n - 1, -1, -1))])


def heap(p, x0, x1, y0, y1, z, h, n):
    """A mound of coin: a rounded body, and loose pieces lying all over it."""
    nx, ny = 14, 8
    top = lambda s, t: z + h * (math.sin(math.pi * min(1, max(0, s))) ** .6) * (math.sin(math.pi * min(1, max(0, t))) ** .6)
    v = [(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, top(i / nx, j / ny) + R.uniform(-.008, .008)) for j in range(ny + 1) for i in range(nx + 1)]
    p.gold.add(v, [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)])
    for _ in range(n):
        s, t = R.uniform(.04, .96), R.uniform(.04, .96)
        coin(p.gold, x0 + (x1 - x0) * s, y0 + (y1 - y0) * t, top(s, t) + .012)


def box_(p, w, d, h, lid):
    for x0, x1, y0, y1 in ((-w, w, -d, -d + .05), (-w, w, d - .05, d), (-w, -w + .05, -d, d), (w - .05, w, -d, d)):
        slab(p.wood, x0, x1, y0, y1, .05, h)
    slab(p.wood, -w, w, -d, d, .03, .09)
    for x in (-w * .62, w * .62):
        slab(p.iron, x - .035, x + .035, -d - .012, -d, .03, h); slab(p.iron, x - .035, x + .035, d, d + .012, .03, h)
        for z in (.12, h * .5, h - .06): p.gold.box((x, -d - .016, z), (.03, .02, .03))
    for s in (-1, 1):
        for y_ in (-d, d): slab(p.iron, s * w - .03, s * w + .03, y_ - .03, y_ + .03, .02, h + .004)
        tube(p.iron, (s * (w + .03), -.09, h * .55), (s * (w + .03), .09, h * .55), .014, .014, 6)
    slab(p.gold, -.07, .07, -d - .024, -d, h - .17, h - .02)
    n = 10; v = []                                                    # a barrel lid, shut or thrown back on its hinge
    for i in range(n + 1):
        a = math.pi * i / n
        for x in (-w - .015, w + .015):
            y_, z = -math.cos(a) * (d + .015), math.sin(a) * d * .62
            if lid:                                                   # turned about the back edge
                c, s_ = math.cos(1.95), math.sin(1.95); yy = y_ - d
                y_, z = d + yy * c + z * s_, -yy * s_ + z * c
            v.append((x, y_, h + z))
    f = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(n)]
    p.wood.add(v, f); p.wood.add(v, [tuple(range(0, 2 * n + 2, 2)), tuple(range(2 * n + 1, 0, -2))])
    if lid: p.dark.add([v[0], v[1], v[2 * n + 1], v[2 * n]], [(0, 1, 2, 3)])
    for k in (-w * .62, w * .62):
        q = []
        for i in range(n + 1):
            x_, y_, z = v[i * 2]; c = Vector((0, d if lid else 0, h)); o = (Vector((0, y_, z)) - c) * 1.02 + c
            q += [(k - .035, o.y, o.z), (k + .035, o.y, o.z)]
        p.iron.add(q, f)


def chest():
    p = Part()
    box_(p, .52, .32, .46, True)
    heap(p, -.46, .46, -.26, .26, .40, .17, 210)
    for i in range(3):                                                # strings of pearls over the edge
        x = -.24 + i * .22
        for k in range(11):
            t = k / 10; z = .53 - .30 * t ** 1.6; y_ = -.20 - .15 * min(1, t * 2.2)
            p.lime.lathe((x + .05 * math.sin(k * .8), y_, z - .012), [(.0, 0), (.013, .012), (0, .026)], 6)
    p.gold.lathe((.23, .05, .53), [(.05, 0), (.03, .03), (.02, .08), (.08, .13), (.10, .21), (.085, .21), (.06, .14), (0, .12)], 12)
    p.madder.lathe((-.26, -.02, .56), [(0, 0), (.032, .025), (.018, .055), (0, .060)], 6); p.neel.lathe((-.10, .08, .57), [(0, 0), (.030, .022), (.016, .050), (0, .055)], 6)
    for _ in range(26): coin(p.gold, R.uniform(-.7, .7), -.36 - abs(R.gauss(0, .17)), .014 + R.uniform(0, .012))
    return p


def chest_shut():
    p = Part(); box_(p, .50, .31, .44, False)
    tube(p.rope, (-.18, -.335, .02), (-.18, -.335, .45), .014, .014, 5); tube(p.rope, (.18, -.335, .02), (.18, -.335, .45), .014, .014, 5)
    return p


def soft(prof, k=4):
    """A profile rounded off between its points."""
    q = []
    P = [prof[0]] + list(prof) + [prof[-1]]
    for i in range(1, len(P) - 2):
        for j in range(k):
            t = j / k; a, b, c, d = P[i - 1], P[i], P[i + 1], P[i + 2]
            q.append(tuple(.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
    return q + [prof[-1]]


def bags():
    p = Part()
    for x, y_, s in ((-.32, .05, 1.0), (.06, .16, 1.08), (-.08, -.22, .86)):
        p.jute.lathe((x, y_, 0), soft([(.12 * s, 0), (.20 * s, .05 * s), (.215 * s, .15 * s), (.15 * s, .27 * s), (.045 * s, .33 * s), (.085 * s, .40 * s), (.05 * s, .41 * s)]), 22)
        tube(p.madder, (x, y_, .315 * s), (x, y_, .345 * s), .055 * s, .055 * s, 10)
    v, f = [], []                                                     # one lies on its side with its mouth open
    n, prof = 20, soft([(.05, 0), (.17, .05), (.19, .17), (.13, .30), (.10, .34)])
    for r_, a in prof:
        for i in range(n):
            t = TAU * i / n; v.append((.36 + a, -.10 + math.cos(t) * r_, .16 + math.sin(t) * r_ * .86))
    for j in range(len(prof) - 1):
        for i in range(n): f.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    p.jute.add(v, f + [tuple(range(n - 1, -1, -1))])
    heap(p, .62, 1.02, -.28, .10, .0, .10, 46)
    for _ in range(16): coin(p.gold, .85 + R.gauss(0, .17), -.10 + R.gauss(0, .15), .012)
    return p


def chakki():
    p = Part()
    p.canvas.lathe((0, 0, .0), [(.72, 0), (.70, .016), (.0, .018)], 20)
    p.stone.lathe((0, 0, .015), [(.33, 0), (.34, .10), (.33, .11)], 20)
    p.lime.lathe((0, 0, .015), [(.44, 0), (.38, .035), (.33, .05)], 20)       # flour
    p.stone.lathe((0, 0, .13), [(.31, 0), (.32, .09), (.29, .115), (.07, .115), (.05, .08), (0, .08)], 20)
    tube(p.wood, (.23, 0, .22), (.235, .01, .47), .022, .018, 7)
    p.clay.lathe((.62, .30, 0), [(.09, 0), (.16, .07), (.17, .13), (.155, .13), (.13, .06), (0, .05)], 14)
    p.haldi.lathe((.62, .30, .05), [(.14, 0), (.07, .07), (0, .09)], 12)
    return p


def lean():
    """Two forked posts, a ridge pole, and boughs laid down to the ground behind."""
    p = Part()
    for x in (-1.9, 1.9):
        tube(p.bark, (x, -.9, -.4), (x * .98, -.86, 2.05), .075, .060, 8)
        for s in (-1, 1): tube(p.bark, (x * .98, -.86, 2.0), (x * .98 + s * .10, -.86, 2.24), .045, .03, 6)
    tube(p.bark, (-2.3, -.86, 2.10), (2.3, -.86, 2.14), .06, .05, 8)
    for i in range(9): 
        x = -2.1 + i * .52
        tube(p.bamboo, (x + R.uniform(-.06, .06), -1.15, 2.26), (x + R.uniform(-.1, .1), 1.75, -.05), .032, .026, 6)
    for row in range(9):                                              # leaves in courses, each lapped over the one below
        t0 = row / 9
        y0, z0 = 1.85 - 3.15 * t0, .0 + 2.36 * t0
        for i in range(17):
            x = -2.35 + i * .29 + R.uniform(-.05, .05); w = R.uniform(.17, .23); l = R.uniform(.50, .62)
            a = R.uniform(-.25, .25); dy, dz = .80, -.60
            cx, cy, cz = x, y0 - .10, z0 + .16 + R.uniform(-.02, .05)
            q = [(cx - w, cy, cz), (cx + w, cy, cz + .01), (cx + w * .92 + a * l, cy + dy * l * .6, cz + dz * l * .55 + .05), (cx + a * l * 1.5, cy + dy * l, cz + dz * l), (cx - w * .92 + a * l, cy + dy * l * .6, cz + dz * l * .55 + .05)]
            (p.thatch if R.random() < .5 else p.cloth).add(q, [(0, 1, 2, 3, 4), (4, 3, 2, 1, 0)])
    p.jute.add([(-2.2, 1.62, .0), (2.2, 1.62, .0), (2.2, -1.02, 2.10), (-2.2, -1.02, 2.10)], [(0, 1, 2, 3), (3, 2, 1, 0)])
    p.thatch.lathe((0, .1, -.02), [(1.75, 0), (1.55, .10), (0, .13)], 18)       # grass to lie on
    return p


def hearth():
    p = Part()
    for i in range(3):
        a = TAU * i / 3 + .5
        rock(p, (math.cos(a) * .27, math.sin(a) * .27, .07), R.uniform(.12, .15), "trim")
    for i in range(5):
        a = TAU * i / 5
        tube(p.bark, (math.cos(a) * .42, math.sin(a) * .42, .04), (math.cos(a) * .05, math.sin(a) * .05, .11), .030, .024, 6)
    p.iron.lathe((0, 0, .20), [(0, 0), (.22, .008), (.26, .035), (.245, .035), (.0, .016)], 18)
    p.lime.lathe((.02, -.02, .222), [(.14, 0), (.135, .012), (0, .014)], 14)      # a flat bread on it
    for k in range(4): p.haldi.lathe((.62, .06, .03 + k * .018), [(.15, 0), (.145, .014), (0, .016)], 14)
    p.clay.lathe((.62, .06, 0), [(.12, 0), (.20, .025), (.19, .03), (0, .03)], 14)
    p.dark.lathe((0, 0, .012), [(.34, 0), (0, .02)], 14)
    return p


def bedroll():
    p = Part()
    p.thatch.lathe((0, 0, -.02), [(.95, 0), (.80, .09), (0, .12)], 14)
    tube(p.neel, (-.62, -.05, .24), (-.62, .55, .24), .14, .14, 12); tube(p.lime, (-.62, .10, .24), (-.62, .14, .24), .146, .146, 12); tube(p.lime, (-.62, .38, .24), (-.62, .42, .24), .146, .146, 12)
    slab(p.madder, -.35, .65, -.25, .35, .10, .15); slab(p.haldi, -.35, .65, -.25, -.19, .15, .155)
    return p


PARTS = {"chest": chest, "chest_shut": chest_shut, "bags": bags, "chakki": chakki, "lean": lean, "hearth": hearth, "bedroll": bedroll}
F.LEAST.update(chest=.45, bags=.45, lean=.70, hearth=.4, chakki=.4, bedroll=.4)
F.UVS.update(mud=2.0, canvas=1.4, clay=2.0, thatch=.8, bark=.9, bamboo=.7, jute=.8)
if __name__ == "__main__":
    for n in (F.only or PARTS):
        R.seed(n)
        finish(n, PARTS[n]())
