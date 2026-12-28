#!/bin/sh
# pack.sh FOLDER : the arena's server as a small Godot project of its own (no pictures, no sound, no game).
# Then, on the server:  godot --headless --path FOLDER --import   (once), and   godot --headless --path FOLDER
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
out=${1:?where to}
mkdir -p "$out/server" "$out/scripts/arena"
cp "$here"/server/arena_server.gd "$here"/server/main.gd "$here"/server/main.tscn "$out/server/"
for f in duel_core duel_men rollback arena_words arena_rank; do cp "$here/scripts/arena/$f.gd" "$out/scripts/arena/"; done
cat > "$out/project.godot" <<P
config_version=5
[application]
config/name="Ajeya Arena Server"
run/main_scene="res://server/main.tscn"
P
echo "packed into $out"
