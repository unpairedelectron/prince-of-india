#!/usr/bin/env python3
"""Paints short hair on the scalp, the temples and before the ears of a skin
picture, so that a man does not look bald beneath his turban or helmet.
Works in the UV map of MakeHuman's base mesh (CC0): every pixel is given its
place on the head, and the hairline is drawn there.

  paint_hair.py <makehuman/data folder> <skin.png> [more.png ...]
Run it on the unpainted picture (from git), not twice."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

HAIR = np.array([30, 23, 20.0])


def places(data, size):
    """x, y, z on the base mesh for every pixel of the head; nan elsewhere."""
    v, vt, tri, group = [], [], [], ""
    for l in (data / "3dobjs/base.obj").read_text().splitlines():
        p = l.split()
        if not p: continue
        if p[0] == "v": v.append([float(q) for q in p[1:4]])
        elif p[0] == "vt": vt.append([float(q) for q in p[1:3]])
        elif p[0] == "g": group = p[1]
        elif p[0] == "f" and group == "body":
            c = [tuple(int(q) - 1 for q in a.split("/")[:2]) for a in p[1:]]
            for k in range(1, len(c) - 1): tri.append((c[0], c[k], c[k + 1]))
    out = np.full((size, size, 3), np.nan)
    for t in tri:
        w = np.array([v[a[0]] for a in t])
        if w[:, 1].min() < 6.2: continue
        u = np.array([vt[a[1]] for a in t]) * [size, -size] + [0, size]
        x0, y0 = np.floor(u.min(0)).astype(int) - 1; x1, y1 = np.ceil(u.max(0)).astype(int) + 2
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, size), min(y1, size)
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        d = (u[1, 1] - u[2, 1]) * (u[0, 0] - u[2, 0]) + (u[2, 0] - u[1, 0]) * (u[0, 1] - u[2, 1])
        if abs(d) < 1e-9: continue
        a = ((u[1, 1] - u[2, 1]) * (X - u[2, 0]) + (u[2, 0] - u[1, 0]) * (Y - u[2, 1])) / d
        b = ((u[2, 1] - u[0, 1]) * (X - u[2, 0]) + (u[0, 0] - u[2, 0]) * (Y - u[2, 1])) / d
        c = 1 - a - b
        ok = (a > -.15) & (b > -.15) & (c > -.15)
        out[y0:y1, x0:x1][ok] = (a[..., None] * w[0] + b[..., None] * w[1] + c[..., None] * w[2])[ok]
    return out


def step(a, b, t): t = np.clip((t - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def paint(png, at):
    im = Image.open(png); rgb = np.asarray(im.convert("RGB")).astype(float); n = rgb.shape[0]
    r = np.random.default_rng(7)
    grain = np.asarray(Image.fromarray((r.random((n, n)) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.1))).astype(float)
    grain = (grain - grain.mean()) / grain.std()
    x, y, z = np.abs(at[..., 0]), at[..., 1], at[..., 2]
    e = .05 * grain                                             # the line is ragged
    top = step(7.93, 8.03, y + e)                               # above the forehead
    front = 0.62 + 0.42 * step(7.3, 7.9, y)                     # the temples: further forward the higher up
    side = step(-.05, .05, front - z + e) * step(7.22, 7.34, y + e)
    burn = step(-.04, .04, .80 - z + e) * step(-.02, .04, z - .56) * step(6.88, 7.0, y + e) * step(.5, .56, x)
    nape = step(-.05, .05, .34 - z + e) * step(6.5, 6.75, y + e)
    m = np.maximum.reduce([top, side, burn * .85, nape])
    ear = (x > .765) & (y > 6.8) & (y < 7.52) & (z < .60) & (z > -.1)
    m = np.nan_to_num(np.where(ear, 0, m)) * np.clip(.86 + .10 * grain, .5, .97)
    col = HAIR * np.clip(1 + .35 * grain, .4, 2)[..., None]
    out = rgb * (1 - m[..., None]) + col * m[..., None]
    Image.fromarray(np.clip(out, 0, 255).astype("uint8")).save(png, optimize=True)
    return (m > .5).mean()


if __name__ == "__main__":
    data = Path(sys.argv[1]); known = {}
    for f in sys.argv[2:]:
        n = Image.open(f).width
        if n not in known: known[n] = places(data, n)
        print(Path(f).name, "%.1f %% of it is hair" % (paint(f, known[n]) * 100))
