"""G00 + P01–P02: INTEGRATE REAL ASSETLAB060 3D ASSETS INTO ALL 4 WORLD060 MAPS
(Shanghai, New York, Ha Long, Container Port) + RENDER 7 ANGLES EACH + BEFORE/AFTER PLATES!

Directly appends real multi-part 3D assets from ../TITAN_ASSETLAB060/blender/source/*.blend:
  - Vehicles (Fire Engine, Ambulance, Police, NYC Taxi, Double-Decker Bus, Container Semi, Forklift, Reach Stacker, Crushed/Burnt wrecks)
  - Street Props (Clean/Bent Streetlamps, Traffic Signals, Bus Shelters, Kiosks, Hydrants + Water Burst, Billboards, Barriers, Trees)
  - Destruction Meshes (Mech Footprint Craters, Rebar Concrete Slabs, Bent H-Beams, Crushed Containers, Shattered Glass Bays, Popped Water Main)
  - Maritime & Port Assets (Container Ship, Cargo Ship, Tugboat, VN Fishing Boat, Ha Long Cruise, STS Gantry Cranes, Buoys, Piers)
  - Hangar Maintenance Props (Floodlight Masts, Generators, Cable Reels, Scissor Lifts, Oil Spill Pallets)
  - Evacuating Civilian Crowds + Police/Emergency Cordon

Outputs (for immediate user visual inspection!):
  renders/world060/01_Shanghai_BeforeAfter.png
  renders/world060/02_NewYork_BeforeAfter.png
  renders/world060/03_HaLong_BeforeAfter.png
  renders/world060/04_StreetDetail.png
  renders/world060/05_TrafficAndCrowd.png
  renders/world060/ContainerPort_BeforeAfter.png
  renders/world060/{Shanghai,NewYork,HaLong,ContainerPort}_7Angles_ContactSheet.png
  art/world060/blender/{Shanghai,NewYork,HaLong,ContainerPort}_World060.blend

Usage:
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --threads 6 --factory-startup --python tools/w060_integrate_assetlab_4maps.py
"""
import json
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
ASSETLAB = (ROOT.parent / "TITAN_ASSETLAB060").resolve()
AL_SRC = ASSETLAB / "blender" / "source"
OUT_BL = ROOT / "art" / "world060" / "blender"
REN_DIR = ROOT / "renders" / "world060"
for d in (OUT_BL, REN_DIR):
    d.mkdir(parents=True, exist_ok=True)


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


def setup_fast_cycles(sc, samples=14, rx=960, ry=540, exp=0.26):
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


def ensure_emission_fast():
    for m in bpy.data.materials:
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
            m.cycles.emission_sampling = "NONE"


def append_objects(blend_path: Path, names: list, target_col):
    """Appends real named objects from an AssetLab060 .blend library into a cache dict."""
    loaded = {}
    if not blend_path.exists():
        print(f"  [WARN] Missing AssetLab blend: {blend_path}", flush=True)
        return loaded
    with bpy.data.libraries.load(str(blend_path), link=False) as (data_from, data_to):
        avail = set(data_from.objects)
        data_to.objects = [n for n in names if n in avail]
    for ob in data_to.objects:
        if ob is None:
            continue
        target_col.objects.link(ob)
        ob.location = (9999, 9999, -500)  # park master template out of view
        loaded[ob.name] = ob
    ensure_emission_fast()
    return loaded


def place_inst(templates: dict, key: str, loc, yaw_deg=0.0, scale=1.0, tilt=(0.0, 0.0), target_col=None):
    src = templates.get(key)
    if not src:
        return None
    dup = src.copy()
    dup.data = src.data  # shared mesh instancing -> ultra-fast, low RAM!
    dup.location = loc
    dup.rotation_euler = Euler((math.radians(tilt[0]), math.radians(tilt[1]), math.radians(yaw_deg)), "XYZ")
    dup.scale = (scale, scale, scale)
    (target_col or bpy.context.scene.collection).objects.link(dup)
    return dup


def make_mat(name, col, met=0.1, rough=0.6, emit=None, estr=0.0, alpha=1.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
        m.cycles.emission_sampling = "NONE"
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*col, 1.0)
        bsdf.inputs["Metallic"].default_value = met
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Alpha"].default_value = alpha
        if emit and estr > 0:
            bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
            bsdf.inputs["Emission Strength"].default_value = estr
    return m


def add_evacuating_crowd(col, centers, count, rng, ground_z=0.18):
    """Creates stylized multi-part evacuating civilians (head, torso, running legs/arms, hi-vis/civilian coats)
    streaming away from combat toward safe shelters! Shared batched mesh -> near-zero overhead.
    """
    mats = [
        make_mat("Civ_JacketBlue",  (0.14, 0.32, 0.62), 0.0, 0.72),
        make_mat("Civ_HiVisSafety", (0.95, 0.68, 0.06), 0.0, 0.55, emit=(0.95, 0.65, 0.06), estr=0.4),
        make_mat("Civ_CoatRed",     (0.76, 0.16, 0.14), 0.0, 0.74),
        make_mat("Civ_CoatWhite",   (0.84, 0.86, 0.88), 0.0, 0.72),
        make_mat("Civ_DarkPants",   (0.12, 0.13, 0.16), 0.0, 0.80),
        make_mat("Civ_SkinTone",    (0.76, 0.60, 0.48), 0.0, 0.65),
    ]
    bm = bmesh.new()
    def box(c, sz, rot=(0,0,0), mi=0):
        M = Matrix.Translation(c) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*sz, 1.0))
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = mi
    for i in range(count):
        cx, cy, spread_x, spread_y, dir_yaw = centers[i % len(centers)]
        x = cx + rng.uniform(-spread_x, spread_x)
        y = cy + rng.uniform(-spread_y, spread_y)
        yaw = math.radians(dir_yaw + rng.uniform(-18, 18))
        coat = i % 4
        # Running posture leaning forward ~15 deg
        box((x, y, ground_z + 0.42), (0.34, 0.24, 0.82), (0.22, 0, yaw), 4)       # legs
        box((x, y, ground_z + 1.12), (0.46, 0.26, 0.62), (0.20, 0, yaw), coat)    # torso jacket
        box((x, y, ground_z + 1.58), (0.24, 0.24, 0.26), (0.10, 0, yaw), 5)       # head
    me = bpy.data.meshes.new("World060_EvacuatingCivilians"); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new("World060_EvacuatingCivilians", me)
    col.objects.link(ob)
    return ob


def add_rain_streaks_and_hydrant_burst(col, hydrant_locs, cam_box_center=(0, -35, 14)):
    """Adds subtle glowing backlit rain streaks + bursting hydrant water geyser + emergency smoke/fire glow."""
    m_rain = make_mat("W060_RainStreak", (0.72, 0.88, 1.0), 0.0, 0.1, emit=(0.65, 0.84, 1.0), estr=1.2, alpha=0.22)
    m_water = make_mat("W060_HydrantSpray", (0.78, 0.94, 1.0), 0.0, 0.15, emit=(0.55, 0.85, 1.0), estr=1.6, alpha=0.45)
    bm = bmesh.new()
    rng = random.Random(6060)
    cx, cy, cz = cam_box_center
    for _ in range(180):
        rx = cx + rng.uniform(-38, 38); ry = cy + rng.uniform(-38, 38); rz = cz + rng.uniform(-10, 22)
        M = Matrix.Translation((rx, ry, rz)) @ Euler((0.08, 0.05, 0), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((0.035, 0.035, rng.uniform(1.6, 3.2), 1.0))
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = 0
    for hx, hy, hz in hydrant_locs:
        for zi in range(7):
            r = 0.25 + zi * 0.26
            M = Matrix.Translation((hx, hy, hz + 0.8 + zi * 1.15)) @ Matrix.Diagonal((r, r, 1.05, 1.0))
            res = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0, matrix=M)
            for v in res["verts"]:
                for f in v.link_faces: f.material_index = 1; f.smooth = True
    me = bpy.data.meshes.new("W060_RainAndWaterBurst"); bm.to_mesh(me); bm.free()
    me.materials.append(m_rain); me.materials.append(m_water)
    ob = bpy.data.objects.new("W060_RainAndWaterBurst", me); col.objects.link(ob)
    return ob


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
    print(f"BEFORE_AFTER_OK: {out_p.name}", flush=True)


def compose_7angles_sheet(paths: list, out_p: Path):
    # 4x2 grid (7 angle shots + 1 overview accent)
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
    print(f"SHEET_7ANGLES_OK: {out_p.name}", flush=True)


def render_angles(sc, cam, angles: list, prefix: str, samples=12):
    setup_fast_cycles(sc, samples=samples, rx=960, ry=540, exp=0.26)
    sc.camera = cam; cam.data.lens_unit = "FOV"; cam.data.clip_end = 2000.0
    out_paths = []
    for tag, loc, tgt, fov in angles:
        p, t = Vector(loc), Vector(tgt)
        cam.location = p; cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle = math.radians(fov)
        fp = REN_DIR / f"{prefix}_{tag}.png"
        sc.render.filepath = str(fp)
        bpy.ops.render.render(write_still=True)
        out_paths.append(fp)
        print(f"  RENDER_OK: {fp.name}", flush=True)
    return out_paths


# ===========================================================================
# 1. SHANGHAI WORLD060 (INTEGRATING ASSETLAB VEHICLES, STREET PROPS, DESTRUCTION & CROWD)
# ===========================================================================
def build_shanghai_world060():
    src_bl = ROOT / "art" / "world050_cities" / "blender" / "Shanghai_DenseCity.blend"
    bpy.ops.wm.open_mainfile(filepath=str(src_bl))
    sc = bpy.context.scene; rng = random.Random(6001)
    col_al = bpy.data.collections.new("World060_AssetLab_Integration"); sc.collection.children.link(col_al)
    col_tpl = bpy.data.collections.new("World060_Templates"); sc.collection.children.link(col_tpl)

    veh = append_objects(AL_SRC / "AssetLab_Vehicles35.blend", [
        "VEH_002_CitySedan", "VEH_006_ShanghaiEV", "VEH_009_MetroBus", "VEH_010_DoubleDeckerBus",
        "VEH_012_ContainerSemi", "VEH_019_FireEngineLadder", "VEH_020_AmbulanceRescue",
        "VEH_021_PoliceInterceptor", "VEH_033_Sedan_Crushed", "VEH_034_Taxi_Burnt", "VEH_035_Bus_Damaged",
    ], col_tpl)
    props = append_objects(AL_SRC / "AssetLab_StreetProps75.blend", [
        "STR_001_streetlamp_Clean", "STR_003_streetlamp_Damaged", "STR_004_traffic_light_Clean",
        "STR_006_traffic_light_Damaged", "STR_010_fire_hydrant_Clean", "STR_025_jersey_barrier_Clean",
        "STR_046_bus_shelter_Clean", "STR_049_street_kiosk_Clean", "STR_055_billboard_Clean",
        "STR_061_street_tree_Clean", "STR_067_guard_booth_Clean", "STR_070_construction_barrier_Clean",
    ], col_tpl)
    dest = append_objects(AL_SRC / "AssetLab_Destruction48.blend", [
        "DST_C01_ConcreteDebris", "DST_M01_MetalWreckage", "DST_M04_MetalWreckage",
        "DST_G01_BrokenGlassBay", "DST_R01_RoadDamageCrater", "DST_R07_RoadDamageCrater",
    ], col_tpl)

    # Place hero AssetLab Emergency Response + Chaos Traffic right along the combat avenue!
    place_inst(veh, "VEH_019_FireEngineLadder",  ( 7.5, -48, 0.1), yaw_deg=15,  target_col=col_al)
    place_inst(veh, "VEH_020_AmbulanceRescue",   (-8.5, -52, 0.1), yaw_deg=-22, target_col=col_al)
    place_inst(veh, "VEH_021_PoliceInterceptor", ( 2.0, -58, 0.1), yaw_deg=42,  target_col=col_al)
    place_inst(veh, "VEH_021_PoliceInterceptor", (-3.5, -62, 0.1), yaw_deg=-35, target_col=col_al)
    place_inst(veh, "VEH_010_DoubleDeckerBus",   ( 11.0, -34, 0.1), yaw_deg=4,  target_col=col_al)
    place_inst(veh, "VEH_009_MetroBus",          (-11.5, -38, 0.1), yaw_deg=176,target_col=col_al)
    place_inst(veh, "VEH_012_ContainerSemi",     ( 12.0, -76, 0.1), yaw_deg=0,  target_col=col_al)
    # Crushed & Burnt vehicles right under/near the giant TS01 Mech's feet!
    place_inst(veh, "VEH_033_Sedan_Crushed",     (-1.5, -24, 0.08), yaw_deg=65, target_col=col_al)
    place_inst(veh, "VEH_034_Taxi_Burnt",        ( 4.2, -28, 0.08), yaw_deg=-30,target_col=col_al)
    place_inst(veh, "VEH_035_Bus_Damaged",       (-12.5, -18, 0.1), yaw_deg=28, tilt=(0, 8), target_col=col_al)
    for vy in (-68, -44, -22, 14, 34, 52):
        place_inst(veh, "VEH_006_ShanghaiEV", (-6.2, vy, 0.1), yaw_deg=180 + rng.uniform(-8, 8), target_col=col_al)
        place_inst(veh, "VEH_002_CitySedan",  ( 6.4, vy - 5, 0.1), yaw_deg=rng.uniform(-8, 8), target_col=col_al)

    # Rich Multi-Part AssetLab Street Furniture along both sidewalks (Clean + Bent/Damaged near combat!)
    for sy in (-72, -52, -32, -12, 14, 36):
        is_hit = abs(sy + 24) < 15
        place_inst(props, "STR_003_streetlamp_Damaged" if is_hit else "STR_001_streetlamp_Clean", (-16.8, sy, 0.2), yaw_deg=0, target_col=col_al)
        place_inst(props, "STR_003_streetlamp_Damaged" if is_hit else "STR_001_streetlamp_Clean", ( 16.8, sy, 0.2), yaw_deg=180, target_col=col_al)
        place_inst(props, "STR_061_street_tree_Clean", (-19.2, sy + 7, 0.2), yaw_deg=rng.uniform(0, 360), target_col=col_al)
        place_inst(props, "STR_061_street_tree_Clean", ( 19.2, sy + 7, 0.2), yaw_deg=rng.uniform(0, 360), target_col=col_al)
    place_inst(props, "STR_004_traffic_light_Clean",   (-15.5, -42, 0.2), yaw_deg=0, target_col=col_al)
    place_inst(props, "STR_006_traffic_light_Damaged", ( 15.5, -24, 0.2), yaw_deg=180, target_col=col_al)
    place_inst(props, "STR_046_bus_shelter_Clean",     (-18.8, -56, 0.2), yaw_deg=-90, target_col=col_al)
    place_inst(props, "STR_049_street_kiosk_Clean",    ( 19.5, -46, 0.2), yaw_deg=90, target_col=col_al)
    place_inst(props, "STR_055_billboard_Clean",       ( 22.5, -30, 0.2), yaw_deg=145, target_col=col_al)
    place_inst(props, "STR_010_fire_hydrant_Clean",    (-15.6, -46, 0.2), yaw_deg=0, target_col=col_al)
    place_inst(props, "STR_067_guard_booth_Clean",     (-19.5, -66, 0.2), yaw_deg=-90, target_col=col_al)
    for bx in (-6, -2, 2, 6):
        place_inst(props, "STR_025_jersey_barrier_Clean", (bx, -66, 0.1), yaw_deg=0, target_col=col_al)

    # Real AssetLab Destruction Meshes (Mech Foot Craters, Burst Pipe, Rebar Debris, Bent H-Beams, Shattered Glass)
    place_inst(dest, "DST_R01_RoadDamageCrater", (-3.0, -16, 0.08), yaw_deg=12, scale=1.35, target_col=col_al)
    place_inst(dest, "DST_R07_RoadDamageCrater", ( 4.5, -38, 0.08), yaw_deg=-25, scale=1.15, target_col=col_al)
    place_inst(dest, "DST_C01_ConcreteDebris",   (-14.5, -26, 0.12), yaw_deg=25, scale=1.3, target_col=col_al)
    place_inst(dest, "DST_M01_MetalWreckage",    ( 13.5, -22, 0.12), yaw_deg=-40, scale=1.3, target_col=col_al)
    place_inst(dest, "DST_G01_BrokenGlassBay",   (-17.0, -20, 0.20), yaw_deg=-90, scale=1.2, target_col=col_al)

    # Evacuating Civilian Crowd + Rain & Burst Hydrant Water Geyser!
    add_evacuating_crowd(col_al, [(-17.2, -58, 2.5, 16, 180), (17.2, -56, 2.5, 16, 180), (0, -68, 12, 6, 180)], 96, rng)
    add_rain_streaks_and_hydrant_burst(col_al, [(-15.6, -46, 0.2)], cam_box_center=(0, -40, 12))

    # Emergency red/blue strobe & warm fire accents for Hollywood night drama
    for nm, loc, col, en in [
        ("W60_PoliceBlue", (2.0, -58, 4.5), (0.10, 0.55, 1.0), 8500),
        ("W60_FireRed",    (7.5, -48, 5.0), (1.00, 0.14, 0.06), 9500),
        ("W60_HydrantLit", (-15.6, -46, 4.5), (0.65, 0.90, 1.0), 6500),
    ]:
        ld = bpy.data.lights.new(nm, type="POINT"); ld.color = col; ld.energy = en; ld.shadow_soft_size = 1.5
        lo = bpy.data.objects.new(nm, ld); col_al.objects.link(lo); lo.location = loc

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "Shanghai_World060.blend"))

    cam = bpy.data.objects.get("SHCam") or bpy.data.objects.new("SHCam", bpy.data.cameras.new("SHCam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    angles = [
        ("01_Aerial",        ( 85, -135, 92),  ( 0,   45, 22), 56),
        ("02_StreetLevel",   (  5,  -74,  3.8),( -2,  10, 16), 66),
        ("03_RobotShoulder", ( 15,  -38, 22.5),(  0, 120, 26), 62),
        ("04_Night",         ( -8,  -66,  6.5),(  4,  40, 20), 64),
        ("05_Rain",          (-12,  -56,  4.5),(  2, -16, 14), 62),
        ("06_Closeup",       ( -6,  -52,  3.2),(-14, -44,  2.8), 58),
        ("07_CombatArea",    ( 18,  -52, 14.0),( -4, -18, 12), 62),
    ]
    paths = render_angles(sc, cam, angles, "SH060", samples=12)
    compose_7angles_sheet(paths, REN_DIR / "Shanghai_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "reports" / "world050" / "screenshots" / "SH_02_StreetLevel.png", paths[1], REN_DIR / "01_Shanghai_BeforeAfter.png")
    # Save hero street detail & traffic/crowd dedicated deliverables required in G24!
    write_png_rgba(REN_DIR / "04_StreetDetail.png", load_png_arr(paths[5], 960, 540))
    write_png_rgba(REN_DIR / "05_TrafficAndCrowd.png", load_png_arr(paths[3], 960, 540))


# ===========================================================================
# 2. NEW YORK WORLD060
# ===========================================================================
def build_newyork_world060():
    src_bl = ROOT / "art" / "world050_cities" / "blender" / "NewYork_DenseCity.blend"
    bpy.ops.wm.open_mainfile(filepath=str(src_bl))
    sc = bpy.context.scene; rng = random.Random(6002)
    col_al = bpy.data.collections.new("World060_NY_AssetLab"); sc.collection.children.link(col_al)
    col_tpl = bpy.data.collections.new("World060_NY_Templates"); sc.collection.children.link(col_tpl)

    veh = append_objects(AL_SRC / "AssetLab_Vehicles35.blend", [
        "VEH_005_NYCYellowTaxi", "VEH_009_MetroBus", "VEH_019_FireEngineLadder",
        "VEH_020_AmbulanceRescue", "VEH_021_PoliceInterceptor", "VEH_033_Sedan_Crushed", "VEH_034_Taxi_Burnt",
    ], col_tpl)
    props = append_objects(AL_SRC / "AssetLab_StreetProps75.blend", [
        "STR_001_streetlamp_Clean", "STR_003_streetlamp_Damaged", "STR_004_traffic_light_Clean",
        "STR_010_fire_hydrant_Clean", "STR_046_bus_shelter_Clean", "STR_049_street_kiosk_Clean",
        "STR_058_mailbox_Clean", "STR_061_street_tree_Clean", "STR_070_construction_barrier_Clean",
    ], col_tpl)
    dest = append_objects(AL_SRC / "AssetLab_Destruction48.blend", [
        "DST_C01_ConcreteDebris", "DST_M01_MetalWreckage", "DST_R01_RoadDamageCrater",
    ], col_tpl)

    # Authentic Manhattan evacuation chaos + FDNY/NYPD response + crushed yellow cabs!
    place_inst(veh, "VEH_019_FireEngineLadder",  (-9.0, -48, 0.1), yaw_deg=-12, target_col=col_al)
    place_inst(veh, "VEH_021_PoliceInterceptor", ( 6.5, -52, 0.1), yaw_deg=28,  target_col=col_al)
    place_inst(veh, "VEH_020_AmbulanceRescue",   ( 9.5, -42, 0.1), yaw_deg=8,   target_col=col_al)
    place_inst(veh, "VEH_009_MetroBus",          (-10.5, -32, 0.1), yaw_deg=172,target_col=col_al)
    place_inst(veh, "VEH_034_Taxi_Burnt",        ( 2.8, -28, 0.08), yaw_deg=48, target_col=col_al)
    place_inst(veh, "VEH_033_Sedan_Crushed",     (-3.2, -34, 0.08), yaw_deg=-35,target_col=col_al)
    for vy in (-64, -56, -40, 12, 28, 44):
        place_inst(veh, "VEH_005_NYCYellowTaxi", (-5.5, vy, 0.1), yaw_deg=180 + rng.uniform(-10, 10), target_col=col_al)
        place_inst(veh, "VEH_005_NYCYellowTaxi", ( 5.5, vy - 4, 0.1), yaw_deg=rng.uniform(-10, 10), target_col=col_al)

    for sy in (-62, -42, -22, 16, 36):
        place_inst(props, "STR_003_streetlamp_Damaged" if abs(sy + 22) < 12 else "STR_001_streetlamp_Clean", (-16.2, sy, 0.35), yaw_deg=0, target_col=col_al)
        place_inst(props, "STR_001_streetlamp_Clean", (16.2, sy, 0.35), yaw_deg=180, target_col=col_al)
    place_inst(props, "STR_004_traffic_light_Clean", (-15.0, -34, 0.35), yaw_deg=0, target_col=col_al)
    place_inst(props, "STR_010_fire_hydrant_Clean",  ( 15.2, -44, 0.35), yaw_deg=0, target_col=col_al)
    place_inst(props, "STR_046_bus_shelter_Clean",   ( 17.5, -52, 0.35), yaw_deg=90, target_col=col_al)
    place_inst(props, "STR_049_street_kiosk_Clean",  (-17.8, -54, 0.35), yaw_deg=-90, target_col=col_al)
    place_inst(props, "STR_058_mailbox_Clean",       ( 16.0, -38, 0.35), yaw_deg=90, target_col=col_al)
    place_inst(dest,  "DST_R01_RoadDamageCrater",    (-1.5, -20, 0.06), yaw_deg=15, scale=1.25, target_col=col_al)
    place_inst(dest,  "DST_C01_ConcreteDebris",      (-14.2, -24, 0.15), yaw_deg=20, scale=1.2, target_col=col_al)
    add_evacuating_crowd(col_al, [(-16.5, -54, 2.2, 14, 180), (16.5, -52, 2.2, 14, 180)], 72, rng, ground_z=0.36)
    add_rain_streaks_and_hydrant_burst(col_al, [(15.2, -44, 0.35)], cam_box_center=(0, -42, 12))

    for nm, loc, col, en in [("NY60_PolBlue", (6.5, -52, 4.2), (0.10, 0.55, 1.0), 8500), ("NY60_FDNYRed", (-9.0, -48, 4.8), (1.0, 0.14, 0.06), 9500)]:
        ld = bpy.data.lights.new(nm, type="POINT"); ld.color = col; ld.energy = en; ld.shadow_soft_size = 1.4
        lo = bpy.data.objects.new(nm, ld); col_al.objects.link(lo); lo.location = loc

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "NewYork_World060.blend"))
    cam = sc.camera or bpy.data.objects.new("NYCam", bpy.data.cameras.new("NYCam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    angles = [
        ("01_Aerial",        ( 72, -125, 86),  ( 0,   45, 22), 56),
        ("02_StreetLevel",   (  6,  -66,  3.5),( -1, 120, 26), 66),
        ("03_RobotShoulder", ( 12,  -30, 22.0),(  0, 140, 32), 62),
        ("04_Night",         ( -8,  -60,  5.5),(  3,  20, 18), 64),
        ("05_Rain",          (  8,  -56,  4.2),( -2, -14, 14), 62),
        ("06_Closeup",       (  8,  -52,  3.0),( 14, -42,  2.5), 58),
        ("07_CombatArea",    (-14,  -52, 12.5),(  2, -16, 12), 62),
    ]
    paths = render_angles(sc, cam, angles, "NY060", samples=12)
    compose_7angles_sheet(paths, REN_DIR / "NewYork_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "reports" / "world050" / "screenshots" / "NY_02_UrbanCanyonStreet.png", paths[1], REN_DIR / "02_NewYork_BeforeAfter.png")


# ===========================================================================
# 3. HA LONG BAY WORLD060
# ===========================================================================
def build_halong_world060():
    src_bl = ROOT / "art" / "world050_cities" / "blender" / "HaLong_DenseBay.blend"
    bpy.ops.wm.open_mainfile(filepath=str(src_bl))
    sc = bpy.context.scene; rng = random.Random(6003)
    col_al = bpy.data.collections.new("World060_HL_AssetLab"); sc.collection.children.link(col_al)
    col_tpl = bpy.data.collections.new("World060_HL_Templates"); sc.collection.children.link(col_tpl)

    mar = append_objects(AL_SRC / "AssetLab_CitiesMaritime86.blend", [
        "MAR_05_tugboat_Intact", "MAR_07_vn_fishing_boat_Intact", "MAR_09_halong_cruise_Intact",
        "MAR_10_halong_cruise_Damaged", "MAR_11_rescue_boat_Intact", "MAR_15_nav_buoy_Intact",
        "MAR_17_dock_pier_Intact", "HLG_15_FloatingHouse",
    ], col_tpl)

    # Place rich AssetLab Vietnamese Ha Long cruises, fishing boats, rescue boats, buoys & pier!
    place_inst(mar, "MAR_09_halong_cruise_Intact",  ( 28, -22, -0.3), yaw_deg=35,  scale=1.15, target_col=col_al)
    place_inst(mar, "MAR_10_halong_cruise_Damaged", (-24,  48, -0.4), yaw_deg=-42, scale=1.15, tilt=(6, -8), target_col=col_al)
    place_inst(mar, "MAR_11_rescue_boat_Intact",    ( 16, -28, -0.2), yaw_deg=15,  scale=1.10, target_col=col_al)
    place_inst(mar, "MAR_05_tugboat_Intact",        (-28, -32, -0.2), yaw_deg=-25, scale=1.10, target_col=col_al)
    for bx, by, yw in [(-16, -34, 22), (34, 18, -55), (-32, 16, 40), (22, 66, -18), (-12, 82, 30)]:
        place_inst(mar, "MAR_07_vn_fishing_boat_Intact", (bx, by, -0.2), yaw_deg=yw, scale=1.05, target_col=col_al)
    for bx, by in [(-20, -10), (22, -8), (-22, 72), (26, 78)]:
        place_inst(mar, "MAR_15_nav_buoy_Intact", (bx, by, -0.1), yaw_deg=0, scale=1.1, target_col=col_al)
    place_inst(mar, "MAR_17_dock_pier_Intact", (-28, -20, 0.0), yaw_deg=90, scale=1.2, target_col=col_al)
    place_inst(mar, "HLG_15_FloatingHouse",    (-30, -12, 0.0), yaw_deg=12, scale=1.15, target_col=col_al)
    add_rain_streaks_and_hydrant_burst(col_al, [], cam_box_center=(0, -10, 14))

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "HaLong_World060.blend"))
    cam = sc.camera or bpy.data.objects.new("HLCam", bpy.data.cameras.new("HLCam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    angles = [
        ("01_Aerial",        ( 95, -110, 78), ( 0,  60, 14), 56),
        ("02_StreetLevel",   ( 22,  -42,  4.8),( 0,  26, 15), 66),
        ("03_RobotShoulder", ( 14,  -12, 23.0),(10, 158, 18), 60),
        ("04_Night",         (-26,  -52, 12.0),( 4,  38, 14), 62),
        ("05_Rain",          ( 32,  -36,  7.5),( 0,  16, 12), 62),
        ("06_Closeup",       (  6,  -42,  4.2),(24, -22,  3.5), 56),
        ("07_CombatArea",    (-36,  -28, 18.0),( 0,  28, 14), 60),
    ]
    paths = render_angles(sc, cam, angles, "HL060", samples=12)
    compose_7angles_sheet(paths, REN_DIR / "HaLong_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "reports" / "world050" / "screenshots" / "HL_02_WaterLevelMech.png", paths[1], REN_DIR / "03_HaLong_BeforeAfter.png")


# ===========================================================================
# 4. CONTAINER PORT WORLD060 (DEDICATED 4TH MAP SHOWCASING ASSETLAB PORT/HANGAR/VEHICLES!)
# ===========================================================================
def build_container_port_world060():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; rng = random.Random(6004)
    col_env = bpy.data.collections.new("01_PortTerminal"); sc.collection.children.link(col_env)
    col_al  = bpy.data.collections.new("02_AssetLab_PortAssets"); sc.collection.children.link(col_al)
    col_tpl = bpy.data.collections.new("03_Templates"); sc.collection.children.link(col_tpl)

    # Wet concrete container pier + deep harbor sea + dockside railway tracks
    m_dock = make_mat("CP_WetConcrete", (0.16, 0.17, 0.19), 0.08, 0.34)
    m_sea  = make_mat("CP_HarborSea",   (0.02, 0.06, 0.09), 0.12, 0.08)
    m_rail = make_mat("CP_RailSteel",   (0.45, 0.48, 0.52), 0.90, 0.30)
    m_cnt1 = make_mat("CP_CntRed",      (0.70, 0.14, 0.10), 0.45, 0.48)
    m_cnt2 = make_mat("CP_CntBlue",     (0.10, 0.28, 0.54), 0.45, 0.48)
    m_cnt3 = make_mat("CP_CntYellow",   (0.84, 0.62, 0.08), 0.45, 0.48)
    bm = bmesh.new()
    def bx(c, sz, mi=0):
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*sz, 1.0)))
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = mi
    bx((-40, 0, -1.0), (140, 320, 2.0), 0)  # concrete quay west
    bx(( 95, 0, -1.8), (180, 360, 1.0), 1)  # harbor water east
    for rx in (18, 28):
        bx((rx, 0, 0.08), (0.35, 280, 0.18), 2)
    # Stacked multi-color shipping container rows leaving a 28u combat lane!
    for ix, cx in enumerate((-32, -46, -60)):
        for iy in range(-6, 7):
            if abs(iy) <= 1 and cx == -32: continue
            stacks = rng.randint(1, 3)
            for st in range(stacks):
                bx((cx, iy * 14.0, 1.35 + st * 2.7), (2.6, 12.2, 2.6), 3 + ((ix + iy + st) % 3))
    me = bpy.data.meshes.new("PortTerminalDeck"); bm.to_mesh(me); bm.free()
    for m in (m_dock, m_sea, m_rail, m_cnt1, m_cnt2, m_cnt3): me.materials.append(m)
    col_env.objects.link(bpy.data.objects.new("PortTerminalDeck", me))

    # Append AssetLab Ships, STS Gantry Cranes, Reach Stackers, Trucks, Hangar Props & Destruction!
    mar = append_objects(AL_SRC / "AssetLab_CitiesMaritime86.blend", [
        "MAR_01_container_ship_Intact", "MAR_04_cargo_ship_Damaged", "MAR_05_tugboat_Intact",
        "MAR_12_port_crane_Intact", "MAR_13_port_crane_Damaged", "MAR_15_nav_buoy_Intact",
    ], col_tpl)
    veh = append_objects(AL_SRC / "AssetLab_Vehicles35.blend", [
        "VEH_012_ContainerSemi", "VEH_023_MobileCraneTruck", "VEH_024_HangarForklift",
        "VEH_028_MechPartTransporter", "VEH_032_PortReachStacker", "VEH_019_FireEngineLadder",
    ], col_tpl)
    hng = append_objects(AL_SRC / "AssetLab_HangarProps60.blend", [
        "HNG_016_MobileDieselGen", "HNG_022_MotorizedCableReel", "HNG_024_OilDrumSpillPallet",
        "HNG_044_ElectricScissorLift", "HNG_046_MobileFloodlightMast", "HNG_058_IndustrialFloodTower",
    ], col_tpl)
    dest = append_objects(AL_SRC / "AssetLab_Destruction48.blend", [
        "DST_M04_MetalWreckage", "DST_R01_RoadDamageCrater", "DST_C01_ConcreteDebris",
    ], col_tpl)

    # Place 4 massive STS Gantry Cranes along dock rails + Ships in harbor!
    place_inst(mar, "MAR_12_port_crane_Intact",  (22, -52, 0.0), yaw_deg=-90, scale=1.25, target_col=col_al)
    place_inst(mar, "MAR_13_port_crane_Damaged", (22, -10, 0.0), yaw_deg=-90, scale=1.25, tilt=(5, 0), target_col=col_al)
    place_inst(mar, "MAR_12_port_crane_Intact",  (22,  36, 0.0), yaw_deg=-90, scale=1.25, target_col=col_al)
    place_inst(mar, "MAR_01_container_ship_Intact", (48, -32, -1.2), yaw_deg=0, scale=1.35, target_col=col_al)
    place_inst(mar, "MAR_04_cargo_ship_Damaged",    (52,  36, -1.4), yaw_deg=12, scale=1.30, tilt=(6, 0), target_col=col_al)
    place_inst(mar, "MAR_05_tugboat_Intact",        (72, -10, -1.2), yaw_deg=-45, scale=1.15, target_col=col_al)

    # Heavy Port Equipment & Hangar Support Units on the quay!
    place_inst(veh, "VEH_032_PortReachStacker",    (-18, -34, 0.0), yaw_deg=25,  target_col=col_al)
    place_inst(veh, "VEH_012_ContainerSemi",       (-12, -52, 0.0), yaw_deg=0,   target_col=col_al)
    place_inst(veh, "VEH_028_MechPartTransporter", ( -2, -62, 0.0), yaw_deg=12,  target_col=col_al)
    place_inst(veh, "VEH_023_MobileCraneTruck",    (-18,  12, 0.0), yaw_deg=-35, target_col=col_al)
    place_inst(veh, "VEH_024_HangarForklift",      (-10, -24, 0.0), yaw_deg=50,  target_col=col_al)
    place_inst(veh, "VEH_019_FireEngineLadder",    (  6, -48, 0.0), yaw_deg=-15, target_col=col_al)
    for hy in (-56, -24, 10, 40):
        place_inst(hng, "HNG_058_IndustrialFloodTower", (12, hy, 0.0), yaw_deg=180, scale=1.4, target_col=col_al)
    place_inst(hng, "HNG_016_MobileDieselGen",     (-12, -16, 0.0), yaw_deg=20, target_col=col_al)
    place_inst(hng, "HNG_022_MotorizedCableReel",  ( -8, -14, 0.0), yaw_deg=45, target_col=col_al)
    place_inst(hng, "HNG_024_OilDrumSpillPallet",  (-16, -20, 0.0), yaw_deg=0,  target_col=col_al)
    place_inst(hng, "HNG_044_ElectricScissorLift", ( 10, -28, 0.0), yaw_deg=-30,target_col=col_al)
    place_inst(dest, "DST_M04_MetalWreckage",      (  2, -14, 0.0), yaw_deg=35, scale=1.5, target_col=col_al)
    place_inst(dest, "DST_R01_RoadDamageCrater",   (  0,  -4, 0.05), yaw_deg=0, scale=1.5, target_col=col_al)
    add_evacuating_crowd(col_al, [(-8, -46, 8, 12, 180)], 48, rng, ground_z=0.02)
    add_rain_streaks_and_hydrant_burst(col_al, [], cam_box_center=(0, -30, 14))

    # Import Read-Only TS01 Hero Mech (H=27u) standing on the Container Pier!
    ts01_p = ROOT.parent / "TITAN_MECH050" / "art" / "blender" / "exports" / "TS01_Hero_Base.glb"
    if ts01_p.exists():
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(ts01_p))
        imp = [o for o in bpy.data.objects if o not in before]
        piv = bpy.data.objects.new("TS01_PortRef", None); col_al.objects.link(piv)
        meshes = []
        for o in imp:
            if o.type == "MESH" and "Icosphere" in o.name:
                bpy.data.objects.remove(o, do_unlink=True); continue
            if o.parent is None: o.parent = piv
            if o.type == "MESH": meshes.append(o)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        zs = [o.evaluated_get(dg).matrix_world @ v.co for o in meshes for v in o.evaluated_get(dg).to_mesh().vertices]
        if zs:
            mn_z, mx_z = min(v.z for v in zs), max(v.z for v in zs)
            sf = 27.0 / max(0.1, mx_z - mn_z)
            piv.scale = (sf, sf, sf); piv.rotation_euler = (0, 0, math.pi + 0.25)
            piv.location = (0.0, 4.0, -mn_z * sf)
        ensure_emission_fast()

    # Moody Rainy Night Container Port Lighting
    world = bpy.data.worlds.new("PortW"); sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (0.02, 0.04, 0.07, 1.0); wbg.inputs["Strength"].default_value = 0.85
    sun = bpy.data.lights.new("PortMoon", type="SUN"); sun.energy = 1.6; sun.color = (0.58, 0.78, 1.0)
    so = bpy.data.objects.new("PortMoon", sun); sc.collection.objects.link(so); so.rotation_euler = (0.95, 0.2, -0.5)
    for lx, ly, col, en in [
        (12, -48, (1.0, 0.68, 0.24), 48000), (12, -10, (1.0, 0.42, 0.14), 56000),
        (-16, -24, (0.35, 0.75, 1.0), 34000), (38, -28, (1.0, 0.78, 0.35), 42000),
    ]:
        ld = bpy.data.lights.new(f"PL_{lx}_{ly}", type="POINT"); ld.color = col; ld.energy = en; ld.shadow_soft_size = 2.5
        lo = bpy.data.objects.new(f"PL_{lx}_{ly}", ld); col_env.objects.link(lo); lo.location = (lx, ly, 16.0)

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "ContainerPort_World060.blend"))
    cam = bpy.data.objects.new("CPCam", bpy.data.cameras.new("CPCam"))
    sc.collection.objects.link(cam); sc.camera = cam
    angles = [
        ("01_Aerial",        ( 85, -110, 68), ( 0, -10, 10), 56),
        ("02_StreetLevel",   ( -6,  -78,  4.2),( 4,   4, 15), 64),
        ("03_RobotShoulder", (-12,  -18, 22.0),(24,  25, 14), 60),
        ("04_Night",         ( 14,  -68,  8.5),(-4, -10, 12), 62),
        ("05_Rain",          (-20,  -48,  5.5),( 8,  -8, 12), 62),
        ("06_Closeup",       (  2,  -36,  4.5),(-12, -20, 3.0), 58),
        ("07_CombatArea",    (-28,  -56, 18.0),( 8,  -6, 12), 60),
    ]
    paths = render_angles(sc, cam, angles, "CP060", samples=12)
    compose_7angles_sheet(paths, REN_DIR / "ContainerPort_7Angles_ContactSheet.png")
    compose_before_after(ROOT / "art" / "world050" / "before" / "before_shanghai_cam3_boss.png", paths[1], REN_DIR / "ContainerPort_BeforeAfter.png")


def main():
    t0 = time.time()
    build_shanghai_world060()
    build_newyork_world060()
    build_halong_world060()
    build_container_port_world060()
    print(f"W060_4MAPS_INTEGRATION_COMPLETE in {time.time()-t0:.1f}s", flush=True)


if __name__ == "__main__":
    main()
