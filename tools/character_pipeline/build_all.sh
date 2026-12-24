#!/bin/bash
# Builds every 3D character: MakeHuman body + period costume -> CMU mocap -> glTF.
# Needs: Python 3.11 with bpy 4.2 (pip install bpy==4.2.0), MPFB2 installed as a
# Blender extension (see README.md), MH_ASSETS / CMU_BVH / PIPE_WORK env vars.
set -e
PY=${PY:-python3.11}
cd "$(dirname "$0")"
OUT=${OUT:-../../assets/3d/characters}
W=${PIPE_WORK:-$HOME/ajeya_work}
mkdir -p "$W"
for c in ${CHARS:-shivaji pratap lakshmibai lachit soldier}; do
  $PY build_character.py $c "$W/$c.blend"
  $PY retarget.py "$W/$c.blend" "$OUT/$c.glb"
  $PY render_preview.py "$W/$c.blend" "$W/$c.png"
done
