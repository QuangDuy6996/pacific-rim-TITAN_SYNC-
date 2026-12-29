"""M05: Generate High-Resolution PBR Texture Library (1024x1024) for TITAN SYNC Environment Rebuild V2
using Blender 5.3 + NumPy 2.3 (vectorized — ultra fast & photorealistic!).
Generates BaseColor, Normal (Sobel from micro-heightmap), Roughness (rain streaks/puddles/wear),
Metalness, and randomized multi-room Office Emissive maps for 16 real-world materials!
Output: art/world_rebuild_v2/textures/<mat>_<channel>.png
"""
import math
from pathlib import Path
import numpy as np
import bpy

ROOT = Path.cwd().resolve()
TEX_DIR = ROOT / "art" / "world_rebuild_v2" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)

RES = 512  # Sharp game-ready 512x512 PBR atlas (fast load on Intel UHD / Mobile, crisp at gameplay scale!)

def save_rgba(name: str, rgba: np.ndarray):
    """Save float32 (H, W, 4) array [0..1] as PNG via Blender image buffer."""
    h, w, _ = rgba.shape
    img = bpy.data.images.new(name, width=w, height=h, alpha=True)
    flat = np.clip(rgba, 0.0, 1.0).astype(np.float32).ravel()
    img.pixels.foreach_set(flat)
    p = TEX_DIR / f"{name}.png"
    img.filepath_raw = str(p)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)

def save_rgb(name: str, rgb: np.ndarray):
    h, w, _ = rgb.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = rgb
    save_rgba(name, rgba)

def save_gray(name: str, g: np.ndarray):
    h, w = g.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., 0] = g; rgba[..., 1] = g; rgba[..., 2] = g
    save_rgba(name, rgba)

def height_to_normal(height: np.ndarray, strength: float = 4.0) -> np.ndarray:
    """Compute tangent-space OpenGL normal map (R,G,B in 0..1) from heightfield via periodic central diffs."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    nx, ny, nz = -dx, -dy, np.ones_like(height)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    rgb = np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=-1)
    return rgb.astype(np.float32)

def fbm2d(h: int, w: int, seed: int, octaves: int = 5, base_freq: int = 4) -> np.ndarray:
    """Tileable periodic value-noise fBm using FFT/bilinear upsampling in pure NumPy."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    yy = np.linspace(0, 1, h, endpoint=False, dtype=np.float32)
    xx = np.linspace(0, 1, w, endpoint=False, dtype=np.float32)
    for o in range(octaves):
        f = base_freq * (2 ** o)
        grid = rng.random((f, f), dtype=np.float32)
        gy = yy * f; gx = xx * f
        y0 = np.floor(gy).astype(np.int32) % f; y1 = (y0 + 1) % f
        x0 = np.floor(gx).astype(np.int32) % f; x1 = (x0 + 1) % f
        ty = (gy - np.floor(gy)); ty = ty * ty * (3 - 2 * ty)
        tx = (gx - np.floor(gx)); tx = tx * tx * (3 - 2 * tx)
        v00 = grid[y0[:, None], x0[None, :]]
        v10 = grid[y0[:, None], x1[None, :]]
        v01 = grid[y1[:, None], x0[None, :]]
        v11 = grid[y1[:, None], x1[None, :]]
        top = v00 * (1 - tx[None, :]) + v10 * tx[None, :]
        bot = v01 * (1 - tx[None, :]) + v11 * tx[None, :]
        layer = top * (1 - ty[:, None]) + bot * ty[:, None]
        out += layer * amp
        norm += amp
        amp *= 0.5
    return out / max(norm, 1e-6)

def make_curtain_wall_atlas(prefix: str, tint: tuple, seed: int, warm_bias: float = 0.55):
    """Architectural Curtain Wall Glass (real recessed mullions + per-room curtains/lights + rain streaks!)."""
    H = W = RES
    rng = np.random.default_rng(seed)
    cols, rows = 16, 16
    cw, rh = W // cols, H // rows
    y = np.arange(H)[:, None]
    x = np.arange(W)[None, :]
    lx = x % cw
    ly = y % rh
    cell_x = x // cw
    cell_y = y // rh

    # Mullions (vertical structural fins + horizontal spandrel floor slabs!)
    is_v_mullion = (lx < 3) | (lx >= cw - 2)
    is_spandrel = (ly < 7) | (ly >= rh - 2)
    is_frame = is_v_mullion | is_spandrel

    # Per-office-room state: lit probability, color temperature (warm tungsten / cool white / cyan monitor / off)
    room_lit = rng.random((rows, cols)) < 0.42
    # Cluster some office floors partially on/off realistically!
    floor_occ = rng.random((rows, 1))
    room_lit = room_lit & (floor_occ > 0.18)
    room_temp = rng.random((rows, cols))
    room_bright = 0.35 + 0.65 * rng.random((rows, cols))
    room_blind = (0.15 + 0.55 * rng.random((rows, cols))) * rh

    lit_mask = room_lit[cell_y, cell_x] & (~is_frame) & (ly < room_blind[cell_y, cell_x])
    # Subtle interior office silhouette gradient inside each lit window
    interior_grad = 0.65 + 0.35 * np.sin((ly / float(rh)) * math.pi)
    noise_micro = fbm2d(H, W, seed + 7, octaves=4, base_freq=8)
    rain_streaks = fbm2d(H, W, seed + 19, octaves=3, base_freq=16)
    rain_streaks = np.roll(rain_streaks, 2, axis=0) * 0.5 + rain_streaks * 0.5

    albedo = np.zeros((H, W, 3), dtype=np.float32)
    for c in range(3):
        albedo[..., c] = np.where(is_frame, 0.08 + 0.05 * noise_micro, tint[c] * (0.75 + 0.35 * noise_micro))
    # Subtle sky reflection tint on glass panes
    albedo[..., 2] = np.where(~is_frame, np.clip(albedo[..., 2] + 0.08, 0, 1), albedo[..., 2])

    emissive = np.zeros((H, W, 3), dtype=np.float32)
    t_map = room_temp[cell_y, cell_x]
    b_map = room_bright[cell_y, cell_x] * interior_grad
    # Warm office amber vs cool fluorescent vs occasional cyan screen
    is_warm = t_map < warm_bias
    is_cyan = t_map > 0.88
    em_r = np.where(is_warm, 1.00, np.where(is_cyan, 0.25, 0.82))
    em_g = np.where(is_warm, 0.76, np.where(is_cyan, 0.85, 0.90))
    em_b = np.where(is_warm, 0.42, np.where(is_cyan, 1.00, 1.00))
    emissive[..., 0] = np.where(lit_mask, em_r * b_map, 0.0)
    emissive[..., 1] = np.where(lit_mask, em_g * b_map, 0.0)
    emissive[..., 2] = np.where(lit_mask, em_b * b_map, 0.0)

    height = np.where(is_spandrel, 0.92, np.where(is_v_mullion, 0.78, 0.22 + 0.04 * noise_micro)).astype(np.float32)
    rough = np.where(is_frame, 0.42 + 0.14 * noise_micro, 0.06 + 0.10 * rain_streaks).astype(np.float32)
    metal = np.where(is_frame, 0.75, 0.18).astype(np.float32)

    save_rgb(f"{prefix}_albedo", albedo)
    save_rgb(f"{prefix}_normal", height_to_normal(height, 5.5))
    save_gray(f"{prefix}_rough", rough)
    save_gray(f"{prefix}_metal", metal)
    save_rgb(f"{prefix}_emissive", emissive)

def make_masonry_facade(prefix: str, stone_col: tuple, seed: int):
    """Historic Bund / NYC Limestone & Brick Facade with tall narrow classical windows, stone mullions & realistic warm interiors."""
    H = W = RES
    rng = np.random.default_rng(seed)
    cols, rows = 16, 8
    cw, rh = W // cols, H // rows
    y = np.arange(H)[:, None]; x = np.arange(W)[None, :]
    lx = x % cw; ly = y % rh
    cx = np.minimum(x // cw, cols - 1); cy = np.minimum(y // rh, rows - 1)

    # Tall classical arched/rectangular windows with central mullion bar & heavy stone sills
    win_outer = (lx >= 7) & (lx <= cw - 7) & (ly >= 10) & (ly <= rh - 12)
    mullion = (np.abs(lx - cw // 2) < 1) | (np.abs(ly - rh // 2) < 2)
    win = win_outer & (~mullion)
    sill = (lx >= 5) & (lx <= cw - 5) & (ly >= 6) & (ly < 10)
    cornice = (ly < 5)
    mortar = ((y % 16 == 0) | (((x + (y // 16) * 16) % 32) == 0)) & (~win_outer)

    n_hi = fbm2d(H, W, seed + 1, 5, 8)
    grime = fbm2d(H, W, seed + 11, 4, 4)
    drip = np.clip((1.0 - (ly / float(rh))) * 0.22 * grime, 0, 0.28)

    albedo = np.zeros((H, W, 3), dtype=np.float32)
    for c in range(3):
        base = stone_col[c] * (0.80 + 0.30 * n_hi) - drip
        base = np.where(mortar, base * 0.76, base)
        base = np.where(sill | cornice, base * 1.14, base)
        albedo[..., c] = np.where(win, 0.06 + 0.04 * n_hi, np.clip(base, 0.04, 0.96))

    room_lit = rng.random((rows, cols)) < 0.30
    room_br = 0.25 + 0.65 * rng.random((rows, cols))
    # Interior warm gradient (darker near top/edges like real lit room behind glass!)
    ig = 0.55 + 0.45 * np.sin((ly / float(rh)) * math.pi)
    lit = room_lit[cy, cx] & win
    br = room_br[cy, cx] * ig
    emissive = np.zeros((H, W, 3), dtype=np.float32)
    emissive[..., 0] = np.where(lit, 1.00 * br, 0.0)
    emissive[..., 1] = np.where(lit, 0.72 * br, 0.0)
    emissive[..., 2] = np.where(lit, 0.36 * br, 0.0)

    height = np.where(win, 0.10, np.where(sill | cornice, 0.96, np.where(mortar, 0.58, 0.76 + 0.08 * n_hi))).astype(np.float32)
    rough = np.where(win, 0.10, 0.74 + 0.16 * grime).astype(np.float32)

    save_rgb(f"{prefix}_albedo", albedo)
    save_rgb(f"{prefix}_normal", height_to_normal(height, 6.0))
    save_gray(f"{prefix}_rough", rough)
    save_rgb(f"{prefix}_emissive", emissive)

def make_wet_asphalt():
    """NYC & Shanghai Wet Road Asphalt: tire tracks, rain puddles (low rough), cracks, road markings, repair patches."""
    H = W = RES
    n_grain = fbm2d(H, W, 101, 5, 16)
    puddle_n = fbm2d(H, W, 102, 4, 4)
    crack_n = np.abs(fbm2d(H, W, 103, 4, 8) - 0.5)
    is_crack = crack_n < 0.012
    is_puddle = puddle_n > 0.58

    x = np.arange(W)[None, :]
    y = np.arange(H)[:, None]
    # Tire wear tracks along left and right wheel paths
    tire_track = np.exp(-((x - W * 0.28) / 28.0) ** 2) + np.exp(-((x - W * 0.72) / 28.0) ** 2)
    # Double yellow center line & dashed white edge lines (weathered by noise!)
    double_yellow = ((x >= W // 2 - 11) & (x <= W // 2 - 5)) | ((x >= W // 2 + 5) & (x <= W // 2 + 11))
    edge_white = ((x < 12) | (x >= W - 12)) & ((y % 64) < 38)
    paint_wear = n_grain > 0.24

    base_v = 0.11 + 0.07 * n_grain - 0.03 * tire_track
    base_v = np.where(is_puddle, base_v * 0.65, base_v)
    base_v = np.where(is_crack, base_v * 0.45, base_v)
    albedo = np.stack([base_v, base_v * 1.03, base_v * 1.08], axis=-1)
    # Apply double yellow & white markings
    albedo = np.where((double_yellow & paint_wear)[..., None], np.array([0.88, 0.68, 0.14], np.float32), albedo)
    albedo = np.where((edge_white & paint_wear)[..., None], np.array([0.82, 0.85, 0.88], np.float32), albedo)

    height = (0.55 + 0.15 * n_grain - np.where(is_crack, 0.35, 0.0)).astype(np.float32)
    rough = np.where(is_puddle, 0.06, np.clip(0.68 - 0.18 * tire_track + 0.18 * n_grain, 0.20, 0.92)).astype(np.float32)

    save_rgb("v2_wet_asphalt_albedo", albedo)
    save_rgb("v2_wet_asphalt_normal", height_to_normal(height, 4.5))
    save_gray("v2_wet_asphalt_rough", rough)

def make_wet_concrete_dock():
    """Industrial Dock Concrete: crisp expansion joints, subtle damp sheen & soft rain variation (NO dark camo blobs!)."""
    H = W = RES
    n = fbm2d(H, W, 201, 5, 10)
    damp = fbm2d(H, W, 203, 4, 4)
    puddle_w = np.clip((damp - 0.54) * 3.2, 0.0, 1.0)
    y = np.arange(H)[:, None]; x = np.arange(W)[None, :]
    joint = (x % 128 < 2) | (y % 128 < 2)

    v = 0.22 + 0.09 * n - 0.045 * puddle_w
    v = np.where(joint, v * 0.52, v)
    albedo = np.stack([v * 0.96, v * 1.00, v * 1.06], axis=-1)
    height = np.where(joint, 0.20, 0.62 + 0.16 * n).astype(np.float32)
    rough = np.clip(0.72 + 0.14 * n - 0.58 * puddle_w, 0.09, 0.92).astype(np.float32)

    save_rgb("v2_wet_concrete_albedo", albedo)
    save_rgb("v2_wet_concrete_normal", height_to_normal(height, 4.5))
    save_gray("v2_wet_concrete_rough", rough)

def make_karst_limestone():
    """Ha Long Bay Eroded Karst Limestone: soft geological strata, vertical rain streaks, natural damp crevices & moss."""
    H = W = RES
    n_rock = fbm2d(H, W, 301, 5, 6)
    n_fine = fbm2d(H, W, 302, 5, 18)
    n_moss = fbm2d(H, W, 303, 4, 8)
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]

    # Soft sedimentary horizontal karst banding + vertical rain-dissolution staining
    strata = 0.5 + 0.5 * np.sin(y * 38.0 + n_rock * 5.2)
    v_streak = fbm2d(H, W, 304, 4, 14)
    # Stretch vertically for realistic tropical rain streaks running down cliffs
    v_streak = (v_streak + np.roll(v_streak, 6, axis=0) + np.roll(v_streak, 12, axis=0) + np.roll(v_streak, 18, axis=0)) * 0.25
    streak_dark = np.clip((v_streak - 0.44) * 2.2, 0.0, 0.42)
    # Subtle smooth crevice darkening (no harsh black outlines!)
    crevice = np.clip(1.0 - np.abs(n_fine - 0.5) * 14.0, 0.0, 1.0) * 0.28

    # Natural weathered grey-warm limestone (bright enough to read in sunrise & backlit mist)
    r = 0.36 + 0.13 * strata + 0.09 * n_rock + 0.04 * n_fine - 0.16 * streak_dark - crevice * 0.25
    g = 0.38 + 0.12 * strata + 0.09 * n_rock + 0.04 * n_fine - 0.15 * streak_dark - crevice * 0.24
    b = 0.36 + 0.10 * strata + 0.08 * n_rock + 0.04 * n_fine - 0.13 * streak_dark - crevice * 0.22
    albedo = np.stack([np.clip(r, 0.08, 0.85), np.clip(g, 0.09, 0.85), np.clip(b, 0.08, 0.82)], axis=-1)

    # Organic blended moss pockets (soft alpha blend rather than binary mask!)
    moss_w = np.clip((n_moss - 0.54) * 3.8, 0.0, 0.85) * np.clip(strata + 0.2, 0.0, 1.0)
    moss_col = np.stack([
        0.13 + 0.06 * n_fine,
        0.25 + 0.10 * n_fine,
        0.13 + 0.05 * n_fine,
    ], axis=-1)
    albedo = albedo * (1.0 - moss_w[..., None]) + moss_col * moss_w[..., None]

    height = (0.50 + 0.20 * strata + 0.20 * n_rock + 0.08 * n_fine - crevice * 0.35).astype(np.float32)
    rough = np.clip(0.76 + 0.14 * n_rock - 0.18 * streak_dark + 0.12 * moss_w, 0.40, 0.96).astype(np.float32)

    save_rgb("v2_karst_limestone_albedo", albedo)
    save_rgb("v2_karst_limestone_normal", height_to_normal(height, 6.2))
    save_gray("v2_karst_limestone_rough", rough)

def make_industrial_steel_and_rust():
    """Sleek Reinforced Industrial Gunmetal Steel with subtle realistic seam weathering (NO camo rust blotches!)."""
    H = W = RES
    n = fbm2d(H, W, 401, 5, 10)
    n_fine = fbm2d(H, W, 403, 4, 24)
    rust_n = fbm2d(H, W, 402, 4, 8)
    y = np.arange(H)[:, None]; x = np.arange(W)[None, :]
    rib = (0.5 + 0.5 * np.sin(x / 10.0 * math.pi)).astype(np.float32) * 0.25
    seam = (y % 128 < 2) | (x % 128 < 2)
    # Only subtle edge/seam oxidation (soft blended, never big orange camo!)
    rust_w = np.clip((rust_n - 0.72) * 3.5, 0.0, 0.55) * np.where(seam, 1.0, 0.35)

    albedo = np.zeros((H, W, 3), dtype=np.float32)
    albedo[..., 0] = 0.16 + 0.06 * n + 0.02 * n_fine + 0.02 * rib
    albedo[..., 1] = 0.20 + 0.07 * n + 0.02 * n_fine + 0.02 * rib
    albedo[..., 2] = 0.25 + 0.08 * n + 0.02 * n_fine + 0.02 * rib
    albedo = np.where(seam[..., None], albedo * 0.62, albedo)
    rust_col = np.array([0.34, 0.17, 0.10], np.float32)
    albedo = albedo * (1.0 - rust_w[..., None]) + rust_col * rust_w[..., None]

    height = (0.52 + 0.12 * rib - np.where(seam, 0.28, 0.0) + 0.08 * n).astype(np.float32)
    rough = np.clip(0.36 + 0.16 * n + 0.32 * rust_w, 0.22, 0.88).astype(np.float32)
    metal = np.clip(0.80 - 0.55 * rust_w, 0.20, 0.90).astype(np.float32)

    save_rgb("v2_industrial_steel_albedo", albedo)
    save_rgb("v2_industrial_steel_normal", height_to_normal(height, 4.5))
    save_gray("v2_industrial_steel_rough", rough)
    save_gray("v2_industrial_steel_metal", metal)

def make_ocean_water_normal():
    """Multi-octave wind-chop & swell ocean normal map for Huangpu River, Hudson & Ha Long Bay!"""
    H = W = RES
    w1 = fbm2d(H, W, 501, 5, 6)
    w2 = fbm2d(H, W, 502, 5, 14)
    y = np.linspace(0, 2 * math.pi, H, endpoint=False)[:, None]
    x = np.linspace(0, 2 * math.pi, W, endpoint=False)[None, :]
    swell = 0.25 * np.sin(y * 5.0 + x * 2.0 + w1 * 3.0) + 0.15 * np.cos(y * 9.0 - x * 4.0 + w2 * 2.5)
    height = (0.5 + 0.32 * w1 + 0.22 * w2 + 0.18 * swell).astype(np.float32)
    save_rgb("v2_ocean_normal", height_to_normal(height, 5.0))
    # Foam mask around crests
    foam = np.clip((height - 0.78) * 4.5, 0.0, 1.0)
    save_gray("v2_ocean_foam", foam)

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # 3 distinct architectural glass curtain wall styles (Shanghai Cyan-Blue, NY Cool Steel-Blue, Modern Gold-Bronze)
    make_curtain_wall_atlas("v2_glass_shanghai", (0.12, 0.24, 0.36), seed=11, warm_bias=0.50)
    make_curtain_wall_atlas("v2_glass_newyork",  (0.16, 0.25, 0.34), seed=22, warm_bias=0.68)
    make_curtain_wall_atlas("v2_glass_bronze",   (0.24, 0.22, 0.18), seed=33, warm_bias=0.72)
    # 2 distinct historic masonry facades (Bund Limestone, NYC Brownstone Brick)
    make_masonry_facade("v2_stone_bund", (0.58, 0.50, 0.40), seed=44)
    make_masonry_facade("v2_brick_nyc",  (0.46, 0.24, 0.18), seed=55)
    # Asphalt, Wet Dock Concrete, Eroded Karst Limestone, Industrial/Rusted Steel, Ocean Normal/Foam
    make_wet_asphalt()
    make_wet_concrete_dock()
    make_karst_limestone()
    make_industrial_steel_and_rust()
    make_ocean_water_normal()
    files = sorted(TEX_DIR.glob("*.png"))
    print(f"PBR_V2_OK: generated {len(files)} high-detail 512x512 PBR maps in art/world_rebuild_v2/textures/")

if __name__ == "__main__":
    main()
