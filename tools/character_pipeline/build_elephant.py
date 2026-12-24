"""Builds a Mughal war elephant, all our own geometry.
   python -I build_elephant.py -- texdir out.glb
Lofts and ellipsoids are fused into one skin, sculpted, shaded into vertex
colours, dressed (housing, brow cloth, howdah, brass, tusk rings, a sword bound
to the trunk), rigged and animated. Forward is -Y here, +Z in the game; metres.
Markers: Neck (mahout), Howdah (the man in it), Standard (flag), Brow."""
import bpy, bmesh, sys, math, random, os, shutil
from mathutils import Vector, Matrix, Quaternion, Euler, noise
from mathutils.bvhtree import BVHTree
tex, out = sys.argv[sys.argv.index("--") + 1:][:2]
random.seed(1576)
bpy.ops.wm.read_factory_settings(use_empty=True)
SC = bpy.context.scene; SC.render.fps = 30
V = Vector
def ss(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
def spline(keys, t):
    """Catmull-Rom through keys [(t, (values))]."""
    i = 0
    while i < len(keys) - 2 and t > keys[i + 1][0]: i += 1
    a, b = keys[i], keys[i + 1]; p = keys[i - 1] if i else a; q = keys[i + 2] if i + 2 < len(keys) else b
    h = b[0] - a[0]; u = (t - a[0]) / h; r = []
    for k in range(len(a[1])):
        m0 = (b[1][k] - p[1][k]) / (b[0] - p[0]) * h; m1 = (q[1][k] - a[1][k]) / (q[0] - a[0]) * h
        r.append((2*u**3 - 3*u*u + 1) * a[1][k] + (u**3 - 2*u*u + u) * m0 + (3*u*u - 2*u**3) * b[1][k] + (u**3 - u*u) * m1)
    return r
def mesh(name, Vs, F):
    m = bpy.data.meshes.new(name); m.from_pydata(Vs, [], F); m.update()
    o = bpy.data.objects.new(name, m); SC.collection.objects.link(o); return o
def loft(name, rings, cap=True):
    n = len(rings[0]); Vs = [p for r in rings for p in r]; F = []
    for i in range(len(rings) - 1):
        for k in range(n): F.append((i*n + k, i*n + (k+1) % n, (i+1)*n + (k+1) % n, (i+1)*n + k))
    if cap: F += [tuple(range(n))[::-1], tuple(range((len(rings)-1)*n, len(rings)*n))]
    return mesh(name, Vs, F)
def fix(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def ball(c, r, seg=24, name="ball"):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(4, seg // 2), radius=1)
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new(name, m); SC.collection.objects.link(o)
    r = r if hasattr(r, "__len__") else (r, r, r)
    m.transform(Matrix.Translation(V(c)) @ Matrix.Diagonal((*r, 1))); return o
def tube(name, pts, rad, seg=8, flat=1.0, side=V((1, 0, 0))):
    pts = [V(p) for p in pts]; rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]).normalized(); a = t.cross(side)
        a = a.normalized() if a.length > .05 else t.cross(V((0, 1, 0))).normalized(); b = t.cross(a)
        r = rad(i / (len(pts) - 1)) if callable(rad) else rad
        rings.append([p + a * math.cos(q) * r + b * math.sin(q) * r * flat for q in (k * 2 * math.pi / seg for k in range(seg))])
    return fix(loft(name, rings))
def apply(o, kind, **kw):
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("m", kind)
    for k, v in kw.items(): setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier="m")

# ---------------------------------------------------------------- the animal
BODY = [(1.96, (1.90, .10, .12, .16)), (1.84, (1.90, .34, .36, .44)), (1.55, (1.90, .62, .70, .66)), (1.05, (1.91, .80, .95, .84)), (.45, (1.92, .90, 1.08, .95)),
        (-.20, (1.92, .92, 1.03, .96)), (-.80, (1.92, .85, .88, .86)), (-1.25, (1.96, .70, .74, .72)), (-1.62, (2.06, .50, .60, .58)), (-1.95, (2.16, .42, .55, .52))]
BODY = [(-a, b) for a, b in BODY]                         # the spline runs forward
def torso(y): return spline(BODY, -y)
def sq(q, p=2.35):
    c, s = math.cos(q), math.sin(q); return math.copysign(abs(c) ** (2 / p), c), math.copysign(abs(s) ** (2 / p), s)
rings = []
for i in range(40):
    y = 1.96 - i * 3.91 / 39; z, w, u, d = torso(y); r = []
    for k in range(32):
        c, s = sq(k * 2 * math.pi / 32); wide = w * (1 + .05 * (1 if s < 0 else -1) * abs(s))
        r.append(V((c * wide, y, z + s * (u if s > 0 else d))))
    rings.append(r)
solid = [fix(loft("torso", rings))]
LEG = {"F": ((.49, -1.16), [(1.95, (0, .30, .48)), (1.5, (0, .29, .40)), (1.05, (0, .225, .27)), (.80, (-.01, .215, .235)), (.45, (0, .185, .195)), (.16, (-.02, .225, .25)), (.02, (-.03, .24, .275)), (0, (-.03, .235, .27))]),
       "H": ((.46, 1.26), [(1.95, (-.05, .33, .60)), (1.5, (0, .32, .52)), (1.10, (.05, .245, .35)), (.80, (.10, .205, .245)), (.45, (.15, .180, .190)), (.16, (.11, .205, .225)), (.02, (.09, .215, .245)), (0, (.09, .21, .24))])}
def leg_at(which, z):                                     # centre and half-widths at height z
    (x, y), keys = LEG[which]; dy, rx, ry = spline([(-k, v) for k, v in keys], -max(0, min(1.95, z))); return x, y + dy, rx, ry
for w in "FH":
    for sd in (1, -1):
        rings = []
        for i in range(34):
            z = 1.95 * (1 - i / 33); x, y, rx, ry = leg_at(w, z)
            rings.append([V((sd * (x + rx * sq(q, 2.2)[0]), y + ry * sq(q, 2.2)[1], z)) for q in (k * 2 * math.pi / 22 for k in range(22))])
        solid.append(fix(loft("leg", rings)))
for c, r in (((0, -2.12, 2.42), (.44, .50, .60)), ((.17, -2.03, 2.80), (.25, .31, .26)), ((-.17, -2.03, 2.80), (.25, .31, .26)), ((0, -2.42, 2.16), (.335, .30, .50)),
             ((.27, -2.14, 2.02), (.19, .36, .36)), ((-.27, -2.14, 2.02), (.19, .36, .36)), ((0, -2.24, 1.70), (.18, .34, .19)), ((0, -2.44, 1.60), (.10, .20, .12)),
             ((.205, -2.50, 1.86), (.115, .22, .16)), ((-.205, -2.50, 1.86), (.115, .22, .16)), ((.30, -2.34, 2.52), (.12, .20, .15)), ((-.30, -2.34, 2.52), (.12, .20, .15))):
    solid.append(ball(c, r, 28))
TR = [(0, (-2.50, 2.24, .30)), (.16, (-2.70, 1.98, .245)), (.34, (-2.82, 1.62, .20)), (.52, (-2.87, 1.24, .160)), (.70, (-2.87, .86, .128)), (.86, (-2.90, .54, .102)), (1, (-3.02, .30, .080))]
def trunk(t): y, z, r = spline(TR, t); return V((0, y, z)), r
pts = [trunk(i / 40) for i in range(41)]
solid.append(tube("trunk", [p for p, r in pts], lambda t: trunk(t)[1], 20))
bpy.ops.object.select_all(action="DESELECT")
for o in solid: o.select_set(True)
bpy.context.view_layer.objects.active = solid[0]; bpy.ops.object.join(); ele = solid[0]; ele.name = "Elephant"
apply(ele, "REMESH", mode="VOXEL", voxel_size=.036)
apply(ele, "SMOOTH", factor=.5, iterations=7)
# sculpt: what bone and fold do to the outline
me = ele.data
def relief(p, n):
    x, y, z = abs(p.x), p.y, p.z; h = 0.0
    h -= .050 * math.exp(-(((y + 2.20) / .13) ** 2 + ((z - 2.56) / .15) ** 2)) * ss(.2, .34, x)                # hollow of the temple
    h += .026 * math.exp(-(((y + 2.38) / .15) ** 2 + ((z - 2.40) / .05) ** 2)) * ss(.2, .32, x)                # brow over the eye
    h += .030 * math.exp(-((x / .07) ** 2)) * ss(2.6, 2.8, z) * ss(-1.6, -1.2, y)                               # the spine
    h += .035 * math.exp(-(((y + 1.05 + (z - 1.9) * .25) / .10) ** 2)) * ss(1.45, 1.8, z) * ss(2.7, 2.4, z) * ss(.3, .55, x)       # shoulder blade
    h -= .035 * math.exp(-(((y + .72 + (z - 1.9) * .2) / .12) ** 2)) * ss(1.2, 1.6, z) * ss(2.6, 2.3, z) * ss(.3, .55, x)
    h += .035 * math.exp(-(((y - 1.10) / .14) ** 2 + ((z - 2.42) / .12) ** 2)) * ss(.3, .5, x)                 # point of the hip
    h -= .030 * math.exp(-(((y - .78) / .16) ** 2 + ((z - 2.1) / .40) ** 2)) * ss(.3, .55, x)                  # hollow of the flank
    h += .008 * math.sin(y * 22) * ss(-.7, -.4, y) * ss(.75, .5, y) * ss(1.2, 1.5, z) * ss(2.4, 2.1, z)         # ribs
    if y < -2.45 and z < 2.25: h += .0065 * math.sin(z * 62)                                                      # rings of the trunk
    for kz, w in ((.83, .10), (.30, .07)): h += .010 * math.sin((z - kz) * 70) * math.exp(-((z - kz) / w) ** 2) * (1 if y > -2.3 else 0)       # knees and ankles
    h += .010 * noise.noise(p * 5) + .006 * noise.noise(p * 13)
    return h
mv = [v.co + v.normal * relief(v.co, v.normal) for v in me.vertices]
for v, c in zip(me.vertices, mv): v.co = c
for v in me.vertices:                                     # flat soles
    if v.co.z < .035: v.co.z = max(0, v.co.z * .3)
apply(ele, "DECIMATE", ratio=float(os.environ.get("KEEP", ".17")))
me = ele.data; me.update()
bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])

# ---------------------------------------------------------------- materials
def mat(name, image=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .85
    if image:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(tex, image)); m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    else:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"; m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m
SKIN, HOUSING, CLOTH, METAL = mat("skin", "elephant_skin.jpg"), mat("housing", "elephant_cloth.jpg"), mat("cloth"), mat("metal")
parts = []
DIRS = []
for i in range(48):
    z_ = 1 - 2 * (i + .5) / 48; r_ = math.sqrt(1 - z_ * z_); a_ = i * 2.39996; DIRS.append(V((math.cos(a_) * r_, math.sin(a_) * r_, z_)))
def shade(w, n, reach=1.1):
    got = tot = 0
    for d in DIRS:
        c = d.dot(n)
        if c < .08: continue
        k = c * (.55 + .45 * d.z); tot += k; h = bvh.ray_cast(w + n * .025, d, reach); got += k * (1 if h[0] is None else .55 * h[3] / reach)
    return got / tot if tot else 1
def finish(o, material, color, weights, uv=None):
    m = o.data; m.materials.clear(); m.materials.append(material); m.update()
    a = m.color_attributes.get("Col") or m.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in m.vertices: a.data[v.index].color = (*color(v), 1)
    lay = m.uv_layers.get("UVMap") or m.uv_layers.new(name="UVMap")
    if uv:
        for p in m.polygons:
            for li in p.loop_indices: lay.data[li].uv = uv(m.vertices[m.loops[li].vertex_index], p)
    for p in m.polygons: p.use_smooth = True; p.material_index = 0
    for v in m.vertices:
        ws = weights(v.co); s = sum(x for _, x in ws) or 1
        for n, x in ws:
            if x > .004: (o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([v.index], x / s, "REPLACE")
    parts.append(o); return o

# ---------------------------------------------------------------- bones and what follows them
HIP = {"F": 1.72, "H": 1.70}
J = {w: [V((LEG[w][0][0], leg_at(w, z)[1], z)) for z in (HIP[w], .80, .18, 0)] for w in "FH"}
TB = 7; TJ = [trunk(i / TB)[0] for i in range(TB + 1)]
BONES = [("root", (0, 0, 0), (0, 0, .4), None), ("body", (0, 1.2, 2.1), (0, -1.3, 2.1), "root"), ("head", (0, -1.66, 2.2), (0, -2.4, 2.5), "body")]
for i in range(TB): BONES.append(("trunk%d" % (i+1), TJ[i], TJ[i+1], "trunk%d" % i if i else "head"))
for s, sd in (("L", 1), ("R", -1)):
    BONES.append(("ear" + s, (sd * .40, -2.02, 2.45), (sd * .62, -1.62, 2.40), "head"))
    BONES.append(("hem" + s, (sd * .55, .2, 2.55), (sd * .95, .2, 1.2), "body"))
    for w in "FH":
        q = [V((sd * p.x, p.y, p.z)) for p in J[w]]
        for n, a, b, par in (("up", q[0], q[1], "root"), ("lo", q[1], q[2], w + s + "up"), ("ft", q[2], q[3] + V((0, -.06, .02)), w + s + "lo")): BONES.append((w + s + n, a, b, par))
TAIL = [V((0, 1.90, 2.16)), V((0, 2.06, 1.75)), V((0, 2.10, 1.30)), V((0, 2.08, .92))]
for i in range(3): BONES.append(("tail%d" % (i+1), TAIL[i], TAIL[i+1], "tail%d" % i if i else "body"))
ad = bpy.data.armatures.new("Rig"); arm = bpy.data.objects.new("Rig", ad); SC.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
for n, a, b, p in BONES:
    e = ad.edit_bones.new(n); e.head, e.tail = V(a), V(b); e.parent = ad.edit_bones.get(p) if p else None
bpy.ops.object.mode_set(mode="OBJECT")
def on_trunk(c):
    best = min(((trunk(i / 60)[0] - c).length, i / 60) for i in range(61)); return best[1], best[0] / trunk(best[1])[1]
def chain(t):                                             # share of each trunk bone at t
    u = t * TB - .5; i = max(0, min(TB - 1, int(math.floor(u)))); f = max(0, min(1, u - i)); r = [("trunk%d" % (i+1), 1 - f)]
    if i + 1 < TB: r.append(("trunk%d" % (i+2), f))
    return r
def skin_w(c):
    sd = "L" if c.x > 0 else "R"; r = {}
    left = 1.0
    if c.y < -2.42 and c.z < 2.45:
        t, d = on_trunk(c); k = ss(.02, .20, t) * ss(1.75, 1.2, d)
        if c.z > 1.5 and abs(c.x) > .13 and t < .5: k *= ss(.26, .15, abs(c.x))
        for n, x in chain(t): r[n] = r.get(n, 0) + x * k
        left -= k
    for w in "FH":
        x, y, rx, ry = leg_at(w, c.z); d = math.hypot((abs(c.x) - x) / rx, (c.y - y) / ry)
        k = ss(1.95, 1.12, c.z) * ss(1.7, 1.08, d) * left
        if k <= 0: continue
        lo, ft = ss(.98, .64, c.z), ss(.27, .11, c.z)
        for n, x in (("up", (1 - lo)), ("lo", lo * (1 - ft)), ("ft", lo * ft)): r[w + sd + n] = r.get(w + sd + n, 0) + x * k
        left -= k
    h = ss(-1.40, -1.92, c.y) * left
    r["head"] = h; r["body"] = r.get("body", 0) + left - h
    return list(r.items())

# ---------------------------------------------------------------- hide
GREY, DUST, PINK, DEEP = (.335, .312, .315), (.52, .42, .325), (.74, .45, .385), (.13, .10, .10)
CURV = [0.0] * len(me.vertices); cnt = [0] * len(me.vertices)
for e in me.edges:
    a, b = e.vertices; d = me.vertices[b].co - me.vertices[a].co; l = d.length or 1; c = (me.vertices[b].normal - me.vertices[a].normal).dot(d) / (l * l)
    for q in (a, b): CURV[q] += c; cnt[q] += 1
def freckle(p, k):                                         # the pale, freckled skin of an old bull
    return k * ss(-.25, .35, noise.noise(p * 9) + .5 * noise.noise(p * 23))
def hide(v):
    p, n = v.co, v.normal; c = GREY
    c = lerp(c, DUST, .40 * ss(.2, 1, n.z) + .42 * ss(.75, .05, p.z) + .18 * noise.noise(p * 1.7))
    if p.y < -2.35:
        t, d = on_trunk(p); c = lerp(c, PINK, freckle(p, .52 * ss(.75, .1, t)))
    c = lerp(c, DEEP, .75 * math.exp(-(((p.y + 2.40) / .09) ** 2 + ((p.z - 2.31) / .06) ** 2)) * ss(.2, .3, abs(p.x)))         # about the eye
    c = lerp(c, DEEP, .62 * ss(-1.42, -1.70, p.y) * ss(-2.14, -1.98, p.y) * ss(1.85, 2.1, p.z) * ss(2.95, 2.7, p.z) * ss(.2, .34, abs(p.x)))      # shade behind the ear
    c = lerp(c, DEEP, .55 * math.exp(-(((p.y + 2.18) / .045) ** 2 + ((p.z - 2.36) / .11) ** 2)) * ss(.25, .35, abs(p.x)))       # the stain of musth
    m = max(-1, min(1, CURV[v.index] / max(1, cnt[v.index]) * .10))
    a = (.20 + .80 * shade(p, n) ** 1.25) * (1 + (.25 if m > 0 else .6) * m); return tuple(x * (a + (1 - a) * t) for x, t in zip(c, (.12, .05, .07)))
def box(v, p):
    c, n = v.co, p.normal; a = [abs(x) for x in n]; k = 1.45
    return (c.y * k, c.z * k) if a[0] >= a[1] and a[0] >= a[2] else ((c.x * k, c.z * k) if a[1] >= a[2] else (c.x * k, c.y * k))
finish(ele, SKIN, hide, skin_w, box)

def ear(sd):
    """An Indian bull's ear: three-cornered, its upper rim folded over."""
    A, B = V((.40, -2.12, 2.84)), V((.385, -2.16, 1.98)); NV, NU = 15, 10; P = []
    for i in range(NV):
        t = i / (NV - 1); wd = .74 * spline([(0, (.42,)), (.12, (.80,)), (.35, (1.0,)), (.6, (.88,)), (.82, (.52,)), (1, (.12,))], t)[0]
        base = A.lerp(B, t) + V((0, 0, -.05 * math.sin(t * math.pi)))
        for j in range(NU):
            u = j / (NU - 1); q = u * wd
            p = base + V((q * (.50 - .22 * u), q * .90, .10 * u * (1 - 2.6 * t) - .20 * t * u))
            p.x += .030 * math.sin(u * 9 + t * 5) * u + .02 * math.sin(t * 17) * u * u; p.y += .02 * math.sin(t * 13) * u
            f = ss(.16, 0, t) * ss(.1, .9, u); p += V((.10 * f, -.05 * f, -.06 * f))
            P.append(V((sd * p.x, p.y, p.z)))
    F = [(i*NU + j, i*NU + j + 1, (i+1)*NU + j + 1, (i+1)*NU + j) for i in range(NV - 1) for j in range(NU - 1)]
    o = mesh("ear", P, F); apply(o, "SOLIDIFY", thickness=.022, offset=0); fix(o); o.data.update()
    def col(v):
        r = max(0, min(1, (v.co.y + 2.12) / .62)); c = lerp(lerp(GREY, DUST, .35), PINK, freckle(v.co, .85 * ss(.40, 1, r))); a = .74 + .42 * ss(0, .5, r) * (.85 + .25 * noise.noise(v.co * 7)) - .16 * ss(.4, 1, abs(math.sin(math.atan2(v.co.z - 2.42, v.co.y + 2.16) * 7))) * ss(.1, .4, r) * ss(1, .6, r)
        return tuple(x * a for x in c)
    n = "earL" if sd > 0 else "earR"
    finish(o, SKIN, col, lambda c: [(n, ss(-2.10, -1.90, c.y) + .02), ("head", 1 - ss(-2.10, -1.90, c.y))], box)
for sd in (1, -1): ear(sd)
HEAD, BD = (lambda c: [("head", 1)]), (lambda c: [("body", 1)])
def cast(o_, d): h = bvh.ray_cast(V(o_), V(d).normalized(), 5); return h[0], h[1]
IVORY, BRASS, STEEL, DARK = (.56, .47, .34), (.60, .38, .13), (.42, .42, .44), (.018, .012, .010)
flat = lambda c: (lambda v: c)
for sd in (1, -1):
    p, n = cast((sd * 2, -2.42, 2.305), (-sd, 0, 0)); e = p - n * .022
    finish(ball(e, .044, 14, "eye"), CLOTH, lambda v, e=e: (.16, .075, .02) if (v.co - e).normalized().dot(V((sd * .95, -.30, .05))) > .72 and (v.co - e).normalized().dot(V((sd * .95, -.30, .05))) < .93 else DARK, HEAD)
    for up in (1, -1):                                     # lids
        q = [e + V((sd * (.030 + .020 * math.sin(k / 8 * math.pi)), -.062 + .124 * k / 8, up * (.018 + .022 * math.sin(k / 8 * math.pi)))) for k in range(9)]
        finish(tube("lid", q, lambda t: .006 + .013 * math.sin(t * math.pi), 6), CLOTH, flat((.085, .066, .060)), HEAD)
    T = [V((sd * x, y, z)) for x, y, z in ((.200, -2.46, 1.90), (.215, -2.74, 1.70), (.245, -3.02, 1.55), (.27, -3.32, 1.485), (.268, -3.62, 1.53), (.235, -3.88, 1.67), (.21, -3.98, 1.76))]
    path = [V(spline([(i / 6, tuple(p)) for i, p in enumerate(T)], k / 24)) for k in range(25)]
    R = lambda t: .082 * (1 - t) ** .55 * (1 - .25 * t) + .004
    finish(tube("tusk", path, R, 12), CLOTH, lambda v: lerp((.30, .20, .12), IVORY, ss(-2.6, -2.95, v.co.y)), HEAD)
    for k, w in ((8, 1), (13, 1), (18, 2)):                # bands on the tusk, and a cap of steel
        c0 = path[k]; ax = (path[k+1] - path[k-1]).normalized()
        finish(tube("band", [c0 - ax * .035 * w, c0 - ax * .030 * w, c0 + ax * .030 * w, c0 + ax * .035 * w], lambda t, k=k: R(k / 24) + (.004 if t in (0, 1) else .014), 12), METAL, flat(BRASS), HEAD)
    finish(tube("point", [p + (path[-1] - path[-3]).normalized() * .0 for p in path[21:]] + [path[-1] + (path[-1] - path[-3]).normalized() * .16], lambda t: .050 * (1 - t) ** .8 + .003, 10), METAL, flat(STEEL), HEAD)
for w in "FH":
    for sd in (1, -1):
        x, y, rx, ry = leg_at(w, .06); n = w + ("L" if sd > 0 else "R") + "ft"
        for k in range(5 if w == "F" else 4):              # nails
            q = -math.pi / 2 + (k - (2 if w == "F" else 1.5)) * .46; c = (sd * x + math.cos(q) * rx * .97, y + math.sin(q) * ry * .97, .062)
            finish(ball(c, (.046, .034, .058), 8, "nail"), CLOTH, lambda v: lerp((.13, .095, .07), (.42, .33, .24), ss(.01, .1, v.co.z)), lambda c, n=n: [(n, 1)])
        x, y, rx, ry = leg_at(w, .36); ln = w + ("L" if sd > 0 else "R") + "lo"        # anklets
        for z in (.345, .40):
            ring = [V((sd * x + math.cos(q) * (rx + .030), y + math.sin(q) * (ry + .030), z)) for q in (k * 2 * math.pi / 14 for k in range(15))]
            finish(tube("anklet", ring, .020, 6, side=V((0, 0, 1))), METAL, flat(BRASS), lambda c, n=ln: [(n, 1)])
def tail_w(c):
    u = max(0, min(2.999, (TAIL[0].z - c.z) / (TAIL[0].z - TAIL[3].z) * 3)); i = int(u); f = ss(.5, 1, u - i); r = [("tail%d" % (i + 1), 1 - f if i < 2 else 1)]
    return r + ([("tail%d" % (i + 2), f)] if i < 2 else [])
pt = [V(spline([(i / 3, tuple(p)) for i, p in enumerate(TAIL)], k / 14)) for k in range(15)]
finish(tube("tail", pt, lambda t: .075 * (1 - t) ** .7 + .018, 10), SKIN, lambda v: tuple(x * .72 for x in GREY), tail_w, box)
for k in range(9):
    a = k * .7; z0 = 1.12 - .02 * k; e = TAIL[3] + V((.10 * math.cos(a), .08 * math.sin(a), -.18 - .05 * (k % 3)))
    finish(tube("tuft", [V(spline([(0, tuple(TAIL[3] + V((0, 0, z0 - .92)))), (.5, tuple(TAIL[3].lerp(e, .4))), (1, tuple(e))], u / 5)) for u in range(6)], lambda t: .016 * (1 - t) + .003, 5), CLOTH, flat((.030, .022, .020)), tail_w)

# ---------------------------------------------------------------- the dress
OFF = .045
def flank(y, z):
    """Half-width of the animal at (y, z), without the legs' lower part."""
    h = bvh.ray_cast(V((2.2, y, z)), V((-1, 0, 0)), 2.2); return h[0].x if h[0] else 0
def housing():
    Y0, Y1, NY, NS = 1.50, -1.18, 45, 17; HEM = 1.06
    for sd in (1, -1):
        P, uv = [], []
        for i in range(NY):
            y = Y0 + (Y1 - Y0) * i / (NY - 1); t0 = bvh.ray_cast(V((0, y, 4)), V((0, 0, -1)), 4)[0].z + OFF; pts_ = [V((0, y, t0))]
            hem = HEM + .05 * math.sin(i * .9) * .3 + .10 * abs(i / (NY - 1) - .5) * 2; mx = 0
            for k in range(1, 40):                           # down over the ribs, then hanging free
                z = t0 - OFF - (t0 - OFF - hem) * (k / 39) ** 1.35; mx = max(mx, flank(y, z) + OFF); pts_.append(V((mx, y, z)))
            L = [0]
            for a, b in zip(pts_, pts_[1:]): L.append(L[-1] + (b - a).length)
            for j in range(NS):
                s = L[-1] * j / (NS - 1); k = max(0, min(len(L) - 2, next((q for q in range(len(L) - 1) if L[q + 1] >= s), len(L) - 2))); p = pts_[k].lerp(pts_[k + 1], (s - L[k]) / max(1e-6, L[k + 1] - L[k]))
                fall = ss(1.95, 1.1, p.z); p.x += fall * (.045 * math.sin(i * .84 + .6 * math.sin(i * .37)) + .03)
                P.append(V((sd * p.x, p.y, p.z))); uv.append((.006 + .738 * i / (NY - 1), .003 + .99 * (1 - j / (NS - 1))))
        F = [(i*NS + j, i*NS + j + 1, (i+1)*NS + j + 1, (i+1)*NS + j) for i in range(NY - 1) for j in range(NS - 1)]
        if sd < 0: F = [f[::-1] for f in F]
        o = mesh("housing", P, F)
        if sum(p.normal.x * p.area for p in o.data.polygons) * sd < 0: o.data.flip_normals()
        n = "hemL" if sd > 0 else "hemR"
        def col(v, sd=sd):
            fall = ss(1.95, 1.1, v.co.z); a = .62 + .38 * ss(-.6, .5, v.normal.z + .4 * abs(v.normal.x)) - .30 * fall * max(0, -v.normal.y * sd * .0 + abs(v.normal.y)); return (a, a * .985, a * .97)
        finish(o, HOUSING, col, lambda c, n=n: [(n, ss(2.4, 1.3, c.z)), ("body", 1 - ss(2.4, 1.3, c.z))], lambda v, p, uv=uv: uv[v.index])
        for i in range(1, NY - 1, 3):                       # tassels at the hem
            c = P[i * NS + NS - 1] + V((sd * .012, 0, -.02))
            finish(ball(c, .022, 6, "bead"), METAL, flat(BRASS), lambda c, n=n: [(n, 1)])
            finish(tube("tassel", [c - V((0, 0, .015)), c - V((0, 0, .05)), c - V((0, 0, .13))], lambda t: .014 + .016 * t, 6), CLOTH, lambda v: lerp((.36, .03, .02), (.12, .01, .01), ss(1.05, .9, v.co.z)), lambda c, n=n: [(n, 1)])
housing()
Vs_, Fs_ = [v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons]
for o in parts:
    if o.name.startswith("housing"): k = len(Vs_); Vs_ += [v.co.copy() for v in o.data.vertices]; Fs_ += [tuple(q + k for q in p.vertices) for p in o.data.polygons]
over = BVHTree.FromPolygons(Vs_, Fs_)
def brow():
    P, uv, NZ, NX = [], [], 18, 9
    for i in range(NZ):
        t = i / (NZ - 1); z = 3.02 - 1.16 * t; hw = spline([(0, (.27,)), (.3, (.29,)), (.62, (.215,)), (.86, (.16,)), (1, (.02,))], t)[0]
        for j in range(NX):
            u = j / (NX - 1) * 2 - 1; h = cast((u * hw, -4, z), (0, 1, 0))
            if h[0] is None or h[0].y > -1.75: h = cast((u * hw, -2.05 - .2 * t, 4), (0, 0, -1))
            P.append(h[0] + h[1] * .030); uv.append((.752 + .246 * (u * .5 + .5), 1 - .96 * t))
    F = [(i*NX + j, i*NX + j + 1, (i+1)*NX + j + 1, (i+1)*NX + j) for i in range(NZ - 1) for j in range(NX - 1)]; o = mesh("brow", P, F)
    if sum(p.normal.y for p in o.data.polygons) > 0: o.data.flip_normals()
    finish(o, HOUSING, lambda v: (.95, .93, .9), skin_w, lambda v, p: uv[v.index])
    for i in (2, 6, 10, 14):                                # bosses of brass
        c = P[i * NX + NX // 2]; h = cast((c.x, -4, c.z), (0, 1, 0)); n = h[1] if h[0] else V((0, -1, 0))
        finish(ball(c + n * .012, (.062, .030, .062), 12, "boss"), METAL, flat(BRASS), skin_w)
    for j in (0, NX - 1):
        finish(tube("edge", [P[i * NX + j] + V((0, -.006, 0)) for i in range(NZ)], .015, 6), METAL, flat(BRASS), skin_w)
brow()
def hoop(y, off, r, material, c, w, zlo=-9, seg=26, flat_=1.0, tilt=0.0, bvh=bvh):
    ring = []
    for k in range(seg + 1):
        q = k * 2 * math.pi / seg; z, hw, u, d = torso(y); d_ = V((math.cos(q), 0, math.sin(q))); h = bvh.ray_cast(V((0, y + tilt * d_.z, z)) + d_ * 2.4, -d_, 2.4)
        p = h[0] if h[0] else V((0, y, z)); ring.append(p + d_ * off)
    ring = [p for p in ring if p.z > zlo]; finish(tube("hoop", ring, r, 6, flat_, side=V((0, 1, 0))), material, flat(c), w)
ROPE = (.26, .17, .085)
for y in (-.42, .62):
    for dy in (-.045, .045): hoop(y + dy, .012, .026, CLOTH, ROPE, BD, bvh=over)
for k in range(3):                                         # collars: cord, and pendants of brass
    hoop(-1.50 - .05 * k, .022, .020, CLOTH if k == 1 else METAL, (.30, .03, .025) if k == 1 else BRASS, skin_w)
for k in range(-7, 8):
    q = -math.pi / 2 + k * .21; z, hw, u, d = torso(-1.62); d_ = V((math.cos(q), 0, math.sin(q))); h = bvh.ray_cast(V((0, -1.64, z)) + d_ * 2.4, -d_, 2.4)
    if h[0]: finish(ball(h[0] + d_ * .035 + V((0, -.03, -.05)), (.042, .02, .060), 8, "pendant"), METAL, flat(BRASS), skin_w)
for sd in (1, -1):                                         # a bell on each flank
    x = flank(-.86, 1.35) + .10; top = V((sd * x, -1.02, 1.62))
    finish(tube("cord", [V((sd * (flank(-1.0, 2.2) + .06), -1.02, 2.3)), V((sd * (x + .02), -1.02, 1.95)), top], .014, 5), CLOTH, flat(ROPE), BD)
    finish(tube("bell", [top, top - V((0, 0, .03)), top - V((0, 0, .12)), top - V((0, 0, .20)), top - V((0, 0, .235))], lambda t: .03 + .085 * t ** .7, 12), METAL, flat(BRASS), BD)

# ---------------------------------------------------------------- the howdah
WOOD, WOOD2, RED = (.105, .042, .022), (.17, .075, .035), (.30, .028, .022)
def block(c, s, col, material=CLOTH, w=BD, bevel=.012, rot=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); m = bpy.data.meshes.new("block"); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new("block", m); SC.collection.objects.link(o)
    m.transform(Matrix.Translation(V(c)) @ (rot.to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*s, 1))); apply(o, "BEVEL", width=bevel, segments=2)
    return finish(o, material, (lambda v: tuple(x * (.72 + .28 * max(0, v.normal.z) + .10 * noise.noise(v.co * 9)) for x in col)), w)
HB, HY = 3.05, .12                                         # its floor, its middle
for k, (z, sx, sy, c) in enumerate(((2.86, 1.34, 1.72, RED), (2.985, 1.24, 1.60, (.42, .33, .19)))): block((0, HY, z), (sx, sy, .17), c, bevel=.075)       # two quilts
for sd in (1, -1): block((sd * .47, HY, HB + .06), (.09, 1.42, .10), WOOD2)
for y in (-.62, .62): block((0, HY + y, HB + .06), (1.04, .09, .10), WOOD2)
for sd in (1, -1):
    for y in (-.60, 0, .60):                               # posts with brass knobs
        block((sd * .47, HY + y, HB + .36), (.075, .075, .66), WOOD); finish(ball((sd * .47, HY + y, HB + .73), .052, 10, "knob"), METAL, flat(BRASS), BD)
    for z in (.20, .60): block((sd * .47, HY, HB + z), (.05, 1.26, .055), WOOD2)
    for i, y in enumerate((-.30, .30)):                    # carved panels: a field, a frame, a rosette
        block((sd * .465, HY + y, HB + .40), (.028, .50, .34), RED); finish(ball((sd * .485, HY + y, HB + .40), (.018, .10, .10), 14, "ros"), METAL, flat(BRASS), BD)
        for q in range(8): a = q * math.pi / 4; finish(ball((sd * .482, HY + y + math.cos(a) * .165, HB + .40 + math.sin(a) * .125), (.012, .026, .026), 6, "stud"), METAL, flat(BRASS), BD)
for z in (.20, .60): block((0, HY + .60, HB + z), (.94, .05, .055), WOOD2)
block((0, HY + .60, HB + .40), (.86, .028, .34), RED)
rot = Euler((math.radians(14), 0, 0)); BC = V((0, HY - .76, HB + .46))                     # the high fore-board, sheathed in brass
on = lambda x, y, z: BC + rot.to_matrix() @ V((x, y, z))
block(BC, (1.06, .055, .92), WOOD, rot=rot); block(on(0, -.035, .01), (.92, .03, .76), (.42, .26, .09), METAL, rot=rot, bevel=.02)
finish(ball(on(0, -.05, .03), (.17, .05, .17), 14, "sun"), METAL, flat((.70, .50, .20)), BD)
for q in range(12): a = q * math.pi / 6; finish(ball(on(math.cos(a) * .27, -.05, .03 + math.sin(a) * .27), (.030, .022, .030), 6, "ray"), METAL, flat(BRASS), BD)
for sd in (1, -1): finish(ball(on(sd * .48, 0, .49), .055, 10, "knob"), METAL, flat(BRASS), BD)
STAND = V((-.40, HY + .66, HB + .1))
finish(tube("socket", [STAND, STAND + V((0, 0, .62))], .034, 8), METAL, flat(BRASS), BD)
# the sword bound to the trunk: straight, broad, two-edged; and its cords
tip, r = trunk(.93); d = (trunk(1)[0] - trunk(.86)[0]).normalized(); fwd = V((0, -.975, .10)).normalized(); up_ = V((1, 0, 0)).cross(fwd).normalized(); g = trunk(1)[0] - d * .06
TW = lambda c: [("trunk%d" % TB, 1)]
P = []; L_ = 1.02
for i, (t, w_) in enumerate(((0, .040), (.10, .046), (.55, .052), (.84, .060), (.95, .040), (1, .002))):
    c = g + fwd * (.10 + L_ * t); P += [c + up_ * w_, c + V((.012, 0, 0)), c - up_ * w_, c - V((.012, 0, 0))]
F = [(i*4 + k, i*4 + (k+1) % 4, i*4 + 4 + (k+1) % 4, i*4 + 4 + k) for i in range(5) for k in range(4)]
blade = fix(mesh("blade", P, F)); finish(blade, METAL, flat((.55, .55, .58)), TW)
for p in blade.data.polygons: p.use_smooth = False
finish(tube("guard", [g + fwd * .08 - up_ * .13, g + fwd * .08 + up_ * .13], .020, 8), METAL, flat(BRASS), TW)
finish(tube("grip", [g - fwd * .16, g + fwd * .08], .022, 8), CLOTH, flat(RED), TW)
for k in range(4):
    c, r = trunk(.90 + k * .028); a = (trunk(.95)[0] - trunk(.88)[0]).normalized()
    finish(tube("cord", [c - a * .012, c + a * .012], r + .014, 10), CLOTH, flat(ROPE), TW)

# ---------------------------------------------------------------- join
TALLY = {}
for o in parts: n = o.name.split(".")[0]; TALLY[n] = TALLY.get(n, 0) + sum(len(p.vertices) - 2 for p in o.data.polygons)
print(sorted(TALLY.items(), key=lambda x: -x[1])[:16])
bpy.ops.object.select_all(action="DESELECT")
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = ele; bpy.ops.object.join(); ele.name = ele.data.name = "Elephant"
ele.parent = arm; md = ele.modifiers.new("Armature", "ARMATURE"); md.object = arm
ele.data.color_attributes.active_color = ele.data.color_attributes["Col"]; ele.data.color_attributes.render_color_index = ele.data.color_attributes.find("Col")
def marker(n, p, bone):
    e = bpy.data.objects.new(n, None); SC.collection.objects.link(e); e.parent = arm; e.parent_type = "BONE"; e.parent_bone = bone; bpy.context.view_layer.update(); e.matrix_world = Matrix.Translation(V(p))
marker("Neck", (0, -1.60, 2.70), "body"); marker("Howdah", (0, HY - .05, HB), "body"); marker("Standard", STAND + V((0, 0, .55)), "body")
marker("Brow", (0, -2.62, 2.55), "head"); marker("Blade", g + fwd * .8, "trunk%d" % TB)
print("[elephant] triangles", sum(len(p.vertices) - 2 for p in ele.data.polygons), "height", round(max(v.co.z for v in ele.data.vertices), 2))

# ---------------------------------------------------------------- how it moves
PB = arm.pose.bones; REST = {b.name: b.bone.matrix_local.to_3x3() for b in PB}
for b in PB: b.rotation_mode = "QUATERNION"
def turn(n, pitch=0, yaw=0, roll=0, loc=None):
    """Degrees in the animal's own axes. pitch > 0 lifts what points forward."""
    q = (Matrix.Rotation(math.radians(yaw), 3, "Z") @ Matrix.Rotation(math.radians(roll), 3, "Y") @ Matrix.Rotation(math.radians(-pitch), 3, "X"))
    R = REST[n]; PB[n].rotation_quaternion = (R.inverted() @ q @ R).to_quaternion()
    if loc is not None: PB[n].location = R.inverted() @ V(loc)
def leg(w, s, y, z, shift=0.0, drop=0.0):
    """Foot at (y, z) from where it rests; the knee gives way forward, as an elephant's does."""
    h, k, a, f = (V((0, p.y, p.z)) for p in J[w]); n = w + s; h2 = h + V((0, shift, -drop)); t = a + V((0, y, z))
    A, B = (k - h).length, (a - k).length; d = t - h2; D = max(.4, min(A + B - 1e-3, d.length)); ang = lambda v: math.atan2(-v.y, -v.z)      # 0 is straight down, + forward
    c = math.acos(max(-1, min(1, (A * A + D * D - B * B) / (2 * A * D)))); c2 = math.acos(max(-1, min(1, (A * A + B * B - D * D) / (2 * A * B))))
    up = ang(d) + c; lo = up - (math.pi - c2)
    u0, l0 = ang(k - h), ang(a - k); du, dl = up - u0, lo - l0
    turn(n + "up", math.degrees(du), loc=(0, shift, -drop)); turn(n + "lo", math.degrees(dl - du)); turn(n + "ft", math.degrees(-dl) * .92 - 26 * max(0, z) / .2 * .6)
def key(f):
    for b in PB:
        b.keyframe_insert("rotation_quaternion", frame=f)
        if b.name in ("root", "body") or b.name.endswith("up"): b.keyframe_insert("location", frame=f)
arm.animation_data_create()
def clip(name, secs, pose, step=2):
    act = bpy.data.actions.new(name); arm.animation_data.action = act; n = round(secs * 30); last = {}
    for f in range(0, n + 1, step):
        for b in PB: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
        pose(f / n, f / 30)
        for b in PB:                                        # the short way round
            if b.name in last and last[b.name].dot(b.rotation_quaternion) < 0: b.rotation_quaternion.negate()
            last[b.name] = b.rotation_quaternion.copy()
        key(f)
    arm.animation_data.action = None; tr = arm.animation_data.nla_tracks.new(); tr.name = name; tr.strips.new(name, 0, act); tr.mute = True
S = lambda x: math.sin(x * 2 * math.pi)
def nose(a, side=0):                                       # each joint's own bend; + lifts it forward
    for i in range(TB): turn("trunk%d" % (i + 1), a[i], side / TB)
def mix(a, b, t): return [x + (y - x) * t for x, y in zip(a, b)]
def ears(o, f=0): turn("earL", 0, -o - f); turn("earR", 0, o + f)
def rest_tail(t): turn("tail1", 0, 0, 7 * S(t)); turn("tail2", 0, 0, 9 * S(t - .12)); turn("tail3", 0, 0, 10 * S(t - .24))
HANG, HIGH, CURL = [-3, -2, 0, 4, 8, 12, 10], [34, 30, 26, 14, 4, -14, -26], [14, 18, 30, 40, 44, 40, 30]
def stand(drop=0.0, back=0.0):
    for w in "FH":
        for s in "LR": leg(w, s, 0, 0, -back, drop)
def idle(t, _):
    b = .012 * S(t); turn("body", .4 * S(t + .2), 0, .9 * S(t), (0, .02 * S(t), -.01 + b)); stand(.01 - b, -.02 * S(t))
    turn("head", 1.8 * S(t + .3), 2.2 * S(t)); nose([h + k * S(t - i * .06) for i, (h, k) in enumerate(zip(HANG, (2, 2.5, 3, 3.5, 4, 5, 6)))], 6 * S(t))
    ears(6 + 13 * S(t * 2)); rest_tail(t * 2); turn("hemL", 0, 0, -.8 * S(t)); turn("hemR", 0, 0, -.8 * S(t))
clip("idle", 4.0, idle, 3)
def gait(t, reach, duty, lift, shift, drop, phase):
    for (w, s), p in phase.items():
        u = (t + p) % 1
        if u < duty: k = u / duty; y, z = -reach + 2 * reach * k, 0
        else: k = (u - duty) / (1 - duty); e = k * k * (3 - 2 * k); y, z = reach - 2 * reach * e, lift * math.sin(k * math.pi) ** .9
        leg(w, s, y, z, shift * y / reach, drop)
AMBLE = {("H", "L"): 0, ("F", "L"): .78, ("H", "R"): .5, ("F", "R"): .28}
def walk(t, _):
    b = .022 * S(t * 2 + .1); turn("body", .8 * S(t * 2), 1.2 * S(t), 1.8 * S(t + .1), (.03 * S(t), 0, b - .03)); gait(t, .50, .64, .17, .16, .03 - b, AMBLE)
    turn("head", 2.5 * S(t * 2 + .3), 2 * S(t)); nose([3 * S(t * 2 + .1 - i * .07) + h + 1 for i, h in enumerate(HANG)], 10 * S(t)); ears(8 + 9 * S(t * 2 - .2)); rest_tail(t)
    turn("hemL", 0, 0, -3.0 * S(t) - 1.5); turn("hemR", 0, 0, -3.0 * S(t) + 1.5)
clip("walk", 1.5, walk)
def charge(t, _):
    b = .045 * S(t * 2 + .1); turn("body", 2.2 * S(t * 2 + .1) - 1.5, 1.5 * S(t), 2.2 * S(t + .1), (.03 * S(t), 0, b - .05)); gait(t, .60, .54, .26, .20, .05 - b, AMBLE)
    turn("head", -9 + 4 * S(t * 2 + .3), 1.5 * S(t)); nose([x + 3 * S(t * 2 - i * .06) for i, x in enumerate([4, 10, 16, 18, 14, 8, 4])]); ears(34 + 6 * S(t * 2 - .2)); turn("tail1", 0, 0, 5 * S(t)); turn("tail2", -30, 0, 8 * S(t)); turn("tail3", -20)
    turn("hemL", 0, 0, -5 * S(t) - 3); turn("hemR", 0, 0, -5 * S(t) + 3)
clip("charge", .8, charge)
def env(t, a, b, c, d): return ss(a, b, t) * (1 - ss(c, d, t))
def trumpet(t, s):
    k = env(t, .04, .30, .72, 1); w = .6 * math.sin(s * 34) * k
    turn("body", 3.5 * k, 0, .4 * w, (0, .05 * k, -.02 * k)); stand(.02 * k, .0); turn("head", 17 * k + w, 0); nose(mix(HANG, [x + w * 1.5 for x in HIGH], k)); ears(6 + 34 * k + 5 * math.sin(s * 20) * k); rest_tail(t)
clip("trumpet", 2.2, trumpet)
def sweep(t, s):
    """The blade is drawn up and back, hangs a moment, and comes down along the lane."""
    up, hit, off = ss(.02, .40, t), ss(.50, .62, t), ss(.72, 1, t); k = up * (1 - hit); d = hit * (1 - off)
    turn("body", 3 * k - 4 * d, 0, 0, (0, .08 * k - .14 * d, -.03 * d)); stand(.03 * d, 0); turn("head", 14 * k - 17 * d, 0)
    a = mix(HANG, [40, 38, 34, 26, 16, 6, 0], k); a = mix(a, [16, 20, 20, 16, 10, 2, -4], d) if d > 0 else a; nose(a); ears(6 + 30 * max(k, d)); rest_tail(t)
clip("sweep", 1.9, sweep)
def struck(t, s):
    """Hooves on the brow: the head is borne down, then thrown up; he gives ground."""
    dn, up, off = env(t, 0, .07, .30, .42), env(t, .36, .50, .74, 1), 0; r = ss(.30, .8, t)
    turn("body", -5 * dn + 6 * up, 0, 2.5 * up * math.sin(s * 9), (0, .12 * dn, -.07 * dn)); stand(.07 * dn, 0); turn("head", -20 * dn + 24 * up, 5 * up * math.sin(s * 11)); nose(mix(mix(HANG, [-8, -6, 0, 10, 16, 20, 20], dn), HIGH, up)); ears(10 + 34 * max(dn, up)); rest_tail(t * 2)
clip("struck", 2.4, struck)

bpy.ops.object.select_all(action="DESELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_image_format="AUTO",
                          export_vertex_color="ACTIVE" if "ACTIVE" in str(bpy.ops.export_scene.gltf.get_rna_type().properties["export_vertex_color"].enum_items.keys()) else "MATERIAL")
for n in ("skin", "cloth"): shutil.copy(os.path.join(tex, "elephant_%s.jpg" % n), os.path.join(os.path.dirname(os.path.abspath(out)), "elephant_elephant_%s.jpg" % n))
print("[elephant] wrote", out)
