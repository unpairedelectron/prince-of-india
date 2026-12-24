"""The Mughal post at Dewair as a kit of parts, one GLB each:
wall, bastion, gatehouse, door leaves, hall, gallery, chhatri, ram, gun,
brazier, beacon, stores.

python -I build_fort.py -- <out dir> [part ...]
Every part faces the camera (-Y here, +Z in Godot) with its foot at z = 0.
Materials are read by scripts/side/fort_kit.gd: stone, trim, dark, wood, iron,
gold, cloth. Vertex colour holds baked occlusion.
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *
import bmesh
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
out, only = args[0], args[1:]
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
TAU = 2 * math.pi


class Part:
    """One prop: a Builder per material."""
    def __init__(self):
        self.b = {}

    def __getattr__(self, k):
        return self.b.setdefault(k, Builder())


def arch(hw, h, cusps=0, n=20, spring=.56, R=1.35):
    """A pointed arch from (-hw,0) over the top to (hw,0): list of (x, z)."""
    s = h * spring
    r = hw * R
    peak = math.sqrt(r * r - (r - hw) ** 2)
    pts = []
    for i in range(n + 1):
        t = i / n * 2 - 1
        x = t * hw
        z = s + math.sqrt(max(0, r * r - (abs(x) + r - hw) ** 2)) / peak * (h - s)
        if cusps:
            k = abs(math.sin((i / n) * math.pi * cusps))
            d = (1 - k) * hw * .13
            m = math.hypot(x, z - s) or 1
            x -= x / m * d; z -= (z - s) / m * d
        pts.append((x, z))
    return [(-hw, 0)] + pts + [(hw, 0)] if not cusps else [(-hw * .985, 0)] + pts + [(hw * .985, 0)]


def panel(b, cx, x0, x1, top, pts, y0, y1, z0=0):
    """A wall from x0 to x1 with an arched opening; its inner side is built too."""
    P = [(max(x0, min(x1, cx + x)), z) for x, z in pts]
    v, f = [], []
    n = len(P)
    for y in (y0, y1):
        v += [(x, y, z) for x, z in P]
        v += [(x, y, top) for x, z in P]
    for i in range(n - 1):
        f.append((i, i + 1, n + i + 1, n + i))                       # front
        f.append((2 * n + i + 1, 2 * n + i, 3 * n + i, 3 * n + i + 1))
        f.append((i + 1, i, 2 * n + i, 2 * n + i + 1))               # intrados
        f.append((n + i, n + i + 1, 3 * n + i + 1, 3 * n + i))       # top
    b.add(v, f)
    for a, c in ((x0, P[0][0]), (P[-1][0], x1)):
        if c - a > .01:
            b.box(((a + c) / 2, (y0 + y1) / 2, z0), (c - a, abs(y1 - y0), top - z0))


def rib(b, cx, y, pts, w, d, z0=0.0):
    """A moulding that follows an arch."""
    v, f = [], []
    for i, (x, z) in enumerate(pts):
        p, q = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        tx, tz = q[0] - p[0], q[1] - p[1]
        m = math.hypot(tx, tz) or 1
        nx, nz = -tz / m, tx / m
        for off, dy in ((0, 0), (0, -d), (w, -d), (w, 0)):
            v.append((cx + x + nx * off, y + dy, z0 + z + nz * off))
    for i in range(len(pts) - 1):
        for k in range(3):
            a = i * 4 + k
            f.append((a, a + 4, a + 5, a + 1))
    b.add(v, f)


def slab(b, x0, x1, y0, y1, z0, z1):
    b.box(((x0 + x1) / 2, (y0 + y1) / 2, z0), (x1 - x0, y1 - y0, z1 - z0))


def merlons(p, x0, x1, y, z, w=1.0, h=1.15, d=.42):
    n = max(1, round((x1 - x0) / (w * 1.12)))
    s = (x1 - x0) / n
    for i in range(n):
        x = x0 + (i + .5) * s
        p.stone.merlon((x, y, z), s * .88, h, d, 0)
        slab(p.dark, x - .045, x + .045, y - d / 2 - .012, y - d / 2 + .02, z + .22, z + .62)   # loophole


def tube(b, a, c, r0, r1=None, seg=10):
    a, c = Vector(a), Vector(c)
    d = (c - a).normalized(); s = d.orthogonal().normalized(); u = d.cross(s)
    r1 = r0 if r1 is None else r1
    v = [p + (s * math.cos(TAU * i / seg) + u * math.sin(TAU * i / seg)) * r for p, r in ((a, r0), (c, r1)) for i in range(seg)]
    f = [(i, (i + 1) % seg, seg + (i + 1) % seg, seg + i) for i in range(seg)] + [tuple(range(seg - 1, -1, -1)), tuple(range(seg, 2 * seg))]
    b.add([tuple(x) for x in v], f)


def wheel(p, c, r, w=.12, spokes=10):
    n = 22
    v, f = [], []
    for i in range(n):
        a = TAU * i / n
        for rr, x in ((r, -w / 2), (r, w / 2), (r * .84, w / 2), (r * .84, -w / 2)):
            v.append((c[0] + math.cos(a) * rr, c[1] + x, c[2] + math.sin(a) * rr))
    for i in range(n):
        k = (i + 1) % n
        for j in range(4):
            f.append((i * 4 + j, k * 4 + j, k * 4 + (j + 1) % 4, i * 4 + (j + 1) % 4))
    p.wood.add(v, f)
    for i in range(spokes):
        a = TAU * i / spokes
        tube(p.wood, c, (c[0] + math.cos(a) * r * .88, c[1], c[2] + math.sin(a) * r * .88), .035, .03, 5)
    tube(p.iron, (c[0], c[1] - w, c[2]), (c[0], c[1] + w, c[2]), .10, .10, 10)


# ---------------------------------------------------------------- the parts
def wall():
    """8 m of curtain wall, 6.2 m to the walk."""
    p = Part()
    v = []
    for y, z in ((-.50, 0), (-.42, .7), (-.30, .72), (0, 4.9)):       # battered face with a plinth
        v += [(-4, y, z), (4, y, z)]
    p.stone.add(v, [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6)])
    slab(p.trim, -4, 4, -.10, 1.6, 4.9, 5.12)
    slab(p.stone, -4, 4, 0, 1.6, 5.12, 6.0)
    slab(p.trim, -4, 4, -.13, 1.6, 6.0, 6.2)
    merlons(p, -4, 4, .22, 6.2)
    for i in range(7):                                              # brackets under the string course
        x = -3.43 + i * 1.143
        slab(p.trim, x - .10, x + .10, -.09, .06, 4.62, 4.9)
    for x in (-2.3, 2.3):                                           # blind niches
        a = arch(.42, 1.25, n=10)
        q = [(x + ax, -.20 + .0, 2.4 + az) for ax, az in a]
        p.dark.add([(x_, -.205 + (z_ - 2.4) * .075, z_) for x_, _, z_ in q], [tuple(range(len(q)))])
        rib(p.trim, x, -.16, a, .10, .10, 2.4)
    return p


def bastion():
    p = Part()
    p.stone.lathe((0, 0, 0), [(3.45, 0), (3.35, .75), (3.15, .78), (2.85, 5.6)], 32)
    p.trim.lathe((0, 0, 0), [(2.98, 5.6), (3.0, 5.85), (2.85, 5.9)], 32)
    p.stone.lathe((0, 0, 0), [(2.85, 5.9), (2.85, 7.3), (0, 7.3)], 32)
    p.trim.lathe((0, 0, 0), [(2.98, 7.1), (3.0, 7.35), (2.6, 7.36)], 32)
    n = 16
    for i in range(n):
        a = TAU * i / n
        p.stone.merlon((2.72 * math.cos(a), 2.72 * math.sin(a), 7.35), .92, 1.15, .4, a + math.pi / 2)
        if math.sin(a) < .2:
            p.dark.box((2.93 * math.cos(a), 2.93 * math.sin(a), 7.55), (.02, .09, .42), a)
    for i in range(5):                                              # gun loops
        a = -math.pi / 2 + (i - 2) * .62
        p.dark.merlon((2.90 * math.cos(a), 2.90 * math.sin(a), 6.15), .42, .75, .06, a + math.pi / 2)
    return p


def chhatri_at(p, c, r):
    b, t = p.stone, p.trim
    t.lathe(c, [(r * 1.3, 0), (r * 1.3, r * .14), (0, r * .14)], 8)
    for i in range(8):
        a = TAU * (i + .5) / 8
        x, y = c[0] + r * 1.05 * math.cos(a), c[1] + r * 1.05 * math.sin(a)
        b.lathe((x, y, c[2] + r * .14), [(r * .12, 0), (r * .12, r * .14), (r * .07, r * .2), (r * .062, r * 1.25), (r * .12, r * 1.4), (r * .14, r * 1.5)], 8)
    z = c[2] + r * 1.64
    t.lathe((c[0], c[1], z), [(r * .9, 0), (r * 1.62, -r * .06), (r * 1.66, 0), (r * 1.12, r * .22), (0, r * .22)], 24)      # eave
    b.lathe((c[0], c[1], z), [(r * 1.06, r * .2), (r * 1.13, r * .42), (r * 1.08, r * .72), (r * .86, r * 1.02), (r * .50, r * 1.26), (r * .16, r * 1.42), (r * .06, r * 1.5)], 24)
    p.gold.lathe((c[0], c[1], z + r * 1.46), [(r * .05, 0), (r * .13, r * .08), (r * .05, r * .18), (r * .09, r * .28), (r * .02, r * .40), (0, r * .62)], 10)


def chhatri():
    p = Part(); chhatri_at(p, (0, 0, 0), 1.0); return p


HW, AH = 1.75, 4.5                    # the gate's opening


def gatehouse():
    p = Part()
    a = arch(HW, AH)
    big = arch(2.35, 6.0)
    panel(p.stone, 0, -3.3, 3.3, 7.4, big, -1.1, -.35)              # the great recess
    panel(p.trim, 0, -2.45, 2.45, 6.2, a, -.35, .5)                 # and the doorway inside it
    rib(p.trim, 0, -1.1, big, .20, .10)
    rib(p.stone, 0, -.35, a, .16, .12)
    slab(p.trim, -3.3, 3.3, -1.24, -1.05, 6.45, 6.62)               # panel frame
    for s in (-1, 1):
        slab(p.trim, s * 3.0 - .1, s * 3.0 + .1, -1.2, -1.05, 0, 6.45)
        # lotus rosettes in the spandrels
        for r, d in ((.34, .06), (.22, .11), (.10, .16)):
            v = [(s * 2.28 + math.cos(TAU * i / 16) * r * (1 + .12 * math.cos(i * math.pi)), -1.1 - d, 5.55 + math.sin(TAU * i / 16) * r) for i in range(16)]
            (p.trim if r != .22 else p.stone).add(v, [tuple(range(16))])
    # the passage behind the door: side walls, ceiling, and daylight left open at the far end
    slab(p.stone, -2.45, -HW, .5, 5.2, 0, 5.2); slab(p.stone, HW, 2.45, .5, 5.2, 0, 5.2)
    slab(p.stone, -2.45, 2.45, .5, 5.2, AH, 5.2)
    # balcony over the arch
    slab(p.trim, -1.7, 1.7, -1.95, -1.05, 7.35, 7.55)
    for x in (-1.5, -.5, .5, 1.5):
        p.stone.add([(x - .09, -1.05, 6.62), (x + .09, -1.05, 6.62), (x + .09, -1.9, 7.35), (x - .09, -1.9, 7.35), (x - .09, -1.05, 7.35), (x + .09, -1.05, 7.35)],
                    [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2)])
    slab(p.stone, -1.62, 1.62, -1.88, -1.78, 7.55, 8.0)
    for x in (-1.55, -.52, .52, 1.55):
        p.stone.lathe((x, -1.78, 8.0), [(.09, 0), (.06, .1), (.055, 1.0), (.10, 1.15)], 8)
    for x in (-1.035, 0, 1.035):
        panel(p.trim, x, x - .5175, x + .5175, 9.65, [(q[0], 8.9 + q[1]) for q in arch(.44, .55, 0, 10, .1)], -1.84, -1.72, 8.9)
    slab(p.dark, -1.6, 1.6, -1.0, -.9, 7.55, 9.6)
    v = [(-1.95, -2.35, 9.62), (1.95, -2.35, 9.62), (1.6, -1.0, 10.0), (-1.6, -1.0, 10.0), (-1.95, -2.35, 9.54), (1.95, -2.35, 9.54)]
    p.trim.add(v, [(0, 1, 2, 3), (4, 5, 1, 0), (4, 0, 3), (5, 2, 1)])
    # block above, parapet
    slab(p.stone, -3.3, 3.3, -1.0, 5.2, 7.4, 9.0)
    slab(p.trim, -3.3, 3.3, -1.14, 5.2, 9.0, 9.2)
    merlons(p, -3.3, -1.9, -.78, 9.2); merlons(p, 1.9, 3.3, -.78, 9.2)
    # flanking towers
    for s in (-1, 1):
        c = (s * 4.75, .2, 0)
        p.stone.lathe(c, [(2.05, 0), (1.98, .8), (1.82, .84), (1.66, 6.6)], 8 * 4)
        p.trim.lathe(c, [(1.80, 6.6), (1.84, 6.85), (1.66, 6.9)], 32)
        p.stone.lathe(c, [(1.66, 6.9), (1.66, 9.3), (0, 9.3)], 32)
        for zz in (3.2,):
            p.trim.lathe(c, [(1.78, zz), (1.84, zz + .1), (1.82, zz + .26), (1.74, zz + .3)], 32)
        for k in range(-1, 2):
            a_ = -math.pi / 2 + k * .75
            for zz, h in ((7.4, 1.2), (4.3, 1.3)):
                p.dark.merlon((c[0] + (1.68 + (.06 if zz < 5 else 0)) * math.cos(a_), c[1] + (1.68 + (.06 if zz < 5 else 0)) * math.sin(a_), zz), .5, h, .05, a_ + math.pi / 2)
        p.trim.lathe(c, [(1.80, 9.1), (1.95, 9.32), (1.5, 9.34)], 32)
        for i in range(12):
            a_ = TAU * i / 12
            p.stone.merlon((c[0] + 1.68 * math.cos(a_), c[1] + 1.68 * math.sin(a_), 9.32), .72, .85, .28, a_ + math.pi / 2)
        chhatri_at(p, (c[0], c[1], 9.5), 1.0)
    return p


def door(side):
    """One leaf, hinged at x = 0, opening toward +X (left) or -X (right)."""
    p = Part()
    a = arch(HW, AH, n=24)
    half = [(x + HW, z) for x, z in a if x <= .001]
    half.append((HW, 0))
    n = len(half)
    v = [(x, y, z) for y in (0, .14) for x, z in half]
    f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    p.wood.add(v, f)
    top = lambda x: np.interp(x, [q[0] for q in half[:-1]], [q[1] for q in half[:-1]])
    for i in range(1, 6):                                            # gaps between the planks
        x = HW * i / 6
        slab(p.dark, x - .012, x + .012, -.006, 0, .02, float(top(x)) - .05)
    for z in (.35, 1.35, 2.35, 3.2):                                 # straps with rows of spikes
        x0 = .04
        while float(top(x0)) < z + .15:
            x0 += .04
        slab(p.iron, x0, HW - .02, -.035, 0, z, z + .17)
        x = max(x0 + .14, .16)
        while x < HW - .08:
            tube(p.iron, (x, -.03, z + .085), (x, -.30, z + .085), .055, .006, 6)
            x += .27
    tube(p.iron, (HW - .28, -.02, 1.95), (HW - .28, -.09, 1.95), .10, .08, 10)
    if side < 0:
        for b in p.b.values():
            b.v = [(-x, y, z) for x, y, z in b.v]
            b.f = [tuple(reversed(q)) for q in b.f]
    return p


def hall():
    """Baradari: five cusped arches on paired columns, 15 m wide."""
    p = Part()
    slab(p.trim, -7.9, 7.9, -1.2, 5.0, 0, .55)
    for i in range(3):
        slab(p.stone, -1.6 - i * .3, 1.6 + i * .3, -1.5 - i * .32, -1.2, 0, .55 - i * .18)
    bay = 2.9
    for i in range(5):
        x = (i - 2) * bay
        a = [(q[0], q[1] + .55) for q in arch(1.18, 3.0, 9, 54, .60, 1.2)]
        a[0], a[-1] = (a[0][0], .55), (a[-1][0], .55)
        panel(p.stone, x, x - bay / 2, x + bay / 2, 4.5, a, -.55, -.1)
        rib(p.trim, x, -.55, [(q[0] * 1.04, q[1] * 1.012) for q in a], .09, .06)
    for i in range(6):
        x = (i - 2.5) * bay
        p.trim.lathe((x, -.62, .55), [(.26, 0), (.26, .2), (.15, .32), (.13, 1.5), (.17, 1.7), (.25, 1.95), (.27, 2.05), (0, 2.05)], 12)
        slab(p.stone, x - .2, x + .2, -.62, -.1, 2.6, 4.5)
        p.trim.add([(x - .10, -.55, 3.6), (x + .10, -.55, 3.6), (x + .10, -1.35, 4.45), (x - .10, -1.35, 4.45), (x - .10, -.55, 4.45), (x + .10, -.55, 4.45)], [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2)])
    slab(p.dark, -7.25, 7.25, 3.0, 3.1, .55, 4.5)                    # shadow inside
    slab(p.stone, -7.25, -7.0, -.1, 3, .55, 4.5); slab(p.stone, 7.0, 7.25, -.1, 3, .55, 4.5)
    v = [(-8.2, -1.75, 4.42), (8.2, -1.75, 4.42), (7.5, -.4, 4.85), (-7.5, -.4, 4.85), (-8.2, -1.75, 4.34), (8.2, -1.75, 4.34)]
    p.trim.add(v, [(0, 1, 2, 3), (4, 5, 1, 0), (4, 0, 3), (5, 2, 1), (5, 4, 3, 2)])
    slab(p.stone, -7.4, 7.4, -.6, 4, 4.5, 5.5)
    slab(p.trim, -7.5, 7.5, -.7, 4, 5.5, 5.65)
    merlons(p, -7.4, 7.4, -.45, 5.65, .7, .6, .22)
    for x in (-6, 6):
        chhatri_at(p, (x, .9, 5.65), 1.05)
    chhatri_at(p, (0, 1.6, 5.65), 1.7)
    return p


def gallery():
    """8 m of the courtyard's inner side: arches below, a walk with a rail above."""
    p = Part()
    for i in range(3):
        x = (i - 1) * 8 / 3
        a = arch(.98, 2.7, 0, 16, .6)
        panel(p.stone, x, x - 4 / 3, x + 4 / 3, 3.7, a, -.3, .2)
        rib(p.trim, x, -.3, a, .10, .06)
        slab(p.dark, x - 1.0, x + 1.0, 1.4, 1.5, 0, 2.9)
        slab(p.trim, x - 4 / 3 - .12, x - 4 / 3 + .12, -.36, -.28, 0, 3.7)
    slab(p.trim, -4, 4, -.62, 2.2, 3.7, 3.88)
    for i in range(12):
        x = -4 + (i + .5) * 2 / 3
        slab(p.trim, x - .06, x + .06, -.55, -.3, 3.45, 3.7)
        p.stone.lathe((x, -.52, 3.88), [(.07, 0), (.05, .1), (.08, .35), (.05, .6)], 6)
    slab(p.stone, -4, 4, -.6, -.44, 4.48, 4.6)
    slab(p.stone, -4, 4, 2.0, 2.4, 0, 5.9)
    slab(p.trim, -4, 4, 1.92, 2.0, 5.65, 5.9)
    for i in range(6):                                              # doors and lamp niches along the walk
        x = -4 + (i + .5) * 4 / 3
        a = arch(.36, 1.35 if i % 3 == 1 else .8, n=10)
        z0 = 3.95 if i % 3 == 1 else 4.75
        p.dark.add([(x + ax, 1.985, z0 + az) for ax, az in a], [tuple(range(len(a)))])
        rib(p.trim, x, 2.0, a, .09, .05, z0)
    merlons(p, -4, 4, 2.2, 5.9, .9, .85, .3)
    return p


def ram():
    """A log with an iron head, slung in a wheeled frame; it points along +Y."""
    p = Part()
    for s in (-1, 1):
        slab(p.wood, s * .95 - .09, s * .95 + .09, -2.1, 1.9, .55, .75)
        for y in (-1.8, 1.6):
            tube(p.wood, (s * .95, y, .7), (0, y, 2.55), .085, .07, 8)
        for y in (-1.5, 1.3):
            c = (s * 1.14, y, .46)
            n = 20
            v, f = [], []
            for i in range(n):
                t = TAU * i / n
                for rr, x in ((.46, -.05), (.46, .05), (0, .05), (0, -.05)):
                    v.append((c[0] + x, c[1] + math.cos(t) * rr, c[2] + math.sin(t) * rr))
            for i in range(n):
                k = (i + 1) % n
                for j in range(3):
                    f.append((i * 4 + j, k * 4 + j, k * 4 + j + 1, i * 4 + j + 1))
                f.append((i * 4 + 3, k * 4 + 3, k * 4, i * 4))
            p.wood.add(v, f)
            tube(p.iron, (c[0] - .1, c[1], c[2]), (c[0] + .1, c[1], c[2]), .09, .09, 8)
    tube(p.wood, (0, -2.0, 2.55), (0, 1.8, 2.55), .10, .10, 8)
    for y in (-1.5, 1.3):
        slab(p.wood, -.95, .95, y - .07, y + .07, .56, .72)
    # hide roof
    for s in (-1, 1):
        p.cloth.add([(0, -2.15, 2.72), (0, 1.95, 2.72), (s * 1.12, 1.95, 1.75), (s * 1.12, -2.15, 1.75), (0, -2.15, 2.68), (0, 1.95, 2.68), (s * 1.12, 1.95, 1.71), (s * 1.12, -2.15, 1.71)],
                    [(0, 1, 2, 3) if s < 0 else (3, 2, 1, 0), (7, 6, 5, 4) if s < 0 else (4, 5, 6, 7), (3, 2, 6, 7), (0, 3, 7, 4), (2, 1, 5, 6)])
    return p


def ram_log():
    p = Part()
    tube(p.wood, (0, -2.4, 1.35), (0, 2.1, 1.35), .20, .23, 12)
    tube(p.iron, (0, 2.0, 1.35), (0, 2.35, 1.35), .26, .25, 12)
    tube(p.iron, (0, 2.35, 1.35), (0, 2.62, 1.35), .25, .10, 12)
    for y in (-1.6, -.2, 1.3):
        tube(p.iron, (0, y - .05, 1.35), (0, y + .05, 1.35), .235, .245, 12)
    for y in (-1.4, 1.1):
        for s in (-1, 1):
            tube(p.iron, (s * .16, y, 1.45), (s * .06, y, 2.5), .02, .02, 5)
    return p


def gun():
    """A bronze field gun on its carriage, muzzle toward -X."""
    p = Part()
    v = Vector((-1, 0, .16)).normalized()
    o = Vector((.7, 0, .92))
    pts = [(-.05, .05), (0, .13), (.08, .20), (.25, .21), (.27, .235), (.33, .235), (.35, .19), (.95, .165), (.97, .19), (1.03, .19), (1.05, .15), (1.9, .125), (1.93, .165), (2.05, .17), (2.07, .09)]
    for (a, r0), (b_, r1) in zip(pts, pts[1:]):
        tube(p.gold, o + v * a, o + v * b_, r0, r1, 14)
    q = o + v * 2.075
    tube(p.dark, q, q + v * .01, .085, .085, 12)
    for s in (-1, 1):
        p.wood.add([(-.55, s * .24 - .05, .55), (.55, s * .24 - .05, .45), (2.0, s * .24 - .05, .02), (2.1, s * .24 - .05, .22), (.75, s * .24 - .05, .98), (-.55, s * .24 - .05, .98),
                    (-.55, s * .24 + .05, .55), (.55, s * .24 + .05, .45), (2.0, s * .24 + .05, .02), (2.1, s * .24 + .05, .22), (.75, s * .24 + .05, .98), (-.55, s * .24 + .05, .98)],
                   [(0, 1, 2, 3, 4, 5), (11, 10, 9, 8, 7, 6)] + [(i, 6 + i, 6 + (i + 1) % 6, (i + 1) % 6) for i in range(6)])
        wheel(p, (-.05, s * .52, .62), .62)
    tube(p.iron, (-.05, -.6, .62), (-.05, .6, .62), .05, .05, 8)
    return p


def brazier():
    p = Part()
    for i in range(3):
        a = TAU * i / 3
        tube(p.iron, (math.cos(a) * .30, math.sin(a) * .30, 0), (math.cos(a) * .12, math.sin(a) * .12, .95), .022, .022, 5)
    p.iron.lathe((0, 0, .85), [(.06, 0), (.24, .08), (.34, .28), (.31, .28), (.2, .14), (0, .12)], 14)
    rnd = random.Random(2)
    for i in range(7):
        a = rnd.uniform(0, TAU)
        tube(p.wood, (math.cos(a) * .16, math.sin(a) * .16, 1.0), (math.cos(a + 2.6) * .18, math.sin(a + 2.6) * .18, 1.18 + rnd.uniform(0, .12)), .035, .03, 5)
    return p


def beacon():
    """A pile of logs on a stone hearth, ready to be lit."""
    p = Part()
    p.stone.lathe((0, 0, 0), [(1.15, 0), (1.05, .8), (.95, .85), (0, .85)], 14)
    rnd = random.Random(5)
    for k in range(5):
        for i in (-1, 0, 1):
            w = .62 - k * .06
            c = Vector((0, 0, .95 + k * .2))
            d = Vector((1, 0, 0)) if k % 2 else Vector((0, 1, 0))
            s = Vector((0, 1, 0)) if k % 2 else Vector((1, 0, 0))
            tube(p.wood, c + s * i * w * .6 - d * w, c + s * i * w * .6 + d * w, .095, .085, 7)
    for i in range(9):
        a = TAU * i / 9
        tube(p.wood, (math.cos(a) * .62, math.sin(a) * .62, .85), (math.cos(a) * .10, math.sin(a) * .10, 2.35 + rnd.uniform(-.1, .2)), .05, .035, 6)
    return p


def stores():
    """Grain sacks, a chest and water jars against a wall."""
    p = Part()
    rnd = random.Random(8)
    for x, y, z in ((-1.1, 0, 0), (-.45, .05, 0), (-.8, .02, .36), (-1.5, .3, 0)):
        p.cloth.lathe((x, y, z), [(.20, 0), (.33, .08), (.35, .22), (.27, .36), (.10, .42), (.12, .50), (0, .50)], 12)
    slab(p.wood, .25, 1.15, -.3, .25, 0, .5)
    slab(p.iron, .23, 1.17, -.32, .27, .30, .35)
    for x in (.40, 1.0):
        slab(p.iron, x - .03, x + .03, -.32, .27, 0, .52)
    for x, y, r in ((1.6, 0, .27), (2.1, .15, .32)):
        p.trim.lathe((x, y, 0), [(r * .5, 0), (r, r * .8), (r * .95, r * 1.5), (r * .42, r * 2.1), (r * .55, r * 2.35), (r * .4, r * 2.35)], 14)
    return p


# ---------------------------------------------------------------- finish: UVs, occlusion, export
UVS = {"stone": 2.6, "trim": 2.0, "wood": 1.2, "cloth": 1.0}


LEAST = {}          # the darkest a part may be shaded: big plain walls take blots from what stands on them


def finish(name, p, cut=1.3):
    objs = []
    for m, b in p.b.items():
        if not b.f:
            continue
        o = b.obj(name + "_" + m, bpy.data.materials.get(m) or bpy.data.materials.new(m))
        objs.append(o)
    # split the big faces so the baked shade has somewhere to live
    allv, allf = [], []
    for o in objs:
        m = o.name.split("_")[-1]
        bm = bmesh.new(); bm.from_mesh(o.data)
        if m in ("stone", "trim", "lime", "floor"):
            for _ in range(3):
                es = [e for e in bm.edges if e.calc_length() > cut]
                if not es:
                    break
                bmesh.ops.subdivide_edges(bm, edges=es, cuts=1, use_grid_fill=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces) if m not in ("dark",) else None
        seen = set()                                                 # paving is loose sheets: those lie face up
        for f0 in bm.faces if m != "dark" else ():
            if f0 in seen:
                continue
            isle, todo = [], [f0]; seen.add(f0)
            while todo:
                f = todo.pop(); isle.append(f)
                for e in f.edges:
                    for g in e.link_faces:
                        if g not in seen:
                            seen.add(g); todo.append(g)
            if all(f.normal.z < -.9 for f in isle):
                bmesh.ops.reverse_faces(bm, faces=isle)
        bm.to_mesh(o.data); bm.free()
        k = len(allv)
        allv += [v.co.copy() for v in o.data.vertices]
        allf += [tuple(k + i for i in q.vertices) for q in o.data.polygons]
    k = len(allv)
    allv += [Vector(q) for q in ((-60, -60, -.01), (60, -60, -.01), (60, 60, -.01), (-60, 60, -.01))]
    allf += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    tree = BVHTree.FromPolygons(allv, allf)
    rnd = random.Random(1)
    dirs = []
    while len(dirs) < 40:
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)))
        if d.length > .1:
            dirs.append(d.normalized())
    tris = 0
    for o in objs:
        m = o.name.split("_")[-1]
        me = o.data
        tris += len(me.polygons)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.cube_project(cube_size=UVS.get(m, 1.0))
        bpy.ops.object.mode_set(mode="OBJECT")
        ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        cache = {}
        for f in me.polygons:
            for li in f.loop_indices:
                vi = me.loops[li].vertex_index
                key = (vi, tuple(round(c, 1) for c in f.normal))
                if key not in cache:
                    c0 = me.vertices[vi].co.lerp(f.center, .06) + f.normal * .02
                    hit = tot = 0
                    for d in dirs:
                        w = d.dot(f.normal)
                        if w < 0:
                            d = -d; w = -w
                        tot += w
                        r = tree.ray_cast(c0, d, 2.4)
                        if r[0] is not None:
                            hit += w * (1 - r[3] / 2.4) ** .5
                    ao = 1 - hit / tot
                    cache[key] = max(LEAST.get(name, .12), min(1, .22 + .85 * ao))
                c = cache[key]
                ca.data[li].color_srgb = (c, c, c, 1)
        me.color_attributes.active_color = ca
        smooth = m in ("gold",) 
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        if hasattr(me, "set_sharp_from_angle"):
            me.set_sharp_from_angle(angle=math.radians(32))
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True, export_apply=True, export_yup=True,
        export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    for o in objs:
        bpy.data.objects.remove(o)
    print("[fort] %-10s %6d triangles" % (name, tris), flush=True)


PARTS = {"wall": wall, "bastion": bastion, "gatehouse": gatehouse, "door_l": lambda: door(1), "door_r": lambda: door(-1), "hall": hall, "gallery": gallery,
         "chhatri": chhatri, "ram": ram, "ram_log": ram_log, "gun": gun, "brazier": brazier, "beacon": beacon, "stores": stores}
if __name__ == "__main__":
    for n in (only or PARTS):
        finish(n, PARTS[n]())
