#!/bin/sh
# (Re)creates android/build from the installed Godot 4.5.2 export templates and
# applies AJEYA's changes. Same as "Project > Install Android Build Template"
# followed by the exit recorder patch.
set -e
cd "$(dirname "$0")/../.."
T="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates}/4.5.2.stable"
rm -rf android/build
mkdir -p android/build
unzip -qo "$T/android_source.zip" -d android/build
touch android/build/.gdignore
printf '4.5.2.stable' > android/.build_version
# release lint needs hosts that are not always reachable; it does not affect the APK
grep -q checkReleaseBuilds android/build/build.gradle || \
  sed -i "s/^\(\s*\)abortOnError false/\1abortOnError false\n\1checkReleaseBuilds false/" android/build/build.gradle
python3 tools/android/patch_godot_app.py
