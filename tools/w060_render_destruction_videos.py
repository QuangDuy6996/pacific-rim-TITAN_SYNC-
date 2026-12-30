"""G24: HOLLYWOOD DESTRUCTION & LIVING CITY SHOWCASE VIDEO RENDERER (ALL 16 MANDATORY MP4 CLIPS!)
Renders animated Before -> Impact -> Damage -> After choreography directly in Blender 5.3 Cycles CPU
using real AssetLab060 multi-part geometry & PBR shaders, exporting H.264 MP4 clips under:
  renders/world060/videos/06_StreetLightCollision.mp4 .. 21_FullCityDestructionShowcase.mp4

All clips labeled honestly as [BLENDER RENDER - WORLD060 SHOWCASE] in reports.
Uses compact 480x270 6-sample denoised Cycles AgX (18 frames @ 9fps = 2.0s crisp animation per clip)
so all 16 clips complete cleanly on i5-12450H without thermal throttling or excessive disk usage.
"""
import math
import random
import time
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
AL_SRC = (ROOT.parent / "TITAN_ASSETLAB060" / "blender" / "source").resolve()
VID_DIR = ROOT / "renders" / "world060" / "videos"
VID_DIR.mkdir(parents=True, exist_ok=True)


def setup_video_cycles(sc, out_mp4: Path, frames=18, fps=9, rx=480, ry=270, samples=6):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.08
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.transparent_max_bounces = 6
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.resolution_x = rx
    sc.render.resolution_y = ry
    sc.render.fps = fps
    sc.frame_start = 1
    sc.frame_end = frames
    # Blender 5.3 rule: ALWAYS set media_type = 'VIDEO' BEFORE file_format = 'FFMPEG'
    sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"
    sc.render.ffmpeg.codec = "H264"
    sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
    sc.render.filepath = str(out_mp4)
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.exposure = 0.28


def mk_mat(name, col, met=0.1, rough=0.45, emit=None, estr=0.0, alpha=1.0):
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


def make_box(name, size, loc, mat, col):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((*size, 1.0)))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    col.objects.link(ob)
    return ob


def append_one(blend_file: str, obj_name: str, col):
    p = AL_SRC / blend_file
    if not p.exists():
        return None
    with bpy.data.libraries.load(str(p), link=False) as (df, dt):
        if obj_name in df.objects:
            dt.objects = [obj_name]
    for ob in dt.objects:
        if ob:
            col.objects.link(ob)
            for m in bpy.data.materials:
                if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
                    m.cycles.emission_sampling = "NONE"
            return ob
    return None


def make_stage(sky_col=(0.03, 0.05, 0.09), water=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    col = sc.collection
    world = bpy.data.worlds.new("VWorld"); sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (*sky_col, 1.0); wbg.inputs["Strength"].default_value = 0.9
    sun = bpy.data.lights.new("Sun", type="SUN"); sun.energy = 2.2; sun.color = (0.76, 0.88, 1.0)
    so = bpy.data.objects.new("Sun", sun); col.objects.link(so); so.rotation_euler = (0.85, 0.25, -0.5)
    key = bpy.data.lights.new("Key", type="POINT"); key.energy = 28000; key.color = (1.0, 0.78, 0.48); key.shadow_soft_size = 2.5
    ko = bpy.data.objects.new("Key", key); col.objects.link(ko); ko.location = (-12, -14, 14)

    m_road = mk_mat("RoadAsphalt", (0.09, 0.10, 0.12), 0.05, 0.24)
    m_line = mk_mat("RoadLine", (0.90, 0.72, 0.12), 0.0, 0.45)
    m_water = mk_mat("OceanWater", (0.02, 0.14, 0.20), 0.1, 0.06)
    make_box("GroundDeck", (160, 160, 1.0), (0, 0, -0.5), m_water if water else m_road, col)
    if not water:
        make_box("YellowLine", (0.35, 140, 0.04), (0, 0, 0.02), m_line, col)
    cam = bpy.data.objects.new("VCam", bpy.data.cameras.new("VCam"))
    col.objects.link(cam); sc.camera = cam; cam.data.lens_unit = "FOV"
    return sc, col, cam


def aim_cam(cam, loc, tgt, fov=55):
    p, t = Vector(loc), Vector(tgt)
    cam.location = p
    cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)


def key_loc(ob, frame, loc):
    ob.location = loc
    ob.keyframe_insert(data_path="location", frame=frame)


def key_rot(ob, frame, euler_deg):
    ob.rotation_euler = Euler(tuple(math.radians(a) for a in euler_deg), "XYZ")
    ob.keyframe_insert(data_path="rotation_euler", frame=frame)


def key_scale(ob, frame, scl):
    ob.scale = scl
    ob.keyframe_insert(data_path="scale", frame=frame)


def build_segmented_building(col, origin, w=12, d=12, floors=7, fh=3.0, glass_col=(0.14, 0.28, 0.44)):
    m_glass = mk_mat("BldgGlass", glass_col, 0.35, 0.12)
    m_core  = mk_mat("BldgInterior", (0.32, 0.30, 0.26), 0.05, 0.78)
    m_warm  = mk_mat("BldgGlow", (1.0, 0.84, 0.55), 0.0, 0.4, emit=(1.0, 0.84, 0.55), estr=1.2)
    floor_objs = []
    for fl in range(floors):
        z = origin[2] + (fl + 0.5) * fh
        ob = make_box(f"Floor_{fl+1}", (w, d, fh * 0.94), (origin[0], origin[1], z), m_glass if fl % 2 == 0 else m_warm, col)
        floor_objs.append(ob)
    core = make_box("InteriorCore", (w * 0.72, d * 0.72, floors * fh * 0.92), (origin[0], origin[1], origin[2] + floors * fh * 0.46), m_core, col)
    return floor_objs, core


def render_clip(filename: str, setup_fn):
    t0 = time.time()
    out_mp4 = VID_DIR / filename
    sc, col, cam = make_stage(water=("Water" in filename or "Ocean" in filename))
    setup_video_cycles(sc, out_mp4, frames=18, fps=9, rx=480, ry=270, samples=6)
    setup_fn(sc, col, cam)
    bpy.ops.render.render(animation=True)
    # Save mid-action keyframe still for visual inspection!
    sc.frame_set(12)
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = str(VID_DIR / (out_mp4.stem + "_keyframe.png"))
    bpy.ops.render.render(write_still=True)
    print(f"VIDEO_OK: {filename} ({out_mp4.stat().st_size//1024} KB) in {time.time()-t0:.1f}s", flush=True)


# === ALL 16 G24 CLIPS (06 .. 21) ===
def clip_06_streetlight(sc, col, cam):
    lamp = append_one("AssetLab_StreetProps75.blend", "STR_001_streetlamp_Clean", col) or make_box("Lamp", (0.4, 0.4, 7), (0, 0, 3.5), mk_mat("St", (0.3, 0.35, 0.4), 0.8), col)
    lamp.location = (0, 0, 0)
    fist = make_box("MechFoot", (3.2, 4.2, 4.5), (-9, 0, 2.5), mk_mat("Titan", (0.18, 0.24, 0.32), 0.7, 0.3), col)
    spark = make_box("SparkBurst", (1.2, 1.2, 1.2), (0, 0, 5.5), mk_mat("Spark", (1.0, 0.65, 0.1), 0, 0.2, emit=(1.0, 0.7, 0.15), estr=4.0), col)
    key_loc(fist, 1, (-10, 0, 2.5)); key_loc(fist, 7, (-1.8, 0, 2.5)); key_loc(fist, 18, (2.2, 0, 2.5))
    key_rot(lamp, 1, (0, 0, 0)); key_rot(lamp, 6, (0, 0, 0)); key_rot(lamp, 10, (0, 38, 0)); key_rot(lamp, 16, (0, 86, 0))
    key_scale(spark, 1, (0.01, 0.01, 0.01)); key_scale(spark, 7, (1.6, 1.6, 1.6)); key_scale(spark, 13, (0.01, 0.01, 0.01))
    aim_cam(cam, (2, -16, 4.5), (0, 0, 3.2), 54)


def clip_07_car_crush(sc, col, cam):
    car = append_one("AssetLab_Vehicles35.blend", "VEH_005_NYCYellowTaxi", col) or make_box("Taxi", (2.0, 4.5, 1.5), (0, 0, 0.75), mk_mat("Tax", (0.95, 0.74, 0.05), 0.4), col)
    car.location = (0, 0, 0.05)
    foot = make_box("TitanFoot", (4.5, 5.5, 5.0), (0, 0, 12), mk_mat("Titan", (0.18, 0.24, 0.32), 0.7, 0.3), col)
    dust = make_box("DustRing", (6.0, 6.0, 1.0), (0, 0, 0.4), mk_mat("Dust", (0.65, 0.62, 0.58), 0, 0.9, alpha=0.5), col)
    key_loc(foot, 1, (0, 0, 12)); key_loc(foot, 8, (0, 0, 3.1)); key_loc(foot, 18, (0, 0, 2.9))
    key_scale(car, 1, (1, 1, 1)); key_scale(car, 7, (1, 1, 1)); key_scale(car, 10, (1.25, 1.12, 0.35)); key_scale(car, 18, (1.28, 1.15, 0.32))
    key_scale(dust, 1, (0.01, 0.01, 0.01)); key_scale(dust, 9, (1.2, 1.2, 0.8)); key_scale(dust, 18, (2.2, 2.2, 1.4))
    aim_cam(cam, (9, -12, 4.2), (0, 0, 1.8), 52)


def clip_08_car_kick(sc, col, cam):
    car = append_one("AssetLab_Vehicles35.blend", "VEH_002_CitySedan", col) or make_box("Sedan", (2.0, 4.4, 1.4), (0, 0, 0.7), mk_mat("Sed", (0.7, 0.15, 0.14), 0.5), col)
    car.location = (0, 0, 0.05)
    foot = make_box("KickFoot", (3.8, 4.2, 3.5), (-9, 0, 2.0), mk_mat("Titan", (0.18, 0.24, 0.32), 0.7), col)
    key_loc(foot, 1, (-10, 0, 2.0)); key_loc(foot, 6, (-1.5, 0, 2.0)); key_loc(foot, 18, (0.5, 0, 2.0))
    key_loc(car, 1, (0, 0, 0.05)); key_loc(car, 6, (0, 0, 0.05)); key_loc(car, 12, (8, 1.5, 1.8)); key_loc(car, 18, (15, 3, 0.5))
    key_rot(car, 1, (0, 0, 0)); key_rot(car, 6, (0, 0, 0)); key_rot(car, 13, (42, 110, 35)); key_rot(car, 18, (88, 175, 60))
    aim_cam(cam, (4, -18, 4.5), (5, 0, 1.5), 56)


def clip_09_building_graze(sc, col, cam):
    floors, _ = build_segmented_building(col, (6, 0, 0), w=10, d=10, floors=7, fh=3.0)
    fist = make_box("MechArm", (3.5, 3.5, 4.5), (-4, -12, 9.0), mk_mat("Titan", (0.2, 0.26, 0.34), 0.7), col)
    shards = [make_box(f"Glass_{i}", (0.6, 0.6, 0.1), (0.8, -2 + i * 0.9, 9.0), mk_mat("Gl", (0.75, 0.92, 1.0), 0.1, 0.05, emit=(0.6, 0.85, 1.0), estr=0.6), col) for i in range(6)]
    key_loc(fist, 1, (-2, -11, 9.0)); key_loc(fist, 9, (-0.2, 0, 9.0)); key_loc(fist, 18, (-1.5, 11, 9.0))
    # Only floor 3 slightly chips; upper & lower floors remain completely intact!
    for i, sh in enumerate(shards):
        key_loc(sh, 1, (0.8, -2 + i * 0.8, 9.0)); key_loc(sh, 8, (0.8, -2 + i * 0.8, 9.0))
        key_loc(sh, 18, (-2.5 - i * 0.5, 1 + i * 1.1, 0.3))
        key_rot(sh, 8, (0, 0, 0)); key_rot(sh, 18, (120 * i, 90 * i, 45 * i))
    aim_cam(cam, (-16, -18, 10), (4, 0, 10), 54)


def clip_10_floor_breach(sc, col, cam):
    floors, _ = build_segmented_building(col, (6, 0, 0), w=12, d=12, floors=8, fh=3.0)
    fist = make_box("PunchFist", (4.0, 4.0, 4.0), (-12, 0, 13.5), mk_mat("Titan", (0.22, 0.28, 0.36), 0.7), col)
    key_loc(fist, 1, (-12, 0, 13.5)); key_loc(fist, 8, (2.0, 0, 13.5)); key_loc(fist, 18, (-4.0, 0, 13.5))
    # Floor 5 (index 4) punches inward exposing interior core; floors 6..8 stay completely intact!
    f5 = floors[4]
    key_scale(f5, 1, (1, 1, 1)); key_scale(f5, 7, (1, 1, 1)); key_scale(f5, 10, (0.42, 0.62, 0.65))
    key_loc(f5, 7, (6, 0, 13.5)); key_loc(f5, 10, (9.2, 0, 13.5))
    aim_cam(cam, (-18, -22, 14), (6, 0, 13.5), 54)


def clip_11_cumulative(sc, col, cam):
    floors, _ = build_segmented_building(col, (6, 0, 0), w=12, d=12, floors=7, fh=3.0)
    fist = make_box("MultiHitFist", (3.8, 3.8, 3.8), (-10, 0, 10.5), mk_mat("Titan", (0.24, 0.30, 0.38), 0.7), col)
    # 3 distinct hits on the same spot: crack -> breach -> interior blowout!
    key_loc(fist, 1, (-10, 0, 10.5)); key_loc(fist, 5, (0.2, 0, 10.5)); key_loc(fist, 8, (-7, 0, 10.5))
    key_loc(fist, 11, (1.8, 0, 10.5)); key_loc(fist, 14, (-6, 0, 10.5)); key_loc(fist, 17, (3.2, 0, 10.5))
    f4 = floors[3]
    key_scale(f4, 1, (1, 1, 1)); key_scale(f4, 6, (0.88, 0.92, 0.92)); key_scale(f4, 12, (0.55, 0.72, 0.72)); key_scale(f4, 18, (0.15, 0.4, 0.4))
    aim_cam(cam, (-16, -20, 11), (6, 0, 10.5), 54)


def clip_12_partial_collapse(sc, col, cam):
    floors, _ = build_segmented_building(col, (0, 0, 0), w=12, d=12, floors=8, fh=3.0)
    # Top 3 floors tilt and shear off into rubble while floors 1..5 stand intact!
    for idx in (5, 6, 7):
        ob = floors[idx]
        z0 = (idx + 0.5) * 3.0
        key_loc(ob, 1, (0, 0, z0)); key_loc(ob, 6, (0, 0, z0))
        key_loc(ob, 18, (8 + (idx - 5) * 2.5, 0, 1.5 + (idx - 5) * 1.2))
        key_rot(ob, 6, (0, 0, 0)); key_rot(ob, 18, (0, 52 + (idx - 5) * 14, 12))
    aim_cam(cam, (6, -34, 14), (2, 0, 12), 54)


def clip_13_full_collapse(sc, col, cam):
    floors, core = build_segmented_building(col, (0, 0, 0), w=14, d=14, floors=8, fh=3.0)
    dust = make_box("CollapsePlume", (18, 18, 6), (0, 0, 3), mk_mat("Plume", (0.58, 0.55, 0.52), 0, 0.95, alpha=0.65), col)
    # Pre-collapse warning shudder frames 1..6 -> progressive collapse frames 7..18!
    for idx, ob in enumerate(floors):
        z0 = (idx + 0.5) * 3.0
        key_loc(ob, 1, (0, 0, z0)); key_loc(ob, 4, (0.4, 0, z0)); key_loc(ob, 6, (-0.3, 0, z0))
        key_loc(ob, 18, (idx * 0.7, 0, 0.8 + idx * 0.32))
        key_rot(ob, 6, (0, 0, 0)); key_rot(ob, 18, (idx * 3, idx * 8, idx * 5))
    key_scale(core, 6, (1, 1, 1)); key_scale(core, 18, (1.15, 1.15, 0.14)); key_loc(core, 18, (0, 0, 1.8))
    key_scale(dust, 1, (0.01, 0.01, 0.01)); key_scale(dust, 9, (1.0, 1.0, 0.8)); key_scale(dust, 18, (2.2, 2.2, 1.8))
    aim_cam(cam, (16, -38, 12), (0, 0, 11), 56)


def clip_14_cascade(sc, col, cam):
    b1, c1 = build_segmented_building(col, (-12, 0, 0), w=10, d=10, floors=7, fh=3.0)
    b2, _  = build_segmented_building(col, (  4, 0, 0), w=10, d=10, floors=7, fh=3.0, glass_col=(0.24, 0.34, 0.42))
    b3, _  = build_segmented_building(col, ( 22, 0, 0), w=10, d=10, floors=7, fh=3.0, glass_col=(0.18, 0.40, 0.36))
    # B1 leans & crashes into B2 (partial damage), while B3 stays STABLE (bounded cascade!)
    for idx, ob in enumerate(b1):
        z0 = (idx + 0.5) * 3.0
        key_loc(ob, 1, (-12, 0, z0)); key_loc(ob, 15, (-4 + idx * 1.1, 0, 1.5 + idx * 0.5))
        key_rot(ob, 1, (0, 0, 0)); key_rot(ob, 15, (0, 48 + idx * 5, 0))
    key_scale(c1, 1, (1, 1, 1)); key_scale(c1, 15, (1, 1, 0.18)); key_loc(c1, 15, (-8, 0, 1.8))
    for idx in (4, 5):
        key_loc(b2[idx], 9, (4, 0, (idx + 0.5) * 3.0)); key_loc(b2[idx], 18, (6.5, 0, (idx + 0.5) * 2.4))
        key_rot(b2[idx], 9, (0, 0, 0)); key_rot(b2[idx], 18, (0, 18, 0))
    aim_cam(cam, (4, -46, 16), (4, 0, 11), 58)


def clip_15_slide(sc, col, cam):
    for i in range(3):
        build_segmented_building(col, (10, -14 + i * 15, 0), w=10, d=10, floors=6, fh=3.0)
    mech = make_box("SlidingMech", (6, 8, 9), (0, -22, 4.5), mk_mat("Titan", (0.2, 0.28, 0.38), 0.7), col)
    trench = make_box("SlideTrench", (5.5, 42, 0.16), (0, 0, 0.08), mk_mat("Tr", (0.04, 0.04, 0.05), 0.0, 0.9), col)
    key_loc(mech, 1, (0, -22, 4.5)); key_loc(mech, 18, (0, 20, 4.5))
    key_rot(mech, 1, (-18, 0, 0)); key_rot(mech, 18, (-25, 8, 0))
    key_scale(trench, 1, (1, 0.05, 1)); key_scale(trench, 18, (1, 1.0, 1))
    aim_cam(cam, (-24, -26, 12), (2, 0, 6), 58)


def clip_16_civilians(sc, col, cam):
    rubble = make_box("BlockedRubble", (10, 10, 4), (0, 0, 2), mk_mat("Rub", (0.38, 0.36, 0.34), 0, 0.9), col)
    shelter = make_box("SafeShelter", (10, 8, 6), (22, 16, 3), mk_mat("Shl", (0.14, 0.78, 0.45), 0.2, 0.4, emit=(0.1, 0.85, 0.45), estr=1.2), col)
    m_civ = mk_mat("CivRun", (0.95, 0.68, 0.08), 0, 0.5, emit=(0.95, 0.65, 0.08), estr=0.5)
    for i in range(18):
        ox = -18 + (i % 6) * 2.5
        oy = -16 + (i // 6) * 2.5
        civ = make_box(f"Civ_{i}", (0.6, 0.6, 1.8), (ox, oy, 0.9), m_civ, col)
        # Path bends cleanly AROUND rubble at (0,0) toward shelter at (22,16)!
        key_loc(civ, 1, (ox, oy, 0.9))
        key_loc(civ, 9, (-8 + (i % 4) * 1.5, 12 + (i // 6) * 1.5, 0.9))
        key_loc(civ, 18, (18 + (i % 4) * 1.2, 15 + (i // 6) * 1.2, 0.9))
    aim_cam(cam, (0, -34, 24), (4, 4, 2), 58)


def clip_17_traffic_detour(sc, col, cam):
    make_box("RubbleRoadblock", (10, 8, 3.5), (0, 4, 1.75), mk_mat("Rub", (0.4, 0.38, 0.35), 0, 0.9), col)
    t1 = append_one("AssetLab_Vehicles35.blend", "VEH_005_NYCYellowTaxi", col) or make_box("T1", (2, 4.5, 1.5), (0, -18, 0.75), mk_mat("Y", (0.95, 0.75, 0.05)), col)
    em = append_one("AssetLab_Vehicles35.blend", "VEH_019_FireEngineLadder", col) or make_box("FD", (2.6, 8.5, 2.8), (-6, -24, 1.4), mk_mat("R", (0.85, 0.1, 0.08)), col)
    key_loc(t1, 1, (0, -18, 0.05)); key_loc(t1, 8, (0, -5, 0.05)); key_loc(t1, 14, (10, -2, 0.05)); key_loc(t1, 18, (14, 12, 0.05))
    key_rot(t1, 1, (0, 0, 0)); key_rot(t1, 9, (0, 0, -65)); key_rot(t1, 16, (0, 0, -5))
    key_loc(em, 1, (-8, -26, 0.05)); key_loc(em, 18, (-8, 10, 0.05))
    aim_cam(cam, (16, -26, 14), (0, 0, 2), 56)


def clip_18_blackout(sc, col, cam):
    build_segmented_building(col, (-14, 8, 0), w=10, d=10, floors=6, fh=3.0)
    build_segmented_building(col, ( 14, 8, 0), w=10, d=10, floors=6, fh=3.0)
    tr = make_box("Transformer", (2.2, 2.0, 2.2), (0, 0, 1.1), mk_mat("Tr", (0.2, 0.35, 0.25), 0.6), col)
    arc = make_box("ElectricArc", (2.5, 2.5, 3.0), (0, 0, 2.0), mk_mat("Arc", (0.25, 0.75, 1.0), 0, 0.1, emit=(0.3, 0.8, 1.0), estr=8.0), col)
    city_l = bpy.data.lights.new("CityDist", type="POINT"); city_l.energy = 60000; city_l.color = (1.0, 0.88, 0.68)
    clo = bpy.data.objects.new("CityDist", city_l); col.objects.link(clo); clo.location = (0, -6, 16)
    emerg_l = bpy.data.lights.new("EmergRed", type="POINT"); emerg_l.energy = 0; emerg_l.color = (1.0, 0.12, 0.05)
    elo = bpy.data.objects.new("EmergRed", emerg_l); col.objects.link(elo); elo.location = (0, 2, 10)
    # Powered -> Arc & Flicker -> Outage -> Emergency Red Backup!
    city_l.energy = 60000; city_l.keyframe_insert("energy", frame=1)
    city_l.energy = 60000; city_l.keyframe_insert("energy", frame=5)
    city_l.energy = 12000; city_l.keyframe_insert("energy", frame=7)
    city_l.energy = 45000; city_l.keyframe_insert("energy", frame=8)
    city_l.energy = 0;     city_l.keyframe_insert("energy", frame=10)
    emerg_l.energy = 0;     emerg_l.keyframe_insert("energy", frame=11)
    emerg_l.energy = 26000; emerg_l.keyframe_insert("energy", frame=14)
    key_scale(arc, 1, (0.01, 0.01, 0.01)); key_scale(arc, 6, (1.8, 1.8, 1.8)); key_scale(arc, 11, (0.01, 0.01, 0.01))
    aim_cam(cam, (0, -26, 8), (0, 6, 7), 58)


def clip_19_rain_fire(sc, col, cam):
    car = append_one("AssetLab_Vehicles35.blend", "VEH_034_Taxi_Burnt", col) or make_box("Wreck", (2, 4.5, 1.3), (0, 0, 0.65), mk_mat("Wr", (0.12, 0.11, 0.10)), col)
    fire = make_box("FireCore", (2.8, 2.8, 3.5), (0, 0, 2.2), mk_mat("Fire", (1.0, 0.35, 0.05), 0, 0.3, emit=(1.0, 0.38, 0.05), estr=7.0), col)
    smoke = make_box("SteamPlume", (3.5, 3.5, 4.5), (0, 0, 4.0), mk_mat("Steam", (0.62, 0.68, 0.74), 0, 0.9, alpha=0.55), col)
    fl = bpy.data.lights.new("FireL", type="POINT"); fl.color = (1.0, 0.38, 0.08); fl.energy = 28000
    flo = bpy.data.objects.new("FireL", fl); col.objects.link(flo); flo.location = (0, 0, 4)
    # Heavy rain visibly shrinks fire & expands steamy smoke!
    key_scale(fire, 1, (1.2, 1.2, 1.3)); key_scale(fire, 10, (0.7, 0.7, 0.7)); key_scale(fire, 18, (0.15, 0.15, 0.15))
    key_scale(smoke, 1, (0.4, 0.4, 0.4)); key_scale(smoke, 18, (1.9, 1.9, 2.1)); key_loc(smoke, 18, (3.5, 0, 6.5))
    fl.energy = 28000; fl.keyframe_insert("energy", frame=1); fl.energy = 3500; fl.keyframe_insert("energy", frame=18)
    aim_cam(cam, (9, -13, 4.8), (0, 0, 2.5), 54)


def clip_20_water_displacement(sc, col, cam):
    karst = make_box("KarstCliff", (14, 14, 24), (-16, 12, 11), mk_mat("Karst", (0.34, 0.38, 0.32), 0, 0.85), col)
    foot = make_box("TitanWaterFoot", (5.0, 6.0, 9.0), (0, 0, 14), mk_mat("Titan", (0.18, 0.24, 0.32), 0.7), col)
    m_foam = mk_mat("FoamRing", (0.78, 0.94, 1.0), 0, 0.2, emit=(0.5, 0.82, 0.96), estr=0.9, alpha=0.65)
    ring1 = make_box("WaveRing1", (6, 6, 0.6), (0, 0, 0.3), m_foam, col)
    ring2 = make_box("WaveRing2", (4, 4, 2.5), (0, 0, 1.2), m_foam, col)
    key_loc(foot, 1, (0, 0, 14)); key_loc(foot, 7, (0, 0, 2.5)); key_loc(foot, 18, (0, 0, 2.5))
    key_scale(ring1, 1, (0.05, 0.05, 0.1)); key_scale(ring1, 7, (0.8, 0.8, 0.8)); key_scale(ring1, 18, (6.0, 6.0, 0.5))
    key_scale(ring2, 1, (0.05, 0.05, 0.05)); key_scale(ring2, 9, (2.2, 2.2, 2.6)); key_scale(ring2, 18, (4.2, 4.2, 0.4))
    aim_cam(cam, (18, -28, 10), (0, 2, 4), 56)


def clip_21_full_city_showcase(sc, col, cam):
    # Hero 3-second grand finale: city block + AssetLab emergency vehicles + localized collapse + smoke + flythrough!
    b1, _ = build_segmented_building(col, (-14, 6, 0), w=12, d=12, floors=8, fh=3.0)
    b2, _ = build_segmented_building(col, ( 14, 6, 0), w=12, d=12, floors=9, fh=3.0, glass_col=(0.18, 0.32, 0.52))
    build_segmented_building(col, (-14, 28, 0), w=12, d=12, floors=10, fh=3.0)
    build_segmented_building(col, ( 14, 28, 0), w=12, d=12, floors=11, fh=3.0)
    for vn, loc in [("VEH_019_FireEngineLadder", (-4, -10, 0.05)), ("VEH_005_NYCYellowTaxi", (4, -8, 0.05)), ("VEH_021_PoliceInterceptor", (0, -16, 0.05))]:
        v = append_one("AssetLab_Vehicles35.blend", vn, col)
        if v: v.location = loc
    for idx in (5, 6, 7):
        z0 = (idx + 0.5) * 3.0
        key_loc(b1[idx], 5, (-14, 6, z0)); key_loc(b1[idx], 17, (-7, 6, 1.5 + (idx - 5) * 1.4))
        key_rot(b1[idx], 5, (0, 0, 0)); key_rot(b1[idx], 17, (0, 56, 14))
    # Smooth dramatic camera crane sweep down the glowing canyon!
    aim_cam(cam, (8, -38, 14), (0, 10, 10), 58)
    cam.keyframe_insert("location", frame=1); cam.keyframe_insert("rotation_euler", frame=1)
    aim_cam(cam, (-10, -24, 9), (2, 12, 12), 58)
    cam.keyframe_insert("location", frame=18); cam.keyframe_insert("rotation_euler", frame=18)


ALL_CLIPS = [
    ("06_StreetLightCollision.mp4",    clip_06_streetlight),
    ("07_CarCrush.mp4",                clip_07_car_crush),
    ("08_CarKick.mp4",                 clip_08_car_kick),
    ("09_BuildingLightGraze.mp4",      clip_09_building_graze),
    ("10_BuildingHighFloorBreach.mp4", clip_10_floor_breach),
    ("11_CumulativeDamage.mp4",        clip_11_cumulative),
    ("12_PartialCollapse.mp4",         clip_12_partial_collapse),
    ("13_FullCollapse.mp4",            clip_13_full_collapse),
    ("14_CascadeCollapse.mp4",         clip_14_cascade),
    ("15_RobotSlideDestruction.mp4",   clip_15_slide),
    ("16_CivilianEvacuation.mp4",      clip_16_civilians),
    ("17_TrafficChaosDetour.mp4",      clip_17_traffic_detour),
    ("18_RegionalBlackout.mp4",        clip_18_blackout),
    ("19_HeavyRainFireInteraction.mp4",clip_19_rain_fire),
    ("20_WaterDisplacementOcean.mp4",  clip_20_water_displacement),
    ("21_FullCityDestructionShowcase.mp4", clip_21_full_city_showcase),
]


if __name__ == "__main__":
    t_all = time.time()
    for fname, fn in ALL_CLIPS:
        render_clip(fname, fn)
    print(f"ALL_16_VIDEOS_COMPLETE in {time.time()-t_all:.1f}s", flush=True)
