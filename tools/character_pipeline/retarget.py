"""Adds KinemIQ / Quaternius CC0 clips to our characters.
   python3 -I retarget.py <kinemiq folder> <in.glb> <out.glb>
Works on the glTF data directly. For every joint the source's change from its
rest pose is applied to our joint, after lining the two rest directions up, so
different proportions and bone rolls do not matter. Hip travel is scaled by leg
length; sideways/forward drift is removed (the game moves the characters)."""
import sys, json, struct, os
import numpy as np

CLIPS = {"guard": "Idle_with_a_sword", "slash": "Sword_slash", "block": "Block_with_the_sword", "roll": "Dodge_roll", "hit": "Hit_to_the_chest",
         "hithead": "Hit_to_the_head", "knock": "Hit_knockback", "fall": "Death_fall_backwards", "jog": "Run_jog_forwards", "sprint": "Run_sprint",
         "getup": "Move_get_up_from_the_ground", "leap": "Jump_take_off", "air": "Jump_in_the_air", "landing": "Jump_landing"}
# Attacks cut from the one good slash: (source clip, [(time, source time)...], roll)
# roll turns the sword arm about the way he faces, so each cut has its own arc.
# The impact lands where the source blade is fastest (source time ~0.31 s).
CUTS = {"slash": ("Sword_slash", [(0, .0), (.17, .24), (.25, .34), (.36, .46), (.78, 1.25)], 0),
        "backcut": ("Sword_slash", [(0, .46), (.15, .48), (.24, .30), (.33, .20), (.78, 0)], 25),
        "cleave": ("Sword_slash", [(0, 0), (.24, .23), (.36, .25), (.46, .36), (.62, .48), (1.10, 1.3)], -38)}
CLIPS.pop("slash")
if "mewar" in sys.argv[-1]:            # the men at the ram
    CLIPS["push"] = "Walk_carrying"
if "kisan" in sys.argv[-1] or "stri" in sys.argv[-1]:            # the villagers never fight
    CLIPS, CUTS = {"jog": "Run_jog_forwards", "kneel": "Idle_crouching"}, {}
if "pratap" in sys.argv[-1]:           # to take something up from the ground
    CLIPS["kneel"] = "Idle_crouching"
# ours: (theirs, our child, their child) - children give the bone's direction
MAP = {"Hips": ("pelvis", "LowerBack", "spine_01"), "LowerBack": ("spine_01", "Spine", "spine_02"), "Spine": ("spine_02", "Spine1", "spine_03"),
       "Spine1": ("spine_03", "Neck", "neck_01"), "Neck": ("neck_01", "Head", "Head"), "Head": ("Head", None, None)}
for S, s in (("Left", "l"), ("Right", "r")):
    MAP.update({S + "Shoulder": ("clavicle_" + s, S + "Arm", "upperarm_" + s), S + "Arm": ("upperarm_" + s, S + "ForeArm", "lowerarm_" + s),
                S + "ForeArm": ("lowerarm_" + s, S + "Hand", "hand_" + s), S + "Hand": ("hand_" + s, S + "FingerBase", "middle_01_" + s),
                S + "UpLeg": ("thigh_" + s, S + "Leg", "calf_" + s), S + "Leg": ("calf_" + s, S + "Foot", "foot_" + s),
                S + "Foot": ("foot_" + s, S + "ToeBase", "ball_" + s)})
TYPES = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}

def load(p):
    d = open(p, "rb").read(); n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n]); o = 20 + n
    return j, bytearray(d[o + 8:o + 8 + struct.unpack("<I", d[o:o + 4])[0]])
def acc(j, b, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; c = TYPES[a["type"]]
    assert a["componentType"] == 5126
    return np.frombuffer(bytes(b), np.float32, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], c).astype(float)
def q2m(q):
    x, y, z, w = np.asarray(q, float) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def m2q(m):
    K = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]]) / 3
    w, v = np.linalg.eigh(K); return v[:, -1]
def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b
    if c < -.9999: return -np.eye(3)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + k + k @ k / (1 + c)
def ortho(m): u, _, v = np.linalg.svd(m); return u @ v
class Rig:
    def __init__(s, j):
        s.n = j["nodes"]; s.par = {c: i for i, n in enumerate(s.n) for c in n.get("children", [])}
        s.id = {n.get("name"): i for i, n in enumerate(s.n)}
        s.order = []; st = [i for i in range(len(s.n)) if i not in s.par]
        while st: i = st.pop(); s.order.append(i); st += s.n[i].get("children", [])
    def world(s, over={}):
        W = {}
        for i in s.order:
            n = s.n[i]; o = over.get(i, {})
            R = q2m(o.get("rotation", n.get("rotation", [0, 0, 0, 1]))); t = np.asarray(o.get("translation", n.get("translation", [0, 0, 0])), float); k = np.asarray(n.get("scale", [1, 1, 1]), float)
            if "matrix" in n: M = np.array(n["matrix"], float).reshape(4, 4).T; k = np.linalg.norm(M[:3, :3], axis=0); R, t = M[:3, :3] / k, M[:3, 3]
            pR, pt, pk = W.get(s.par.get(i), (np.eye(3), np.zeros(3), 1.0)); W[i] = (pR @ R, pt + pR @ (t * pk), pk * float(k.mean()))
        return W
def bind(j, b, rig):
    sk = j["skins"][0]; ib = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1); out = {}
    for k, i in enumerate(sk["joints"]): m = np.linalg.inv(ib[k]); out[rig.n[i]["name"]] = (ortho(m[:3, :3]), m[:3, 3])
    return out
def main(folder, src, dst):
    mj, mb = load(os.path.join(folder, "KinemIQ_Mannequin.glb")); mr = Rig(mj); A = bind(mj, mb, mr)
    j, b = load(src); rig = Rig(j); B = bind(j, b, rig)
    up = lambda r, a, c: r[c][1] - r[a][1]
    scale = (B["Hips"][1][1] - B["LeftFoot"][1][1]) / (A["pelvis"][1][1] - A["foot_l"][1][1])
    ALIGN = {t: (between(up(B, t, tc), up(A, s, sc)) if tc else np.eye(3)) for t, (s, tc, sc) in MAP.items()}
    j["animations"] = [a for a in j["animations"] if a["name"] not in CLIPS and a["name"] not in CUTS]
    def add(arr, kind):
        while len(b) % 4: b.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": arr.size * 4}); b.extend(arr.astype("<f4").tobytes())
        a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126, "count": len(arr), "type": kind}
        if kind == "SCALAR": a["min"], a["max"] = [float(arr.min())], [float(arr.max())]
        j["accessors"].append(a); return len(j["accessors"]) - 1
    hip = rig.id["Hips"]
    for name, f in list(CLIPS.items()) + [(k, v[0]) for k, v in CUTS.items()]:
        cj, cb = load(os.path.join(folder, "GLB", f + ".glb")); cr = Rig(cj); an = cj["animations"][0]
        ch = [(c["target"]["node"], c["target"]["path"], acc(cj, cb, an["samplers"][c["sampler"]]["input"])[:, 0], acc(cj, cb, an["samplers"][c["sampler"]]["output"])) for c in an["channels"] if c["target"]["path"] != "scale"]
        T = max(c[2][-1] for c in ch); n = max(2, int(round(T * 30)) + 1); ts = np.linspace(0, T, n); src_t = ts; roll = 0
        if name in CUTS:
            keys = np.array(CUTS[name][1]); T = keys[-1, 0]; ts = np.arange(0, T + 1e-6, 1 / 60); src_t = np.interp(ts, keys[:, 0], keys[:, 1]); roll = CUTS[name][2]
        rot = {t: [] for t in MAP}; pos = []
        for t in src_t:
            ov = {}
            for node, path, ti, v in ch:
                i = int(np.clip(np.searchsorted(ti, t) - 1, 0, max(len(ti) - 2, 0))); k = min(i + 1, len(ti) - 1)
                u = 0 if k == i else np.clip((t - ti[i]) / max(ti[k] - ti[i], 1e-6), 0, 1); p, q = v[i], v[k]
                if path == "rotation" and p @ q < 0: q = -q
                ov.setdefault(node, {})[path] = p + (q - p) * u
            W = cr.world(ov); new = {}
            pos.append(W[cr.id["pelvis"]][1] - A["pelvis"][1])
            goal = {rig.id[t]: ortho(W[cr.id[s]][0] @ A[s][0].T) @ ALIGN[t] @ B[t][0] for t, (s, _, _) in MAP.items()}
            if roll:
                c, q = np.cos(np.radians(roll)), np.sin(np.radians(roll)); Z = np.array([[c, -q, 0], [q, c, 0], [0, 0, 1]])
                for t in ("RightArm", "RightForeArm", "RightHand"): goal[rig.id[t]] = Z @ goal[rig.id[t]]
            for i in rig.order:                                  # parents first: world goal -> local rotation
                pR = new.get(rig.par.get(i), np.eye(3))
                L = q2m(rig.n[i].get("rotation", [0, 0, 0, 1])) if "matrix" not in rig.n[i] else np.eye(3)
                if i in goal: rot[rig.n[i]["name"]].append(m2q(pR.T @ goal[i])); new[i] = goal[i]
                else: new[i] = pR @ L
        pos = np.array(pos); ramp = (ts / T)[:, None]
        pos[:, [0, 2]] -= pos[0, [0, 2]] + ramp * (pos[-1, [0, 2]] - pos[0, [0, 2]]) if name not in ("fall", "getup") and name not in CUTS else pos[0, [0, 2]] * 0
        w0 = rig.world(); pR, pt, pk = w0.get(rig.par.get(hip), (np.eye(3), np.zeros(3), 1.0))
        P = np.array([pR.T @ (B["Hips"][1] + p * scale - pt) / pk for p in pos])
        tin = add(ts, "SCALAR"); a = {"name": name, "channels": [], "samplers": []}
        def track(node, path, arr, kind):
            a["samplers"].append({"input": tin, "output": add(arr, kind), "interpolation": "LINEAR"}); a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": node, "path": path}})
        for t, qs in rot.items():
            q = np.array(qs)
            for k in range(1, len(q)):
                if q[k] @ q[k - 1] < 0: q[k] = -q[k]
            track(rig.id[t], "rotation", q, "VEC4")
        track(hip, "translation", P, "VEC3"); j["animations"].append(a)
    while len(b) % 4: b.append(0)
    j["buffers"][0]["byteLength"] = len(b); js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    open(dst, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(b)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(b), 0x004E4942) + b)
    print("[retarget]", os.path.basename(dst), "scale %.3f" % scale, [a["name"] for a in j["animations"]])
main(*sys.argv[1:4])
