#!/usr/bin/env python3
"""Gives a finished character model (assets/3d/cast/*.glb) a face that moves.

The bodies are MakeHuman's base mesh, so a vertex of the skin is found again on
base.obj by its place in the UV map. MakeHuman's own expression targets (CC0,
data/targets/expression/units) are then laid on it as glTF morph targets. Brows,
beard and moustache go along with the skin beneath them; the eyes get two shapes
that turn them.

  face_shapes.py <makehuman/data folder> <model.glb> [more.glb ...]
Running it again replaces the shapes."""
import json, struct, sys
from pathlib import Path
import numpy as np

SHAPES = {
    "blink": {"eye-left-closure": 1.0, "eye-right-closure": 1.0},
    "frown": {"eyebrows-left-down": 1.0, "eyebrows-right-down": 1.0, "eye-left-slit": 0.35, "eye-right-slit": 0.35},
    "lift": {"eyebrows-left-up": 1.0, "eyebrows-right-up": 1.0, "eye-left-opened-up": 0.7, "eye-right-opened-up": 0.7},
    "open": {"mouth-open": 1.0},
    "snarl": {"mouth-retraction": 0.7, "mouth-upward-retraction": 0.5, "nose-left-elevation": 0.8, "nose-right-elevation": 0.8, "nose-compression": 0.4},
    "round": {"mouth-protusion": 0.8, "mouth-pursing": 0.5},
}
LOOKS = {"look_x": (0, 1, 0), "look_y": (1, 0, 0)}       # one unit = 25 degrees
UNITS = ["caucasian", "asian"]                            # half of each


def base(data):
    v, vt, seen = [], [], {}
    for l in (data / "3dobjs/base.obj").read_text().splitlines():
        p = l.split()
        if not p: continue
        if p[0] == "v": v.append([float(q) for q in p[1:4]])
        elif p[0] == "vt": vt.append([float(q) for q in p[1:3]])
        elif p[0] == "g": group = p[1]
        elif p[0] == "f" and group == "body":
            for c in p[1:]:
                a = c.split("/"); seen.setdefault((int(a[0]) - 1, int(a[1]) - 1), 1)
    pairs = np.array(list(seen))
    return np.array(v), np.array(vt)[pairs[:, 1]], pairs[:, 0]


def target(data, name, n):
    d = np.zeros((n, 3))
    for u in UNITS:
        for l in (data / f"targets/expression/units/{u}/{name}.target").read_text().splitlines():
            if l and l[0] != "#":
                i, x, y, z = l.split(); d[int(i)] += np.array([float(x), float(y), float(z)]) / len(UNITS)
    return d


class Glb:
    KIND = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
    WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def __init__(self, path):
        b = Path(path).read_bytes(); n = struct.unpack("<I", b[12:16])[0]
        self.path, self.j, self.bin = path, json.loads(b[20:20 + n]), bytearray(b[28 + n:])

    def get(self, i):
        a = self.j["accessors"][i]; v = self.j["bufferViews"][a["bufferView"]]
        t = np.dtype(self.KIND[a["componentType"]]); w = self.WIDE[a["type"]]
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0); step = v.get("byteStride", t.itemsize * w)
        raw = np.frombuffer(bytes(self.bin[at:at + step * (a["count"] - 1) + t.itemsize * w]), "u1")
        o = np.stack([np.frombuffer(raw[k * step:k * step + t.itemsize * w].tobytes(), t) for k in range(a["count"])])
        return o.astype(float) / {"u1": 255, "<u2": 65535}.get(self.KIND[a["componentType"]], 1) if a.get("normalized") else o

    def view(self, arr):
        while len(self.bin) % 4: self.bin.append(0)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": arr.nbytes}); self.bin += arr.tobytes()
        return len(self.j["bufferViews"]) - 1

    def sparse(self, d):
        """What does not move is not written."""
        i = np.nonzero(np.abs(d).max(1) > 2e-5)[0]
        if not len(i): i = np.array([0])
        a = {"componentType": 5126, "count": len(d), "type": "VEC3", "min": np.minimum(d.min(0), 0).tolist(), "max": np.maximum(d.max(0), 0).tolist(),
             "sparse": {"count": len(i), "indices": {"bufferView": self.view(i.astype("<u2")), "componentType": 5123}, "values": {"bufferView": self.view(d[i].astype("<f4"))}}}
        self.j["accessors"].append(a); return len(self.j["accessors"]) - 1

    def save(self):
        while len(self.bin) % 4: self.bin.append(0)
        self.j["buffers"][0]["byteLength"] = len(self.bin)
        t = json.dumps(self.j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
        Path(self.path).write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(self.bin)) + struct.pack("<II", len(t), 0x4E4F534A) + t
                                    + struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))


def normals(p, tri):
    n = np.zeros_like(p); f = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    for k in range(3): np.add.at(n, tri[:, k], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def nearest(a, b, k):
    d = ((a[:, None] - b[None]) ** 2).sum(2); i = np.argsort(d, 1)[:, :k]
    return i, np.sqrt(np.take_along_axis(d, i, 1))


def main(data, models):
    data = Path(data); bv, buv, bi = base(data); full = {s: sum(w * target(data, t, len(bv)) for t, w in p.items()) for s, p in SHAPES.items()}
    face = np.zeros(len(bv), bool)
    for d in full.values(): face |= np.abs(d).max(1) > 1e-4
    for path in models:
        g = Glb(path); m = {x["name"].split("_", 1)[1]: x for x in g.j["meshes"]}; sk = m["skin"]["primitives"][0]
        if sk.get("targets"): raise SystemExit(f"{path}: has shapes already; take the model from git first")
        p = g.get(sk["attributes"]["POSITION"]).astype(float); uv = g.get(sk["attributes"]["TEXCOORD_0"]).astype(float); uv[:, 1] = 1 - uv[:, 1]
        i, d = nearest(uv, buv, 1); own = np.where(d[:, 0] < 2e-3, bi[i[:, 0]], -1)
        h = (own >= 0) & face[np.maximum(own, 0)]
        a, b = bv[own[h]], p[h]; ca, cb = a.mean(0), b.mean(0)            # how base.obj's head lies on this one
        u, s, vt = np.linalg.svd((b - cb).T @ (a - ca)); r = u @ np.diag([1, 1, np.sign(np.linalg.det(u @ vt))]) @ vt
        k = s.sum() / ((a - ca) ** 2).sum(); left = np.linalg.norm((b - cb) - k * (a - ca) @ r.T, axis=1)
        tri = g.get(sk["indices"]).reshape(-1, 3).astype(int); n0 = normals(p, tri); nn = g.get(sk["attributes"]["NORMAL"])
        # seams: vertices in one place move as one
        _, same = np.unique(np.round(p, 5), axis=0, return_inverse=True); same = same.ravel()
        move = {}
        for s_, d_ in full.items():
            q = np.where(h[:, None], k * d_[np.maximum(own, 0)] @ r.T, 0); w = np.zeros((same.max() + 1, 3)); c = np.zeros(same.max() + 1)
            np.add.at(w, same, q); np.add.at(c, same, h.astype(float)); move[s_] = (w / np.maximum(c, 1)[:, None])[same]
        sk["targets"] = []
        for s_ in SHAPES:
            dn = normals(p + move[s_], tri) - n0; dn[np.abs(move[s_]).max(1) < 1e-6] *= 0.6
            sk["targets"].append({"POSITION": g.sparse(move[s_]), "NORMAL": g.sparse(dn * (np.linalg.norm(nn, axis=1, keepdims=True) > 0))})
        m["skin"].update(weights=[0.0] * len(SHAPES), extras={"targetNames": list(SHAPES)})
        for part in ("hair", "hair_face"):
            if part not in m: continue
            x = m[part]["primitives"][0]; q = g.get(x["attributes"]["POSITION"]).astype(float); f = np.nonzero(h)[0]; i, d = nearest(q, p[f], 6)
            w = 1 / (d + 1e-3); w /= w.sum(1, keepdims=True); hold = np.clip((0.045 - d[:, :1]) / 0.03, 0, 1)
            x["targets"] = [{"POSITION": g.sparse((move[s_][f][i] * w[..., None]).sum(1) * hold)} for s_ in SHAPES]
            m[part].update(weights=[0.0] * len(SHAPES), extras={"targetNames": list(SHAPES)})
        x = m["eye"]["primitives"][0]; q = g.get(x["attributes"]["POSITION"]).astype(float); right = q[:, 0] < q[:, 0].mean(); x["targets"] = []
        for ax in LOOKS.values():
            out = np.zeros_like(q); t = np.radians(25)
            for e in (right, ~right):
                c = (q[e].min(0) + q[e].max(0)) / 2; c[2] = q[e][:, 2].max() - (q[e][:, 1].max() - q[e][:, 1].min()) / 2; v = q[e] - c; z = np.array(ax, float)
                out[e] = np.cross(z, v) * np.sin(t) + (np.outer(v @ z, z) - v) * (1 - np.cos(t))
            x["targets"].append({"POSITION": g.sparse(out)})
        m["eye"].update(weights=[0.0, 0.0], extras={"targetNames": list(LOOKS)})
        g.save()
        print(Path(path).name, "face vertices", int(h.sum()), "scale %.4f" % k, "fit %.1f mm (worst %.1f)" % (left.mean() * 1000, left.max() * 1000),
              {s_: round(float(np.linalg.norm(v, axis=1).max()) * 1000, 1) for s_, v in move.items()}, "eye", np.round(q.max(0) - q.min(0), 3))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
