"""Contact sheets from a folder of f_00001.jpg pictures (tools/video_frames050.py). Run with Blender's own Python, which has OpenImageIO.

python video_sheet050.py <frames> <fps> <out prefix> <columns> <rows> <tile width> <first s> <last s> <step in frames> [gamma]     gamma below 1 lifts the shadows; a frame equal to the one before it is left out when the step is 1 or 2
"""
import sys
from pathlib import Path
import numpy as np, OpenImageIO as oi
FONT = dict(zip("0123456789:.", [
    "111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001", "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111", "000010000010000", "000000000000010"]))


def write(a, text, size=2):
    for k, c in enumerate(text):
        g = np.array([int(v) for v in FONT[c]], np.float32).reshape(5, 3).repeat(size, 0).repeat(size, 1)
        x = 3 + k * 4 * size
        a[2:2 + 5 * size, x:x + 3 * size] = np.where(g[..., None] > 0, (1, 1, 0.3), a[2:2 + 5 * size, x:x + 3 * size])


d, fps, out, cols, rows, wide = Path(sys.argv[1]), float(sys.argv[2]), sys.argv[3], *map(int, sys.argv[4:7])
t0, t1, step = float(sys.argv[7]), float(sys.argv[8]), int(sys.argv[9])
n = len(list(d.glob("f_*.jpg")))
have = {int(f.stem[2:]) for f in d.glob("f_*.jpg")}
picks = [i for i in range(max(1, round(t0 * fps) + 1), round(t1 * fps) + 2, step) if i in have]
gamma = float(sys.argv[10]) if len(sys.argv) > 10 else 1
if step <= 2:
    small = {i: oi.ImageBuf(str(d / f"f_{i:05d}.jpg")).get_pixels(oi.FLOAT)[::4, ::4, :3] for i in range(max(1, picks[0] - 1), picks[-1] + 1) if i in have}
    own = [i for i in small if i - 1 not in small or np.abs(small[i] - small[i - 1]).mean() > 0.0012]
    picks = [i for i in own if i >= picks[0]][::step]
for page in range(0, len(picks), cols * rows):
    tiles = []
    for i in picks[page:page + cols * rows]:
        b = oi.ImageBuf(str(d / f"f_{i:05d}.jpg"))
        h = round(b.spec().height * wide / b.spec().width)
        b = oi.ImageBufAlgo.resize(b, roi=oi.ROI(0, wide, 0, h, 0, 1, 0, 3)) if b.spec().width != wide else b
        a = b.get_pixels(oi.FLOAT)[..., :3].copy() ** gamma
        a[:14, :60] *= 0.2
        s = (i - 1) / fps
        write(a, f"{int(s // 60)}:{s % 60:05.2f}")
        tiles.append(a)
    while len(tiles) % cols:
        tiles.append(np.zeros_like(tiles[0]))
    a = np.concatenate([np.concatenate(tiles[k:k + cols], 1) for k in range(0, len(tiles), cols)], 0)
    b = oi.ImageBuf(oi.ImageSpec(a.shape[1], a.shape[0], 3, oi.UINT8))
    b.set_pixels(oi.ROI(), a)
    name = f"{out}_{page // (cols * rows) + 1:02d}.jpg"
    b.write(name)
    print(name, a.shape[1], a.shape[0], len(tiles))
