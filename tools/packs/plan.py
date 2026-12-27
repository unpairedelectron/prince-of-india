#!/usr/bin/env python3
"""Which files come later in the small test APK. The Play bundle holds everything.

  plan.py write   sorts the files into parts (build/extras/plan.json) and puts
                  them on the exclude list of the APK presets (not of the bundles)
  plan.py seal    after make_parts.gd: sizes and SHA-256 into data/extras.json;
                  the parts get names with their content in them
"""
import hashlib, json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
URL = "https://github.com/unpairedelectron/prince-of-india/releases/download/extras/"
PROBE = "res://assets/env/udai_far.webp"
PART = 8_000_000
LATER = [r"env/photo2/", r"env/(udai|kumbhal|chavand|hills)/", r"env/(nal|kumbh|hills|udai)_\w+\.webp", r"env/clouds\.webp", r"env/paving\.jpg",
         r"env/sky_(dawn|eve|lake|night|rain)\.jpg", r"3d/cast/(kiladar|amar|bhama|punja|kisan|stri)[._]", r"3d/pony/",
         r"3d/characters/(lachit|lakshmibai|shivaji|soldier)[._]",      # of the earlier game
         r"audio/music/(dawn|raat|sanjh|varsha)(_fight)?\.ogg", r"ui/posters/(gift|ride|climb|duel|faujdar|joust)_"]

def cost(f):
    t = open(f + ".import").read()
    return sum(os.path.getsize(p) for p in set(re.findall(r'res://(\.godot/imported/[^"\]]+)', t)))

def later():
    out = []
    for d, _, fs in os.walk("assets"):
        for f in fs:
            p = os.path.join(d, f)
            if os.path.exists(p + ".import") and any(re.match("assets/" + r, p) for r in LATER):
                out.append(p)
    return sorted(out)

if sys.argv[1] == "write":
    parts, room = [], []
    for f in sorted(later(), key=lambda f: (-cost(f), f)):
        k = next((i for i, r in enumerate(room) if r >= cost(f)), None)
        if k is None:
            parts.append([]); room.append(PART); k = len(parts) - 1
        parts[k].append(f); room[k] -= cost(f)
    os.makedirs("build/extras", exist_ok=True)
    json.dump(parts, open("build/extras/plan.json", "w"), indent=1)
    s = open("export_presets.cfg").read()
    base = "tests/*, assets/env/far.webp, assets/env/ghati_a.webp, assets/env/ghati_b.webp, assets/env/ghati_mid.webp, tools/*, documentation/*, android/*, assets/ui/store/feature_graphic_1024x500.png, assets/ui/store/adaptive_*, assets/ui/store/icon_192.png"
    blocks = re.split(r"(?m)^(?=\[preset\.\d+\]$)", s)
    for i, b in enumerate(blocks):
        if 'platform="Android"' in b:
            blocks[i] = re.sub(r'(?m)^exclude_filter=.*$', 'exclude_filter="%s"' % ", ".join([base] + ([] if "gradle_build/export_format=1" in b else later())), b)
    open("export_presets.cfg", "w").write("".join(blocks))
    print(len(later()), "files in", len(parts), "parts")
else:
    out = []
    for i in range(len(json.load(open("build/extras/plan.json")))):
        src = "build/extras/part%d.pck" % i
        h = hashlib.sha256(open(src, "rb").read()).hexdigest()
        name = "ajeya-%d-%s.pck" % (i, h[:10])
        os.replace(src, "build/extras/" + name)
        out.append({"file": name, "size": os.path.getsize("build/extras/" + name), "sha256": h})
    json.dump({"url": URL, "probe": PROBE, "parts": out}, open("data/extras.json", "w"), indent=1)
    print(sum(p["size"] for p in out), "bytes in", len(out), "parts")
