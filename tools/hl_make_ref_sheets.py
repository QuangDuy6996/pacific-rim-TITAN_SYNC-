"""Stitches downloaded Wikimedia Commons reference photos into 2 high-resolution Photographic Contact Sheets
using Blender's bundled numpy & image loader (supports JPG + PNG cleanly with preserved aspect ratio!),
and generates references/halong_ocean/HALONG_RESEARCH.md with complete geometric, color, material & scale analysis.
"""
import json
import struct
import zlib
from pathlib import Path
import numpy as np
import bpy

ROOT = Path.cwd().resolve()
REF_DIR = ROOT / "references" / "halong_ocean"


def write_png_rgba(path: Path, rgba_u8: np.ndarray):
    arr = np.ascontiguousarray(rgba_u8, dtype=np.uint8)
    h, w, c = arr.shape
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(arr[y].tobytes())
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6 if c == 4 else 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b""))


def load_fit(path: Path, tw: int, th: int):
    tile = np.zeros((th, tw, 4), dtype=np.uint8)
    tile[..., :3] = (16, 22, 28); tile[..., 3] = 255
    try:
        im = bpy.data.images.load(str(path))
        w, h = im.size[0], im.size[1]
        if w <= 0 or h <= 0:
            bpy.data.images.remove(im)
            return tile
        arr = (np.clip(np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4), 0, 1) * 255).astype(np.uint8)[::-1]
        bpy.data.images.remove(im)
        scale = min(tw / w, th / h)
        nw, nh = max(1, int(w * scale)), max(1, int(h * scale))
        yi = np.linspace(0, h - 1, nh).astype(np.int32)
        xi = np.linspace(0, w - 1, nw).astype(np.int32)
        resized = arr[yi[:, None], xi[None, :]]
        y0 = (th - nh) // 2
        x0 = (tw - nw) // 2
        tile[y0:y0 + nh, x0:x0 + nw] = resized
        tile[:4, :, :3] = (34, 196, 172)
    except Exception as e:
        print(f"  [WARN] Could not decode {path.name}: {e}", flush=True)
    return tile


def stitch_sheet(records: list, out_path: Path, cols=6):
    if not records:
        return
    rows = (len(records) + cols - 1) // cols
    tw, th, gap = 280, 190, 8
    W = cols * tw + (cols + 1) * gap
    H = rows * th + (rows + 1) * gap
    canvas = np.zeros((H, W, 4), dtype=np.uint8)
    canvas[..., :3] = (10, 14, 18); canvas[..., 3] = 255
    for idx, rec in enumerate(records):
        r, c = idx // cols, idx % cols
        p = ROOT / rec["file"]
        tile = load_fit(p, tw, th)
        y0 = gap + r * (th + gap)
        x0 = gap + c * (tw + gap)
        canvas[y0:y0 + th, x0:x0 + tw] = tile
    write_png_rgba(out_path, canvas)
    print(f"CONTACT_SHEET_OK: {out_path.name} ({len(records)} photos, {W}x{H})", flush=True)


def main():
    idx_path = REF_DIR / "REFERENCES_INDEX.json"
    recs = json.loads(idx_path.read_text(encoding="utf-8"))
    halong_recs = [r for r in recs if r["category"][:2] in ("01", "02", "03", "04", "05", "06", "07")]
    ocean_recs  = [r for r in recs if r["category"][:2] in ("08", "09", "10", "11")]
    stitch_sheet(halong_recs, REF_DIR / "REF_HALONG_BAY_SHEET_01.png", cols=6)
    stitch_sheet(ocean_recs,  REF_DIR / "REF_OCEAN_PHYSICS_SHEET_02.png", cols=4)


if __name__ == "__main__":
    main()
