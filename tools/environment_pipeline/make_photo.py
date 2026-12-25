"""Real-looking surfaces for the 2.5D land, from pictures made with Kling (prompts: documentation/store/realistic_art.md).
make_photo.py RAW_DIR OUT_DIR : RAW holds ground, rock, trees, plants, rocks, hills, hills2, sky, cuirass, hide (.png)
Cut-outs were made on pure blue: keyed here, their edges cleaned, packed into one picture (cards.webp + cards.json)."""
import json, os, sys
import numpy as np
from PIL import Image, ImageFilter
RAW, OUT = sys.argv[1:3]


def load(n):
    return np.asarray(Image.open(os.path.join(RAW, n + ".png")).convert("RGB")).astype(np.float32) / 255


def key(a, green=.70):
    """Blue screen: how much more blue than anything else, against the bare screen."""
    spill = a[..., 2] - np.maximum(a[..., 0], a[..., 1])
    al = np.clip(1 - (spill - .02) / .34, 0, 1)
    c = a.copy()
    c[..., 2] = np.minimum(c[..., 2], (c[..., 0] + c[..., 1]) * .5 * .86)          # evening light: nothing in it is bluish
    c = np.clip((c - (1 - al[..., None]) * np.array([0, .10, 0])) / np.maximum(al[..., None], .35), 0, 1)
    c[..., 1] = np.maximum(c[..., 1], c[..., 0] * green)                              # nor violet, where a thin stalk let the screen through
    c[..., 2] = np.minimum(c[..., 2], c[..., 1] * .84)
    return c, al


def bleed(c, al):
    """Colour under the cut edge, so that small sizes get no halo."""
    im, w = Image.fromarray((c * al[..., None] * 255).astype(np.uint8)), Image.fromarray((al * 255).astype(np.uint8))
    out = c * (al > .9)[..., None]; done = (al > .9).astype(np.float32)
    for r in (2, 6, 18, 60):
        b = np.asarray(im.filter(ImageFilter.GaussianBlur(r))).astype(np.float32)
        k = np.asarray(w.filter(ImageFilter.GaussianBlur(r))).astype(np.float32)
        f = (k > 3) & (done < .5)
        out[f] = np.clip(b[f] / k[f][:, None], 0, 1); done[f] = 1
    return out


def pieces(name, n, cuts=None):
    """The n biggest things on the sheet, row by row, each without its neighbours."""
    c, al = key(load(name), .66 if name == "rocks" else .77); f = 16
    for x, y0, y1 in cuts or ():                          # neighbours whose rubble touches
        al[int(al.shape[0] * y0):int(al.shape[0] * y1), int(al.shape[1] * x) - 34:int(al.shape[1] * x) + 34] = 0
    H, W = al.shape[0] // f * f, al.shape[1] // f * f
    m = Image.fromarray(((al[:H, :W].reshape(H // f, f, W // f, f).max((1, 3)) > .4) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
    m, got = np.asarray(m).astype(np.int32), []
    left = m > 0
    lab = np.zeros(m.shape, np.int32)
    for y, x in zip(*np.where(left)):
        if lab[y, x] or not left[y, x]:
            continue
        k = len(got) + 1; st = [(y, x)]; lab[y, x] = k; size = 0
        while st:
            v, u = st.pop(); size += 1
            for q, r in ((v + 1, u), (v - 1, u), (v, u + 1), (v, u - 1)):
                if 0 <= q < m.shape[0] and 0 <= r < m.shape[1] and left[q, r] and not lab[q, r]:
                    lab[q, r] = k; st.append((q, r))
        got.append((size, k))
    out = []
    for size, k in sorted(got)[::-1][:n]:
        own = np.kron(lab == k, np.ones((f, f), bool))
        a = np.where(own, al[:H, :W], 0)
        ys, xs = np.where((a > .5).sum(1) > 3)[0], np.where((a > .5).sum(0) > 3)[0]
        sl = (slice(ys[0], ys[-1] + 1), slice(xs[0], xs[-1] + 1))
        out.append(((ys[0] + ys[-1]) / 2 > H * .5, (xs[0] + xs[-1]) / 2, c[:H, :W][sl], a[sl]))
    return [(q[2], q[3]) for q in sorted(out, key=lambda q: q[:2])]


def shrink(c, al, h):
    w = max(1, round(h * c.shape[1] / c.shape[0]))
    c = bleed(c, al)
    A = Image.fromarray((np.dstack([c, al]) * 255).astype(np.uint8), "RGBA")
    rgb = A.convert("RGB").resize((w, h), Image.LANCZOS)
    a = A.getchannel("A").resize((w, h), Image.LANCZOS)
    rgb.putalpha(a)
    return rgb


SIZE = 2048
WANT = [("trees", 3, 2, [("dhok0", 560), ("dhok1", 500), ("bare0", 520), ("bush0", 370), ("bush1", 370), ("bush2", 300)]),
        ("rocks", 3, 2, [("crag0", 430), ("crag1", 450), None, ("rock0", 260), ("rock1", 230), None]),
        ("plants", 4, 2, [("thor0", 450), ("thor1", 340), ("reed0", 380), ("grass0", 200), ("grass1", 260), ("thorn0", 270), ("weed0", 170), ("grass2", 190)])]
pics = {}
for name, cols, rows, names in WANT:
    for b, n in zip(pieces(name, cols * rows, [(.3815, 0, .5), (.626, 0, .5), (.376, .5, 1), (.617, .5, 1)] if name == "rocks" else None), names):
        if n:
            pics[n[0]] = shrink(*b, n[1])
atlas = np.zeros((SIZE, SIZE, 4), np.uint8); x = y = shelf = 0; at = {}
for n, im in sorted(pics.items(), key=lambda q: -q[1].height):
    if x + im.width + 12 > SIZE:
        x = 0; y += shelf + 12; shelf = 0
    assert y + im.height <= SIZE, (n, y)
    atlas[y:y + im.height, x:x + im.width] = np.asarray(im)
    at[n] = [x, y, im.width, im.height]; x += im.width + 12; shelf = max(shelf, im.height)
used = y + shelf
Image.fromarray(atlas, "RGBA").save(OUT + "/cards.webp", quality=88, exact=True, method=6)
json.dump({"size": SIZE, "at": at}, open(OUT + "/cards.json", "w"))
print("cards", len(at), "used", used)


def hills(name, out, crop, width=2048):
    a = load(name); H, W = a.shape[:2]
    a = a[:, int(W * crop[0]):int(W * crop[1])]
    d = a[..., 2] - a[..., 0]
    land = (d < -.10) | ((a[..., 2] < .40) & (d < .12))
    # the skyline: in every column the first place below which it stays land
    from numpy.lib.stride_tricks import sliding_window_view as sw
    run = sw(land, 24, axis=0).mean(-1) > .8
    top = run.argmax(0).astype(np.float32)
    top = np.median(sw(np.pad(top, 4, mode="edge"), 9), -1)
    yy = np.arange(H)[:, None]
    c, k2 = key(a)
    al = np.clip((yy - top[None] - 3) / 3, 0, 1) * np.where(yy > top[None] + 24, 1, np.clip(1 - (d - .02) / .25, 0, 1))
    y0 = max(0, int(top.min()) - 12)
    c, al = bleed(np.where((yy > top[None] + 24)[..., None], a, c), al)[y0:], al[y0:]
    im = shrink(c, al, round(width * c.shape[0] / c.shape[1]))
    im.save(OUT + "/" + out + ".webp", quality=86, exact=True, method=6); print(out, im.size)


hills("hills", "hills_a", (0, .955))
if os.path.exists(RAW + "/hills2.png"):
    hills("hills2", "hills_b", (0, 1))


def tile(a, n, w=.16):
    """Runs into itself: the edges are blended with the picture shifted by half, along a ragged line."""
    s = a.shape[0]; b = np.roll(a, (s // 2, s // 2), (0, 1))
    t = np.minimum(np.arange(s), s - 1 - np.arange(s)) / s
    g = a.mean(2); r = np.asarray(Image.fromarray((np.random.default_rng(3).random((24, 24)) * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC)) / 255.
    d = np.minimum(t[:, None], t[None]) + (r - .5) * .06 + (g - g.mean()) * .05
    k = np.clip((d - w * .45) / (w * .25), 0, 1); k = k * k * (3 - 2 * k)
    # the shifted picture has its own seams in the middle, where only the first is seen
    o = a * k[..., None] + b * (1 - k[..., None])
    im = Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.resize((n, n), Image.LANCZOS)).astype(np.float32) / 255


def flat(a, r=.12, k=.75):
    """Takes out broad light and dark, which would show as a pattern."""
    s = a.shape[0]; im = Image.fromarray((np.tile(a, (3, 3, 1)) * 255).astype(np.uint8)).resize((768, 768))
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(256 * r)).crop((256, 256, 512, 512)).resize((s, s), Image.BICUBIC)).astype(np.float32) / 255
    return np.clip(a - (b - b.mean((0, 1))) * k, 0, 1)


def relief(a, k):
    g = np.asarray(Image.fromarray((a.mean(2) * 255).astype(np.uint8))).astype(np.float32) / 255
    h = sum(w * (np.asarray(Image.fromarray((np.tile(g, (3, 3)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)))[g.shape[0]:2 * g.shape[0], g.shape[1]:2 * g.shape[1]] / 255.) for w, r in ((.35, 1), (.8, 3), (1.4, 9)))
    dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * .5 + .5


def save(a, n, q=88):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(OUT + "/" + n + ".jpg", quality=q)


for n, k in (("ground", 9), ("rock", 9)):
    a = load(n)
    if n == "ground":                                     # without its biggest stones, which the eye would count
        a = a[400:1920, 350:1870]
    t = flat(tile(a, 1024))
    save(t, n); save(relief(t, k), n + "_n", 90)
s = Image.open(RAW + "/sky.png").convert("RGB"); W, H = s.size
s = s.crop((0, 0, W, int(H * .97))).resize((2048, 840), Image.LANCZOS)
a = np.asarray(s).astype(np.float32); w = 260                     # it goes round: its right end runs into its left
g = np.linspace(0, 1, w)[None, :, None]; a[:, -w:] = a[:, -w:] * (1 - g) + a[:, :w][:, ::-1] * g
Image.fromarray(a.astype(np.uint8)).save(OUT + "/sky.jpg", quality=90)
if os.path.exists(RAW + "/hide.png"):
    t = flat(tile(load("hide"), 512), .3); save(t, "hide")
if os.path.exists(RAW + "/cuirass.png"):
    Image.open(RAW + "/cuirass.png").convert("RGB").resize((512, 512), Image.LANCZOS)\
        .point(lambda v: int(255 * min(1, (v / 255) ** .85 * 1.05))).save(OUT + "/cuirass.png")      # polished: it shines at arm's length
