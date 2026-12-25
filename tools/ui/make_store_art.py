#!/usr/bin/env python3
"""Icon, launcher layers and the store's wide picture, from the game's own art.
  python3 tools/ui/make_store_art.py <folder with rider_N.png from icon_shot>
"""
import math, os, re, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
OUT = os.path.join(ROOT, "assets/ui/store")
HEAD = os.path.join(ROOT, "assets/ui/fonts/rozha_one.woff2")
BODY = os.path.join(ROOT, "assets/ui/fonts/mukta_600.woff2")


def rider(folder, n, turn):
    i = Image.open(os.path.join(folder, "rider_%d.png" % n)).convert("RGBA")
    i = i.rotate(turn, Image.BICUBIC, expand=True)
    return i.crop(i.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())


def mix(a, b, t):
    return tuple(int(a[k] + (b[k] - a[k]) * t) for k in range(3))


def sun(size, r):
    """Dark red dusk with the sun of Mewar in it."""
    k = 2
    n = size * k
    c = n / 2
    small = Image.new("RGB", (128, 128))
    for y in range(128):
        for x in range(128):
            d = min(1.0, math.hypot(x - 64, y - 64) / 82)
            small.putpixel((x, y), mix((196, 62, 24), (58, 10, 26), d ** 0.8))
    img = small.resize((n, n), Image.BICUBIC)
    rays = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(rays)
    R = r * n
    for i in range(24):
        a = i * math.tau / 24
        far, half = R * (1.52 if i % 2 == 0 else 1.28), 0.075
        d.polygon([(c + math.cos(a - half) * R, c + math.sin(a - half) * R), (c + math.cos(a) * far, c + math.sin(a) * far),
                   (c + math.cos(a + half) * R, c + math.sin(a + half) * R)], fill=255)
    img.paste((240, 160, 44), (0, 0), rays)
    disc = Image.new("L", (n, n), 0)
    ImageDraw.Draw(disc).ellipse([c - R * 1.03, c - R * 1.03, c + R * 1.03, c + R * 1.03], fill=255)
    img.paste((150, 44, 18), (0, 0), disc)
    face = Image.new("RGB", (1, 256))
    for y in range(256):
        face.putpixel((0, y), mix((255, 226, 130), (238, 140, 34), y / 255))
    face = face.resize((n, int(2 * R)))
    full = Image.new("RGB", (n, n))
    full.paste(face, (0, int(c - R)))
    disc = Image.new("L", (n, n), 0)
    ImageDraw.Draw(disc).ellipse([c - R * 0.98, c - R * 0.98, c + R * 0.98, c + R * 0.98], fill=255)
    img.paste(full, (0, 0), disc)
    return img.resize((size, size), Image.LANCZOS)


def put(base, man, width, cx, cy, edge):
    """The rider with a dark line round him, so that he stands out when small."""
    m = man.resize((width, int(man.height * width / man.width)), Image.LANCZOS)
    pad = edge * 3
    big = Image.new("RGBA", (m.width + 2 * pad, m.height + 2 * pad))
    big.paste(m, (pad, pad))
    a = big.getchannel("A")
    line = a.filter(ImageFilter.MaxFilter(edge * 2 + 1)).filter(ImageFilter.GaussianBlur(0.7))
    at = (int(cx - big.width / 2), int(cy - big.height / 2))
    dark = Image.new("RGBA", big.size, (44, 10, 18, 255))
    dark.putalpha(line)
    layer = Image.new("RGBA", base.size)
    layer.paste(dark, at)
    top = Image.new("RGBA", base.size)
    top.paste(big, at)
    layer.alpha_composite(top)
    if base.mode == "RGB":
        base.paste(layer, (0, 0), layer)
    else:
        base.alpha_composite(layer)
    return base


def words(img, at, text, font, fill, shadow=3):
    d = ImageDraw.Draw(img)
    d.text((at[0] + shadow, at[1] + shadow), text, font=font, fill=(40, 10, 22))
    d.text(at, text, font=font, fill=fill)


def wide(man):
    src = open(os.path.join(ROOT, "scripts/ui/poster.gd")).read()
    pic = Image.open(os.path.join(ROOT, "assets/ui/posters/haldighati_set.webp")).convert("RGB")
    s = 1024 / 1240
    pic = pic.crop((180, 740 - int(500 / s) - 20, 180 + 1240, 740 - 20)).resize((1024, 500), Image.LANCZOS)
    veil = Image.new("L", (1024, 1))
    for x in range(1024):
        veil.putpixel((x, 0), int(225 * max(0.0, 1 - x / 640) ** 0.8))
    pic.paste((46, 10, 26), (0, 0), veil.resize((1024, 500)))
    glow = Image.new("L", (1024, 500), 0)
    ImageDraw.Draw(glow).ellipse([600, 20, 1010, 430], fill=130)
    pic.paste((255, 214, 130), (0, 0), glow.filter(ImageFilter.GaussianBlur(60)))
    foot = Image.new("L", (1024, 500), 0)
    ImageDraw.Draw(foot).ellipse([590, 428, 960, 470], fill=150)
    pic.paste((50, 24, 20), (0, 0), foot.filter(ImageFilter.GaussianBlur(12)))
    put(pic, man, 470, 768, 262, 1)
    words(pic, (54, 128), "AJEYA", ImageFont.truetype(HEAD, 128), (255, 240, 204))
    words(pic, (60, 278), "Legends Who Never Bowed", ImageFont.truetype(HEAD, 34), (255, 214, 130), 2)
    words(pic, (60, 330), "The story of Maharana Pratap", ImageFont.truetype(BODY, 24), (246, 224, 190), 2)
    return pic


if __name__ == "__main__":
    f = sys.argv[1]
    up, run = rider(f, 0, 17), rider(f, 2, 0)
    icon = put(sun(1024, 0.29), up, 800, 505, 515, 7).resize((512, 512), Image.LANCZOS)
    icon.save(OUT + "/icon_512.png")
    icon.resize((192, 192), Image.LANCZOS).save(OUT + "/icon_192.png")
    sun(432, 0.20).save(OUT + "/adaptive_background_432.png")          # a phone shows the middle two thirds
    put(Image.new("RGBA", (1296, 1296)), up, 660, 645, 655, 7).resize((432, 432), Image.LANCZOS).save(OUT + "/adaptive_foreground_432.png")
    wide(run).save(OUT + "/feature_graphic_1024x500.png")
