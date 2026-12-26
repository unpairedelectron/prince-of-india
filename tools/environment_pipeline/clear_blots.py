"""Take single black blots off big plain walls (python3 clear_blots.py): one
vertex in the middle of a face whose baked shade came out dark because of a
beam-hole beside it. It gets the shade of the face round it."""
import json, struct, numpy as np

BLOTS = {"assets/env/kumbhal/great.glb": [(1, 5.8, .9), (0, 12.2, .5)], "assets/env/fort/wall.glb": [(-2, 2.8, .2), (2, 2.8, .2), (0, 4.9, 0)]}
KIND = {5121: np.uint8, 5123: np.uint16, 5126: np.float32}


def table(b, j, off, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = np.dtype(KIND[a["componentType"]]); c = {"VEC3": 3, "VEC4": 4}[a["type"]]
    return np.ndarray((a["count"], c), t, b, off + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or c * t.itemsize, t.itemsize))


for f, spots in BLOTS.items():
    b = bytearray(open(f, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); off = 28 + n
    for mesh in j["meshes"]:
        for p in mesh["primitives"]:
            at = p["attributes"]
            P, N, C = (table(b, j, off, at[k]) for k in ("POSITION", "NORMAL", "COLOR_0"))
            for s in spots:
                d = np.linalg.norm(P - np.array(s), axis=1)
                for i in np.where((d < .12) & (N[:, 2] > .6))[0]:
                    near = (d < 2.6) & (N @ N[i] > .95) & (d > .2)
                    if near.sum() and C[i, :3].mean() < .6 * np.median(C[near][:, :3]):
                        C[i, :3] = np.median(C[near][:, :3], axis=0); print(f, s, "cleared")
    open(f, "wb").write(b)
