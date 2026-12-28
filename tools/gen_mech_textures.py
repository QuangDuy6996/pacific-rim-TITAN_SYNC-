"""Generate Roblox-ready 1024x1024 PBR textures (Albedo+Decals, Roughness, Metallic, Normal)
for TITAN SYNC Hero Mech TS-01 using pure Python + NumPy (no external packages needed).
Outputs to art/textures/ for both Blender PBR and Roblox SurfaceAppearance.
"""
import struct
import zlib
from pathlib import Path
import numpy as np

OUT_DIR = Path.cwd() / "art" / "textures"
OUT_DIR.mkdir(parents=True, exist_ok=True)
SIZE = 1024


def write_png(path: Path, arr: np.ndarray):
    """Write uint8 RGB (H,W,3) or Grayscale (H,W) numpy array to PNG."""
    if arr.ndim == 2:
        h, w = arr.shape
        color_type = 0
        raw = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))
    else:
        h, w, c = arr.shape
        assert c == 3
        color_type = 2
        raw = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", crc)

    ihdr = struct.pack("!IIBBBBB", w, h, 8, color_type, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def draw_rect(img, x0, y0, x1, y1, val):
    x0, y0 = max(0, int(x0)), max(0, int(y0))
    x1, y1 = min(SIZE, int(x1)), min(SIZE, int(y1))
    img[y0:y1, x0:x1] = val


# Minimal 5x7 crisp industrial stencil font for TS-07, TITAN SYNC, CAUTION
FONT = {
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "0": ["01110", "10011", "10101", "10101", "11001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
    " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


def draw_text(img, text, x, y, scale, color):
    cx = x
    for ch in text.upper():
        glyph = FONT.get(ch, FONT[" "])
        for ry, row in enumerate(glyph):
            for rx, bit in enumerate(row):
                if bit == "1":
                    draw_rect(img, cx + rx * scale, y + ry * scale, cx + (rx + 1) * scale, y + (ry + 1) * scale, color)
        cx += 6 * scale


def generate_textures():
    rng = np.random.default_rng(404)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]

    # Subtle multi-scale brushed metal & weathering noise
    fine = rng.normal(0.0, 1.0, (SIZE, SIZE)).astype(np.float32)
    coarse = rng.normal(0.0, 1.0, (SIZE // 16, SIZE // 16)).astype(np.float32)
    coarse = np.repeat(np.repeat(coarse, 16, axis=0), 16, axis=1)
    # Brushed metal streaks along X
    streaks = np.convolve(fine.ravel(), np.ones(11, dtype=np.float32) / 11.0, mode="same").reshape(SIZE, SIZE)

    # Heightmap for Normal map (0.5 neutral, <0.5 recessed panel seams/vents, >0.5 rivets/welds)
    height = np.full((SIZE, SIZE), 0.50, dtype=np.float32)
    height += streaks * 0.015 + coarse * 0.012

    # Base painted titanium-blue armor color
    albedo = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    albedo[:, :, 0] = 0.27 + coarse * 0.018 + streaks * 0.012
    albedo[:, :, 1] = 0.36 + coarse * 0.020 + streaks * 0.014
    albedo[:, :, 2] = 0.46 + coarse * 0.022 + streaks * 0.016

    rough = np.full((SIZE, SIZE), 0.36, dtype=np.float32) + coarse * 0.04 + streaks * 0.025
    metal = np.full((SIZE, SIZE), 0.68, dtype=np.float32)

    # 1. Panel lines (recessed grooves + edge wear chip highlights along seams)
    seam_coords = [64, 256, 512, 768, 960]
    for s in seam_coords:
        # Horizontal & vertical panel lines
        height[s - 2 : s + 3, :] -= 0.24
        height[:, s - 2 : s + 3] -= 0.24
        albedo[s - 2 : s + 3, :] *= 0.42
        albedo[:, s - 2 : s + 3] *= 0.42
        rough[s - 2 : s + 3, :] = 0.72
        rough[:, s - 2 : s + 3] = 0.72
        # Metallic edge wear chips next to panel edges
        wear_mask_h = (coarse[s + 3 : s + 9, :] > 0.35)
        albedo[s + 3 : s + 9, :][wear_mask_h] = (0.72, 0.76, 0.80)
        rough[s + 3 : s + 9, :][wear_mask_h] = 0.18
        metal[s + 3 : s + 9, :][wear_mask_h] = 0.94

        wear_mask_v = (coarse[:, s + 3 : s + 9] > 0.35)
        albedo[:, s + 3 : s + 9][wear_mask_v] = (0.72, 0.76, 0.80)
        rough[:, s + 3 : s + 9][wear_mask_v] = 0.18
        metal[:, s + 3 : s + 9][wear_mask_v] = 0.94

    # 2. Industrial rivets along major panel borders
    for s in [64, 256, 512, 768]:
        for offset in range(24, SIZE - 24, 48):
            for rx, ry in [(offset, s + 14), (s + 14, offset)]:
                dist2 = (xx[ry - 5 : ry + 6, rx - 5 : rx + 6] - rx) ** 2 + (yy[ry - 5 : ry + 6, rx - 5 : rx + 6] - ry) ** 2
                riv = dist2 <= 12
                height[ry - 5 : ry + 6, rx - 5 : rx + 6][riv] += 0.16
                albedo[ry - 5 : ry + 6, rx - 5 : rx + 6][riv] *= 0.82
                metal[ry - 5 : ry + 6, rx - 5 : rx + 6][riv] = 0.90

    # 3. Recessed heat-vent louvers (bottom-left panel)
    for k in range(8):
        vy = 560 + k * 20
        height[vy : vy + 9, 96:230] -= 0.30
        albedo[vy : vy + 9, 96:230] = (0.05, 0.07, 0.09)
        rough[vy : vy + 9, 96:230] = 0.65

    # 4. Weld bead detail along central structural rib
    for wx in range(270, 500, 10):
        dist2 = (xx[506:519, wx - 4 : wx + 5] - wx) ** 2 + (yy[506:519, wx - 4 : wx + 5] - 512) ** 2
        wmask = dist2 <= 14
        height[506:519, wx - 4 : wx + 5][wmask] += 0.12

    # 5. Diagonal scratches & subtle dark oil streaks near hydraulic joints
    for _ in range(42):
        sx = int(rng.integers(40, SIZE - 120))
        sy = int(rng.integers(40, SIZE - 120))
        length = int(rng.integers(25, 95))
        dx = float(rng.uniform(-1.0, 1.0))
        dy = float(rng.uniform(-1.0, 1.0))
        norm = max(0.01, (dx * dx + dy * dy) ** 0.5)
        dx, dy = dx / norm, dy / norm
        for step in range(length):
            px, py = int(sx + dx * step), int(sy + dy * step)
            if 2 <= px < SIZE - 2 and 2 <= py < SIZE - 2:
                albedo[py, px] = (0.76, 0.80, 0.84)
                rough[py, px] = 0.16
                metal[py, px] = 0.96
                height[py, px] -= 0.08

    # Vertical hydraulic oil stains dripping below seams
    for ox, oy, ow, oh in [(160, 260, 18, 90), (410, 516, 22, 110), (680, 260, 16, 85), (840, 516, 20, 95)]:
        sub_y = np.linspace(1.0, 0.0, oh)[:, None]
        sub_x = np.exp(-((np.linspace(-1.0, 1.0, ow)[None, :]) ** 2) * 3.0)
        stain = sub_y * sub_x * 0.45
        albedo[oy : oy + oh, ox : ox + ow] *= (1.0 - stain[:, :, None])
        rough[oy : oy + oh, ox : ox + ow] = np.clip(rough[oy : oy + oh, ox : ox + ow] - stain * 0.45, 0.12, 0.95)

    # 6. Clean armor tiling: structural bolt plates & subtle industrial accent stripe (NO repeating text on limbs;
    # crisp TS-07 / TITAN SYNC / CAUTION markings live exclusively on ts01_decal_plate.png!)
    draw_rect(albedo, 88, 88, 224, 100, (0.14, 0.72, 0.88))
    draw_rect(albedo, 540, 796, 940, 814, (0.86, 0.32, 0.06))
    draw_rect(albedo, 540, 818, 940, 826, (0.08, 0.11, 0.14))

    # Build tangent-space Normal map from heightmap via Sobel-like gradient
    gx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
    gy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
    strength = 4.2
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(height)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    normal = np.stack([(nx * inv_len) * 0.5 + 0.5, (ny * inv_len) * 0.5 + 0.5, (nz * inv_len) * 0.5 + 0.5], axis=-1)

    # Save PNGs
    write_png(OUT_DIR / "ts01_albedo.png", np.clip(albedo * 255.0, 0, 255).astype(np.uint8))
    write_png(OUT_DIR / "ts01_roughness.png", np.clip(rough * 255.0, 0, 255).astype(np.uint8))
    write_png(OUT_DIR / "ts01_metallic.png", np.clip(metal * 255.0, 0, 255).astype(np.uint8))
    write_png(OUT_DIR / "ts01_normal.png", np.clip(normal * 255.0, 0, 255).astype(np.uint8))

    # Also build a dedicated chest/shoulder decal plate texture (for sharp TS-07 & warning badge)
    decal = np.zeros((512, 512, 3), dtype=np.float32)
    decal[:, :] = (0.24, 0.34, 0.44)
    draw_rect(decal, 16, 16, 496, 496, (0.29, 0.40, 0.51))
    draw_rect(decal, 24, 24, 488, 36, (0.94, 0.32, 0.04))
    draw_rect(decal, 24, 476, 488, 488, (0.10, 0.84, 0.98))
    draw_text(decal, "TS-07", 56, 120, 14, (0.94, 0.97, 1.0))
    draw_text(decal, "TITAN SYNC", 46, 260, 7, (0.12, 0.88, 1.0))
    draw_text(decal, "CAUTION", 110, 360, 6, (0.96, 0.58, 0.08))
    write_png(OUT_DIR / "ts01_decal_plate.png", np.clip(decal * 255.0, 0, 255).astype(np.uint8))
    print("GENERATED_TEXTURES:", sorted(p.name for p in OUT_DIR.glob("*.png")))


if __name__ == "__main__":
    generate_textures()
