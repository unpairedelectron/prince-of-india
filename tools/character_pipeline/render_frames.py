"""Render a strip of frames of one action. usage: render_frames.py in_anim.blend action out.png f1,f2,..."""
import sys, bpy
from mathutils import Vector
inp, action, out, frames = sys.argv[-4], sys.argv[-3], sys.argv[-2], [int(x) for x in sys.argv[-1].split(",")]
bpy.ops.wm.open_mainfile(filepath=inp)
sc = bpy.context.scene
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
for t in rig.animation_data.nla_tracks:
    t.mute = t.name != action
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 12
sc.render.resolution_x = 360; sc.render.resolution_y = 520
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.58, 0.55, 1)
l = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sc.collection.objects.link(l); l.data.energy = 4
l.rotation_euler = (0.6, 0.3, 0.8)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 45
cam.location = Vector((4.2, -1.6, 1.0))
cam.rotation_euler = (Vector((0, 0, 0.95)) - cam.location).to_track_quat("-Z", "Y").to_euler()
from PIL import Image
ims = []
for f in frames:
    sc.frame_set(f)
    sc.render.filepath = out + ".f%d.png" % f
    bpy.ops.render.render(write_still=True)
    ims.append(Image.open(sc.render.filepath))
W = Image.new("RGB", (360 * len(ims), 520))
for i, im in enumerate(ims):
    W.paste(im.convert("RGB"), (360 * i, 0))
W.save(out)
print("strip", out)
