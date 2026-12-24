"""Build one AJEYA hero/enemy as a realistic MakeHuman character (CC0 assets),
dress it in period clothing, arm it, rig it (CMU skeleton) and save a .blend.

usage: python build_character.py <character id> <out.blend>
Character recipes are in CHARACTERS below.
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
import mpfb_boot
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

mpfb_boot.boot()
HumanService = mpfb_boot.mod("services.humanservice", "HumanService")
AssetService = mpfb_boot.mod("services.assetservice", "AssetService")
TargetService = mpfb_boot.mod("services.targetservice", "TargetService")
HumanObjectProperties = mpfb_boot.mod("entities.objectproperties", "HumanObjectProperties")

ASSETS = os.environ.get("MH_ASSETS", os.path.expanduser("~/mh_assets"))
WORK = os.environ.get("PIPE_WORK", os.path.expanduser("~/ajeya_work"))
os.makedirs(WORK, exist_ok=True)

# ---------------------------------------------------------------- recipes
# skin_mix: 0 = light texture, 1 = dark texture (blended per pixel, same UV layout)
CHARACTERS = {
    "pratap": {"gender": 1.0, "age": 0.55, "muscle": 0.85, "weight": 0.6, "height": 0.75,
        "eth": (0.15, 0.25, 0.6), "skin_mix": 0.62, "hair": "short02", "brows": "eyebrow001",
        "beard": "moustache", "headgear": "pagri", "turban": (0.85, 0.45, 0.1), "band": (0.8, 0.65, 0.25),
        "robe": (0.12, 0.14, 0.35), "trim": (0.8, 0.65, 0.25), "pants": (0.9, 0.87, 0.78), "sash": (0.85, 0.45, 0.1),
        "weapon": "talwar", "shield": True},
    "shivaji": {"gender": 1.0, "age": 0.5, "muscle": 0.7, "weight": 0.45, "height": 0.55,
        "eth": (0.15, 0.25, 0.6), "skin_mix": 0.62, "hair": "short02", "brows": "eyebrow003",
        "beard": "full", "headgear": "jiretop", "turban": (0.9, 0.5, 0.12), "band": (0.8, 0.65, 0.25),
        "robe": (0.93, 0.9, 0.82), "trim": (0.8, 0.65, 0.25), "pants": (0.93, 0.9, 0.82), "sash": (0.7, 0.18, 0.14),
        "weapon": "talwar", "shield": True},
    "lakshmibai": {"gender": 0.0, "age": 0.45, "muscle": 0.6, "weight": 0.4, "height": 0.55,
        "eth": (0.15, 0.25, 0.6), "skin_mix": 0.55, "hair": "braid01", "brows": "eyebrow010",
        "beard": "", "headgear": "pagri", "turban": (0.7, 0.12, 0.1), "band": (0.8, 0.65, 0.25),
        "robe": (0.94, 0.91, 0.84), "trim": (0.7, 0.12, 0.1), "pants": (0.94, 0.91, 0.84), "sash": (0.8, 0.65, 0.25),
        "weapon": "talwar", "dual": True},
    "lachit": {"gender": 1.0, "age": 0.55, "muscle": 0.8, "weight": 0.55, "height": 0.6,
        "eth": (0.1, 0.55, 0.35), "skin_mix": 0.5, "hair": "short02", "brows": "eyebrow002",
        "beard": "moustache", "headgear": "ahom", "turban": (0.95, 0.93, 0.86), "band": (0.7, 0.12, 0.1),
        "robe": (0.95, 0.93, 0.86), "trim": (0.7, 0.12, 0.1), "pants": (0.9, 0.88, 0.8), "sash": (0.7, 0.12, 0.1),
        "weapon": "hengdang", "shield": True},
    "soldier": {"gender": 1.0, "age": 0.5, "muscle": 0.6, "weight": 0.5, "height": 0.5,
        "eth": (0.2, 0.3, 0.5), "skin_mix": 0.68, "hair": "short01", "brows": "eyebrow005",
        "beard": "moustache", "headgear": "helmet", "turban": (0.85, 0.83, 0.76), "band": (0.55, 0.17, 0.17),
        "robe": (0.37, 0.45, 0.52), "trim": (0.79, 0.73, 0.54), "pants": (0.85, 0.82, 0.74), "sash": (0.55, 0.17, 0.17),
        "weapon": "talwar", "shield": False},
}


def log(*a):
    print("[build]", *a, flush=True)


# ---------------------------------------------------------------- materials

def blended_skin(mix):
    """South Asian skin tones: blend MakeHuman's CC0 light and dark textures."""
    out = os.path.join(WORK, "skin_%02d.png" % int(mix * 100))
    if os.path.exists(out):
        return out
    from PIL import Image
    a = np.asarray(Image.open(os.path.join(ASSETS, "skins/young_caucasian_male/young_lightskinned_male_diffuse.png")).convert("RGB"), dtype=np.float32)
    b = np.asarray(Image.open(os.path.join(ASSETS, "skins/middleage_african_male/middleage_darkskinned_male_diffuse.png")).convert("RGB").resize((a.shape[1], a.shape[0])), dtype=np.float32)
    c = a * (1.0 - mix) + b * mix
    # warm the result slightly toward an olive-brown
    c *= np.array([1.03, 0.99, 0.93])
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(out)
    return out


def make_mat(name, color, tex=None, rough=0.7, normal=None, metal=0.0, sss=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if sss > 0:
        bsdf.inputs["Subsurface Weight"].default_value = sss
        bsdf.inputs["Subsurface Radius"].default_value = (0.9, 0.35, 0.2)
    if tex:
        it = nt.nodes.new("ShaderNodeTexImage")
        it.image = bpy.data.images.load(tex)
        nt.links.new(it.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    if normal:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt2 = nt.nodes.new("ShaderNodeTexImage")
        nt2.image = bpy.data.images.load(normal)
        nt2.image.colorspace_settings.name = "Non-Color"
        nt.links.new(nt2.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def recolor_garment(obj, palette, upper_z, name):
    """Repaint a CC0 modern outfit as a period garment: keep its fold/seam
    shading (luminance), recolour upper body (robe), lower body (pants) and
    edge bands (trim). Region per texel is rasterised from the mesh UVs."""
    from PIL import Image, ImageDraw
    mat = obj.data.materials[0] if obj.data.materials else None
    src_img = None
    if mat and mat.use_nodes:
        for n in mat.node_tree.nodes:
            if n.type == "TEX_IMAGE" and n.image and "normal" not in n.image.name.lower() and "_ao" not in n.image.name.lower():
                src_img = bpy.path.abspath(n.image.filepath)
                break
    size = 1024
    if src_img and os.path.exists(src_img):
        from PIL import ImageFilter
        # blur away prints, buttons and seams; keep only the broad fold shading
        base = Image.open(src_img).convert("L").resize((size, size)).filter(ImageFilter.GaussianBlur(7))
    else:
        base = Image.new("L", (size, size), 170)
    lum = np.asarray(base, dtype=np.float32) / 255.0
    lum = 0.95 + 0.08 * (lum - lum.mean()) / max(lum.std(), 1e-3)
    lum = np.clip(lum, 0.6, 1.12)
    region = Image.new("L", (size, size), 0)
    dr = ImageDraw.Draw(region)
    me = obj.data
    uv = me.uv_layers.active.data
    mw = obj.matrix_world
    for poly in me.polygons:
        zc = (mw @ poly.center).z
        r = 1 if zc > upper_z else 2
        pts = [(uv[li].uv.x * size, (1.0 - uv[li].uv.y) * size) for li in poly.loop_indices]
        if len(pts) >= 3:
            dr.polygon(pts, fill=r)
    reg = np.asarray(region)
    col = np.zeros((size, size, 3), dtype=np.float32)
    col[reg == 1] = palette["robe"]
    col[reg == 2] = palette["pants"]
    col[reg == 0] = palette["pants"]
    # gold trim along the robe/pants boundary and a woven brocade speckle on the robe
    ys, xs = np.mgrid[0:size, 0:size]
    brocade = ((np.sin(xs * 0.35) * np.sin(ys * 0.35)) > 0.82) & (reg == 1)
    col[brocade] = col[brocade] * 0.55 + np.array(palette["trim"]) * 0.45
    out = col * lum[..., None]
    path = os.path.join(WORK, "%s_garment.png" % name)
    Image.fromarray(np.clip(out * 255, 0, 255).astype(np.uint8)).save(path)
    m = make_mat(name + "_garment", (1, 1, 1), tex=path, rough=0.85)
    me.materials.clear()
    me.materials.append(m)


# ---------------------------------------------------------------- props

def bone_head(rig, name):
    return rig.matrix_world @ rig.data.bones[name].head_local


def parent_to_bone(obj, rig, bone):
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone
    b = rig.data.bones[bone]
    # keep world placement: inverse of the bone's tail-based parent matrix
    obj.matrix_parent_inverse = (rig.matrix_world @ Matrix.Translation(b.tail_local) @ b.matrix_local.to_3x3().to_4x4()).inverted()


def add_vertex_group_weights(obj, rig, weights_fn):
    """Skin a prop mesh to the rig: weights_fn(world_co) -> {bone: weight}."""
    obj.parent = rig
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    groups = {}
    for v in obj.data.vertices:
        w = weights_fn(obj.matrix_world @ v.co)
        for bname, val in w.items():
            if val <= 0:
                continue
            if bname not in groups:
                groups[bname] = obj.vertex_groups.new(name=bname)
            groups[bname].add([v.index], val, "REPLACE")


def make_skirt(rig, palette, name, length=0.55):
    """Flared lower jama: a cone from the waist to mid-calf, skinned to hips/thighs."""
    hips = bone_head(rig, "Hips")
    lknee = bone_head(rig, "LeftLeg")
    waist_z = hips.z + 0.1
    bottom_z = lknee.z - 0.06
    bpy.ops.mesh.primitive_cone_add(vertices=64, radius1=0.34, radius2=0.19, depth=waist_z - bottom_z,
        location=(hips.x, hips.y, (waist_z + bottom_z) * 0.5), end_fill_type="NOTHING")
    sk = bpy.context.active_object
    sk.name = name + "_skirt"
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.subdivide(number_cuts=6)
    bpy.ops.object.mode_set(mode="OBJECT")
    # flatten front/back a little (an oval, like a real skirt)
    for v in sk.data.vertices:
        v.co.y *= 0.82
        # soft pleats that deepen toward the hem (local z runs -depth/2 .. +depth/2)
        ang = math.atan2(v.co.y, v.co.x)
        t = max(0.0, min(1.0, 0.5 - v.co.z / (waist_z - bottom_z)))
        r = 1.0 + 0.045 * t * math.sin(ang * 18.0)
        v.co.x *= r
        v.co.y *= r
    sk.data.materials.append(make_mat(name + "_skirt", (1, 1, 1), tex=_fabric_tex(name + "_skirt", palette["robe"], palette["trim"]), rough=0.88))
    sk.data.materials.append(make_mat(name + "_trim", palette["trim"], rough=0.4, metal=0.5))
    # trim band at the hem
    for p in sk.data.polygons:
        if (sk.matrix_world @ p.center).z < bottom_z + 0.04:
            p.material_index = 1
    bpy.ops.object.shade_smooth()

    def w(co):
        t = max(0.0, min(1.0, (waist_z - co.z) / (waist_z - bottom_z)))
        side = "Left" if co.x > hips.x else "Right"
        k = 0.65 * t
        return {"Hips": 1.0 - k, side + "UpLeg": k}
    add_vertex_group_weights(sk, rig, w)
    return sk


def make_sash(rig, palette, name):
    hips = bone_head(rig, "Hips")
    bpy.ops.mesh.primitive_torus_add(major_radius=0.16, minor_radius=0.022, major_segments=40, minor_segments=8,
        location=(hips.x, hips.y, hips.z + 0.1))
    s = bpy.context.active_object
    s.name = name + "_sash"
    s.scale = (1.0, 0.8, 1.6)
    bpy.ops.object.transform_apply(scale=True)
    s.data.materials.append(make_mat(name + "_sash", (1, 1, 1), tex=_fabric_tex(name + "_sash", palette["sash"], palette["trim"], stripes=True), rough=0.9))
    bpy.ops.object.shade_smooth()
    add_vertex_group_weights(s, rig, lambda co: {"Hips": 1.0})
    return s


def make_headgear(rig, palette, kind, name):
    head = bone_head(rig, "Head")
    top = rig.matrix_world @ rig.data.bones["Head"].tail_local
    objs = []
    c = (head + top) * 0.5
    if kind == "helmet":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.118, location=(c.x, c.y - 0.005, top.z - 0.07), segments=32, ring_count=16)
        h = bpy.context.active_object
        for v in h.data.vertices:
            if v.co.z < -0.01:
                v.co.z = -0.01 + (v.co.z + 0.01) * 0.2
        h.data.materials.append(make_mat(name + "_steel", (0.62, 0.64, 0.66), rough=0.3, metal=0.9))
        objs.append(h)
        bpy.ops.mesh.primitive_cone_add(radius1=0.012, depth=0.08, location=(c.x, c.y, top.z + 0.02))
        sp = bpy.context.active_object
        sp.data.materials.append(h.data.materials[0])
        objs.append(sp)
    else:
        # turban: one smooth wrapped volume with a painted wound-cloth texture
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.122, segments=48, ring_count=24, location=(c.x, c.y + 0.008, top.z - 0.045))
        t = bpy.context.active_object
        tall = {"jiretop": 1.05, "ahom": 0.62, "pagri": 0.8}.get(kind, 0.8)
        for v in t.data.vertices:
            if v.co.z < -0.035:
                v.co.z = -0.035 + (v.co.z + 0.035) * 0.15
            else:
                v.co.z *= tall
            v.co.x *= 1.06
            if kind == "jiretop" and v.co.z > 0.04:
                v.co.y -= (v.co.z - 0.04) * 0.9
        t.data.materials.append(_turban_mat(name, palette, kind))
        objs.append(t)
        if kind != "ahom":
            bpy.ops.mesh.primitive_cube_add(size=1, location=(c.x, c.y + 0.115, top.z - 0.15))
            tail = bpy.context.active_object
            tail.scale = (0.055, 0.01, 0.13)
            tail.data.materials.append(t.data.materials[0])
            objs.append(tail)
        else:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.035, location=(c.x + 0.085, c.y + 0.04, top.z - 0.06))
            knot = bpy.context.active_object
            knot.data.materials.append(t.data.materials[0])
            objs.append(knot)
    for o in objs:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.shade_smooth()
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    hg = bpy.context.active_object
    hg.name = name + "_headgear"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    add_vertex_group_weights(hg, rig, lambda co: {"Head": 1.0})
    return hg


def _fabric_tex(name, color, accent, stripes=False):
    """Woven cotton: fine weave noise, soft vertical folds, optional woven stripes."""
    from PIL import Image
    n = 512
    rng = np.random.default_rng(abs(hash(name)) % 2**32)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    weave = 0.94 + 0.06 * ((xs.astype(int) + ys.astype(int)) % 2)
    noise = 0.95 + 0.05 * rng.random((n, n))
    folds = 0.88 + 0.12 * (0.5 + 0.5 * np.sin(xs / n * math.pi * 36.0 + np.sin(ys / n * 6.0)))
    col = np.ones((n, n, 3), np.float32) * np.array(color)
    if stripes:
        band = (np.sin(ys / n * math.pi * 10.0) > 0.85)
        col[band] = col[band] * 0.4 + np.array(accent) * 0.6
    img = np.clip(col * (weave * noise * folds)[..., None] * 255, 0, 255).astype(np.uint8)
    path = os.path.join(WORK, "%s_fabric.png" % name)
    Image.fromarray(img).save(path)
    return path


def _turban_mat(name, palette, kind):
    """Wound-cloth look: diagonal folds and a contrasting band, painted to a texture."""
    from PIL import Image
    n = 512
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    fold = 0.5 + 0.5 * np.sin((xs * 0.9 + ys * 2.2) / n * math.pi * 14.0)
    fold = 0.78 + 0.22 * fold ** 2
    col = np.ones((n, n, 3), np.float32) * np.array(palette["turban"])
    band = (ys > n * 0.62) & (ys < n * 0.7)
    col[band] = palette["band"]
    img = np.clip(col * fold[..., None] * 255, 0, 255).astype(np.uint8)
    path = os.path.join(WORK, "%s_turban.png" % name)
    Image.fromarray(img).save(path)
    return make_mat(name + "_turban", (1, 1, 1), tex=path, rough=0.9)


def make_beard(body, rig, kind, name):
    """Shell beard / moustache: lifted copy of the lower face, dark hair material."""
    if not kind:
        return None
    head = bone_head(rig, "Head")
    top = rig.matrix_world @ rig.data.bones["Head"].tail_local
    face_front = min((body.matrix_world @ v.co).y for v in body.data.vertices if abs((body.matrix_world @ v.co).x - head.x) < 0.02 and head.z < (body.matrix_world @ v.co).z < top.z)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.transform(body.matrix_world)
    nose_z = head.z + (top.z - head.z) * 0.38
    chin_z = head.z - 0.035
    keep = []
    for f in bm.faces:
        c = f.calc_center_median()
        front = c.y < face_front + 0.07
        if kind == "moustache":
            ok = front and abs(c.x - head.x) < 0.038 and nose_z - 0.035 < c.z < nose_z - 0.008 and c.y < face_front + 0.03
        else:
            ok = front and abs(c.x - head.x) < 0.075 and chin_z < c.z < nose_z - 0.008 and not (abs(c.x - head.x) < 0.022 and nose_z - 0.05 < c.z < nose_z - 0.03 and c.y < face_front + 0.02)
        if ok:
            keep.append(f)
    if not keep:
        bm.free()
        return None
    drop = [f for f in bm.faces if f not in set(keep)]
    bmesh.ops.delete(bm, geom=drop, context="FACES")
    for v in bm.verts:
        v.co += v.normal * (0.004 if kind == "moustache" else 0.006)
    me = bpy.data.meshes.new(name + "_beard")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name + "_beard", me)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(make_mat(name + "_beard", (0.035, 0.025, 0.02), rough=0.95))
    add_vertex_group_weights(ob, rig, lambda co: {"Head": 1.0})
    return ob


def make_weapon(rig, kind, name, hand="RightHand"):
    """Talwar (curved) or Ahom hengdang (straight, long), built along +Y then parented to the hand."""
    L = 0.82 if kind == "hengdang" else 0.72
    verts, faces = [], []
    segs = 14
    for i in range(segs + 1):
        f = i / segs
        curve = 0.0 if kind == "hengdang" else 0.09 * f * f
        w = 0.028 * (1.0 - 0.75 * f ** 3)
        y = 0.09 + f * L
        verts += [(0.0, y, curve + w * 0.5), (0.0, y, curve - w * 0.5), (0.003, y, curve), (-0.003, y, curve)]
    for i in range(segs):
        a = i * 4
        b = a + 4
        faces += [(a, b, b + 2, a + 2), (a + 2, b + 2, b + 1, a + 1), (a + 1, b + 1, b + 3, a + 3), (a + 3, b + 3, b, a)]
    me = bpy.data.meshes.new(name + "_blade")
    me.from_pydata(verts, [], faces)
    blade = bpy.data.objects.new(name + "_blade", me)
    bpy.context.collection.objects.link(blade)
    blade.data.materials.append(make_mat(name + "_steel", (0.8, 0.82, 0.85), rough=0.22, metal=1.0))
    bpy.ops.mesh.primitive_cylinder_add(radius=0.016, depth=0.12, location=(0, 0.03, 0), rotation=(math.radians(90), 0, 0))
    hilt = bpy.context.active_object
    hilt.data.materials.append(make_mat(name + "_hilt", (0.75, 0.6, 0.25), rough=0.35, metal=0.8))
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0.09, 0))
    guard = bpy.context.active_object
    guard.scale = (0.015, 0.012, 0.11)
    guard.data.materials.append(hilt.data.materials[0])
    bpy.ops.object.select_all(action="DESELECT")
    for o in (blade, hilt, guard):
        o.select_set(True)
    bpy.context.view_layer.objects.active = blade
    bpy.ops.object.join()
    wpn = bpy.context.active_object
    wpn.name = name + "_weapon_" + hand
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # place in the hand: blade along the hand bone's forward, edge down
    b = rig.data.bones[hand]
    m = rig.matrix_world @ b.matrix_local
    wpn.matrix_world = Matrix.Translation(rig.matrix_world @ b.tail_local) @ m.to_3x3().to_4x4() @ Matrix.Rotation(math.radians(90), 4, "X")
    bpy.ops.object.select_all(action="DESELECT")
    wpn.select_set(True)
    bpy.context.view_layer.objects.active = wpn
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    add_vertex_group_weights(wpn, rig, lambda co: {hand: 1.0})
    return wpn


def make_shield(rig, name):
    b = rig.data.bones["LeftForeArm"]
    c = rig.matrix_world @ ((b.head_local + b.tail_local) * 0.5)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.23, segments=40, ring_count=20, location=(c.x + 0.06, c.y, c.z))
    s = bpy.context.active_object
    s.name = name + "_dhal"
    for v in s.data.vertices:
        v.co.x = max(v.co.x, 0.0) * 0.25   # shallow dome facing outward (+x, the left side)
    s.data.materials.append(make_mat(name + "_dhal", (0.16, 0.09, 0.05), rough=0.45))
    bpy.ops.object.shade_smooth()
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.022, location=(c.x + 0.06 + 0.055, c.y + math.cos(a) * 0.1, c.z + math.sin(a) * 0.1))
        boss = bpy.context.active_object
        boss.data.materials.append(make_mat(name + "_boss%d" % i, (0.8, 0.65, 0.25), rough=0.3, metal=0.9))
        bpy.ops.object.select_all(action="DESELECT")
        boss.select_set(True)
        s.select_set(True)
        bpy.context.view_layer.objects.active = s
        bpy.ops.object.join()
    add_vertex_group_weights(s, rig, lambda co: {"LeftForeArm": 1.0})
    return s


# ---------------------------------------------------------------- build

def build(cid):
    cfg = CHARACTERS[cid]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mpfb_boot.boot()
    body = HumanService.create_human()
    body.name = cid + "_body"
    for k, v in (("gender", cfg["gender"]), ("age", cfg["age"]), ("muscle", cfg["muscle"]), ("weight", cfg["weight"]),
                 ("height", cfg["height"]), ("african", cfg["eth"][0]), ("asian", cfg["eth"][1]), ("caucasian", cfg["eth"][2])):
        HumanObjectProperties.set_value(k, v, entity_reference=body)
    TargetService.reapply_macro_details(body)
    log("body", cid)
    rig = HumanService.add_builtin_rig(body, "cmu_mb")
    rig.name = cid + "_rig"
    log("rig bones", len(rig.data.bones))
    # skin
    skin_png = blended_skin(cfg["skin_mix"])
    mh = os.path.join(WORK, "skin_%s.mhmat" % cid)
    src = open(os.path.join(ASSETS, "skins/young_caucasian_male/young_caucasian_male.mhmat")).read()
    open(mh, "w").write(src.replace("diffuseTexture young_lightskinned_male_diffuse.png", "diffuseTexture " + skin_png))
    try:
        HumanService.set_character_skin(mh, body, skin_type="MAKESKIN")
    except Exception as e:
        log("skin via mpfb failed, using plain material:", e)
        body.data.materials.clear()
        body.data.materials.append(make_mat(cid + "_skin", (1, 1, 1), tex=skin_png, rough=0.55, sss=0.15))
    # eyes, brows, lashes, hair, teeth
    for sub, fname, atype in (("eyes", "low-poly.mhclo", "Eyes"), ("eyebrows", cfg["brows"] + ".mhclo", "Eyebrows"),
                              ("eyelashes", "eyelashes01.mhclo", "Eyelashes"), ("teeth", "teeth_base.mhclo", "Teeth"),
                              ("hair", cfg["hair"] + ".mhclo", "Hair")):
        p = AssetService.find_asset_absolute_path(fname, asset_subdir=sub)
        if p:
            try:
                HumanService.add_mhclo_asset(p, body, asset_type=atype)
            except Exception as e:
                log("asset failed", fname, e)
    # garment base: CC0 casual suit, recoloured as angarkha + churidar
    p = AssetService.find_asset_absolute_path("male_casualsuit01.mhclo" if cfg["gender"] > 0.5 else "female_casualsuit01.mhclo", asset_subdir="clothes")
    garment = HumanService.add_mhclo_asset(p, body, asset_type="Clothes") if p else None
    hips_z = bone_head(rig, "Hips").z
    if garment is not None:
        # everything above the knee is robe-coloured (it is under the jama anyway)
        recolor_garment(garment, cfg, bone_head(rig, "LeftLeg").z - 0.02, cid)
    p = AssetService.find_asset_absolute_path("shoes03.mhclo", asset_subdir="clothes")
    if p:
        HumanService.add_mhclo_asset(p, body, asset_type="Clothes")
    make_skirt(rig, cfg, cid)
    make_sash(rig, cfg, cid)
    make_headgear(rig, cfg, cfg["headgear"], cid)
    # make_beard(...) disabled: shell beards looked broken (MakeHuman ships no beards)
    make_weapon(rig, cfg["weapon"], cid, "RightHand")
    if cfg.get("dual"):
        make_weapon(rig, cfg["weapon"], cid, "LeftHand")
    if cfg.get("shield"):
        make_shield(rig, cid)
    return rig


if __name__ == "__main__":
    cid = sys.argv[-2]
    out = sys.argv[-1]
    build(cid)
    bpy.ops.wm.save_as_mainfile(filepath=out)
    log("saved", out)
