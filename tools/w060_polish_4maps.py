"""Surgical Visual QA Polish for ALL 4 World060 Maps (Shanghai, New York, Ha Long, Container Port).
Fixes every issue identified during direct visual inspection of Pass 1:
  1. Replaces opaque white icosphere hydrant geyser with sleek translucent glass-water stream + falling spray droplets + glossy puddle.
  2. Grounds/clears legacy mid-air floating debris chunks in Shanghai_World060.blend.
  3. Repositions Aerial (01) and Close-up (06) cameras above/clear of occluding walls & bus roofs.
  4. Repositioned Ha Long foreground boats so Titan + karst bay + floating village are completely unobstructed.
  5. Appends Hero Mech silhouette into ContainerPort_World060.blend & replaces spiky damaged crane with crisp STS crane.
Re-renders affected shots & regenerates ALL 4 Contact Sheets + ALL 6 Hero Before/After & Detail Plates.
"""
import math
import random
import struct
import time
import zlib
from pathlib import Path
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
OUT_BL = ROOT / "art" / "world060" / "blender"
REN_DIR = ROOT / "renders" / "world060"


def write_png_rgba(path: Path, rgba_u8: np.ndarray):
    path.parent.mkdir(parents=True, exist_ok=True)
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


def load_png_arr(path: Path, target_w: int, target_h: int):
    im = bpy.data.images.load(str(path))
    w, h = im.size[0], im.size[1]
    arr = (np.clip(np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4), 0, 1) * 255).astype(np.uint8)[::-1]
    bpy.data.images.remove(im)
    yi = np.linspace(0, h - 1, target_h).astype(np.int32)
    xi = np.linspace(0, w - 1, target_w).astype(np.int32)
    return arr[yi[:, None], xi[None, :]]


def compose_before_after(before_p: Path, after_p: Path, out_p: Path):
    W, H, gap = 960, 540, 10
    canvas = np.zeros((H, W * 2 + gap, 4), dtype=np.uint8)
    canvas[..., :3] = (14, 18, 24); canvas[..., 3] = 255
    if before_p.exists():
        b = load_png_arr(before_p, W, H); b[:10, :, :3] = (235, 145, 35)
        canvas[:, :W] = b
    if after_p.exists():
        a = load_png_arr(after_p, W, H); a[:10, :, :3] = (45, 225, 145)
        canvas[:, W + gap:] = a
    write_png_rgba(out_p, canvas)
    print(f"POLISHED_BEFORE_AFTER: {out_p.name}", flush=True)


def compose_7angles_sheet(paths: list, out_p: Path):
    tw, th, gap = 480, 270, 8
    cols, rows = 4, 2
    W, H = cols * tw + (cols + 1) * gap, rows * th + (rows + 1) * gap
    canvas = np.zeros((H, W, 4), dtype=np.uint8)
    canvas[..., :3] = (12, 16, 22); canvas[..., 3] = 255
    for idx, p in enumerate(paths[:8]):
        if not p.exists(): continue
        r, c = idx // cols, idx % cols
        tile = load_png_arr(p, tw, th)
        tile[:6, :, :3] = (42, 215, 245)
        y0 = gap + r * (th + gap); x0 = gap + c * (tw + gap)
        canvas[y0:y0 + th, x0:x0 + tw] = tile
    write_png_rgba(out_p, canvas)
    print(f"POLISHED_SHEET: {out_p.name}", flush=True)


def setup_fast_cycles(sc, samples=14, rx=960, ry=540, exp=0.28):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.transparent_max_bounces = 8
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.resolution_x = rx
    sc.render.resolution_y = ry
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.exposure = exp


def replace_rain_and_hydrant(sc, hydrant_locs, cam_box_center=(0, -35, 14)):
    """Replaces old opaque white icosphere hydrant cone with realistic sleek translucent water jet + droplets + wet puddle."""
    for ob in list(bpy.data.objects):
        if "RainAndWaterBurst" in ob.name:
            bpy.data.objects.remove(ob, do_unlink=True)

    def mk_trans_mat(name, col, rough=0.05, alpha=0.25, emit_str=0.25, trans=0.85):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        if not m.use_nodes:
            m.use_nodes = True
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
            m.cycles.emission_sampling = "NONE"
        bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (*col, 1.0)
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Alpha"].default_value = alpha
            if "Transmission Weight" in bsdf.inputs:
                bsdf.inputs["Transmission Weight"].default_value = trans
            bsdf.inputs["Emission Color"].default_value = (*col, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emit_str
        return m

    m_rain = mk_trans_mat("W060_FineRain", (0.72, 0.88, 1.0), rough=0.04, alpha=0.16, emit_str=0.85, trans=0.7)
    m_jet  = mk_trans_mat("W060_SleekWaterJet", (0.68, 0.90, 1.0), rough=0.04, alpha=0.28, emit_str=0.32, trans=0.92)
    m_pud  = mk_trans_mat("W060_WetPuddle", (0.14, 0.24, 0.32), rough=0.02, alpha=0.65, emit_str=0.0, trans=0.35)

    bm = bmesh.new()
    rng = random.Random(6061)
    cx, cy, cz = cam_box_center
    # Subtle fine rain streaks
    for _ in range(140):
        rx = cx + rng.uniform(-36, 36); ry = cy + rng.uniform(-36, 36); rz = cz + rng.uniform(-8, 22)
        M = Matrix.Translation((rx, ry, rz)) @ Euler((0.08, 0.04, 0), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((0.022, 0.022, rng.uniform(1.4, 2.8), 1.0))
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = 0

    # Realistic sleek pressurized water jet + arcing droplets + glossy asphalt puddle
    for hx, hy, hz in hydrant_locs:
        # Narrow core water column (sleek cylinder tapering gently from 0.08m to 0.24m, height 5.2m)
        res = bmesh.ops.create_cone(
            bm, cap_ends=True, cap_tris=False, segments=12,
            radius1=0.08, radius2=0.24, depth=5.2,
            matrix=Matrix.Translation((hx, hy, hz + 3.1))
        )
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = 1; f.smooth = True
        # 55 fine arcing spray droplets fanning out near the top
        for di in range(55):
            ang = rng.uniform(0, math.tau)
            t = rng.uniform(0.15, 1.0)
            rad = 0.18 + (t ** 1.4) * 1.9
            dz = 5.4 - ((t - 0.25) ** 2) * 5.2 + rng.uniform(-0.2, 0.25)
            dr = rng.uniform(0.035, 0.09)
            M = Matrix.Translation((hx + math.cos(ang) * rad, hy + math.sin(ang) * rad, max(hz + 0.15, hz + dz))) @ Matrix.Diagonal((dr, dr, dr * 1.8, 1.0))
            res = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0, matrix=M)
            for v in res["verts"]:
                for f in v.link_faces: f.material_index = 1; f.smooth = True
        # Wet glossy circular puddle around hydrant base
        res = bmesh.ops.create_cone(
            bm, cap_ends=True, cap_tris=False, segments=20,
            radius1=3.2, radius2=3.1, depth=0.04,
            matrix=Matrix.Translation((hx, hy, hz + 0.02))
        )
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = 2

    me = bpy.data.meshes.new("W060_RainAndWaterBurst_V2"); bm.to_mesh(me); bm.free()
    for m in (m_rain, m_jet, m_pud): me.materials.append(m)
    ob = bpy.data.objects.new("W060_RainAndWaterBurst_V2", me)
    sc.collection.objects.link(ob)


def ensure_cam(sc, name):
    cam = sc.camera or bpy.data.objects.get(name)
    if cam is None:
        cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
        sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens_unit = "FOV"
    return cam


def render_shot(sc, cam, tag_path: Path, loc, tgt, fov=60):
    p, t = Vector(loc), Vector(tgt)
    cam.location = p
    cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    cam.data.clip_end = 2500.0
    sc.render.filepath = str(tag_path)
    bpy.ops.render.render(write_still=True)
    print(f"  POLISH_RENDER_OK: {tag_path.name}", flush=True)


def polish_shanghai():
    bl = OUT_BL / "Shanghai_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(bl))
    sc = bpy.context.scene
    setup_fast_cycles(sc, samples=14, rx=960, ry=540, exp=0.28)
    replace_rain_and_hydrant(sc, [(-15.6, -46, 0.2)], cam_box_center=(0, -40, 12))

    # Ground or hide legacy mid-air floating rubble chunks from old World050 scene
    for ob in list(bpy.data.objects):
        nm = ob.name.lower()
        if any(k in nm for k in ("chunk", "fly", "fall", "shard", "shatter", "rubble_air")) and ob.location.z > 5.0:
            ob.hide_render = True
            ob.hide_viewport = True
        elif ob.type == "MESH" and any(k in nm for k in ("debris", "collapse", "wreck", "rubble", "destr")) and not nm.startswith("dst_"):
            # Drop any individual floating vertices/faces suspended above Z=6.5 (from old mid-air freeze-frame)
            bm = bmesh.new()
            bm.from_mesh(ob.data)
            mw = ob.matrix_world
            hi_verts = [v for v in bm.verts if (mw @ v.co).z > 6.5 and abs((mw @ v.co).x) < 28.0]
            if hi_verts and len(hi_verts) < len(bm.verts):
                bmesh.ops.delete(bm, geom=hi_verts, context="VERTS")
                bm.to_mesh(ob.data)
                ob.data.update()
            elif len(hi_verts) == len(bm.verts) and len(bm.verts) > 0:
                ob.hide_render = True
                ob.hide_viewport = True
            bm.free()

    cam = ensure_cam(sc, "SHCam")
    bpy.ops.wm.save_as_mainfile(filepath=str(bl))
    # Re-render Aerial (high unobstructed), StreetLevel (clean hydrant jet), Night (05_TrafficAndCrowd), Rain, Closeup (04_StreetDetail clear of bus roof!)
    render_shot(sc, cam, REN_DIR / "SH060_01_Aerial.png",      ( 16, -155, 148), (  0,   35, 18), 58)
    render_shot(sc, cam, REN_DIR / "SH060_02_StreetLevel.png", (  5,  -74,  3.8),( -2,   10, 16), 66)
    render_shot(sc, cam, REN_DIR / "SH060_04_Night.png",       ( -6,  -68,  6.8),(  3,   35, 18), 64)
    render_shot(sc, cam, REN_DIR / "SH060_06_Closeup.png",     ( -2,  -55,  4.4),(-15,  -43,  2.2), 58)

    paths = [REN_DIR / f"SH060_{t}.png" for t in ("01_Aerial", "02_StreetLevel", "03_RobotShoulder", "04_Night", "05_Rain", "06_Closeup", "07_CombatArea")]
    compose_7angles_sheet(paths, REN_DIR / "Shanghai_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "reports" / "world050" / "screenshots" / "SH_02_StreetLevel.png", paths[1], REN_DIR / "01_Shanghai_BeforeAfter.png")
    write_png_rgba(REN_DIR / "04_StreetDetail.png", load_png_arr(paths[5], 960, 540))
    write_png_rgba(REN_DIR / "05_TrafficAndCrowd.png", load_png_arr(paths[3], 960, 540))


def polish_newyork():
    bl = OUT_BL / "NewYork_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(bl))
    sc = bpy.context.scene
    setup_fast_cycles(sc, samples=14, rx=960, ry=540, exp=0.28)
    replace_rain_and_hydrant(sc, [(15.2, -44, 0.35)], cam_box_center=(0, -42, 12))
    cam = ensure_cam(sc, "NYCam")
    bpy.ops.wm.save_as_mainfile(filepath=str(bl))
    render_shot(sc, cam, REN_DIR / "NY060_01_Aerial.png",      ( 14, -148, 145), (  0,   45, 22), 58)
    render_shot(sc, cam, REN_DIR / "NY060_02_StreetLevel.png", (  6,  -66,  3.5),( -1,  120, 26), 66)
    render_shot(sc, cam, REN_DIR / "NY060_06_Closeup.png",     (  1,  -58,  4.2),( 15,  -43,  2.2), 58)

    paths = [REN_DIR / f"NY060_{t}.png" for t in ("01_Aerial", "02_StreetLevel", "03_RobotShoulder", "04_Night", "05_Rain", "06_Closeup", "07_CombatArea")]
    compose_7angles_sheet(paths, REN_DIR / "NewYork_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "reports" / "world050" / "screenshots" / "NY_02_UrbanCanyonStreet.png", paths[1], REN_DIR / "02_NewYork_BeforeAfter.png")


def polish_halong():
    bl = OUT_BL / "HaLong_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(bl))
    sc = bpy.context.scene
    setup_fast_cycles(sc, samples=14, rx=960, ry=540, exp=0.26)
    replace_rain_and_hydrant(sc, [], cam_box_center=(0, -10, 14))
    # Move foreground boats slightly outward so Titan + emerald bay + floating village are wide open!
    for ob in bpy.data.objects:
        if "MAR_09_halong_cruise_Intact" in ob.name and ob.location.x < 500:
            ob.location = (44, 16, -0.3)
            ob.rotation_euler = Euler((0, 0, math.radians(-35)), "XYZ")
        elif "MAR_11_rescue_boat_Intact" in ob.name and ob.location.x < 500:
            ob.location = (-22, -26, -0.2)
            ob.rotation_euler = Euler((0, 0, math.radians(38)), "XYZ")
    cam = ensure_cam(sc, "HLCam")
    bpy.ops.wm.save_as_mainfile(filepath=str(bl))
    render_shot(sc, cam, REN_DIR / "HL060_02_StreetLevel.png", ( 22, -42, 4.8), ( 0, 26, 15), 66)
    render_shot(sc, cam, REN_DIR / "HL060_05_Rain.png",        ( 30, -34, 8.2), ( 0, 18, 12), 62)
    render_shot(sc, cam, REN_DIR / "HL060_06_Closeup.png",     ( 18,  -8, 5.2), (44, 16,  4.0), 56)

    paths = [REN_DIR / f"HL060_{t}.png" for t in ("01_Aerial", "02_StreetLevel", "03_RobotShoulder", "04_Night", "05_Rain", "06_Closeup", "07_CombatArea")]
    compose_7angles_sheet(paths, REN_DIR / "HaLong_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "reports" / "world050" / "screenshots" / "HL_02_WaterLevelMech.png", paths[1], REN_DIR / "03_HaLong_BeforeAfter.png")


def polish_container_port():
    bl = OUT_BL / "ContainerPort_World060.blend"
    sh_bl = OUT_BL / "Shanghai_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(bl))
    sc = bpy.context.scene
    setup_fast_cycles(sc, samples=14, rx=960, ry=540, exp=0.30)
    replace_rain_and_hydrant(sc, [], cam_box_center=(0, -30, 14))

    # Replace damaged crane (which had spiky distorted boom) with clean intact STS crane tilted slightly
    intact_crane = next((o for o in bpy.data.objects if "MAR_12_port_crane_Intact" in o.name and o.location.x > 500), None)
    for ob in list(bpy.data.objects):
        if "MAR_13_port_crane_Damaged" in ob.name and ob.location.x < 500:
            if intact_crane:
                ob.data = intact_crane.data
                ob.rotation_euler = Euler((math.radians(4), 0, math.radians(-90)), "XYZ")

    # Append our detailed TS01 Hero Mech directly from Shanghai_World060.blend onto the Container Pier!
    mech_col = bpy.data.collections.new("Port_HeroMech")
    sc.collection.children.link(mech_col)
    with bpy.data.libraries.load(str(sh_bl), link=False) as (df, dt):
        dt.objects = [n for n in df.objects if any(k in n for k in ("TS01", "HeroMech", "Mech", "Titan", "Jaeger"))]
    appended = [o for o in dt.objects if o is not None]
    if appended:
        piv = bpy.data.objects.new("Port_HeroMech_Pivot", None)
        mech_col.objects.link(piv)
        for o in appended:
            mech_col.objects.link(o)
            if o.parent is None:
                o.parent = piv
        piv.location = (0.0, 2.0, 0.0)
        piv.rotation_euler = Euler((0, 0, math.radians(15)), "XYZ")

    for m in bpy.data.materials:
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
            m.cycles.emission_sampling = "NONE"

    cam = ensure_cam(sc, "CPCam")
    bpy.ops.wm.save_as_mainfile(filepath=str(bl))
    render_shot(sc, cam, REN_DIR / "CP060_02_StreetLevel.png",   ( -8, -76,  4.2), ( 2,   2, 14), 64)
    render_shot(sc, cam, REN_DIR / "CP060_03_RobotShoulder.png", (-14, -20, 23.0), (26,  18, 12), 62)
    render_shot(sc, cam, REN_DIR / "CP060_04_Night.png",         ( 14, -66,  8.5), (-2,  -4, 13), 62)
    render_shot(sc, cam, REN_DIR / "CP060_05_Rain.png",          (-20, -48,  5.5), ( 4,  -2, 13), 62)
    render_shot(sc, cam, REN_DIR / "CP060_07_CombatArea.png",    (-28, -56, 18.0), ( 4,  -2, 13), 60)

    paths = [REN_DIR / f"CP060_{t}.png" for t in ("01_Aerial", "02_StreetLevel", "03_RobotShoulder", "04_Night", "05_Rain", "06_Closeup", "07_CombatArea")]
    compose_7angles_sheet(paths, REN_DIR / "ContainerPort_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "art" / "world050" / "before" / "before_shanghai_cam3_boss.png", paths[1], REN_DIR / "ContainerPort_BeforeAfter.png")


if __name__ == "__main__":
    t0 = time.time()
    polish_shanghai()
    polish_newyork()
    polish_halong()
    polish_container_port()
    print(f"W060_POLISH_COMPLETE in {time.time()-t0:.1f}s", flush=True)
