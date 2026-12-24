"""Kumbhalgarh as a kit of parts, in the manner of build_fort.py (same stone,
same materials, same baked shade):
great, kumbha          the wall from below: 13 m to the walk, and a pot-shaped bastion
walk, steps, drumtop   the wall walk: level, climbing 3 m, and over a bastion
ladder                 bamboo scaling ladder
pol, inner             the main gate from inside, and the wall beside it
leaf_l, leaf_r, beam   its doors as the guard sees them, and what bars them
polside                the palace gate, across the path, cut open toward the camera
temple, lamp, palace, rail

python -I build_kumbhal.py -- <out dir> [part ...]
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_fort import *
import build_fort as F

R = random.Random(1458)
TOP = 13.0                            # ground to walk
FAR, NEAR = 3.4, -1.75                # the walk's edges


def putlogs(p, rows, y, x0=-3.6, x1=3.6, n=4):
    """Holes left by the builders' scaffolding, and stains below them."""
    for z in rows:
        for i in range(n):
            x = x0 + (i + .5) * (x1 - x0) / n + R.uniform(-.25, .25)
            yy = y(z) - .012
            p.dark.add([(x - .09, yy, z), (x + .09, yy, z), (x + .09, yy, z + .17), (x - .09, yy, z + .17)], [(0, 1, 2, 3)])


def face(z):
    """The outer face leans back as it rises."""
    return float(np.interp(z, [-2, 0, 1.1, 1.15, 6.5, 11.2], [-2.15, -1.9, -1.72, -1.55, -.85, -.30]))


def great():
    p = Part()
    v = []
    zs = (-2, 0, 1.1, 1.15, 3, 5, 6.5, 8.5, 10, 11.2)
    for z in zs:
        v += [(-4, face(z), z), (4, face(z), z)]
    p.stone.add(v, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(len(zs) - 1)])
    putlogs(p, (3.0, 5.6, 8.2), face)
    slab(p.trim, -4, 4, -.62, 1.2, 11.2, 11.42)
    for i in range(9):
        x = -4 + (i + .5) * 8 / 9
        p.trim.add([(x - .13, -.28, 10.5), (x + .13, -.28, 10.5), (x + .13, -.60, 11.2), (x - .13, -.60, 11.2), (x - .13, -.2, 11.2), (x + .13, -.2, 11.2)], [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2)])
    slab(p.stone, -4, 4, -.48, 1.2, 11.42, TOP)
    slab(p.trim, -4, 4, -.54, 1.2, TOP, TOP + .12)
    merlons(p, -4, 4, -.18, TOP + .12, 1.25, 1.6, .55)
    for i in range(7):                                               # slits for matchlocks, angled down
        x = -4 + (i + .5) * 8 / 7
        slab(p.dark, x - .07, x + .07, -.50, -.46, 11.75, 12.45)
    return p


def kumbha():
    p = Part()
    prof = [(6.1, -2), (5.75, 0), (5.45, 1.1), (5.25, 1.15), (5.2, 3.2), (4.95, 5.2), (4.55, 7.2), (4.2, 9.2), (4.02, 10.6), (4.0, 11.2)]
    p.stone.lathe((0, 0, 0), prof, 40)
    p.trim.lathe((0, 0, 0), [(4.02, 11.1), (4.34, 11.25), (4.34, 11.42), (4.1, 11.46)], 40)
    p.stone.lathe((0, 0, 0), [(4.16, 11.42), (4.16, TOP), (0, TOP)], 40)
    p.trim.lathe((0, 0, 0), [(4.2, TOP - .02), (4.26, TOP + .06), (4.1, TOP + .12)], 40)
    n = 20
    for i in range(n):
        a = TAU * i / n
        p.stone.merlon((3.9 * math.cos(a), 3.9 * math.sin(a), TOP + .1), 1.06, 1.6, .5, a + math.pi / 2)
        if math.sin(a) < .15:
            c, s = math.cos(a), math.sin(a)
            p.trim.box((4.16 * c, 4.16 * s, 10.75), (.34, .24, .42), a)          # brackets
            p.dark.box((4.165 * c, 4.165 * s, 11.8), (.03, .14, .66), a)
            p.dark.box((4.155 * c, 4.155 * s, TOP + .4), (.03, .10, .55), a)
    for k, z in ((-2, 6.0), (0, 6.6), (2, 6.0), (-1, 3.0), (1, 3.0)):
        a = -math.pi / 2 + k * .42
        r = float(np.interp(z, [q[1] for q in prof], [q[0] for q in prof])) + .01
        p.dark.box((r * math.cos(a), r * math.sin(a), z), (.05, .24, .26), a)
    return p


def curb(p, x0, x1, z0=0.0, z1=None):
    """The inner edge: a low kerb of uneven blocks, worn and in places gone."""
    z1 = z0 if z1 is None else z1
    x = x0
    while x < x1 - .05:
        w = min(R.uniform(.5, 1.05), x1 - x)
        z = z0 + (z1 - z0) * ((x + w / 2 - x0) / (x1 - x0))
        h = R.uniform(.10, .24) if R.random() > .12 else .02
        slab(p.trim, x + .012, x + w - .012, NEAR - .16, NEAR + .24, z - .5, z + h)
        x += w


def inside(p, x0, x1, top):
    """The wall's inner face, falling away below the walk."""
    zs = (0, -.6, -2.2, -4.5, -8)
    ys = (NEAR, NEAR - .03, NEAR - .16, NEAR - .42, NEAR - .8)
    n = 5
    v = []
    for z, y_ in zip(zs, ys):
        for i in range(n):
            x = x0 + (x1 - x0) * i / (n - 1)
            v.append((x, y_, top(x) + z - (.02 if z == 0 else 0)))
    p.stone.add(v, [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(len(zs) - 1) for i in range(n - 1)])


def parapet(p, x0, x1, z, y_=FAR):
    slab(p.stone, x0, x1, y_, y_ + .62, z - 1.2, z + .46)
    slab(p.trim, x0, x1, y_ - .05, y_ + .66, z + .46, z + .55)
    n = max(1, round((x1 - x0) / 1.33))
    s = (x1 - x0) / n
    for i in range(n):
        x = x0 + (i + .5) * s
        p.stone.merlon((x, y_ + .3, z + .55), s * .70, .84, .46, 0)
        slab(p.dark, x - .05, x + .05, y_ + .06, y_ + .075, z + .70, z + 1.0)


def flags(p, x0, x1, z, y0=NEAR, y1=FAR + .1):
    """The walk itself: big flags, no two quite level."""
    x = x0
    while x < x1 - .02:
        w = min(R.uniform(.8, 1.35), x1 - x)
        if x1 - x - w < .3:
            w = x1 - x
        y_ = y0
        while y_ < y1 - .02:
            d = min(R.uniform(.8, 1.3), y1 - y_)
            if y1 - y_ - d < .3:
                d = y1 - y_
            dz = R.uniform(-.018, .0)
            p.stone.add([(x + .012, y_ + .012, z + dz), (x + w - .012, y_ + .012, z + dz), (x + w - .012, y_ + d - .012, z + dz), (x + .012, y_ + d - .012, z + dz)], [(0, 1, 2, 3)])
            y_ += d
        x += w
    p.dark.add([(x0, y0, z - .035), (x1, y0, z - .035), (x1, y1, z - .035), (x0, y1, z - .035)], [(0, 1, 2, 3)])


def walk():
    p = Part()
    flags(p, -4, 4, 0)
    curb(p, -4, 4)
    inside(p, -4, 4, lambda x: 0)
    parapet(p, -4, 4, 0)
    return p


RISE, N = 3.0, 15


def steps():
    p = Part()
    flags(p, -4, -3, 0); flags(p, 3, 4, RISE)
    h = RISE / N
    for i in range(N):
        x = -3 + 6 * i / N
        slab(p.stone, x, x + 6 / N + .01, NEAR, FAR + .1, RISE * i / N - .3, RISE * i / N + h)
        slab(p.trim, x - .03, x + .10, NEAR, FAR + .1, RISE * (i + 1) / N - .055, RISE * (i + 1) / N + .004)      # worn nosings
    top = lambda x: float(np.interp(x, [-3, 3], [0, RISE]))
    curb(p, -4, -3); curb(p, -3, 3, 0, RISE); curb(p, 3, 4, RISE)
    inside(p, -4, -3, top); inside(p, -3, 3, top); inside(p, 3, 4, top)
    for k in range(4):                                               # the parapet climbs in four stages
        x0 = -4 + 2 * k
        parapet(p, x0, x0 + 2, top(x0 + 2) if k < 3 else RISE)
    return p


def drumtop():
    """The walk where it widens over a bastion."""
    p = Part()
    flags(p, -4, 4, 0)
    curb(p, -4, 4)
    inside(p, -4, 4, lambda x: 0)
    r, n = 4.0, 22
    c = (0, FAR)
    ring = [(c[0] + r * math.cos(math.pi * i / n), c[1] + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for k in range(4):                                               # paving in rings
        a, b = k / 4, (k + 1) / 4
        v = [(x * a, c[1] + (y_ - c[1]) * a, -.006 * (k % 2)) for x, y_ in ring] + [(x * b, c[1] + (y_ - c[1]) * b, -.006 * (k % 2)) for x, y_ in ring]
        p.stone.add(v, [(i, n + 1 + i, n + 2 + i, i + 1) for i in range(n)])
    for i in range(n):
        a = math.pi * (i + .5) / n
        x, y_ = c[0] + (r + .1) * math.cos(a), c[1] + (r + .1) * math.sin(a)
        p.stone.box((x, y_, -1.2), (.5, math.pi * r / n * 1.08, 1.66), a)
        p.trim.box((x, y_, .46), (.6, math.pi * r / n * 1.08, .09), a)
        if i % 2 == 0:
            p.stone.merlon((x, y_, .55), .86, .84, .42, a + math.pi / 2)
    return p


def ladder():
    p = Part()
    L = 14.4
    for s in (-1, 1):
        n = 9
        for i in range(n):                                           # bamboo swells at its joints
            a, b = L * i / n, L * (i + 1) / n
            w = lambda q: s * (.27 - .035 * q / L) + .012 * math.sin(q * 1.7 + s)
            tube(p.bamboo, (w(a), 0, a), (w(b), 0, b), .040, .036, 7)
            tube(p.bamboo, (w(b), 0, b - .03), (w(b), 0, b + .03), .046, .046, 7)
    for i in range(int(L / .36)):
        z = .3 + i * .36
        if z > L - .15:
            break
        t = R.uniform(-.02, .02)
        tube(p.bamboo, (-.33, .0, z - t), (.33, .0, z + t), .022, .020, 6)
        for s in (-1, 1):
            tube(p.rope, (s * (.27 - .035 * z / L) - .04, -.01, z - .035), (s * (.27 - .035 * z / L) + .04, .01, z + .035), .043, .043, 6)
    return p


PW, PH = 1.75, 4.5                    # the same doors as Dewair's fit


def pol():
    """The main gate from inside the fort."""
    p = Part()
    a, big = arch(PW, PH), arch(2.7, 6.3)
    panel(p.stone, 0, -5.2, 5.2, 7.7, big, -.9, -.1)
    panel(p.trim, 0, -2.8, 2.8, 6.4, a, -.1, .7)
    rib(p.trim, 0, -.9, big, .24, .12)
    rib(p.stone, 0, -.1, a, .16, .10)
    slab(p.stone, -PW - .7, -PW, .7, 5.4, 0, 5.2); slab(p.stone, PW, PW + .7, .7, 5.4, 0, 5.2)
    slab(p.stone, -PW - .7, PW + .7, .7, 5.4, PH, 5.2)
    for s in (-1, 1):                                                # square buttresses, a niche in each
        slab(p.stone, s * 6.6 - 1.4, s * 6.6 + 1.4, -1.5, 3, 0, 8.4)
        slab(p.trim, s * 6.6 - 1.5, s * 6.6 + 1.5, -1.6, 3, 8.4, 8.6)
        slab(p.trim, s * 6.6 - 1.48, s * 6.6 + 1.48, -1.58, -1.4, .9, 1.05)
        q = arch(.62, 1.9, 5, 30, .6)
        p.dark.add([(s * 6.6 + x, -1.51, 2.6 + z) for x, z in q], [tuple(range(len(q)))])
        rib(p.trim, s * 6.6, -1.5, q, .14, .12, 2.6)
        slab(p.trim, s * 6.6 - .85, s * 6.6 + .85, -1.75, -1.45, 2.45, 2.6)
        chhatri_at(p, (s * 6.6, .2, 8.6), 1.05)
        for b in ((s * 2.05), ):                                     # the sockets that hold the beam
            slab(p.iron, b - .16, b + .16, -.42, -.1, 1.45, 1.55); slab(p.iron, b - .16, b + .16, -.46, -.40, 1.45, 1.95)
    slab(p.trim, -5.2, 5.2, -1.05, 3, 7.7, 7.95)
    for i in range(5):                                               # an arcade over the arch
        x = (i - 2) * 2.0
        q = [(u, 7.95 + v) for u, v in arch(.72, 1.55, 7, 42, .55)]
        q[0], q[-1] = (q[0][0], 7.95), (q[-1][0], 7.95)
        panel(p.stone, x, x - 1.0, x + 1.0, 10.0, q, -.75, -.45)
    slab(p.dark, -5, 5, .6, .7, 7.95, 9.9)
    for i in range(6):
        p.trim.lathe(((i - 2.5) * 2.0, -.68, 7.95), [(.19, 0), (.12, .15), (.10, .9), (.17, 1.05)], 8)
    v = [(-5.5, -1.75, 9.75), (5.5, -1.75, 9.75), (5.2, -.7, 10.1), (-5.2, -.7, 10.1), (-5.5, -1.75, 9.67), (5.5, -1.75, 9.67)]
    p.trim.add(v, [(0, 1, 2, 3), (4, 5, 1, 0), (4, 0, 3), (5, 2, 1)])
    slab(p.stone, -5.2, 5.2, -.7, 3, 10.0, 10.5)
    merlons(p, -5.2, 5.2, -.45, 10.5, 1.0, 1.05, .4)
    return p


def leaf(side):
    """The same door seen from inside: planks, five battens and a brace. Hinged at x = 0."""
    p = Part()
    a = arch(PW, PH, n=24)
    half = [(x + PW, z) for x, z in a if x <= .001]
    half.append((PW, 0))
    n = len(half)
    v = [(x, y_, z) for y_ in (0, .12) for x, z in half]
    p.wood.add(v, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)])
    top = lambda x: float(np.interp(x, [q[0] for q in half[:-1]], [q[1] for q in half[:-1]]))
    for i in range(1, 7):
        x = PW * i / 7
        slab(p.dark, x - .011, x + .011, -.006, 0, .02, top(x) - .05)
    for z in (.30, 1.05, 2.15, 2.95):
        x0 = .04
        while top(x0) < z + .22: x0 += .04
        slab(p.wood, x0, PW - .03, -.10, 0, z, z + .20)
        for k in range(5):
            x = x0 + .10 + (PW - x0 - .22) * k / 4
            tube(p.iron, (x, -.10, z + .10), (x, -.125, z + .10), .035, .02, 6)
    p.wood.add([(.16, -.07, 1.25), (.36, -.07, 1.25), (1.62, -.07, 2.15), (1.42, -.07, 2.15), (.16, 0, 1.25), (.36, 0, 1.25), (1.62, 0, 2.15), (1.42, 0, 2.15)], [(0, 1, 2, 3), (0, 4, 5, 1), (1, 5, 6, 2), (3, 2, 6, 7), (0, 3, 7, 4)])
    for z in (.45, 2.55):                                            # hinge straps
        slab(p.iron, 0, .85, -.115, -.10, z - .05, z + .05)
    if side < 0:
        for b in p.b.values():
            b.v = [(-x, y_, z) for x, y_, z in b.v]; b.f = [tuple(reversed(q)) for q in b.f]
    return p


def beam():
    """The squared trunk that bars the gate, about its own middle."""
    p = Part()
    v, f = [], []
    n = 9
    for i in range(n):
        x = -2.55 + 5.1 * i / (n - 1)
        r = .15 + .012 * math.sin(i * 2.1)
        v += [(x, -r, -r * .9), (x, r, -r), (x, r * .95, r), (x, -r, r * .92)]
    for i in range(n - 1):
        for k in range(4): f.append((i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k))
    f += [(3, 2, 1, 0), tuple((n - 1) * 4 + k for k in range(4))]
    p.wood.add(v, f)
    for x in (-2.4, -1.2, 0, 1.2, 2.4):
        slab(p.iron, x - .06, x + .06, -.175, .175, -.175, .175)
    return p


def inner():
    """8 m of the great wall's inside: deep arched bays for the guard, the walk above."""
    p = Part()
    for i in range(2):
        x = (i - .5) * 4
        a = arch(1.45, 3.6, 0, 20, .55)
        panel(p.stone, x, x - 2, x + 2, 8.6, a, -.5, .4)
        rib(p.trim, x, -.5, a, .18, .10)
        slab(p.dark, x - 1.5, x + 1.5, 2.0, 2.1, 0, 3.8)
        slab(p.stone, x - 2, x - 1.45, .4, 2.1, 0, 4.0); slab(p.stone, x + 1.45, x + 2, .4, 2.1, 0, 4.0)
    slab(p.trim, -4, 4, -.62, 0, 4.9, 5.08)
    putlogs(p, (6.2, 7.5), lambda z: -.5)
    slab(p.trim, -4, 4, -.72, 2.4, 8.6, 8.8)
    curbz = 8.8
    for i in range(7):
        slab(p.stone, -4 + i * 8 / 7 + .04, -4 + (i + 1) * 8 / 7 - .04, -.62, -.36, curbz, curbz + R.uniform(.28, .42))
    slab(p.stone, -4, 4, 2.2, 2.8, 8.8, 9.5)
    merlons(p, -4, 4, 2.5, 9.5, 1.25, 1.4, .5)
    return p


def polside():
    """The palace gate stands across the path: the half toward the camera is left out."""
    p = Part()
    D, AH = 1.3, 4.5
    a = arch(PW, AH, n=24)
    half = [(x, z) for x, z in a if x >= -.001]                      # crown to far springing
    top = 6.6
    for sx in (-D, D):                                               # its two faces, x = -D and x = D
        v = [(sx, q[0], q[1]) for q in half] + [(sx, q[0], top) for q in half]
        n = len(half)
        p.stone.add(v, [(i, i + 1, n + i + 1, n + i) if sx < 0 else (n + i, n + i + 1, i + 1, i) for i in range(n - 1)])
        slab(p.trim, sx - (.10 if sx < 0 else 0), sx + (0 if sx < 0 else .10), -.35, 6.4, 5.35, 5.55)
        for i in range(len(half) - 1):                               # a moulding round the arch
            (y0, z0), (y1, z1) = half[i], half[i + 1]
            tube(p.trim, (sx, y0 + .06, z0 + .06), (sx, y1 + .06, z1 + .06), .10, .10, 6)
    v = [(-D, q[0], q[1]) for q in half] + [(D, q[0], q[1]) for q in half]
    n = len(half)
    p.stone.add(v, [(i, n + i, n + i + 1, i + 1) for i in range(n - 1)])                                            # soffit
    slab(p.stone, -D, D, -.35, 0, AH - .02, top)                                                                     # the cut end of the vault
    slab(p.stone, -D, D, PW, 6.4, 0, top)
    slab(p.trim, -D - .14, D + .14, -.42, 6.4, top, top + .18)
    for i in range(6):                                               # battlements along both faces
        for sx in (-D + .2, D - .2):
            p.stone.merlon((sx, .15 + i * 1.12, top + .18), .96, 1.05, .36, math.pi / 2)
    c = (0, 4.9, 0)                                                  # and a round tower at its shoulder
    p.stone.lathe(c, [(2.55, 0), (2.45, .8), (2.3, .84), (2.05, 6.8)], 32)
    p.trim.lathe(c, [(2.18, 6.8), (2.24, 7.0), (2.05, 7.06)], 32)
    p.stone.lathe(c, [(2.05, 7.06), (2.05, 8.6), (0, 8.6)], 32)
    for i in range(13):
        a_ = TAU * i / 13
        p.stone.merlon((2.0 * math.cos(a_), 4.9 + 2.0 * math.sin(a_), 8.6), .82, .95, .34, a_ + math.pi / 2)
    for k in range(-3, 1):
        a_ = -math.pi / 2 + k * .7 + .35
        p.dark.box((2.06 * math.cos(a_), 4.9 + 2.06 * math.sin(a_), 7.35), (.05, .34, .8), a_)
    return p


def shikhara(p, c, r, h, m="stone"):
    """The curved temple tower: a square with stepped-out faces, narrowing to a ribbed disc."""
    q = [(1, .30), (1, -.30), (.88, -.30), (.88, -.62), (.74, -.62), (.74, -.74), (.62, -.74), (.62, -.88), (.30, -.88), (.30, -1)]
    ring = [(x * math.cos(k * math.pi / 2) - y_ * math.sin(k * math.pi / 2), x * math.sin(k * math.pi / 2) + y_ * math.cos(k * math.pi / 2)) for k in (0, 3, 2, 1) for x, y_ in q]
    n = len(ring)
    rows = 13
    b = getattr(p, m)
    v, f = [], []
    for j in range(rows + 1):
        for e in (0, 1):                                             # each course overhangs a little
            t = min(1, (j + e * .82) / rows)
            s = r * (1 - .66 * t ** 1.9) * (1.0 if e == 0 else .975)
            v += [(c[0] + x * s, c[1] + y_ * s, c[2] + h * t) for x, y_ in ring]
    for j in range(2 * rows + 1):
        for i in range(n):
            k = (i + 1) % n
            f.append((j * n + k, j * n + i, (j + 1) * n + i, (j + 1) * n + k))
    b.add(v, f)
    z = c[2] + h
    p.trim.lathe((c[0], c[1], z), [(r * .24, 0), (r * .24, r * .10), (r * .46, r * .16), (r * .50, r * .28), (r * .44, r * .40), (r * .18, r * .44)], 20)
    p.gold.lathe((c[0], c[1], z + r * .44), [(r * .09, 0), (r * .19, r * .12), (r * .10, r * .28), (r * .13, r * .36), (r * .03, r * .5), (0, r * .74)], 10)


def temple():
    p = Part()
    slab(p.trim, -3.4, 5.6, -2.7, 2.7, 0, .35); slab(p.stone, -3.2, 5.3, -2.5, 2.5, .35, 1.0); slab(p.trim, -3.3, 5.4, -2.6, 2.6, 1.0, 1.14)
    slab(p.stone, -1.75, 1.75, -1.75, 1.75, 1.14, 3.4)
    for z in (1.5, 2.2, 3.2):
        slab(p.trim, -1.86, 1.86, -1.86, 1.86, z, z + .12)
    q = arch(.42, 1.2, n=12)
    p.dark.add([(x, -1.88, 1.75 + z) for x, z in q], [tuple(range(len(q)))])
    rib(p.trim, 0, -1.86, q, .12, .10, 1.75)
    shikhara(p, (0, 0, 3.4), 1.9, 5.6)
    for x in (2.5, 4.9):                                             # an open porch
        for y_ in (-1.9, 1.9):
            p.trim.lathe((x, y_, 1.14), [(.24, 0), (.24, .2), (.15, .3), (.14, 1.5), (.22, 1.75), (.27, 1.95)], 10)
    slab(p.trim, 1.6, 5.3, -2.35, 2.35, 3.1, 3.35)
    for i in range(5):
        k = 1 - i / 5
        slab(p.stone, 3.6 - 1.7 * k, 3.6 + 1.7 * k, -2.1 * k, 2.1 * k, 3.35 + i * .3, 3.65 + i * .3)
    p.gold.lathe((3.6, 0, 4.85), [(.10, 0), (.2, .12), (.08, .3), (0, .6)], 8)
    for i in range(3):
        slab(p.stone, 5.4 + i * .3, 5.7 + i * .3, -1.0, 1.0, 0, 1.0 - i * .3)
    return p


def lamp():
    """The great lamp: a stepped plinth, a carved post and an iron bowl on it."""
    p = Part()
    for i in range(3):
        slab(p.trim if i % 2 else p.stone, -1.25 + i * .24, 1.25 - i * .24, -1.25 + i * .24, 1.25 - i * .24, i * .24, (i + 1) * .24)
    p.stone.lathe((0, 0, .72), [(.46, 0), (.46, .16), (.30, .28), (.26, .72), (.36, .86), (.36, .98), (.28, 1.06), (.44, 1.26), (.62, 1.38), (.62, 1.46), (0, 1.46)], 16)
    p.iron.lathe((0, 0, 2.18), [(.20, 0), (.52, .08), (.86, .30), (.98, .56), (1.04, .58), (1.02, .64), (.90, .60), (.70, .34), (0, .22)], 28)
    for i in range(4):
        a = TAU * (i + .5) / 4
        tube(p.iron, (math.cos(a) * .99, math.sin(a) * .99, 2.76), (math.cos(a) * 1.20, math.sin(a) * 1.20, 2.86), .05, .03, 6)
    p.cloth.lathe((0, 0, 2.5), [(.72, 0), (.60, .12), (.2, .2), (0, .2)], 18)
    return p


def jharokha(p, x, y_, z, w=.95):
    """A window that stands out from the wall, under a curved roof."""
    slab(p.trim, x - w, x + w, y_ - .85, y_, z, z + .18)
    for s in (-1, 1):
        p.trim.add([(x + s * w * .6 - .1, y_, z - .9), (x + s * w * .6 + .1, y_, z - .9), (x + s * w * .6 + .1, y_ - .8, z), (x + s * w * .6 - .1, y_ - .8, z), (x + s * w * .6 - .1, y_, z), (x + s * w * .6 + .1, y_, z)], [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2)])
    slab(p.stone, x - w + .05, x + w - .05, y_ - .80, y_ - .70, z + .18, z + .72)
    for s in (-1, -.33, .33, 1):
        p.trim.lathe((x + s * (w - .1), y_ - .75, z + .72), [(.07, 0), (.05, .08), (.045, .95), (.08, 1.05)], 6)
    slab(p.dark, x - w + .1, x + w - .1, y_ - .10, y_ - .02, z + .7, z + 1.8)
    v = []
    for i in range(9):                                               # the bent "bangla" roof
        t = i / 8 * 2 - 1
        u = x + t * (w + .28); q = z + 1.78 + .42 * (1 - t * t)
        v += [(u, y_ - 1.18, q - .16), (u, y_ - .45, q + .20), (u, y_, q + .20)]
    p.trim.add(v, [(i * 3 + j, i * 3 + 3 + j, i * 3 + 4 + j, i * 3 + 1 + j) for i in range(8) for j in range(2)])
    p.gold.lathe((x, y_ - .5, z + 2.38), [(.05, 0), (.10, .08), (.03, .2), (0, .36)], 8)


def palace():
    """The old palace: two plain storeys, 18 m wide."""
    p = Part()
    door_ = arch(1.35, 3.3, 7, 42, .6)
    door_[0], door_[-1] = (door_[0][0], 0), (door_[-1][0], 0)
    panel(p.stone, 0, -9, 9, 5.0, door_, -.4, .1)
    rib(p.trim, 0, -.4, door_, .20, .14)
    slab(p.dark, -1.6, 1.6, 1.6, 1.7, 0, 3.6)
    slab(p.trim, -9.1, 9.1, -.55, 0, 0, .45); slab(p.trim, -1.35, 1.35, -.56, .2, 0, .06)
    for s in (-1, 1):
        for x in (3.2, 5.6, 8.0):
            q = arch(.46, 1.5, 0, 12, .6)
            p.dark.add([(s * x + u, -.412, 1.5 + v) for u, v in q], [tuple(range(len(q)))])
            rib(p.trim, s * x, -.40, q, .11, .08, 1.5)
            slab(p.trim, s * x - .75, s * x + .75, -.72, -.4, 3.35, 3.43)
    slab(p.trim, -9.15, 9.15, -.72, 3, 5.0, 5.2)
    for i in range(18):
        x = -9 + (i + .5)
        slab(p.trim, x - .07, x + .07, -.66, -.4, 4.75, 5.0)
    slab(p.stone, -8.8, 8.8, -.25, 3, 5.2, 9.4)
    for x in (-6.2, 0, 6.2):
        jharokha(p, x, -.25, 6.2, 1.15 if x == 0 else .95)
    for x in (-3.1, 3.1, -8.0, 8.0):
        q = arch(.40, 1.3, 0, 12, .6)
        p.dark.add([(x + u, -.262, 6.7 + v) for u, v in q], [tuple(range(len(q)))])
        rib(p.trim, x, -.25, q, .10, .08, 6.7)
    slab(p.trim, -8.95, 8.95, -.45, 3, 9.4, 9.6)
    merlons(p, -8.8, 8.8, -.1, 9.6, .9, .8, .3)
    for x in (-7.2, 7.2):
        chhatri_at(p, (x, 1.2, 9.6), 1.15)
    chhatri_at(p, (0, 1.6, 9.6), 1.6)
    return p


def rail():
    """The terrace's edge: 8 m of low pierced parapet between posts."""
    p = Part()
    slab(p.trim, -4, 4, -.16, .30, -.6, .16)
    slab(p.trim, -4, 4, -.14, .28, .86, 1.0)
    for i in range(5):
        x = -4 + i * 2
        slab(p.stone, x - .17, x + .17, -.18, .32, .16, 1.12)
        p.stone.lathe((x, .07, 1.12), [(.15, 0), (.19, .08), (.12, .22), (0, .34)], 8)
    for i in range(20):
        x = -4 + (i + .5) * .4
        if abs((x + 4) % 2 - 1) < .82:
            slab(p.stone, x - .045, x + .045, .0, .12, .16, .86)
    slab(p.stone, -4, 4, .02, .10, .46, .54)
    slab(p.stone, -4, 4, -.1, .4, -5, -.6)
    return p


PARTS = {"great": great, "kumbha": kumbha, "walk": walk, "steps": steps, "drumtop": drumtop, "ladder": ladder, "pol": pol, "inner": inner,
         "polside": polside, "leaf_l": lambda: leaf(1), "leaf_r": lambda: leaf(-1), "beam": beam, "temple": temple, "lamp": lamp, "palace": palace, "rail": rail}
F.LEAST.update(great=.5, kumbha=.4, inner=.3, pol=.24)
if __name__ == "__main__":
    for n in (F.only or PARTS):
        R.seed(n)
        finish(n, PARTS[n]())
