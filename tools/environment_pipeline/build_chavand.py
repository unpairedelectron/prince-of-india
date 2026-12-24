"""The hills of Chappan and the village of Chavand as a kit of parts, in the manner of build_fort.py.
stockade, stockpost, stockleaf   a palisade of split trunks, its gate posts, one leaf of the gate
crib, ropepost                   rocks held on the bank by a crib of logs, and the rope that holds the crib
hut, hut_b, kothi                mud-walled houses under thatch, a grain bin
tent, pavilion, rack             the imperial camp: a soldiers' tent, the commander's pavilion, lances stacked together
campfire, torch                  a fire on the ground, an iron basket on a pole
cart, well                       a two-wheeled cart with its load, a village well
mahal, scaffold                  a palace going up, and the bamboo the masons stand on

python -I build_chavand.py -- <out dir> [part ...]
What is drawn is a type, not a survey: the palace at Chavand is a ruin, and nobody drew it whole.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_kumbhal import *
import build_fort as F

R = random.Random(1585)


def stake(p, x, y_, h, r=.12, lean=0.0, m="bark"):
    b = getattr(p, m)
    tube(b, (x, y_, -.5), (x + lean, y_ + R.uniform(-.03, .03), h), r, r * .90, 8)
    tube(p.cut, (x + lean, y_, h), (x + lean, y_, h + r * 2.6), r * .90, .012, 8)


def stockade():
    """5 m of it, 2.7 m high; the outside is toward -y."""
    p = Part()
    x = -2.5
    while x < 2.5:
        r = R.uniform(.10, .145)
        stake(p, x + r, R.uniform(-.03, .03), 2.55 + R.uniform(-.18, .22), r, R.uniform(-.04, .04))
        x += r * 2 + R.uniform(.0, .025)
    for z in (.85, 1.95):
        tube(p.bark, (-2.55, .19, z), (2.55, .19, z + R.uniform(-.05, .05)), .075, .07, 7)
        for k in range(6):
            tube(p.rope, (-2.2 + k * .88, .30, z - .10), (-2.2 + k * .88, -.17, z + .02), .030, .030, 5)
    for x in (-1.5, 1.4):                                             # struts behind
        tube(p.bark, (x, 1.35, -.2), (x, .22, 1.75), .075, .065, 7)
    return p


def stockpost():
    """One gate post with its brace: they stand in pairs and carry a beam."""
    p = Part()
    tube(p.bark, (0, 0, -.6), (0, 0, 4.1), .21, .17, 10)
    tube(p.cut, (0, 0, 4.1), (0, 0, 4.14), .17, .16, 10)
    tube(p.bark, (0, 1.6, -.2), (0, .12, 2.3), .09, .08, 7)
    for z in (1.0, 2.2, 3.4):
        tube(p.rope, (0, 0, z - .07), (0, 0, z + .07), .225, .225, 10)
    return p


def stockleaf():
    """A leaf of the gate, hinged at x = 0, 2 m wide."""
    p = Part()
    for i in range(9):
        x = .12 + i * .225
        tube(p.bark, (x, 0, .10), (x, 0, 2.55 + R.uniform(-.08, .08)), .105, .10, 7)
    for z in (.55, 2.1):
        slab(p.wood, .02, 2.05, -.18, -.10, z, z + .16)
    tube(p.wood, (.12, -.15, .62), (1.95, -.15, 2.15), .06, .06, 6)
    return p


def rock(p, c, r, m="stone"):
    v, f, n, k = [], [], 7, 5
    for j in range(k + 1):
        t = math.pi * j / k
        for i in range(n):
            a = TAU * i / n
            q = r * R.uniform(.80, 1.12)
            v.append((c[0] + math.sin(t) * math.cos(a) * q, c[1] + math.sin(t) * math.sin(a) * q * .9, c[2] + math.cos(t) * q * .82))
    for j in range(k):
        for i in range(n):
            f.append((j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n))
    getattr(p, m).add(v, f)


def crib():
    """The front is toward -y; the rocks lie behind the logs. In the game they go when it is let go."""
    p = Part()
    for x in (-1.7, 1.7):
        tube(p.bark, (x, -.45, -.6), (x * 1.02, -.62, 1.65), .11, .10, 8)
    for i in range(5):
        tube(p.bark, (-2.05, -.30 - .055 * i, .18 + i * .30), (2.05, -.30 - .055 * i, .20 + i * .30 + R.uniform(-.03, .03)), .135, .12, 8)
    for x in (-1.7, 1.7):
        for z in (.5, 1.2):
            tube(p.rope, (x, -.38, z - .06), (x, -.52, z + .06), .155, .155, 8)
    return p


def ropepost():
    """A stump with the rope made fast to it: three turns, and the line going up the bank."""
    p = Part()
    tube(p.bark, (0, 0, -.4), (0, 0, 1.05), .17, .15, 10)
    tube(p.cut, (0, 0, 1.05), (0, 0, 1.09), .15, .13, 10)
    for i in range(4):
        tube(p.rope, (0, 0, .62 + i * .072), (0, 0, .67 + i * .072), .20, .20, 12)
    tube(p.rope, (.05, -.19, .70), (.16, -.24, .22), .028, .020, 5)
    return p


def thatch(p, x0, x1, y0, y1, z, rise, seed=1, over=.45):
    """A hipped roof of grass, ragged at the eaves, with a rolled ridge."""
    r = random.Random(seed); n, m = 18, 6
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    ridge = max(.3, (x1 - x0) / 2 - (y1 - y0) / 2 * .85)
    v = []
    ring = []
    for i in range(n):                                               # round the eaves
        t = i / n * 4; s = int(t); q = t - s
        P = ((x0 - over, y0 - over), (x1 + over, y0 - over), (x1 + over, y1 + over), (x0 - over, y1 + over), (x0 - over, y0 - over))
        ring.append((P[s][0] + (P[s + 1][0] - P[s][0]) * q, P[s][1] + (P[s + 1][1] - P[s][1]) * q))
    for j in range(m + 1):
        t = j / m
        for i, (x, y_) in enumerate(ring):
            tx = cx + max(-ridge, min(ridge, x - cx)); k = t ** .92
            sag = .10 * math.sin(t * math.pi)
            v.append((x + (tx - x) * k, y_ + (cy - y_) * k, z - .22 + (rise + .22) * t - sag + (r.uniform(-.07, .05) if j == 0 else r.uniform(-.025, .025))))
    f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m) for i in range(n)]
    p.thatch.add(v, f)
    lo = [(x + (cx - x) * .02, y_ + (cy - y_) * .02, z - .34) for x, y_ in ring]      # the thickness at the eaves
    k = len(v)
    p.thatch.add(v[:n] + lo, [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)])
    tube(p.thatch, (cx - ridge - .25, cy, z + rise), (cx + ridge + .25, cy, z + rise), .14, .14, 8)
    for i in range(5):
        x = cx - ridge + 2 * ridge * i / 4
        tube(p.rope, (x, cy - .34, z + rise - .16), (x, cy, z + rise + .16), .022, .022, 5)
        tube(p.rope, (x, cy + .34, z + rise - .16), (x, cy, z + rise + .16), .022, .022, 5)


def hut(w=5.2, d=3.6, seed=3, porch=True):
    """The front is toward -y. Mud walls, limed round the door, a raised plinth to sit on."""
    p = Part()
    slab(p.clay, -w / 2 - .5, w / 2 + .5, -d / 2 - (1.0 if porch else .4), d / 2 + .3, -.2, .32)
    slab(p.mud, -w / 2, w / 2, -d / 2, d / 2, .32, 2.45)
    dx = -w * .16
    slab(p.lime, dx - .72, dx + .72, -d / 2 - .03, -d / 2, .32, 2.25)
    p.dark.add([(dx - .46, -d / 2 - .045, .32), (dx + .46, -d / 2 - .045, .32), (dx + .46, -d / 2 - .045, 2.05), (dx - .46, -d / 2 - .045, 2.05)], [(0, 1, 2, 3)])
    slab(p.wood, dx - .58, dx - .44, -d / 2 - .10, -d / 2, .32, 2.12); slab(p.wood, dx + .44, dx + .58, -d / 2 - .10, -d / 2, .32, 2.12); slab(p.wood, dx - .66, dx + .66, -d / 2 - .12, -d / 2, 2.05, 2.22)
    slab(p.door, dx - .46, dx - .02, -d / 2 - .07, -d / 2 - .04, .34, 2.02)                 # one leaf stands shut
    x = w * .24
    p.dark.box((x, -d / 2 - .02, 1.42), (.5, .04, .46)); slab(p.wood, x - .30, x + .30, -d / 2 - .06, -d / 2, 1.38, 1.42); slab(p.wood, x - .30, x + .30, -d / 2 - .06, -d / 2, 1.88, 1.94)
    for i in range(int(w / .45)):                                     # a white band of finger-painted marks along the foot
        q = -w / 2 + .25 + i * .45
        p.lime.add([(q - .10, -d / 2 - .012, .62), (q, -d / 2 - .012, .46), (q + .10, -d / 2 - .012, .62), (q, -d / 2 - .012, .80)], [(0, 1, 2, 3)])
    if porch:
        for x in (-w / 2 + .1, -w * .02, w / 2 - .1):
            tube(p.bark, (x, -d / 2 - .85, .30), (x + R.uniform(-.05, .05), -d / 2 - .85, 2.35), .075, .065, 7)
        tube(p.bark, (-w / 2 - .3, -d / 2 - .85, 2.33), (w / 2 + .3, -d / 2 - .85, 2.36), .06, .06, 7)
        thatch(p, -w / 2 - .1, w / 2 + .1, -d / 2 - .75, d / 2 + .1, 2.50, 1.65, seed)
    else:
        thatch(p, -w / 2 - .1, w / 2 + .1, -d / 2 - .1, d / 2 + .1, 2.50, 1.45, seed)
    return p


def kothi():
    """A grain bin of mud and withies on short legs."""
    p = Part()
    for i in range(4):
        a = TAU * (i + .5) / 4
        tube(p.bark, (math.cos(a) * .55, math.sin(a) * .55, -.2), (math.cos(a) * .55, math.sin(a) * .55, .42), .07, .07, 6)
    p.mud.lathe((0, 0, .40), [(.74, 0), (.86, .5), (.84, 1.1), (.70, 1.45)], 18)
    for z in (.62, 1.05, 1.5):
        p.rope.lathe((0, 0, z), [(.855, 0), (.885, .035), (.855, .07)], 18)
    p.thatch.lathe((0, 0, 1.78), [(1.08, 0), (1.06, .08), (.55, .52), (.10, .92), (.13, 1.08), (0, 1.12)], 16)
    return p


def cloth_roof(p, m, x0, x1, y0, y1, z0, z1, sag=.12, n=12, k=5):
    """A sheet between a ridge at y0/z1 and an eave at y1/z0."""
    v = []
    for i in range(n + 1):
        for j in range(k + 1):
            t, s = j / k, i / n
            v.append((x0 + (x1 - x0) * s, y0 + (y1 - y0) * t, z1 + (z0 - z1) * t - sag * math.sin(t * math.pi) * (1 + .25 * math.sin(s * math.pi * 6))))
    getattr(p, m).add(v, [(i * (k + 1) + j, (i + 1) * (k + 1) + j, (i + 1) * (k + 1) + j + 1, i * (k + 1) + j + 1) for i in range(n) for j in range(k)])


def tent():
    """A soldiers' ridge tent, 4 m along x, open toward -y at the middle."""
    p = Part()
    for s in (-1, 1):
        cloth_roof(p, "canvas", -2.0, 2.0, 0, s * 1.75, .42, 2.45)
        v = []
        for i in range(13):                                          # its skirts
            x = -2.0 + 4.0 * i / 12
            v += [(x, s * 1.75, .42), (x, s * (1.80 + .03 * math.sin(i * 2.1)), -.05)]
        p.canvas.add(v, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(12)])
        for i in range(3):
            x = -1.9 + i * 1.9
            tube(p.rope, (x, s * 1.75, .44), (x + .1, s * 2.75, -.02), .014, .014, 4); tube(p.bark, (x + .1, s * 2.72, -.2), (x + .1, s * 2.80, .20), .035, .025, 5)
    for x in (-2.0, 2.0):                                              # the ends
        s = 1 if x > 0 else -1
        p.canvas.add([(x, -1.75, -.05), (x, -1.75, .42), (x, 0, 2.45), (x, 1.75, .42), (x, 1.75, -.05)], [(0, 1, 2, 3, 4)])
        tube(p.bark, (x + s * .02, 0, -.2), (x + s * .02, 0, 2.62), .045, .04, 6)
    v = []
    for i in range(41):                                               # a red border under the ridge
        x = -2.0 + 4.0 * i / 40
        v += [(x, -.03, 2.46), (x, -.17, 2.24 - .05 * abs(math.sin(i * math.pi / 5)))]
    p.madder.add(v, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(40)])
    return p


def pavilion():
    """The commander's: 8 m wide, two poles, walls of printed cloth, an awning in front (toward -y)."""
    p = Part()
    n = 16
    P = [(-4.0, -2.0), (4.0, -2.0), (4.0, 2.2), (-4.0, 2.2)]
    ring = []
    for s in range(4):
        a, b = P[s], P[(s + 1) % 4]
        for i in range(n // 2): ring.append((a[0] + (b[0] - a[0]) * i / (n // 2), a[1] + (b[1] - a[1]) * i / (n // 2)))
    m = len(ring); rows = 7; v = []
    for j in range(rows + 1):
        t = j / rows
        for i, (x, y_) in enumerate(ring):
            tx = 1.7 if x > 0 else -1.7; w = 1 - (1 - t) ** 1.0
            if abs(x) < 1.7: tx = x
            z = 2.35 + 2.6 * t ** 1.55 + (.10 * math.sin(i * math.pi / 2) ** 2 if 0 < j < rows else 0)
            v.append((x + (tx - x) * w, y_ + (.1 - y_) * w, z))
    f = [(j * m + i, j * m + (i + 1) % m, (j + 1) * m + (i + 1) % m, (j + 1) * m + i) for j in range(rows) for i in range(m)]
    A = [q for q in f if (q[0] % m) // 2 % 2 == 0]; B = [q for q in f if (q[0] % m) // 2 % 2]
    p.madder.add(v, A); p.haldi.add(v, B)
    e = []                                                            # a scalloped valance
    for i in range(m):
        for q in (0, .5):
            a, b = ring[i], ring[(i + 1) % m]; x, y_ = a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q
            k = 1.012; e += [(x * k, y_ * k, 2.38), (x * k * 1.004, y_ * k * 1.004, 2.02 if q == 0 else 1.90)]
    q = len(e) // 2
    p.gold.add(e, [(i * 2, (i * 2 + 2) % len(e), (i * 2 + 3) % len(e), i * 2 + 1) for i in range(q)])
    for i in range(m):                                                # the walls: panels between thin poles; the middle of the front is open
        a, b = ring[i], ring[(i + 1) % m]
        if a[1] < -1.9 and b[1] < -1.9 and abs(a[0] + b[0]) / 2 < 1.6: continue
        (p.canvas if i % 2 else p.madder).add([(a[0], a[1], -.1), (b[0], b[1], -.1), (b[0], b[1], 2.36), (a[0], a[1], 2.36)], [(0, 1, 2, 3)])
        if i % 2 == 0: tube(p.wood, (a[0] * 1.01, a[1] * 1.01, -.2), (a[0] * 1.01, a[1] * 1.01, 2.4), .035, .03, 6)
    p.dark.add([(-1.5, -1.6, -.1), (1.5, -1.6, -.1), (1.5, -1.6, 2.3), (-1.5, -1.6, 2.3)], [(0, 1, 2, 3)])
    for x in (-1.7, 1.7):
        tube(p.wood, (x, .1, 4.8), (x, .1, 5.35), .05, .045, 8); p.gold.lathe((x, .1, 5.32), [(.05, 0), (.13, .10), (.07, .24), (.09, .30), (0, .52)], 10)
    cloth_roof(p, "haldi", -2.4, 2.4, -2.0, -4.1, 2.25, 2.42, .14, 14)
    v = []
    for i in range(57):
        x = -2.4 + 4.8 * i / 56
        v += [(x, -4.1, 2.26), (x, -4.12, 2.02 - .06 * abs(math.sin(i * math.pi / 7)))]
    p.madder.add(v, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(56)])
    for x in (-2.3, 2.3):
        tube(p.wood, (x, -4.05, -.2), (x, -4.05, 2.4), .045, .04, 8); p.gold.lathe((x, -4.05, 2.38), [(.04, 0), (.08, .06), (0, .22)], 8)
        tube(p.rope, (x, -4.05, 2.3), (x * 1.35, -5.0, 0), .014, .014, 4)
    slab(p.madder, -1.8, 1.8, -3.9, -1.7, .0, .035)                    # a carpet
    slab(p.haldi, -1.62, 1.62, -3.75, -1.8, .035, .045)
    return p


def rack():
    """Lances leaned together, and two shields against them."""
    p = Part()
    for i in range(6):
        a = TAU * i / 6 + .2
        a_, b_ = (math.cos(a) * .55, math.sin(a) * .55, 0), (-math.cos(a) * .16, -math.sin(a) * .16, 2.65)
        tube(p.wood, a_, b_, .020, .016, 6)
        d = Vector(b_) - Vector(a_); d.normalize(); e = Vector(b_)
        tube(p.iron, tuple(e), tuple(e + d * .10), .034, .040, 6); tube(p.iron, tuple(e + d * .10), tuple(e + d * .34), .040, .004, 6)
    tube(p.rope, (0, 0, 1.95), (0, 0, 2.10), .10, .10, 10)
    for a in (-1.9, -1.1):
        c = (math.cos(a) * .56, math.sin(a) * .56, .32); n = 14
        v = [(c[0] + math.cos(a) * .10, c[1] + math.sin(a) * .10, c[2])]
        for r_, d in ((.17, .08), (.31, .0)):
            for k in range(n):
                t = TAU * k / n; s = math.cos(t) * r_
                v.append((c[0] + math.cos(a) * d - math.sin(a) * s, c[1] + math.sin(a) * d + math.cos(a) * s, c[2] + math.sin(t) * r_))
        p.bark.add(v, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)] + [(1 + k, 1 + n + k, 1 + n + (k + 1) % n, 1 + (k + 1) % n) for k in range(n)])
        tube(p.gold, c, (c[0] + math.cos(a) * .13, c[1] + math.sin(a) * .13, c[2]), .05, .02, 8)
    return p


def campfire():
    p = Part()
    for i in range(11):
        a = TAU * i / 11
        rock(p, (math.cos(a) * .52, math.sin(a) * .52, .06), R.uniform(.11, .16), "trim")
    for i in range(6):
        a = TAU * i / 6 + .3
        tube(p.bark, (math.cos(a) * .46, math.sin(a) * .46, .06), (math.cos(a + 2.8) * .08, math.sin(a + 2.8) * .08, .34), .055, .045, 6)
    p.dark.lathe((0, 0, .015), [(.42, 0), (0, .03)], 14)
    return p


def torch():
    p = Part()
    tube(p.bark, (0, 0, -.5), (0, 0, 2.15), .045, .038, 7)
    p.iron.lathe((0, 0, 2.10), [(.05, 0), (.13, .06), (.17, .22), (.15, .22), (.05, .10), (0, .10)], 10)
    for i in range(4):
        a = TAU * i / 4; tube(p.wood, (math.cos(a) * .06, math.sin(a) * .06, 2.20), (math.cos(a + 2) * .07, math.sin(a + 2) * .07, 2.38), .028, .02, 5)
    return p


def cart():
    """A two-wheeled cart resting on its shaft, loaded with sacks, a chest and rolled bedding."""
    p = Part()
    for y_ in (-.72, .72): wheel(p, (0, y_, .62), .62, .10, 8)
    for y_ in (-.42, .42): tube(p.wood, (-1.35, y_, .86), (1.25, y_, .80), .055, .055, 7)
    tube(p.wood, (1.1, 0, .82), (3.3, 0, .16), .07, .05, 8); slab(p.wood, 3.1, 3.28, -.62, .62, .16, .27)
    slab(p.wood, -1.35, 1.2, -.58, .58, .88, .96)
    for y_ in (-.56, .56):
        for i in range(5): tube(p.wood, (-1.25 + i * .58, y_, .94), (-1.25 + i * .58, y_ * 1.12, 1.52), .028, .024, 5)
        tube(p.wood, (-1.35, y_ * 1.12, 1.50), (1.2, y_ * 1.12, 1.50), .035, .035, 6)
    for x, y_, z in ((-.95, -.25, .96), (-.95, .28, .96), (-.35, 0, .96), (-.7, .02, 1.30)):
        p.jute.lathe((x, y_, z), [(.18, 0), (.29, .08), (.30, .22), (.22, .34), (.08, .39), (.10, .45), (0, .45)], 12)
    slab(p.wood, .15, .85, -.38, .38, .96, 1.40); slab(p.iron, .13, .87, -.40, .40, 1.14, 1.19)
    for i, m in enumerate(("madder", "neel", "canvas")):
        tube(getattr(p, m), (.10 + i * .30, -.55, 1.55), (.10 + i * .30, .55, 1.55), .145, .145, 10)
    p.clay.lathe((-1.1, .02, 1.42), [(.08, 0), (.20, .10), (.22, .24), (.14, .36), (.09, .41), (.13, .47), (.10, .47)], 12)
    return p


def well():
    p = Part()
    p.stone.lathe((0, 0, -.2), [(1.05, 0), (1.05, .85), (1.12, .87), (1.12, 1.0), (.80, 1.0), (.80, .4)], 20)
    p.dark.lathe((0, 0, .15), [(.80, 0), (0, .0)], 20)
    for x in (-.95, .95):
        tube(p.bark, (x, 0, .6), (x * .92, 0, 2.35), .075, .065, 7)
    tube(p.bark, (-1.05, 0, 2.25), (1.05, 0, 2.28), .065, .06, 7)
    tube(p.wood, (-.06, 0, 2.06), (.06, 0, 2.06), .17, .17, 12)
    tube(p.rope, (0, .15, 2.04), (.02, .14, .85), .016, .016, 4)
    p.clay.lathe((1.45, -.35, 0), [(.08, 0), (.22, .11), (.25, .27), (.17, .42), (.10, .47), (.15, .54), (.12, .54)], 14)
    p.clay.lathe((1.88, -.05, 0), [(.07, 0), (.18, .09), (.20, .22), (.13, .35), (.08, .39), (.12, .45), (.10, .45)], 14)
    slab(p.trim, -1.9, 1.9, -1.7, 1.5, -.2, .03)
    return p


def scaffold():
    """6 m wide, 6.4 m high, against a wall behind it (+y)."""
    p = Part()
    for x in (-3, -1, 1, 3):
        for y_ in (-.55, .45):
            tube(p.bamboo, (x + R.uniform(-.06, .06), y_, -.3), (x + R.uniform(-.08, .08), y_, 6.6 + R.uniform(-.3, .5)), .050, .042, 6)
    for z in (1.9, 3.9, 5.9):
        for y_ in (-.55, .45): tube(p.bamboo, (-3.4, y_, z), (3.4, y_, z + R.uniform(-.06, .06)), .045, .042, 6)
        for i in range(4): slab(p.wood, -3.2, 3.2, -.48 + i * .23, -.29 + i * .23, z + .05, z + .09)
        for x in (-3, -1, 1, 3): tube(p.rope, (x, -.55, z - .07), (x, -.55, z + .07), .075, .075, 7)
    tube(p.bamboo, (-3, -.6, .1), (-1, -.6, 3.9), .04, .036, 6); tube(p.bamboo, (3, -.6, .1), (1, -.6, 3.9), .04, .036, 6)
    for i in range(12):                                               # a ladder
        tube(p.bamboo, (1.55, -.95 + i * .028, .25 + i * .32), (2.10, -.95 + i * .028, .25 + i * .32), .022, .022, 5)
    for x in (1.55, 2.10): tube(p.bamboo, (x, -.98, -.1), (x, -.60, 4.35), .034, .030, 6)
    return p


def mahal():
    """Three storeys on a terrace, 17 m wide, the front toward -y. The right half of the top is not finished."""
    p = Part()
    slab(p.stone, -10.0, 10.0, -5.0, 6.0, -2.4, 0); slab(p.trim, -10.15, 10.15, -5.15, 6.0, -.22, 0)
    for i in range(8): slab(p.trim, -1.8, 1.8, -5.0 - (i + 1) * .36, -5.0 - i * .36, -2.4, -.30 * (i + 1))
    W = ((-8.0, 8.0, -3.0, 5.0, 0, 3.7), (-6.6, 6.6, -2.2, 5.0, 3.7, 7.0), (-5.0, 1.2, -1.4, 5.0, 7.0, 9.8))
    for k, (x0, x1, y0, y1, z0, z1) in enumerate(W):
        slab(p.lime, x0, x1, y0, y1, z0, z1)
        slab(p.trim, x0 - .30, x1 + .30, y0 - .34, y1, z1 - .16, z1); slab(p.trim, x0 - .10, x1 + .10, y0 - .10, y1, z0, z0 + .24)
        n = (5, 5, 3)[k]; hw = (.95, .72, .62)[k]; h = (2.55, 2.1, 1.85)[k]
        for i in range(n):
            x = x0 + (x1 - x0) * (i + .5) / n
            q = arch(hw, h, 5, 20); z = z0 + .34
            p.dark.add([(x + ax, y0 - .015, z + az) for ax, az in q], [tuple(range(len(q)))])
            rib(p.trim, x, y0 - .02, q, .15, .12, z)
        if k < 2:                                                    # a pierced parapet on each terrace
            for i in range(int((x1 - x0) / .5)):
                x = x0 + .25 + i * .5; slab(p.lime, x - .17, x + .17, y0 - .30, y0 - .18, z1, z1 + .55)
            slab(p.trim, x0 - .30, x1 + .30, y0 - .36, y0 - .12, z1 + .55, z1 + .68)
    for x in (-3.9, .1): chhatri_at(p, (x, 1.0, 9.8), 1.05)
    for x, h in ((2.1, 1.9), (3.0, 1.25), (3.9, 1.6), (4.9, .85), (5.8, .5)):   # the walls of the last rooms, going up course by course
        slab(p.stone, x - .46, x + .46, -1.4, -.85, 7.0, 7.0 + h); slab(p.stone, 5.6, 6.2, -.8, 3.0, 7.0, 7.6)
    for x, y_ in ((-8.9, -4.0), (8.9, -4.0)): chhatri_at(p, (x, y_, 0), .85)
    return p


PARTS = {"stockade": stockade, "stockpost": stockpost, "stockleaf": stockleaf, "crib": crib, "ropepost": ropepost, "hut": hut, "hut_b": lambda: hut(4.0, 3.2, 8, False), "kothi": kothi,
         "tent": tent, "pavilion": pavilion, "rack": rack, "campfire": campfire, "torch": torch, "cart": cart, "well": well, "scaffold": scaffold, "mahal": mahal}
F.LEAST.update(hut=.40, hut_b=.40, tent=.45, pavilion=.45, mahal=.5, kothi=.4)
F.UVS.update(mud=2.0, canvas=1.4, clay=2.0, thatch=.8, bark=.9, bamboo=.7)
if __name__ == "__main__":
    for n in (F.only or PARTS):
        R.seed(n)
        finish(n, PARTS[n]())
