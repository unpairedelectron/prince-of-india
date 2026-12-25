"""The later chapters' share of real-looking pictures (made with Kling; prompts: documentation/store/realistic_art.md).
make_photo2.py RAW_DIR OUT_DIR : RAW holds trees, plants, rocks, hillsg, wood, falls, city, kumbh, earth, turf, wall, paving, plaster, sky_rain, sky_dawn, sky_night (.png)"""
import os, sys
import photo_kit as kit
from photo_kit import *
kit.RAW, kit.OUT = sys.argv[1:3]
OUT = kit.OUT
from numpy.lib.stride_tricks import sliding_window_view as sw

pics = {}
for name, cols, green, cool, names in [
        ("trees", 3, .80, 0, [None, ("dhau0", 640), ("mango0", 600), ("bamboo0", 600), ("palash0", 480), ("creeper0", 560)]),
        ("plants", 4, .86, 0, [("grass0", 300), ("grass1", 170), ("fern0", 280), ("bush0", 250), ("bush1", 270), ("reed0", 360), ("weed0", 170), ("grass2", 250)]),
        ("rocks", 2, .90, .12, [("crag0", 330), ("crag1", 440), ("boulder0", 290), ("boulder1", 190)])]:
    for b, n in zip(pieces(name, cols * 2, [(.276, 0, .5), (.519, 0, .5), (.771, 0, .5)] if name == "plants" else None, green, cool), names):
        if n:
            pics[n[0]] = shrink(*b, n[1])
pack(pics, "forest")


def range_of(name, out, crop, low, width, soft, holes=0.):
    """Land up to its skyline. low: where the picture ends below. soft = blue excess (b - r) that is still land, and that is all sky."""
    a = load(name); H, W = a.shape[:2]
    a = a[:int(H * low), int(W * crop[0]):int(W * crop[1])]
    d = a[..., 2] - a[..., 0]
    al = np.clip((soft[1] - d) / (soft[1] - soft[0]), 0, 1)
    solid = sw(np.pad(al > .5, ((0, 39), (0, 0)), mode="edge"), 40, axis=0).mean(-1) > .97       # below the first deep run of land all is land
    top = solid.argmax(0); yy = np.arange(a.shape[0])[:, None]
    al = np.where((yy > top[None] + 30) & (yy > H * holes), 1, al)             # holes: sky shows between the crowns down to here
    c = a.copy()                                                    # what the sky lent to edges and far slopes
    lim = np.maximum(c[..., 1], c[..., 0])
    c[..., 2] = np.where((yy < np.maximum(top[None] + 200, H * holes)) | (c[..., 2] > lim * 1.25), np.minimum(c[..., 2], lim), c[..., 2])
    y0 = max(0, int(np.where((al > .5).sum(1) > 5)[0][0]) - 10)
    im = shrink(c[y0:], al[y0:], round(width * (a.shape[0] - y0) / a.shape[1]))
    im.save(OUT + "/" + out + ".webp", quality=84, exact=True, method=6); print(out, im.size)


range_of("hillsg", "hills_wet", (0, 1), 1, 2048, (.24, .44))
range_of("wood", "wood", (0, 1), .90, 2048, (.10, .34), .52)
range_of("falls", "falls", (0, 1), 1, 2048, (.12, .36), .3)
range_of("city", "city", (.262, 1), .612, 2048, (.0, .10))
range_of("kumbh", "kumbh", (0, 1), 1, 2048, (.10, .26))

for n, box, size, k in [("earth", (0, 0, 2048, 2048), 1024, 7), ("wall", (300, 700, 1500, 1900), 1024, 9), ("paving", (500, 0, 1600, 1100), 1024, 6), ("plaster", (0, 0, 2048, 2048), 512, 5), ("turf", (0, 0, 2048, 2048), 1024, 0)]:
    a = load(n)[box[1]:box[3], box[0]:box[2]]
    t = flat(tile(flat(a, k=1.), size)); save(t, n)
    if n not in ("plaster", "turf"):
        save(relief(t, k), n + "_n", 90)
for n in ("rain", "dawn", "night"):
    sky("sky_" + n, "sky_" + n)
