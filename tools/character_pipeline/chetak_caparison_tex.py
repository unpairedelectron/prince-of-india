from PIL import Image, ImageDraw
import math, sys
out = sys.argv[1]
W, H = 1024, 512
im = Image.new("RGB", (W, H), (128, 22, 26))
d = ImageDraw.Draw(im)
# subtle weave
for y in range(0, H, 4):
    d.line([(0, y), (W, y)], fill=(118, 18, 22))
gold = (214, 168, 70); dark = (70, 10, 14); saff = (232, 120, 40)
# bottom border (v=0 is bottom of the blanket -> image bottom)
bh = 92
d.rectangle([0, H - bh, W, H], fill=gold)
d.rectangle([0, H - bh + 10, W, H - bh + 16], fill=dark)
d.rectangle([0, H - 14, W, H - 8], fill=dark)
for x in range(0, W, 46):   # scallop / buta pattern in the border
    cx, cy = x + 23, H - bh // 2 + 2
    d.ellipse([cx - 14, cy - 18, cx + 14, cy + 14], fill=saff, outline=dark, width=3)
    d.ellipse([cx - 5, cy - 6, cx + 5, cy + 4], fill=dark)
# end borders
for x0 in (0, W - 40):
    d.rectangle([x0, 0, x0 + 40, H], fill=gold)
    d.rectangle([x0 + 16, 0, x0 + 24, H], fill=dark)
# field: scattered gold buti (small paisley-like motifs)
for j in range(5):
    for i in range(14):
        cx = 80 + i * 64 + (32 if j % 2 else 0); cy = 50 + j * 66
        if cy > H - bh - 30 or cx > W - 60: continue
        d.ellipse([cx - 9, cy - 12, cx + 9, cy + 8], fill=gold)
        d.ellipse([cx - 3, cy - 4, cx + 3, cy + 2], fill=(128, 22, 26))
        d.line([(cx + 6, cy - 10), (cx + 12, cy - 20)], fill=gold, width=3)
im.save(out)
