"""Launcher and store pictures from the realistic art. Usage: make_icons_from_art.py ICON(square) BANNER(1024x500)"""
import os, sys
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/store/")
art = Image.open(sys.argv[1]).convert("RGB")
W = art.width
X, S = round(W * .17), round(W * .8)                 # the part shown: face, turban and spear head
crop = art.crop((X, 0, X + S, S))
for n in (512, 192):
    crop.resize((n, n), Image.LANCZOS).save(OUT + "icon_%d.png" % n)
# Android cuts its own shape out of the middle 288 of 432 pixels; the rest only shows when the icon moves
N, V = 432, 288
back = crop.resize((N, N), Image.LANCZOS).filter(ImageFilter.GaussianBlur(24))
k = V / S
whole = art.resize((round(W * k), round(W * k)), Image.LANCZOS)
at = (round((N - V) / 2 - X * k), (N - V) // 2)
full = back.copy()
full.paste(whole, at)
full.save(OUT + "adaptive_background_432.png")       # the picture is one piece, so it is the background
Image.new("RGBA", (N, N), (0, 0, 0, 0)).save(OUT + "adaptive_foreground_432.png")
Image.open(sys.argv[2]).convert("RGB").save(OUT + "feature_graphic_1024x500.png")
# One-colour icon for phones with themed icons: the sun of Mewar and his spear
import math
from PIL import ImageDraw
Q = 4
one = Image.new("L", (N * Q, N * Q), 0)
d = ImageDraw.Draw(one)
c = N * Q / 2
def at_(a, r):
    return (c + math.sin(a) * r * Q, c - math.cos(a) * r * Q)
for i in range(16):
    a = i * math.pi / 8
    d.polygon([at_(a - .13, 80), at_(a, 128 if i % 2 == 0 else 108), at_(a + .13, 80)], fill=255)
d.ellipse([c - 74 * Q, c - 74 * Q, c + 74 * Q, c + 74 * Q], fill=255)
spear = [(0, -60), (15, -18), (15, -6), (6, 4), (14, 10), (14, 15), (5, 15), (5, 60)]
d.polygon([(c + x * Q, c + y * Q) for x, y in spear] + [(c - x * Q, c + y * Q) for x, y in spear[::-1]], fill=0)
one = one.resize((N, N), Image.LANCZOS)
mono = Image.new("RGBA", (N, N), (255, 255, 255, 0))
mono.putalpha(one)
mono.save(OUT + "adaptive_monochrome_432.png")
