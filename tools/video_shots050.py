"""Finds the cuts in a folder of f_00001.jpg pictures (tools/video_frames050.py) and describes each shot. Run with Blender's own Python.

python video_shots050.py <frames> <fps> <out.json>     per shot: start, length, brightness, share of near-black, warm against cold, movement, flashes
"""
import json, sys
from pathlib import Path
import numpy as np, OpenImageIO as oi
d, fps, out = Path(sys.argv[1]), float(sys.argv[2]), sys.argv[3]
files = sorted(d.glob("f_*.jpg"))
small = []
for f in files:
    b = oi.ImageBufAlgo.resize(oi.ImageBuf(str(f)), roi=oi.ROI(0, 64, 0, 36, 0, 1, 0, 3))
    small.append(b.get_pixels(oi.FLOAT)[..., :3])
a = np.stack(small)
light = a.mean(-1)
hist = np.stack([np.concatenate([np.histogram(f[..., c], 12, (0, 1))[0] for c in range(3)]) for f in a]) / (64 * 36 * 3)
jump = np.abs(np.diff(hist, axis=0)).sum(1)
move = np.abs(np.diff(light, axis=0)).mean((1, 2))
cuts, last = [0], 0
for i in range(1, len(a)):
    near = jump[max(0, i - 7):i + 6]
    if jump[i - 1] > 0.33 and jump[i - 1] == near.max() and jump[i - 1] > 2.2 * np.median(near) and i - last >= 5:
        cuts.append(i); last = i
cuts.append(len(a))
shots = []
for s, e in zip(cuts, cuts[1:]):
    m, l = a[s:e], light[s:e].mean((1, 2))
    shots.append(dict(start=round(s / fps, 2), length=round((e - s) / fps, 2), light=round(float(l.mean()), 3), dark=round(float((light[s:e] < 0.08).mean()), 2),
                      warm=round(float((m[..., 0] - m[..., 2]).mean()), 3), move=round(float(move[s:e - 1].mean()) if e - s > 1 else 0, 4),
                      flash=int(((np.diff(l) > 0.09) & (l[1:] > l.mean())).sum())))
json.dump(shots, open(out, "w"), indent=0)
n = [s["length"] for s in shots]
print(d.name, len(shots), "shots, median", round(float(np.median(n)), 2), "s;", " ".join(f"{s['start']}+{s['length']}" for s in shots))
