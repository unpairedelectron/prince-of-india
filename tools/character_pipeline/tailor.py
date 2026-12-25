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
HAIRTEX = os.environ["HAIR_TEX"]                 # hair_tex.py output
HERE = os.path.dirname(os.path.abspath(out))
HERE_ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "src")

GOLD, STEEL, DARK = (0.78, 0.56, 0.22), (0.50, 0.50, 0.52), (0.16, 0.13, 0.12)
SILVER = (0.66, 0.66, 0.69)
BRONZE = (0.58, 0.33, 0.13)
R = {
    "pratap": dict(robe=(0.042, 0.045, 0.145), trim=GOLD, pants=(0.80, 0.74, 0.62), sash=(0.52, 0.07, 0.05), boots=(0.17, 0.085, 0.045),
        head="pagri", turban=(0.80, 0.42, 0.09), band=(0.55, 0.07, 0.05), plate=(0.33, 0.31, 0.31), cloak=(0.50, 0.055, 0.045), face="moustache",
        brocade=True, shield=(0.10, 0.055, 0.04), keep=0.62, mail=True),
    "sipahi": dict(robe=(0.40, 0.36, 0.29), trim=(0.38, 0.11, 0.07), pants=(0.55, 0.50, 0.41), sash=(0.42, 0.10, 0.07), boots=(0.12, 0.07, 0.045),
        head="helmet", turban=STEEL, band=(0.38, 0.11, 0.07), plate=(0.30, 0.30, 0.31), cloak=None, face="beard", brocade=False, shield=(0.12, 0.075, 0.05), keep=0.34),
    "paidal": dict(robe=(0.30, 0.105, 0.065), trim=(0.62, 0.52, 0.34), pants=(0.50, 0.45, 0.36), sash=(0.56, 0.49, 0.36), boots=(0.12, 0.07, 0.045),
        head="turban", turban=(0.62, 0.56, 0.45), band=(0.30, 0.105, 0.065), plate=None, cloak=None, face="moustache", brocade=False, shield=None, keep=0.34),
    "bahlol": dict(robe=(0.10, 0.13, 0.085), trim=GOLD, pants=(0.35, 0.31, 0.24), sash=(0.60, 0.42, 0.13), boots=(0.10, 0.05, 0.03),
        head="helmet", turban=(0.42, 0.41, 0.42), band=GOLD, plate=(0.36, 0.35, 0.36), cloak=(0.085, 0.12, 0.075), face="beard", plume=True,
        brocade=True, shield=(0.09, 0.05, 0.035), keep=0.5),
    # the commander at Dewair: black coat, white cloak and plume, an emerald sash
    "kiladar": dict(robe=(0.040, 0.036, 0.042), trim=GOLD, pants=(0.46, 0.42, 0.35), sash=(0.03, 0.22, 0.15), boots=(0.10, 0.05, 0.03),
        head="helmet", turban=(0.30, 0.29, 0.30), band=GOLD, plate=(0.42, 0.35, 0.22), cloak=(0.66, 0.61, 0.52), face="beard", plume=True,
        brocade=True, shield=(0.05, 0.09, 0.07), keep=0.5),
    # Mewar's own: ivory and saffron against the Mughals' rust and steel, so a glance tells friend from foe
    "mewar": dict(robe=(0.66, 0.60, 0.48), trim=(0.45, 0.05, 0.035), pants=(0.44, 0.36, 0.25), sash=(0.50, 0.055, 0.04), boots=(0.15, 0.075, 0.04),
        head="turban", turban=(0.82, 0.36, 0.05), band=(0.45, 0.05, 0.035), plate=None, cloak=None, face="moustache", brocade=False, shield=(0.085, 0.045, 0.032), keep=0.34),
    # Hakim Khan Sur, who led Pratap's vanguard at Haldighati: ivory coat, breastplate, saffron cloak, white pagri
    "hakim": dict(robe=(0.60, 0.55, 0.44), trim=GOLD, pants=(0.36, 0.30, 0.22), sash=(0.80, 0.34, 0.05), boots=(0.13, 0.065, 0.04),
        head="pagri", turban=(0.78, 0.73, 0.62), band=(0.80, 0.34, 0.05), plate=(0.34, 0.33, 0.34), cloak=(0.74, 0.29, 0.04), face="beard",
        brocade=True, shield=(0.09, 0.05, 0.035), keep=0.42),
    # Kunwar Amar Singh, Pratap's son, at Dewair: ivory and crimson, a crimson pagri
    "amar": dict(robe=(0.68, 0.62, 0.50), trim=(0.52, 0.06, 0.04), pants=(0.70, 0.64, 0.53), sash=(0.82, 0.36, 0.05), boots=(0.17, 0.085, 0.045),
        head="pagri", turban=(0.56, 0.05, 0.045), band=GOLD, plate=(0.45, 0.36, 0.20), cloak=(0.52, 0.045, 0.04), face="moustache",
        brocade=True, shield=(0.10, 0.055, 0.04), keep=0.42),
    # Jhala Man of Sadri, who took the royal umbrella at Haldighati (tradition; his look is invented): midnight green and gold,
    # a saffron pagri like his king's, so that from afar the one can be taken for the other
    "jhala": dict(robe=(0.030, 0.085, 0.078), trim=GOLD, pants=(0.74, 0.68, 0.56), sash=(0.52, 0.07, 0.05), boots=(0.15, 0.075, 0.04),
        head="pagri", turban=(0.78, 0.40, 0.10), band=GOLD, plate=(0.40, 0.33, 0.20), cloak=(0.44, 0.050, 0.040), face="beard", beard=(0.46, 0.44, 0.42),
        brocade=True, shield=(0.10, 0.055, 0.04), keep=0.42),
    # a Bhil archer: short turmeric tunic, indigo headcloth, no armour and no shield
    "bhil": dict(robe=(0.56, 0.36, 0.09), trim=(0.40, 0.06, 0.04), pants=(0.40, 0.32, 0.21), sash=(0.42, 0.06, 0.04), boots=(0.20, 0.11, 0.065),
        head="turban", turban=(0.07, 0.10, 0.22), band=(0.42, 0.06, 0.04), plate=None, cloak=None, face="moustache", brocade=False, shield=None, keep=0.34, skirt=.13, quiver=True),
    # Rana Punja, who led the Bhils at Haldighati (record): turmeric tunic, a chief's indigo pagri, madder cloak, a greying beard
    "punja": dict(robe=(0.60, 0.37, 0.085), trim=(0.40, 0.06, 0.04), pants=(0.52, 0.44, 0.31), sash=(0.42, 0.06, 0.04), boots=(0.20, 0.11, 0.065),
        head="pagri", turban=(0.055, 0.085, 0.215), band=SILVER, plate=None, cloak=(0.30, 0.065, 0.035), face="beard", beard=(0.26, 0.245, 0.235),
        brocade=False, shield=(0.16, 0.085, 0.045), keep=0.42, skirt=.13, armlets=SILVER),
    # the captain of the supply column (invented): teal and silver, a pale pagri, a plum riding cloak
    "salar": dict(robe=(0.022, 0.120, 0.140), trim=SILVER, pants=(0.42, 0.38, 0.31), sash=(0.46, 0.09, 0.15), boots=(0.09, 0.05, 0.035),
        head="pagri", turban=(0.66, 0.63, 0.55), band=(0.03, 0.20, 0.22), plate=(0.44, 0.45, 0.48), cloak=(0.150, 0.040, 0.080), face="beard",
        brocade=True, shield=(0.055, 0.075, 0.085), keep=0.5),
    # Abdullah Khan, who held Kumbhalgarh in the later accounts (his look is invented): aubergine and bronze, dark iron, a slate cloak, greying
    "abdulla": dict(robe=(0.130, 0.026, 0.085), trim=BRONZE, pants=(0.36, 0.33, 0.29), sash=(0.50, 0.31, 0.06), boots=(0.08, 0.045, 0.03),
        head="helmet", turban=(0.20, 0.20, 0.22), band=BRONZE, plate=(0.26, 0.26, 0.29), cloak=(0.120, 0.150, 0.210), face="beard", beard=(0.34, 0.33, 0.32), plume=True,
        brocade=True, shield=(0.10, 0.045, 0.030), keep=0.5),
    # Bhamashah, Pratap's minister and treasurer, who also led men (his look is invented): white and gold, a rose pagri, a wine shawl
    "bhama": dict(robe=(0.74, 0.69, 0.58), trim=GOLD, pants=(0.72, 0.67, 0.57), sash=(0.46, 0.035, 0.115), boots=(0.17, 0.085, 0.045),
        head="pagri", turban=(0.74, 0.17, 0.24), band=GOLD, plate=None, cloak=(0.330, 0.022, 0.070), face="beard", beard=(0.30, 0.27, 0.25),
        brocade=True, shield=(0.11, 0.055, 0.035), keep=0.42),
    # the Faujdar, who holds Udaipur for the emperor (invented, and given no name): oxblood and steel, a charcoal cloak
    "faujdar": dict(robe=(0.200, 0.018, 0.020), trim=SILVER, pants=(0.40, 0.37, 0.33), sash=(0.60, 0.36, 0.07), boots=(0.06, 0.045, 0.04),
        head="helmet", turban=(0.52, 0.53, 0.56), band=SILVER, plate=(0.46, 0.47, 0.50), cloak=(0.050, 0.050, 0.062), face="beard", beard=(0.075, 0.060, 0.050), plume=True,
        brocade=True, shield=(0.30, 0.32, 0.36), keep=0.5),
    # the commander of the vanguard in the hills (invented, and given no name): ochre brocade, black lacquered plate, a gilt helmet, a black cloak
    "harawal": dict(robe=(0.420, 0.215, 0.030), trim=GOLD, pants=(0.30, 0.26, 0.21), sash=(0.36, 0.030, 0.045), boots=(0.05, 0.035, 0.03),
        head="helmet", turban=(0.62, 0.45, 0.19), band=(0.09, 0.075, 0.07), plate=(0.075, 0.072, 0.080), cloak=(0.040, 0.034, 0.040), face="beard", beard=(0.12, 0.075, 0.045), plume=True,
        brocade=True, shield=(0.045, 0.040, 0.045), keep=0.5),
    # the hill villages: a farmer in undyed cotton and a red turban, a woman in a long madder skirt with her head covered
    "kisan": dict(robe=(0.66, 0.60, 0.49), trim=(0.56, 0.50, 0.40), pants=(0.60, 0.55, 0.45), sash=(0.50, 0.42, 0.28), boots=(0.20, 0.12, 0.07),
        head="turban", turban=(0.52, 0.045, 0.030), band=(0.52, 0.045, 0.030), plate=None, cloak=None, face="moustache", brocade=False, shield=None, keep=0.30, skirt=.10, unarmed=True, shaft=(0.56, 0.51, 0.42)),
    "stri": dict(robe=(0.36, 0.035, 0.040), trim=(0.66, 0.42, 0.09), pants=(0.36, 0.035, 0.040), sash=(0.66, 0.42, 0.09), boots=(0.20, 0.12, 0.07),
        head="odhni", turban=(0.68, 0.38, 0.050), band=(0.36, 0.035, 0.040), plate=None, cloak=None, face="none", brocade=False, shield=None, keep=0.30, skirt=-.31, unarmed=True, shaft=(0.30, 0.03, 0.035)),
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


def rings(n=256, k=16):
    """Mail: rows of iron rings, each row hanging through the one above."""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n * k
    a = np.zeros((n, n), np.float32) + .16
    for row in (0, 1):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                cx, cy = np.floor(x) + .5 + dx + .5 * row, (np.floor(y / 2) + dy) * 2 + .5 + row
                d = np.hypot(x - cx, (y - cy) * .80)
                lit = np.exp(-((d - .50) / .13) ** 2) * (.72 + .28 * np.clip((cy - y) + (cx - x) * .5, -1, 1))
                a = np.maximum(a, lit)
    return np.repeat(np.clip(a, 0, 1)[..., None], 3, 2)


if R.get("mail"):                                 # Pratap as on his poster: a steel cuirass with the sun of Mewar, over mail
    M["mail"] = mat("mail", texture("mail", rings()))
    M["cuirass"] = mat("cuirass", bpy.data.images.load(os.path.join(HERE_ART, "cuirass.png")))
    bpy.data.images["cuirass.png"].name = "cuirass"; bpy.data.images["cuirass"].pack()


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
    fc = [tuple(color(p.center, p.normal)) for p in me.polygons] if callable(color) and color.__name__ != "skin_color" else None
    TRIM = tuple(R["trim"])
    owner = {}
    if fc:
        for p in me.polygons:
            for i in p.loop_indices:
                owner[i] = p.index
    for l in me.loops:
        v = me.vertices[l.vertex_index]
        c = tuple(color(v.co, v.normal) if callable(color) else color)
        if fc:                                    # trim starts and ends on a face edge: no smears
            f = fc[owner[l.index]]
            c = f if TRIM in (f, c) else c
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
cut(body, lambda c, ws: (c.z > neck.z - .042 and (c.z > neck.z + .035 or abs(c.x) < .083)) or all(sum(w for b, w in q.items() if any(h in b for h in HANDS)) > .35 for q in ws))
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
    if R["face"] == "none":
        return 0.0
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
    if R["head"] == "odhni" and (c.z > lip_top + .098 - 1.1 * max(0, abs(c.x) - .035) or (c.y > -.075 and c.z > lip_top + .01 and abs(c.x) > .05) or c.y > -.02 and c.z > lip_top - .05):
        return (.030, .020, .016)
    if c.z > lip_top + .035 and c.y > -.028 and not (abs(c.x) > .076 and c.z < lip_top + .075 and c.y < .002):
        return (.05, .036, .03)                                          # short hair under the headgear
    b = beard(c) * (0.88 if full else (0.45 if abs(c.x) > .056 else 0.20))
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
SH = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "src", os.path.basename(src).split(".")[0] + "_shell.npz"))
bpy.data.objects.remove(garment)
co_, F_, names_ = SH["co"].astype(np.float64), SH["faces"], [str(x) for x in SH["names"]]
part_w = np.zeros((len(co_), 2))                              # hands, feet
for k in range(4):
    for q, keys in enumerate((HANDS, ("Foot", "Toe"))):
        hit_ = np.array([any(h in n for h in keys) for n in names_])[SH["wi"][:, k]]
        part_w[:, q] += SH["wv"][:, k] * hit_
nbr = [set() for _ in co_]
for f in F_:
    for a, b in zip(f, np.roll(f, 1)):
        if a != b: nbr[a].add(b); nbr[b].add(a)
ctr = co_[F_].mean(1)
use = (part_w[F_][:, :, 0].max(1) < .5) & (part_w[F_][:, :, 1].max(1) < .5) & (ctr[:, 2] > knee.z - .27) & ~((ctr[:, 2] > neck.z - .062) & (np.abs(ctr[:, 0]) < .125)) & (ctr[:, 2] < neck.z + .12)
use &= (ctr[:, 2] > hem_w - .12) | (ctr[:, 2] < knee.z + .085)         # the skirt hides the thighs
ids = np.unique(F_[use]); inside = np.zeros(len(co_), bool); inside[ids] = True
C = co_.copy()
E_ = [(i, np.fromiter(nbr[i], int)) for i in ids]
for _ in range(14):                                            # cloth bridges the hollows of the body
    D = C.copy()
    for i, nb in E_: D[i] = .45 * C[i] + .55 * C[nb].mean(0)
    C = D
nrm = np.zeros_like(C)
for f in F_:
    n_ = np.cross(C[f[2]] - C[f[0]], C[f[3 if f[3] != f[2] else 1]] - C[f[1]]) if f[3] != f[2] else np.cross(C[f[1]] - C[f[0]], C[f[2]] - C[f[0]])
    for v in set(f): nrm[v] += n_
nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
shrunk = np.maximum(0, ((co_ - C) * nrm).sum(1))               # never let the body through
arm_ = np.abs(co_[:, 0]) > .22
ax_ = np.abs(co_[:, 0])
eb = abs(bone("LeftForeArm").x)
fold = np.where(arm_, .0055 * np.sin(ax_ * 95 + co_[:, 1] * 22) * (.35 + np.exp(-((ax_ - eb) / .07) ** 2)), .004 * np.sin(co_[:, 2] * 46 + co_[:, 0] * 21) * (co_[:, 2] > hem_w))
legs_ = co_[:, 2] < hem_w - .05
C = C + nrm * (shrunk + np.where(legs_, .010 + .010 * np.clip((knee.z + .1 - co_[:, 2]) / .2, 0, 1), np.where(arm_, .015, .017)) + fold)[:, None]
lk = {int(v): k for k, v in enumerate(ids)}
garment = new("coat", [tuple(C[i]) for i in ids], [tuple(dict.fromkeys(lk[int(v)] for v in f)) for f in F_[use]]); recalc(garment)
WM = np.zeros((len(co_), len(names_)))
for q in range(4): np.add.at(WM, (np.arange(len(co_)), SH["wi"][:, q]), SH["wv"][:, q])
WM /= WM.sum(1, keepdims=True) + 1e-9
soft = np.exp(-((np.abs(co_[:, 0]) - .19) / .10) ** 2) * (co_[:, 2] > neck.z - .30)          # a sleeve set into a shoulder, not a hinge
for _ in range(16):
    N_ = WM.copy()
    for i, nb in E_:
        if soft[i] > .05: N_[i] = WM[i] * (1 - .8 * soft[i]) + WM[nb].mean(0) * .8 * soft[i]
    WM = N_
for k, i in enumerate(ids):
    top_ = np.argsort(-WM[i])[:4]
    for q in top_:
        if WM[i, q] > .01:
            (garment.vertex_groups.get(names_[q]) or garment.vertex_groups.new(name=names_[q])).add([k], float(WM[i, q] / WM[i, top_].sum()), "REPLACE")
skin(garment)
decimate(garment, min(1, R["keep"] * .95))
# its open edge at the neck becomes one clean oval
bm = bmesh.new(); bm.from_mesh(garment.data)
def collar(a):
    return Vector((neck.x + math.cos(a) * .112, neck.y - .016 + math.sin(a) * .096, neck.z - .030 + math.sin(a) * .036))
rim = [v for v in bm.verts if v.link_faces and any(e.is_boundary for e in v.link_edges) and v.co.z > neck.z - .16 and abs(v.co.x) < .24]
for v in rim:
    v.co = collar(math.atan2(v.co.y - neck.y + .016, v.co.x - neck.x))
for _ in range(2):                                     # let the cloth next to it follow
    near_ = {o_ for v in rim for e in v.link_edges for o_ in (e.other_vert(v),)} - set(rim)
    for v in near_:
        m_ = sum((e.other_vert(v).co for e in v.link_edges), Vector()) / len(v.link_edges)
        v.co = v.co.lerp(m_, .45)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(garment.data); bm.free()
if R["brocade"]:
    a = brocade()
    M["brocade"] = mat("brocade", texture("brocade", a))
CLOTH = "brocade" if R["brocade"] else "cloth"


def coat_color(c, n):
    if c.z < hips.z - .04 and abs(c.x) < .35:
        return R["pants"]
    if abs(c.x) > abs(bone("LeftHand").x) - .045:                       # cuffs
        return R["trim"]
    return R["robe"]


wz, bz = hips.z + .115, knee.z - .085 + R.get("skirt", 0)                 # the skirt's waist and hem (cut below)
UNDER = -32                                                              # painted.gdshader looks for this


def uv_body(c):
    u, v = (c.x * 4.2, c.z * 4.2) if abs(c.x) < .2 else (c.y * 4.2 + c.x, c.z * 4.2)
    # what the skirt covers is marked with whole turns of the cloth's weave: the game keeps it behind the skirt
    return (u + UNDER, v) if abs(c.x) < .35 and bz + .012 < c.z < wz - .012 else (u, v)


me = garment.data
gw = {v.index: {garment.vertex_groups[g.group].name: g.weight for g in v.groups} for v in me.vertices}
kd = {tuple(round(x, 5) for x in v.co): gw[v.index] for v in me.vertices}
finish(garment, CLOTH, coat_color, lambda c: kd[tuple(round(x, 5) for x in c)], uv_body)
if R.get("mail"):                                                        # mail instead of cloth above the waist and on the arms
    garment.data.materials.append(M["mail"]); ca = garment.data.color_attributes["Col"]
    for p in garment.data.polygons:
        if coat_color(p.center, p.normal) == R["robe"]:
            p.material_index = 1
            for l in p.loop_indices: ca.data[l].color = (.62, .62, .66, 1)
parts.append(garment)

decimate(shoes, .16)
shoes_w = {tuple(round(x, 5) for x in v.co): {shoes.vertex_groups[g.group].name: g.weight for g in v.groups} for v in shoes.data.vertices}
finish(shoes, "cloth", R["boots"], lambda c: shoes_w[tuple(round(x, 5) for x in c)])
parts.append(shoes)
for s in ("Left", "Right"):                                                  # boot shafts / puttees
    k, f = bone(s + "Leg"), bone(s + "Foot")
    pts = [k.lerp(f, t) for t in (.36, .44, .56, .72, .86, .97)]
    o = tube("shaft", pts, lambda t: .083 - .024 * t, 14)
    finish(o, "cloth", lambda c, n, kz=pts[0].z: R["trim"] if c.z > kz - .012 else R.get("shaft", R["boots"]), lambda c, s=s: {s + "Leg": 1.0})
    parts.append(o)

# ---------------------------------------------------------------- skirt of the jama: pleated, flared, bordered hem
rows, seg = 9, 56
vs, fs = [], []
for i in range(rows + 1):
    t = i / rows
    t2 = t if i < rows - 1 else t
    r = .158 + (.185 if R.get('skirt', 0) > -.2 else .215) * t ** .85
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
parts_stand, parts_ride = [sk], []
if recipe in ("pratap", "harawal"):
    # in the saddle the skirt parts: one flap over each thigh, one behind
    for s, sg in (("Left", 1), ("Right", -1)):
        hp_, kn_ = bone(s + "UpLeg"), bone(s + "Leg"); nr, na = 10, 13; vs, fs = [], []
        for i in range(nr + 1):
            t = i / nr; c = hp_.lerp(kn_, -.10 + 1.06 * t)
            for k in range(na):
                a = math.radians(-118 + 236 * k / (na - 1))              # 0 = outside, + = front
                r = (.128 - .012 * t + .030 * t * t) * (1 + .055 * t * math.sin(a * 7)) * (1 + .10 * abs(math.sin(a)))
                vs.append((c.x + sg * (math.cos(a) * r * (.86 + .1 * t) + .004), c.y - math.sin(a) * r * 1.05, c.z))
        for i in range(nr):
            for k in range(na - 1):
                a = i * na + k; fs.append((a, a + 1, a + na + 1, a + na))
        o = new("flap", vs, fs); recalc(o)
        zt, zb_ = hp_.lerp(kn_, -.10).z, hp_.lerp(kn_, .96).z
        finish(o, CLOTH, lambda c, n, zb_=zb_, h_=(zt - zb_) / nr: R["trim"] if c.z < zb_ + h_ else tuple(x * (.80 + .3 * (c.z - zb_) / .5) for x in R["robe"]),
               lambda c, s=s, zt=zt: {"Hips": max(0, 1 - (zt - c.z) / .10), s + "UpLeg": min(1, (zt - c.z) / .10)}, lambda c: (math.atan2(c.x, -c.y) * 1.3, c.z * 4.2))
        parts_ride.append(o)
    nr, na = 9, 17; vs, fs = [], []                                    # the tail of the coat lies on the saddle and the horse's back
    for i in range(nr + 1):
        t = i / nr
        for k in range(na):
            a = math.radians(-100 + 200 * k / (na - 1)); r = .165 + .10 * t
            vs.append((hips.x + math.sin(a) * r * (1.1 + .5 * t), hips.y + .012 + math.cos(a) * r * .86 + .10 * t ** 1.5, wz - .02 - .27 * t - .05 * t * abs(math.sin(a)) + .010 * t * math.sin(a * 9)))
    for i in range(nr):
        for k in range(na - 1):
            a = i * na + k; fs.append((a, a + 1, a + na + 1, a + na))
    o = new("coat_tail", vs, fs); recalc(o)
    finish(o, CLOTH, lambda c, n: tuple(x * .9 for x in R["robe"]), lambda c: {"Hips": 1.0}, lambda c: (c.x * 4.2, c.y * 4.2 + c.z))
    ca = o.data.color_attributes["Col"]
    for p in o.data.polygons:                                           # border along the free edge
        if p.index // (na - 1) == nr - 1:
            for l_ in p.loop_indices: ca.data[l_].color = (*R["trim"], 1)
    parts_ride.append(o)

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
    parts_stand.append(o)

# ---------------------------------------------------------------- scarf over the neckline
for j in range(2):
    pts = [(neck.x + math.cos(a) * (.098 - .012 * j), neck.y - .020 + math.sin(a) * (.086 - .008 * j), neck.z - .004 + .019 * j + math.sin(a) * .034 + .005 * math.sin(a * 5 + j)) for a in np.linspace(0, 2 * math.pi, 25)]
    o = tube("stock%d" % j, pts, .015, 7)
    finish(o, "cloth", tuple(x * (1 - .14 * j) for x in (R["sash"] if recipe == "pratap" else R["trim"])), lambda c: {"Neck": .7, "Spine1": .3})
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
        Y0 = V[..., 1].copy()
        for _ in range(10):                                                   # smooth away shirt folds
            y = V[..., 1].copy(); p = np.pad(y, 1, mode="edge")
            V[..., 1] = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
        V[..., 1] = np.minimum(V[..., 1], Y0 + .002) if side < 0 else np.maximum(V[..., 1], Y0 - .002)
        rimA = np.array(rim).reshape(nv + 1, nu + 1)
        V[..., 1] += side * (.023 + .006 * (rimA > .85))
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
        if R.get("mail") and side < 0:                                   # the sun and the gold border are in the picture
            col = (1, 1, 1)
        finish(o, "cuirass" if col == (1, 1, 1) else "metal", col, lambda c: {"Spine": max(0, min(1, (1.52 - c.z) / .12)), "Spine1": 1 - max(0, min(1, (1.52 - c.z) / .12))},
               (lambda c: (.5 + .485 * c.x / (hw * (1 - .16 * max(0, (c.z - cz) / hh))), .5 + .485 * (c.z - cz) / hh)) if col == (1, 1, 1) else None)
        parts.append(o)
    big_ = 1.16 if R.get("mail") else 1
    plate(-1, .132 * big_, .150 * big_, "breast"); plate(1, .135 * big_, .155 * big_, "back")
    # boss: a small sun on the chest
    hit = tree.ray_cast(Vector((0, -.6, cz + .01)), Vector((0, 1, 0)))
    vs, fs = [(0, hit[0].y - .047, cz + .01)], []
    for k in range(24):
        a = 2 * math.pi * k / 24; r = .046 if k % 2 == 0 else .029
        vs.append((math.sin(a) * r, hit[0].y - .031, cz + .01 + math.cos(a) * r))
        fs.append((0, 1 + k, 1 + (k + 1) % 24))
    o = new("sun", vs, fs); recalc(o)
    if not R.get("mail"): finish(o, "metal", GOLD, lambda c: {"Spine": .5, "Spine1": .5}); parts.append(o)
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
elif R["head"] == "odhni":
    # a long veil laid over the hair: open at the face, down over the shoulders to the back of the waist
    sk_ = [v.co for v in body.data.vertices if v.co.z > lip_top + .06]
    top_, y0_, y1_, rx_ = max(c.z for c in sk_), min(c.y for c in sk_), max(c.y for c in sk_), max(abs(c.x) for c in sk_) + .012
    cy_, ry_ = (y0_ + y1_) / 2 + .012, (y1_ - y0_) / 2 + .014
    vs, fs, n, m = [], [], 13, 19
    zc = lip_top + .02                                       # level with the cheeks: from here it falls
    for i in range(n + 1):
        t = i / n                                            # 0 = the crown, 1 = its hem
        for k in range(m):
            u = k / (m - 1) * 2 - 1; q = min(1, t / .5); g = max(0, (t - .5) / .5)
            half = 180 - 74 * min(1, q * 1.5) ** .8 + 4 * g   # open in front, from the hairline down
            a = math.radians(half * u); fold = .011 * g * math.sin(u * 21) + .003 * q * math.sin(u * 33 + t * 9)
            r = math.sin(q * math.pi / 2) ** .85; z = zc + (top_ + .012 - zc) * math.cos(q * math.pi / 2) ** .8 - .56 * g
            over = .165 * math.sin(min(1, g * 3.0) * math.pi / 2) * abs(math.sin(a))          # out over the shoulders
            x = math.sin(a) * (rx_ * r + over + .035 * g); y_ = math.cos(a) * (ry_ * r + .050 * g) + .045 * g * (1 - abs(u))
            vs.append((x + fold, cy_ + y_ + fold, z))
    for i in range(n):
        for k in range(m - 1):
            a = i * m + k; fs.append((a, a + 1, a + m + 1, a + m))
    o = new("odhni", vs, fs); recalc(o)
    zt = zc - .02
    edge = {tuple(round(x, 5) for x in v.co) for v in o.data.vertices if v.index % m in (0, m - 1) or v.index // m == n}
    finish(o, "cloth", lambda c, nn: R["trim"] if tuple(round(x, 5) for x in c) in edge else tuple(x * (.86 + .2 * max(0, nn.z)) for x in R["turban"]),
           lambda c: {"Head": max(0, min(1, 1 - (zt - c.z) / .10)), "Spine1": min(1, max(0, (zt - c.z) / .10))}, lambda c: (math.atan2(c.x, -c.y) * 1.3, c.z * 4.2)); parts.append(o)
    o = tube("tika", [(0, y0_ - .004, lip_top + .105), (0, y0_ - .006, lip_top + .088)], .0055, 6); finish(o, "metal", GOLD, lambda c: {"Head": 1.0}); parts.append(o)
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

# ---------------------------------------------------------------- moustache and beard: small locks of strand cards
himg = bpy.data.images.load(HAIRTEX); himg.name = "hair_strands"; himg.pack()
M["hair_face"] = mat("hair_face", himg)
_nt = M["hair_face"].node_tree
_nt.links.new(next(n for n in _nt.nodes if n.type == "TEX_IMAGE").outputs[1], _nt.nodes["Principled BSDF"].inputs["Alpha"])
from mathutils.bvhtree import BVHTree as _B
_bm = bmesh.new(); _bm.from_mesh(body.data); face_tree = _B.FromBMesh(_bm)


def lock(pts, wide, out_, tint, root=.75):
    """pts root to tip; the strip faces out_."""
    vs, fs, n = [], [], len(pts); col = rnd.randrange(4)
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(out_).normalized(); o_ = a.cross(t); r = wide * (1 - .35 * (i / (n - 1)) ** 2)
        vs += [p - a * r, p + o_ * r * .35, p + a * r]
    for i in range(n - 1):
        fs += [(i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3) for k in (0, 1)]
    me = bpy.data.meshes.new("lock"); me.from_pydata([tuple(v) for v in vs], [], fs); me.update()
    o = bpy.data.objects.new("lock", me); bpy.context.scene.collection.objects.link(o)
    lut = {tuple(round(x, 5) for x in v.co): ((col + .08 + .42 * (v.index % 3)) / 4, 1 - (v.index // 3) / (n - 1) * .93) for v in me.vertices}
    finish(o, "hair_face", tuple(x * tint for x in R.get("beard", (.062, .045, .036))), lambda c: {"Head": 1.0}, lambda c: lut[tuple(round(x, 5) for x in c)])
    parts.append(o)


def on_face(x, z, lift):
    h = face_tree.ray_cast(Vector((x, -.6, z)), Vector((0, 1, 0)))
    return Vector((x, (h[0].y if h[0] else lip_y) - lift, z))


for sg in (-1, 1) if R["face"] != "none" else ():               # swept out and up at the ends, combed from the middle
    for row in range(2 if recipe == "pratap" else 3):
        for i in range(6):
            x0 = .003 + .0052 * i; z0 = lip_top + .0125 - .0022 * row - .010 * (i / 6) ** 1.5
            L = (.034 if i > 1 else .026) + .004 * row
            pts = []
            for k in range(6):
                s_ = k / 5; x = x0 + L * s_
                e = max(0, x - .036)
                pts.append(on_face(sg * min(x, .050), z0 - .0105 * math.sin(min(1, x / .046) * math.pi * .62) + (e * 1.15 if recipe in ("pratap", "bahlol", "kiladar", "salar", "abdulla", "faujdar", "harawal") else e * .25), .0035 + .0022 * row + .003 * s_))
                pts[-1].x = sg * x
            lock(pts, .0050 if recipe == "pratap" else .0060, Vector((sg * .25, -1, .15)), rnd.uniform(.75, 1.35))
if full:                                                       # rows from ear to ear along the jaw, combed down
    for row in range(4):
        for i in range(25):
            u = i / 24 * 2 - 1 + rnd.uniform(-.02, .02)
            x = u * (.066 - .004 * row); side = abs(u)
            z = lip_top - .040 + .010 * row + .052 * side ** 2.2 + (.012 * row * side)
            if side < .42 and row > 1: continue                 # keep the mouth clear
            d = Vector((u, -(1.05 - side * .75), 0)).normalized()
            o0 = Vector((0, .02, z)) + d * .4
            h = face_tree.ray_cast(o0, -d)
            if h[0] is None: continue
            p0 = h[0] + d * .002; L = (.050 - .026 * side) * rnd.uniform(.85, 1.15)
            pts = [p0 + d * (.004 + .009 * math.sin(k / 4 * 2.2)) + Vector((-u * .012 * (k / 4) ** 2, -.004 * k / 4, -L * k / 4)) for k in range(5)]
            lock(pts, .0095, d, rnd.uniform(.7, 1.2))
_bm.free()

# ---------------------------------------------------------------- dhal
# "gilt" is the Kiladar's: green lacquer, a gold sun, six bosses. The game can show either on Pratap's arm.
GREEN = (0.018, 0.120, 0.085)
def dhal(style):
    got = []
    c = (bone("LeftForeArm") + bone("LeftHand")) * .5 + Vector((.075, -.01, 0))
    vs, fs = [], []
    P = [(.0, .078), (.028, .074), (.034, .060), (.10, .050), (.165, .030), (.198, .010), (.205, .010), (.215, .0), (.205, -.006), (.10, .036), (0, .046)]
    sg = 28
    if style == "gilt":
        P = [(.0, .092), (.014, .088), (.026, .070), (.040, .062), (.046, .062), (.060, .0595), (.076, .056), (.092, .0525), (.108, .0485), (.124, .0435), (.140, .039),
             (.150, .037), (.168, .030), (.188, .019), (.192, .022), (.212, .016), (.222, .004), (.212, -.004), (.10, .036), (0, .046)]
        sg = 40
    if style == "steel":                                # broader and deeper: a man can stand behind it
        P = [(.0, .118), (.016, .113), (.030, .092), (.052, .084), (.090, .078), (.130, .068), (.168, .055), (.200, .040), (.228, .024), (.240, .020), (.258, .012), (.266, .0), (.254, -.006), (.12, .050), (0, .062)]
        sg = 40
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
        if style == "gilt":
            return GOLD if r > .189 or r < .047 else GREEN
        if style == "steel":                            # watered steel, its rings of light and dark, a brass rim
            k = .5 + .5 * math.sin(r * 150 + 2.2 * math.sin(math.atan2(p.z - c.z, p.y - c.y) * 5))
            return (0.62, 0.42, 0.16) if r > .238 or r < .034 else tuple(x * (.72 + .5 * k) for x in (0.40, 0.43, 0.48))
        return R["trim"] if r > .194 or r < .032 else tuple(x * (1.25 if .09 < r < .11 else 1) for x in R["shield"])
    finish(o, "metal", dcol, lambda c: {"LeftForeArm": 1.0}); got.append(o)
    if style == "gilt":                                # a gold sun: ten rays laid on the face, each narrowing to a point
        rs, hs = [p[0] for p in P[:14]], [p[1] for p in P[:14]]
        for k in range(10):
            a = 2 * math.pi * (k + .5) / 10; vs, fs = [], []
            for i in range(7):
                r = .040 + (.160 - .040) * i / 6; w = .0135 * (1 - (i / 6) ** 1.3) + .0004
                x = c.x + float(np.interp(r, rs, hs)) + .0022
                for q in (-w, w):
                    vs.append((x, c.y + math.cos(a) * r - math.sin(a) * q, c.z + math.sin(a) * r + math.cos(a) * q))
            for i in range(6): fs.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
            o = new("ray", vs, fs); recalc(o)
            if o.data.polygons[0].normal.x < 0: o.data.flip_normals()
            finish(o, "metal", GOLD, lambda c: {"LeftForeArm": 1.0}); got.append(o)
    if style == "steel":                                # a crescent let into it above the boss
        vs, fs = [], []
        rs, hs = [p[0] for p in P[:12]], [p[1] for p in P[:12]]
        for i in range(15):
            a = math.radians(-68 + 136 * i / 14); w = .030 * math.cos(math.radians(-68 + 136 * i / 14) * 1.30) ** .7 if i not in (0, 14) else .001
            for q in (.150 - w * .5, .150 + w * .5):
                x = c.x + float(np.interp(q, rs, hs)) + .003
                vs.append((x, c.y + math.sin(a) * q, c.z + math.cos(a) * q))
        for i in range(14): fs.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
        o = new("moon", vs, fs); recalc(o)
        if o.data.polygons[0].normal.x < 0: o.data.flip_normals()
        finish(o, "metal", (0.62, 0.42, 0.16), lambda c: {"LeftForeArm": 1.0}); got.append(o)
    nb, br, bh = (6, .170, .030) if style == "gilt" else ((8, .200, .040) if style == "steel" else (4, .115, .046))
    for k in range(nb):
        a = math.radians(45 + 360 / nb * k)
        o = lathe("boss", (0, 0, 0), [(.019, 0), (.016, .010), (.0, .016)], 10)
        o.data.transform(Matrix.Translation((c.x + bh, c.y + math.cos(a) * br, c.z + math.sin(a) * br)) @ Matrix.Rotation(math.radians(90), 4, "Y"))
        finish(o, "metal", GOLD if style == "gilt" else ((0.62, 0.42, 0.16) if style == "steel" else R["trim"]), lambda c: {"LeftForeArm": 1.0}); got.append(o)
    return got


# arms are meshes of their own, so the game can hide, trace, drop or swap them
arms = {}
if R.get("unarmed"):                                  # what they carry away: a bundle on her head, a sack on his shoulder. The game hides either.
    if recipe == "stri":
        o = lathe("bundle", (hc.x, cy_ + .004, top_ + .020), [(.05, 0), (.17, .035), (.215, .11), (.20, .19), (.12, .235), (.04, .25), (.055, .285), (0, .30)], 18, 1.0, .92)
        for v in o.data.vertices: v.co += v.normal * .010 * math.sin(v.co.x * 41 + v.co.z * 23)
        finish(o, "cloth", lambda c, n: tuple(x * (.8 + .25 * n.z) for x in ((0.10, 0.13, 0.24) if c.z > top_ + .245 else (0.30, 0.31, 0.36))), lambda c: {"Head": 1.0}); arms["_load_Head"] = [o]
        o = tube("pad", [(hc.x + math.cos(a) * .070, cy_ + .004 + math.sin(a) * .070, top_ + .022) for a in np.linspace(0, 6.2832, 15)], .024, 7); finish(o, "cloth", R["robe"], lambda c: {"Head": 1.0}); arms["_load_Head"].append(o)
    else:
        sh = bone("LeftArm"); q0 = Vector((sh.x - .015, sh.y + .030, sh.z + .155))
        o = lathe("sack", (0, 0, 0), [(0, -.30), (.09, -.28), (.145, -.18), (.155, 0), (.14, .17), (.085, .27), (.035, .30), (.06, .345), (0, .35)], 16)
        for v in o.data.vertices:
            v.co += v.normal * .010 * math.sin(v.co.z * 27 + v.co.x * 19)
        o.data.transform(Matrix.Translation(q0) @ Matrix.Rotation(math.radians(82), 4, "X"))
        for v in o.data.vertices: v.co.z -= .55 * (v.co.y - q0.y) ** 2
        finish(o, "cloth", lambda c, n: tuple(x * (.8 + .25 * n.z) for x in (0.42, 0.33, 0.20)), lambda c: {"Spine1": 1.0}); arms["_load_Spine1"] = [o]
if R["shield"]:
    if recipe in ("pratap", "kiladar", "salar", "faujdar"):
        arms["_shield_LeftForeArm"] = dhal({"kiladar": "gilt", "faujdar": "steel"}.get(recipe, "plain"))
    else:
        parts += dhal("plain")
if recipe == "pratap":
    arms["_gilt_LeftForeArm"] = dhal("gilt")
    arms["_steel_LeftForeArm"] = dhal("steel")

# ---------------------------------------------------------------- cloak: hangs from the shoulders, moved by the shader (UV.y = distance down)
if R["cloak"]:
    vs, fs, uvs = [], [], []
    nu, nv = 22, 16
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

    finish(o, "cloak", R["cloak"], lambda c: {"Spine1": 1.0}, lambda c: lut[tuple(round(x, 5) for x in c)]); parts.append(o)
    ca = o.data.color_attributes["Col"]
    for p in o.data.polygons:                          # gold border, one face wide, and folds that hold their shade
        i, j = divmod(p.index, nu)
        for l in p.loop_indices:
            u = o.data.vertices[o.data.loops[l].vertex_index].co.x
            k = .74 + .26 * math.cos(lut[tuple(round(x, 5) for x in o.data.vertices[o.data.loops[l].vertex_index].co)][0] * 22)
            ca.data[l].color = (*[x * k for x in (R["trim"] if i == nv - 1 or j in (0, nu - 1) else R["cloak"])], 1)
    for sg in (-1, 1):
        o = lathe("clasp", (sg * .150, -.035, top - .045), [(0, -.018), (.018, -.012), (.022, 0), (.018, .012), (0, .018)], 10)
        finish(o, "metal", GOLD, lambda c: {"Spine1": 1.0}); parts.append(o)

# ---------------------------------------------------------------- a quiver over the shoulder, armlets
if R.get("quiver"):
    a_, b_ = bone("Spine1") + Vector((.10, .205, -.13)), bone("Spine1") + Vector((-.085, .215, .235))
    d_ = (b_ - a_).normalized()
    lth = (0.115, 0.055, 0.030)
    o = tube("quiver", [a_ - d_ * .008, a_, a_.lerp(b_, .33), a_.lerp(b_, .66), b_, b_ + d_ * .004], lambda t: .036 + .012 * t, 10)
    finish(o, "cloth", lambda c, n: (0.42, 0.06, 0.04) if (c - a_).dot(d_) > (b_ - a_).length - .035 else lth, lambda c: {"Spine1": 1.0}); parts.append(o)
    for k in range(7):                                 # arrows: shafts, and three grey vanes each
        an = k * 2.4; e = d_.orthogonal().normalized(); g_ = d_.cross(e)
        p0 = b_ - d_ * .03 + (e * math.cos(an) + g_ * math.sin(an)) * (.026 if k else 0)
        q0 = p0 + d_ * (.125 + .02 * (k % 3)) + (p0 - b_) * .25
        o = tube("shaft", [p0, q0], .0032, 4); finish(o, "cloth", (0.45, 0.33, 0.18), lambda c: {"Spine1": 1.0}); parts.append(o)
        ax_ = (q0 - p0).normalized(); vs, fs = [], []
        for j in range(3):
            r_ = Matrix.Rotation(j * 2.094 + k, 3, ax_) @ ax_.orthogonal().normalized(); m_ = len(vs)
            vs += [q0 - ax_ * .062, q0 - ax_ * .052 + r_ * .013, q0 - ax_ * .012 + r_ * .015, q0 - ax_ * .004]
            fs.append((m_, m_ + 1, m_ + 2, m_ + 3)); fs.append((m_ + 3, m_ + 2, m_ + 1, m_))
        o = new("vane", vs, fs); finish(o, "cloth", (0.50, 0.47, 0.42) if k % 3 else (0.42, 0.06, 0.04), lambda c: {"Spine1": 1.0}); parts.append(o)
    from mathutils.bvhtree import BVHTree as _BT       # the strap lies on the chest, over shoulder and under arm
    V_, F_ = [], []
    for o in parts:
        if o.data.materials[0].name == "cloth":
            n0 = len(V_); V_ += [v.co.copy() for v in o.data.vertices]; F_ += [tuple(n0 + i for i in p.vertices) for p in o.data.polygons]
    chest = _BT.FromPolygons(V_, F_); sp = bone("Spine1"); ch = []
    for k in range(12):
        t = k / 11; x = -.092 + .200 * t; z = sp.z + .128 - .235 * t
        h = chest.ray_cast(Vector((x, -.6, z)), Vector((0, 1, 0)))
        if h[0] is not None and h[0].y < .06: ch.append(h[0] + Vector((0, -.007, 0)))
    o = tube("strap", ch, .0085, 6, 1.0); finish(o, "cloth", lth, lambda c: {"Spine1": 1.0}); parts.append(o)
if R.get("armlets"):
    for s in ("Left", "Right"):
        a, b = bone(s + "Arm"), bone(s + "ForeArm")
        for t0 in (.62, .70):
            pts = [a.lerp(b, t0 + d) for d in (-.018, 0, .018)]
            o = tube("armlet", pts, lambda t: .066 + .005 * math.sin(t * math.pi), 14)
            finish(o, "metal", R["armlets"], lambda c, s=s: {s + "Arm": 1.0}); parts.append(o)

# ---------------------------------------------------------------- swords
old = part("_weapon_RightHand")
b = rig.data.bones["RightHand"]
wv = [v.co.copy() for v in old.data.vertices]
grip = rig.matrix_world @ b.tail_local
far = max(wv, key=lambda v: (v - grip).length)
ax = (far - grip).normalized()
flat = ax.cross(Vector((0, 1, 0))).normalized()
cv = flat.cross(ax).normalized()
def gurz():
    """Abdullah Khan's mace: a dark steel shaft and a head of eight flanges, bronze at every joint."""
    got = []
    def add(o, col): finish(o, "metal", col, lambda c: {"RightHand": 1.0}); got.append(o)
    at = lambda t: grip + ax * t
    IRON = (.34, .34, .37)
    add(tube("shaft", [at(t) for t in (-.10, .0, .10, .30, .48, .60)], lambda t: .0135 + .0015 * t, 9), IRON)
    add(tube("grip", [at(t) for t in (-.080, -.03, .03, .085)], lambda t: .0165 + .0035 * math.sin(t * math.pi), 9), (.13, .035, .030))
    for t, r in ((-.092, .023), (.092, .023), (.30, .019), (.505, .027)):
        add(tube("ring", [at(t - .010), at(t), at(t + .010)], lambda k, r=r: r * (.80 + .20 * math.sin(k * math.pi)), 12), BRONZE)
    add(tube("pommel", [at(-.128), at(-.116), at(-.104), at(-.094)], lambda k: .010 + .017 * math.sin(k * math.pi * .8), 12), BRONZE)
    add(tube("core", [at(t) for t in (.505, .54, .60, .66, .695)], lambda k: .020 + .016 * math.sin(k * math.pi), 12), IRON)
    P = [(.512, .024), (.540, .050), (.575, .073), (.610, .080), (.645, .070), (.675, .046), (.692, .022)]
    vs, fs = [], []
    for k in range(8):                                 # the flanges
        a = 2 * math.pi * k / 8
        d, e = cv * math.cos(a) + flat * math.sin(a), flat * math.cos(a) - cv * math.sin(a)
        m = len(vs)
        for t, r in P:
            vs += [at(t) + d * .012 + e * .0060, at(t) + d * r + e * .0022, at(t) + d * r - e * .0022, at(t) + d * .012 - e * .0060]
        for i in range(len(P) - 1):
            for q in range(4):
                fs.append((m + i * 4 + q, m + i * 4 + (q + 1) % 4, m + (i + 1) * 4 + (q + 1) % 4, m + (i + 1) * 4 + q))
        fs += [(m, m + 1, m + 2, m + 3), tuple(m + (len(P) - 1) * 4 + q for q in (3, 2, 1, 0))]
    o = new("flanges", vs, fs); recalc(o)
    add(o, lambda p, n: BRONZE if (p - grip - ax * (p - grip).dot(ax)).length > .058 else (.46, .46, .49))
    for p in o.data.polygons: p.use_smooth = False
    add(tube("finial", [at(.690), at(.704), at(.722), at(.748)], lambda k: .020 * (1 - k) ** .7 + .002, 10), BRONZE)
    return got


def tabar():
    """The vanguard commander's saddle axe: a long steel shaft, a broad crescent of blade let in with gold, a beak behind it."""
    got = []
    def add(o, col): finish(o, "metal", col, lambda c: {"RightHand": 1.0}); got.append(o)
    at = lambda t, u=0.0: grip + ax * t + cv * u
    IRON, BLADE = (.30, .30, .34), (.74, .75, .79)
    add(tube("shaft", [at(t) for t in (-.12, .0, .10, .30, .52, .76)], lambda t: .0135, 9), IRON)
    add(tube("grip", [at(t) for t in (-.095, -.03, .03, .095)], lambda t: .0165 + .0035 * math.sin(t * math.pi), 9), (.06, .045, .05))
    for t, r in ((-.112, .021), (.103, .021), (.33, .018), (.555, .024), (.735, .024)):
        add(tube("ring", [at(t - .010), at(t), at(t + .010)], lambda k, r=r: r * (.80 + .20 * math.sin(k * math.pi)), 12), GOLD)
    add(tube("tip", [at(.76), at(.785), at(.84)], lambda k: .0165 * (1 - k) ** .7 + .002, 10), GOLD)
    N = 20; vs, fs = [], []                            # the blade: narrow at the shaft, a long curved edge
    for i in range(N + 1):
        f = i / N; s_ = f * 2 - 1                      # from its lower horn to its upper
        root = (.645 + .070 * s_, -.012); e = 1 - abs(s_) ** 2.2
        edge = (.655 + .185 * s_ + .010 * s_ * s_, -(.085 + .088 * max(0, 1 - s_ * s_) ** .62))
        for k, th in ((0, .0085), (.55, .0050), (1, .0006)):
            t = root[0] + (edge[0] - root[0]) * k ** (.8 + .5 * e); u = root[1] + (edge[1] - root[1]) * k
            vs += [at(t, u) + flat * th, at(t, u) - flat * th]
    for i in range(N):
        for k in range(2):
            a = i * 6 + k * 2; b_ = a + 6
            fs += [(a, a + 2, b_ + 2, b_), (a + 1, b_ + 1, b_ + 3, a + 3)]
        a = i * 6; fs.append((a + 4, a + 5, a + 11, a + 10)); fs.append((a, a + 6, a + 7, a + 1))
    fs += [(0, 1, 3, 2), (2, 3, 5, 4), tuple(N * 6 + q for q in (0, 2, 3, 1)), tuple(N * 6 + q for q in (2, 4, 5, 3))]
    o = new("crescent", vs, fs); recalc(o)
    def gild(p, n):
        d = p - grip; u = -d.dot(cv); t = d.dot(ax)
        return GOLD if u < .040 or abs(math.hypot((t - .655) * .75, u) - .078) < .009 else BLADE
    add(o, gild)
    for p in o.data.polygons: p.use_smooth = False
    add(tube("beak", [at(.645, .010), at(.648, .050), at(.640, .092), at(.622, .128)], lambda k: .017 * (1 - k) ** .8 + .0015, 7), IRON)
    return got


def sword(style):
    """"talwar"; "tegha": Bahlol Khan's, nearly twice the breadth, gold at its root, with a guard over the knuckles;
    "shamshir": the column captain's, slender and deeply curved, silver, with a pistol grip of pale jade."""
    if style == "gurz":
        return gurz()
    if style == "tabar":
        return tabar()
    big, slim = style == "tegha", style == "shamshir"
    L, N = (.79, 24) if big else ((.84, 24) if slim else (.80, 18))
    vs, fs = [], []
    for i in range(N + 1):
        f = i / N
        c0 = grip + ax * (.075 + L * f) + cv * ((.150 if big else (.255 if slim else .115)) * f ** (1.75 if slim else 2.1))
        w = .040 * (1 - .15 * f) * (1 if f < .80 else max(.03, 1 - ((f - .80) / .20) ** 1.7))
        if slim: w = .033 * (1 - .30 * f) * (1 if f < .72 else max(.02, 1 - ((f - .72) / .28) ** 1.5))
        if big:                                       # swells toward the point, then is cut off at a slant
            w = (.060 + .038 * math.sin(min(1, f / .82) * math.pi / 2) ** 2) * (1 if f < .82 else max(.03, 1 - ((f - .82) / .18) ** 1.35))
        th = (.0055 if big else .0042) * (1 - .6 * f)
        vs += [c0 + cv * w * .5, c0 + flat * th, c0 - cv * w * .5, c0 - flat * th]
    for i in range(N):
        a = i * 4
        for k in range(4):
            fs.append((a + k, a + (k + 1) % 4, a + 4 + (k + 1) % 4, a + 4 + k))
    bl = new("blade", vs, fs); recalc(bl)
    root = lambda p, n: GOLD if (p - grip).dot(ax) < .075 + L * 3.2 / N else (.60, .61, .65)
    finish(bl, "metal", root if big else ((.84, .86, .90) if slim else (.72, .72, .74)), lambda c: {"RightHand": 1.0})
    for p in bl.data.polygons:
        p.use_smooth = False
    hp = [bl]
    def add(o, col=GOLD): finish(o, "metal", col, lambda c: {"RightHand": 1.0}); hp.append(o)
    if slim:
        JADE = (.50, .66, .52)
        add(tube("grip", [grip + ax * t + cv * u for t, u in ((-.074, .030), (-.066, .018), (-.045, .004), (-.015, 0), (.03, 0), (.07, 0))], lambda t: .0175 - .004 * math.sin(t * math.pi), 9), JADE)
        add(tube("butt", [grip + ax * -.076 + cv * u for u in (.024, .040, .050)], lambda t: .0165 * (1 - .75 * t), 8), JADE)
        add(tube("collar", [grip + ax * t for t in (.058, .072)], .0185, 10), SILVER)
        add(tube("quillon", [grip + ax * .078 + cv * t for t in np.linspace(-.075, .075, 9)], lambda t: .0065 + .005 * abs(t * 2 - 1) ** 4, 7), SILVER)
        add(tube("langet", [grip + ax * t for t in (.045, .078, .125)], lambda t: .010 * (1 - .8 * abs(t * 2 - 1)) + .0068, 6), SILVER)
        return hp
    add(tube("grip", [grip + ax * t for t in (-.065, -.02, .03, .07)], lambda t: .0145 + .004 * math.sin(t * math.pi), 8), (.10, .035, .028) if big else GOLD)
    q = .078 if big else .058
    add(tube("quillon", [grip + ax * .078 + cv * t for t in np.linspace(-q, q, 7)], lambda t: (.011 if big else .0085) + .006 * abs(t * 2 - 1) ** 3, 7))
    r = .040 if big else .031
    add(tube("pommel", [grip + ax * -.070, grip + ax * -.066, grip + ax * -.060], r, 14))
    if big:
        add(tube("guard", [grip + ax * (.078 - .146 * t) + cv * (.030 + .044 * math.sin(math.pi * (.18 + .82 * t))) for t in np.linspace(0, 1, 8)], .0065, 6))
        add(tube("spike", [grip + ax * -.070, grip + ax * -.085, grip + ax * -.102], lambda t: .012 * (1 - t) + .002, 8))
    return hp


hp = [] if R.get("unarmed") else sword({"bahlol": "tegha", "salar": "shamshir", "abdulla": "gurz", "harawal": "tabar"}.get(recipe, "talwar"))
if recipe == "pratap":
    arms["_tegha_RightHand"] = sword("tegha")
    arms["_shamshir_RightHand"] = sword("shamshir")
    arms["_gurz_RightHand"] = sword("gurz")
    arms["_tabar_RightHand"] = sword("tabar")
if recipe == "faujdar":                               # a second blade, for when he throws the shield away: the first, mirrored
    twin = sword("talwar")
    for o in twin:
        o.data.transform(Matrix.Scale(-1, 4, Vector((1, 0, 0)))); o.data.flip_normals()
        o.vertex_groups.clear(); g_ = o.vertex_groups.new(name="LeftHand"); g_.add(range(len(o.data.vertices)), 1.0, "REPLACE")
    arms["_twin_LeftHand"] = twin

# ---------------------------------------------------------------- baked shade: folds, armpits, under the chin, under the armour
from mathutils.bvhtree import BVHTree as BT
DIRS = []
for i in range(26):
    z_ = 1 - 2 * (i + .5) / 26; r_ = math.sqrt(1 - z_ * z_); a_ = i * 2.39996
    DIRS.append(Vector((math.cos(a_) * r_, math.sin(a_) * r_, z_)))
def bake(objs, blockers):
    V_, F_ = [], []
    for o in blockers:
        if o.data.materials[0].name.startswith("hair"): continue
        n0 = len(V_); V_ += [v.co.copy() for v in o.data.vertices]; F_ += [tuple(n0 + i for i in p.vertices) for p in o.data.polygons]
    T = BT.FromPolygons(V_, F_)
    for o in objs:
        kind_ = o.data.materials[0].name
        if kind_ in ("eye", "cloak") or kind_.startswith("hair"): continue
        me = o.data; reach = .10 if kind_ == "skin" else .30; val = []
        for v in me.vertices:
            n = v.normal; p = v.co + n * .006; got = tot = 0
            for d in DIRS:
                c = d.dot(n)
                if c < .1: continue
                k = c * (.6 + .4 * d.z); tot += k; h = T.ray_cast(p, d, reach)
                got += k * (1 if h[0] is None else .6 * h[3] / reach)
            val.append(got / tot if tot else 1)
        lo = {"skin": .55, "metal": .80, "cuirass": .80}.get(kind_, .30)
        ca = me.color_attributes["Col"]
        for l in me.loops:
            a = lo + (1 - lo) * min(1, val[l.vertex_index] * 1.12); c = ca.data[l.index].color
            w_ = (1, .93, .90) if kind_ == "skin" else (1, .97, 1)
            ca.data[l.index].color = tuple(min(1, x * a * (1 if a > .97 else w_[i])) for i, x in enumerate(c[:3])) + (1,)
worn = arms.get("_shield_LeftForeArm", [])
bake(parts + parts_stand + worn, parts + parts_stand + worn)
if "_gilt_LeftForeArm" in arms: bake(arms["_gilt_LeftForeArm"], parts + parts_stand + arms["_gilt_LeftForeArm"])
if parts_ride: bake(parts_ride, parts_ride)

# ---------------------------------------------------------------- merge by material, name, export
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    if o not in parts and o not in hp and not any(o in l_ for l_ in arms.values()) and o not in parts_stand and o not in parts_ride:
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
for o in parts + hp + parts_stand + parts_ride + sum(arms.values(), []):
    if o.data.uv_layers:
        o.data.uv_layers[0].name = "UVMap"
        while len(o.data.uv_layers) > 1:
            o.data.uv_layers.remove(o.data.uv_layers[1])
if not parts_ride: parts += parts_stand
groups = {}
for o in parts:
    groups.setdefault(o.data.materials[0].name, []).append(o)
tot = 0
for m, lst in groups.items():
    o = join(lst, recipe + "_" + m)
    t = sum(len(p.vertices) - 2 for p in o.data.polygons); tot += t
    print("[tailor]", o.name, t)
def group(lst, name):
    by = {}
    for o in lst: by.setdefault(o.data.materials[0].name, []).append(o)
    for m, l_ in by.items(): join(l_, recipe + name + "_" + m)
if parts_ride:                                       # the game shows one or the other
    group(parts_stand, "_skirt"); group(parts_ride, "_rideskirt")
if hp: w = join(hp, recipe + "_weapon_RightHand")
if R.get("unarmed"):                             # they never fight: only the clips they need go into the game
    for a in list(bpy.data.actions):
        if a.name.split("_")[0] not in ("idle", "walk", "run"): bpy.data.actions.remove(a)
for n_, l_ in arms.items(): join(l_, recipe + n_)
rig.data.pose_position = "POSE"
for a in bpy.data.actions:                       # the importer appended the rig's name
    a.name = a.name.split("_")[0]
print("[tailor]", recipe, "triangles", tot, "meshes", len(groups) + 1)
bpy.ops.export_scene.gltf(filepath=out, export_animations=True, export_animation_mode="ACTIONS", export_skins=True, export_yup=True,
    export_image_format="AUTO", export_jpeg_quality=88, export_vertex_color="ACTIVE", export_def_bones=False, export_optimize_animation_size=True)
print("[tailor] wrote", out, os.path.getsize(out) // 1024, "KB")
