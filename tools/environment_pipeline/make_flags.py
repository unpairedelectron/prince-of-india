#!/usr/bin/env python3
"""The two standards of the game, drawn as gold thread on cloth.

  mewar  : a golden sun on a crimson field (Tod, Annals and Antiquities of
           Rajasthan). That the sun has a face with a moustache follows the
           emblem of the house of Mewar as it is known today.
  mughal : a shining sun on a long triangular flag, as the flag of Akbar's own
           reign is described (R. Thomas, "Illuminating an Empire", METU). Not the
           lion and sun, which comes with Jahangir and after. Its GREEN is taken
           from later Mughal paintings: no colour is known to us for Akbar's.

Output: assets/env/photo/flags.webp, side by side (left Mewar, right Mughal):
R = how much gold, G = light on thread and weave, B = inner drawing lines.
Usage: make_flags.py OUT_DIR"""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H, K = 1024, 640, 3
LONG = 1.4            # the same number as in shaders/flag.gdshader


def layer():
    im = Image.new("L", (W * K, H * K), 0)
    return im, ImageDraw.Draw(im)


def ray(d, cx, cy, a, r0, r1, half, wavy=False):
    n = 24
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        r = r0 + (r1 - r0) * t
        bend = 0.10 * math.sin(t * math.pi * 2.0) if wavy else 0.0
        w = half * (1.0 - t) ** 0.8
        for s, out in ((-1, left), (1, right)):
            x, y = r, s * w * r0 + bend * r0
            out.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    d.polygon(left + right[::-1], fill=255)


def sun(cx, cy, r, rays, long, face, narrow=1.0):
    gold, g = layer()
    ink, l = layer()
    cx, cy, r = cx * K, cy * K, r * K
    for i in range(rays):
        a = math.tau * i / rays - math.pi / 2
        ray(g, cx, cy, a, r * 1.10, r * (long if i % 2 == 0 else long * 0.86), 0.115 if i % 2 == 0 else 0.10, i % 2 == 1)
    g.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)

    def e(x, y, a, b, fill=255, d=l):
        d.ellipse([cx + (x - a) * r, cy + (y - b) * r, cx + (x + a) * r, cy + (y + b) * r], fill=fill)

    def arc(x, y, a, b, p, q, w):
        l.arc([cx + (x - a) * r, cy + (y - b) * r, cx + (x + a) * r, cy + (y + b) * r], p, q, fill=255, width=int(w * r))
    arc(0, 0, 0.93, 0.93, 0, 360, 0.035)
    if face:
        for s in (-1, 1):
            arc(s * 0.36, -0.16, 0.26, 0.17, 195, 345, 0.055)                 # brows
            e(s * 0.36, -0.10, 0.19, 0.085)                                  # eyes
            e(s * 0.36, -0.10, 0.135, 0.050, 0)
            e(s * 0.36, -0.10, 0.052, 0.052)
            pts = [(s * 0.02, 0.33), (s * 0.18, 0.27), (s * 0.40, 0.33), (s * 0.60, 0.24), (s * 0.68, 0.10), (s * 0.64, 0.34), (s * 0.44, 0.47), (s * 0.20, 0.43), (s * 0.02, 0.40)]
            l.polygon([(cx + x * r, cy + y * r) for x, y in pts], fill=255)   # moustache
            arc(s * 0.07, 0.17, 0.08, 0.07, 0, 180, 0.030)                    # nose
        l.line([(cx - 0.055 * r, cy - 0.10 * r), (cx - 0.10 * r, cy + 0.17 * r)], fill=255, width=int(0.028 * r))
        arc(0, 0.50, 0.20, 0.10, 10, 170, 0.045)
        l.polygon([(cx, cy - 0.74 * r), (cx + 0.055 * r, cy - 0.50 * r), (cx, cy - 0.36 * r), (cx - 0.055 * r, cy - 0.50 * r)], fill=255)   # tilak
    else:
        arc(0, 0, 0.70, 0.70, 0, 360, 0.03)
        for i in range(12):                                                  # a rosette, as on their shields and bindings
            a = math.tau * i / 12
            e(0.42 * math.cos(a), 0.42 * math.sin(a), 0.085, 0.085)
        e(0, 0, 0.15, 0.15)
    if narrow != 1.0:                    # the game flies this one longer: draw it narrower, so that it comes out round
        out = []
        for im in (gold, ink):
            w = int(W * K * narrow)
            n = Image.new("L", im.size, 0)
            n.paste(im.resize((w, H * K), Image.LANCZOS), (int(cx * (1 - narrow)), 0))
            out.append(n)
        gold, ink = out
    return gold, ink


def finish(gold, ink, seed):
    small = lambda im: np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255
    rng = np.random.default_rng(seed)
    g, n = small(gold), small(ink)
    h = np.asarray(gold.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3)), np.float32) / 255 - n * 0.6
    gy, gx = np.gradient(h)
    relief = np.clip(0.5 - (gx + gy) * 2.6, 0, 1)
    yy, xx = np.mgrid[0:H, 0:W]
    weave = 0.5 + 0.10 * np.sin(xx * math.pi / 2) * np.sin(yy * math.pi / 2)
    thread = 0.10 * np.sin((xx + yy) * math.pi / 2.5)
    wear = Image.fromarray((rng.random((H // 40, W // 40)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
    wear = (np.asarray(wear, np.float32) / 255 - 0.5) * 0.22
    light = np.where(g > 0.5, relief + thread, weave + (relief - 0.5) * 0.5) + wear + rng.normal(0, 0.02, (H, W))
    return np.dstack([g, np.clip(light, 0, 1), n])


def hem(im, box, w):
    ImageDraw.Draw(im).rectangle([v * K for v in box], outline=255, width=w * K)


def main():
    g, i = sun(W * 0.5, H * 0.5, 118, 24, 2.15, True)
    hem(g, [10, 10, W - 10, H - 10], 16)
    hem(g, [36, 36, W - 36, H - 36], 4)
    mewar = finish(g, i, 1)
    g, i = sun(W * 0.24, H * 0.5, 96, 32, 1.75, False, 1 / LONG)
    d = ImageDraw.Draw(g)
    a = [(10, 14), (W - 60, H // 2 - 6), (W - 60, H // 2 + 6), (10, H - 14)]     # the hem follows the triangle
    d.line([(x * K, y * K) for x, y in a + a[:1]], fill=255, width=18 * K, joint="curve")
    mughal = finish(g, i, 2)
    out = np.concatenate([mewar, mughal], 1)
    Image.fromarray((out * 255).astype(np.uint8)).save(sys.argv[1].rstrip("/") + "/flags.webp", quality=88)
    gold = out[..., 0] * (1 - out[..., 2])
    thin = np.dstack([np.ones_like(gold)] * 3 + [gold])
    Image.fromarray((thin * 255).astype(np.uint8)).resize((512, 160), Image.LANCZOS).save(sys.argv[1].rstrip("/") + "/flag_thread.webp", quality=88)


main()
