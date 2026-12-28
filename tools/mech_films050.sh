#!/bin/bash
# Draws films from recordings: tools/mech_films050.sh <recordings dir> <name:recording:shot:height> ...   Two of these at once is what this machine carries.
cd "$(dirname "$0")/.."
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
D="$1"; shift
mkdir -p build/films050
for job in "$@"; do
  IFS=: read -r name rec shot high <<< "$job"
  "$B" -b --factory-startup -P tools/mech_reel050.py -- "$D/$rec.json" "$D/f_$name" "$shot" 1 1 99999 "${high:-1080}" 2>&1 | grep -E "REEL|Error|line "
  "$B" -b --factory-startup -P tools/mech_reel050.py -- join "$D/f_$name" "$PWD/build/films050/$name.mp4" "${name//_/ } - Blender Render" 30 2>&1 | grep -E "REEL|Error"
done
