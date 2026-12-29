"""M03-M05: Extract gameplay scale, camera, water-interaction & city-density reference frames
from the 3 official gameplay videos in Downloads using Blender 5.3's built-in VSE/FFmpeg.
Builds crisp aspect-preserved Contact Sheets inside references/world050/ without distortion!
Usage:
  blender --background --threads 4 --factory-startup --python tools/v4_extract_gameplay_refs.py
"""
import json
import math
from pathlib import Path
import numpy as np
import bpy

ROOT = Path.cwd().resolve()
REF_ROOT = ROOT / "references" / "world050"
REP_ROOT = ROOT / "reports" / "world050"
for sub in ("shanghai", "newyork", "halong", "destruction", "traffic", "gameplay_frames"):
    (REF_ROOT / sub).mkdir(parents=True, exist_ok=True)
for sub in ("screenshots", "comparison", "videos", "performance"):
    (REP_ROOT / sub).mkdir(parents=True, exist_ok=True)

DL = Path(r"C:\Users\QUANG DUY\Downloads")
VIDEOS = [
    ("V1_WaterCityNight", DL / "1798440432199_184451750253870373_3393570033027352498.mp4", [0.8, 3.0, 6.0, 9.5, 13.0, 17.0]),
    ("V2_UrbanWalkDusk",  DL / "1798440432239_184451750253870373_3393570033027352498.mp4", [0.5, 2.5, 5.0, 8.0, 11.5, 15.0]),
    ("V3_HangarLaunch",   DL / "1798439988581_184451750253870373_3393570033027352498.mp4", [0.5, 3.5, 7.0, 11.0, 15.0, 19.0]),
]

OUT_FRAMES = REF_ROOT / "gameplay_frames"


def extract_video_frames(tag: str, vid_path: Path, times_s):
    if not vid_path.exists():
        print(f"SKIP missing video: {vid_path}", flush=True)
        return []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.sequence_editor_create()
    se = sc.sequence_editor
    strip = se.strips.new_movie(name=tag, filepath=str(vid_path), channel=1, frame_start=1)
    w = strip.elements[0].orig_width or 576
    h = strip.elements[0].orig_height or 1024
    fps = strip.elements[0].orig_fps if hasattr(strip.elements[0], "orig_fps") and strip.elements[0].orig_fps else 30.0
    total_f = max(1, int(strip.frame_final_duration))
    dur_s = total_f / float(fps)

    # Preserve EXACT source aspect ratio!
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.resolution_percentage = 100
    sc.render.use_sequencer = True
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"

    saved = []
    for ts in times_s:
        clamped_t = min(max(0.0, ts), max(0.0, dur_s - 0.1))
        fr = max(1, min(total_f, int(round(clamped_t * fps)) + 1))
        sc.frame_set(fr)
        out_p = OUT_FRAMES / f"{tag}_{clamped_t:04.1f}s.png"
        sc.render.filepath = str(out_p)
        bpy.ops.render.render(write_still=True)
        saved.append((out_p, clamped_t, w, h))
        print(f"FRAME_OK: {out_p.name} ({w}x{h} @ {clamped_t:.1f}s / {dur_s:.1f}s)", flush=True)
    return saved


def build_contact_sheet(items, out_path: Path, cols=6, cell_w=320, cell_h=320):
    if not items:
        return
    rows = math.ceil(len(items) / cols)
    gap = 8
    W = cols * cell_w + (cols + 1) * gap
    H = rows * cell_h + (rows + 1) * gap
    canvas = np.zeros((H, W, 4), dtype=np.float32)
    canvas[..., :3] = 0.04; canvas[..., 3] = 1.0

    for idx, (p, _t, _w, _h) in enumerate(items):
        if not p.exists():
            continue
        im = bpy.data.images.load(str(p))
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        bpy.data.images.remove(im)
        sh, sw, _ = arr.shape
        sc_f = min(cell_w / float(sw), cell_h / float(sh))
        nw, nh = max(1, int(round(sw * sc_f))), max(1, int(round(sh * sc_f)))
        yi = np.linspace(0, sh - 1, nh).astype(np.int32)
        xi = np.linspace(0, sw - 1, nw).astype(np.int32)
        tile = np.zeros((cell_h, cell_w, 4), dtype=np.float32); tile[..., :3] = 0.02; tile[..., 3] = 1.0
        oy, ox = (cell_h - nh) // 2, (cell_w - nw) // 2
        tile[oy:oy + nh, ox:ox + nw] = arr[yi[:, None], xi[None, :]]
        r, c = idx // cols, idx % cols
        y0 = H - gap - (r + 1) * cell_h - r * gap
        x0 = gap + c * (cell_w + gap)
        canvas[y0:y0 + cell_h, x0:x0 + cell_w] = tile

    out = bpy.data.images.new(out_path.stem, width=W, height=H, alpha=True)
    out.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
    out.filepath_raw = str(out_path); out.file_format = "PNG"; out.save()
    bpy.data.images.remove(out)
    print(f"CONTACT_SHEET_OK: {out_path} ({W}x{H})", flush=True)


def main():
    all_saved = []
    meta = {}
    for tag, vp, ts in VIDEOS:
        sv = extract_video_frames(tag, vp, ts)
        all_saved.extend(sv)
        meta[tag] = [{"file": p.name, "t": t, "w": w, "h": h} for p, t, w, h in sv]
    build_contact_sheet(all_saved, REF_ROOT / "GameplayScale_ContactSheet.png", cols=6, cell_w=320, cell_h=340)
    (REF_ROOT / "gameplay_refs_meta.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print("V4_GAMEPLAY_REFS_DONE", flush=True)


if __name__ == "__main__":
    main()
