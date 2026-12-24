"""Render a front 3/4 preview of a built character .blend. usage: render_preview.py in.blend out.png"""
import sys, math, bpy
from mathutils import Vector
inp, out = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.open_mainfile(filepath=inp)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 48
sc.render.resolution_x = 720
sc.render.resolution_y = 960
sc.render.film_transparent = False
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.5, 0.45, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
top = max((o.matrix_world @ Vector(c)).z for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 60
target = Vector((0, 0, top * 0.55))
cam.location = Vector((1.9, -3.4, top * 0.62))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
for loc, e in (((3, -3, 4), 4.0), ((-3, -2, 2), 1.5), ((0, 3, 3), 2.0)):
    l = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sc.collection.objects.link(l)
    l.data.energy = e; l.location = loc
    l.rotation_euler = (Vector((0, 0, 1)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print("rendered", out)
