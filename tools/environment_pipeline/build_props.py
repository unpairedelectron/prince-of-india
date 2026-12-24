"""3D props for the fighting plane, exported as one GLB each:
rocks (6), babool/khejri trees (4), grass and scrub clumps (4).

python -I build_props.py -- <out dir>
Leaves and grass are alpha-cut cards; their texture atlas is drawn here too.
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *
import bmesh
from PIL import Image, ImageDraw, ImageFilter

out = sys.argv[sys.argv.index("--") + 1]
os.makedirs(out, exist_ok=True)
rnd = random.Random(15)
bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- card atlas: 2x2 (leaf spray, leaf spray, grass, dry scrub)
def atlas(path, n=1024):
    ss = 2
    im = Image.new("RGBA", (n * ss, n * ss), (74, 78, 30, 0))
    d = ImageDraw.Draw(im)
    h = n * ss // 2
    for cell in (0, 1):                            # feathery babool sprays
        ox = cell * h
        def twig(x, y, a, L, dep):
            for _ in range(int(L)):
                x += math.cos(a) * 5; y += math.sin(a) * 5; a += rnd.uniform(-.09, .09)
                if not (ox + 20 < x < ox + h - 20 and 20 < y < h - 20):
                    return
                d.ellipse((x - 3 - dep, y - 3 - dep, x + 3 + dep, y + 3 + dep), fill=(70, 50, 30, 255))
                if dep < 2:
                    for s in (-1, 1):
                        la = a + s * rnd.uniform(.7, 1.3)
                        ll = rnd.uniform(20, 46)
                        c = rnd.choice([(104, 112, 38), (126, 128, 46), (86, 98, 32), (146, 138, 56), (72, 84, 28)])
                        ex, ey = x + math.cos(la) * ll, y + math.sin(la) * ll
                        if ox + 24 < min(x, ex) and max(x, ex) < ox + h - 24 and 24 < min(y, ey) and max(y, ey) < h - 24:
                            px, py = -math.sin(la) * 7, math.cos(la) * 7
                            mx, my = (x + ex) / 2, (y + ey) / 2
                            d.polygon([(x, y), (mx + px, my + py), (ex, ey), (mx - px, my - py)], fill=(*c, 255))
                if dep and rnd.random() < .16:
                    twig(x, y, a + rnd.choice((-1, 1)) * rnd.uniform(.5, 1.0), L * .55, dep - 1)
        for k in range(7):
            twig(ox + h / 2 + rnd.uniform(-40, 40), h / 2 + rnd.uniform(-40, 40), k / 7 * 6.28 + rnd.uniform(-.3, .3), 78, 2)
    for cell, pal, cnt, spread in ((0, [(150, 128, 58), (176, 150, 74), (120, 112, 46), (196, 168, 92), (104, 104, 40)], 150, .30), (1, [(118, 92, 50), (142, 112, 62), (98, 96, 40), (164, 134, 76)], 90, .8)):
        ox = cell * h
        for _ in range(cnt):
            x = ox + h / 2 + rnd.gauss(0, h * .15)
            x = min(max(x, ox + 60), ox + h - 60)
            y0 = 2 * h - 4
            L = rnd.uniform(.35, .92) * h
            lean = rnd.gauss(0, spread) * .55 + (x - ox - h / 2) / h * .8
            if not ox + 30 < x + lean * L < ox + h - 30:
                continue
            w = rnd.uniform(5, 10)
            c = rnd.choice(pal)
            prev = None
            for i in range(13):
                t = i / 12
                px = x + lean * L * t * t
                px = min(max(px, ox + 20), ox + h - 20)
                py = y0 - L * t * (1 - .12 * abs(lean) * t)
                ww = w * (1 - t) + .8
                if prev:
                    sh = .55 + .45 * t
                    d.polygon([(prev[0] - prev[2], prev[1]), (prev[0] + prev[2], prev[1]), (px + ww, py), (px - ww, py)], fill=(int(c[0] * sh), int(c[1] * sh), int(c[2] * sh), 255))
                prev = (px, py, ww)
    im = im.resize((n, n), Image.LANCZOS)
    # bleed colour under the alpha edge so mipmaps do not turn black
    rgb = im.convert("RGB")
    a = im.getchannel("A")
    bl = im.copy()
    base = Image.composite(rgb, Image.new("RGB", rgb.size, (112, 104, 46)), a.point(lambda v: 255 if v > 30 else 0))
    out_im = Image.composite(rgb, base.filter(ImageFilter.GaussianBlur(6)), a.point(lambda v: 255 if v > 200 else 0))
    out_im.putalpha(a)
    out_im.save(path)


atlas(os.path.join(out, "foliage.png"))


def export(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True, export_apply=True, export_yup=True, export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    for o in objs:
        bpy.data.objects.remove(o)


def colorize(o, fn):
    """Vertex colour = baked shading (occlusion towards the ground, light above)."""
    ca = o.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for l in o.data.loops:
        v = o.data.vertices[l.vertex_index]
        c = fn(v.co, v.normal)
        ca.data[l.index].color_srgb = (c, c, c, 1)
    o.data.color_attributes.active_color = ca


def mat(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return m


# ---------------------------------------------------------------- rocks
for i in range(6):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1.0)
    P = np.array([v.co[:] for v in bm.verts])
    # cut the ball with random planes for broad fracture faces, then weather it
    r = np.random.default_rng(40 + i)
    for k in range(13):
        n = r.normal(size=3); n[2] *= .6; n /= np.linalg.norm(n)
        d = r.uniform(.5, .82)
        t = P @ n - d
        P = P - np.outer(np.clip(t, 0, None) * .93, n)
    nrm = P / np.linalg.norm(P, axis=1, keepdims=True)
    s = 17 * i
    strata = .035 * np.sin(P[:, 2] * 17 + 2 * gnoise(P[:, 0] * 2 + s, P[:, 1] * 2, 3))
    q = fbm(P[:, 0] * 1.7 + P[:, 2] * 1.1 + s, P[:, 1] * 1.7 - P[:, 2] * .9, 50 + i, 5) * .13
    P = P + nrm * (strata + q)[:, None]
    P[:, 2] = np.maximum(P[:, 2], -.42)
    for v, c in zip(bm.verts, P):
        v.co = c
    me = bpy.data.meshes.new("rock"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("rock%d" % i, me)
    bpy.context.scene.collection.objects.link(o)
    md = o.modifiers.new("d", "DECIMATE"); md.ratio = .055
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.modifier_apply(modifier="d")
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=2.2)
    bpy.ops.mesh.set_sharpness_by_angle(angle=math.radians(38)) if hasattr(bpy.ops.mesh, "set_sharpness_by_angle") else None
    bpy.ops.object.mode_set(mode="OBJECT")
    colorize(o, lambda c, n: min(1, .45 + .4 * min(1, max(0, (c.z + .42) / .7)) + .18 * n.z))
    me.materials.clear(); me.materials.append(mat("rock"))
    print("[props] rock", i, len(me.polygons), flush=True)
    export([o], "rock%d" % i)


# ---------------------------------------------------------------- cards
def card(V, F, UV, N, C, p, right, up, cell, nrm, shade0, shade1, alt=False):
    k = len(V)
    V += [p - right, p + right, p + right + up, p - right + up]
    F.append((k, k + 1, k + 2, k + 3))
    cx, cy = cell
    e = .004
    u0, u1, v0, v1 = cx * .5 + e, cx * .5 + .5 - e, (1 - cy) * .5 + e, (1 - cy) * .5 + .5 - e
    UV += [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    N += [nrm] * 4
    C += [shade0, shade0, shade1, shade1]


def cards_obj(name, V, F, UV, N, C, m):
    o = mesh(name, V, F, m)
    uv = o.data.uv_layers.new(name="UVMap")
    for l in o.data.loops:
        uv.data[l.index].uv = UV[l.vertex_index]
    ca = o.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")   # adding a layer invalidates `uv`
    for l in o.data.loops:
        c = C[l.vertex_index]
        ca.data[l.index].color_srgb = (c, c, c, 1)
    o.data.color_attributes.active_color = ca
    o.data.normals_split_custom_set_from_vertices(N)
    return o


for i in range(4):
    h = 1.0
    (tv, tf), (lv, lf) = tree_mesh(300 + i * 3, 5.0, leaves=1)
    trunk = mesh("trunk", tv, tf, mat("bark"), smooth=True)
    bpy.context.view_layer.objects.active = trunk; trunk.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=.8); bpy.ops.object.mode_set(mode="OBJECT")
    colorize(trunk, lambda c, n: .55 + .25 * n.x * -1 + .1)
    tips = [sum((lv[a] for a in f), Vector()) / 4 for f in lf]
    cen = sum(tips, Vector()) / len(tips)
    V, F, UV, N, C = [], [], [], [], []
    rnd.shuffle(tips)
    for t in tips[:120]:
        for _ in range(2):
            s = rnd.uniform(.5, .85)
            yaw = rnd.uniform(0, 6.28); pit = rnd.uniform(-.5, .5)
            rt = Vector((math.cos(yaw), math.sin(yaw), 0)) * s
            up = Vector((-math.sin(yaw) * math.sin(pit), math.cos(yaw) * math.sin(pit), math.cos(pit))) * s * 1.5
            n = ((t - cen) + Vector((0, 0, .9))).normalized()
            hgt = min(1, max(0, (t.z - cen.z) / 1.6 + .5))
            sh = .5 + .45 * hgt
            card(V, F, UV, N, C, t - up * .5, rt, up, (rnd.randint(0, 1), 0), n, sh * .8, min(1, sh * 1.1))
    leaves = cards_obj("leaves", V, F, UV, N, C, mat("foliage"))
    print("[props] tree", i, len(trunk.data.polygons), len(F), flush=True)
    export([trunk, leaves], "tree%d" % i)

for i in range(4):
    V, F, UV, N, C = [], [], [], [], []
    for k in range(5 if i < 2 else 7):
        yaw = k * 1.1 + rnd.uniform(-.3, .3)
        s = rnd.uniform(.35, .55)
        p = Vector((rnd.uniform(-.45, .45), rnd.uniform(-.25, .25), -.04))
        rt = Vector((math.cos(yaw), math.sin(yaw) * .7, 0)) * s
        up = Vector((rnd.uniform(-.1, .1), rnd.uniform(-.1, .1), 1)) * s * rnd.uniform(1.4, 2.0)
        card(V, F, UV, N, C, p, rt, up, (i % 2, 1), Vector((0, -.3, .95)).normalized(), .55, 1.0)
    export([cards_obj("grass", V, F, UV, N, C, mat("foliage"))], "grass%d" % i)
print("[props] done", flush=True)
