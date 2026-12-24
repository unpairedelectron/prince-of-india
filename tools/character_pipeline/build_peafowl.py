"""A peacock and a peahen in parts that code can move: body, neck, legs, two
wings, the folded train and the open fan. Colours are painted on the vertices.

python -I build_peafowl.py -- <out dir>
"""
import bpy, sys, os, math, random
from mathutils import Vector, Matrix

out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
BLUE, TEAL, GREEN, BRONZE = (.03, .13, .46), (.02, .30, .36), (.07, .27, .12), (.42, .27, .09)
BROWN, PALE, DARK, GOLD, WHITE = (.23, .15, .09), (.55, .47, .36), (.05, .045, .04), (.62, .50, .13), (.80, .78, .72)


class P:
    def __init__(s): s.V, s.F, s.C = [], [], []
    def tube(s, pts, rads, cols, n=9, flat=1.0):
        k0 = len(s.V)
        for i, (p, r) in enumerate(zip(pts, rads)):
            d = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized(); a = Vector((1, 0, 0)); b = d.cross(a).normalized()
            for j in range(n):
                t = j / n * 6.2832; s.V.append(Vector(p) + a * math.cos(t) * r + b * math.sin(t) * r * flat); c = cols[i]; k = .82 + .18 * math.sin(t); s.C.append(tuple(v * k for v in c))
        for i in range(len(pts) - 1):
            for j in range(n): m = (j + 1) % n; s.F.append((k0 + i * n + j, k0 + i * n + m, k0 + (i + 1) * n + m, k0 + (i + 1) * n + j))
        s.F.append(tuple(k0 + (len(pts) - 1) * n + j for j in range(n))); s.F.append(tuple(k0 + j for j in reversed(range(n))))
    def disc(s, at, r, col, nrm, n=8, sy=1.0, up=Vector((0, 0, 1))):
        k = len(s.V); nrm = Vector(nrm).normalized(); a = up.cross(nrm).normalized(); b = nrm.cross(a)
        for j in range(n): t = j / n * 6.2832; s.V.append(Vector(at) + a * math.cos(t) * r + b * math.sin(t) * r * sy); s.C.append(col)
        s.F.append(tuple(k + j for j in range(n)))
    def blade(s, a, b, w0, w1, c0, c1, nrm):
        a, b = Vector(a), Vector(b); side = (b - a).normalized().cross(Vector(nrm)).normalized(); k = len(s.V)
        s.V += [a - side * w0, a + side * w0, b + side * w1, b - side * w1]; s.C += [c0, c0, c1, c1]; s.F.append((k, k + 1, k + 2, k + 3))
    def done(s, name, at=(0, 0, 0)):
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(v - Vector(at)) for v in s.V], [], s.F); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.location = at
        me.polygons.foreach_set("use_smooth", [len(p.vertices) == 4 and name in ("body", "neck") for p in me.polygons]); ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for l in me.loops: ca.data[l.index].color = (*[min(1, max(0, v)) for v in s.C[l.vertex_index]], 1)
        me.materials.append(bpy.data.materials.get("bird") or bpy.data.materials.new("bird")); return o


def bird(name, male):                                     # stands on z = 0 and looks along -Y
    breast, back, rump = (BLUE, (.14, .19, .10), GREEN) if male else ((.30, .22, .13), BROWN, (.20, .13, .08)); k = 1.0 if male else .86; objs = []
    b = P(); b.tube([Vector(p) * k for p in ((0, -.235, .60), (0, -.19, .57), (0, -.08, .525), (0, .06, .515), (0, .18, .545), (0, .27, .59))], [r * k for r in (.03, .092, .128, .120, .082, .030)], [breast, breast, breast if male else back, back, rump, rump], 11, 1.08); objs.append(b.done("body"))
    nk = P(); col = BLUE if male else (.14, .24, .13); nk.tube([Vector(p) * k for p in ((0, -.16, .58), (0, -.235, .70), (0, -.245, .84), (0, -.25, .95), (0, -.275, 1.02), (0, -.32, 1.035))], [r * k for r in (.082, .050, .033, .031, .040, .018)], [breast, col, col, col, col if male else BROWN, WHITE], 9)
    nk.tube([Vector(p) * k for p in ((0, -.325, 1.034), (0, -.385, 1.012))], [.013 * k, .002], [PALE, PALE], 5)
    for s in (-1, 1): nk.disc((s * .0395 * k, -.292 * k, 1.03 * k), .013, WHITE, (s, 0, 0)); nk.disc((s * .041 * k, -.292 * k, 1.03 * k), .007, DARK, (s, 0, 0))
    for j in range(5): a = -.5 + j * .25; tip = Vector((math.sin(a) * .03, -.262 + .02 * j / 4, 1.05)) * k + Vector((math.sin(a) * .055, .035 - .02 * j, .085)); nk.blade(Vector((0, -.265, 1.052)) * k, tip, .002, .002, DARK, DARK, (0, 1, 0)); nk.disc(tip, .011, col, (1, 0, 0)); nk.disc(tip, .011, col, (0, 1, 0))
    objs.append(nk.done("neck", Vector((0, -.17, .60)) * k))
    lg = P()
    for s in (-1, 1):
        lg.tube([Vector(p) * k for p in ((s * .055, .02, .46), (s * .06, .04, .27), (s * .06, .0, .02))], [.032 * k, .013, .011], [BROWN if not male else (.10, .09, .07), PALE, PALE], 6)
        for t in (-.5, 0, .5): lg.blade((s * .06 * k, 0, .018), (s * .06 * k + math.sin(t) * .08, -math.cos(t) * .09, .004), .010, .004, PALE, PALE, (0, 0, 1))
    objs.append(lg.done("legs"))
    for s, n in ((-1, "wing_r"), (1, "wing_l")):             # spread: they fold by turning in at the shoulder
        w = P(); r0 = Vector((s * .10, -.10, .60)) * k
        for j in range(9):
            t = j / 8; a = .10 + t * 1.15; L = (.60 - .16 * t) * k; tip = r0 + Vector((s * math.cos(a) * L, math.sin(a) * L, .02)); c0 = (.36, .30, .22) if male and j > 3 else back; c1 = (.55, .27, .10) if j < 5 else c0; root = r0 + Vector((s * .05 * j / 8, .03 * j, 0)); w.blade(root, tip, .030, .038, c0, tuple(v * .8 for v in c1), (0, 0, 1))
        objs.append(w.done(n, r0))
    if male:
        tr = P(); r = random.Random(3)                       # the train, folded: long feathers with their eyes
        for j in range(34):
            t = j / 33; x = (r.random() - .5); y1 = .62 + .72 * r.random(); w = .10 + .06 * y1; a = Vector((x * .10, .20, .60 + .02 * r.random())); e = Vector((x * 2 * w, .22 + y1, .52 - .30 * y1 + .035 * r.random() + .05 * (1 - (2 * x) ** 2)))
            tr.blade(a, e, .012, .020, GREEN, tuple(v * r.uniform(.8, 1.3) for v in (.10, .30, .12)), (0, .3, 1)); n_ = Vector((x * .8, .38, 1)); U = Vector((0, 1, -.35)).normalized()
            for rad, c, dz in ((.036, BRONZE, .004), (.024, TEAL, .008), (.013, BLUE, .012)): tr.disc(e + n_.normalized() * dz, rad, c, n_, 7, 1.25, U)
        objs.append(tr.done("train", (0, .20, .60)))
        fn = P(); c0 = Vector((0, .20, .58))                 # and the same train raised into a wheel
        for row, (R, n, off) in enumerate(((.55, 17, 0), (.80, 25, .5), (1.05, 31, 0))):
            for j in range(n):
                a = (j + off) / (n - 1 + 2 * off) * 3.72 - 1.86; d = Vector((math.sin(a), 0, math.cos(a))); e = c0 + d * R + Vector((0, .16 * R + .012 * row, 0)); fn.blade(c0 + d * .05 + Vector((0, .03 * row, 0)), e + d * .05, .012, .050 + .006 * row, (.10, .20, .09), (.17, .27, .10), (0, -1, 0))
                for rad, c, dy in ((.050, BRONZE, .010), (.034, TEAL, .016), (.019, BLUE, .022)): fn.disc(e - Vector((0, dy, 0)), rad, c, (0, -1, .1), 9, 1.15, d)
        objs.append(fn.done("fan", c0))
    else:
        tr = P()
        for j in range(9): x = (j - 4) / 4; tr.blade((x * .03, .20, .53), (x * .10, .50 - .04 * abs(x), .50), .018, .030, BROWN, tuple(v * .7 for v in BROWN), (0, 0, 1))
        objs.append(tr.done("train", (0, .20, .54)))
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True, export_apply=True, export_yup=True, export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("[bird]", name, sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons))
    for o in objs: bpy.data.objects.remove(o)


bird("peacock", True)
bird("peahen", False)
