"""App icon, adaptive icon layers and feature graphic for AJEYA (drawn, no external art)."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
OUT = sys.argv[1]
SHOT = sys.argv[2]
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
GOLD = (226, 184, 74)
DARK_GOLD = (122, 90, 26)

def background(n, fg=None):
    im = Image.new("RGB", (n, n))
    px = im.load()
    c = n / 2
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - c, y - c * 0.85) / (n * 0.75)
            t = min(1.0, d)
            a = (232, 137, 43); b = (28, 22, 58)
            px[x, y] = tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))
    return im

def talwar(d, cx, cy, L, ang, w, flip):
    pts = []
    for i in range(21):
        f = i / 20
        curve = 0.16 * L * f * f * (-1 if flip else 1)
        x = f * L
        px = cx + math.cos(ang) * x - math.sin(ang) * curve
        py = cy + math.sin(ang) * x + math.cos(ang) * curve
        pts.append((px, py))
    for i in range(len(pts) - 1):
        ww = max(2, int(w * (1 - 0.6 * (i / 20) ** 3)))
        d.line([pts[i], pts[i + 1]], fill=(236, 240, 244), width=ww)
    hx, hy = cx - math.cos(ang) * L * 0.16, cy - math.sin(ang) * L * 0.16
    d.line([(hx, hy), (cx, cy)], fill=GOLD, width=int(w * 1.3))
    gx, gy = -math.sin(ang) * L * 0.09, math.cos(ang) * L * 0.09
    d.line([(cx - gx, cy - gy), (cx + gx, cy + gy)], fill=GOLD, width=int(w * 0.9))

def emblem(n, with_text=True):
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n / 2
    cy = n * (0.44 if with_text else 0.5)
    L = n * 0.9
    talwar(d, c - L * 0.36, cy + L * 0.36, L, -math.pi / 4, n * 0.026, False)
    talwar(d, c + L * 0.36, cy + L * 0.36, L, -3 * math.pi / 4, n * 0.026, True)
    r = n * 0.24
    d.ellipse([c - r - n * 0.012, cy - r - n * 0.012, c + r + n * 0.012, cy + r + n * 0.012], fill=GOLD)
    d.ellipse([c - r, cy - r, c + r, cy + r], fill=(58, 34, 20))
    d.ellipse([c - r * 0.8, cy - r * 0.8, c + r * 0.8, cy + r * 0.8], outline=DARK_GOLD, width=max(2, int(n * 0.008)))
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        bx, by = c + math.cos(a) * r * 0.48, cy + math.sin(a) * r * 0.48
        br = r * 0.13
        d.ellipse([bx - br, by - br, bx + br, by + br], fill=GOLD)
    br = r * 0.2
    d.ellipse([c - br, cy - br, c + br, cy + br], fill=GOLD)
    if with_text:
        f = ImageFont.truetype(SERIF, int(n * 0.17))
        tw = d.textlength("AJEYA", font=f)
        tx, ty = c - tw / 2, n * 0.74
        for ox, oy in ((-3, 0), (3, 0), (0, -3), (0, 3), (2, 2), (-2, 2)):
            d.text((tx + ox * n / 512, ty + oy * n / 512), "AJEYA", font=f, fill=(20, 12, 8))
        d.text((tx, ty), "AJEYA", font=f, fill=GOLD)
    return im

icon = background(512).convert("RGBA")
icon.alpha_composite(emblem(512))
icon.convert("RGB").save(OUT + "/icon_512.png")
icon.resize((192, 192), Image.LANCZOS).convert("RGB").save(OUT + "/icon_192.png")
background(432).save(OUT + "/adaptive_background_432.png")
fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
fg.alpha_composite(emblem(300, with_text=False), (66, 66))   # safe zone: centre 66%
fg.save(OUT + "/adaptive_foreground_432.png")
# feature graphic 1024x500: an in-game 3D frame + title
shot = Image.open(SHOT).convert("RGB")
k = max(1024 / shot.width, 500 / shot.height)
shot = shot.resize((int(shot.width * k), int(shot.height * k)), Image.LANCZOS)
fgx = Image.new("RGB", (1024, 500), (18, 12, 30))
fgx.paste(shot.crop((0, shot.height - 500, 1024 - 300, shot.height)), (300, 0))   # bottom of the frame: no HUD
grad = Image.new("RGBA", (1024, 500))
gd = ImageDraw.Draw(grad)
for x in range(1024):
    a = int(max(0, 245 - max(0, x - 300) * 0.9))
    gd.line([(x, 0), (x, 500)], fill=(18, 12, 30, a))
fgx = fgx.convert("RGBA")
fgx.alpha_composite(grad)
d = ImageDraw.Draw(fgx)
em = emblem(170, with_text=False)
fgx.alpha_composite(em, (40, 60))
f1 = ImageFont.truetype(SERIF, 96)
f2 = ImageFont.truetype(SERIF, 34)
f3 = ImageFont.truetype(SERIF, 26)
for ox, oy in ((-3, 0), (3, 0), (0, 3), (0, -3)):
    d.text((230 + ox, 70 + oy), "AJEYA", font=f1, fill=(12, 8, 6))
d.text((230, 70), "AJEYA", font=f1, fill=GOLD)
for txt, pos, font, col in (("LEGENDS WHO NEVER BOWED", (236, 185), f2, (243, 227, 192)), ("4 legends.  29 battles.  Zero surrender.", (236, 240), f3, (240, 150, 50))):
    for ox, oy in ((-2, 0), (2, 0), (0, 2), (0, -2), (2, 2), (-2, -2)):
        d.text((pos[0] + ox, pos[1] + oy), txt, font=font, fill=(12, 8, 6))
    d.text(pos, txt, font=font, fill=col)
fgx.convert("RGB").save(OUT + "/feature_graphic_1024x500.png")
print("ok")
