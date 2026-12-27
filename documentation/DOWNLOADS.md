# Chapters 2 to 7 by download: the small test APK only
Since 27 Dec 2026 the bundle for Google Play (presets "Android" and "Android Unsigned") holds **every chapter** and has no internet
permission. When a phone changes to it, the game removes the parts it had downloaded. What follows is about the presets "Android APK" and "Android Debug".

That package holds the menu, Haldighati and the endless ring. `scripts/managers/extras.gd` fetches the rest
from the address in `data/extras.json`, checks each part's SHA-256 and mounts it. Parts hold pictures, models and
music only, never scripts. The editor and the browser version have everything from the start.

After changing any later chapter's assets, or which files come later (`LATER` in `tools/packs/plan.py`):
1. `godot --headless --path . --import`
2. `python3 tools/packs/plan.py write`
3. `godot --headless --path . --script res://tools/packs/make_parts.gd`
4. `python3 tools/packs/plan.py seal`
5. Put the new `build/extras/ajeya-*.pck` files at that address **before** giving out the package. Keep the old
   ones there: their names contain their content, and older versions still ask for them.
6. Export the Android package.
