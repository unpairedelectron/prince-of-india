"""PNG strips -> lossy WebP for the game, with colour bled under the alpha edge.
python3 pack_layers.py <png dir> <out dir> [names]"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
src, dst = sys.argv[1:3]
names = sys.argv[3:] or ("far", "mid", "near_a", "near_b")
for n in names:
    im = Image.open(os.path.join(src, n + ".png")).convert("RGBA")
    a = np.asarray(im, np.float32) / 255
    rgb, al = a[..., :3], a[..., 3:]
    acc = np.zeros_like(rgb); w = np.zeros_like(al)
    for r in (2, 8, 30):
        bl = lambda ar: np.asarray(Image.fromarray(np.clip(ar * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
        p, q = bl(rgb * al), bl(al[..., 0])[..., None]
        k = (1 - w) * np.clip(q * 6, 0, 1)
        acc += k * p / np.maximum(q, 1e-3); w += k
    rgb = np.where(al > .98, rgb, np.where(w > .02, acc / np.maximum(w, 1e-3), rgb.mean()))
    o = np.concatenate([np.clip(rgb, 0, 1), al], 2)
    Image.fromarray((o * 255).astype(np.uint8), "RGBA").save(os.path.join(dst, n + ".webp"), quality=92, exact=True)
    print(n, im.size)
