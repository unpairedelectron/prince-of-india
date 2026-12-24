"""Retarget CMU motion capture (BVH, MotionBuilder naming) onto a MakeHuman
character with the cmu_mb rig, then export the character with its actions as
glTF for Godot.

usage: python retarget.py <character.blend> <out.glb>

Method: both skeletons use the same bone names. For every bone we take the
source's world-space rotation relative to its frame-1 T-pose and apply it to
the target's own T-pose (the target rest pose rotated so each bone points the
way the source's T-pose bone points). Root motion is removed (in-place clips),
except vertical motion, scaled by hip height.
"""
import sys, os, math
import bpy
from mathutils import Matrix, Quaternion, Vector

CMU = os.environ.get("CMU_BVH", os.path.expanduser("~/cmu-mocap/data"))

# name: (file, start_s, length_s or None, mode)
#   mode "loop": search for the best loop end near length_s
#   mode "peak": attack clip centred on the n-th right-hand speed peak (start_s = peak index)
#   mode "once": play start..start+length
CLIPS = {
    "idle":    ("082/82_08.bvh", 1.0, 2.6, "loop"),
    "walk":    ("002/02_01.bvh", 0.9, 1.05, "loop"),
    "run":     ("009/09_01.bvh", 0.5, 0.7, "loop"),
    "attack1": ("002/02_07.bvh", 0, 0.8, "peak"),
    "attack2": ("002/02_07.bvh", 2, 0.8, "peak"),
    "attack3": ("002/02_08.bvh", 1, 0.9, "peak"),
    "heavy":   ("002/02_09.bvh", 0, 1.1, "peak"),
    "dodge":   ("077/77_09.bvh", 1.2, 1.0, "once"),
    "jump":    ("013/13_11.bvh", 1.0, 1.4, "once"),
    "death":   ("090/90_16.bvh", 0.8, 2.0, "fall"),
}
FPS_OUT = 30


def log(*a):
    print("[retarget]", *a, flush=True)


def world_rot(arm, pb):
    return (arm.matrix_world @ pb.matrix).to_quaternion()


def import_bvh(path):
    before = set(bpy.data.objects)
    bpy.ops.import_anim.bvh(filepath=path, frame_start=1, use_fps_scale=False, update_scene_fps=False,
                            update_scene_duration=False, rotate_mode="NATIVE", axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in before]
    src = [o for o in new if o.type == "ARMATURE"][0]
    return src


def side_vector(arm, posed):
    """Vector from the right hip to the left hip (character's left), world space."""
    def p(name):
        if posed:
            return arm.matrix_world @ arm.pose.bones[name].head
        return arm.matrix_world @ arm.data.bones[name].head_local
    return (p("LeftUpLeg") - p("RightUpLeg"))


def hand_speed_peaks(src, f0, f1):
    sc = bpy.context.scene
    pts = []
    for f in range(f0, f1, 2):
        sc.frame_set(f)
        pts.append((f, (src.matrix_world @ src.pose.bones["RightHand"].head).copy()))
    sp = [(pts[i][0], (pts[i + 1][1] - pts[i - 1][1]).length) for i in range(1, len(pts) - 1)]
    peaks = []
    for i in range(3, len(sp) - 3):
        if sp[i][1] == max(s for _, s in sp[i - 3:i + 4]) and sp[i][1] > 0.0:
            peaks.append(sp[i])
    peaks.sort(key=lambda x: -x[1])
    chosen = []
    for f, s in peaks:
        if all(abs(f - c) > 120 for c in chosen):
            chosen.append(f)
        if len(chosen) >= 6:
            break
    return sorted(chosen)


def pose_signature(src, f):
    bpy.context.scene.frame_set(f)
    return {pb.name: pb.matrix_basis.to_quaternion().copy() for pb in src.pose.bones if pb.parent is not None}


def best_loop_end(src, start, guess, fps):
    a = pose_signature(src, start)
    best, best_f = 1e9, start + int(guess * fps)
    for f in range(start + int(guess * fps * 0.75), start + int(guess * fps * 1.35)):
        b = pose_signature(src, f)
        d = sum(a[n].rotation_difference(b[n]).angle for n in a)
        if d < best:
            best, best_f = d, f
    return best_f


def retarget_clip(tgt, name, spec):
    fname, start_s, length_s, mode = spec
    src = import_bvh(os.path.join(CMU, fname))
    act_src = src.animation_data.action
    nfr = int(act_src.frame_range[1])
    fps = 120.0
    sc = bpy.context.scene
    # frame 1 = T-pose reference
    sc.frame_set(1)
    yaw = side_vector(tgt, False).to_2d().angle_signed(side_vector(src, True).to_2d())
    G = Matrix.Rotation(yaw, 4, "Z")   # rotate source world into target facing
    src_T = {pb.name: (G @ src.matrix_world @ pb.matrix).to_quaternion() for pb in src.pose.bones}
    src_T_dir = {}
    for pb in src.pose.bones:
        h = G @ src.matrix_world @ pb.head
        t = G @ src.matrix_world @ pb.tail
        src_T_dir[pb.name] = (t - h).normalized()
    src_hip_h = (G @ src.matrix_world @ src.pose.bones["Hips"].head).z
    # target T-pose: each rest bone rotated to point along the source T-pose bone
    tgt_rest = {}
    tgt_T = {}
    for b in tgt.data.bones:
        rest = (tgt.matrix_world @ b.matrix_local).to_quaternion()
        tgt_rest[b.name] = rest
        if b.name in src_T_dir:
            d_rest = (tgt.matrix_world.to_3x3() @ (b.tail_local - b.head_local)).normalized()
            q = d_rest.rotation_difference(src_T_dir[b.name])
            tgt_T[b.name] = q @ rest
        else:
            tgt_T[b.name] = rest
    tgt_hip_h = (tgt.matrix_world @ tgt.data.bones["Hips"].head_local).z
    scale = tgt_hip_h / max(src_hip_h, 1e-6)
    # frame range
    if mode == "peak":
        peaks = hand_speed_peaks(src, 30, nfr - 30)
        pk = peaks[min(int(start_s), len(peaks) - 1)] if peaks else nfr // 2
        f0 = max(30, pk - int(length_s * 0.55 * fps))
        f1 = min(nfr, f0 + int(length_s * fps))
    elif mode == "fall":
        # start shortly before the hips drop below 75% of their standing height
        stand = None
        f0 = int(start_s * fps)
        for fr in range(int(start_s * fps), nfr, 4):
            sc.frame_set(fr)
            hz = (G @ src.matrix_world @ src.pose.bones["Hips"].head).z
            stand = hz if stand is None else stand
            if hz < stand * 0.75:
                f0 = max(2, fr - int(0.5 * fps))
                break
        f1 = min(nfr, f0 + int(length_s * fps))
    else:
        f0 = max(2, int(start_s * fps))
        if mode == "loop":
            f1 = best_loop_end(src, f0, length_s, fps)
        else:
            f1 = min(nfr, f0 + int(length_s * fps))
    log(name, fname, "frames", f0, f1, "scale %.4f" % scale)
    # bake
    act = bpy.data.actions.new(name)
    tgt.animation_data_create()
    tgt.animation_data.action = act
    order = [b for b in tgt.data.bones]          # bones are stored parents-first
    step = fps / FPS_OUT
    k = 0
    f = float(f0)
    hip0 = None
    while f <= f1 + 0.01:
        sc.frame_set(int(round(f)))
        # cancel the actor's heading drift: keep every frame facing the target's forward
        yaw_f = side_vector(tgt, False).to_2d().angle_signed(side_vector(src, True).to_2d())
        Gf = Matrix.Rotation(yaw_f, 4, "Z")
        desired = {}
        for b in order:
            pb = tgt.pose.bones[b.name]
            if b.name in src.pose.bones:
                Ws = Gf @ src.matrix_world @ src.pose.bones[b.name].matrix
                D = Ws.to_quaternion() @ src_T[b.name].inverted()
                R = D @ tgt_T[b.name]
            else:
                R = None
            # armature-space desired matrix
            if b.parent is None:
                if b.name in src.pose.bones:
                    hip = (Gf @ src.matrix_world @ src.pose.bones[b.name].head)
                    if hip0 is None:
                        hip0 = hip.copy()
                    loc = tgt.matrix_world.inverted() @ (tgt.matrix_world @ b.head_local + Vector((0, 0, (hip.z - hip0.z) * scale)))
                else:
                    loc = b.head_local.copy()
            else:
                parent_m = desired[b.parent.name]
                rest_offset = b.parent.matrix_local.inverted() @ b.matrix_local
                loc = (parent_m @ rest_offset).to_translation()
            if R is None:
                if b.parent is None:
                    m = b.matrix_local.copy()
                else:
                    m = desired[b.parent.name] @ (b.parent.matrix_local.inverted() @ b.matrix_local)
            else:
                rot_arm = (tgt.matrix_world.to_quaternion().inverted() @ R).to_matrix().to_4x4()
                m = Matrix.Translation(loc) @ rot_arm
            desired[b.name] = m
            # basis = (parent_pose @ parent_rest^-1 @ rest)^-1 @ desired
            if b.parent is None:
                basis = b.matrix_local.inverted() @ m
            else:
                basis = (desired[b.parent.name] @ b.parent.matrix_local.inverted() @ b.matrix_local).inverted() @ m
            pb.rotation_mode = "QUATERNION"
            loc_b, rot_b, _ = basis.decompose()
            pb.rotation_quaternion = rot_b
            pb.keyframe_insert("rotation_quaternion", frame=k + 1)
            if b.parent is None:
                pb.location = loc_b
                pb.keyframe_insert("location", frame=k + 1)
        k += 1
        f += step
    # clean up the source armature
    bpy.data.objects.remove(src, do_unlink=True)
    bpy.data.actions.remove(act_src)
    track = tgt.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, act)
    tgt.animation_data.action = None
    log(name, "frames out", k)
    return act


def prepare_for_game():
    """Mobile-ready mesh: apply MakeHuman's mask modifiers (hidden helpers and
    skin under clothes), bake shape keys, drop unseen parts, cap textures."""
    for ob in list(bpy.data.objects):
        if ob.type != "MESH":
            continue
        if "teeth" in ob.name or "tongue" in ob.name:
            bpy.data.objects.remove(ob, do_unlink=True)
            continue
        bpy.context.view_layer.objects.active = ob
        for o in bpy.context.selected_objects:
            o.select_set(False)
        ob.select_set(True)
        if ob.data.shape_keys:
            ob.shape_key_add(name="__mix", from_mix=True)
            keys = ob.data.shape_keys.key_blocks
            for k in list(keys):
                if k.name != "__mix":
                    ob.shape_key_remove(k)
            ob.shape_key_remove(ob.data.shape_keys.key_blocks["__mix"])
        for m in list(ob.modifiers):
            if m.type == "MASK":
                try:
                    bpy.ops.object.modifier_apply(modifier=m.name)
                except Exception as e:
                    log("mask apply failed", ob.name, m.name, e)
    for img in bpy.data.images:
        if img.size[0] > 1024:
            img.scale(1024, 1024)
    log("prepared for game")


def main():
    inp, out = sys.argv[-2], sys.argv[-1]
    bpy.ops.wm.open_mainfile(filepath=inp)
    import addon_utils
    addon_utils.enable("io_anim_bvh", default_set=True)
    tgt = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    bpy.context.scene.render.fps = FPS_OUT
    only = os.environ.get("CLIPS")
    for name, spec in CLIPS.items():
        if only and name not in only.split(","):
            continue
        retarget_clip(tgt, name, spec)
    bpy.ops.wm.save_as_mainfile(filepath=inp.replace(".blend", "_anim.blend"))
    prepare_for_game()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_apply=False, export_yup=True, export_image_format="JPEG", export_jpeg_quality=85,
                              export_skins=True, export_def_bones=False)
    log("exported", out)


if __name__ == "__main__":
    main()
