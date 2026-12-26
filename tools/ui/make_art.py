"""The chapter pictures for the game from the full-size stills (made with Kling AI,
see documentation/store/realistic_art.md).   python3 -I make_art.py <folder with id.png>"""
import sys, os
from PIL import Image
src, out = sys.argv[1], os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/art")
for f in sorted(os.listdir(src)):
    if not f.endswith(".png"):
        continue
    a = Image.open(os.path.join(src, f)).convert("RGB")
    a = a.resize((2080, round(2080 * a.size[1] / a.size[0])), Image.LANCZOS)
    p = os.path.join(out, f[:-4] + ".webp")
    a.save(p, quality=84, method=6)
    print(f, a.size, os.path.getsize(p))
