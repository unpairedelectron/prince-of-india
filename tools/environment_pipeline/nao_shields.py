"""The shields along the boat's side: dark lacquer, a brass rim and a boss (before,
bright red discs with four dots, which looked like ladybirds). Changes nao.glb in
place, once; build_udai.py makes the boat without this."""
import json, math, struct, sys
import numpy as np

P = "assets/env/udai/nao.glb"
raw = open(P, "rb").read()
jl = struct.unpack("<I", raw[12:16])[0]
j = json.loads(raw[20:20 + jl])
blob = bytearray(raw[20 + jl + 8:])
if j["asset"].get("extras"):
    sys.exit("done already")
T = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}
W = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bytes(blob), T[a["componentType"]], a["count"] * W[a["type"]], o).reshape(a["count"], -1).copy(), o


def put(arr, ct, ty, norm=False, box=False):
    while len(blob) % 4: blob.append(0)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes})
    blob.extend(arr.tobytes())
    a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": ct, "type": ty, "count": len(arr)}
    if norm: a["normalized"] = True
    if box: a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
    j["accessors"].append(a)
    return len(j["accessors"]) - 1


mesh = {m["name"].split("_")[1]: m["primitives"][0] for m in j["meshes"]}
places = []
for name, dark in (("madder", .42), ("bark", .62)):
    pos, _ = read(mesh[name]["attributes"]["POSITION"])
    col, at = read(mesh[name]["attributes"]["COLOR_0"])
    for i in range(6):
        if (i % 2 == 1) != (name == "madder"): continue
        x = -4.2 + 1.65 * i
        near = (abs(pos[:, 0] - x) < .31) & (pos[:, 2] > 1.2)          # out on the near side of the hull
        d = pos[near]
        # the cone's own points: its rim lies .29 round the middle
        c = np.array([x, (d[:, 1].max() + d[:, 1].min()) / 2, 0])
        disc = near & (np.hypot(pos[:, 0] - x, pos[:, 1] - c[1]) < .31)
        c[2] = pos[disc][:, 2].max()
        places.append(c); print(name, i, c.round(2), disc.sum(), (pos[disc][:, 1].max() - pos[disc][:, 1].min()).round(2))
        col[disc, :3] = (col[disc, :3] * dark).astype(col.dtype)
    blob[at:at + col.nbytes] = col.tobytes()

g = mesh["gold"]
A = g["attributes"]
v, _ = read(A["POSITION"]); n, _ = read(A["NORMAL"]); u, _ = read(A["TEXCOORD_0"]); k, _ = read(A["COLOR_0"]); f, _ = read(g["indices"])
f = f.ravel().astype(np.uint32)
tone = np.median(k, 0).astype(k.dtype)
nv, nn, nf = [], [], []
base = len(v)
for c in places:
    N, M = 24, 6                                                       # the rim
    s = base + len(nv)
    for a in range(N):
        t = math.tau * a / N
        for b in range(M):
            q = math.tau * b / M
            r = .285 + .022 * math.cos(q)
            nv.append([c[0] + r * math.cos(t), c[1] + r * math.sin(t), c[2] - .070 + .022 * math.sin(q)])
            nn.append([math.cos(q) * math.cos(t), math.cos(q) * math.sin(t), math.sin(q)])
            a2, b2 = (a + 1) % N, (b + 1) % M
            nf += [s + a * M + b, s + a2 * M + b, s + a2 * M + b2, s + a * M + b, s + a2 * M + b2, s + a * M + b2]
    s = base + len(nv)                                                 # the boss in the middle
    for h, r in ((0.0, .062), (.028, .048), (.045, .0)):
        for a in range(10):
            t = math.tau * a / 10
            nv.append([c[0] + r * math.cos(t), c[1] + r * math.sin(t), c[2] - .005 + h])
            l = math.hypot(r, .05); nn.append([r * math.cos(t) / l, r * math.sin(t) / l, .05 / l])
    for h in range(2):
        for a in range(10):
            a2 = (a + 1) % 10
            nf += [s + h * 10 + a, s + h * 10 + a2, s + h * 10 + 10 + a2, s + h * 10 + a, s + h * 10 + 10 + a2, s + h * 10 + 10 + a]
m = len(nv)
A["POSITION"] = put(np.vstack([v, np.array(nv, np.float32)]), 5126, "VEC3", box=True)
A["NORMAL"] = put(np.vstack([n, np.array(nn, np.float32)]), 5126, "VEC3")
A["TEXCOORD_0"] = put(np.vstack([u, np.zeros((m, 2), np.float32)]), 5126, "VEC2")
A["COLOR_0"] = put(np.vstack([k, np.tile(tone, (m, 1))]).astype(np.uint16), 5123, "VEC4", norm=True)
g["indices"] = put(np.concatenate([f, np.array(nf, np.uint32)])[:, None], 5125, "SCALAR")
j["asset"]["extras"] = {"shields": 2}
while len(blob) % 4: blob.append(0)
j["buffers"][0]["byteLength"] = len(blob)
t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
open(P, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(blob)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
