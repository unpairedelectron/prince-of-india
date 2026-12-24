#!/bin/sh
# Builds build/ajeya.apk (arm64). Needs: GODOT (4.5.2 editor binary), JAVA_HOME
# (JDK 17), ANDROID_HOME, and the release key in
# GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD.
set -e
cd "$(dirname "$0")/../.."
grep -q recordExits android/build/src/com/godot/game/GodotApp.java 2>/dev/null || sh tools/android/setup_template.sh
mkdir -p build && rm -f build/ajeya.apk
"${GODOT:-godot}" --headless --path . --export-release "Android APK" build/ajeya.apk
test -f build/ajeya.apk && ls -la build/ajeya.apk
