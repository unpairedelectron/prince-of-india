#!/bin/sh
# Builds build/ajeya-debug.apk: debug engine, debuggable, own package
# (in.ajeya.game.debug) so it installs beside the normal game. Needs GODOT,
# JAVA_HOME, ANDROID_HOME and a debug key in GODOT_ANDROID_KEYSTORE_DEBUG_PATH /
# _USER / _PASSWORD.
set -e
cd "$(dirname "$0")/../.."
grep -q recordExits android/build/src/com/godot/game/GodotApp.java 2>/dev/null || sh tools/android/setup_template.sh
mkdir -p build && rm -f build/ajeya-debug.apk
"${GODOT:-godot}" --headless --path . --export-debug "Android Debug" build/ajeya-debug.apk
test -f build/ajeya-debug.apk && ls -la build/ajeya-debug.apk
