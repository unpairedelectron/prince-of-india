"""Plants of the dry Aravallis for the fighting plane, one GLB each: dhok trees
(3), a dhok bush, neem trees (2), and clumps of thor, the candelabra spurge (3), crags of tilted rock (3), and what a battle
leaves lying: a broken ox cart, planted spears, shields, war drums; and the royal umbrella. Leaves are
cards from the atlas that build_props.py draws (foliage.png).

python -I build_scrub.py -- <out dir>
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *

out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def obj(name, V, F, C, m, UV=None, N=None):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], F); me.materials.append(mat(m)); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    uv = me.uv_layers.new(name="UVMap")
    for l in me.loops: uv.data[l.index].uv = UV[l.vertex_index]
    ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for l in me.loops: c = max(0, min(1, C[l.vertex_index])); ca.data[l.index].color_srgb = (c, c, c, 1)
    me.color_attributes.active_color = ca
    if N: me.normals_split_custom_set_from_vertices([tuple(n) for n in N])
    return o


def export(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True, export_apply=True, export_yup=True, export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("[scrub]", name, sum(len(o.data.polygons) for o in objs))
    for o in objs: bpy.data.objects.remove(o)


def tube(V, F, UV, C, pts, rads, n, shade, cap=True):
    k0 = len(V); L = 0
    for i, (p, r) in enumerate(zip(pts, rads)):
        if i: L += (pts[i] - pts[i - 1]).length
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = d.orthogonal().normalized(); b = d.cross(a)
        for j in range(n): t = j / n * 2 * math.pi; V.append(p + a * math.cos(t) * r + b * math.sin(t) * r); UV.append((j / n * .5, L * .5)); C.append(shade(p, i / (len(pts) - 1)) * (.86 + .14 * math.cos(t - .8)))
    for i in range(len(pts) - 1):
        for j in range(n): m = (j + 1) % n; F.append((k0 + i * n + j, k0 + i * n + m, k0 + (i + 1) * n + m, k0 + (i + 1) * n + j))
    if cap: F.append(tuple(k0 + (len(pts) - 1) * n + j for j in range(n)))


def dhok(name, seed, h, cards, stems, wide=.47, droop=.20):
    r = random.Random(seed); V, F, UV, C = [], [], [], []; tips = []
    for s in range(stems):
        a = s / max(1, stems) * 6.28 + r.uniform(-.5, .5); lean = r.uniform(.10, .26); p = Vector((math.cos(a) * .06, math.sin(a) * .06, -.25)) * h * .25; pts, rads = [], []
        for k in range(7):
            pts.append(p.copy()); rads.append(h * .021 * (1.3 - .15 * k)); p += Vector((math.cos(a) * lean, math.sin(a) * lean, .56)) * h * .165 + Vector((r.gauss(0, 1), r.gauss(0, 1), 0)) * h * .016
        tube(V, F, UV, C, pts, rads, 6, lambda q, t: .42 + .22 * t); tips.append(pts[-1])
        for b in range(3):                               # boughs that carry the crown out and down
            q = pts[3 + b]; ba = a + (b - 1) * 1.5 + r.uniform(-.4, .4); bl = h * r.uniform(.22, .36); bp = [q + Vector((math.cos(ba) * bl * t, math.sin(ba) * bl * t, bl * (.62 * t - .55 * t * t))) for t in (0, .33, .66, 1)]
            tube(V, F, UV, C, bp, [h * .011, h * .009, h * .006, h * .003], 5, lambda q, t: .50); tips.append(bp[-1])
    trunk = obj("trunk", V, F, C, "bark", UV)
    cen = sum(tips, Vector()) / len(tips); W = h * wide; masses = [(cen + Vector((0, 0, h * .14)), h * .24)]
    for k in range(13):
        a = k * 2.4 + r.uniform(-.3, .3); q = r.uniform(.45, 1.0); masses.append((cen + Vector((math.cos(a) * W * q, math.sin(a) * W * q, h * (.26 * (1 - q * q) - droop * q + r.uniform(-.05, .05)))), h * r.uniform(.12, .17)))
    V, F, UV, N, C = [], [], [], [], []; low = min((m[0].z - m[1]) for m in masses); high = max((m[0].z + m[1]) for m in masses)
    for i in range(cards):
        c, R = masses[i % len(masses)]; u = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(.15, 1))).normalized() * R * r.random() ** .35; p = c + u; s = h * r.uniform(.085, .135)
        yaw = r.uniform(0, 6.28); pit = r.uniform(-.7, .7); rt = Vector((math.cos(yaw), math.sin(yaw), 0)) * s; up = Vector((-math.sin(yaw) * math.sin(pit), math.cos(yaw) * math.sin(pit), math.cos(pit))) * s * 1.25
        n = ((p - cen) * 1.0 + Vector((0, 0, h * .16))).normalized(); t = (p.z - low) / (high - low); out_ = min(1, (Vector((p.x, p.y, 0)) - Vector((cen.x, cen.y, 0))).length / W); sh = .34 + .52 * t + .14 * out_
        k = len(V); V += [p - rt - up, p + rt - up, p + rt + up, p - rt + up]; F.append((k, k + 1, k + 2, k + 3)); cx = r.randint(0, 1); e = .004; UV += [(cx * .5 + e, .5 + e), (cx * .5 + .5 - e, .5 + e), (cx * .5 + .5 - e, 1 - e), (cx * .5 + e, 1 - e)]; N += [n] * 4; C += [sh * .78, sh * .78, min(1, sh * 1.12), min(1, sh * 1.12)]
    export([trunk, obj("leaves", V, F, C, "foliage", UV, N)], name)


for i in range(3): dhok("dhok%d" % i, 70 + i, (4.4, 3.7, 5.0)[i], (150, 130, 170)[i], (3, 2, 4)[i])
dhok("dhok3", 88, 1.9, 70, 3)
for i in range(2): dhok("neem%d" % i, 120 + i, (5.6, 4.9)[i], 170, 1 + i, .36, .02)     # the shade tree of towns and roads: a clear stem, a round crown

for i in range(3):
    r = random.Random(30 + i); V, F, UV, C = [], [], [], []; h = (1.7, 2.3, 1.3)[i]; W = h * .55
    for s in range((26, 34, 20)[i]):
        a = r.uniform(0, 6.28); d = r.random() ** .6 * W; L = h * r.uniform(.62, 1.0) * (1 - .45 * (d / W) ** 2); q = h * .030 + .012; w = r.uniform(.25, .5)
        pts = [Vector((math.cos(a) * (d + d * w * t ** .6), math.sin(a) * (d + d * w * t ** .6), -.12 + L * t)) + Vector((r.gauss(0, 1), r.gauss(0, 1), 0)) * .012 for t in (0, .22, .45, .68, .88, 1)]
        tube(V, F, UV, C, pts, [q * .8, q, q * 1.02, q * .96, q * .82, q * .30], 5, lambda p, t: .34 + .62 * t)
        if r.random() < .5:                              # an arm half way up
            ba = r.uniform(0, 6.28); b0 = pts[2]; bl = L * r.uniform(.3, .45); bp = [b0 + Vector((math.cos(ba) * bl * x, math.sin(ba) * bl * x, bl * z)) for x, z in ((0, 0), (.22, .12), (.30, .45), (.33, .85), (.33, 1.0))]
            tube(V, F, UV, C, bp, [q * .7, q * .8, q * .8, q * .66, q * .25], 5, lambda p, t: .5 + .45 * t)
    export([obj("stems", V, F, C, "thor", UV)], "thor%d" % i)


# crags: beds of rock that stand on edge, broken at the top, sinking into the ground on every side
for i in range(3):
    W, D, H, sd = ((9.0, 5.0, 7.4, 11), (7.0, 4.4, 5.2, 27), (11.0, 5.2, 9.2, 43))[i]
    nx, ny = (46, 44, 52)[i], 24; X, Y = np.meshgrid(np.linspace(-W, W, nx), np.linspace(-D, D, ny))
    ang = (.62, .45, .78)[i]                                 # the beds lean this way
    dome = np.clip(1 - (np.abs(X / W) ** 2.2 + np.abs((Y - .2) / D) ** 2.4), 0, 1) ** .42
    bed = X * math.cos(ang) + Y * math.sin(ang) + .5 * gnoise(X / 3, Y / 3, sd); k = np.floor(bed / 1.55); f = bed / 1.55 - k
    lift = np.array([random.Random(int(a) * 7 + sd).uniform(.52, 1.0) for a in k.ravel()]).reshape(k.shape)
    top = np.where(f < .80, .80 + .20 * f / .80, .62)        # each bed climbs, then drops off its broken edge
    Z = H * dome * lift * top * (.86 + .22 * gnoise(X / 1.3, Y / 1.1, sd + 5)) - .8
    Y2 = Y + .55 * gnoise(X / 1.7, Z / 1.4, sd + 8); X2 = X + .35 * gnoise(Y / 1.2, Z / 1.1, sd + 9) + .22 * np.clip(Z, 0, 99)
    V = [Vector((float(a), float(b), float(c))) for a, b, c in zip(X2.ravel(), Y2.ravel(), Z.ravel())]
    F = [(j * nx + a, j * nx + a + 1, (j + 1) * nx + a + 1, (j + 1) * nx + a) for j in range(ny - 1) for a in range(nx - 1)]
    F = [q for q in F if max(V[v].z for v in q) > -.75]
    C = [.40 + .50 * min(1, max(0, v.z / H)) + .10 * float(g) for v, g in zip(V, (1 - f).ravel())]
    UV = [(v.x * .22, v.z * .22 + v.y * .12) for v in V]
    export([obj("rock", V, F, C, "rock", UV)], "crag%d" % i)


# ------------------------------------------------- what the battle has left
class Part:
    def __init__(self): self.V, self.F, self.UV, self.C = [], [], [], []
    def rod(self, a, b, r0, r1=None, n=6, c=.7): tube(self.V, self.F, self.UV, self.C, [Vector(a), Vector(b)], [r0, r0 if r1 is None else r1], n, lambda p, t: c)
    def box(self, at, size, rot, c=.7):
        from mathutils import Euler
        k = len(self.V); e = Euler(rot).to_matrix(); r = random.Random(k)
        for x in (-.5, .5):
            for y in (-.5, .5):
                for z in (-.5, .5): v = Vector((x * size[0], y * size[1], z * size[2])); self.V.append(Vector(at) + e @ v); self.UV.append((v.x * .9 + v.y * .5, v.z * .9 + v.y * .5)); self.C.append(c * r.uniform(.8, 1.1))
        self.F += [(k + a, k + b, k + d, k + g) for a, b, d, g in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    def lathe(self, prof, at, rot, n=20, c=.7):
        from mathutils import Euler
        k = len(self.V); e = Euler(rot).to_matrix()
        for i, (r, z) in enumerate(prof):
            for j in range(n): t = j / n * 2 * math.pi; v = Vector((math.cos(t) * r, math.sin(t) * r, z)); self.V.append(Vector(at) + e @ v); self.UV.append((v.x * .8, v.y * .8 + z)); self.C.append((c(i) if callable(c) else c) * (.9 + .1 * math.cos(3 * t)))
        for i in range(len(prof) - 1):
            for j in range(n): m = (j + 1) % n; self.F.append((k + i * n + j, k + i * n + m, k + (i + 1) * n + m, k + (i + 1) * n + j))
    def cloth(self, a, b, drop, seed, c=.8, n=9, m=5):         # a torn pennant from a to b, hanging
        r = random.Random(seed); k = len(self.V); a, b = Vector(a), Vector(b)
        for j in range(m):
            for i in range(n):
                t = i / (n - 1); q = j / (m - 1); p = a.lerp(b, t) + Vector((0, .05 * math.sin(t * 7 + q * 2) * t, -drop * q * (1 - .55 * t) - .22 * t * t)); 
                if i == n - 1: p.x -= r.uniform(0, .16) * (b.x - a.x)
                self.V.append(p); self.UV.append((t, q)); self.C.append(c * (.8 + .2 * math.sin(t * 7 + q * 2 + 1)))
        self.F += [(k + j * n + i, k + j * n + i + 1, k + (j + 1) * n + i + 1, k + (j + 1) * n + i) for j in range(m - 1) for i in range(n - 1)]
        self.F += [tuple(reversed(q)) for q in self.F[-(m - 1) * (n - 1):]]
    def done(self, name):
        o = obj(name, self.V, self.F, self.C, name, self.UV); o.data.polygons.foreach_set("use_smooth", [name in ("cloth", "hide")] * len(o.data.polygons)); return o


def wheel(w, at, rot, R=.62, gone=()):
    from mathutils import Euler
    e = Euler(rot).to_matrix(); at = Vector(at); n = 16; P = lambda a, r, z=0: at + e @ Vector((math.cos(a) * r, math.sin(a) * r, z))
    for k in range(n):
        if k // 2 in gone: continue
        a0, a1 = k / n * 6.2832, (k + 1) / n * 6.2832; w.rod(P(a0, R), P(a1 + .03, R), .050, n=5, c=.62)
    for k in range(8):
        if k not in gone: w.rod(P(k / 8 * 6.2832, .08), P(k / 8 * 6.2832, R), .026, n=4, c=.72)
    w.rod(P(0, 0, -.12), P(0, 0, .12), .095, n=8, c=.55)


w, i_, c_ = Part(), Part(), Part()                         # the cart, down on one side, a wheel off
wheel(w, (-.15, .75, .50), (1.45, .16, 0)); wheel(w, (1.55, -1.05, .10), (.14, -.10, .4), gone=(2, 5))
w.rod((-.15, .85, .52), (.05, -.95, .12), .05, c=.5)
for k in range(5): w.box((.02 + (k - 2) * .02, .62 - k * .34, .60 - k * .095), (2.1 - .12 * (k == 3), .30, .045), (-.27, .05 * (k % 2), .02 * k), .74 - .05 * (k % 3))
for y, z in ((.80, .82), (-.78, .36)): w.rod((-1.05, y, z - .02), (1.05, y + .04, z + .05), .035, c=.6)
for k in range(6): w.rod((-1.0 + k * .4, .78, .64), (-1.0 + k * .4, .82, 1.02 - .3 * (k == 4)), .022, c=.65)
w.rod((.9, .35, .50), (2.75, .10, .16), .045, .032, c=.58); w.rod((.9, -.35, .36), (2.1, -.42, .10), .045, .040, c=.58)
c_.cloth((-1.0, .80, 1.02), (.55, .84, 1.00), .85, 5, .62, 12, 6)
export([w.done("wood"), c_.done("cloth")], "wreck0")

w, i_, c_ = Part(), Part(), Part(); r = random.Random(4)   # spears left standing in the ground
for k, (x, y, lx, ly, L) in enumerate(((0, 0, .10, .06, 2.35), (.42, -.22, -.24, .10, 2.05), (-.55, .18, -.34, -.12, 2.2), (.95, .25, .52, .10, 1.15))):
    a = Vector((x, y, -.15)); d = Vector((lx, ly, 1)).normalized(); b = a + d * L; w.rod(a, b, .019, .015, 5, .62)
    if L > 1.5: i_.rod(b, b + d * .06, .024, .030, 5, .6); i_.rod(b + d * .06, b + d * .30, .034, .002, 4, .8)
    if k == 0: c_.cloth(b - d * .12, b - d * .12 + Vector((.72, 0, -.04)), .34, 9, .8)
export([w.done("wood"), i_.done("iron"), c_.done("cloth")], "wreck1")

h, i_, w = Part(), Part(), Part()                          # shields where they fell, a broken shaft
for at, rot, R in (((0, 0, .07), (.10, -.14, 0), .33), ((.72, .30, .15), (.62, .25, .3), .29)):
    dome = [(R * math.sin(t), .16 * math.cos(t)) for t in np.linspace(.02, 1.45, 7)]; h.lathe([(R * 1.02, -.005)] + dome[::-1], at, rot, 20, lambda k: .62 if k < 2 else .85)
    from mathutils import Euler
    e = Euler(rot).to_matrix()
    for bx, by in ((.35, .35), (-.35, .35), (.35, -.35), (-.35, -.35)): q = Vector(at) + e @ Vector((bx * R, by * R, .125)); i_.rod(q, q + e @ Vector((0, 0, .035)), .032, .012, 7, .95)
w.rod((-.9, -.35, .02), (.35, -.62, .05), .018, .018, 5, .6); w.rod((.55, -.50, .03), (1.35, -.20, .02), .018, .015, 5, .6); i_.rod((1.35, -.20, .02), (1.62, -.10, .02), .030, .002, 4, .8)
export([h.done("hide"), i_.done("iron"), w.done("wood")], "wreck2")

h, w = Part(), Part()                                      # a pair of war drums, one tipped over
for at, rot in (((0, 0, 0), (0, 0, 0)), ((.86, .18, .22), (1.25, .2, .5))):
    h.lathe([(.05, .0), (.20, .03), (.31, .15), (.36, .32), (.37, .47)], at, rot, 18, lambda k: .52); w.lathe([(.38, .455), (.385, .50), (.36, .515), (.05, .505), (.001, .505)], at, rot, 18, lambda k: (.5, .6, .8, 1.0, 1.0)[k])
export([h.done("iron"), w.done("hide")], "wreck3")


# ------------------------------------------------- a fort under attack
f, t_ = Part(), Part()                                     # a long cloth hung from the battlements, with its border
def sheet(P_, x0, x1, z0, z1, y, n=12, m=14, c=.75):
    k = len(P_.V)
    for j in range(m):
        for i in range(n):
            x = x0 + (x1 - x0) * i / (n - 1); z = z0 + (z1 - z0) * j / (m - 1); q = (-z) / 4.4; fold = math.sin(x * 6.5 + .6 * math.sin(z * 1.3)); P_.V.append(Vector((x, y - .02 - .07 * q * (fold + 1), z))); P_.UV.append((x * .5, z * .5)); P_.C.append(c * (.80 + .20 * fold * (.3 + .7 * q)) * (1 - .12 * q))
    P_.F += [(k + j * n + i, k + (j + 1) * n + i, k + (j + 1) * n + i + 1, k + j * n + i + 1) for j in range(m - 1) for i in range(n - 1)]
sheet(f, -.72, .72, 0, -4.2, 0); 
for a, b, c, d in ((-.88, -.72, 0, -4.2), (.72, .88, 0, -4.2), (-.88, .88, -4.2, -4.42)): sheet(t_, a, b, c, d, 0, 12 if b - a > 1 else 3, 3 if d < c - 4.1 - .2 or c < -4 else 14)
import itertools
k = len(t_.V)                                              # a sun disc in the field
for j in range(20): a = j / 20 * 6.2832; t_.V.append(Vector((.34 * math.cos(a), -.20, -1.55 + .34 * math.sin(a)))); t_.UV.append((0, 0)); t_.C.append(.78)
t_.F.append(tuple(k + j for j in range(20)))
w = Part(); w.rod((-1.0, -.03, .02), (1.0, -.03, .02), .035, c=.5)
export([f.done("field"), t_.done("trim"), w.done("wood")], "drape0")

w, i_ = Part(), Part()                                     # a mantlet: the wall of planks that men push before them
for k in range(7): w.box((-.90 + k * .30, 0, .93 + .05 * (k % 2)), (.28, .07, 1.75 - .12 * (k in (2, 5))), (-.16, 0, .01 * (k % 3 - 1)), .74 - .06 * (k % 3))
for z in (.45, 1.35): w.rod((-1.08, .09 - .16 * (z - .93), z), (1.08, .09 - .16 * (z - .93), z), .05, c=.55)
for x in (-.75, .75): w.rod((x, .05, 1.40), (x, 1.05, .02), .045, c=.55)
for x, z in ((-.45, 1.2), (.2, .8), (.62, 1.42)): w.rod((x, -.12, z), (x + .06, -.62, z + .22), .011, c=.6); i_.rod((x + .06, -.60, z + .21), (x + .065, -.72, z + .26), .035, .030, 4, .9)
export([w.done("wood"), i_.done("iron")], "mantlet0")

w = Part()                                                 # a scaling ladder, thrown down and broken
for y in (-.24, .24): w.rod((-1.9, y, .06), (.75, y, .10), .038, c=.6); w.rod((.85, y + .1, .07), (2.0, y + .42, .05), .036, c=.6)
for k in range(8): x = -1.7 + k * .42; w.rod((x, -.27, .09), (x, .27, .09 + .10 * (k == 3)), .024, c=.72)
for x in (1.1, 1.6): w.rod((x, -.02 + (x - .85) * .28, .08), (x, .46 + (x - .85) * .28, .08), .024, c=.72)
export([w.done("wood")], "ladder9")

# the chhatra, the umbrella carried over the Maharana: scarlet, gold at the ribs and the hem, a gilt pole. Its foot is at the origin
c_, g = Part(), Part(); R0, Z = .66, 2.02
dome = [(R0 * math.sin(t), Z + .30 * math.cos(t)) for t in np.linspace(.03, 1.50, 9)]
c_.lathe(dome[::-1], (0, 0, 0), (0, 0, 0), 32, lambda k: .86 - .02 * k); c_.lathe([(r_ * .97, z_ - .022) for r_, z_ in dome], (0, 0, 0), (0, 0, 0), 32, lambda k: .42)
k = len(c_.V); n = 64                                      # the hanging border, in scallops
for lvl in range(3):
    for j in range(n): a = j / n * 2 * math.pi; rr = R0 * (1.0 + .018 * lvl); c_.V.append(Vector((rr * math.cos(a), rr * math.sin(a), Z + .025 - .062 * lvl - (.030 * abs(math.sin(a * 8)) if lvl == 2 else 0)))); c_.UV.append((a, lvl * .1)); c_.C.append((.80, .92, .74)[lvl])
c_.F += [q for lvl in range(2) for j in range(n) for q in ((k + lvl * n + j, k + (lvl + 1) * n + j, k + (lvl + 1) * n + (j + 1) % n, k + lvl * n + (j + 1) % n), (k + lvl * n + (j + 1) % n, k + (lvl + 1) * n + (j + 1) % n, k + (lvl + 1) * n + j, k + lvl * n + j))]
g.lathe([(R0 * 1.012, Z + .012), (R0 * 1.022, Z + .030), (R0 * 1.0, Z + .046)], (0, 0, 0), (0, 0, 0), 32, lambda k: .9)
for j in range(8):                                         # ribs, and a gold drop at each
    a = j / 8 * 2 * math.pi; d = Vector((math.cos(a), math.sin(a), 0))
    for i in range(7): t0, t1 = .08 + i * .203, .08 + (i + 1) * .203; g.rod(d * (R0 * math.sin(t0)) + Vector((0, 0, Z + .008 + .30 * math.cos(t0))), d * (R0 * math.sin(t1)) + Vector((0, 0, Z + .008 + .30 * math.cos(t1))), .009, .009, 4, .85)
    a += math.pi / 8; q = Vector((R0 * 1.035 * math.cos(a), R0 * 1.035 * math.sin(a), Z - .13)); g.rod(q, q - Vector((0, 0, .075)), .008, .020, 5, .95)
g.lathe([(.001, Z + .53), (.018, Z + .47), (.046, Z + .43), (.050, Z + .40), (.022, Z + .365), (.040, Z + .345), (.075, Z + .30)], (0, 0, 0), (0, 0, 0), 12, lambda k: 1.0)
g.rod((0, 0, -.12), (0, 0, Z + .30), .019, .016, 8, .80)
for z in (.0, .62, 1.30, 1.72): g.lathe([(.018, z + .05), (.034, z + .025), (.018, z)], (0, 0, 0), (0, 0, 0), 10, lambda k: 1.0)
export([c_.done("cloth"), g.done("trim")], "chhatra0")
