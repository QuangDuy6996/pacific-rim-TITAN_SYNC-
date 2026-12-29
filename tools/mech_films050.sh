#!/bin/bash
# Draws films from recordings: tools/mech_films050.sh <recordings dir> <name:recording:shot:height> ...
# Run one at a time and with no Studio in Play: two programs sharing the small GPU are slow and can make the driver drop out, which takes every 3D window with it.
# A film is joined only when every picture of its recording is there; after a crash the drawing goes on from where it stopped, five times at most.
cd "$(dirname "$0")/.."
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
D="$1"; shift
mkdir -p build/films050
missing() {  # throws broken pictures away, prints how many are still to be drawn
  ../kit/python -X utf8 - "$1" "$2" <<'P'
import json, sys, zlib
from pathlib import Path
want, d = len(json.loads(Path(sys.argv[1]).read_text())["frames"]), Path(sys.argv[2])
good = set()
for f in d.glob("*.png"):
    b = f.read_bytes()
    i, ok, end = 8, len(b) > 8, False
    while ok and i < len(b):
        n = int.from_bytes(b[i:i + 4], "big")
        ok = zlib.crc32(b[i + 4:i + 8 + n]) == int.from_bytes(b[i + 8 + n:i + 12 + n], "big")
        end = b[i + 4:i + 8] == b"IEND"
        i += 12 + n
    if ok and end:
        good.add(int(f.stem))
    else:
        f.unlink()
print(want - len(good & set(range(1, want + 1))))
P
}
bad=0
for job in "$@"; do
  IFS=: read -r name rec shot high <<< "$job"
  left=$(missing "$D/$rec.json" "$D/f_$name")
  for try in 1 2 3 4 5; do
    [ "$left" = 0 ] && break
    "$B" -b --factory-startup -P tools/mech_reel050.py -- "$D/$rec.json" "$D/f_$name" "$shot" 1 1 99999 "${high:-1080}" 2>&1 | grep -E "REEL|EXCEPTION|line " | head -5
    left=$(missing "$D/$rec.json" "$D/f_$name")
    [ "$left" = 0 ] || { echo "FILM $name: $left pictures left after try $try"; sleep 5; }
  done
  if [ "$left" != 0 ]; then echo "FILM $name NOT MADE: $left pictures missing"; rm -f "build/films050/$name.mp4"; bad=1; continue; fi
  "$B" -b --factory-startup -P tools/mech_reel050.py -- join "$D/f_$name" "$PWD/build/films050/$name.mp4" "${name//_/ } - Blender Render" 30 2>&1 | grep -E "REEL|Error"
done
exit $bad
