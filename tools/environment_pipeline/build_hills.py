"""3D pieces for the Aravalli hills chapter (the rains of 1576), one GLB each.

python -I build_hills.py -- <props dir> <hills dir> [names...]
props (drawn in batches by Scenery): teak0-2, bamboo0-1, fern0-2, shrub0-1,
creeper0-1, cliff0-2, fallscliff, deadwood0, and their leaf atlas leaves.png.
hills (single pieces, FortKit): machan, bridge_post, plank, logpile, log, sacks.
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from envlib import *
import bmesh
from PIL import Image, ImageDraw, ImageFilter

args = sys.argv[sys.argv.index("--") + 1:]
props, hills, only = args[0], args[1], args[2:]
want = lambda n: not only or any(n.startswith(o) for o in only)
rnd = random.Random(24)
bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- leaf atlas, 2x2: broad teak leaves | bamboo; fern | creeper (hangs from the top)
def atlas(path, n=1024):
    ss = 2; N = n * ss; h = N // 2
    im = Image.new("RGBA", (N, N), (66, 92, 36, 0)); d = ImageDraw.Draw(im)
    r = random.Random(7)

    def leaf(x, y, a, L, w, c, cell, rib=True):
        ox, oy = cell
        pts = []
        for s in (1, -1):
            seq = range(0, 11) if s > 0 else range(10, -1, -1)
            for i in seq:
                t = i / 10; ww = w * math.sin(math.pi * t ** .8) ** .8
                bend = .10 * L * t * t
                pts.append((x + math.cos(a) * L * t - math.sin(a) * (ww * s + bend), y + math.sin(a) * L * t + math.cos(a) * (ww * s + bend)))
        m = 10
        if any(not (ox + m < p[0] < ox + h - m and oy + m < p[1] < oy + h - m) for p in pts):
            return False
        d.polygon(pts, fill=(*c, 255))
        half = pts[:11] + [pts[0]]
        d.polygon(half, fill=(int(c[0] * .82), int(c[1] * .84), int(c[2] * .80), 255))
        if rib:
            q = [(pts[i][0] * .5 + pts[21 - i][0] * .5, pts[i][1] * .5 + pts[21 - i][1] * .5) for i in range(11)]
            d.line(q, fill=(min(255, int(c[0] * 1.35)), min(255, int(c[1] * 1.22)), int(c[2] * 1.3), 255), width=3)
        return True
    TEAK = [(70, 100, 40), (86, 116, 46), (56, 84, 34), (104, 128, 56), (78, 104, 38), (96, 112, 44)]
    for k in range(13):                                # sprays of big leaves round the middle, the near ones last
        a = k / 13 * 6.283 * 2 + .3; x, y = h / 2, h / 2
        L = r.uniform(330, 440) if k < 7 else r.uniform(200, 300)
        d.line([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], fill=(84, 66, 38, 255), width=8)
        for t in (.98, .86, .74, .62, .5, .38, .26):
            for s in (-1, 1):
                leaf(x + math.cos(a) * L * t, y + math.sin(a) * L * t, a + s * r.uniform(.45, .95), r.uniform(96, 160), r.uniform(26, 42), r.choice(TEAK), (0, 0))
    for k in range(10):
        leaf(h / 2 + r.uniform(-60, 60), h / 2 + r.uniform(-60, 60), r.uniform(0, 6.28), r.uniform(120, 170), r.uniform(34, 48), r.choice(TEAK), (0, 0))
    BAM = [(96, 124, 50), (116, 138, 60), (78, 106, 40), (134, 148, 72)]
    for k in range(34):                                # bamboo: fans of narrow blades that droop
        x, y = h + h / 2 + r.uniform(-330, 330), h * .05 + r.uniform(0, 640)
        for j in range(9):
            leaf(x, y, math.pi / 2 + (j - 4) * .30 + r.uniform(-.1, .1), r.uniform(130, 230), r.uniform(9, 14), r.choice(BAM), (h, 0), False)
    FERN = [(70, 102, 38), (88, 120, 48), (58, 88, 34), (104, 130, 56)]
    for k in range(9):                                 # fern: fronds from the root, each a midrib with paired leaflets
        a0 = -math.pi / 2 + (k - 4) * .30 + r.uniform(-.06, .06); L = r.uniform(620, 860) * (1 - .06 * abs(k - 4)); c = r.choice(FERN)
        x, y, a = h / 2 + (k - 4) * 9, 2 * h - 14, a0
        for i in range(34):
            t = i / 33
            nx, ny = x + math.cos(a) * L / 34, y + math.sin(a) * L / 34
            if not (30 < nx < h - 30 and h + 30 < ny): break
            d.line([(x, y), (nx, ny)], fill=(92, 96, 40, 255), width=max(2, int(9 * (1 - t))))
            x, y = nx, ny; a += (k - 4) * .012 + .004 * (1 if k > 4 else -1)
            if i > 3:
                for s in (-1, 1): leaf(x, y, a + s * 1.18, 118 * math.sin(math.pi * min(1, t * .9 + .12)) + 14, 11, c, (0, h), False)
    CRE = [(66, 98, 38), (82, 114, 46), (100, 126, 54), (54, 82, 32)]
    for k in range(11):                                # creepers: vines of every length from a leafy knot at the top
        x0 = h + 70 + k * (h - 140) / 10; u = (x0 - h - h / 2) / (h / 2); x = h + h / 2 + (x0 - h - h / 2) * .92; y = h + 20 + 210 * u * u + r.uniform(0, 50); L = r.uniform(.30, .95) * h * (1 - .35 * abs(u))
        while y < h + L - 60 or y < h + 300 * abs(u) + 60:
            nx, ny = x + r.uniform(-7, 7), y + 26
            if ny > 2 * h - 60: break
            d.line([(x, y), (nx, ny)], fill=(70, 58, 34, 255), width=6); x, y = nx, ny
            for s in (-1, 1):
                if r.random() < .8: leaf(x, y, math.pi / 2 + s * r.uniform(.5, 1.2), r.uniform(44, 78), r.uniform(15, 24), r.choice(CRE), (h, h), False)
    for k in range(260):
        u = r.uniform(-1, 1); leaf(h + h / 2 + u * h * .43, h + 24 + 190 * u * u + r.uniform(0, 120) * (1 - .5 * abs(u)), math.pi / 2 + r.uniform(-1.3, 1.3), r.uniform(44, 84), r.uniform(16, 26), r.choice(CRE), (h, h), False)
    im = im.resize((n, n), Image.LANCZOS)
    k = np.asarray(im, np.float32).copy(); m = np.random.default_rng(2).random((33, 33)).astype(np.float32)      # wet light and shade across the leaves
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), np.float32) / 255; k[..., :3] *= (.74 + .52 * m)[..., None]
    im = Image.fromarray(np.clip(k, 0, 255).astype(np.uint8), "RGBA")
    rgb, a = im.convert("RGB"), im.getchannel("A")
    base = Image.composite(rgb, Image.new("RGB", rgb.size, (84, 112, 44)), a.point(lambda v: 255 if v > 30 else 0))
    o = Image.composite(rgb, base.filter(ImageFilter.GaussianBlur(6)), a.point(lambda v: 255 if v > 200 else 0)); o.putalpha(a); o.save(path)


if want("leaves"): atlas(os.path.join(props, "leaves.png"))


def export(objs, name, where=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(where or props, name + ".glb"), use_selection=True, export_apply=True, export_yup=True, export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("[hills]", name, sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons), flush=True)
    for o in objs: bpy.data.objects.remove(o)


def mat(name): return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def colorize(o, fn):
    ca = o.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for l in o.data.loops:
        v = o.data.vertices[l.vertex_index]; c = max(0.02, min(1, fn(v.co, v.normal))); ca.data[l.index].color = (c, c, c, 1)
    o.data.color_attributes.active_color = ca


def cube_uv(o, size):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=size); bpy.ops.object.mode_set(mode="OBJECT")


class Cards:
    def __init__(s): s.V, s.F, s.UV, s.N, s.C = [], [], [], [], []

    def add(s, p, right, up, cell, nrm, lo, hi, bend=None):
        """A card from its foot `p`; with `bend` it is two quads and the upper one leans that way."""
        cx, cy = cell; e = .004
        u0, u1, v0, v1 = cx * .5 + e, cx * .5 + .5 - e, (1 - cy) * .5 + e, (1 - cy) * .5 + .5 - e
        rows = [(0, p), (1, p + up)] if bend is None else [(0, p), (.5, p + up * .55), (1, p + up * .95 + bend)]
        k = len(s.V)
        for t, q in rows:
            s.V += [q - right, q + right]; s.UV += [(u0, v0 + (v1 - v0) * t), (u1, v0 + (v1 - v0) * t)]; s.N += [nrm] * 2; s.C += [lo + (hi - lo) * t] * 2
        for i in range(len(rows) - 1): s.F.append((k + 2 * i, k + 2 * i + 1, k + 2 * i + 3, k + 2 * i + 2))

    def obj(s, name):
        o = mesh(name, s.V, s.F, mat("foliage")); uv = o.data.uv_layers.new(name="UVMap")
        for l in o.data.loops: uv.data[l.index].uv = s.UV[l.vertex_index]
        ca = o.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for l in o.data.loops:
            c = max(0, min(1, s.C[l.vertex_index])); ca.data[l.index].color = (c, c, c, 1)
        o.data.color_attributes.active_color = ca
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        o.data.normals_split_custom_set_from_vertices([n.normalized() for n in s.N])
        return o


def limb(V, F, pts, rad, seg):
    k = len(V); n = len(pts)
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); a = t.orthogonal().normalized(); b = t.cross(a); r = rad(i / (n - 1))
        for j in range(seg):
            q = j / seg * 6.2832; V.append(p + a * math.cos(q) * r + b * math.sin(q) * r)
    for i in range(n - 1):
        for j in range(seg):
            m = (j + 1) % seg; F.append((k + i * seg + j, k + i * seg + m, k + (i + 1) * seg + m, k + (i + 1) * seg + j))


# ---------------------------------------------------------------- trees of the wet forest
for i in range(3):
    if not want("teak"): break
    r = random.Random(100 + i); H = (10.5, 12.0, 9.0)[i]; V, F, C = [], [], Cards()
    lean = Vector((r.uniform(-.05, .05), r.uniform(-.03, .03), 0)); wob = [Vector((r.uniform(-.12, .12), r.uniform(-.12, .12), 0)) for _ in range(8)]
    trunk = [Vector((0, 0, -.5))] + [lean * (H * t) + wob[k] * t + Vector((0, 0, H * .92 * t)) for k, t in enumerate((.0, .05, .16, .32, .5, .68, .84, 1.0))]
    limb(V, F, trunk, lambda t: .30 * (1 - .74 * t) + .16 * max(0, 1 - t * 7), 9)
    crowns = [(trunk[-1] + Vector((0, 0, .3)), 1.5)]
    for k in range(8):
        t = r.uniform(.46, .90); base = trunk[1].lerp(trunk[-1], t); a = k * 2.4 + r.uniform(-.3, .3); L = r.uniform(1.5, 2.6) * (1.25 - .6 * t)
        tip = base + Vector((math.cos(a) * L, math.sin(a) * L, L * r.uniform(.35, .75)))
        limb(V, F, [base, base.lerp(tip, .5) + Vector((0, 0, .18)), tip], lambda q, t=t: .095 * (1.2 - t) * (1 - .6 * q) + .012, 5); crowns.append((tip, r.uniform(1.0, 1.45)))
    mid = sum((c for c, _ in crowns), Vector()) / len(crowns)
    for c, R in crowns:
        for _ in range(7):
            u = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, .7))).normalized() * R * r.uniform(.35, .9); u.z *= .7
            p = c + u; yaw = r.uniform(0, 6.28); s = r.uniform(.72, 1.10); pit = r.uniform(-.9, .3)
            rt = Vector((math.cos(yaw), math.sin(yaw), 0)) * s; up = Vector((-math.sin(yaw) * math.sin(pit), math.cos(yaw) * math.sin(pit), math.cos(pit))) * s * 2
            hgt = min(1, max(0, (p.z - mid.z) / 3.4 + .5)); sh = .42 + .56 * hgt
            C.add(p - up * .5, rt, up, (0, 0), (p - mid).normalized() + Vector((0, 0, .7)), sh * .82, sh)
    t_ = mesh("trunk", V, F, mat("bark"), smooth=True); cube_uv(t_, 1.0); colorize(t_, lambda c, n: (.50 + .22 * -n.x) * (.55 + .45 * min(1, max(0, c.z / 1.6 + .35))) * (1.12 - .5 * max(0, c.z / H - .5)))
    export([t_, C.obj("leaves")], "teak%d" % i)

for i in range(2):
    if not want("bamboo"): break
    r = random.Random(200 + i); V, F, C = [], [], Cards()
    for k in range(17):
        a = r.uniform(0, 6.28); q = r.uniform(0, .75) ** .7; p = Vector((math.cos(a) * q, math.sin(a) * q * .8, -.2)); H = r.uniform(5.2, 8.4)
        out = Vector((math.cos(a), math.sin(a) * .7, 0)) * r.uniform(.5, 2.1); pts = [p + out * (t ** 2.2) + Vector((0, 0, H * (t - .10 * t ** 3))) for t in (0, .22, .45, .68, .86, 1)]
        limb(V, F, pts, lambda t: .042 * (1 - .75 * t) + .004, 5)
        for t in (.42, .56, .68, .78, .88, .97):
            j = min(4, int(t * 5)); c = pts[j].lerp(pts[j + 1], t * 5 - j); yaw = r.uniform(0, 6.28); s = r.uniform(.42, .72)
            rt = Vector((math.cos(yaw), math.sin(yaw), 0)) * s; dn = Vector((out.x * .12 * r.random(), out.y * .12, -1)).normalized() * s * 2
            C.add(c + dn * .92 + Vector((0, 0, .15)), rt, -dn, (1, 0), Vector((math.cos(a), math.sin(a), 1.0)), .55 + .28 * t, .62 + .36 * t)
    t_ = mesh("trunk", V, F, mat("culm"), smooth=True); cube_uv(t_, 1.0); colorize(t_, lambda c, n: (.60 + .25 * -n.x) * (.45 + .55 * min(1, c.z / 2.2 + .2)))
    export([t_, C.obj("leaves")], "bamboo%d" % i)

for i in range(3):
    if not want("fern"): break
    r = random.Random(300 + i); C = Cards()
    for k in range(6 + i):
        a = k / (6 + i) * 6.28 + r.uniform(-.3, .3); d = Vector((math.cos(a), math.sin(a) * .8, 0)); s = r.uniform(.36, .52)
        C.add(d * .06 + Vector((0, 0, -.05)), Vector((-d.y, d.x, 0)) * s, d * .30 * s + Vector((0, 0, 1.45 * s)), (0, 1), d * .4 + Vector((0, 0, 1)), .42, .98, d * .62 * s)
    export([C.obj("leaves")], "fern%d" % i)

for i in range(2):
    if not want("shrub"): break
    r = random.Random(340 + i); C = Cards()
    for k in range(15):
        a = r.uniform(0, 6.28); q = r.uniform(.1, .62); p = Vector((math.cos(a) * q * 1.3, math.sin(a) * q, r.uniform(.05, .85) * (1.15 - q))); yaw = r.uniform(0, 6.28); s = r.uniform(.34, .52); pit = r.uniform(-.8, .2)
        rt = Vector((math.cos(yaw), math.sin(yaw), 0)) * s; up = Vector((-math.sin(yaw) * math.sin(pit), math.cos(yaw) * math.sin(pit), math.cos(pit))) * s * 2
        sh = .42 + .55 * min(1, p.z + .1); C.add(p - up * .3, rt, up, (0, 0), Vector((p.x, p.y, .9)), sh * .75, sh)
    export([C.obj("leaves")], "shrub%d" % i)

for i in range(2):
    if not want("creeper"): break
    r = random.Random(380 + i); C = Cards()
    for k in range(6):
        x = (k - 2.5) * .55 + r.uniform(-.25, .25); L = r.uniform(1.1, 3.0); y = r.uniform(-.3, .3); up = r.uniform(-.75, .55)
        C.add(Vector((x, y, up - L)), Vector((r.uniform(.42, .66), r.uniform(-.14, .14), 0)), Vector((0, 0, L)), (1, 1), Vector((0, -.5, .8)), .95, .55)
    export([C.obj("leaves")], "creeper%d" % i)


# ---------------------------------------------------------------- cliffs: a wall in strata, broken back into ledges
def cliff(name, W, H, seed, tri, notch=None):
    nx, nz = int(W / .22), int(H / .22); xs = np.linspace(-W / 2, W / 2, nx); zs = np.linspace(-1.2, H, nz); X, Z = np.meshgrid(xs, zs)
    warp = fbm(X / 5 + seed, Z / 9, seed, 4) * 1.1
    band = (Z + warp) / 2.3; fr = band - np.floor(band)
    hard = np.random.default_rng(seed).random(64)[np.clip(np.floor(band).astype(int) + 8, 0, 63)]
    Y = 1.5 * (Z / H) + .55 * hard - .55 * np.clip(fr * 5 - 4, 0, 1)                 # deeper toward the top; each bed stands out by its own amount
    joint = ridged(X / 4.6 + seed, Z / 11 + 3, seed + 3, 4); Y += 1.7 * np.clip(joint - .50, 0, 1) ** 1.1       # vertical joints
    Y += .42 * fbm(X / 1.5, Z / 1.1 + seed, seed + 9, 5) + 1.1 * fbm(X / 8 + seed, Z / 14, seed + 5, 3)
    e = np.clip(np.abs(X) / (W / 2), 0, 1); Y += 2.6 * np.clip((e - .74) / .26, 0, 1) ** 1.6
    top = H * (1 - .16 * (.5 + .5 * fbm(X / 6 + seed * 2, 0 * X, seed + 6, 4)) - .10 * e ** 3)
    if notch:
        w, lip, ledge = notch; q = np.clip(1 - (np.abs(X + .35 * np.sin(Z * .7)) / w) ** 4, 0, 1)
        top = top * (1 - q) + lip * q; Y += q * (1.5 * (Z > ledge) + .55)
    over = np.clip(Z - top, 0, None); turn = np.clip((e - .55) / .45, 0, 1) ** 1.3          # at its ends the flat top rounds down behind, instead of ending as a thin slab
    Zf = np.minimum(Z, top + .12 * over) - 1.5 * over * turn; Y = Y + over * 1.7 * (1 - .55 * turn)
    V = np.stack([X.ravel(), Y.ravel(), Zf.ravel()], 1); i = np.arange((nz - 1) * nx).reshape(nz - 1, nx)[:, :-1].ravel()
    F = np.stack([i, i + 1, i + nx + 1, i + nx], 1).tolist()
    o = mesh(name, V.tolist(), F, mat("rock"), smooth=True)
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = o; o.select_set(True)
    blur = Y.copy()                                    # how far each point lies behind its neighbourhood
    for ax_ in (0, 1):
        pad = np.concatenate([np.repeat(np.take(blur, [0], ax_), 8, ax_), blur, np.repeat(np.take(blur, [-1], ax_), 8, ax_)], ax_); cs = np.cumsum(pad, ax_)
        blur = (np.take(cs, range(16, pad.shape[ax_]), ax_) - np.take(cs, range(0, pad.shape[ax_] - 16), ax_)) / 16
    cav = blur - Y
    md = o.modifiers.new("d", "DECIMATE"); md.ratio = tri / (2 * len(F)); bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=3.4)
    bpy.ops.mesh.set_sharpness_by_angle(angle=math.radians(42)); bpy.ops.object.mode_set(mode="OBJECT")

    def sh(c, n):
        a = int(np.clip((c.x + W / 2) / W * (nx - 1), 0, nx - 1)); b = int(np.clip((c.z + 1.2) / (H + 1.2) * (nz - 1), 0, nz - 1))
        return (.52 + .75 * float(np.clip(cav[b, a], -.35, .45)) + .20 * n.z) * (.60 + .40 * min(1, max(0, c.z / 2.5 + .3)))
    colorize(o, sh); export([o], name)
    if notch:                                          # and the water that comes down it, lying just clear of the rock
        w, lip, ledge = notch; mid = np.abs(xs) < w * .6; front = Y[:, mid].min(axis=1); V, F, UV = [], [], []
        rows = np.concatenate([[lip + .25], np.linspace(lip, -.2, 40)]); out = 1e9; run = 0.0; last = None
        for k, h in enumerate(rows):
            here = float(np.interp(h, zs, front)) - .16
            out = min(out if out < 1e8 else here + .9, here + (.9 if k == 0 else 0)) - (.012 if k else 0)
            if last is not None: run += math.hypot(out - last[0], h - last[1])
            last = (out, h); half = 1.75 + .75 * (1 - h / lip) + .12 * math.sin(h * 2.1)
            for j in range(7): t = j / 6; V.append((half * (2 * t - 1) + .25 * math.sin(h * .7), out + .30 * (2 * t - 1) ** 2, float(h))); UV.append((t, run))
        for k in range(len(rows) - 1):
            for j in range(6): a = k * 7 + j; F.append((a + 7, a + 8, a + 1, a))
        o = mesh("water", V, F, mat("water"), smooth=True); uv = o.data.uv_layers.new(name="UVMap")
        for l in o.data.loops: uv.data[l.index].uv = UV[l.vertex_index]
        print("[hills] water front", round(V[0][1], 2), "->", round(V[-1][1], 2)); export([o], "fallswater", hills)


for i, (W, H) in enumerate(((17, 11), (15, 14), (20, 9))):
    if want("cliff"): cliff("cliff%d" % i, W, H, 60 + i * 7, 1500)
if want("fallscliff"): cliff("fallscliff", 46, 17, 91, 5200, (3.6, 12.8, 5.4))


def tube_obj(name, pts, rad, seg, m, shade=lambda c, n: .75):
    V, F = [], []; limb(V, F, pts, rad if callable(rad) else (lambda t: rad), seg); n = len(pts)
    F += [tuple(range(seg))[::-1], tuple(range((n - 1) * seg, n * seg))]
    o = mesh(name, V, F, mat(m), smooth=True); cube_uv(o, 1.0); colorize(o, shade); return o


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); objs[0].name = name; return objs[0]


if want("deadwood"):
    r = random.Random(5); V, F = [], []
    limb(V, F, [Vector((-2.7 + 5.4 * t, .10 * math.sin(t * 5), .30 + .05 * math.sin(t * 9))) for t in np.linspace(0, 1, 9)], lambda t: .34 - .07 * t + .03 * math.sin(t * 21), 10)
    for x, a in ((-1.2, .6), (.4, -.8), (1.5, .4)): limb(V, F, [Vector((x, 0, .45)), Vector((x + .15, a * .35, .85)), Vector((x + .22, a * .6, 1.0))], lambda t: .07 * (1 - .7 * t), 5)
    V_n = len(V); F += [tuple(range(10))[::-1], tuple(range(80, 90))]
    o = mesh("trunk", V, F, mat("bark"), smooth=True); cube_uv(o, 1.0); colorize(o, lambda c, n: .42 + .34 * n.z + .1); export([o], "deadwood0")

# ---------------------------------------------------------------- made things
lit = lambda c, n: .62 + .26 * n.z - .10 * n.x
P = lambda *a: Vector(a)


def stick(a, b, r=.05, m="bamboo", seg=6): return tube_obj("s", [a, a.lerp(b, .5), b], r, seg, m, lambda c, n: .66 + .24 * n.z - .08 * n.x)


def box(c, s, m, yaw=0.0):
    b = Builder(); b.box((c[0], c[1], c[2]), s, yaw); b.f.append((3, 2, 1, 0)); o = b.obj("b", mat(m)); cube_uv(o, 1.0); colorize(o, lit); return o


if want("machan"):                                     # an archers' platform lashed up among the trees: floor at 3.6 m
    r = random.Random(9); g = []
    for x, y in ((-1.5, -.75), (1.5, -.75), (-1.45, .8), (1.45, .8)): g.append(stick(P(x * 1.12, y * 1.15, -.6), P(x * .94, y * .96, 4.75 if y > 0 else 4.6), .075, "bark", 7))
    for y in (-.8, .8): g.append(stick(P(-1.85, y, 3.42), P(1.85, y, 3.46), .060))
    for k in range(17): g.append(stick(P(-1.72 + k * .215, -1.05 + r.uniform(-.08, .08), 3.53), P(-1.72 + k * .215 + r.uniform(-.03, .03), 1.08 + r.uniform(-.08, .08), 3.53), .047))
    g += [stick(P(-1.7, -.9, 4.18), P(1.72, -.9, 4.20), .038), stick(P(-1.68, -.86, 1.1), P(1.55, -.80, 3.2), .042), stick(P(1.62, .85, 1.0), P(-1.5, .82, 3.1), .042)]
    for k in range(9): g.append(stick(P(1.62, -1.02, .25 + k * .38), P(2.12, -1.06, .27 + k * .38), .028, "bamboo", 5))      # its ladder
    g += [stick(P(1.66, -1.02, -.2), P(1.62, -1.0, 3.7), .036), stick(P(2.10, -1.06, -.2), P(2.06, -1.02, 3.9), .036)]
    for x, y in ((-1.5, -.8), (1.5, -.8), (-1.42, .8), (1.42, .8)): g.append(tube_obj("rope", [P(x, y, 3.34), P(x, y, 3.44), P(x, y, 3.54)], .105, 8, "rope"))
    V, F = [], []                                      # leafy screen along its front is added by the level; here a slanting thatch
    for a in range(9):
        for b in range(5):
            x = -2.05 + a * .5125; t = b / 4; V.append(P(x, 1.35 - 2.75 * t, 5.35 - .62 * t - .05 * ((a + b) % 2) - (.10 * r.random() if b == 4 else 0)))
    for a in range(8):
        for b in range(4): F.append((a * 5 + b, a * 5 + b + 1, (a + 1) * 5 + b + 1, (a + 1) * 5 + b))
    o = mesh("thatch", V, F, mat("thatch")); sol = o.modifiers.new("s", "SOLIDIFY"); sol.thickness = .13; bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier="s")
    cube_uv(o, .5); colorize(o, lambda c, n: .60 + .28 * n.z + .12 * math.sin(c.x * 31)); g.append(o)
    for x, y in ((-1.5, -.8), (1.5, -.8), (-1.42, .8), (1.42, .8)): g.append(stick(P(x * .94, y, 4.5), P(x * .94, y, 5.2 if y > 0 else 4.95), .055, "bark"))
    export([join(g, "machan")], "machan", hills)
if want("bridge_post"):
    g = [stick(P(0, s * 1.0, -1.2), P(0, s * .96, 1.55), .11, "bark", 8) for s in (-1, 1)] + [stick(P(-1.6, s * 1.3, -.6), P(0, s * .97, 1.25), .04, "rope") for s in (-1, 1)]
    g += [tube_obj("w", [P(0, s * .965, 1.12), P(0, s * .965, 1.22), P(0, s * .965, 1.32)], .135, 8, "rope") for s in (-1, 1)] + [stick(P(0, -1.25, -.06), P(0, 1.25, -.06), .09, "bark", 7)]
    export([join(g, "post")], "bridge_post", hills)
if want("plank"):
    g = [stick(P(-.085, -.78, 0), P(-.085, .78, .012), .052), stick(P(.03, -.80, .01), P(.03, .75, 0), .048), stick(P(.13, -.75, 0), P(.13, .79, .008), .050)]
    export([join(g, "plank")], "plank", hills)
if want("log"):
    o = tube_obj("log", [P(0, -1.9 + 3.8 * t, .012 * math.sin(t * 9)) for t in np.linspace(0, 1, 6)], lambda t: .27 + .02 * math.sin(t * 13), 11, "bark", lambda c, n: .62 - .10 * n.x + .1 * math.sin(c.y * 7))
    r_ = [tube_obj("e", [P(0, s * 1.90, 0), P(0, s * 1.915, 0)], .245, 11, "cut", lambda c, n: .9) for s in (-1, 1)]
    export([join([o] + r_, "log")], "log", hills)
if want("sacks"):
    r = random.Random(3); g = []
    for x, y, z, yaw in ((-1.05, 0, .19, .12), (.08, .10, .19, -.10), (1.20, -.05, .19, .16), (-.50, .06, .53, .05), (.62, 0, .53, -.14), (.05, .05, .87, .08), (-1.75, -.42, .19, 1.15), (1.95, .30, .19, .85), (.35, -.62, .19, .35)):
        V, F = [], []; ca, sa = math.cos(yaw), math.sin(yaw)
        prof = (.42, .30, .74, .95, 1.0, .97, .94, .72, .28, .40)          # tied ears, then the full belly of the sack
        for a in range(10):
            t = a / 9 * 2 - 1; t = (abs(t) ** .8) * (1 if t > 0 else -1); q = prof[a]
            for b in range(12):
                an = b / 12 * 6.2832; cu = lambda v: abs(v) ** .72 * (1 if v > 0 else -1)
                px, py, pz = .54 * t, .30 * q * cu(math.cos(an)) * (1 + .05 * math.sin(3 * an + x * 9)), .20 * (q if a not in (0, 9) else .16) * cu(math.sin(an)) * (1 + .10 * math.sin(a * 2.3 + x * 5))
                V.append(P(x + px * ca - py * sa, y + px * sa + py * ca, z + max(pz, -.19) - .05 * (1 - t * t) + (.05 if a in (0, 9) else 0)))
        for a in range(9):
            for b in range(12): F.append((a * 12 + b, a * 12 + (b + 1) % 12, (a + 1) * 12 + (b + 1) % 12, (a + 1) * 12 + b))
        F += [tuple(range(12))[::-1], tuple(range(108, 120))]
        o = mesh("sack", V, F, mat("jute"), smooth=True); cube_uv(o, .6); colorize(o, lambda c, n, z=z: (.66 + .30 * n.z) * (1 if c.z > .12 else .7)); g.append(o)
    export([join(g, "sacks")], "sacks", hills)
print("[hills] done", flush=True)
