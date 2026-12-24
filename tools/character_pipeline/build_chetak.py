# Builds Chetak from the CC0 Quaternius horse: smoother body, dapple-grey coat,
# red-and-gold caparison, saddle, bridle, saffron plume, and a "Seat" marker
# on the Torso bone for the rider. Usage: build_chetak.py -- in.glb caparison.png out.glb
import bpy, bmesh, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
src, tex, out = a[0], a[1], a[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in list(bpy.data.objects):
    if o.name.startswith("Icosphere"):
        bpy.data.objects.remove(o)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
horse = bpy.data.objects["Horse"]
# --- clean animations: keep the 'AnimalArmature|X' actions, simple names
arm.animation_data.action = None
for t in list(arm.animation_data.nla_tracks):
    arm.animation_data.nla_tracks.remove(t)
rename = {"Gallop": "gallop", "Gallop_Jump": "gallop_jump", "Walk": "walk", "Idle": "idle", "Idle_2": "idle2",
          "Idle_Headlow": "idle_headlow", "Jump_toIdle": "jump", "Death": "death", "Attack_Kick": "rear",
          "Attack_Headbutt": "headbutt", "Idle_HitReact_Left": "hit_l", "Idle_HitReact_Right": "hit_r", "Eating": "eat"}
for act in list(bpy.data.actions):
    if not act.name.startswith("AnimalArmature|"):
        bpy.data.actions.remove(act)
        continue
    base = act.name.split("|")[1].replace("_AnimalArmature", "")
    act.name = rename.get(base, base.lower())
    act.use_fake_user = True
    tr = arm.animation_data.nla_tracks.new()
    tr.name = act.name
    tr.strips.new(act.name, 0, act)
    tr.mute = True
# --- coat: dapple grey ("Neela" Chetak)
def setc(name, rgb, rough=0.7):
    m = bpy.data.materials[name]
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.0
setc("Main", (0.17, 0.19, 0.24))
setc("Main_Light", (0.30, 0.32, 0.37))
setc("Main_Dark", (0.08, 0.09, 0.12))
setc("Hair", (0.06, 0.06, 0.07), 0.5)
setc("Muzzle", (0.10, 0.10, 0.11))
setc("Hooves", (0.10, 0.09, 0.08), 0.4)
# --- smoother body (keeps the skin weights)
bpy.context.view_layer.objects.active = horse
horse.select_set(True)
_bm = bmesh.new()
_bm.from_mesh(horse.data)
bmesh.ops.remove_doubles(_bm, verts=_bm.verts, dist=0.0005)
_bm.to_mesh(horse.data)
_bm.free()
sub = horse.modifiers.new("sub", 'SUBSURF')
sub.levels = 1
sub.render_levels = 1
# move armature modifier after subsurf? subsurf must come first
while horse.modifiers[0].name != "sub":
    bpy.ops.object.modifier_move_up(modifier="sub")
bpy.ops.object.modifier_apply(modifier="sub")
for p in horse.data.polygons:
    p.use_smooth = True
mw = horse.matrix_world
verts = [mw @ v.co for v in horse.data.vertices]
def top_z(y, half=0.12):
    zs = [v.z for v in verts if abs(v.x) < half and abs(v.y - y) < 0.12]
    return max(zs) if zs else 3.0
seat_y = -0.15
seat_z = top_z(seat_y)
print("SEAT", seat_y, seat_z)

def mat(name, rgb, rough=0.6, metal=0.0, image=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if image:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(image)
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    return m

def shell(name, region, offset, material, uv=None, planes=()):
    """Copies the horse faces inside region(co) and pushes them out along the normals."""
    me = horse.data
    keep = set(i for i, v in enumerate(verts) if region(v))
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    dl = bm.verts.layers.deform.active
    kill = [f for f in bm.faces if not any(v.index in keep for v in f.verts)]
    bmesh.ops.delete(bm, geom=kill, context='FACES_ONLY')
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context='VERTS')
    inv = horse.matrix_world.inverted()
    for co, nrm in planes:     # world-space planes; keeps the side the normal points to
        lco = inv @ Vector(co)
        ln = (inv.to_3x3() @ Vector(nrm)).normalized()
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=lco, plane_no=ln, clear_inner=True)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context='VERTS')
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * (offset / horse.matrix_world.to_scale()[0])
    nm = bpy.data.meshes.new(name)
    bm.to_mesh(nm)
    bm.free()
    nm.materials.clear()
    nm.materials.append(material)
    for p in nm.polygons:
        p.material_index = 0
        p.use_smooth = True
    ob = bpy.data.objects.new(name, nm)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = horse.parent
    ob.matrix_world = horse.matrix_world.copy()
    for vg in horse.vertex_groups:
        ob.vertex_groups.new(name=vg.name)
    md = ob.modifiers.new("Armature", 'ARMATURE')
    md.object = arm
    if uv:
        nm.uv_layers.new(name="UVMap")
        lay = nm.uv_layers.active.data
        for poly in nm.polygons:
            for li in poly.loop_indices:
                co = ob.matrix_world @ nm.vertices[nm.loops[li].vertex_index].co
                lay[li].uv = uv(co)
    return ob

body_top = seat_z
# caparison: torso blanket down to near the belly
y0, y1 = -1.30, 1.05
zb = body_top - 1.12
cap_mat = mat("Caparison", (1, 1, 1), 0.85, 0.0, tex)
def cap_region(v):
    return y0 < v.y < y1 and v.z > zb
def cap_uv(co):
    u = (co.y - y0) / (y1 - y0)
    if co.x < 0:
        u = 1.0 - u
    return (u, (co.z - zb) / (body_top - zb) * 0.95)
shell("Caparison", cap_region, 0.035, cap_mat, cap_uv,
      [((0, 0, zb), (0, 0, 1)), ((0, y0, 0), (0, 1, 0)), ((0, y1, 0), (0, -1, 0))])
# saddle
sad_mat = mat("Saddle", (0.28, 0.10, 0.05), 0.45)
shell("Saddle", lambda v: -0.62 < v.y - seat_y < 0.55 and v.z > body_top - 0.38, 0.11, sad_mat, None,
      [((0, 0, body_top - 0.38), (0, 0, 1)), ((0, seat_y - 0.62, 0), (0, 1, 0)), ((0, seat_y + 0.55, 0), (0, -1, 0))])
# saddle pad (gold edge) slightly wider
pad_mat = mat("SaddlePad", (0.80, 0.58, 0.20), 0.35, 0.6)
shell("SaddlePad", lambda v: -0.72 < v.y - seat_y < 0.66 and v.z > body_top - 0.48, 0.06, pad_mat, None,
      [((0, 0, body_top - 0.48), (0, 0, 1)), ((0, seat_y - 0.72, 0), (0, 1, 0)), ((0, seat_y + 0.66, 0), (0, -1, 0))])
# bridle: bands around the head
head = arm.data.bones["Head"]
hp = arm.matrix_world @ head.head_local
# head axis: from head joint to the furthest forward-down vertex weighted to Head
hg = horse.vertex_groups["Head"].index
hv = [verts[v.index] for v in horse.data.vertices if any(g.group == hg and g.weight > 0.5 for g in v.groups)]
tip = min(hv, key=lambda c: c.y)
axis = (tip - hp)
L = axis.length
axis.normalize()
strap = mat("Bridle", (0.55, 0.08, 0.06), 0.4)
gold = mat("Gold", (0.85, 0.62, 0.22), 0.3, 0.8)
def ring(t0, t1):
    return [(tuple(hp + axis * (L * t0)), tuple(axis)), (tuple(hp + axis * (L * t1)), tuple(-axis))]
shell("Noseband", lambda v: 0.58 < (v - hp).dot(axis) / L < 0.70 and (v - hp).length < L * 1.1, 0.025, strap, None, ring(0.60, 0.67))
shell("Browband", lambda v: 0.18 < (v - hp).dot(axis) / L < 0.28 and (v - hp).length < L * 0.6, 0.025, gold, None, ring(0.20, 0.25))
# plume (kalgi) on the poll, saffron
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.16, location=hp + Vector((0, 0.05, 0.42)), segments=12, ring_count=8)
pl = bpy.context.active_object
pl.name = "Plume"
pl.scale = (0.45, 0.8, 1.9)
pl.rotation_euler = (math.radians(-25), 0, 0)
pl.data.materials.append(mat("PlumeMat", (0.95, 0.45, 0.08), 0.6))
bpy.ops.mesh.primitive_cylinder_add(radius=0.07, depth=0.12, location=hp + Vector((0, 0.0, 0.14)), vertices=10)
pb = bpy.context.active_object
pb.name = "PlumeBase"
pb.data.materials.append(gold)
for o in (pl, pb):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.parent = horse.parent
    o.matrix_parent_inverse = horse.parent.matrix_world.inverted() if horse.parent else o.matrix_parent_inverse
    vg = o.vertex_groups.new(name="Head")
    vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    md = o.modifiers.new("Armature", 'ARMATURE')
    md.object = arm
    for p in o.data.polygons:
        p.use_smooth = True
# seat marker on the Torso bone
seat = bpy.data.objects.new("Seat", None)
bpy.context.scene.collection.objects.link(seat)
seat.parent = arm
seat.parent_type = 'BONE'
seat.parent_bone = "Torso2"
seat.matrix_world = __import__("mathutils").Matrix.Translation(Vector((0, seat_y, seat_z + 0.09)))
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True,
                          export_animation_mode='NLA_TRACKS', export_force_sampling=True,
                          export_image_format='AUTO')
print("DONE", out)
