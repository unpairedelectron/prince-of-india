"""Builds Chetak from the CC0 Quaternius horse.
   python -I build_chetak.py -- src.glb caparison.jpg hair.png out.glb
Reshapes the base into a war horse (arched crest, tucked head, deep barrel,
strong legs), sculpts the muscles, paints a near-white coat with baked shade
into vertex colours, grows mane and tail from strand cards, and adds Rajput tack. A "Seat" marker carries the rider.
With HORSE=pony it makes a bay hill pony under a pack saddle and grain sacks instead, at a quarter of the triangles."""
import bpy, bmesh, sys, math, random, os
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

src, tex, hairtex, out = sys.argv[sys.argv.index("--") + 1:][:4]
random.seed(1576)
PONY = os.environ.get("HORSE") == "pony"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in list(bpy.data.objects):
    if o.name.startswith("Icosphere"):
        bpy.data.objects.remove(o)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
horse = bpy.data.objects["Horse"]

# ---------------------------------------------------------------- animations
arm.animation_data.action = None
for t in list(arm.animation_data.nla_tracks):
    arm.animation_data.nla_tracks.remove(t)
KEEP = {"Gallop": "gallop", "Gallop_Jump": "gallop_jump", "Walk": "walk", "Idle": "idle", "Idle_2": "idle2",
        "Idle_Headlow": "idle_headlow", "Death": "death", "Attack_Kick": "rear", "Idle_HitReact_Left": "hit_l", "Idle_HitReact_Right": "hit_r"}
if PONY: KEEP = {k: v for k, v in KEEP.items() if v in ("gallop", "walk", "idle", "idle2", "idle_headlow", "rear")}
for act in list(bpy.data.actions):
    base = act.name.split("|")[-1].replace("_AnimalArmature", "")
    if base not in KEEP or KEEP[base] in [t.name for t in arm.animation_data.nla_tracks]:
        bpy.data.actions.remove(act)
        continue
    act.name = KEEP[base]
    tr = arm.animation_data.nla_tracks.new()
    tr.name = act.name
    tr.strips.new(act.name, 0, act)
    tr.mute = True

# ---------------------------------------------------------------- sculpt
bpy.context.view_layer.objects.active = horse
horse.select_set(True)
bm = bmesh.new(); bm.from_mesh(horse.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
bm.to_mesh(horse.data); bm.free()
sub = horse.modifiers.new("sub", "SUBSURF"); sub.levels = 1
while horse.modifiers[0].name != "sub":
    bpy.ops.object.modifier_move_up(modifier="sub")
bpy.ops.object.modifier_apply(modifier="sub")
me = horse.data
for p in me.polygons:
    p.use_smooth = True
mw = horse.matrix_world.copy(); inv = mw.inverted()
nm3 = mw.to_3x3().normalized()
bone = lambda n: arm.matrix_world @ arm.data.bones[n].head_local
names = {g.index: g.name for g in horse.vertex_groups}
mats = [m.name.split(".")[0] for m in me.materials]
kind = [""] * len(me.vertices)
for p in me.polygons:
    for v in p.vertices:
        if kind[v] in ("", "Main"):
            kind[v] = mats[p.material_index]
def sm(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)
HB = bone("Head"); NA = Vector((0, -1.36, 2.75)); NB = HB + Vector((0, .02, -.02))
NX = (NB - NA).normalized(); NU = Vector((0, -NX.z, NX.y)); NU = NU if NU.y > 0 else -NU     # out through the crest
def reshape(w, k):
    """Proportions. Bones stay where they are, so every animation still fits."""
    w = w.copy()
    # deep heart girth, drawn up towards the flank
    leg = sm(.20, .34, abs(w.x)) * (sm(-1.02, -1.18, w.y) + sm(.72, .95, w.y)) * sm(2.35, 2.05, w.z)
    belly = sm(-1.75, -1.0, w.y) * (1 - .62 * sm(-.4, .85, w.y)) * sm(1.45, .9, w.y)
    down = sm(2.95, 2.15, w.z) * belly * (1 - leg)
    w.z -= .27 * down
    if w.z > 1.6 and -1.5 < w.y < 1.3: w.x *= 1 + .15 * belly * sm(3.35, 2.9, w.z) * (1 - leg)
    # neck: arched crest, thick where it leaves the shoulders, clean at the throat
    t = (w - NA).dot(NX) / (NB - NA).length
    if k != "Tail" and w.y < -1.0 and -.15 < t < 1.25 and w.z > 2.3:
        h = (w - NA).dot(NU); a = math.sin(max(0, min(1, (t + .08) / 1.12)) * math.pi)
        if h > 0: w += NU * (.20 * a * sm(0, .35, h))
        else: w += NU * (-.10 * math.exp(-((t - .12) / .26) ** 2) + .07 * math.exp(-((t - .80) / .16) ** 2)) * sm(0, -.3, h)
        w.x *= 1 + .20 * math.exp(-((t - .08) / .34) ** 2)
    # head: a little shorter, nose tucked in
    q = (w - HB); f = sm(.05, -.22, w.y - HB.y + .35 * (w.z - HB.z)) if w.z > 3.2 else 0
    if f > 0:
        q = Matrix.Rotation(math.radians(17) * f, 3, "X") @ (q * (1 - .07 * f)); w = HB + q
    # breast forward
    w.y -= .13 * sm(-1.40, -1.62, w.y) * math.exp(-((w.z - 2.58) / .34) ** 2)
    return w
# (centre, radius, push) on the right half; mirrored
BULGE = [((.50, -1.22, 2.72), .46, .075), ((.50, -1.42, 2.18), .30, .05), ((.44, 1.12, 2.80), .55, .10), ((.44, 1.38, 2.35), .36, .06),
         ((.30, -1.62, 2.35), .30, .07), ((.17, -2.62, 3.86), .17, .035), ((.2, -1.95, 3.25), .40, .05), ((.44, .95, 2.05), .26, .03),
         ((.42, -1.41, 1.18), .13, .022), ((.42, 1.84, 1.33), .13, .022)]
DENT = [((.52, -.86, 2.62), .20, -.035), ((.50, .52, 2.62), .24, -.035), ((.30, -1.78, 2.72), .16, -.02)]
new = []
for v in me.vertices:
    w = mw @ v.co; n = (nm3 @ v.normal).normalized(); a = Vector((abs(w.x), w.y, w.z))
    push = .020 if w.z < 2.0 else .014                     # win back what smoothing shrank
    for c, r, k in BULGE + DENT:
        push += k * math.exp(-((a - Vector(c)).length / r) ** 2)
    if .30 < w.z < 2.25 and abs(w.x) > .2:                    # forearm, gaskin, cannon, joints
        push += .055 * sm(1.25, 1.75, w.z) + .016 * math.exp(-((w.z - .34) / .13) ** 2) + .012
    if kind[v.index] == "Hooves": push += .025
    if kind[v.index] == "Hair" and w.y > 1.4:
        push = -.05                                          # tail core, hidden in the locks
    elif kind[v.index] == "Hair": push = -.03                  # the crest under the mane
    new.append(inv @ reshape(w + n * push, "Tail" if w.y > 1.4 and kind[v.index] == "Hair" else kind[v.index]))
for v, c in zip(me.vertices, new):
    v.co = c
me.update()
W = [mw @ v.co for v in me.vertices]
bvh = BVHTree.FromPolygons(W, [tuple(p.vertices) for p in me.polygons])
kd = KDTree(len(W))
for i, c in enumerate(W):
    kd.insert(c, i)
kd.balance()
vw = [[(names[g.group], g.weight) for g in v.groups if g.weight > .01] for v in me.vertices]

# ---------------------------------------------------------------- materials
def mat(name, rgb=(1, 1, 1), image=None):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = .8
    if image:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(image)
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
        if name.startswith("hair"):
            m.node_tree.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    else:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"
        m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m
HAIR = mat("hair_horse", image=hairtex)
COAT, CLOTH, CAP, METAL, EYE = mat("coat"), mat("cloth"), mat("caparison", image=tex), mat("metal"), mat("eye")
if PONY: METAL = CLOTH
parts = []

def paint(ob, fn):
    a = ob.data.color_attributes.get("Col") or ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in ob.data.vertices:
        a.data[v.index].color = (*fn(v), 1)

def finish(ob, material, weights):
    """weights: fn(world position) -> [(bone, weight)]"""
    ob.data.materials.clear(); ob.data.materials.append(material)
    if not ob.data.uv_layers:
        ob.data.uv_layers.new(name="UVMap")
    for p in ob.data.polygons:
        p.use_smooth = True; p.material_index = 0
    for v in ob.data.vertices:
        ws = weights(ob.matrix_world @ v.co); s = sum(x[1] for x in ws) or 1
        for n, x in ws:
            (ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n)).add([v.index], x / s, "REPLACE")
    parts.append(ob)

def near(c):
    return vw[kd.find(c)[1]]

def mesh(name, V, F):
    m = bpy.data.meshes.new(name); m.from_pydata(V, [], F); m.update()
    o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o)
    return o

def tube(name, pts, rad, seg=6, flat=1.0, side=Vector((1, 0, 0))):
    V, F = [], []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(side); a = a.normalized() if a.length > .05 else t.cross(Vector((0, 1, 0))).normalized()
        b = t.cross(a); r = rad(i / (len(pts) - 1)) if callable(rad) else rad
        for k in range(seg):
            q = k * 2 * math.pi / seg
            V.append(p + a * math.cos(q) * r + b * math.sin(q) * r * flat)
    n = len(pts)
    for i in range(n - 1):
        for k in range(seg):
            F.append((i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k))
    F += [tuple(range(seg))[::-1], tuple(range((n - 1) * seg, n * seg))]
    return mesh(name, V, F)

# ---------------------------------------------------------------- coat
def lerp(a, b, t):
    t = max(0, min(1, t)); return tuple(x + (y - x) * t for x, y in zip(a, b))
def ss(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)
WHITE, GREY, SOOT, PINK = (.62, .575, .53), (.27, .245, .235), (.085, .07, .07), (.26, .15, .13)
MANE = (.30, .27, .25)
if PONY: WHITE, GREY, SOOT, PINK, MANE = (.215, .098, .045), (.060, .032, .022), (.040, .025, .020), (.10, .055, .045), (.050, .035, .030)
seat_y = -.15
DIRS = []
for i in range(40):                                          # rays over a sphere
    z_ = 1 - 2 * (i + .5) / 40; r_ = math.sqrt(1 - z_ * z_); a_ = i * 2.39996
    DIRS.append(Vector((math.cos(a_) * r_, math.sin(a_) * r_, z_)))
def shade(w, n, reach=.9):
    """Baked open-sky light: dark where the body closes in on itself and underneath."""
    got = tot = 0
    for d in DIRS:
        c = d.dot(n)
        if c < .08: continue
        k = c * (.55 + .45 * d.z); tot += k
        h = bvh.ray_cast(w + n * .02, d, reach)
        got += k * (1 if h[0] is None else .55 * h[3] / reach)
    return got / tot if tot else 1
CURV = [0.0] * len(W); cnt = [0] * len(W)
for e in me.edges:                                           # muscle relief: hollows darker, ridges lighter
    a, b = e.vertices; d = W[b] - W[a]; l = d.length or 1
    na, nb = (nm3 @ me.vertices[a].normal), (nm3 @ me.vertices[b].normal)
    c = (nb - na).dot(d) / (l * l)
    for q in (a, b): CURV[q] += c; cnt[q] += 1
CURV = [c / max(1, k) for c, k in zip(CURV, cnt)]
def coat(v):
    w, k = W[v.index], kind[v.index]
    if k in ("Eye_Black", "Eye_White"): return (.012, .008, .006)
    if k == "Hooves": return tuple(x * (.75 + .5 * w.z) for x in (.13, .10, .085))
    n = (nm3 @ v.normal).normalized()
    if k == "Hair": return tuple(x * .55 for x in MANE)
    d, _ = noise.voronoi(Vector((w.x * .8, w.y, w.z)) * 3.1)       # the last ghost of dapples on the quarters
    zone = max(math.exp(-((w - Vector((w.x, c[0], c[1]))).length / c[2]) ** 2) for c in ((1.25, 2.75, .7), (-1.25, 2.5, .5)))
    c = lerp(WHITE, GREY, .30 * zone * (1 - ss(.05, .30, d[1] - d[0])) + .10 * max(0, noise.noise(w * 1.3)))
    if w.z < 1.7: c = lerp(c, GREY, ss(1.55, .55, w.z) * .85)       # legs shade to soft grey
    if w.y < -2.5 and w.z > 2.9:                              # soft grey muzzle, pink at the nostril
        c = lerp(c, SOOT, ss(HB.y - .52, HB.y - .92, w.y) * .72)
    if k == "Muzzle": c = lerp(SOOT, PINK, .35)
    c = lerp(c, SOOT, .40 * ss(.17, .05, (w - EYES[0 if w.x > 0 else 1]).length))
    m = max(-1, min(1, CURV[v.index] * .16))
    a = (.16 + .84 * shade(w, n) ** 1.35) * (1 + (.22 if m > 0 else .60) * m)
    # shade goes warm brown-violet, not black
    return tuple(x * (a + (1 - a) * t) for x, t in zip(c, (.13, .05, .06)))
EYES = []
for sd in (1, -1):
    e = [c for i, c in enumerate(W) if kind[i] == "Eye_Black" and c.x * sd > 0]
    EYES.append(sum(e, Vector((0, 0, 0))) / len(e))
paint(horse, coat)
if not me.uv_layers: me.uv_layers.new(name="UVMap")         # Chetak's dappled hide is laid on from the side (assets/env/photo/hide.jpg)
for lp in me.loops:
    w = W[lp.vertex_index]; me.uv_layers[0].data[lp.index].uv = (w.y * .34 + abs(w.x) * .12, w.z * .34 + abs(w.x) * .12)
eye_faces = [p.index for p in me.polygons if mats[p.material_index].startswith("Eye")]
me.materials.clear(); me.materials.append(COAT); me.materials.append(EYE)
for p in me.polygons: p.material_index = 0
for i in eye_faces: me.polygons[i].material_index = 1

# ---------------------------------------------------------------- mane and tail
neck = [bone(n) for n in ("Neck1", "Neck2", "Neck3", "Head")]
def along(path, t):
    t = max(0, min(.9999, t)) * (len(path) - 1); i = int(t); return path[i].lerp(path[i + 1], t - i)
def hair(name, pts, wide, tint, out, root=.55):
    """One lock: a strip that follows pts, cupped a little, textured with strands."""
    V, F, n = [], [], len(pts); col = random.randrange(4)
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        o = out(p) if callable(out) else out; a = t.cross(o); a = a.normalized() if a.length > 1e-3 else Vector((0, 1, 0))
        o = a.cross(t).normalized(); r = wide * (.62 + .38 * math.sin(min(1, i / (n - 1) * 1.6) * math.pi / 2))
        V += [p - a * r, p + o * r * .28, p + a * r]
    for i in range(n - 1):
        F += [(i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3) for k in (0, 1)]
    ob = mesh(name, V, F); ob.data.uv_layers.new(name="UVMap"); lay = ob.data.uv_layers.active.data
    for lp in ob.data.loops:
        i, k = divmod(lp.vertex_index, 3); lay[lp.index].uv = ((col + .06 + .44 * k) / 4, .985 - .965 * i / (n - 1))
    paint(ob, lambda v: tuple(c * tint * (root + (1.25 - root) * (v.index // 3) / (n - 1)) for c in MANE))
    return ob
nw = lambda w: near(Vector((0, w.y, w.z)) + (w - Vector((0, w.y, w.z))) * .5)
for sd in (1, -1):
    for row, (num, len_, lift) in enumerate(((13, .62, .02), (12, .46, .05)) if PONY else ((30, 1.0, .018), (32, .80, .042), (24, .52, .062))):
        for i in range(num):
            t = (i + random.random() * .8) / num
            c = along(neck, .02 + t * 1.0); ax = (along(neck, t + .03) - along(neck, t - .03)).normalized()
            up = Vector((0, -ax.z, ax.y)); up = up if up.y > 0 else -up       # towards the crest
            hit = bvh.ray_cast(c + up * 1.8, -up)[0]
            if hit is None: continue
            L = random.uniform(.78, 1.02) * len_ * (1 - .22 * t); pts = []; ph = random.random() * 6
            for k in range(8):
                s = k / 7
                q = hit - up * (L * s * .82) + Vector((0, .20 * s * s + .035 * math.sin(s * 4 + ph) * s, -.34 * L * s * s))
                h = bvh.ray_cast(Vector((sd * 1.5, q.y, q.z)), Vector((-sd, 0, 0)))[0]
                x = abs(h.x) if h is not None and h.x * sd > 0 else 0
                pts.append(Vector((max(x + lift, pts[-1].x * sd * .97 if pts else 0, .02 + .16 * s) * sd, q.y, q.z)))
            pts[0] = hit + up * .03 + Vector((sd * .01, 0, 0))
            finish(hair("mane", pts, random.uniform(.060, .090) * (1.7 if PONY else 1), random.uniform(.93, 1.07), Vector((sd, 0, .25)), .86), HAIR, nw)
for i in range(9):                                             # forelock
    x = (i - 4) * .028; top = HB + Vector((0, -.02, .20)); pts = []
    for s in (0, .25, .5, .75, 1):
        p = top + Vector((x * (1 + 1.6 * s), -.08 - .36 * s, .08 - .36 * s))
        h = bvh.ray_cast(p + Vector((0, -.6, .6)), Vector((0, .707, -.707)))[0]
        pts.append(p if h is None else Vector((p.x, h.y - .025, h.z + .025)))
    finish(hair("forelock", pts, .05, random.uniform(.75, 1.15), Vector((0, -1, .6))), HAIR, lambda w: [("Head", 1)])
TB = ["Tail%d" % k for k in range(1, 8)]; tail = [bone(n) for n in TB]; tail.append(tail[-1] + Vector((.0, .05, -.85)))
def tail_w(w):
    ds = sorted((((w - (tail[k] + tail[k + 1]) / 2).length, TB[k]) for k in range(7)))
    return [(ds[0][1], 1 / (ds[0][0] + .05)), (ds[1][1], 1 / (ds[1][0] + .05))]
for i in range(22 if PONY else 58):
    a = i * 2.39996; r = .05 + .19 * math.sqrt((i + .5) / (22 if PONY else 58)); L = random.uniform(.74, 1.0); pts = []; ph = random.random() * 6
    s0 = .34 * (i % 4) / 4                                     # hair leaves the dock all along its length
    for k in range(10):
        s = s0 + (L - s0) * k / 9; f = (.25 + .75 * math.sin(min(1, (s - s0) * 1.7 + .08) * math.pi / 2)) * (1 - .35 * max(0, s - .7) / .3)
        pts.append(along(tail, s) + Vector((math.cos(a) * r * f + .02 * math.sin(s * 9 + ph), math.sin(a) * r * f * 1.35 + .03 * math.sin(s * 7 + ph), 0)))
    finish(hair("tail", pts, random.uniform(.10, .15) * (1.5 if PONY else 1), random.uniform(.62, 1.2) * (.7 + .3 * r / .24), Vector((math.cos(a), math.sin(a), .1)), .5), HAIR, tail_w)

# ---------------------------------------------------------------- tack
def shell(name, region, offset, planes, material, col=None, uv=None):
    keep = {i for i, c in enumerate(W) if region(c)}
    b = bmesh.new(); b.from_mesh(me); b.verts.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[f for f in b.faces if not any(v.index in keep for v in f.verts)], context="FACES_ONLY")
    for v in b.verts: v.co = mw @ v.co
    for co, nr in planes:
        bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=co, plane_no=nr, clear_inner=True)
    bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context="VERTS")
    b.normal_update()
    for v in b.verts: v.co += v.normal * (offset(v.co) if callable(offset) else offset)
    m = bpy.data.meshes.new(name); b.to_mesh(m); b.free()
    for a in list(m.color_attributes): m.color_attributes.remove(a)
    o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o)
    if uv:
        while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
        m.uv_layers.new(name="UVMap"); lay = m.uv_layers.active.data
        for lp in m.loops: lay[lp.index].uv = uv(m.vertices[lp.vertex_index].co)
    paint(o, col if callable(col) else (lambda v: col or (1, 1, 1)))
    finish(o, material, near)
    return o
V = Vector
top = max(c.z for c in W if abs(c.x) < .12 and abs(c.y - seat_y) < .12)
y0, y1, zb = -1.18, 1.30, top - 1.22
RED, BRASS, LEATHER, SAFF = (.33, .03, .02), (.55, .34, .10), (.075, .03, .015), (.62, .22, .03)
def drape(name, ya, yb, ny, drop, off, material, col, nd=9, uv=None):
    """Cloth laid over the back: a grid of rays towards the spine, smoothed so it hangs clean."""
    zc = top - .62; cols = 2 * nd + 1; G = []
    for a in range(ny + 1):
        y = ya + (yb - ya) * a / ny; R = []
        for b in range(cols):
            u = (b - nd) / nd; sd = 1 if u >= 0 else -1; q = abs(u) * (.95 + drop)   # length down the flank
            if q < .95:
                ph = q / .95 * math.pi / 2; d = V((sd * math.sin(ph), 0, math.cos(ph))); c0 = V((0, y, zc))
            else:
                d = V((sd, 0, 0)); c0 = V((0, y, zc - (q - .95)))
            h = bvh.ray_cast(c0 + d * 2, -d)[0]
            r = min((h - c0).length if h is not None else .5, .70 if q < .3 else 9)
            R.append([c0, d, r])
        G.append(R)
    for _ in range(3):
        G = [[[g[0], g[1], .5 * g[2] + .125 * (G[max(a - 1, 0)][b][2] + G[min(a + 1, ny)][b][2] + G[a][max(b - 1, 0)][2] + G[a][min(b + 1, cols - 1)][2])]
              for b, g in enumerate(R)] for a, R in enumerate(G)]
    for a in range(ny + 1):                                  # below the widest point cloth hangs, it does not cling
        for b in list(range(nd + 1, cols)) + list(range(nd - 1, -1, -1)):
            pb = b - 1 if b > nd else b + 1
            if G[a][b][1].z == 0: G[a][b][2] = max(G[a][b][2], G[a][pb][2] * (1 if G[a][pb][1].z == 0 else .98))
    Vs, info = [], []
    for a in range(ny + 1):
        for b in range(cols):
            c0, d, r = G[a][b]; u = abs(b - nd) / nd; v = a / ny
            Vs.append(c0 + d * (r + off(v, u, a))); info.append((v, u))
    Fs = [(a * cols + b, a * cols + b + 1, (a + 1) * cols + b + 1, (a + 1) * cols + b) for a in range(ny) for b in range(cols - 1)]
    o = mesh(name, Vs, Fs)
    if uv:
        o.data.uv_layers.new(name="UVMap"); lay = o.data.uv_layers.active.data
        for lp in o.data.loops: lay[lp.index].uv = uv(*info[lp.vertex_index])
    if o.data.polygons[nd].normal.z < 0: o.data.flip_normals()
    paint(o, lambda v: col(*info[v.index]) if callable(col) else col)
    finish(o, material, near)
if not PONY:
    drape("cap", -1.12, 1.34, 30, .62, lambda v, u, a: .05 + .05 * u * u * (1 + math.sin(a * 1.35)), CAP, lambda v, u: (.62 + .38 * ss(0, .25, u),) * 3, 11, lambda v, u: (v, max(.002, (1 - u) * .97)))
    cap = parts[-1]; nc = 23
    for a in range(30):                                            # gold fringe along both lower edges
        for b, sd in ((0, -1), (nc - 1, 1)):
            p, q = cap.data.vertices[a * nc + b].co, cap.data.vertices[(a + 1) * nc + b].co
            sg = 1 if p.x > 0 else -1; m_ = (p + q) / 2 + V((sg * .012, 0, .03)); hw = (q - p).length * .62
            pts = [m_ + V((sg * .01 * k, 0, -.075 * k)) for k in range(4)]
            o = hair("fringe", pts, hw, 1, V((sg, 0, 0))); paint(o, lambda v: tuple(c * (1.5 - .12 * (v.index // 3)) for c in BRASS)); finish(o, HAIR, near)
    drape("pad", seat_y - .62, seat_y + .56, 30, -.16, lambda v, u, a: .115 + .02 * u, CLOTH, lambda v, u: BRASS if u > .93 or abs(v - .5) > .465 else (.10, .012, .012), 15)
    drape("saddle", seat_y - .60, seat_y + .50, 12, -.46, lambda v, u, a: .15 + .19 * max(ss(.22, .0, v), ss(.80, 1, v)) * ss(.85, .1, u), CLOTH,
          lambda v, u: BRASS if v < .05 or v > .95 else tuple(x * 1.3 for x in LEATHER), 7)
    shell("girth", lambda c: abs(c.y + .62) < .2 and c.z > 1.3, .13, [(V((0, -.70, 0)), V((0, 1, 0))), (V((0, -.55, 0)), V((0, -1, 0)))], CLOTH, LEATHER)
def ring(c0, ax, a, b): return [(c0 + ax * a, ax), (c0 + ax * b, -ax)]
hd = bone("Head"); tip = min((c for i, c in enumerate(W) if kind[i] == "Muzzle"), key=lambda c: c.y); ax = (tip - hd); HL = ax.length; ax.normalize()
hr = lambda r: (lambda c: (c - hd).length < HL * r and c.y < hd.y + .35)
ROPE = (.30, .21, .11)
if PONY: RED = BRASS = ROPE
shell("nose", hr(1.05), .028, ring(hd, ax, HL * .60, HL * .67), CLOTH, RED)
shell("brow", hr(.62), .030, ring(hd, ax, HL * .20, HL * .26), CLOTH if PONY else METAL, BRASS)
n2 = bone("Neck3"); nax = (hd - n2).normalized()
if not PONY: shell("collar", lambda c: (c - n2).length < .95, .055, ring(n2, nax, -.02, .10), METAL, BRASS)
def surf(y, z, sd, lift=.05):
    h = bvh.ray_cast(V((sd * 2, y, z)), V((-sd, 0, 0)))[0]
    return V((sd * ((abs(h.x) if h is not None else .1) + lift), y, z))
def orb(c, r, material, col, wf, sc=(1, 1, 1)):
    b = bmesh.new(); bmesh.ops.create_uvsphere(b, u_segments=8, v_segments=5, radius=r)
    m = bpy.data.meshes.new("orb"); b.to_mesh(m); b.free()
    for v in m.vertices: v.co = V((v.co.x * sc[0], v.co.y * sc[1], v.co.z * sc[2])) + c
    o = bpy.data.objects.new("orb", m); bpy.context.scene.collection.objects.link(o)
    paint(o, lambda v: col); finish(o, material, wf)
def tassel(c, wf, s=1.0):
    orb(c, .038 * s, METAL, BRASS, wf)
    o = tube("tassel", [c + V((0, 0, -.03 * s)), c + V((0, 0, -.12 * s)), c + V((0, 0, -.27 * s))], lambda t: (.028 + .022 * t) * s, 6)
    paint(o, lambda v: SAFF if v.index < 12 else tuple(x * .6 for x in SAFF)); finish(o, CLOTH, wf)
chead = lambda w: [("Head", 1)]
cor = {}
for sd in (1, -1):
    # cheek straps and reins
    bit, poll = surf(hd.y + ax.y * HL * .66, hd.z + ax.z * HL * .66 - .05, sd, .04), surf(hd.y - .02, hd.z + .10, sd, .035)
    o = tube("cheek", [bit.lerp(poll, k / 5) if k in (0, 5) else surf(*bit.lerp(poll, k / 5).yz, sd, .035) for k in range(6)], .022, 5, .5); paint(o, lambda v: RED); finish(o, CLOTH, chead)
    orb(bit, .05, METAL, BRASS, chead, (.5, 1, 1))
    if PONY: continue
    hand = V((sd * .07, -.80, top + .62)); pts = []
    for k in range(13):
        s = k / 12; q = bit.lerp(hand, s) - V((0, 0, .30 * math.sin(math.pi * s)))
        h = bvh.ray_cast(V((sd * 2, q.y, q.z)), V((-sd, 0, 0)))[0]
        x = abs(q.x) + .10 * math.sin(math.pi * s)
        if h is not None and h.x * sd > 0: x = max(x, h.x * sd + .07)
        pts.append(V((sd * x, q.y, q.z)))
    CH = [("Head", bit), ("Neck3", bone("Neck3")), ("Neck2", bone("Neck2")), ("Neck1", bone("Neck1")), ("Torso2", hand)]
    def rein_w(w, CH=CH):
        u = (w.y - bit.y) / (hand.y - bit.y); st = [0, .28, .5, .68, 1]
        for i in range(4):
            if u <= st[i + 1]:
                f = max(0, (u - st[i]) / (st[i + 1] - st[i])); return [(CH[i][0], 1 - f + 1e-3), (CH[i + 1][0], f + 1e-3)]
        return [("Torso2", 1)]
    o = tube("rein", pts, .017, 5, .6); paint(o, lambda v: RED); finish(o, CLOTH, rein_w)
    # breast collar from the saddle round the chest, with tassels
    line = [surf(y, z, sd, .075) for y, z in ((-.72, 2.98), (-.95, 2.86), (-1.18, 2.74), (-1.40, 2.63), (-1.60, 2.55))]
    f = bvh.ray_cast(V((sd * .16, -4, 2.50)), V((0, 1, 0)))[0]; g = bvh.ray_cast(V((0, -4, 2.47)), V((0, 1, 0)))[0]
    for x_ in (.44, .31):
        e_ = bvh.ray_cast(V((sd * x_, -4, 2.52)), V((0, 1, 0)))[0]
        if e_ is not None and e_.y < line[-1].y + .05: line.append(e_ + V((sd * .05, -.055, 0)))
    line += [f + V((sd * .02, -.07, 0)), g + V((0, -.07, 0))]
    o = tube("breast", line, .055, 6, .35); paint(o, lambda v: RED); finish(o, CLOTH, near)
    for q in line[1:-1]:
        tassel(q + V((sd * .035, -.015, -.03)), lambda w, q=q: near(q), 1.05)
    # crupper strap over the haunch
    line = [surf(y, z, sd, .06) for y, z in ((1.25, 2.95), (1.45, 2.93), (1.62, 2.98), (1.72, 3.02))]
    o = tube("crupper", line, .04, 6, .35); paint(o, lambda v: RED); finish(o, CLOTH, near)
    for q in line[:3]: tassel(q + V((sd * .03, 0, -.03)), lambda w, q=q: near(q))
    # stirrup
    a_, b_ = surf(-.42, top - .42, sd, .16), surf(-.50, 1.86, sd, .20)
    tw = lambda w: [("Torso2", 1)]
    o = tube("leather", [a_, a_.lerp(b_, .5) + V((sd * .05, 0, 0)), b_], .028, 5, .5); paint(o, lambda v: LEATHER); finish(o, CLOTH, tw)
for sd in (1, -1):                                             # large dark eyes under a lid
    e = [c for i, c in enumerate(W) if kind[i] == "Eye_Black" and c.x * sd > 0]
    e = sum(e, V((0, 0, 0))) / len(e)
    orb(e - V((sd * .035, 0, 0)), .066, EYE, (.012, .008, .006), chead, (.75, 1, .85))
    orb(e + V((-sd * .045, .015, .045)), .074, COAT, (.17, .14, .14), chead, (.75, 1.25, .70))
if not PONY:
    tassel(g + V((0, -.12, -.03)), lambda w: near(g), 1.5)
    fore = hd + ax * HL * .24; h = bvh.ray_cast(V((0, -4, fore.z + .1)), V((0, 1, 0)))[0]
    orb(h + V((0, -.02, 0)), .06, METAL, BRASS, chead); orb(h + V((0, -.065, 0)), .032, CLOTH, (.45, .01, .015), chead)
else:
    # a coarse blanket, a wooden pack saddle, and a grain sack lashed on each side with one across the top
    back = lambda w: [("Torso2", 1)]
    drape("blanket", seat_y - .85, seat_y + .95, 14, .02, lambda v, u, a: .07 + .03 * u, CLOTH,
          lambda v, u: (.30, .055, .035) if .10 < v < .16 or .84 < v < .90 else (.33, .25, .16), 8)
    for y_ in (seat_y - .46, seat_y + .56):
        for sd in (1, -1):
            o = tube("tree", [V((sd * -.12, y_, top + .40)), V((sd * .16, y_, top + .12)), V((sd * .52, y_, top - .22))], .055, 6, .7)
            paint(o, lambda v: (.17, .095, .05)); finish(o, CLOTH, back)
    SACK = (.46, .36, .22)
    def sack(c, half, r, ax_, seed):
        """A tied grain sack: fat in the middle, creased toward its ears, slumped by its own weight."""
        ax_ = ax_.normalized(); e = ax_.orthogonal().normalized(); g_ = ax_.cross(e); Vs, Fs = [], []; seg, rings = 16, 11
        for a in range(rings):
            t = a / (rings - 1) * 2 - 1; q = (1 - abs(t) ** 3.2) ** .5 if abs(t) < 1 else 0; q = max(q, .16)
            for b in range(seg):
                an = b / seg * 2 * math.pi; d = e * math.cos(an) + g_ * math.sin(an)
                k = r * q * (1 + .07 * math.sin(an * 3 + seed) + .05 * math.sin(an * 7 + t * 5 + seed) * abs(t))
                p = c + ax_ * half * t + d * k
                p.z -= .05 * (1 - t * t) + (.04 if d.z < -.4 else 0)
                Vs.append(p)
        for a in range(rings - 1):
            for b in range(seg): Fs.append((a * seg + b, a * seg + (b + 1) % seg, (a + 1) * seg + (b + 1) % seg, (a + 1) * seg + b))
        Fs += [tuple(range(seg))[::-1], tuple(range((rings - 1) * seg, rings * seg))]
        o = mesh("sack", Vs, Fs); o.data.update()
        def col(v):
            d = (v.co - c); up = max(0, min(1, .5 + d.z / (2 * r))); f = .62 + .5 * up
            f *= .90 + .14 * noise.noise(v.co * 5)
            return tuple(x * f for x in SACK)
        paint(o, col); finish(o, CLOTH, back)
        for t in (-.52, .52):                            # rope round it
            pts = [c + ax_ * half * t + (e * math.cos(k_ / 14 * 2 * math.pi) + g_ * math.sin(k_ / 14 * 2 * math.pi)) * (r * (1 - abs(t) ** 3.2) ** .5 + .02) - V((0, 0, .04)) for k_ in range(15)]
            o = tube("rope", pts, .020, 4); paint(o, lambda v: ROPE); finish(o, CLOTH, back)
    for sd in (1, -1):
        sack(V((sd * .98, seat_y + .05, top - .52)), .86, .40, V((0, 1, .03 * sd)), 1.3 + sd)
    sack(V((.02, seat_y + .08, top + .42)), .66, .33, V((1, .10, 0)), 5.0)
    for y_ in (seat_y - .28, seat_y + .42):               # the lashing over all of it, down to the girth
        pts = [V((sd_ * x_, y_, top + z_)) for sd_, x_, z_ in ((-1, .95, -.98), (-1, 1.40, -.50), (-1, 1.10, -.06), (-1, .62, .60), (1, 0, .80), (1, .62, .60), (1, 1.10, -.06), (1, 1.40, -.50), (1, .95, -.98))]
        o = tube("lash", pts, .024, 4); paint(o, lambda v: ROPE); finish(o, CLOTH, back)
    shell("girth", lambda c: abs(c.y - seat_y + .1) < .25 and c.z > 1.2, .05, [(V((0, seat_y - .16, 0)), V((0, 1, 0))), (V((0, seat_y - .02, 0)), V((0, -1, 0)))], CLOTH, ROPE)
    bit = surf(hd.y + ax.y * HL * .66, hd.z + ax.z * HL * .66 - .05, 1, .04)      # the halter's end, thrown back over the neck
    pts = [bit, bit + V((.05, .25, -.35)), V((.42, -1.55, 3.05)), V((.18, -1.35, 3.45))]
    o = tube("lead", pts, .020, 4); paint(o, lambda v: ROPE); finish(o, CLOTH, lambda w: [("Head", max(0, min(1, (-w.y - 1.35) / 1.0)) + 1e-3), ("Neck2", max(0, min(1, 1 - (-w.y - 1.35) / 1.0)) + 1e-3)])

# ---------------------------------------------------------------- join and export
bpy.ops.object.select_all(action="DESELECT")
for o in parts:                       # everything in the horse's own space
    o.data.transform(inv); o.matrix_world = mw
locks = [o for o in parts if o.data.materials[0] is HAIR]     # its own mesh, so that it need not cast a shadow
rest = [o for o in parts if o not in locks]
for o in locks: o.select_set(True)
bpy.context.view_layer.objects.active = locks[0]; bpy.ops.object.join()
if PONY:                              # he stands behind the fighters: a quarter of the detail is enough
    for o in list(rest):
        if len(o.data.polygons) > 900 and o is not horse:
            q = o.modifiers.new("d", "DECIMATE"); q.ratio = .4; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d")
    q = horse.modifiers.new("d", "DECIMATE"); q.ratio = .26; bpy.context.view_layer.objects.active = horse
    while horse.modifiers[0].name != "d": bpy.ops.object.modifier_move_up(modifier="d")
    bpy.ops.object.modifier_apply(modifier="d")
mane = locks[0]; mane.name = mane.data.name = "Hair"
mane.parent = horse.parent; mane.matrix_world = mw
md = mane.modifiers.new("Armature", "ARMATURE"); md.object = arm
mane.data.color_attributes.active_color = mane.data.color_attributes["Col"]
mane.data.color_attributes.render_color_index = mane.data.color_attributes.find("Col")
hair_n = len(mane.data.polygons) * 2
bpy.ops.object.select_all(action="DESELECT")
for o in rest: o.select_set(True)
horse.select_set(True); bpy.context.view_layer.objects.active = horse
if horse.data.uv_layers: horse.data.uv_layers[0].name = "UVMap"
else: horse.data.uv_layers.new(name="UVMap")
bpy.ops.object.join()
horse.data.color_attributes.active_color = horse.data.color_attributes["Col"]
horse.data.color_attributes.render_color_index = horse.data.color_attributes.find("Col")
seat = bpy.data.objects.new("Seat", None); bpy.context.scene.collection.objects.link(seat)
seat.parent = arm; seat.parent_type = "BONE"; seat.parent_bone = "Torso2"
seat.matrix_world = Matrix.Translation(V((0, seat_y, top + .14)))
print("[chetak] hair", hair_n, "body", sum(len(p.vertices) - 2 for p in horse.data.polygons), "surfaces", [m.name for m in horse.data.materials], "top", round(top, 2))
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                          export_image_format="AUTO", export_vertex_color="ACTIVE" if "ACTIVE" in str(bpy.ops.export_scene.gltf.get_rna_type().properties["export_vertex_color"].enum_items.keys()) else "MATERIAL")
print("[chetak] wrote", out)
# Godot reads the pictures from files beside the model, and keeps old ones if they are there
import os, shutil
for f, n in ((hairtex, "hair"),) if PONY else ((tex, "caparison"), (hairtex, "hair")):
    p = f if isinstance(f, str) else bpy.path.abspath(f.filepath)
    shutil.copy(p, os.path.join(os.path.dirname(os.path.abspath(out)), ("pony" if PONY else "chetak") + "_%s%s" % (n, os.path.splitext(p)[1])))
