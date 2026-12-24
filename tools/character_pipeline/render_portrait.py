import sys, bpy
from mathutils import Vector
inp, out = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.open_mainfile(filepath=inp)
sc = bpy.context.scene
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 64
sc.render.resolution_x = 1024; sc.render.resolution_y = 1024
sc.render.film_transparent = True
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.9, 0.6, 0.35, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
head = rig.matrix_world @ rig.data.bones["Head"].head_local
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 85
target = head + Vector((0, 0, 0.02))
cam.location = head + Vector((0.55, -1.35, 0.12))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
for loc, e, col in (((2, -3, 3), 4.5, (1, 0.85, 0.65)), ((-3, -1, 1.5), 1.2, (0.6, 0.7, 1.0)), ((0, 3, 2.5), 3.0, (1, 0.7, 0.4))):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); sc.collection.objects.link(l)
    l.data.energy = e; l.data.color = col
    l.rotation_euler = (Vector((0, 0, 1.5)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
