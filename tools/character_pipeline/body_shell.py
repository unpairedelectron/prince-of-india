"""Saves the whole MakeHuman body (the game models lack what clothes hide), so
tailor.py can cut fitted cloth from it.
   python -I body_shell.py -- <character_anim.blend> <out.npz>"""
import bpy, sys, numpy as np
src, out = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=src)
o = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.endswith("_body"))
N = 13380                                        # hm08: the body itself; the rest are fitting helpers
for m in o.modifiers: m.show_viewport = False
me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
co = np.array([(o.matrix_world @ v.co)[:] for v in me.vertices][:N], np.float32)
F = [tuple(p.vertices) for p in me.polygons if max(p.vertices) < N]
F = np.array([f if len(f) == 4 else f + (f[-1],) for f in F], np.int32)
names = [g.name for g in o.vertex_groups]
bones = {b.name for a in bpy.data.objects if a.type == "ARMATURE" for b in a.data.bones}
idx = [i for i, n in enumerate(names) if n in bones]; col = {g: k for k, g in enumerate(idx)}
wi, wv = np.zeros((N, 4), np.uint8), np.zeros((N, 4), np.float32)
for i, v in enumerate(o.data.vertices[:N]):
    for k, (g, w) in enumerate(sorted(((g.group, g.weight) for g in v.groups if g.group in col), key=lambda x: -x[1])[:4]):
        wi[i, k], wv[i, k] = col[g], w
np.savez_compressed(out, co=co, faces=F, wi=wi, wv=wv, names=np.array([names[i] for i in idx]))
print("[shell]", out, co.min(0), co.max(0), len(F))
