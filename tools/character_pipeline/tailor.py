"""Re-tailors a built character for the 2.5D game and makes it phone-sized.

python -I tailor.py -- <source.glb> <recipe> <out.glb>

Takes the rigged, animated GLB made by build_character.py/retarget.py, throws
away the modern collar, the hidden skin and the loose props, and dresses the
body again: pagri or helmet, moustache/beard, jama with border, kamarbandh,
breastplate (char-aina), arm guards, cloak, dhal and talwar. Everything is
merged by material, so a character is 5-8 draw calls and 9-20k triangles
(was 12-19 draw calls and ~50k).

Materials (read by PaintedLook): skin, eye, hair (alpha), cloth, brocade,
metal, cloak. Colours live in vertex colours.
"""
import sys, os, math, random
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from PIL import Image

src, recipe, out = sys.argv[sys.argv.index("--") + 1:][:3]
HERE = os.path.dirname(os.path.abspath(out))

GOLD, STEEL, DARK = (0.78, 0.56, 0.22), (0.50, 0.50, 0.52), (0.16, 0.13, 0.12)
R = {
    "pratap": dict(robe=(0.055, 0.065, 0.20), trim=GOLD, pants=(0.80, 0.74, 0.62), sash=(0.52, 0.07, 0.05), boots=(0.17, 0.085, 0.045),
        head="pagri", turban=(0.80, 0.42, 0.09), band=(0.55, 0.07, 0.05), plate=(0.33, 0.31, 0.31), cloak=(0.50, 0.055, 0.045), face="moustache",
        brocade=True, shield=(0.10, 0.055, 0.04), keep=0.62),
    "sipahi": dict(robe=(0.40, 0.36, 0.29), trim=(0.38, 0.11, 0.07), pants=(0.55, 0.50, 0.41), sash=(0.42, 0.10, 0.07), boots=(0.12, 0.07, 0.045),
        head="helmet", turban=STEEL, band=(0.38, 0.11, 0.07), plate=(0.30, 0.30, 0.31), cloak=None, face="beard", brocade=False, shield=(0.12, 0.075, 0.05), keep=0.34),
    "paidal": dict(robe=(0.30, 0.105, 0.065), trim=(0.62, 0.52, 0.34), pants=(0.50, 0.45, 0.36), sash=(0.56, 0.49, 0.36), boots=(0.12, 0.07, 0.045),
        head="turban", turban=(0.62, 0.56, 0.45), band=(0.30, 0.105, 0.065), plate=None, cloak=None, face="moustache", brocade=False, shield=None, keep=0.34),
    "bahlol": dict(robe=(0.10, 0.13, 0.085), trim=GOLD, pants=(0.35, 0.31, 0.24), sash=(0.60, 0.42, 0.13), boots=(0.10, 0.05, 0.03),
        head="helmet", turban=(0.42, 0.41, 0.42), band=GOLD, plate=(0.36, 0.35, 0.36), cloak=(0.085, 0.12, 0.075), face="beard", plume=True,
        brocade=True, shield=(0.09, 0.05, 0.035), keep=0.5),
}[recipe]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
rig.data.pose_position = "REST"
bpy.context.view_layer.update()
rnd = random.Random(3)


def part(suffix):
    for o in bpy.data.objects:
        if o.type == "MESH" and suffix in o.name:
            return o


def bone(n):
    return rig.matrix_world @ rig.data.bones[n].head_local


def mat(name, tex=None):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bs = nt.nodes["Principled BSDF"]
    vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"
    if tex:
        im = nt.nodes.new("ShaderNodeTexImage"); im.image = tex
        mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1
        nt.links.new(im.outputs[0], mx.inputs[6]); nt.links.new(vc.outputs[0], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs["Base Color"])
        if name == "hair":
            nt.links.new(im.outputs[1], bs.inputs["Alpha"])
    else:
        nt.links.new(vc.outputs[0], bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = .4 if name == "metal" else .9
    bs.inputs["Metallic"].default_value = .8 if name == "metal" else 0
    return m


def texture(name, arr):
    p = os.path.join(os.environ.get("PIPE_WORK", "/tmp"), name + ".png")
    Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8)).save(p)
    im = bpy.data.images.load(p); im.name = name; im.pack()
    return im


def weave(n=256):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.random.default_rng(2)
    f = .90 + .045 * np.sin(x / n * 2 * np.pi * 6 + .7 * np.sin(y / n * 2 * np.pi)) + .025 * np.sin(x / n * 2 * np.pi * 17 + np.sin(y / n * 2 * np.pi))
    f = f * (.95 + .05 * ((x.astype(int) // 2 + y.astype(int) // 2) % 2)) * (.97 + .06 * r.random((n, n)))
    return np.repeat(f[..., None], 3, 2)


def brocade(n=256):
    """Small gold flowers (buti) on the coat; vertex colour gives the ground."""
    a = weave(n)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    for cx, cy in ((64, 64), (192, 192)):
        dx, dy = x - cx, y - cy
        rr, th = np.hypot(dx, dy), np.arctan2(dy, dx)
        petal = rr < 15 * (.62 + .38 * np.cos(6 * th))
        stem = (np.abs(dx) < 1.6) & (dy > 8) & (dy < 26)
        # the texture multiplies a dark ground, so gold needs values above 1 -> stored in a brighter ratio
        a[petal | stem] = (1.0, 1.0, 1.0)
        mask = petal | stem
        a[~mask & (rr < 40)] *= 1.0
    return a


T_CLOTH, T_BROC = texture("cloth_weave", weave()), None
M = {"cloth": mat("cloth", T_CLOTH), "metal": mat("metal")}


def finish(o, m, color, weights, uv=None):
    """Give a new part its material, vertex colours, UVs and skin weights."""
    me = o.data
    me.materials.clear(); me.materials.append(M[m])
    for p in me.polygons:
        p.material_index = 0; p.use_smooth = True
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    u = me.uv_layers.new(name="UVMap")
    for l in me.loops:
        c = me.vertices[l.vertex_index].co
        u.data[l.index].uv = uv(c) if uv else (math.atan2(c.x, -c.y) / math.pi * 1.5, c.z * 1.6)
    paint(o, color)
    o.vertex_groups.clear()
    gs = {}
    for v in me.vertices:
        for b, w in weights(v.co).items():
            if w > 0:
                g = gs.get(b) or gs.setdefault(b, o.vertex_groups.new(name=b))
                g.add([v.index], w, "REPLACE")
    skin(o)
    return o


def skin(o):
    for md in list(o.modifiers):
        o.modifiers.remove(md)
    o.parent = rig
    o.matrix_parent_inverse = rig.matrix_world.inverted()
    md = o.modifiers.new("Armature", "ARMATURE"); md.object = rig


def paint(o, color):
    me = o.data
    for ca in list(me.color_attributes):
        me.color_attributes.remove(ca)
    ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for l in me.loops:
        v = me.vertices[l.vertex_index]
        c = color(v.co, v.normal) if callable(color) else color
        ca.data[l.index].color = (*c, 1)          # recipe colours are linear
    me.color_attributes.active_color = ca


def new(name, vs, fs):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in vs], [], fs); me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def recalc(o):
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data); bm.free()


def tube(name, pts, rad, seg=8, flat=1.0, up=None):
    vs, fs = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        d = (Vector(pts[min(i + 1, n - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
        a = d.cross(Vector(up) if up else Vector((0, 0, 1)))
        a = a.normalized() if a.length > 1e-4 else Vector((1, 0, 0))
        b = a.cross(d)
        r = rad(i / (n - 1)) if callable(rad) else rad
        for k in range(seg):
            t = 2 * math.pi * k / seg
            vs.append(Vector(p) + a * math.cos(t) * r + b * math.sin(t) * r * flat)
    for i in range(n - 1):
        for k in range(seg):
            q = (k + 1) % seg
            fs.append((i * seg + k, i * seg + q, (i + 1) * seg + q, (i + 1) * seg + k))
    fs += [tuple(range(seg - 1, -1, -1)), tuple((n - 1) * seg + k for k in range(seg))]
    o = new(name, vs, fs); recalc(o)
    return o


def lathe(name, c, prof, seg=24, sx=1.0, sy=1.0):
    vs, fs = [], []
    for r, z in prof:
        for k in range(seg):
            t = 2 * math.pi * k / seg
            vs.append((c[0] + math.cos(t) * r * sx, c[1] + math.sin(t) * r * sy, c[2] + z))
    for i in range(len(prof) - 1):
        for k in range(seg):
            q = (k + 1) % seg
            fs.append((i * seg + k, i * seg + q, (i + 1) * seg + q, (i + 1) * seg + k))
    o = new(name, vs, fs); recalc(o)
    return o


def decimate(o, ratio):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    md = o.modifiers.new("dec", "DECIMATE"); md.ratio = ratio
    bpy.ops.object.modifier_move_to_index(modifier="dec", index=0)
    bpy.ops.object.modifier_apply(modifier="dec")


def cut(o, keep):
    """Delete the faces whose centre fails keep(co, weights of its vertices)."""
    gi = {g.index: g.name for g in o.vertex_groups}
    W = [{gi[g.group]: g.weight for g in v.groups if g.group in gi} for v in o.data.vertices]
    bm = bmesh.new(); bm.from_mesh(o.data)
    dead = [f for f in bm.faces if not keep(f.calc_center_median(), [W[v.index] for v in f.verts])]
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    bm.to_mesh(o.data); bm.free()


def world(o):
    """Bake the object transform so mesh coordinates are world coordinates."""
    o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
    skin(o)
    o.matrix_world = Matrix.Identity(4)


parts = []
for o in list(bpy.data.objects):
    if o.type == "MESH" and (o.name.startswith("Icosphere") or o.parent is None and not o.vertex_groups):
        bpy.data.objects.remove(o)
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    world(o)

body = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.endswith("_body"))
garment, shoes = part("casualsuit"), part("shoes03")
brows, lashes, eyes = part("eyebrow"), part("eyelash"), part("low-poly")
hips, head, knee, neck = bone("Hips"), bone("Head"), bone("LeftLeg"), bone("Neck")

# ---------------------------------------------------------------- face landmarks
lips = [body.data.vertices[i].co.copy() for p in body.data.polygons if "lips" in body.data.materials[p.material_index].name for i in p.vertices]
if not lips:
    lips = [Vector((0, -.17, head.z + .0))]
lip_top = max(v.z for v in lips); lip_y = min(v.y for v in lips); lip_w = max(v.x for v in lips)
skull_top = max(v.co.z for v in body.data.vertices)
print("[tailor] lips", round(lip_top, 3), round(lip_y, 3), round(lip_w, 3), "top", round(skull_top, 3))

# ---------------------------------------------------------------- skin: head, neck and hands only
HANDS = ("Hand", "Thumb", "Finger")
cut(body, lambda c, ws: (c.z > neck.z - .055 and abs(c.x) < .2) or all(sum(w for b, w in q.items() if any(h in b for h in HANDS)) > .35 for q in ws))
chin = lip_top - .062

# close the hands: fingers curl round the grip (the mocap has no finger data)
for sd, sg in (("Left", -1), ("Right", 1)):
    kn, mid, wrist = bone(sd + "FingerBase"), bone(sd + "HandFinger1"), bone(sd + "Hand")
    gi = {g.index: g.name for g in body.vertex_groups}
    d = (mid - wrist).normalized()
    palm = Vector((sg, 0, 0)); palm = (palm - d * palm.dot(d)).normalized()
    ax_ = d.cross(palm).normalized()
    base = wrist.lerp(mid, .62)
    for v in body.data.vertices:
        if (v.co.x > 0) != (sd == "Left") or abs(v.co.x) < .45 or v.co.z > 1.45:
            continue
        thumb = sum(g.weight for g in v.groups if "Thumb" in gi.get(g.group, ""))
        t = (v.co - base).dot(d)
        if t <= 0 or thumb > .4:
            continue
        # bend progressively: a fist is the finger wrapped on a small circle
        rad_ = .021
        a_ = min(t / rad_, 4.0)
        off = (v.co - base) - d * t
        h = off.dot(palm)
        side_ = off - palm * h
        rr = rad_ - h
        extra = t - a_ * rad_
        v.co = base + side_ + palm * rad_ + d * math.sin(a_) * rr - palm * math.cos(a_) * rr + (d * math.cos(a_) + palm * math.sin(a_)) * extra * .3


def beard(c):
    """0..1 how much beard grows here."""
    if c.z > lip_top + .052 or c.y > -.03 or c.z < chin - .035:
        return 0.0
    side = min(1, max(0, (abs(c.x) - .034) / .014))                      # cheeks and jaw line
    low = min(1, max(0, (lip_top - .022 - c.z) / .012))                    # below the mouth
    g = max(low, side * min(1, max(0, (lip_top + .03 - c.z) / .03)))
    if abs(c.x) > .058:                                                  # sideburns
        g = max(g, min(1, (lip_top + .052 - c.z) / .02)) * (1 if c.y > -.13 else .7)
    return max(0.0, min(1.0, g))


full = R["face"] == "beard"


def skin_color(c, n):
    if c.z > lip_top + .035 and c.y > -.028 and not (abs(c.x) > .076 and c.z < lip_top + .075 and c.y < .002):
        return (.05, .036, .03)                                          # short hair under the headgear
    b = beard(c) * (0.93 if full else (0.72 if abs(c.x) > .056 else 0.28))
    t = (1.0, .95, .88)
    return tuple(a * (1 - b) + d * b for a, d in zip(t, (.045, .032, .026)))


if full:
    bm = bmesh.new(); bm.from_mesh(body.data); bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * .007 * beard(v.co) + Vector((0, -.006, -.016)) * beard(v.co) * max(0, 1 - abs(v.co.x) / .05) * (1 if v.co.z < lip_top - .03 else 0)
    bm.to_mesh(body.data); bm.free()
decimate(body, R["keep"])
simg = next(n.image for m in body.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
if R["keep"] < .4:
    simg.scale(512, 512)
M["skin"] = mat("skin", simg)
body.data.materials.clear(); body.data.materials.append(M["skin"])
for p in body.data.polygons:
    p.material_index = 0; p.use_smooth = True
paint(body, skin_color)
parts.append(body)

eimg = next(n.image for m in eyes.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
eimg.scale(256, 256)
M["eye"] = mat("eye", eimg)
eyes.data.materials.clear(); eyes.data.materials.append(M["eye"]); paint(eyes, (1, 1, 1)); parts.append(eyes)
bimg = next((n.image for m in brows.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and n.image.channels == 4), None) or brows.data.materials[0].node_tree.nodes["Image Texture"].image
bimg.scale(256, 256)
M["hair"] = mat("hair", bimg)
brows.data.materials.clear(); brows.data.materials.append(M["hair"]); paint(brows, (.25, .2, .18)); parts.append(brows)

# ---------------------------------------------------------------- coat (jama): upper body from the fitted shirt, no collar
hem_w = hips.z + .06
cut(garment, lambda c, ws: not (c.z > neck.z - .050 and abs(c.x) < .118) and (c.z > hem_w - .1 or knee.z - .235 < c.z < knee.z + .12))
decimate(garment, R["keep"] * .5)
if R["brocade"]:
    a = brocade()
    M["brocade"] = mat("brocade", texture("brocade", a))
CLOTH = "brocade" if R["brocade"] else "cloth"


def coat_color(c, n):
    if c.z < knee.z + .13:
        return R["pants"]
    if abs(c.x) > .16 and c.z < 1.475 and abs(c.x) > .50:                       # cuffs
        return R["trim"]
    return R["robe"]


def uv_body(c):
    return (c.x * 4.2, c.z * 4.2) if abs(c.x) < .2 else (c.y * 4.2 + c.x, c.z * 4.2)


me = garment.data
gw = {v.index: {garment.vertex_groups[g.group].name: g.weight for g in v.groups} for v in me.vertices}
kd = {tuple(round(x, 5) for x in v.co): gw[v.index] for v in me.vertices}
finish(garment, CLOTH, coat_color, lambda c: kd[tuple(round(x, 5) for x in c)], uv_body)
parts.append(garment)

decimate(shoes, .16)
shoes_w = {tuple(round(x, 5) for x in v.co): {shoes.vertex_groups[g.group].name: g.weight for g in v.groups} for v in shoes.data.vertices}
finish(shoes, "cloth", R["boots"], lambda c: shoes_w[tuple(round(x, 5) for x in c)])
parts.append(shoes)
for s in ("Left", "Right"):                                                  # boot shafts / puttees
    k, f = bone(s + "Leg"), bone(s + "Foot")
    pts = [k.lerp(f, t) for t in (.36, .44, .56, .72, .86, .97)]
    o = tube("shaft", pts, lambda t: .083 - .024 * t, 14)
    finish(o, "cloth", lambda c, n, kz=pts[0].z: R["trim"] if c.z > kz - .012 else R["boots"], lambda c, s=s: {s + "Leg": 1.0})
    parts.append(o)

# ---------------------------------------------------------------- skirt of the jama: pleated, flared, bordered hem
wz, bz = hips.z + .115, knee.z - .085
rows, seg = 9, 56
vs, fs = [], []
for i in range(rows + 1):
    t = i / rows
    t2 = t if i < rows - 1 else t
    r = .158 + .185 * t ** .85
    for k in range(seg):
        a = 2 * math.pi * k / seg
        rr = r * (1 + (.012 + .07 * t) * math.sin(a * 14))
        vs.append((hips.x + math.cos(a) * rr * 1.06, hips.y + .012 + math.sin(a) * rr * .86, wz + (bz - wz) * t2))
for i in range(rows):
    for k in range(seg):
        q = (k + 1) % seg
        fs.append((i * seg + k, (i + 1) * seg + k, (i + 1) * seg + q, i * seg + q))
sk = new("skirt", vs, fs)


def skirt_w(c):
    t = min(1, max(0, (wz - c.z) / (wz - bz)))
    s = min(1, max(0, .5 + c.x / .14))
    k = .72 * t
    return {"Hips": 1 - k, "LeftUpLeg": k * s, "RightUpLeg": k * (1 - s)}


border = (bz + (wz - bz) / rows * 1.05)
finish(sk, CLOTH, lambda c, n: R["trim"] if c.z < border else tuple(x * (.82 + .3 * max(0, min(1, (c.z - bz) / (wz - bz)))) for x in R["robe"]),
       skirt_w, lambda c: (math.atan2(c.x, -c.y) / math.pi * 4, c.z * 4.2))
parts.append(sk)

# ---------------------------------------------------------------- kamarbandh: wound sash and two hanging ends (patka)
for j in range(4):
    z0 = wz - .045 + j * .027
    pts = [(hips.x + math.cos(a) * (.172 - .003 * j), hips.y + .012 + math.sin(a) * (.143 - .003 * j), z0 + .012 * math.sin(a * 1 + j * 1.7)) for a in np.linspace(0, 2 * math.pi, 27)]
    o = tube("sash%d" % j, pts, .019, 6)
    finish(o, "cloth", tuple(x * (1 - .1 * (j % 2)) for x in R["sash"]), lambda c: {"Hips": .6, "LowerBack": .4})
    parts.append(o)
for dx, L, w0 in ((-.035, .42, .035), (.035, .36, .032)):
    vs, fs = [], []
    n = 9
    for i in range(n + 1):
        t = i / n
        y = hips.y - .165 - .125 * t
        for x in (-1, 0, 1):
            vs.append((hips.x + dx + x * (w0 + .018 * t) + dx * t * .8, y - (.012 if x == 0 else 0), wz - .03 - L * t))
    for i in range(n):
        for x in range(2):
            a = i * 3 + x
            fs.append((a, a + 3, a + 4, a + 1))
    o = new("patka", vs, fs)
    finish(o, "cloth", lambda c, nn, b=wz - .03 - L * .86: R["trim"] if c.z < b else R["sash"], skirt_w)
    parts.append(o)

# ---------------------------------------------------------------- neck cloth where the shirt collar was
for j in range(4):
    pts = [(neck.x + math.cos(a) * (.140 - .024 * j), neck.y + .024 + math.sin(a) * (.122 - .020 * j), neck.z - .070 + .024 * j + math.sin(a) * .046 - .018 * abs(math.cos(a)) * (3 - j) / 3) for a in np.linspace(0, 2 * math.pi, 23)]
    o = tube("stock%d" % j, pts, .027 - .003 * j, 7)
    finish(o, "cloth", tuple(x * (1 - .12 * (j % 2)) for x in (R["sash"] if recipe == "pratap" else R["trim"])), lambda c: {"Neck": .5, "Spine1": .5})
    parts.append(o)

# ---------------------------------------------------------------- armour
if R["plate"]:
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new(); bm.from_mesh(garment.data); tree = BVHTree.FromBMesh(bm)
    cz = (bone("Spine").z + bone("Spine1").z) * .5 + .045

    def plate(side, hw, hh, name):
        """Rounded plate laid on the torso by ray casting (side -1 front, +1 back)."""
        nu, nv = 14, 14
        vs, fs, rim = [], [], []
        for i in range(nv + 1):
            for j in range(nu + 1):
                u, v = j / nu * 2 - 1, i / nv * 2 - 1
                # squircle outline, narrower at the top
                k = max(abs(u), abs(v)); l = math.hypot(u, v) or 1
                su, sv = u * k / l * .45 + u * .55, v * k / l * .45 + v * .55
                x = su * hw * (1 - .16 * max(0, sv)); z = cz + sv * hh
                hit = tree.ray_cast(Vector((x, side * .6, z)), Vector((0, -side, 0)))
                y = hit[0].y if hit[0] else side * .1
                vs.append([x, y, z]); rim.append(k)
        V = np.array(vs).reshape(nv + 1, nu + 1, 3)
        for _ in range(10):                                                   # smooth away shirt folds
            y = V[..., 1].copy(); p = np.pad(y, 1, mode="edge")
            V[..., 1] = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
        rimA = np.array(rim).reshape(nv + 1, nu + 1)
        V[..., 1] += side * (.019 + .006 * (rimA > .85))
        vs = [tuple(p) for p in V.reshape(-1, 3)]
        for i in range(nv):
            for j in range(nu):
                a = i * (nu + 1) + j
                fs.append((a, a + 1, a + nu + 2, a + nu + 1))
        o = new(name, vs, fs)
        md = o.modifiers.new("s", "SOLIDIFY"); md.thickness = .012; md.offset = -1 if side < 0 else 1
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
        bpy.ops.object.modifier_apply(modifier="s"); recalc(o)

        def col(c, n):
            u, v = abs(c.x) / (hw * (1 - .16 * max(0, (c.z - cz) / hh))), abs(c.z - cz) / hh
            return R["trim"] if max(u, v) > .80 else R["plate"]
        finish(o, "metal", col, lambda c: {"Spine": max(0, min(1, (1.52 - c.z) / .12)), "Spine1": 1 - max(0, min(1, (1.52 - c.z) / .12))})
        parts.append(o)
    plate(-1, .132, .150, "breast"); plate(1, .135, .155, "back")
    # boss: a small sun on the chest
    hit = tree.ray_cast(Vector((0, -.6, cz + .01)), Vector((0, 1, 0)))
    vs, fs = [(0, hit[0].y - .047, cz + .01)], []
    for k in range(24):
        a = 2 * math.pi * k / 24; r = .046 if k % 2 == 0 else .029
        vs.append((math.sin(a) * r, hit[0].y - .031, cz + .01 + math.cos(a) * r))
        fs.append((0, 1 + k, 1 + (k + 1) % 24))
    o = new("sun", vs, fs); recalc(o)
    finish(o, "metal", GOLD, lambda c: {"Spine": .5, "Spine1": .5}); parts.append(o)
    # shoulder guards: three overlapping lames
    for s, sg in (("Left", 1), ("Right", -1)):
        a, b = bone(s + "Arm"), bone(s + "ForeArm")
        d = (b - a).normalized()
        for j in range(3):
            c = a + d * (.012 + .040 * j)
            vs, fs = [], []
            side = d.cross(Vector((0, 1, 0))).normalized() * -sg
            fr = Vector((0, -1, 0))
            up = d.cross(fr).normalized()
            up = up if up.z > 0 else -up
            for q in range(2):
                for k in range(11):
                    t = math.radians(-105 + 21 * k)
                    r = .086 - .004 * j + .009 * q
                    vs.append(c + d * (.058 * q) + up * math.cos(t) * r + fr * math.sin(t) * r)
            fs = [(k, k + 1, k + 12, k + 11) for k in range(10)]
            o = new("lame", vs, fs)
            md = o.modifiers.new("s", "SOLIDIFY"); md.thickness = .007; md.offset = 0
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
            bpy.ops.object.modifier_apply(modifier="s"); recalc(o)
            edge = c + d * .044
            finish(o, "metal", lambda co, n, e=edge, dd=d: R["trim"] if (co - e).dot(dd) > 0 else R["plate"], lambda c, s=s: {s + "Arm": .8, s + "Shoulder": .2})
            parts.append(o)
    bm.free()
# arm guards (dastana)
for s in ("Left", "Right"):
    a, b = bone(s + "ForeArm"), bone(s + "Hand")
    if not R["plate"]:
        continue
    pts = [a.lerp(b, t) for t in (.36, .42, .60, .78, .90, .96)]
    o = tube("dastana", pts, lambda t: .057 - .013 * t, 12)
    L0, L1 = pts[0], pts[-1]
    finish(o, "metal", lambda c, n, p=L0, q=L1: R["trim"] if (c - p).dot((q - p).normalized()) < .022 or (c - p).dot((q - p).normalized()) > (q - p).length - .020 else R["plate"], lambda c, s=s: {s + "ForeArm": 1.0})
    parts.append(o)

# ---------------------------------------------------------------- headgear
hc = Vector((0, head.y - .018, lip_top + .125))
if R["head"] in ("pagri", "turban"):
    big = R["head"] == "pagri"
    o = lathe("cap", (hc.x, hc.y, hc.z), [(.098, -.02), (.104, .02), (.098, .06), (.074, .098), (.035, .118), (.002, .122)], 20, .96, 1.16)
    finish(o, "cloth", tuple(x * .8 for x in R["turban"]), lambda c: {"Head": 1.0}); parts.append(o)
    turns, n = (6.4, 150) if big else (5.2, 100)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        a = 2 * math.pi * turns * t + 2.2
        bulge = math.sin(min(1, t * 1.12) * math.pi * .62 + .5)
        r = (.079 + .038 * bulge) * (1 if t < .86 else 1 - (t - .86) * 2.6)
        z = hc.z - .008 + (.122 if big else .092) * t
        x, y = math.cos(a) * r * .98, math.sin(a) * r * 1.17
        # each winding crosses the brow at a slant; the front sits high
        pts.append((hc.x + x, hc.y + y, z - y * .20 + x * (.16 if int(a / 2 / math.pi) % 2 else -.10)))
    o = tube("wrap", pts, lambda t: (.0245 if big else .021) * (1 - .25 * t), 7, .82)
    band = R["band"]
    finish(o, "cloth", lambda c, nn: tuple(x * (.80 + .28 * max(0, nn.z)) for x in R["turban"]), lambda c: {"Head": 1.0}, lambda c: ((c.z + c.y * .20) * 13, math.atan2(c.x, -c.y) * .3)); parts.append(o)
    # loose tail over the back of the neck
    if big:
        vs, fs = [], []
        for i in range(9):
            t = i / 8
            for x in (-1, 0, 1):
                vs.append((hc.x + .018 + x * (.026 + .020 * t), hc.y + .120 + .045 * math.sin(t * 2.4) + (.008 if x == 0 else 0), hc.z + .015 - .27 * t))
        for i in range(8):
            for x in range(2):
                a = i * 3 + x; fs.append((a, a + 1, a + 4, a + 3))
        o = new("tail", vs, fs)
        finish(o, "cloth", lambda c, n: GOLD if c.z < hc.z - .225 else R["turban"], lambda c: {"Head": 1 - .6 * min(1, max(0, (hc.z - c.z) / .25)), "Spine1": .6 * min(1, max(0, (hc.z - c.z) / .25))}); parts.append(o)
        # sirpech: jewelled plume at the brow, and a gold band
        fy = hc.y - .150
        for (dx, dz, r, col) in ((0, .052, .016, (.45, .02, .03)), (0, .075, .010, GOLD), (-.024, .046, .009, GOLD), (.024, .046, .009, GOLD), (0, .092, .0065, (.85, .82, .74)), (0, .028, .008, (.85, .82, .74))):
            o = lathe("jewel", (hc.x + dx, fy + (abs(dx) * .3), hc.z + dz), [(.0, -r), (r * .8, -r * .6), (r, 0), (r * .8, r * .6), (0, r)], 10)
            finish(o, "metal", col, lambda c: {"Head": 1.0}); parts.append(o)
        o = tube("kalgi", [(hc.x, fy - .002 + .012 * t * t * 4, hc.z + .09 + .115 * t) for t in np.linspace(0, 1, 8)], lambda t: .0035 + .011 * math.sin(t * math.pi) ** 1.2, 6, .4)
        finish(o, "cloth", (.80, .76, .66), lambda c: {"Head": 1.0}); parts.append(o)
else:
    # khula-khud: bowl, spike, nasal, and a mail curtain
    o = lathe("bowl", (hc.x, hc.y, hc.z), [(.110, .012), (.113, .018), (.113, .040), (.108, .044), (.102, .070), (.084, .104), (.052, .130), (.018, .144), (.010, .152), (.012, .162), (.004, .205), (0, .21)], 24, .95, 1.14)
    finish(o, "metal", lambda c, n: R["band"] if hc.z + .016 < c.z < hc.z + .043 or c.z > hc.z + .148 else R["turban"], lambda c: {"Head": 1.0}); parts.append(o)
    o = tube("nasal", [(hc.x, hc.y - .137, hc.z + .06), (hc.x, hc.y - .147, hc.z + .02), (hc.x, hc.y - .152, hc.z - .035)], .0065, 6)
    finish(o, "metal", R["band"], lambda c: {"Head": 1.0}); parts.append(o)
    vs, fs = [], []
    sg = 22
    for i in range(6):
        t = i / 5
        for k in range(sg + 1):
            a = math.radians(-52 + 284 * k / sg)
            r = .107 + .022 * t + .022 * t * t
            zig = -.014 * (k % 2) if i == 5 else 0
            vs.append((hc.x + math.cos(a) * r * .96, hc.y + math.sin(a) * r * 1.12, hc.z + .018 - .135 * t + zig))
    for i in range(5):
        for k in range(sg):
            a = i * (sg + 1) + k; fs.append((a, a + sg + 1, a + sg + 2, a + 1))
    o = new("mail", vs, fs)
    finish(o, "metal", lambda c, n: tuple(x * (.62 + .25 * ((int(c.z * 180) + int(math.atan2(c.x, c.y) * 30)) % 2)) for x in STEEL), lambda c: {"Head": .75, "Neck": .25}); parts.append(o)
    if R.get("plume"):
        for sx in (-1, 1):
            o = tube("plume", [(hc.x + sx * (.055 + .03 * t), hc.y - .10 + .14 * t * t, hc.z + .05 + .17 * t - .07 * t * t) for t in np.linspace(0, 1, 9)], lambda t: .004 + .017 * math.sin(t * math.pi) ** .9, 6, .5)
            finish(o, "cloth", (.62, .56, .46), lambda c: {"Head": 1.0}); parts.append(o)

# ---------------------------------------------------------------- moustache: two swept, tapering locks
for sg in (-1, 1):
    pts = []
    for i in range(10):
        t = i / 9
        x = sg * (.003 + .047 * t)
        z = lip_top + .0105 - .012 * math.sin(t * math.pi * .75) + .030 * max(0, t - .5) ** 1.3 * 2.2
        hug = lip_y - .0055 + 7.0 * x * x + (.0 if t < .8 else -.003)
        pts.append((x, hug, z))
    o = tube("moustache", pts, lambda t: .0018 + .0064 * math.sin(min(1, (t * .92 + .14)) * math.pi) ** .8, 7, .8)
    finish(o, "cloth", (.030, .021, .017), lambda c: {"Head": 1.0}); parts.append(o)

# ---------------------------------------------------------------- dhal
if R["shield"]:
    c = (bone("LeftForeArm") + bone("LeftHand")) * .5 + Vector((.075, -.01, 0))
    vs, fs = [], []
    P = [(.0, .078), (.028, .074), (.034, .060), (.10, .050), (.165, .030), (.198, .010), (.205, .010), (.215, .0), (.205, -.006), (.10, .036), (0, .046)]
    sg = 28
    for r, h in P:
        for k in range(sg):
            a = 2 * math.pi * k / sg
            vs.append((c.x + h, c.y + math.cos(a) * r, c.z + math.sin(a) * r))
    for i in range(len(P) - 1):
        for k in range(sg):
            q = (k + 1) % sg; fs.append((i * sg + k, i * sg + q, (i + 1) * sg + q, (i + 1) * sg + k))
    o = new("dhal", vs, fs); recalc(o)

    def dcol(p, n):
        r = math.hypot(p.y - c.y, p.z - c.z)
        return R["trim"] if r > .194 or r < .032 else tuple(x * (1.25 if .09 < r < .11 else 1) for x in R["shield"])
    finish(o, "metal", dcol, lambda c: {"LeftForeArm": 1.0}); parts.append(o)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        o = lathe("boss", (0, 0, 0), [(.019, 0), (.016, .010), (.0, .016)], 10)
        o.data.transform(Matrix.Translation((c.x + .046, c.y + math.cos(a) * .115, c.z + math.sin(a) * .115)) @ Matrix.Rotation(math.radians(90), 4, "Y"))
        finish(o, "metal", R["trim"], lambda c: {"LeftForeArm": 1.0}); parts.append(o)

# ---------------------------------------------------------------- cloak: hangs from the shoulders, moved by the shader (UV.y = distance down)
if R["cloak"]:
    vs, fs, uvs = [], [], []
    nu, nv = 12, 12
    top, bot = bone("Spine1").z + .165, knee.z + .10
    for i in range(nv + 1):
        t = i / nv
        for j in range(nu + 1):
            u = j / nu * 2 - 1
            w = .185 + .150 * t ** .8
            wrap = .150 * (abs(u) ** 2.2) * (1 - t) ** 2.2
            fold = .020 * t * math.sin(u * 11)
            vs.append((u * w,   .150 + .17 * t ** .7 - wrap + fold, top - .028 * abs(u) ** 2 * (1 - t) + (bot - top) * t))
            uvs.append((j / nu, t))
    for i in range(nv):
        for j in range(nu):
            a = i * (nu + 1) + j; fs.append((a, a + 1, a + nu + 2, a + nu + 1))
    M["cloak"] = mat("cloak")
    o = new("cloak", vs, fs)
    lut = {tuple(round(x, 5) for x in v.co): uvs[v.index] for v in o.data.vertices}

    def ccol(c, n):
        u, t = lut[tuple(round(x, 5) for x in c)]
        if t > .93 or u < .06 or u > .94:
            return R["trim"]
        return R["cloak"]
    finish(o, "cloak", ccol, lambda c: {"Spine1": 1.0}, lambda c: lut[tuple(round(x, 5) for x in c)]); parts.append(o)
    for sg in (-1, 1):
        o = lathe("clasp", (sg * .150, -.035, top - .045), [(0, -.018), (.018, -.012), (.022, 0), (.018, .012), (0, .018)], 10)
        finish(o, "metal", GOLD, lambda c: {"Spine1": 1.0}); parts.append(o)

# ---------------------------------------------------------------- talwar: own mesh, so the game can hide or trace it
old = part("_weapon_RightHand")
hand, tip = bone("RightHand"), None
b = rig.data.bones["RightHand"]
wv = [v.co.copy() for v in old.data.vertices]
grip = rig.matrix_world @ b.tail_local
far = max(wv, key=lambda v: (v - grip).length)
ax = (far - grip).normalized()
pc = sum(wv, Vector()) / len(wv)
edge = (far - grip) - ax * 0
flat = ax.cross(Vector((0, 1, 0))).normalized()
cv = flat.cross(ax).normalized()
L, N = .80, 18
vs, fs = [], []
for i in range(N + 1):
    f = i / N
    c0 = grip + ax * (.075 + L * f) + cv * (.115 * f ** 2.1)
    w = .040 * (1 - .15 * f) * (1 if f < .80 else max(.03, 1 - ((f - .80) / .20) ** 1.7))
    vs += [c0 + cv * w * .5, c0 + flat * .0042 * (1 - .6 * f), c0 - cv * w * .5, c0 - flat * .0042 * (1 - .6 * f)]
for i in range(N):
    a = i * 4
    for k in range(4):
        fs.append((a + k, a + (k + 1) % 4, a + 4 + (k + 1) % 4, a + 4 + k))
bl = new("blade", vs, fs); recalc(bl)
finish(bl, "metal", (.72, .72, .74), lambda c: {"RightHand": 1.0})
for p in bl.data.polygons:
    p.use_smooth = False
hp = [bl]
o = tube("grip", [grip + ax * t for t in (-.065, -.02, .03, .07)], lambda t: .0145 + .004 * math.sin(t * math.pi), 8); finish(o, "metal", GOLD, lambda c: {"RightHand": 1.0}); hp.append(o)
o = tube("quillon", [grip + ax * .078 + cv * t for t in np.linspace(-.058, .058, 7)], lambda t: .0085 + .006 * abs(t * 2 - 1) ** 3, 7); finish(o, "metal", GOLD, lambda c: {"RightHand": 1.0}); hp.append(o)
o = tube("pommel", [grip + ax * -.070, grip + ax * -.066, grip + ax * -.060], .031, 14); finish(o, "metal", GOLD, lambda c: {"RightHand": 1.0}); hp.append(o)

# ---------------------------------------------------------------- merge by material, name, export
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    if o not in parts and o not in hp:
        bpy.data.objects.remove(o)


def join(lst, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in lst:
        o.select_set(True)
    bpy.context.view_layer.objects.active = lst[0]
    if len(lst) > 1:
        bpy.ops.object.join()
    lst[0].name = name; lst[0].data.name = name
    return lst[0]


# one UV map name everywhere, or join() makes extra layers
for o in parts + hp:
    if o.data.uv_layers:
        o.data.uv_layers[0].name = "UVMap"
        while len(o.data.uv_layers) > 1:
            o.data.uv_layers.remove(o.data.uv_layers[1])
groups = {}
for o in parts:
    groups.setdefault(o.data.materials[0].name, []).append(o)
tot = 0
for m, lst in groups.items():
    o = join(lst, recipe + "_" + m)
    t = sum(len(p.vertices) - 2 for p in o.data.polygons); tot += t
    print("[tailor]", o.name, t)
w = join(hp, recipe + "_weapon_RightHand")
rig.data.pose_position = "POSE"
for a in bpy.data.actions:                       # the importer appended the rig's name
    a.name = a.name.split("_")[0]
print("[tailor]", recipe, "triangles", tot, "meshes", len(groups) + 1)
bpy.ops.export_scene.gltf(filepath=out, export_animations=True, export_animation_mode="ACTIONS", export_skins=True, export_yup=True,
    export_image_format="AUTO", export_jpeg_quality=88, export_vertex_color="ACTIVE", export_def_bones=False, export_optimize_animation_size=True)
print("[tailor] wrote", out, os.path.getsize(out) // 1024, "KB")
