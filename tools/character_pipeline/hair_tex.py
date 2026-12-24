"""Four locks of hair side by side, drawn strand by strand (our own work): grey
value in RGB, coverage in alpha. Vertex colour tints it, so one texture serves
horse hair, beards and moustaches.   python3 hair_tex.py out.png"""
import sys, math, random
from PIL import Image, ImageDraw
K, W, H = 4, 256, 512
rnd = random.Random(7)
im = Image.new("RGBA", (W * K, H * K), (150, 150, 150, 0))
for lock in range(4):
    cx = (lock + .5) * 64 * K
    L = Image.new("RGBA", im.size, (150, 150, 150, 0)); d = ImageDraw.Draw(L)
    for i in range(210):
        x0 = rnd.gauss(0, 1) * 9.5; x0 = max(-25, min(25, x0))
        end = rnd.uniform(.62, 1.0) * (1 - .30 * abs(x0) / 25)
        x1 = x0 * rnd.uniform(.25, .75) + rnd.uniform(-3, 3)          # strands gather towards the tip
        ph, am = rnd.uniform(0, 6.3), rnd.uniform(0, 2.4)
        g = int(max(70, min(255, rnd.gauss(185, 38) - (i < 90) * 45)))   # the first ones lie underneath, darker
        pts = [(cx + (x0 + (x1 - x0) * t + am * math.sin(ph + t * 5) * t) * K, t * end * H * K) for t in [j / 22 for j in range(23)]]
        w = rnd.uniform(1.0, 2.1) * K
        for j in range(22):
            d.line([pts[j], pts[j + 1]], fill=(g, g, g, 255), width=max(1, int(w * (1 - (j / 22) ** 3 * .8))))
    im.alpha_composite(L)
im.resize((W, H), Image.LANCZOS).save(sys.argv[1], optimize=True)
