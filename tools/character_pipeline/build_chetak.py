"""Builds Chetak from the CC0 Quaternius horse.
   python -I build_chetak.py -- src.glb caparison.jpg out.glb
Sculpts the smooth base (shoulder, haunch, jaw, neck), paints a dapple-grey
coat with charcoal points into vertex colours, grows a mane and tail from
separate locks, and adds Rajput tack. A "Seat" marker carries the rider."""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

src, tex, out = sys.argv[sys.argv.index("--") + 1:][:3]
random.seed(1576)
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
# (centre, radius, push) on the right half; mirrored
BULGE = [((.50, -1.22, 2.72), .46, .075), ((.50, -1.42, 2.18), .30, .05), ((.44, 1.12, 2.80), .55, .10), ((.44, 1.38, 2.35), .36, .06),
         ((.30, -1.62, 2.35), .30, .07), ((.17, -2.62, 3.86), .17, .035), ((.2, -1.95, 3.25), .40, .05), ((.44, .95, 2.05), .26, .03),
         ((.42, -1.41, 1.18), .13, .022), ((.42, 1.84, 1.33), .13, .022)]
DENT = [((.52, -.86, 2.62), .20, -.035), ((.50, .52, 2.62), .24, -.035), ((.30, -1.78, 2.72), .16, -.02)]
new = []
for v in me.vertices:
    w = mw @ v.co; n = (nm3 @ v.normal).normalized(); a = Vector((abs(w.x), w.y, w.z))
    push = .020 if w.z < 2.0 else .012                     # win back what smoothing shrank
    for c, r, k in BULGE + DENT:
        push += k * math.exp(-((a - Vector(c)).length / r) ** 2)
    if kind[v.index] == "Hair" and w.y > 1.4:
        push = -.05                                          # tail core, hidden in the locks
    new.append(inv @ (w + n * push))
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
    else:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"
        m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m
COAT, CLOTH, CAP, METAL, EYE = mat("coat"), mat("cloth"), mat("caparison", image=tex), mat("metal"), mat("eye")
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
WHITE, GREY, CHAR, PINK = (.60, .59, .60), (.24, .25, .29), (.045, .045, .055), (.16, .11, .11)
seat_y = -.15
def coat(v):
    w, k = W[v.index], kind[v.index]
    if k in ("Eye_Black", "Eye_White"): return (.012, .008, .006)
    if k == "Hooves": return (.045, .035, .03)
    if k == "Hair": return CHAR
    n = (nm3 @ v.normal).normalized()
    # dapples: pale cells in a grey net, strongest on barrel, shoulder and haunch
    d, _ = noise.voronoi(Vector((w.x * .8, w.y, w.z)) * 2.7)
    cell = ss(.06, .34, d[1] - d[0])
    zone = max(math.exp(-((w - Vector((w.x, c[0], c[1]))).length / c[2]) ** 2) for c in ((1.15, 2.75, .8), (-1.2, 2.55, .75), (0, 2.4, 1.0)))
    c = lerp(WHITE, lerp((.15, .16, .20), WHITE, cell * .92), zone)
    c = lerp(c, GREY, .5 * noise.noise(w * 1.1) + .12)
    if w.z < 2.05:                                           # dark legs
        c = lerp(c, CHAR, ss(1.95, .95, w.z) * .92)
    if w.y < -2.2:                                           # pale face, dark muzzle
        c = lerp(c, (.66, .64, .64), .5)
        c = lerp(c, CHAR, ss(-3.02, -3.32, w.y) * .85)
    if k == "Muzzle": c = lerp(CHAR, PINK, .3)
    c = lerp(c, CHAR, .55 * ss(.16, .02, (w - Vector((math.copysign(.19, w.x), -2.76, 4.02))).length))
    ao = .62 + .38 * ss(-.95, .1, n.z)
    return tuple(x * ao for x in c)
paint(horse, coat)
eye_faces = [p.index for p in me.polygons if mats[p.material_index].startswith("Eye")]
me.materials.clear(); me.materials.append(COAT); me.materials.append(EYE)
for p in me.polygons: p.material_index = 0
for i in eye_faces: me.polygons[i].material_index = 1

# ---------------------------------------------------------------- mane and tail
neck = [bone(n) for n in ("Neck1", "Neck2", "Neck3", "Head")]
def along(path, t):
    t = max(0, min(.9999, t)) * (len(path) - 1); i = int(t); return path[i].lerp(path[i + 1], t - i)
def hair(name, pts, r, tint):
    o = tube(name, pts, lambda t: r * (.55 + .45 * math.sin(min(1, t * 2.4) * math.pi / 2)) * (1 - t ** 2.2) + .003, 4, .38)
    n = len(pts) * 4
    paint(o, lambda v: tuple(c * tint * (.6 + 1.0 * v.index / n) for c in (.105, .10, .105)))
    return o
for sd in (1, -1):
    for row in range(2):
        for i in range(24):
            t = (i + random.random() * .7) / 24
            c = along(neck, t * 1.02); ax = (along(neck, t + .03) - along(neck, t - .03)).normalized()
            up = Vector((0, -ax.z, ax.y)); up = up if up.y > 0 else -up       # towards the crest
            hit = bvh.ray_cast(c + up * 1.6, -up)[0]
            if hit is None: continue
            L = random.uniform(.50, .72) * (1 - .25 * t) * (1 if row == 0 else .7); pts = []
            for k in range(6):
                s = k / 5
                q = hit - up * (L * s) + Vector((0, .10 * s + .05 * math.sin(s * 3 + i), -.24 * s * s))
                h = bvh.ray_cast(Vector((sd * 1.5, q.y, q.z)), Vector((-sd, 0, 0)))[0]
                x = abs(h.x) if h is not None and h.x * sd > 0 else 0
                pts.append(Vector((sd * (max(x, .02 + .22 * s) + .022 + .03 * row), q.y, q.z)))
            pts[0] = hit + up * .035 + Vector((sd * .015, 0, 0))
            finish(hair("mane", pts, .062, random.uniform(.6, 1.3)), COAT, lambda w: near(Vector((0, w.y, w.z)) + (w - Vector((0, w.y, w.z))) * .5))
for i in range(5):                                             # forelock
    x = (i - 2) * .035; top = bone("Head") + Vector((0, -.02, .19))
    pts = [top + Vector((x * (1 + s), -.10 - .34 * s, .05 - .30 * s)) for s in (0, .33, .66, 1)]
    pts = [p if (h := bvh.ray_cast(p + Vector((0, -.6, .6)), Vector((0, .707, -.707)))[0]) is None else Vector((p.x, h.y - .02, h.z + .02)) for p in pts]
    finish(hair("forelock", pts, .045, random.uniform(.7, 1.2)), COAT, lambda w: [("Head", 1)])
TB = ["Tail%d" % k for k in range(1, 8)]; tail = [bone(n) for n in TB]; tail.append(tail[-1] + Vector((.0, .03, -.62)))
def tail_w(w):
    ds = sorted((((w - (tail[k] + tail[k + 1]) / 2).length, TB[k]) for k in range(7)))
    return [(ds[0][1], 1 / (ds[0][0] + .05)), (ds[1][1], 1 / (ds[1][0] + .05))]
for i in range(34):
    a = i * 2.4; r = .03 + .15 * math.sqrt((i + .5) / 34); L = random.uniform(.72, 1.0); pts = []
    for k in range(9):
        s = k / 8; f = math.sin(min(1, s * 1.5 + .12) * math.pi / 2)
        pts.append(along(tail, s * L) + Vector((math.cos(a) * r * f, math.sin(a) * r * f * 1.25, 0)))
    finish(hair("tail", pts, .075, random.uniform(.55, 1.5)), COAT, tail_w)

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
drape("cap", -1.12, 1.34, 30, .62, lambda v, u, a: .05 + .05 * u * u * (1 + math.sin(a * 1.35)), CAP, lambda v, u: (.62 + .38 * ss(0, .25, u),) * 3, 11, lambda v, u: (v, max(.002, (1 - u) * .97)))
drape("pad", seat_y - .74, seat_y + .66, 14, .06, lambda v, u, a: .115 + .02 * u, CLOTH, lambda v, u: BRASS if u > .88 or abs(v - .5) > .44 else (.045, .055, .16), 8)
drape("saddle", seat_y - .60, seat_y + .50, 12, -.32, lambda v, u, a: .15 + .24 * max(ss(.22, .0, v), ss(.80, 1, v)) * ss(.85, .1, u), CLOTH,
      lambda v, u: BRASS if v < .05 or v > .95 else tuple(x * 1.5 for x in LEATHER), 7)
shell("girth", lambda c: abs(c.y + .62) < .2 and c.z > 1.3, .13, [(V((0, -.70, 0)), V((0, 1, 0))), (V((0, -.55, 0)), V((0, -1, 0)))], CLOTH, LEATHER)
def ring(c0, ax, a, b): return [(c0 + ax * a, ax), (c0 + ax * b, -ax)]
hd = bone("Head"); tip = min((c for i, c in enumerate(W) if kind[i] == "Muzzle"), key=lambda c: c.y); ax = (tip - hd); HL = ax.length; ax.normalize()
hr = lambda r: (lambda c: (c - hd).length < HL * r and c.y < hd.y + .35)
shell("nose", hr(1.05), .028, ring(hd, ax, HL * .60, HL * .67), CLOTH, RED)
shell("brow", hr(.62), .030, ring(hd, ax, HL * .20, HL * .26), METAL, BRASS)
n2 = bone("Neck3"); nax = (hd - n2).normalized()
shell("collar", lambda c: (c - n2).length < .95, .055, ring(n2, nax, -.02, .10), METAL, BRASS)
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
    line += [f + V((sd * .04, -.06, 0)), g + V((0, -.07, 0))]
    o = tube("breast", line, .055, 6, .35); paint(o, lambda v: RED); finish(o, CLOTH, near)
    for q in line[1:6]:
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
    orb(e - V((sd * .035, 0, 0)), .085, EYE, (.012, .008, .006), chead, (.75, 1, .85))
    orb(e + V((-sd * .045, .015, .045)), .092, COAT, (.05, .045, .05), chead, (.75, 1.15, .75))
tassel(g + V((0, -.12, -.03)), lambda w: near(g), 1.5)
fore = hd + ax * HL * .24; h = bvh.ray_cast(V((0, -4, fore.z + .1)), V((0, 1, 0)))[0]
orb(h + V((0, -.02, 0)), .06, METAL, BRASS, chead); orb(h + V((0, -.065, 0)), .032, CLOTH, (.45, .01, .015), chead)
poll = hd + V((0, 0, .26))                                        # kalgi: brass cup and heron feather
orb(poll, .07, METAL, BRASS, chead)
o = tube("plume", [poll + V((0, .02 + .16 * s * s, .05 + .52 * s)) for s in (0, .2, .4, .6, .8, 1)], lambda t: .025 + .085 * math.sin(t * math.pi * .8 + .25), 6, .35)
paint(o, lambda v: lerp((.42, .03, .02), (.75, .70, .62), ss(6, 24, v.index))); finish(o, CLOTH, chead)

# ---------------------------------------------------------------- join and export
bpy.ops.object.select_all(action="DESELECT")
for o in parts:                       # everything in the horse's own space
    o.data.transform(inv); o.matrix_world = mw; o.select_set(True)
horse.select_set(True); bpy.context.view_layer.objects.active = horse
if horse.data.uv_layers: horse.data.uv_layers[0].name = "UVMap"
else: horse.data.uv_layers.new(name="UVMap")
bpy.ops.object.join()
horse.data.color_attributes.active_color = horse.data.color_attributes["Col"]
horse.data.color_attributes.render_color_index = horse.data.color_attributes.find("Col")
seat = bpy.data.objects.new("Seat", None); bpy.context.scene.collection.objects.link(seat)
seat.parent = arm; seat.parent_type = "BONE"; seat.parent_bone = "Torso2"
seat.matrix_world = Matrix.Translation(V((0, seat_y, top + .14)))
print("[chetak] triangles", sum(len(p.vertices) - 2 for p in horse.data.polygons), "surfaces", [m.name for m in horse.data.materials], "top", round(top, 2))
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                          export_image_format="AUTO", export_vertex_color="ACTIVE" if "ACTIVE" in str(bpy.ops.export_scene.gltf.get_rna_type().properties["export_vertex_color"].enum_items.keys()) else "MATERIAL")
print("[chetak] wrote", out)
