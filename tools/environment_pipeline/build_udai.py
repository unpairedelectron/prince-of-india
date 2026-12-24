"""Udaipur as a kit of parts, in the manner of build_fort.py: lime-washed walls,
sandstone sills and steps, painted doors.
nao, naya, oar           a broad lake boat (13 m), a smaller one (9 m), its steering oar
chain, post              what bars the landing
ghat, landing, kiosk     the steps down to the water, and pavilions on them
shrine                   a small white temple by the water
house_a, _b, _c          the town, from the lake
stair, down              outer stairs up to the roofs and down from them
roof_14, _10, _8         flat roofs, with the front of the house below
frame, pots, cot, line   an awning's posts; what stands about on roofs; cloth drying
court, dwar, baradari    the palace court, its gate, an open hall
jrail, pool, diya        a pierced parapet, a lotus pool, a clay lamp

python -I build_udai.py -- <out dir> [part ...]
What is drawn is a type, not a survey: a lime-washed Rajput town of the period.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_kumbhal import *
import build_fort as F

R = random.Random(1559)


class Lime(Part):
    """The same shapes, lime-washed instead of bare stone."""
    def __getattr__(self, k):
        k = {"stone": "lime"}.get(k, k)
        return self.b.setdefault(k, Builder())


# ---------------------------------------------------------------- boats
def hull(p, L, y0, y1, deck, sheer=.8, low=-.45, ribs=9):
    """A plank boat along x. y0 is its near side, y1 its far side."""
    c, w = (y0 + y1) / 2, (y1 - y0) / 2
    half = lambda t: w * max(.0, 1 - abs(t) ** 3.4) ** .55
    top = lambda t: deck + .30 + sheer * abs(t) ** 3.0
    n = 28
    ts = [-1 + 2 * i / n for i in range(n + 1)]
    rows = 6
    for s in (-1, 1):
        for j in range(rows):                                        # strakes, each lapping the one below
            v = []
            for t in ts:
                x = t * L / 2 * (1.0 + .02 * j / rows)
                for q in (j / rows, (j + 1) / rows):
                    flare = .72 + .28 * math.sin(q * math.pi / 2)
                    z = low + .55 * abs(t) ** 4 + (top(t) - low - .55 * abs(t) ** 4) * q
                    v.append((x, c + s * (half(t) * flare + .018 * (rows - j) * (q == j / rows)), z))
            p.wood.add(v, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) if s < 0 else (i * 2 + 1, i * 2 + 3, i * 2 + 2, i * 2) for i in range(n)])
        for k in range(n):                                           # the gunwale
            a, b = ts[k], ts[k + 1]
            tube(p.bark, (a * L / 2 * 1.02, c + s * half(a), top(a)), (b * L / 2 * 1.02, c + s * half(b), top(b)), .075, .075, 6)
        for k in range(ribs):
            t = -.78 + 1.56 * k / (ribs - 1)
            slab(p.bark, t * L / 2 - .05, t * L / 2 + .05, *sorted((c + s * half(t) * .99, c + s * (half(t) - .10))), deck, top(t))
    x = -L / 2 * .93
    while x < L / 2 * .93:                                           # deck planks lie across
        d = R.uniform(.26, .40)
        t = (x + d / 2) / (L / 2)
        h = half(t) * .985
        dz = R.uniform(-.012, .0)
        p.wood.add([(x + .008, c - h, deck + dz), (x + d - .008, c - h, deck + dz), (x + d - .008, c + h, deck + dz), (x + .008, c + h, deck + dz)], [(0, 1, 2, 3)])
        x += d
    p.dark.add([(-L / 2 * .9, c - w * .9, deck - .03), (L / 2 * .9, c - w * .9, deck - .03), (L / 2 * .9, c + w * .9, deck - .03), (-L / 2 * .9, c + w * .9, deck - .03)], [(0, 1, 2, 3)])
    return c, half, top


def curl(p, m, x, y_, z, s, r, w=.13):
    """The carved head of a stem post: it rises and rolls inward."""
    pts = [(x, y_, z - .9), (x + s * .18, y_, z - .2)]
    for i in range(15):
        a = -.3 + i * .44
        q = r * (1 - i / 17)
        pts.append((x + s * .18 - s * r + s * math.cos(a) * q, y_, z + .1 + math.sin(a) * q))
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        k = 1 - i / len(pts) * .62
        tube(getattr(p, m), a, b, w * k, w * k * .97, 8)


def nao():
    p = Part()
    c, half, top = hull(p, 13.0, -1.75, 2.95, .9, .95)
    for s in (-1, 1):
        curl(p, "gold" if s > 0 else "wood", s * 6.55, c, 2.35, s, .34)
    for i in range(6):                                               # the crew's shields hang along the side
        x = -4.2 + i * 1.65
        t = x / 6.5
        y_, z = c - half(t) - .10, top(t) - .18
        n = 16
        v = [(x, y_ - .10, z)] + [(x + r_ * math.cos(TAU * k / n), y_ - d, z + r_ * math.sin(TAU * k / n)) for r_, d in ((.15, .085), (.29, .02)) for k in range(n)]
        (p.madder if i % 2 else p.bark).add(v, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)] + [(1 + k, 1 + n + k, 1 + n + (k + 1) % n, 1 + (k + 1) % n) for k in range(n)])
        for k in range(4):
            a = TAU * (k + .5) / 4
            tube(p.gold, (x + .15 * math.cos(a), y_ - .08, z + .15 * math.sin(a)), (x + .15 * math.cos(a), y_ - .12, z + .15 * math.sin(a)), .035, .02, 6)
    for x in (-5.0, -2.6):                                           # a small awning over the stern, behind the lane
        for y_ in (1.05, 2.5):
            tube(p.wood, (x, y_, .9), (x, y_, 3.15 - (y_ - 1.05) * .14), .05, .045, 8)
    v, n = [], 12
    for i in range(n + 1):
        u = i / n
        x = -5.45 + 3.3 * u
        sag = .13 * math.sin(u * math.pi * 1.0) - .10 * (abs(u - .5) > .36)
        for q in (0, .33, .66, 1):
            v.append((x, .80 + 1.95 * q, 3.24 - .30 * q - sag * (.4 + .6 * math.sin(q * math.pi))))
    p.madder.add(v, [(i * 4 + j, i * 4 + 4 + j, i * 4 + 5 + j, i * 4 + 1 + j) for i in range(n) for j in range(3)])
    v = []                                                           # its scalloped hem
    for i in range(41):
        x = -5.45 + 3.3 * i / 40
        v += [(x, .80, 3.25), (x, .79, 3.05 - .07 * abs(math.sin(i / 40 * math.pi * 10)))]
    p.haldi.add(v, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(40)])
    slab(p.wood, -4.9, -2.7, 1.5, 2.3, .9, 1.32)
    p.jute.box((3.9, 2.05, .9), (.95, .7, .5), .2, .8); p.jute.box((4.6, 1.75, .9), (.8, .6, .42), -.3, .8)
    p.rope.lathe((2.6, 2.3, .9), [(.42, 0), (.44, .08), (.40, .16), (.30, .17), (.27, .02)], 14)
    return p


def naya():
    p = Part()
    c, half, top = hull(p, 9.4, -1.7, 2.6, .9, .55, -.4, 7)
    for s in (-1, 1):
        tube(p.bark, (s * 4.72, c, .3), (s * 4.90, c, 2.02), .13, .10, 8)
        tube(p.iron, (s * 4.90, c, 1.80), (s * 4.90, c, 1.92), .14, .14, 8)
    slab(p.bark, -.4, .4, 2.0, 2.4, .9, 1.05)
    tube(p.bark, (0, 2.2, .9), (0, 2.2, 4.2), .07, .045, 8)           # a short mast for the pennon
    p.jute.box((-2.3, 1.95, .9), (.8, .6, .45), .1, .8)
    p.clay.lathe((2.2, 2.0, .9), [(.10, 0), (.25, .10), (.30, .28), (.22, .46), (.12, .52), (.16, .60), (.13, .60)], 14)
    return p


def oar():
    """About its pivot, blade toward -x."""
    p = Part()
    tube(p.wood, (-3.0, 0, 0), (1.9, 0, 0), .05, .04, 8)
    slab(p.wood, -4.3, -2.9, -.03, .03, -.20, .20)
    return p


def chain():
    """3 m between two boats, sagging."""
    p = Part()
    n = 17
    for i in range(n):
        u = i / (n - 1); x = -1.55 + 3.1 * u; z = -.62 * math.sin(u * math.pi)
        for s in (-1, 1):
            if i % 2: tube(p.iron, (x - .11, s * .055, z), (x + .11, s * .055, z), .024, .024, 5)
            else: tube(p.iron, (x - .11, 0, z + s * .055), (x + .11, 0, z + s * .055), .024, .024, 5)
    return p


def post():
    """The mooring post the chain is made fast to."""
    p = Part()
    tube(p.bark, (0, 0, -1), (.05, 0, 1.25), .19, .16, 10)
    p.iron.lathe((.03, 0, .72), [(.21, 0), (.23, .05), (.21, .10)], 12); p.iron.lathe((.04, 0, .92), [(.21, 0), (.23, .05), (.21, .10)], 12)
    p.rope.lathe((.02, 0, .30), [(.19, 0), (.25, .05), (.19, .1), (.25, .15), (.19, .2), (.25, .25), (.18, .3)], 12)
    return p


# ---------------------------------------------------------------- the water front
BACK, EDGE = 13.0, -2.9


def quay(p, x0, x1, z0, z1):
    """The ghat's side toward the lake: big blocks, weed and damp at the foot."""
    n = max(1, round((x1 - x0) / 2))
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        za, zb = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n
        p.stone.add([(a, EDGE - .5, -9), (b, EDGE - .5, -9), (b, EDGE - .10, zb - .02), (a, EDGE - .10, za - .02)], [(0, 1, 2, 3)])


def ghat():
    p = Part()
    N, rise = 12, 2.4
    for i in range(N):
        x = -4 + 8 * i / N
        z = rise * (i + 1) / N
        slab(p.stone, x, x + 8 / N + .02, EDGE, BACK, z - .32, z)
        y_ = EDGE - .05
        while y_ < BACK - .05:                                       # the nosing: long worn stones, no two alike
            d = min(R.uniform(1.0, 2.2), BACK - y_)
            slab(p.trim, x - .05 + R.uniform(-.02, .02), x + .24, y_ + .012, y_ + d - .012, z - .10, z + R.uniform(.0, .018))
            y_ += d
    quay(p, -4, 4, 0, rise)
    slab(p.stone, -4, 4, BACK, BACK + .5, -2, 1.0)
    return p


def landing():
    p = Part()
    flags(p, -4, 4, 0, EDGE, BACK)
    slab(p.trim, -4, 4, EDGE - .12, EDGE + .30, -.28, .035)
    quay(p, -4, 4, 0, 0)
    q = arch(.7, 1.7, 5, 30, .55)
    for x in (-2, 2):
        p.dark.add([(x + a, EDGE - .24, -2.6 + b) for a, b in q], [tuple(range(len(q)))])
        rib(p.trim, x, EDGE - .22, q, .14, .10, -2.6)
    return p


def kiosk():
    """A white pavilion on a plinth of its own, steps on its near side."""
    p = Lime()
    slab(p.trim, -1.9, 1.9, -1.9, 1.9, 0, .30); slab(p.stone, -1.75, 1.75, -1.75, 1.75, .30, 1.35); slab(p.trim, -1.85, 1.85, -1.85, 1.85, 1.35, 1.5)
    for i in range(4):
        slab(p.trim, -.7, .7, -1.9 - .3 * (4 - i), -1.75, .30 * i, .30 * (i + 1))
    chhatri_at(p, (0, 0, 1.5), 1.18)
    return p


def shrine():
    p = Lime()
    slab(p.trim, -2.2, 2.2, -2.0, 2.2, 0, .5); slab(p.stone, -1.5, 1.5, -1.3, 1.6, .5, 3.0)
    slab(p.trim, -1.62, 1.62, -1.42, 1.7, 2.9, 3.05); slab(p.trim, -1.6, 1.6, -1.4, 1.7, .5, .68)
    q = arch(.48, 1.7, 5, 30, .6)
    p.dark.add([(x, -1.32, .62 + z) for x, z in q], [tuple(range(len(q)))])
    rib(p.madder, 0, -1.30, q, .13, .09, .62)
    shikhara(p, (0, .15, 3.05), 1.45, 4.3, "lime")
    for x in (-1.2, 1.2):
        p.clay.lathe((x, -1.75, .5), [(.12, 0), (.2, .1), (.22, .24), (.13, .34), (.17, .40), (0, .40)], 10)
    return p


# ---------------------------------------------------------------- houses
def window(p, x, y_, z, w=.44, h=1.35, eave=True, shut=None):
    q = arch(w, h, 0, 12, .62)
    (getattr(p, shut) if shut else p.dark).add([(x + a, y_ - .012, z + b) for a, b in q], [tuple(range(len(q)))])
    if shut:
        slab(p.dark, x - .012, x + .012, y_ - .03, y_ - .015, z + .02, z + h * .9)
    rib(p.trim, x, y_, q, .09, .07, z)
    slab(p.trim, x - w - .16, x + w + .16, y_ - .16, y_, z - .10, z)
    if eave:
        t = h + .22
        p.trim.add([(x - w - .3, y_ - .52, z + t - .12), (x + w + .3, y_ - .52, z + t - .12), (x + w + .3, y_, z + t + .06), (x - w - .3, y_, z + t + .06), (x - w - .3, y_, z + t - .04), (x + w + .3, y_, z + t - .04)],
                   [(0, 1, 2, 3), (4, 5, 1, 0), (0, 3, 4), (1, 5, 2)])


def doorway(p, x, y_, z, w=.8, h=2.3, leaf="door"):
    q = arch(w, h, 7, 42, .62)
    q[0], q[-1] = (q[0][0], 0), (q[-1][0], 0)
    getattr(p, leaf).add([(x + a, y_ - .01, z + b) for a, b in q], [tuple(range(len(q)))])
    slab(p.dark, x - .015, x + .015, y_ - .035, y_ - .012, z, z + h * .93)
    for s in (-1, 1):
        for k in range(3):
            for u in (.25, .62):
                tube(p.iron, (x + s * w * u, y_ - .01, z + .4 + k * .55), (x + s * w * u, y_ - .05, z + .4 + k * .55), .035, .02, 5)
    rib(p.trim, x, y_, q, .16, .10, z)
    rib(p.madder, x, y_ - .01, [(a * 1.24, b * 1.09) for a, b in q], .05, .03, z)
    slab(p.trim, x - w - .35, x + w + .35, y_ - .5, y_, z - .24, z)


def house(w, floors, seed, dome=False, fh=3.5):
    r = random.Random(seed)
    p = Lime()
    d = 7.0
    slab(p.trim, -w / 2 - .06, w / 2 + .06, -.12, d, 0, .55)
    z = .0
    for k in range(floors):
        ins = .0 if k < 2 else .7
        slab(p.stone, -w / 2 + ins, w / 2 - ins, ins * .8, d, z, z + fh)
        n = max(3, round((w - 2 * ins) / 2.1))
        mid = r.randrange(1, n - 1)
        for i in range(n):
            x = -w / 2 + ins + (i + .5) * (w - 2 * ins) / n
            if k == 0:
                if i == mid: doorway(p, x, 0, .55, .78, 2.25, r.choice(["door", "door", "madder"]))
                elif r.random() < .7: window(p, x, 0, 1.45, .34, 1.05, False, r.choice([None, "door"]))
            elif i == mid and k == 1:
                jharokha(p, x, ins * .8, z + .95, .98)
            else:
                window(p, x, ins * .8, z + 1.0, .40, 1.35, True, r.choice([None, None, "door"]))
        z += fh
        slab(p.trim, -w / 2 + ins - .22, w / 2 - ins + .22, ins * .8 - .34, d, z - .10, z + .04)
        for i in range(int((w - 2 * ins) / .55)):
            x = -w / 2 + ins + (i + .5) * .55
            slab(p.trim, x - .05, x + .05, ins * .8 - .26, ins * .8, z - .26, z - .10)
    ins = .0 if floors < 3 else .7
    y_ = ins * .8
    slab(p.stone, -w / 2 + ins, w / 2 - ins, y_, y_ + .18, z + .04, z + .62)
    m = max(4, int((w - 2 * ins) / .62))
    for i in range(m):
        p.stone.merlon((-w / 2 + ins + (i + .5) * (w - 2 * ins) / m, y_ + .09, z + .62), (w - 2 * ins) / m * .86, .42, .16, 0)
    if dome:
        chhatri_at(p, (r.choice([-1, 1]) * (w / 2 - 1.9), 2.2, z + .04), 1.25)
    if r.random() < .8:                                              # cloth over a sill
        x = r.uniform(-w / 3, w / 3); c = r.choice(["madder", "haldi", "neel"])
        v = []
        for i in range(9):
            u = i / 8
            v += [(x + u * 1.3, y_ - .03, z + .62), (x + u * 1.3, y_ - .10 - .05 * math.sin(u * 14), z - .1), (x + u * 1.3 + .04, y_ - .13 - .06 * math.sin(u * 14 + 1), z - 1.0 - .1 * math.sin(u * 5))]
        getattr(p, c).add(v, [(i * 3 + j, i * 3 + 3 + j, i * 3 + 4 + j, i * 3 + 1 + j) for i in range(8) for j in range(2)])
    return p


# ---------------------------------------------------------------- up on the roofs
RN, RF = -1.9, 5.2                     # a roof's near and far edge


def front(p, x0, x1, seed, z0=-5.2):
    """The face of the house below the roof."""
    r = random.Random(seed)
    slab(p.stone, x0, x1, RN, RN + .4, z0, -.02)
    slab(p.trim, x0 - .12, x1 + .12, RN - .36, RN + .3, -.34, -.20)
    n = max(2, round((x1 - x0) / 2.3))
    for i in range(n):
        x = x0 + (i + .5) * (x1 - x0) / n
        if i == n // 2 and x1 - x0 > 9: jharokha(p, x, RN, -3.05, .98)
        else: window(p, x, RN, -2.55, .42, 1.35, True, r.choice([None, "door", "door"]))
    for i in range(int((x1 - x0) / .55)):
        x = x0 + (i + .5) * .55
        slab(p.trim, x - .05, x + .05, RN - .26, RN, -.52, -.34)


def roof(L, seed):
    r = random.Random(seed)
    p = Lime()
    h = L / 2
    front(p, -h, h, seed)
    n = int(L / 1.6)
    v = [(-h + L * i / n, RN + (RF - RN) * j / 5, r.uniform(-.018, 0)) for j in range(6) for i in range(n + 1)]
    p.floor.add(v, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(5) for i in range(n)])
    x = -h
    while x < h - .05:                                               # the near kerb, patched and worn
        w = min(r.uniform(.7, 1.6), h - x)
        slab(p.stone, x, x + w, RN - .06, RN + .16, -.25, r.choice([.13, .16, .18, .05]))
        x += w
    slab(p.stone, -h, h, RF - .2, RF, -.2, .72); slab(p.trim, -h - .03, h + .03, RF - .26, RF + .06, .72, .82)
    for i in range(int(L / 1.0)):
        x = -h + (i + .5) * L / int(L / 1.0)
        q = arch(.26, .46, 0, 8, .5)
        p.dark.add([(x + a, RF - .212, .14 + b) for a, b in q], [tuple(range(len(q)))])
        p.stone.merlon((x, RF - .1, .82), .62, .40, .16, 0)
    for s in (-1, 1):                                                # the house's sides, seen across the gap
        slab(p.stone, s * h - .15, s * h + .15, RN, RF, -5.2, -.03)
        slab(p.trim, s * h - .20, s * h + .20, RN - .05, RF, -.30, -.16)
        for y_ in (.2, 3.0):
            q = arch(.36, 1.1, 0, 10, .6)
            p.dark.add([(s * (h + .16), y_ + a, -2.3 + b) for a, b in q], [tuple(range(len(q)))])
    slab(p.trim, h - 1.35, h - .25, RF - .9, RF - .2, -.02, .22) if L > 9 else None
    return p


def stair():
    """8 m: half a metre level, up 3.6 m, half a metre level. Built against a house."""
    p = Lime()
    N, rise = 18, 3.6
    for i in range(N):
        x = -3.5 + 7 * i / N; z = rise * (i + 1) / N
        slab(p.trim, x - .02, x + 7 / N + .02, RN, 2.0, z - .22, z)
        slab(p.stone, x, x + 7 / N, RN + .02, 2.0, -5.5, z - .20)
    slab(p.floor, -4, -3.5, RN, 2.0, -.2, 0); slab(p.stone, -4, -3.5, RN + .02, 2.0, -5.5, -.2)
    slab(p.floor, 3.5, 4, RN, 2.0, rise - .2, rise); slab(p.stone, 3.5, 4, RN + .02, 2.0, -5.5, rise - .2)
    for k in range(4):                                               # the wall it climbs beside, stepping up with it
        x0 = -4 + 2 * k; z = rise * (k + 1) / 4
        slab(p.stone, x0, x0 + 2, 2.0, 2.4, -5.5, z + 1.05); slab(p.trim, x0 - .04, x0 + 2.04, 1.94, 2.46, z + 1.05, z + 1.16)
        window(p, x0 + 1, RN + .02, -2.6 + z * .3, .34, 1.0, False, "door") if k in (1, 3) else None
    return p


def mirrored(f):
    def g():
        p = f()
        for b in p.b.values():
            b.v = [(-x, y_, z) for x, y_, z in b.v]; b.f = [tuple(reversed(q)) for q in b.f]
        return p
    return g


def frame():
    """Four posts and the ropes of an awning, 8 m by 5. The cloth is the game's."""
    p = Part()
    for x in (-3.9, 3.9):
        for y_ in (-1.6, 3.2):
            tube(p.bamboo, (x, y_, 0), (x * .985, y_ * .98, 2.75), .055, .045, 8)
            p.clay.lathe((x, y_, 0), [(.20, 0), (.24, .12), (.20, .26), (.07, .28)], 10)
    return p


def pots():
    p = Part()
    big = [(.13, 0), (.30, .13), (.36, .34), (.27, .56), (.15, .63), (.20, .74), (.16, .74), (.10, .66)]
    for x, y_, k, m in ((0, 0, 1, "clay"), (.66, .22, .72, "clay"), (.30, -.42, .52, "gold"), (-.55, .28, .82, "clay")):
        getattr(p, m).lathe((x, y_, 0), [(a * k, b * k) for a, b in big], 16)
    p.gold.lathe((.0, .0, .74), [(.10, 0), (.20, .09), (.18, .21), (.10, .25), (.13, .31), (0, .31)], 12)
    p.jute.lathe((-.35, -.40, 0), [(.20, 0), (.30, .16), (.31, .22), (.26, .20), (0, .12)], 14)
    for i in range(9):                                               # chillies drying in the basket
        a = i * 2.4
        p.madder.box((-.35 + .15 * math.cos(a) * (i % 3) / 2, -.40 + .15 * math.sin(a) * (i % 3) / 2, .13 + .02 * (i % 2)), (.11, .03, .03), a)
    return p


def cot():
    """A charpai: rope strung on a wooden frame, a folded quilt on it."""
    p = Part()
    for x in (-.95, .95):
        for y_ in (-.42, .42):
            p.wood.lathe((x, y_, 0), [(.035, 0), (.05, .1), (.035, .25), (.05, .40), (.045, .52)], 8)
    for y_ in (-.42, .42): tube(p.wood, (-.95, y_, .42), (.95, y_, .42), .035, .035, 6)
    for x in (-.95, .95): tube(p.wood, (x, -.42, .42), (x, .42, .42), .035, .035, 6)
    for i in range(13):
        x = -.88 + i * 1.76 / 12
        slab(p.rope, x - .045, x + .045, -.41, .41, .425 - .03 * math.sin(i / 12 * math.pi), .435 - .03 * math.sin(i / 12 * math.pi))
    slab(p.madder, .35, .88, -.34, .34, .43, .52); slab(p.haldi, .38, .86, -.31, .31, .52, .59); slab(p.neel, .37, .85, -.33, .30, .59, .65)
    return p


def line():
    """Dyed turban cloth drying: 5 m of rope between two poles."""
    p = Part()
    for x in (-2.6, 2.6):
        tube(p.bamboo, (x, 0, 0), (x, 0, 2.35), .045, .035, 7)
    z = lambda x: 2.28 - .20 * (1 - (x / 2.6) ** 2)
    n = 12
    for i in range(n):
        a, b = -2.6 + 5.2 * i / n, -2.6 + 5.2 * (i + 1) / n
        tube(p.rope, (a, 0, z(a)), (b, 0, z(b)), .012, .012, 4)
    for x0, w, h, m in ((-2.35, 1.05, 1.45, "haldi"), (-1.15, .75, 1.05, "madder"), (-.25, 1.15, 1.62, "neel"), (1.05, 1.15, 1.30, "haldi")):
        c = 14
        for s in (-1, 1):
            v = []
            for i in range(c + 1):
                u = i / c; x = x0 + w * u
                for q in (0, .33, .66, 1):
                    f = (.03 + .05 * q) * math.sin(u * 17 + s + x0) * (.3 + q) + .10 * q * math.sin(x * 1.3)
                    v.append((x - .04 * q * math.sin(u * 9), s * (.014 + .05 * q) + f, z(x) - (h * (1 if s < 0 else .72)) * q))
            getattr(p, m).add(v, [(i * 4 + j, i * 4 + 4 + j, i * 4 + 5 + j, i * 4 + 1 + j) for i in range(c) for j in range(3)])
    return p


# ---------------------------------------------------------------- the palace
def court():
    """8 m of an arcade, two bays, and a screened storey over it."""
    p = Lime()
    for i in range(2):
        x = (i - .5) * 4
        q = arch(1.55, 3.35, 9, 54, .56)
        q[0], q[-1] = (q[0][0], 0), (q[-1][0], 0)
        panel(p.stone, x, x - 2, x + 2, 4.3, q, -.30, .10)
        rib(p.trim, x, -.30, q, .09, .06)
    for x in (-4, 0, 4):                                             # columns with lotus feet and heads
        p.trim.lathe((x, -.12, 0), [(.42, 0), (.42, .14), (.34, .20), (.38, .32), (.24, .44), (.21, 1.7), (.27, 1.86), (.36, 2.02), (.30, 2.10)], 12)
    slab(p.dark, -4, 4, 3.0, 3.1, 0, 4.2)
    slab(p.floor, -4, 4, -.5, 3.0, -.2, .02); slab(p.trim, -4, 4, -.62, -.42, -.1, .10)
    for x in (-2, 2):
        doorway(p, x, 2.98, .02, .75, 2.2, "door")
    v = [(-4, -1.35, 4.08), (4, -1.35, 4.08), (4, -.25, 4.50), (-4, -.25, 4.50), (-4, -1.35, 4.00), (4, -1.35, 4.00)]
    p.trim.add(v, [(0, 1, 2, 3), (4, 5, 1, 0), (5, 4, 3, 2)])
    for i in range(9):
        x = -4 + i
        p.trim.add([(x - .06, -.30, 3.55), (x + .06, -.30, 3.55), (x + .06, -1.0, 4.06), (x - .06, -1.0, 4.06), (x - .06, -.3, 4.2), (x + .06, -.3, 4.2)], [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2)])
    slab(p.stone, -4, 4, -.10, 3.2, 4.3, 7.6)
    for x in (-3, -1, 1, 3):
        if x in (-1, ): jharokha(p, 0, -.10, 5.0, 1.0)
        if abs(x) == 3:
            q = arch(.55, 1.6, 0, 14, .6)
            p.dark.add([(x + a, -.112, 5.1 + b) for a, b in q], [tuple(range(len(q)))])
            rib(p.trim, x, -.10, q, .11, .08, 5.1)
            for k in range(-2, 3):                                   # a pierced stone screen
                tube(p.trim, (x + k * .2, -.13, 5.12), (x + k * .2, -.13, 6.42), .022, .022, 4)
            for k in range(6): tube(p.trim, (x - .52, -.13, 5.25 + k * .22), (x + .52, -.13, 5.25 + k * .22), .022, .022, 4)
    slab(p.trim, -4, 4, -.28, 3.3, 7.6, 7.78)
    for i in range(12): p.stone.merlon((-4 + (i + .5) * 8 / 12, .02, 7.78), .58, .62, .2, 0)
    return p


def dwar():
    """The palace gate as the court sees it; its doors are Kumbhalgarh's."""
    p = Lime()
    a, big = arch(PW, PH), arch(2.6, 5.9)
    panel(p.stone, 0, -4, 4, 7.0, big, -.9, -.1)
    panel(p.stone, 0, -2.7, 2.7, 6.0, a, -.1, .7)
    rib(p.trim, 0, -.9, big, .22, .12); rib(p.madder, 0, -.92, [(x * 1.10, z * 1.045) for x, z in big], .07, .04)
    rib(p.trim, 0, -.1, a, .17, .10)
    slab(p.stone, -PW - .7, -PW, .7, 4.4, 0, 5.2); slab(p.stone, PW, PW + .7, .7, 4.4, 0, 5.2); slab(p.stone, -PW - .7, PW + .7, .7, 4.4, PH, 5.2)
    for s in (-1, 1):                                                # an elephant would be painted here; a niche will do
        q = arch(.42, 1.5, 5, 30, .6)
        p.dark.add([(s * 3.35 + x, -.912, 2.0 + z) for x, z in q], [tuple(range(len(q)))]); rib(p.trim, s * 3.35, -.90, q, .10, .08, 2.0)
        for z in (.0, 1.3):
            slab(p.trim, s * 3.35 - .62, s * 3.35 + .62, -.98, -.9, z + .02, z + .14)
    slab(p.trim, -4.1, 4.1, -1.15, 3, 7.0, 7.2)
    for i in range(3):
        q = [(u, 7.2 + v) for u, v in arch(.8, 1.5, 7, 42, .55)]
        q[0], q[-1] = (q[0][0], 7.2), (q[-1][0], 7.2)
        panel(p.stone, (i - 1) * 2.4, (i - 1) * 2.4 - 1.2, (i - 1) * 2.4 + 1.2, 9.1, q, -.7, -.35, 7.2)
    slab(p.dark, -3.5, 3.5, .5, .6, 7.2, 9.0); slab(p.stone, -4, -3.6, -.7, 2, 7.2, 9.1); slab(p.stone, 3.6, 4, -.7, 2, 7.2, 9.1)
    p.trim.add([(-4.3, -1.7, 8.9), (4.3, -1.7, 8.9), (4.0, -.6, 9.3), (-4.0, -.6, 9.3), (-4.3, -1.7, 8.82), (4.3, -1.7, 8.82)], [(0, 1, 2, 3), (4, 5, 1, 0), (4, 0, 3), (5, 2, 1)])
    slab(p.stone, -4, 4, -.6, 2, 9.1, 9.5)
    for x in (-3.0, 0, 3.0): chhatri_at(p, (x, .5, 9.5), .85 if x else 1.15)
    return p


def bangla(p, m, x0, x1, y0, y1, z, rise):
    """The bent Bengal roof, its eaves drooping at the corners."""
    v, n = [], 16
    for i in range(n + 1):
        t = i / n * 2 - 1
        x = (x0 + x1) / 2 + t * (x1 - x0) / 2; k = rise * (1 - t * t)
        for j in range(9):
            s = j / 8 * 2 - 1
            v.append((x, (y0 + y1) / 2 + s * (y1 - y0) / 2, z + k * .55 + rise * .9 * math.sqrt(max(0, 1 - s * s)) * (.55 + .45 * (1 - t * t))))
    getattr(p, m).add(v, [(i * 9 + j, i * 9 + 9 + j, i * 9 + 10 + j, i * 9 + 1 + j) for i in range(n) for j in range(8)])


def baradari():
    """An open hall of three bays on the lake terrace."""
    p = Lime()
    slab(p.trim, -5.2, 5.2, -2.3, 2.3, 0, .22); slab(p.stone, -5.0, 5.0, -2.1, 2.1, .22, .62); slab(p.floor, -5.1, 5.1, -2.2, 2.2, .62, .72)
    for y_ in (-1.7, 1.7):
        for i in range(3):
            x = (i - 1) * 3.0
            q = arch(1.18, 2.75, 9, 54, .56)
            q[0], q[-1] = (q[0][0], 0), (q[-1][0], 0)
            q = [(a, b + .72) if 0 < k < len(q) - 1 else (a, .72) for k, (a, b) in enumerate(q)]
            panel(p.stone, x, x - 1.5, x + 1.5, 4.2, q, y_ - .14, y_ + .14, .72)
        for x in (-4.5, -1.5, 1.5, 4.5):
            p.trim.lathe((x, y_, .72), [(.27, 0), (.27, .1), (.18, .2), (.15, 1.4), (.24, 1.62)], 10)
    for x in (-4.5, 4.5): slab(p.stone, x - .12, x + .12, -1.7, 1.7, 3.4, 4.2)
    v = [(-5.5, -2.9, 3.98), (5.5, -2.9, 3.98), (4.7, -1.8, 4.36), (-4.7, -1.8, 4.36), (-5.5, 2.9, 3.98), (5.5, 2.9, 3.98), (4.7, 1.8, 4.36), (-4.7, 1.8, 4.36)]
    p.trim.add(v, [(0, 1, 2, 3), (5, 4, 7, 6), (4, 0, 3, 7), (1, 5, 6, 2)])
    slab(p.stone, -4.7, 4.7, -1.9, 1.9, 4.2, 4.72); slab(p.trim, -4.8, 4.8, -2.0, 2.0, 4.72, 4.84)
    bangla(p, "lime", -2.5, 2.5, -1.8, 1.8, 4.84, 1.25)
    for x in (-3.7, 3.7): chhatri_at(p, (x, 0, 4.84), .92)
    for x in (-1.2, 0, 1.2): p.gold.lathe((x, 0, 6.6 - .22 * abs(x)), [(.06, 0), (.13, .1), (.05, .22), (.08, .32), (0, .55)], 10)
    return p


def jrail():
    """8 m of pierced parapet at the water's edge."""
    p = Lime()
    slab(p.trim, -4, 4, -.18, .22, -.3, .14); slab(p.trim, -4, 4, -.17, .21, .92, 1.06)
    for i in range(5):
        x = -4 + i * 2
        slab(p.stone, x - .15, x + .15, -.19, .23, .14, 1.22); p.trim.lathe((x, .02, 1.22), [(.17, 0), (.20, .07), (.13, .2), (.0, .32)], 8)
    for i in range(4):
        cx = -3 + i * 2
        for k in range(-4, 5):                                       # a lattice of slanting bars
            for s in (-1, 1):
                a, b = cx + k * .21 - s * .20, cx + k * .21 + s * .20
                if abs(a - cx) < .86 and abs(b - cx) < .86: tube(p.stone, (a, .02, .14), (b, .02, .92), .032, .032, 4)
    slab(p.stone, -4, 4, -.10, .3, -6.5, -.3)
    return p


def pier():
    """The garden wall between the court and the terrace: it ends beside the way
    through in a tall pier with a small pavilion on top."""
    p = Lime()
    slab(p.trim, -1.0, 1.0, -1.0, 1.0, 0, .34); slab(p.stone, -.82, .82, -.82, .82, .34, 4.5)
    for x in (-1, 1): rib(p.trim, 0, -.82, arch(.46, 1.9, 5, 30, .6), .10, .07, 1.0)
    p.dark.add([(a, -.826, 1.0 + b) for a, b in arch(.42, 1.86, 5, 30, .6)], [tuple(range(len(arch(.42, 1.86, 5, 30, .6))))])
    slab(p.trim, -1.02, 1.02, -1.02, 1.02, 4.5, 4.68)
    chhatri_at(p, (0, 0, 4.68), .86)
    slab(p.stone, -.42, .42, .8, 11, 0, 3.5); slab(p.trim, -.56, .56, .8, 11, 3.5, 3.64)
    for i in range(16): p.stone.merlon((0, 1.2 + i * .62, 3.64), .52, .56, .2, math.pi / 2)
    return p


def pool():
    """A shallow tank with a lotus rim. Its water is the game's."""
    p = Lime()
    n = 32
    v = []
    prof = [(1.9, 0), (2.0, .30), (1.86, .36), (1.70, .34), (1.66, .06)]
    for i in range(n):
        a = TAU * i / n
        k = 1 + .045 * abs(math.sin(a * 6))
        for r_, z in prof: v.append((math.cos(a) * r_ * k * 1.35, math.sin(a) * r_ * k, z))
    m = len(prof)
    p.trim.add(v, [(i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + j + 1, i * m + j + 1) for i in range(n) for j in range(m - 1)])
    p.trim.lathe((0, 0, .02), [(.30, 0), (.18, .2), (.12, .5), (.34, .62), (.36, .68), (0, .62)], 14)
    return p


def diya():
    p = Part()
    p.clay.lathe((0, 0, 0), [(.03, 0), (.085, .02), (.11, .055), (.10, .055), (0, .03)], 10)
    return p


PARTS = {"nao": nao, "naya": naya, "oar": oar, "chain": chain, "post": post, "ghat": ghat, "landing": landing, "kiosk": kiosk, "shrine": shrine,
         "house_a": lambda: house(9.0, 2, 3, True), "house_b": lambda: house(7.4, 3, 11), "house_c": lambda: house(11.0, 2, 8), "stair": stair, "down": mirrored(stair),
         "roof_14": lambda: roof(14.0, 5), "roof_10": lambda: roof(10.0, 9), "roof_8": lambda: roof(8.0, 2), "frame": frame, "pots": pots, "cot": cot, "line": line,
         "court": court, "dwar": dwar, "baradari": baradari, "jrail": jrail, "pier": pier, "pool": pool, "diya": diya}
F.LEAST.update(ghat=.45, landing=.45, roof_14=.42, roof_10=.42, roof_8=.42, stair=.36, down=.36, court=.44, dwar=.48, house_a=.52, house_b=.52, house_c=.52, baradari=.58, kiosk=.5, shrine=.5, pier=.5, line=.6, nao=.22, naya=.22)
if __name__ == "__main__":
    for n in (F.only or PARTS):
        R.seed(n)
        finish(n, PARTS[n]())
