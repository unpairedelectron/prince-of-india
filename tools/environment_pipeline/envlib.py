"""Shared helpers for AJEYA's environment art (Blender 4.2 as a Python module).

Everything here is generated geometry; the only outside art is a few CC0 Poly
Haven textures (dry_ground_rocks, excavated_soil_wall, yellow_stone_wall).
"""
import math, os, random
import numpy as np
import bpy
from mathutils import Vector, Matrix

TEX = os.environ.get("AJEYA_TEX", "/home/user/zuujis-cc0")
SOIL = TEX + "/polyhaven-textures-ground-and-terrain-2/dry_ground_rocks/2k/dry_ground_rocks_diff_2k.jpg"
CLIFF = TEX + "/polyhaven-textures-ground-and-terrain-2/excavated_soil_wall/2k/excavated_soil_wall_diff_2k.jpg"
WALL = TEX + "/polyhaven-textures-brick-and-block-4/yellow_stone_wall/2k/yellow_stone_wall_diff_2k.jpg"


# ---------------------------------------------------------------- noise
def gnoise(x, y, seed):
    """2D gradient noise on arrays, about -1..1."""
    rng = np.random.default_rng(seed)
    perm = rng.permutation(1024)
    ang = rng.random(1024) * 2 * np.pi
    gx, gy = np.cos(ang), np.sin(ang)
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    xf, yf = x - xi, y - yi
    u, v = xf ** 3 * (xf * (xf * 6 - 15) + 10), yf ** 3 * (yf * (yf * 6 - 15) + 10)

    def g(ix, iy, dx, dy):
        h = perm[(perm[ix & 1023] + iy) & 1023]
        return gx[h] * dx + gy[h] * dy
    a, b = g(xi, yi, xf, yf), g(xi + 1, yi, xf - 1, yf)
    c, d = g(xi, yi + 1, xf, yf - 1), g(xi + 1, yi + 1, xf - 1, yf - 1)
    return ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v) * 1.5


def fbm(x, y, seed, octaves=5, gain=0.5):
    s, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        s = s + amp * gnoise(x * 2 ** o, y * 2 ** o, seed + o)
        tot += amp
        amp *= gain
    return s / tot


def ridged(x, y, seed, octaves=6, gain=0.52):
    """Eroded ridgelines: each octave is weighted by the one before."""
    s, amp, w, tot = 0.0, 1.0, 1.0, 0.0
    for o in range(octaves):
        n = (1.0 - np.abs(gnoise(x * 2 ** o, y * 2 ** o, seed + o * 7))) ** 2
        s = s + amp * n * w
        w = np.clip(n * 1.6, 0, 1)
        tot += amp
        amp *= gain
    return s / tot


# ---------------------------------------------------------------- scene
def reset(samples=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    return sc


def light(sc, sun=(1.0, 0.74, 0.46), energy=4.2, elev=24, azim=-58, amb=(0.42, 0.47, 0.68), amb_e=0.62):
    """Golden hour: low warm sun from the left, cool sky fill."""
    l = bpy.data.lights.new("sun", "SUN")
    l.color, l.energy, l.angle = sun, energy, math.radians(1.6)
    o = bpy.data.objects.new("sun", l)
    d = Vector((-math.cos(math.radians(elev)) * math.sin(math.radians(azim)), math.cos(math.radians(elev)) * math.cos(math.radians(azim)), -math.sin(math.radians(elev))))
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("-Z", "Y")
    sc.collection.objects.link(o)
    bg = sc.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*amb, 1)
    bg.inputs[1].default_value = amb_e


def ortho(sc, cx, cz, width, res, tilt=5.0, y=-900):
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = width
    cam.clip_end = 5000
    o = bpy.data.objects.new("cam", cam)
    t = math.radians(tilt)
    o.location = (cx, y, cz + math.tan(t) * -y)
    o.rotation_euler = (math.radians(90) - t, 0, 0)
    sc.collection.objects.link(o)
    sc.camera = o
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100


def render(sc, path):
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("[env] rendered", path, flush=True)


# ---------------------------------------------------------------- materials
def _img(nt, path, scale, blend=0.35):
    tc = nt.nodes.new("ShaderNodeNewGeometry")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (scale,) * 3
    im = nt.nodes.new("ShaderNodeTexImage")
    im.image = bpy.data.images.load(path, check_existing=True)
    im.projection = "BOX"
    im.projection_blend = blend
    nt.links.new(tc.outputs["Position"], mp.inputs[0])
    nt.links.new(mp.outputs[0], im.inputs[0])
    return im


def terrain_mat(rock_scale=0.05, soil_scale=0.08, green=0.5, tint=(1, 1, 1)):
    """Cliff texture on steep faces, soil and dry scrub on the flats."""
    m = bpy.data.materials.new("terrain")
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    bs = N["Principled BSDF"]
    bs.inputs["Roughness"].default_value = 0.95
    bs.inputs["Specular IOR Level"].default_value = 0.1
    rock, soil = _img(nt, CLIFF, rock_scale), _img(nt, SOIL, soil_scale)
    geo = N.new("ShaderNodeNewGeometry")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(geo.outputs["Normal"], sep.inputs[0])
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.55, 0.8
    L.new(sep.outputs["Z"], ramp.inputs[0])
    mix = N.new("ShaderNodeMixRGB")
    L.new(ramp.outputs[0], mix.inputs[0]); L.new(rock.outputs[0], mix.inputs[1]); L.new(soil.outputs[0], mix.inputs[2])
    nz = N.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = 0.06, 8
    L.new(geo.outputs["Position"], nz.inputs["Vector"])
    r2 = N.new("ShaderNodeValToRGB")
    r2.color_ramp.elements[0].position, r2.color_ramp.elements[1].position = 0.45, 0.62
    L.new(nz.outputs[0], r2.inputs[0])
    mul = N.new("ShaderNodeMath"); mul.operation = "MULTIPLY"
    L.new(r2.outputs[0], mul.inputs[0]); L.new(ramp.outputs[0], mul.inputs[1])
    mul2 = N.new("ShaderNodeMath"); mul2.operation = "MULTIPLY"; mul2.inputs[1].default_value = green
    L.new(mul.outputs[0], mul2.inputs[0])
    g = N.new("ShaderNodeMixRGB")
    g.inputs[2].default_value = (0.105, 0.11, 0.035, 1)
    L.new(mul2.outputs[0], g.inputs[0]); L.new(mix.outputs[0], g.inputs[1])
    t = N.new("ShaderNodeMixRGB"); t.blend_type = "MULTIPLY"; t.inputs[0].default_value = 1; t.inputs[2].default_value = (*tint, 1)
    L.new(g.outputs[0], t.inputs[1]); L.new(t.outputs[0], bs.inputs["Base Color"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.7; bump.inputs["Distance"].default_value = 1.0
    L.new(rock.outputs[0], bump.inputs["Height"]); L.new(bump.outputs[0], bs.inputs["Normal"])
    return m


def tex_mat(name, path, scale, tint=(1, 1, 1), bump=0.5, dist=0.3):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bs = nt.nodes["Principled BSDF"]
    bs.inputs["Roughness"].default_value = 0.92
    bs.inputs["Specular IOR Level"].default_value = 0.1
    im = _img(nt, path, scale)
    t = nt.nodes.new("ShaderNodeMixRGB"); t.blend_type = "MULTIPLY"; t.inputs[0].default_value = 1; t.inputs[2].default_value = (*tint, 1)
    nt.links.new(im.outputs[0], t.inputs[1]); nt.links.new(t.outputs[0], bs.inputs["Base Color"])
    b = nt.nodes.new("ShaderNodeBump"); b.inputs["Strength"].default_value = bump; b.inputs["Distance"].default_value = dist
    nt.links.new(im.outputs[0], b.inputs["Height"]); nt.links.new(b.outputs[0], bs.inputs["Normal"])
    return m


def flat(name, c, rough=0.9, trans=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes["Principled BSDF"]
    bs.inputs["Base Color"].default_value = (*c, 1)
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Specular IOR Level"].default_value = 0.15
    if trans:
        bs.inputs["Transmission Weight"].default_value = trans
    return m


# ---------------------------------------------------------------- geometry
def mesh(name, verts, faces, mat=None, smooth=False, link=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    if mat:
        me.materials.append(mat)
    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if not link:
        return me
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def heightfield(name, x0, x1, y0, y1, step, fn, mat):
    xs, ys = np.arange(x0, x1 + step, step), np.arange(y0, y1 + step, step)
    X, Y = np.meshgrid(xs, ys)
    Z = fn(X, Y)
    n, m = len(xs), len(ys)
    V = np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1)
    i = np.arange((m - 1) * n).reshape(m - 1, n)[:, :-1].ravel()
    F = np.stack([i, i + 1, i + n + 1, i + n], 1)
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(V)); me.vertices.foreach_set("co", V.ravel().astype(np.float32))
    me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.ravel().astype(np.int32))
    me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 4, dtype=np.int32))
    me.polygons.foreach_set("use_smooth", np.ones(len(F), dtype=bool))
    me.update(calc_edges=True)
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


class Builder:
    """Collects boxes, prisms and domes into one mesh (a whole fort = one object)."""
    def __init__(self):
        self.v, self.f = [], []

    def add(self, vs, fs):
        k = len(self.v)
        self.v += vs
        self.f += [tuple(i + k for i in f) for f in fs]

    def box(self, c, s, yaw=0.0, taper=1.0):
        ca, sa = math.cos(yaw), math.sin(yaw)
        vs = []
        for z, t in ((0, 1.0), (1, taper)):
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                px, py = x * s[0] / 2 * t, y * s[1] / 2 * t
                vs.append((c[0] + px * ca - py * sa, c[1] + px * sa + py * ca, c[2] + z * s[2]))
        self.add(vs, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)])

    def lathe(self, c, prof, seg=20):
        vs, fs = [], []
        for r, z in prof:
            for i in range(seg):
                a = 2 * math.pi * i / seg
                vs.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + z))
        for j in range(len(prof) - 1):
            for i in range(seg):
                k = (i + 1) % seg
                fs.append((j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i))
        self.add(vs, fs)

    def merlon(self, c, w, h, d, yaw):
        """Kangura: the pointed, leaf-shaped battlement of Rajput forts."""
        ca, sa = math.cos(yaw), math.sin(yaw)
        prof = [(-.5, 0), (.5, 0), (.5, .5), (.34, .74), (0, 1), (-.34, .74), (-.5, .5)]
        vs = []
        for dy in (-d / 2, d / 2):
            for px, pz in prof:
                vs.append((c[0] + px * w * ca - dy * sa, c[1] + px * w * sa + dy * ca, c[2] + pz * h))
        n = len(prof)
        self.add(vs, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])

    def wall(self, a, b, h, th=3.0, mer=2.2, low=8.0):
        a, b = Vector(a), Vector(b)
        d = b - a
        L = math.hypot(d.x, d.y)
        yaw = math.atan2(d.y, d.x)
        n = max(1, int(L / mer))
        for i in range(n):         # stepped along the slope, like Kumbhalgarh's wall
            p = a + d * ((i + 0.5) / n)
            self.box((p.x, p.y, p.z - low), (L / n * 1.02, th, h + low), yaw)
            self.merlon((p.x, p.y, p.z + h), L / n * 0.86, mer * 0.95, th * 0.4, yaw)

    def bastion(self, c, r, h, low=10.0, mer=None):
        """Round bastion with a battered base, string course and battlements."""
        self.lathe((c[0], c[1], c[2] - low), [(r * 1.28, 0), (r * 1.05, low + h * 0.55), (r * 1.1, low + h * 0.57), (r * 1.1, low + h * 0.62), (r, low + h * 0.63), (r * 1.02, low + h), (0, low + h)], 24)
        n = max(8, int(2 * math.pi * r / (mer or 2.0)))
        for i in range(n):
            a = 2 * math.pi * i / n
            self.merlon((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + h), 2 * math.pi * r / n * 0.84, (mer or 2.0), 0.7, a + math.pi / 2)

    def chhatri(self, c, r, cols=8):
        """Domed pavilion on slender columns."""
        self.lathe(c, [(r * 1.25, 0), (r * 1.25, r * 0.25), (0, r * 0.25)], 16)
        for i in range(cols):
            a = 2 * math.pi * i / cols
            self.box((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + r * 0.25), (r * 0.17, r * 0.17, r * 1.5))
        z = c[2] + r * 1.75
        self.lathe((c[0], c[1], z), [(r * 1.55, 0), (r * 1.6, r * 0.08), (r * 1.1, r * 0.25)], 20)
        self.lathe((c[0], c[1], z), [(r * 1.08, r * .2), (r * 1.12, r * .45), (r * 1.0, r * .8), (r * .72, r * 1.12), (r * .32, r * 1.32), (r * .08, r * 1.42), (r * .1, r * 1.6), (0, r * 1.95)], 20)

    def palace(self, c, w, d, floors, fh=5.0, yaw=0.0):
        """Stepped palace block with rows of arched, shadowed windows."""
        dark = []
        z = c[2]
        ca, sa = math.cos(yaw), math.sin(yaw)
        for k in range(floors):
            ww, dd = w * (1 - 0.13 * k), d * (1 - 0.13 * k)
            low = 14 if k == 0 else 0
            self.box((c[0], c[1], z - low), (ww, dd, fh + low), yaw)
            self.box((c[0], c[1], z + fh - 0.5), (ww * 1.05, dd * 1.05, 0.5), yaw)      # chhajja (eave)
            n = max(2, int(ww / 3.4))
            for i in range(n):
                x = (i + 0.5) / n * ww - ww / 2
                y = -dd / 2 - 0.02
                dark.append(((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca, z + fh * 0.25), 1.25, fh * 0.5, yaw))
            z += fh
        return z, dark

    def obj(self, name, mat):
        return mesh(name, self.v, self.f, mat)


def windows(name, items, mat):
    b = Builder()
    for c, w, h, yaw in items:
        b.merlon(c, w, h, 0.5, yaw)
    return b.obj(name, mat)


def tree_mesh(seed, h=6.0, kind="babool", leaves=2600, leaf=0.17):
    """A tree with real branches and leaf quads; returns (trunk mesh, leaf mesh)."""
    rnd = random.Random(seed)
    tv, tf, tips = [], [], []

    def limb(p, d, L, r, depth):
        segs = 4
        ring = []
        q = p.copy()
        dd = d.normalized()
        for s in range(segs + 1):
            rr = r * (1 - 0.45 * s / segs)
            side = dd.orthogonal().normalized()
            up = dd.cross(side)
            idx = []
            for i in range(6):
                a = i / 6 * 2 * math.pi
                tv.append(q + side * math.cos(a) * rr + up * math.sin(a) * rr)
                idx.append(len(tv) - 1)
            ring.append(idx)
            if s < segs:
                q = q + dd * (L / segs)
                dd = (dd + Vector((rnd.uniform(-.28, .28), rnd.uniform(-.28, .28), rnd.uniform(-.05, .18)))).normalized()
        for s in range(segs):
            for i in range(6):
                k = (i + 1) % 6
                tf.append((ring[s][i], ring[s][k], ring[s + 1][k], ring[s + 1][i]))
        if depth == 0:
            tips.append(q)
            return
        if depth == 1:
            tips.append(q)
        n = 3 if depth > 1 else 4
        a0 = rnd.random() * 6.28
        for i in range(n):
            a = a0 + i / n * 6.28 + rnd.uniform(-.4, .4)
            sp = rnd.uniform(.75, 1.25) if kind == "babool" else rnd.uniform(.5, .9)
            nd = (dd * 0.8 + Vector((math.cos(a) * sp, math.sin(a) * sp, rnd.uniform(0.05, .4)))).normalized()
            limb(q, nd, L * rnd.uniform(.6, .8), r * 0.5, depth - 1)
    limb(Vector((0, 0, 0)), Vector((rnd.uniform(-.25, .25), rnd.uniform(-.2, .2), 1)), h * 0.36, h * 0.035, 3)
    lv, lf = [], []
    per = max(1, leaves // len(tips))
    for t in tips:
        cr = h * rnd.uniform(.09, .15)
        for _ in range(per):
            u = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized() * cr * rnd.random() ** .4
            u.z *= 0.55
            p = t + u
            n = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(.6, 1))).normalized()
            s = n.orthogonal().normalized() * leaf * rnd.uniform(.6, 1.2)
            q = n.cross(s) * .55
            k = len(lv)
            lv += [p - s, p + q, p + s, p - q]
            lf.append((k, k + 1, k + 2, k + 3))
    return (tv, tf), (lv, lf)


def make_trees(n, h, bark, leafs, leaves=2600, leaf=0.17, seed0=0):
    out = []
    for i in range(n):
        (tv, tf), (lv, lf) = tree_mesh(seed0 + i, h, leaves=leaves, leaf=leaf)
        k = len(tv)
        me = bpy.data.meshes.new("tree%d" % i)
        me.from_pydata([tuple(v) for v in tv + lv], [], tf + [tuple(a + k for a in f) for f in lf])
        me.materials.append(bark); me.materials.append(leafs[i % len(leafs)])
        me.polygons.foreach_set("material_index", [0] * len(tf) + [1] * len(lf))
        me.update()
        out.append(me)
    return out


def scatter(meshes, pts, smin=0.7, smax=1.3, seed=1):
    rnd = random.Random(seed)
    for p in pts:
        o = bpy.data.objects.new("inst", rnd.choice(meshes))
        s = rnd.uniform(smin, smax)
        o.matrix_world = Matrix.Translation(p) @ Matrix.Rotation(rnd.random() * 6.28, 4, "Z") @ Matrix.Diagonal((s, s, s * rnd.uniform(.85, 1.1), 1))
        bpy.context.scene.collection.objects.link(o)
