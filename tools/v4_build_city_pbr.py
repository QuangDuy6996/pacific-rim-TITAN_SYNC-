"""M08: Procedural High-Detail Architectural & Destruction PBR Texture Atlas Generator (512x512).
Generates 6 rich multi-channel PBR material sets (Albedo, Roughness, Metalness, Normal, Emission):
  1. city_glass_curtain    — Shanghai/NYC modern skyscraper curtain wall (recessed windows, blinds, mullions, warm/cool office interiors!)
  2. city_res_balcony      — High-density residential tower facade (balcony shadows, AC units, varied apartment warm lighting)
  3. city_nyc_brick        — Classic New York weathered red-brown brick + dark framed windows + rain streaks
  4. city_wet_asphalt      — Rain-slick wet urban asphalt with puddles, tire tracks, aggregate grain & specular variation
  5. city_concrete_rubble  — Fractured concrete interior + rebar scars + soot burns for STATE 1-4 destruction!
  6. city_karst_limestone  — Stratified Ha Long Bay vertical limestone cliff with dark water streaks & moss!
Usage:
  blender --background --threads 4 --factory-startup --python tools/v4_build_city_pbr.py
"""
from pathlib import Path
import numpy as np
import bpy

ROOT = Path.cwd().resolve()
TEX_DIR = ROOT / "art" / "world050_cities" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)
S = 512


def save_png(arr: np.ndarray, path: Path):
    if arr.ndim == 2:
        rgba = np.stack([arr, arr, arr, np.ones_like(arr)], axis=-1)
    elif arr.shape[2] == 3:
        rgba = np.concatenate([arr, np.ones((*arr.shape[:2], 1), dtype=np.float32)], axis=-1)
    else:
        rgba = arr
    rgba = np.clip(rgba, 0.0, 1.0).astype(np.float32)
    im = bpy.data.images.new(path.stem, width=S, height=S, alpha=True)
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = str(path)
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def height_to_normal(h: np.ndarray, strength: float = 2.6) -> np.ndarray:
    gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nx, ny, nz = -gx, -gy, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    return np.stack([nx / ln * 0.5 + 0.5, ny / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], axis=-1)


def fbm(seed: int, freqs=(4, 8, 16, 32, 64)) -> np.ndarray:
    rng = np.random.default_rng(seed)
    y = np.linspace(0, 1, S, endpoint=False)
    x = np.linspace(0, 1, S, endpoint=False)
    X, Y = np.meshgrid(x, y)
    acc = np.zeros((S, S), dtype=np.float32)
    amp = 0.5
    tot = 0.0
    for f in freqs:
        g = rng.random((f, f), dtype=np.float32)
        xi = (X * f) % f; yi = (Y * f) % f
        x0 = xi.astype(np.int32); y0 = yi.astype(np.int32)
        x1 = (x0 + 1) % f; y1 = (y0 + 1) % f
        fx = xi - x0; fy = yi - y0
        sx = fx * fx * (3 - 2 * fx); sy = fy * fy * (3 - 2 * fy)
        v00 = g[y0, x0]; v10 = g[y0, x1]; v01 = g[y1, x0]; v11 = g[y1, x1]
        v = (v00 * (1 - sx) + v10 * sx) * (1 - sy) + (v01 * (1 - sx) + v11 * sx) * sy
        acc += v * amp
        tot += amp
        amp *= 0.52
    return acc / max(1e-6, tot)


def build_glass_curtain():
    rng = np.random.default_rng(101)
    cols, rows = 8, 16
    cw, rh = S // cols, S // rows
    alb = np.zeros((S, S, 3), dtype=np.float32)
    rgh = np.full((S, S), 0.14, dtype=np.float32)
    met = np.full((S, S), 0.72, dtype=np.float32)
    hgt = np.full((S, S), 0.35, dtype=np.float32)
    emi = np.zeros((S, S, 3), dtype=np.float32)
    n_micro = fbm(102, (8, 16, 32))

    # Fill office windows with varied interior brightness, warm/cool tones & Venetian blind stripes!
    for r in range(rows):
        y0, y1 = r * rh, (r + 1) * rh
        floor_lit = rng.random() < 0.62
        for c in range(cols):
            x0, x1 = c * cw, (c + 1) * cw
            is_lit = floor_lit and (rng.random() < 0.58) or (rng.random() < 0.14)
            # Dark reflective blue-slate glass base
            tint = rng.uniform(0.85, 1.15)
            alb[y0:y1, x0:x1] = np.array([0.07, 0.12, 0.19], np.float32) * tint
            if is_lit:
                warm = rng.random() < 0.65
                col_e = np.array([1.0, 0.80, 0.48], np.float32) if warm else np.array([0.62, 0.86, 1.0], np.float32)
                inten = rng.uniform(0.28, 0.95)
                # Subtle ceiling-brighter interior gradient + partial blinds!
                grad = np.linspace(0.55, 1.0, rh)[:, None]
                blind_cut = int(rh * rng.uniform(0.15, 0.45))
                pane = np.ones((rh, cw), dtype=np.float32) * grad
                if rng.random() < 0.45:
                    pane[rh - blind_cut:, :] *= 0.25
                emi[y0:y1, x0:x1] = col_e[None, None, :] * pane[:, :, None] * inten
                alb[y0:y1, x0:x1] += col_e[None, None, :] * 0.22 * inten

    # Raised brushed aluminum vertical mullions & wide dark architectural spandrel floor slabs!
    for r in range(rows):
        y0 = r * rh
        alb[y0:y0 + 7, :] = np.array([0.11, 0.14, 0.18], np.float32)
        emi[y0:y0 + 7, :] = 0.0
        rgh[y0:y0 + 7, :] = 0.42
        met[y0:y0 + 7, :] = 0.85
        hgt[y0:y0 + 7, :] = 0.88
    for c in range(cols):
        x0 = c * cw
        alb[:, x0:x0 + 4] = np.array([0.16, 0.20, 0.25], np.float32)
        emi[:, x0:x0 + 4] = 0.0
        rgh[:, x0:x0 + 4] = 0.35
        met[:, x0:x0 + 4] = 0.90
        hgt[:, x0:x0 + 4] = 0.95

    rgh = np.clip(rgh + (n_micro - 0.5) * 0.08, 0.06, 0.75)
    save_png(alb, TEX_DIR / "city_glass_curtain_albedo.png")
    save_png(rgh, TEX_DIR / "city_glass_curtain_rough.png")
    save_png(met, TEX_DIR / "city_glass_curtain_metal.png")
    save_png(height_to_normal(hgt, 3.2), TEX_DIR / "city_glass_curtain_normal.png")
    save_png(emi, TEX_DIR / "city_glass_curtain_emit.png")


def build_residential_balcony():
    rng = np.random.default_rng(202)
    cols, rows = 6, 16
    cw, rh = S // cols, S // rows
    n = fbm(203, (8, 16, 32, 64))
    alb = np.stack([0.36 + 0.08 * n, 0.35 + 0.08 * n, 0.33 + 0.07 * n], axis=-1)
    rgh = np.full((S, S), 0.72, dtype=np.float32)
    met = np.full((S, S), 0.12, dtype=np.float32)
    hgt = np.full((S, S), 0.82, dtype=np.float32)
    emi = np.zeros((S, S, 3), dtype=np.float32)

    for r in range(rows):
        y0, y1 = r * rh, (r + 1) * rh
        for c in range(cols):
            x0, x1 = c * cw, (c + 1) * cw
            # Recessed balcony opening + lower concrete parapet + AC compressor box!
            bx0, bx1 = x0 + 7, x1 - 7
            by0, by1 = y0 + 10, y1 - 4
            alb[by0:by1, bx0:bx1] = np.array([0.08, 0.10, 0.13], np.float32)
            rgh[by0:by1, bx0:bx1] = 0.22
            hgt[by0:by1, bx0:bx1] = 0.18
            if rng.random() < 0.34:
                col_e = np.array([1.0, 0.76, 0.38], np.float32) if rng.random() < 0.8 else np.array([0.75, 0.90, 1.0], np.float32)
                emi[by0 + 2:by1 - 2, bx0 + 6:bx1 - 6] = col_e * rng.uniform(0.35, 0.95)
            # Balcony parapet railing
            alb[y0 + 3:y0 + 10, bx0:bx1] = np.array([0.24, 0.27, 0.31], np.float32)
            hgt[y0 + 3:y0 + 10, bx0:bx1] = 0.94
            # Exterior AC unit tucked beside balcony
            alb[by0 + 1:by0 + 9, x0 + 1:x0 + 7] = np.array([0.48, 0.50, 0.52], np.float32)
            hgt[by0 + 1:by0 + 9, x0 + 1:x0 + 7] = 0.98

    save_png(alb, TEX_DIR / "city_res_balcony_albedo.png")
    save_png(rgh, TEX_DIR / "city_res_balcony_rough.png")
    save_png(met, TEX_DIR / "city_res_balcony_metal.png")
    save_png(height_to_normal(hgt, 3.0), TEX_DIR / "city_res_balcony_normal.png")
    save_png(emi, TEX_DIR / "city_res_balcony_emit.png")


def build_nyc_brick():
    rng = np.random.default_rng(303)
    n1 = fbm(304, (8, 16, 32, 64))
    y_idx = np.arange(S)[:, None]
    x_idx = np.arange(S)[None, :]
    brick_row = y_idx // 8
    brick_col = (x_idx + (brick_row % 2) * 10) // 20
    mortar = ((y_idx % 8) == 0) | (((x_idx + (brick_row % 2) * 10) % 20) == 0)
    b_var = ((brick_row * 37 + brick_col * 91) % 17) / 17.0
    alb = np.stack([
        0.34 + 0.14 * b_var - 0.10 * n1,
        0.15 + 0.06 * b_var - 0.05 * n1,
        0.11 + 0.04 * b_var - 0.04 * n1,
    ], axis=-1)
    alb[mortar] = np.array([0.24, 0.22, 0.20], np.float32)
    rgh = np.full((S, S), 0.84, dtype=np.float32)
    met = np.full((S, S), 0.04, dtype=np.float32)
    hgt = np.where(mortar, 0.35, 0.78 + 0.08 * n1).astype(np.float32)
    emi = np.zeros((S, S, 3), dtype=np.float32)

    # Classic recessed NYC double-hung apartment windows with stone sills & warm yellow interior glow!
    cols, rows = 6, 8
    cw, rh = S // cols, S // rows
    for r in range(rows):
        y0, y1 = r * rh, (r + 1) * rh
        for c in range(cols):
            x0, x1 = c * cw, (c + 1) * cw
            wx0, wx1 = x0 + 18, x1 - 18
            wy0, wy1 = y0 + 12, y1 - 12
            # Stone lintel & sill
            alb[wy0 - 5:wy0, wx0 - 4:wx1 + 4] = np.array([0.42, 0.39, 0.35], np.float32)
            alb[wy1:wy1 + 5, wx0 - 4:wx1 + 4] = np.array([0.42, 0.39, 0.35], np.float32)
            hgt[wy0 - 5:wy0, wx0 - 4:wx1 + 4] = 0.96
            hgt[wy1:wy1 + 5, wx0 - 4:wx1 + 4] = 0.96
            # Recessed glass pane + center mullion bar
            alb[wy0:wy1, wx0:wx1] = np.array([0.06, 0.08, 0.11], np.float32)
            rgh[wy0:wy1, wx0:wx1] = 0.16
            hgt[wy0:wy1, wx0:wx1] = 0.12
            if rng.random() < 0.44:
                col_e = np.array([1.0, 0.72, 0.30], np.float32)
                emi[wy0 + 3:wy1 - 3, wx0 + 3:wx1 - 3] = col_e * rng.uniform(0.32, 0.92)
            # Center cross sash
            ym = (wy0 + wy1) // 2
            alb[ym - 1:ym + 2, wx0:wx1] = np.array([0.14, 0.14, 0.15], np.float32)
            emi[ym - 1:ym + 2, wx0:wx1] = 0.0
            hgt[ym - 1:ym + 2, wx0:wx1] = 0.45

    save_png(alb, TEX_DIR / "city_nyc_brick_albedo.png")
    save_png(rgh, TEX_DIR / "city_nyc_brick_rough.png")
    save_png(met, TEX_DIR / "city_nyc_brick_metal.png")
    save_png(height_to_normal(hgt, 3.0), TEX_DIR / "city_nyc_brick_normal.png")
    save_png(emi, TEX_DIR / "city_nyc_brick_emit.png")


def build_wet_asphalt():
    n_puddle = fbm(401, (3, 6, 12))
    n_grain = fbm(402, (32, 64, 128))
    puddle = np.clip((n_puddle - 0.46) * 4.5, 0.0, 1.0)
    # Dark wet asphalt with specular rain puddles!
    base = 0.075 + 0.045 * n_grain - 0.032 * puddle
    alb = np.stack([base * 0.96, base * 1.00, base * 1.08], axis=-1)
    rgh = np.clip(0.54 * (1.0 - puddle) + 0.07 * puddle + (n_grain - 0.5) * 0.10, 0.06, 0.68)
    met = np.full((S, S), 0.06, dtype=np.float32)
    hgt = n_grain * (1.0 - 0.85 * puddle)
    save_png(alb, TEX_DIR / "city_wet_asphalt_albedo.png")
    save_png(rgh, TEX_DIR / "city_wet_asphalt_rough.png")
    save_png(met, TEX_DIR / "city_wet_asphalt_metal.png")
    save_png(height_to_normal(hgt, 2.2), TEX_DIR / "city_wet_asphalt_normal.png")


def build_concrete_rubble():
    n1 = fbm(501, (4, 8, 16, 32, 64))
    n2 = fbm(502, (12, 24, 48))
    cracks = (np.abs(n2 - 0.5) < 0.025).astype(np.float32)
    soot = np.clip((n1 - 0.55) * 2.4, 0.0, 1.0)
    base = np.clip(0.28 + 0.14 * n1 - 0.16 * soot - 0.18 * cracks, 0.04, 0.55)
    alb = np.stack([base * 1.03, base * 1.00, base * 0.95], axis=-1)
    rgh = np.clip(0.86 + 0.10 * n2, 0.72, 0.98)
    met = np.full((S, S), 0.05, dtype=np.float32)
    hgt = np.clip(n1 * 0.7 + n2 * 0.3 - cracks * 0.55, 0.0, 1.0)
    save_png(alb, TEX_DIR / "city_concrete_rubble_albedo.png")
    save_png(rgh, TEX_DIR / "city_concrete_rubble_rough.png")
    save_png(met, TEX_DIR / "city_concrete_rubble_metal.png")
    save_png(height_to_normal(hgt, 4.2), TEX_DIR / "city_concrete_rubble_normal.png")


def build_karst_limestone():
    n_base = fbm(601, (4, 8, 16, 32, 64))
    # Vertical dark rainwater streaks + horizontal sedimentary geological strata!
    y = np.linspace(0, 1, S)[:, None]
    x = np.linspace(0, 1, S)[None, :]
    strata = 0.5 + 0.5 * np.sin(y * 56.0 + n_base * 6.0)
    streaks = fbm(602, (6, 18))
    # Stretch vertically for realistic karst cliff runoff
    streaks_v = np.mean(streaks.reshape(16, S // 16, S), axis=1).repeat(S // 16, axis=0)
    moss = np.clip((n_base - 0.58) * 3.0, 0.0, 1.0)
    r = (0.30 + 0.12 * strata - 0.14 * streaks_v) * (1 - moss) + 0.11 * moss
    g = (0.31 + 0.12 * strata - 0.13 * streaks_v) * (1 - moss) + 0.24 * moss
    b = (0.30 + 0.10 * strata - 0.12 * streaks_v) * (1 - moss) + 0.10 * moss
    alb = np.stack([r, g, b], axis=-1)
    rgh = np.clip(0.82 - 0.18 * streaks_v + 0.10 * moss, 0.52, 0.96)
    met = np.full((S, S), 0.02, dtype=np.float32)
    hgt = np.clip(0.55 * n_base + 0.35 * strata + 0.10 * moss, 0.0, 1.0)
    save_png(alb, TEX_DIR / "city_karst_limestone_albedo.png")
    save_png(rgh, TEX_DIR / "city_karst_limestone_rough.png")
    save_png(met, TEX_DIR / "city_karst_limestone_metal.png")
    save_png(height_to_normal(hgt, 3.8), TEX_DIR / "city_karst_limestone_normal.png")


def main():
    build_glass_curtain()
    build_residential_balcony()
    build_nyc_brick()
    build_wet_asphalt()
    build_concrete_rubble()
    build_karst_limestone()
    print(f"CITY_PBR_ATLAS_OK: {len(list(TEX_DIR.glob('*.png')))} maps in {TEX_DIR}", flush=True)


if __name__ == "__main__":
    main()
