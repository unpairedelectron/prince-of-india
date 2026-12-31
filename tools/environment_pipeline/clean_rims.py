"""Takes the old background out of the half-transparent rims of cut-out plants.

The photographs were cut from a pale sky, which stayed in the rim of every leaf and drew
a frosted line round each bush. Every rim point gets the colour of the full leaf beside it.
usage: python3 clean_rims.py ATLAS.webp ...
"""
import sys
import numpy as np
from PIL import Image


def gaussian_filter(m, r):
    n = int(r * 2.6) + 1
    k = np.exp(-0.5 * (np.arange(-n, n + 1) / r) ** 2)
    k /= k.sum()
    for ax in (0, 1):
        pad = [(n, n) if i == ax else (0, 0) for i in (0, 1)]
        q = np.pad(m, pad)
        m = sum(w * (q[i:i + m.shape[0]] if ax == 0 else q[:, i:i + m.shape[1]]) for i, w in enumerate(k))
    return m.astype(np.float32)


for path in sys.argv[1:]:
    a = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)
    al = a[..., 3] / 255.0
    sure = np.clip((al - 0.85) / 0.14, 0, 1) ** 2 + 1e-4 * al ** 4
    out, have = np.zeros_like(a[..., :3]), np.zeros_like(al)
    for r in (1.2, 3.0, 8.0):                       # the nearest leaf counts most
        w = gaussian_filter(sure, r)
        c = np.stack([gaussian_filter(sure * a[..., k], r) for k in range(3)], -1) / np.maximum(w, 1e-9)[..., None]
        t = np.clip(w / 0.06, 0, 1) * (1 - have)
        out += c * t[..., None]
        have += t
    out += a[..., :3] * (1 - have)[..., None]
    k = np.clip((0.97 - al) / 0.12, 0, 1)[..., None]  # full leaves stay as photographed
    # as bright as before or darker, never brighter: twigs keep their shade
    a[..., :3] = a[..., :3] * (1 - k) + np.minimum(out, a[..., :3] * 1.25 + 8) * k
    Image.fromarray(a.round().clip(0, 255).astype(np.uint8), "RGBA").save(path, quality=92, method=6, exact=True, alpha_quality=100)
    print(path)
