"""M01-M04: Extract Real Keyframes (0.5s & 0.1s dense windows) from 4 Reference Videos via Blender 5.3 MovieClip/FFmpeg + NumPy,
filter duplicate/blurry frames, preserve NATIVE aspect ratio (NO distortion!), stamp crisp timestamps,
create 4 Contact Sheets + 6 Mandatory Reference Boards (REF_01_Hangar .. REF_06_Deployment) in art/hangar_v3/references/,
and measure Claude's read-only TS01 Hero Mech GLB bounding box for exact H=27 studs calibration!
"""
import json
import math
from pathlib import Path
import numpy as np
import bpy
from mathutils import Vector

ROOT = Path.cwd().resolve()
REF_DIR = ROOT / "art" / "hangar_v3" / "references"
DL_DIR = Path(r"C:\Users\QUANG DUY\Downloads")
MECH_GLB = ROOT.parent / "TITAN_MECH050" / "art" / "export" / "TitanSync_HeroMech_RC.glb"

VIDEOS = {
    "video_A": {
        "file": DL_DIR / "1798494112361_184451750253870373_3393570033027352498.mp4",
        "step_sec": 0.5,
        "max_sec": 18.0,
        "dense_windows": [(0.0, 2.8, 0.2), (12.0, 15.5, 0.3)],
    },
    "video_B": {
        "file": DL_DIR / "1798494112412_184451750253870373_3393570033027352498.mp4",
        "step_sec": 1.0,
        "max_sec": 39.0,
        "dense_windows": [(0.0, 3.2, 0.4), (17.5, 22.0, 0.5)],
    },
    "video_C": {
        "file": DL_DIR / "1798494112459_184451750253870373_3393570033027352498.mp4",
        "step_sec": 1.5,
        "max_sec": 28.0,
        "dense_windows": [(0.0, 6.5, 0.5)],
    },
    "video_D": {
        "file": DL_DIR / "1798493341639_184451750253870373_3393570033027352498.mp4",
        "step_sec": 0.5,
        "max_sec": 11.5,
        "dense_windows": [(4.5, 8.5, 0.25)],
    },
}

# Crisp 5x7 pixel bitmap font for timestamp stamps (pure NumPy — zero external deps!)
FONT5X7 = {
    "0": ["01110","10001","10011","10101","11001","10001","01110"],
    "1": ["00100","01100","00100","00100","00100","00100","01110"],
    "2": ["01110","10001","00001","00110","01000","10000","11111"],
    "3": ["11110","00001","00001","01110","00001","00001","11110"],
    "4": ["00010","00110","01010","10010","11111","00010","00010"],
    "5": ["11111","10000","11110","00001","00001","10001","01110"],
    "6": ["01110","10000","11110","10001","10001","10001","01110"],
    "7": ["11111","00001","00010","00100","01000","01000","01000"],
    "8": ["01110","10001","10001","01110","10001","10001","01110"],
    "9": ["01110","10001","10001","01111","00001","00001","01110"],
    ".": ["00000","00000","00000","00000","00000","01100","01100"],
    ":": ["00000","01100","01100","00000","01100","01100","00000"],
    "s": ["00000","01111","10000","01110","00001","11110","00000"],
    "A": ["01110","10001","10001","11111","10001","10001","10001"],
    "B": ["11110","10001","10001","11110","10001","10001","11110"],
    "C": ["01110","10001","10000","10000","10000","10001","01110"],
    "D": ["11110","10001","10001","10001","10001","10001","11110"],
    "E": ["11111","10000","10000","11110","10000","10000","11111"],
    "F": ["11111","10000","10000","11110","10000","10000","10000"],
    "G": ["01110","10001","10000","10111","10001","10001","01110"],
    "H": ["10001","10001","10001","11111","10001","10001","10001"],
    "I": ["01110","00100","00100","00100","00100","00100","01110"],
    "L": ["10000","10000","10000","10000","10000","10000","11111"],
    "M": ["10001","11011","10101","10001","10001","10001","10001"],
    "N": ["10001","11001","10101","10011","10001","10001","10001"],
    "O": ["01110","10001","10001","10001","10001","10001","01110"],
    "P": ["11110","10001","10001","11110","10000","10000","10000"],
    "R": ["11110","10001","10001","11110","10100","10010","10001"],
    "S": ["01111","10000","10000","01110","00001","00001","11110"],
    "T": ["11111","00100","00100","00100","00100","00100","00100"],
    "U": ["10001","10001","10001","10001","10001","10001","01110"],
    "V": ["10001","10001","10001","10001","10001","01010","00100"],
    "W": ["10001","10001","10001","10101","10101","11011","10001"],
    "Y": ["10001","10001","01010","00100","00100","00100","00100"],
    "-": ["00000","00000","00000","11111","00000","00000","00000"],
    " ": ["00000","00000","00000","00000","00000","00000","00000"],
}

def stamp_text(arr: np.ndarray, text: str, x0: int, y_top: int, scale: int = 2, fg=(1.0, 0.92, 0.55)):
    """Stamp crisp text on top-down image coordinates (converts to Blender bottom-up array)."""
    H, W, _ = arr.shape
    tw = len(text) * 6 * scale + 8
    th = 7 * scale + 8
    # Draw dark translucent pill background
    yb0 = max(0, H - y_top - th)
    yb1 = min(H, H - y_top)
    xb0 = max(0, x0)
    xb1 = min(W, x0 + tw)
    arr[yb0:yb1, xb0:xb1, :3] *= 0.25
    for ci, ch in enumerate(text):
        glyph = FONT5X7.get(ch, FONT5X7.get(ch.upper(), FONT5X7[" "]))
        gx0 = x0 + 4 + ci * 6 * scale
        for r in range(7):
            for c in range(5):
                if glyph[r][c] == "1":
                    py = H - (y_top + 4 + r * scale) - scale
                    px = gx0 + c * scale
                    if 0 <= py and py + scale <= H and 0 <= px and px + scale <= W:
                        arr[py:py + scale, px:px + scale, :3] = fg

def save_png(arr: np.ndarray, out_path: Path):
    h, w, _ = arr.shape
    im = bpy.data.images.new(out_path.stem, width=w, height=h, alpha=True)
    im.pixels.foreach_set(np.clip(arr, 0.0, 1.0).astype(np.float32).ravel())
    im.filepath_raw = str(out_path)
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)

def resize_fit(arr: np.ndarray, target_h: int, target_w: int) -> np.ndarray:
    """Resize PRESERVING NATIVE ASPECT RATIO inside (target_h, target_w) with dark matte letterbox/pillarbox — NEVER distorts!"""
    sh, sw, _ = arr.shape
    scale = min(target_w / float(sw), target_h / float(sh))
    nw = max(1, int(round(sw * scale)))
    nh = max(1, int(round(sh * scale)))
    yi = np.linspace(0, sh - 1, nh).astype(np.int32)
    xi = np.linspace(0, sw - 1, nw).astype(np.int32)
    resized = arr[yi[:, None], xi[None, :]]
    out = np.zeros((target_h, target_w, 4), dtype=np.float32)
    out[..., :3] = 0.04; out[..., 3] = 1.0
    oy = (target_h - nh) // 2
    ox = (target_w - nw) // 2
    out[oy:oy + nh, ox:ox + nw] = resized
    return out

def crop_detail(arr: np.ndarray, x0f, x1f, y0f, y1f) -> np.ndarray:
    """Crop region using top-down normalized coordinates [0..1] (avoids TikTok side watermarks cleanly!)."""
    H, W, _ = arr.shape
    # Blender bottom-up: top=H, bottom=0
    r0 = max(0, int(round((1.0 - y1f) * H)))
    r1 = min(H, int(round((1.0 - y0f) * H)))
    c0 = max(0, int(round(x0f * W)))
    c1 = min(W, int(round(x1f * W)))
    return arr[r0:r1, c0:c1].copy()

def sharpness_score(arr: np.ndarray) -> float:
    gray = 0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2]
    lap = (
        np.roll(gray, 1, 0) + np.roll(gray, -1, 0)
        + np.roll(gray, 1, 1) + np.roll(gray, -1, 1) - 4.0 * gray
    )
    return float(np.var(lap))

def extract_video_frames(vid_key: str, cfg: dict):
    """Extract timestamped frames via Blender 5.3 Movie Image Buffer (reads native MP4 directly via built-in FFmpeg!)."""
    out_dir = REF_DIR / vid_key
    out_dir.mkdir(parents=True, exist_ok=True)
    p = cfg["file"]
    if not p.exists():
        print(f"MISSING VIDEO: {p}")
        return {}, []

    # Probe exact FPS & duration via VSE MovieStrip (Blender 5.3 native FFmpeg!)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.sequence_editor_create()
    seq = sc.sequence_editor
    strips = seq.strips if hasattr(seq, "strips") else seq.sequences
    ms = strips.new_movie(name=vid_key, filepath=str(p), channel=1, frame_start=1)
    frame_count = int(ms.frame_duration)
    fps = float(ms.fps) if hasattr(ms, "fps") and ms.fps > 0 else 30.0
    if fps <= 0:
        fps = 30.0
    duration = frame_count / fps

    # Also load as Movie image for fast exact random-frame numpy reads!
    im = bpy.data.images.load(str(p))
    w, h = int(im.size[0]), int(im.size[1])
    meta = {
        "video": vid_key,
        "file": str(p),
        "width": w,
        "height": h,
        "aspect": "portrait" if h > w else "landscape",
        "fps": round(fps, 3),
        "frame_count": frame_count,
        "duration_sec": round(duration, 2),
    }

    # Build sorted unique sample timestamps (0.5s regular + 0.2s/0.1s dense key windows!)
    times = set()
    t = 0.0
    max_t = min(duration - 0.1, cfg["max_sec"])
    while t <= max_t:
        times.add(round(t, 2))
        t += cfg["step_sec"]
    for t0, t1, dt in cfg["dense_windows"]:
        cur = t0
        while cur <= min(t1, duration - 0.1):
            times.add(round(cur, 2))
            cur += dt
    sample_times = sorted(times)

    # Render exact frames cleanly at native aspect ratio via VSE (100% reliable frame seeking in Blender 5.3!)
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.resolution_percentage = 50  # Half-res crisp extraction (fast & razor sharp for contact sheets!)
    rw = max(2, (w // 2) & ~1)
    rh = max(2, (h // 2) & ~1)
    sc.render.resolution_x = rw
    sc.render.resolution_y = rh
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"

    kept = []
    prev_arr = None
    for sec in sample_times:
        fr = max(1, min(frame_count, int(round(sec * fps)) + 1))
        sc.frame_set(fr)
        tmp_p = out_dir / f"f_{sec:05.2f}s.png"
        sc.render.filepath = str(tmp_p)
        bpy.ops.render.render(write_still=True)
        loaded = bpy.data.images.load(str(tmp_p))
        arr = np.array(loaded.pixels[:], dtype=np.float32).reshape(loaded.size[1], loaded.size[0], 4)
        bpy.data.images.remove(loaded)

        # Deduplicate & skip black/overly blurred transition frames
        sharp = sharpness_score(arr)
        if prev_arr is not None:
            diff = float(np.mean(np.abs(arr[..., :3] - prev_arr[..., :3])))
            if diff < 0.015:
                tmp_p.unlink(missing_ok=True)
                continue
        if sharp < 0.00018 and len(kept) > 0:
            tmp_p.unlink(missing_ok=True)
            continue
        prev_arr = arr.copy()
        stamp_text(arr, f"{vid_key[-1]} {sec:05.2f}s", 8, 8, scale=2)
        save_png(arr, tmp_p)
        kept.append((sec, tmp_p, arr, sharp))

    # Build aspect-preserving Contact Sheet for this video (up to 16 best evenly spaced frames!)
    if kept:
        pick_idx = np.linspace(0, len(kept) - 1, min(16, len(kept))).astype(int)
        picks = [kept[i] for i in pick_idx]
        cols = 4
        rows = math.ceil(len(picks) / cols)
        cell_h = 320 if h > w else 220
        cell_w = int(round(cell_h * (w / float(h))))
        sheet = np.zeros((rows * cell_h + 40, cols * cell_w, 4), dtype=np.float32)
        sheet[..., :3] = 0.05; sheet[..., 3] = 1.0
        stamp_text(sheet, f"CONTACT SHEET {vid_key.upper()} - {w}X{h} {duration:.1f}S", 12, 8, scale=2, fg=(0.35, 0.92, 1.0))
        for idx, (sec, fp, arr, _) in enumerate(picks):
            r = idx // cols
            c = idx % cols
            tile = resize_fit(arr, cell_h, cell_w)
            y_bot = (rows - 1 - r) * cell_h
            sheet[y_bot:y_bot + cell_h, c * cell_w:(c + 1) * cell_w] = tile
        save_png(sheet, out_dir / f"contact_sheet_{vid_key[-1]}.png")

    meta["extracted_frames"] = len(kept)
    print(f"EXTRACTED {vid_key}: {w}x{h} ({meta['aspect']}) {duration:.2f}s -> {len(kept)} unique sharp frames")
    return meta, kept

def build_ref_board(title: str, out_name: str, tiles: list):
    """Build a crisp 2x3 or 2x2 Reference Board preserving exact aspect ratio of each tile with labeled headers."""
    if not tiles:
        return
    cols = 3 if len(tiles) >= 5 else 2
    rows = math.ceil(len(tiles) / cols)
    ch, cw = 420, 420
    pad = 8
    header_h = 44
    W = cols * cw + (cols + 1) * pad
    H = rows * ch + (rows + 1) * pad + header_h
    board = np.zeros((H, W, 4), dtype=np.float32)
    board[..., :3] = 0.04; board[..., 3] = 1.0
    stamp_text(board, title, 14, 10, scale=3, fg=(0.32, 0.92, 1.0))
    for i, (label, arr) in enumerate(tiles[:cols * rows]):
        r = i // cols
        c = i % cols
        t = resize_fit(arr, ch, cw)
        stamp_text(t, label, 8, 8, scale=2, fg=(1.0, 0.78, 0.28))
        y_bot = pad + (rows - 1 - r) * (ch + pad)
        x_l = pad + c * (cw + pad)
        board[y_bot:y_bot + ch, x_l:x_l + cw] = t
    save_png(board, REF_DIR / out_name)
    print(f"REF_BOARD_OK: {out_name} ({W}x{H}, {len(tiles)} panels)")

def closest_frame(kept_list, target_sec):
    if not kept_list:
        return None
    best = min(kept_list, key=lambda x: abs(x[0] - target_sec))
    return best[2]

def measure_claude_mech_readonly():
    """Inspect Claude's TS01 Hero Mech GLB in strictly READ-ONLY mode to confirm exact bounding box & height."""
    if not MECH_GLB.exists():
        return {"found": False}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(MECH_GLB))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    xs, ys, zs = [], [], []
    tris = 0
    for o in meshes:
        tris += sum(max(0, len(p.vertices) - 2) for p in o.data.polygons)
        for corner in o.bound_box:
            w = o.matrix_world @ Vector(corner)
            xs.append(w.x); ys.append(w.y); zs.append(w.z)
    return {
        "found": True,
        "path": str(MECH_GLB),
        "mesh_count": len(meshes),
        "tris": tris,
        "bbox_min": [round(min(xs), 3), round(min(ys), 3), round(min(zs), 3)],
        "bbox_max": [round(max(xs), 3), round(max(ys), 3), round(max(zs), 3)],
        "size_xyz": [round(max(xs) - min(xs), 3), round(max(ys) - min(ys), 3), round(max(zs) - min(zs), 3)],
    }

def main():
    all_meta = {}
    frames = {}
    for k, cfg in VIDEOS.items():
        m, kept = extract_video_frames(k, cfg)
        all_meta[k] = m
        frames[k] = kept

    # Assemble ALL 6 MANDATORY REFERENCE BOARDS (preserving aspect ratio + cropped detail study callouts!)
    fa, fb, fc, fd = frames["video_A"], frames["video_B"], frames["video_C"], frames["video_D"]

    # REF_01_Hangar.png — High-bay industrial cathedral scale, catwalks, overhead gantries, human scale contrast
    build_ref_board("REF 01 - HANGAR SCALE AND STRUCTURE", "REF_01_Hangar.png", [
        ("A 00.0s BAY SCALE", closest_frame(fa, 0.0)),
        ("A 01.5s GANTRY",    closest_frame(fa, 1.5)),
        ("B 00.0s TOP BAY",   closest_frame(fb, 0.0)),
        ("B 04.0s DEPTH",     closest_frame(fb, 4.0)),
        ("C 00.0s MULTI-LVL", closest_frame(fc, 0.0)),
        ("C 03.0s CATWALKS",  closest_frame(fc, 3.0)),
    ])

    # REF_02_Scaffolding.png — Cropped close-ups of steel grating, stairs, railings, human technicians & service van
    f_a0 = closest_frame(fa, 0.2)
    f_a2 = closest_frame(fa, 2.0)
    f_b0 = closest_frame(fb, 0.2)
    f_c3 = closest_frame(fc, 3.5)
    build_ref_board("REF 02 - SCAFFOLDING CATWALKS HUMAN SCALE", "REF_02_Scaffolding.png", [
        ("A 0.2s FOREGROUND", crop_detail(f_a0, 0.05, 0.95, 0.55, 0.96)),
        ("A 2.0s PLATFORMS",  crop_detail(f_a2, 0.05, 0.95, 0.48, 0.92)),
        ("B 0.2s RAILING",    crop_detail(f_b0, 0.45, 0.98, 0.60, 0.96)),
        ("C 3.5s TRUSS BAY",  crop_detail(f_c3, 0.05, 0.95, 0.10, 0.85)),
    ])

    # REF_03_Welding.png — Dense welding spark shower evolution (Video A 0.0-2.6s: orange torch point, gravity arcs, armor bounce!)
    build_ref_board("REF 03 - WELDING SPARKS AND ORANGE LIGHT", "REF_03_Welding.png", [
        ("A 0.0s ARC POINT",  crop_detail(closest_frame(fa, 0.0), 0.15, 0.85, 0.35, 0.88)),
        ("A 0.6s SPARK FALL", crop_detail(closest_frame(fa, 0.6), 0.15, 0.85, 0.35, 0.88)),
        ("A 1.4s BOUNCE",     crop_detail(closest_frame(fa, 1.4), 0.15, 0.85, 0.35, 0.88)),
        ("A 2.2s CONTRAST",   crop_detail(closest_frame(fa, 2.2), 0.15, 0.85, 0.35, 0.88)),
    ])

    # REF_04_Mechanical.png — Layered armor plates, bolts, hydraulic pistons, cooling pipes & turbine core
    build_ref_board("REF 04 - MECHANICAL JOINTS PISTONS TURBINE", "REF_04_Mechanical.png", [
        ("A 06.0s TURBINE",   closest_frame(fa, 6.0)),
        ("B 12.0s ARMOR GAP", closest_frame(fb, 12.0)),
        ("B 18.0s REACTOR",   closest_frame(fb, 18.0)),
        ("B 28.0s WET METAL", closest_frame(fb, 28.0)),
        ("C 05.0s PISTONS",   closest_frame(fc, 5.0)),
        ("C 06.5s HYDRAULIC", closest_frame(fc, 6.5)),
    ])

    # REF_05_Lighting.png — Cold cyan overhead industrial floodlights vs hot orange welding & reactor glow!
    build_ref_board("REF 05 - CINEMATIC INDUSTRIAL LIGHTING", "REF_05_Lighting.png", [
        ("A 02.0s COLD-HOT",  closest_frame(fa, 2.0)),
        ("A 08.0s BLUE RIM",  closest_frame(fa, 8.0)),
        ("A 14.0s STEAM",     closest_frame(fa, 14.0)),
        ("B 20.0s TOP DOWN",  closest_frame(fb, 20.0)),
        ("B 32.0s GATE EXIT", closest_frame(fb, 32.0)),
        ("C 02.0s BAY GLOW",  closest_frame(fc, 2.0)),
    ])

    # REF_06_Deployment.png — Video D 0-11.5s: Twin-rotor helicopters, suspension harness cables, sea entry spray & clouds
    build_ref_board("REF 06 - HELICOPTER DEPLOYMENT AND SEA ENTRY", "REF_06_Deployment.png", [
        ("D 00.5s HARNESS",   closest_frame(fd, 0.5)),
        ("D 02.5s CABLES",    closest_frame(fd, 2.5)),
        ("D 04.5s APPROACH",  closest_frame(fd, 4.5)),
        ("D 06.5s SPLASH",    closest_frame(fd, 6.5)),
        ("D 08.5s SEA SPRAY", closest_frame(fd, 8.5)),
        ("D 10.5s FORMATION", closest_frame(fd, 10.5)),
    ])

    mech_info = measure_claude_mech_readonly()
    summary = {"videos": all_meta, "claude_ts01_readonly": mech_info}
    (REF_DIR / "video_extraction_metadata.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print("V3_EXTRACTION_ALL_DONE:", json.dumps(mech_info))

if __name__ == "__main__":
    main()
