#!/usr/bin/env python3
"""Turns film shots of the running game into the menu's two-layer pictures.

Input, per picture, three PNGs of one moment at twice the final size:
  <base>_full.png  everything
  <base>_set.png   the place without its people (their shadows stay)
  <base>_mat.png   the people painted flat magenta
Output: assets/ui/posters/<id>_set.webp, <id>_men.webp (with alpha) and the
line for data/posters.gd saying where the second lies on the first.

  python3 tools/ui/make_posters.py id=/path/base[,contrast[,plain]] ...
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

W, H = 1600, 740
OUT = os.path.join(os.path.dirname(__file__), "../../assets/ui/posters")


def load(p):
    return np.asarray(Image.open(p).convert("RGB"), np.float32) / 255.0


def grade(c, k):
    """A little more night in the shadows and gold in the lights, darker toward the lens and the edges."""
    h, w = c.shape[:2]
    lum = (c @ np.array([.3, .59, .11], np.float32))[..., None]
    c = lum + (c - lum) * 1.08
    s = np.clip(c, 0, 1)
    s = s * (1 - k) + (s * s * (3 - 2 * s)) * k                       # an S-curve
    dark = (1 - lum) ** 2
    s = s * (1 - .16 * k * dark) + np.array([.035, .012, .055], np.float32) * dark * .35
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    x = np.linspace(-1, 1, w, dtype=np.float32)[None, :, None]
    s *= 1 - .62 * np.clip((y - .72) / .28, 0, 1) ** 1.4               # the ground at the lens
    s *= 1 - .30 * np.abs(x) ** 3.2                                    # the edges
    s *= 1 - .22 * np.clip((.16 - y) / .16, 0, 1)
    return np.clip(s, 0, 1)


def save(img, name, q):
    os.makedirs(OUT, exist_ok=True)
    p = os.path.join(OUT, name)
    img.save(p, quality=q, method=6)
    return os.path.getsize(p) // 1024


for arg in sys.argv[1:]:
    pid, rest = arg.split("=", 1)
    bits = rest.split(",")
    base, k = bits[0], float(bits[1]) if len(bits) > 1 else .55
    full, bare, mat = load(base + "_full.png"), load(base + "_set.png"), load(base + "_mat.png")
    pink = np.array([1, 0, 1], np.float32)
    way = pink - bare
    a = np.clip(((mat - bare) * way).sum(-1) / np.maximum((way * way).sum(-1), 1e-3), 0, 1)
    a = np.clip((a - .06) / .86, 0, 1)
    # a fighter is a solid thing: drop the dust of single points
    solid = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)), np.float32) / 255
    a = np.where(solid < .02, 0, a)
    men = np.where(a[..., None] > .02, (full - (1 - a[..., None]) * bare) / np.maximum(a[..., None], .02), full)
    # what glows round them (a trail, sparks) belongs to them too
    glow = np.clip((full - bare).max(-1) * 2.2 - .12, 0, 1) * (a < .05)
    if len(bits) > 2 and bits[2] == "plain":                            # rain and leaves move between the shots
        glow *= 0
        big = Image.fromarray((np.clip(a * 4, 0, 1) * 255).astype(np.uint8)).resize((400, 185), Image.BOX).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MaxFilter(7)).resize((full.shape[1], full.shape[0]))
        a = a * (np.asarray(big, np.float32) > 40)
    a2 = np.maximum(a, glow)
    men = np.where((glow > 0)[..., None], full, men)
    g_men, g_bare = grade(np.clip(men, 0, 1), k), grade(bare, k)
    small = Image.fromarray((g_bare * 255).astype(np.uint8)).resize((W, H), Image.LANCZOS)
    pre = np.dstack([g_men * a2[..., None], a2])
    ch = [Image.fromarray(pre[..., i]).resize((W, H), Image.BOX) for i in range(4)]
    pre = np.dstack([np.asarray(c) for c in ch])
    al = pre[..., 3:]
    rgb = np.where(al > .004, pre[..., :3] / np.maximum(al, .004), 0)
    # carry the colour a little past the edge, so that no dark line shows when it is scaled
    cut = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), np.clip(al, 0, 1)]) * 255).astype(np.uint8), "RGBA")
    box = cut.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox()
    box = (max(0, box[0] - 4), max(0, box[1] - 4), min(W, box[2] + 4), min(H, box[3] + 4))
    n1, n2 = save(small, pid + "_set.webp", 84), save(cut.crop(box), pid + "_men.webp", 88)
    print(f'\t"{pid}": Rect2({box[0]}, {box[1]}, {box[2]-box[0]}, {box[3]-box[1]}),   # {n1} + {n2} KB')
