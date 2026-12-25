"""Real-looking surfaces for the 2.5D land, from pictures made with Kling (prompts: documentation/store/realistic_art.md).
make_photo.py RAW_DIR OUT_DIR : RAW holds ground, rock, trees, plants, rocks, hills, hills2, sky, cuirass, hide (.png)
Cut-outs were made on pure blue: keyed here, their edges cleaned, packed into one picture (cards.webp + cards.json)."""
import os, sys
import photo_kit as kit
from photo_kit import *
RAW, OUT = kit.RAW, kit.OUT = sys.argv[1:3]

WANT = [("trees", 3, 2, [("dhok0", 560), ("dhok1", 500), ("bare0", 520), ("bush0", 370), ("bush1", 370), ("bush2", 300)]),
        ("rocks", 3, 2, [("crag0", 430), ("crag1", 450), None, ("rock0", 260), ("rock1", 230), None]),
        ("plants", 4, 2, [("thor0", 450), ("thor1", 340), ("reed0", 380), ("grass0", 200), ("grass1", 260), ("thorn0", 270), ("weed0", 170), ("grass2", 190)])]
pics = {}
for name, cols, rows, names in WANT:
    for b, n in zip(pieces(name, cols * rows, [(.3815, 0, .5), (.626, 0, .5), (.376, .5, 1), (.617, .5, 1)] if name == "rocks" else None), names):
        if n:
            pics[n[0]] = shrink(*b, n[1])
pack(pics, "cards")

hills("hills", "hills_a", (0, .955))
if os.path.exists(RAW + "/hills2.png"):
    hills("hills2", "hills_b", (0, 1))

for n, k in (("ground", 9), ("rock", 9)):
    a = load(n)
    if n == "ground":                                     # without its biggest stones, which the eye would count
        a = a[400:1920, 350:1870]
    t = flat(tile(a, 1024))
    save(t, n); save(relief(t, k), n + "_n", 90)
sky("sky", "sky")
if os.path.exists(RAW + "/hide.png"):
    t = flat(tile(load("hide"), 512), .3); save(t, "hide")
if os.path.exists(RAW + "/cuirass.png"):
    Image.open(RAW + "/cuirass.png").convert("RGB").resize((512, 512), Image.LANCZOS)\
        .point(lambda v: int(255 * min(1, (v / 255) ** .85 * 1.05))).save(OUT + "/cuirass.png")      # polished: it shines at arm's length
