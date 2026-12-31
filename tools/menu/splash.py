#!/usr/bin/env python3
"""The opening card: the sun of Mewar and the title, on the dark that the menu fades in from.
Writes assets/ui/store/splash.png. Its rim is exactly the colour the engine fills the rest of the screen with
(application/boot_splash/bg_color), so no edge shows on any shape of phone."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
W, H = 1280, 720
BG = np.array([13, 8, 18], float)
f = np.asarray(Image.open('assets/env/photo/flags.webp').convert('RGB'), float) / 255.
sun = f[64:576, 256:768]
gold = np.clip((sun[..., 0] - .12) / .5, 0, 1)              # where the gold thread lies
lum = np.clip(sun[..., 1] * .55 + sun[..., 0] * .5, 0, 1)
side = 300
def size(a): return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).resize((side, side), Image.LANCZOS), float) / 255.
gold, lum, blue = size(gold), size(lum), size(sun[..., 2])
y, x = np.mgrid[0:H, 0:W]
r = np.hypot((x - W / 2) / 560., (y - 285) / 330.)
glow = np.clip(1 - r, 0, 1)[..., None] ** 2.0
img = BG + glow * np.array([120, 52, 16])
cx, cy = W // 2 - side // 2, 285 - side // 2 - 35
light = np.array([255, 224, 150]) * (0.35 + 0.75 * lum[..., None])
dark = np.array([96, 34, 10])
col = dark + (light - dark) * np.clip(1.15 - 1.3 * blue[..., None], 0.15, 1)
a = gold[..., None]
img[cy:cy + side, cx:cx + side] = img[cy:cy + side, cx:cx + side] * (1 - a) + col * a
im = Image.fromarray(np.clip(img, 0, 255).astype('uint8'))
def words(t, font, yy, c, grow):
    l = Image.new('L', (W, H)); d = ImageDraw.Draw(l)
    w = sum(font.getlength(ch) + grow for ch in t) - grow
    xx = W / 2 - w / 2
    for ch in t:
        d.text((xx, yy), ch, font=font, fill=255); xx += font.getlength(ch) + grow
    shade = l.filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * .8))
    im.paste((0, 0, 0), (2, 4), shade)
    im.paste(c, (0, 0), l)
F = 'assets/ui/fonts/rozha_one.woff2'
words('AJEYA', ImageFont.truetype(F, 120), 400, (255, 240, 204), 14)
words('Legends Who Never Bowed', ImageFont.truetype(F, 34), 552, (232, 196, 128), 2)
im.save('assets/ui/store/splash.png', optimize=True)
