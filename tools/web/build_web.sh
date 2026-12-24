#!/bin/sh
# Builds build/web/: the browser version, cut into pieces small enough for a
# host with a per-file limit. index.html joins them again. Needs GODOT and the
# web_nothreads_release.zip export template.
set -e
cd "$(dirname "$0")/../.."
rm -rf build/web build/web_raw && mkdir -p build/web build/web_raw && touch build/.gdignore
"${GODOT:-godot}" --headless --path . --export-release Web build/web_raw/ajeya.html
cp build/web_raw/ajeya.js build/web_raw/ajeya.audio*.js tools/web/index.html tools/web/poster.jpg build/web/
python3 - <<'PY'
import gzip, json
P = 24 << 20
out = {}
for name, data in (("ajeya.wasm", gzip.compress(open("build/web_raw/ajeya.wasm", "rb").read(), 9, mtime=0)),
                   ("ajeya.pck", open("build/web_raw/ajeya.pck", "rb").read())):
    out[name] = []
    for i in range(0, len(data), P):
        f = "%s.%d.bin" % (name.replace(".", "-"), i // P)
        open("build/web/" + f, "wb").write(data[i:i + P])
        out[name].append([f, len(data[i:i + P])])
json.dump(out, open("build/web/parts.json", "w"))
PY
ls -la build/web
