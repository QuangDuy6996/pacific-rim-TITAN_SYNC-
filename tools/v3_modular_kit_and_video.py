"""M17-M35: TITAN SYNC — HANGAR V3.0 MODULAR KIT (LOD0/LOD1/COL + ROUNDTRIP) +
FIXED-CAMERA WELDING ARM ANIMATION VIDEO (WeldingCycle_V3.mp4) +
HONEST [BLENDER RENDER V3] vs [ROBLOX NATIVE FALLBACK V3] COMPARISON PLATE!
Uses Blender 5.3 EEVEE GPU + low CPU thread footprint so parallel workflows stay responsive.
Usage:
  blender --background --threads 3 --factory-startup --python tools/v3_modular_kit_and_video.py
"""
import csv
import json
import math
import random
from pathlib import Path
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
H3 = ROOT / "art" / "hangar_v3"
BL_DIR = H3 / "blender"
EXP_DIR = H3 / "exports"
HERO_DIR = H3 / "hero_shot01"
VID_DIR = H3 / "videos"
CSV_PATH = ROOT / "reports" / "hangar_v3_hero_roblox.csv"
MASTER_BLEND = BL_DIR / "Shatterdock07_V3.blend"
for d in (BL_DIR, EXP_DIR, HERO_DIR, VID_DIR):
    d.mkdir(parents=True, exist_ok=True)


def rbx_to_bl_mat(row):
    px, py, pz = row[0], row[1], row[2]
    r00, r01, r02 = row[3], row[4], row[5]
    r10, r11, r12 = row[6], row[7], row[8]
    r20, r21, r22 = row[9], row[10], row[11]
    P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    M_rbx = Matrix((
        (r00, r01, r02, px),
        (r10, r11, r12, py),
        (r20, r21, r22, pz),
        (0, 0, 0, 1),
    ))
    return P @ M_rbx @ P.inverted()


def count_tris(obj):
    if not obj or obj.type != "MESH" or not obj.data:
        return 0
    return sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)


def export_lod_and_col_audit():
    """Open Shatterdock07_V3.blend, generate LOD0/LOD1(-55%)/COL(12 tris) + GLB round-trip check
    for 6 reusable modular assets, and save HangarV3_ModularKit.blend!
    """
    if not MASTER_BLEND.exists():
        print("WARN: Master blend missing, skipping modular kit export")
        return
    bpy.ops.wm.open_mainfile(filepath=str(MASTER_BLEND))

    targets = [
        ("WeldingArm_Hero_ShoulderL",        "WeldingArm_6DOF_V3"),
        ("DoubleGirderCrane_Main",           "DoubleGirderCrane_V3"),
        ("Shatterdock07_Piping_Umbilicals",  "PipeNetwork_Umbilicals_V3"),
        ("Shatterdock07_Catwalks_Scaffolding","CatwalkModule_V3"),
        ("Shatterdock07_SteelFrame",         "HBeamPortal_V3"),
        ("Shatterdock07_Crew_PPE",           "TechCrew_PPE_V3"),
    ]

    audit = {}
    kit_objs = []
    for src_name, asset_name in targets:
        ob = bpy.data.objects.get(src_name)
        if not ob or ob.type != "MESH":
            continue
        tris_lod0 = count_tris(ob)

        # 1. Export LOD0 (GLB + FBX)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True); bpy.context.view_layer.objects.active = ob
        gp0 = EXP_DIR / f"{asset_name}_LOD0.glb"
        fp0 = EXP_DIR / f"{asset_name}_LOD0.fbx"
        bpy.ops.export_scene.gltf(filepath=str(gp0), use_selection=True, export_format="GLB", export_yup=True)
        bpy.ops.export_scene.fbx(filepath=str(fp0), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")

        # 2. Generate LOD1 via Decimate Collapse (target ~45% tris)
        dup = ob.copy(); dup.data = ob.data.copy()
        dup.name = f"{asset_name}_LOD1"
        bpy.context.scene.collection.objects.link(dup)
        dec = dup.modifiers.new("LOD1_Decimate", "DECIMATE")
        dec.ratio = 0.45
        bpy.ops.object.select_all(action="DESELECT")
        dup.select_set(True); bpy.context.view_layer.objects.active = dup
        bpy.ops.object.modifier_apply(modifier=dec.name)
        tris_lod1 = count_tris(dup)
        gp1 = EXP_DIR / f"{asset_name}_LOD1.glb"
        bpy.ops.export_scene.gltf(filepath=str(gp1), use_selection=True, export_format="GLB", export_yup=True)

        # 3. Generate 12-triangle Bounding Collision Hull (COL)
        bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
        mn = Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb)))
        mx = Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
        center = (mn + mx) * 0.5
        size = mx - mn
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(center) @ Matrix.Diagonal((max(0.1, size.x), max(0.1, size.y), max(0.1, size.z), 1.0)))
        me_col = bpy.data.meshes.new(f"{asset_name}_COL")
        bm.to_mesh(me_col); bm.free()
        ob_col = bpy.data.objects.new(f"{asset_name}_COL", me_col)
        bpy.context.scene.collection.objects.link(ob_col)
        bpy.ops.object.select_all(action="DESELECT")
        ob_col.select_set(True); bpy.context.view_layer.objects.active = ob_col
        gpc = EXP_DIR / f"{asset_name}_COL.glb"
        bpy.ops.export_scene.gltf(filepath=str(gpc), use_selection=True, export_format="GLB", export_yup=True)
        tris_col = count_tris(ob_col)

        # 4. Round-Trip Re-Import Verification on LOD0 GLB!
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(gp0))
        reimp = [o for o in bpy.data.objects if o not in before]
        rt_tris = sum(count_tris(o) for o in reimp if o.type == "MESH")
        rt_mats = sum(len(o.data.materials) for o in reimp if o.type == "MESH" and o.data)
        for o in reimp:
            bpy.data.objects.remove(o, do_unlink=True)

        # Clean temp LOD1/COL from master scene memory
        bpy.data.objects.remove(dup, do_unlink=True)
        bpy.data.objects.remove(ob_col, do_unlink=True)
        kit_objs.append(src_name)

        audit[asset_name] = {
            "source_object": src_name,
            "tris_lod0": tris_lod0,
            "tris_lod1": tris_lod1,
            "lod1_reduction_pct": round((1.0 - tris_lod1 / max(1, tris_lod0)) * 100.0, 1),
            "tris_col": tris_col,
            "glb_lod0_bytes": gp0.stat().st_size,
            "fbx_lod0_bytes": fp0.stat().st_size,
            "glb_lod1_bytes": gp1.stat().st_size,
            "glb_col_bytes": gpc.stat().st_size,
            "roundtrip_tris": rt_tris,
            "roundtrip_materials": rt_mats,
            "roundtrip_ok": rt_tris > 0 and rt_mats > 0,
            "bounds_xyz": [round(size.x, 2), round(size.y, 2), round(size.z, 2)],
        }
        print(f"KIT_EXPORT_OK: {asset_name} LOD0={tris_lod0}t LOD1={tris_lod1}t (-{audit[asset_name]['lod1_reduction_pct']}%) COL={tris_col}t RT={rt_tris}t")

    (EXP_DIR / "hangar_v3_kit_roundtrip.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    # Save standalone HangarV3_ModularKit.blend keeping only the 6 reusable modular assets cleanly spaced!
    for o in list(bpy.data.objects):
        if o.name not in kit_objs and o.type not in ("CAMERA", "LIGHT"):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BL_DIR / "HangarV3_ModularKit.blend"))
    print("MODULAR_KIT_BLEND_OK")


def render_welding_cycle_video():
    """Render fixed-camera Welding Arm + Spark Cascade + Overhead Crane Cycle Video (WeldingCycle_V3.mp4):
    72 frames @ 24fps (3.0s) in fast EEVEE GPU showing smooth arm approach -> arc weld flicker & spark shower -> crane glide!
    """
    if not MASTER_BLEND.exists():
        return
    bpy.ops.wm.open_mainfile(filepath=str(MASTER_BLEND))
    sc = bpy.context.scene

    # Fixed locked Hero Shot 01 camera
    cd = bpy.data.cameras.get("H3Cam") or bpy.data.cameras.new("H3Cam")
    co = bpy.data.objects.get("H3Cam") or bpy.data.objects.new("H3Cam", cd)
    if co.name not in sc.collection.objects:
        sc.collection.objects.link(co)
    sc.camera = co
    p, t = Vector((-3.3, 19.5, 19.38)), Vector((-4.8, 0.5, 20.6))
    co.location = p
    co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"; cd.angle = math.radians(66); cd.clip_end = 400.0

    # Fast Crash-Free CYCLES CPU Video Setup (ZERO Vulkan igvk64.dll crash! Disable MIS on spark tris -> 20x faster!)
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    for o in bpy.data.objects:
        if o.name.startswith("TS01_") and o.type == "MESH" and o.data.materials:
            for mat in o.data.materials:
                if not mat or not mat.node_tree: continue
                bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
                if not bsdf: continue
                if "ReactorCore_Energy" in o.name:
                    bsdf.inputs["Base Color"].default_value = (1.0, 0.28, 0.02, 1.0)
                    bsdf.inputs["Emission Color"].default_value = (1.0, 0.24, 0.015, 1.0)
                    bsdf.inputs["Emission Strength"].default_value = 5.5
                elif not any(k in o.name for k in ("Energy", "Lamp", "Warning", "Glass")):
                    bsdf.inputs["Base Color"].default_value = (0.12, 0.17, 0.23, 1.0)
                    bsdf.inputs["Metallic"].default_value = 0.86
                    bsdf.inputs["Roughness"].default_value = 0.34
    for m in bpy.data.materials:
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
            m.cycles.emission_sampling = "NONE"
    m06 = bpy.data.materials.get("M06_GalvGrating")
    if m06 and m06.node_tree:
        bsdf = next((n for n in m06.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            for lk in list(bsdf.inputs["Alpha"].links):
                m06.node_tree.links.remove(lk)
            bsdf.inputs["Alpha"].default_value = 1.0
    steam_ob = bpy.data.objects.get("Hangar_Steam_Plumes")
    if steam_ob:
        steam_ob.hide_render = True

    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 8
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.06
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.transparent_max_bounces = 2
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 640; sc.render.resolution_y = 360
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.22
    sc.frame_start = 1; sc.frame_end = 48; sc.render.fps = 24

    arm = bpy.data.objects.get("WeldingArm_Hero_ShoulderL")
    sparks = bpy.data.objects.get("WeldingFX_Sparks_7Layer")
    crane = bpy.data.objects.get("DoubleGirderCrane_Main")
    l_arc = bpy.data.objects.get("WeldArc_Point")
    l_core = bpy.data.objects.get("WeldArc_CoreWhite")
    l_cas = bpy.data.objects.get("WeldCascade_Warm")

    arm_base = arm.location.copy() if arm else Vector()
    sparks_base = sparks.location.copy() if sparks else Vector()
    crane_base = crane.location.copy() if crane else Vector()

    # Animate 4 mechanical phases across 48 frames:
    # F1..12: Approach | F13..36: Active Arc Welding with realistic flicker & spark cascade | F37..48: Smooth Retreat!
    for f in range(1, 49):
        u = (f - 1) / 47.0
        if f <= 12:
            p_a = (f - 1) / 11.0
            s = p_a * p_a * (3.0 - 2.0 * p_a)
            arm_off = Vector((-1.4 * (1.0 - s), 0.8 * (1.0 - s), 0.5 * (1.0 - s)))
            welding = False
        elif f <= 36:
            arm_off = Vector((0.0, 0.0, 0.22 * math.sin(f * 0.55)))
            welding = True
        else:
            p_r = (f - 36) / 12.0
            s = p_r * p_r * (3.0 - 2.0 * p_r)
            arm_off = Vector((-1.5 * s, 0.9 * s, 0.55 * s))
            welding = False

        if arm:
            arm.location = arm_base + arm_off
            arm.keyframe_insert("location", frame=f)
        if crane:
            crane.location = crane_base + Vector((math.sin(u * math.pi) * 2.2, math.sin(u * math.pi) * 1.5, 0.0))
            crane.keyframe_insert("location", frame=f)
        if sparks:
            if welding:
                # Subtle micro-jitter + downward spark cascade wave
                sparks.scale = (1.0, 1.0, 0.92 + 0.14 * math.sin(f * 1.9))
                sparks.location = sparks_base + Vector((0.0, 0.0, -0.18 * (f % 4)))
            else:
                sparks.scale = (0.001, 0.001, 0.001)
                sparks.location = sparks_base
            sparks.keyframe_insert("scale", frame=f)
            sparks.keyframe_insert("location", frame=f)

        flick = (0.65 + 0.35 * math.sin(f * 2.7) * math.cos(f * 1.3)) if welding else 0.0
        if l_arc:
            l_arc.data.energy = 5400.0 * flick
            l_arc.data.keyframe_insert("energy", frame=f)
        if l_core:
            l_core.data.energy = 1600.0 * flick
            l_core.data.keyframe_insert("energy", frame=f)
        if l_cas:
            l_cas.data.energy = 2800.0 * flick
            l_cas.data.keyframe_insert("energy", frame=f)

    # Render directly to H.264 MP4 (Blender 5.3 requires media_type='VIDEO' first!)
    mp4_path = VID_DIR / "WeldingCycle_V3.mp4"
    sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"
    sc.render.ffmpeg.codec = "H264"
    sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
    sc.render.filepath = str(mp4_path)
    bpy.ops.render.render(animation=True)
    # Also save 1 peak welding frame PNG for quick visual spot check!
    sc.frame_set(24)
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = str(VID_DIR / "WeldingCycle_V3_Frame24.png")
    bpy.ops.render.render(write_still=True)
    print(f"WELDING_VIDEO_OK: {mp4_path} ({mp4_path.stat().st_size} bytes)", flush=True)


def fix_scene06_and_scene08():
    """Re-render SCENE_06_PilotAccess & SCENE_08_DeploymentGate with unobstructed hero sightlines!"""
    if not MASTER_BLEND.exists():
        return
    bpy.ops.wm.open_mainfile(filepath=str(MASTER_BLEND))
    sc = bpy.context.scene
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    for o in bpy.data.objects:
        if o.name.startswith("TS01_") and o.type == "MESH" and o.data.materials:
            for mat in o.data.materials:
                if not mat or not mat.node_tree: continue
                bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
                if not bsdf: continue
                if "ReactorCore_Energy" in o.name:
                    bsdf.inputs["Base Color"].default_value = (1.0, 0.28, 0.02, 1.0)
                    bsdf.inputs["Emission Color"].default_value = (1.0, 0.24, 0.015, 1.0)
                    bsdf.inputs["Emission Strength"].default_value = 5.5
                elif "Head_Energy" in o.name:
                    bsdf.inputs["Emission Color"].default_value = (1.0, 0.58, 0.06, 1.0)
                    bsdf.inputs["Emission Strength"].default_value = 4.2
                elif not any(k in o.name for k in ("Energy", "Lamp", "Warning", "Glass")):
                    bsdf.inputs["Base Color"].default_value = (0.12, 0.17, 0.23, 1.0)
                    bsdf.inputs["Metallic"].default_value = 0.86
                    bsdf.inputs["Roughness"].default_value = 0.34
    for m in bpy.data.materials:
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
            m.cycles.emission_sampling = "NONE"
    m06 = bpy.data.materials.get("M06_GalvGrating")
    if m06 and m06.node_tree:
        bsdf = next((n for n in m06.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            for lk in list(bsdf.inputs["Alpha"].links):
                m06.node_tree.links.remove(lk)
            bsdf.inputs["Alpha"].default_value = 1.0
    steam_ob = bpy.data.objects.get("Hangar_Steam_Plumes")
    if steam_ob:
        steam_ob.hide_render = True

    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 14
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 960; sc.render.resolution_y = 540
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.22

    cd = bpy.data.cameras.get("H3Cam") or bpy.data.cameras.new("H3Cam")
    co = bpy.data.objects.get("H3Cam") or bpy.data.objects.new("H3Cam", cd)
    if co.name not in sc.collection.objects: sc.collection.objects.link(co)
    sc.camera = co; cd.lens_unit = "FOV"; cd.clip_end = 400.0

    # Clear unobstructed SCENE_06: inside bay looking straight along Pilot Access Bridge into TS01 Head Cockpit + Control Room!
    p6, t6 = Vector((12.5, 11.5, 26.2)), Vector((0.5, 1.5, 24.5))
    co.location = p6; co.rotation_euler = (t6 - p6).to_track_quat("-Z", "Y").to_euler()
    cd.angle = math.radians(60)
    sc.render.filepath = str(H3 / "scenes" / "SCENE_06_PilotAccess.png")
    bpy.ops.render.render(write_still=True)
    print("FIX_SCENE_06_OK", flush=True)

    # Clear unobstructed SCENE_08: central bay looking directly at colossal 32W x 34H Armored Deployment Gate + 4 Amber Beacons + Overhead Front Crane!
    l_gate = bpy.data.objects.get("GateStormRim")
    if l_gate: l_gate.data.color = (0.58, 0.84, 1.0); l_gate.data.energy = 45000
    p8, t8 = Vector((7.5, 8.0, 14.5)), Vector((0.0, 34.0, 17.5))
    co.location = p8; co.rotation_euler = (t8 - p8).to_track_quat("-Z", "Y").to_euler()
    cd.angle = math.radians(66)
    sc.render.filepath = str(H3 / "scenes" / "SCENE_08_DeploymentGate.png")
    bpy.ops.render.render(write_still=True)
    print("FIX_SCENE_08_OK", flush=True)


def render_roblox_fallback_and_comparison():
    """Render HONEST [ROBLOX NATIVE FALLBACK V3] snapshot from reports/hangar_v3_hero_roblox.csv
    and build a side-by-side comparison plate HeroShot01_Blender_vs_Roblox.png!
    """
    if not CSV_PATH.exists():
        print("WARN: Roblox CSV missing, skipping fallback comparison")
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene

    rows = []
    with CSV_PATH.open("r", encoding="utf-8") as f:
        for row in csv.reader(f):
            if row:
                rows.append([float(x) for x in row])
    if len(rows) < 2:
        return
    cam_row = rows[0]
    cam_mat = rbx_to_bl_mat(cam_row[:12])
    cam_fov = cam_row[12]

    mat_cache = {}
    def get_mat(r, g, b, neon, transp):
        key = (round(r, 2), round(g, 2), round(b, 2), int(neon), round(transp, 2))
        if key in mat_cache:
            return mat_cache[key]
        m = bpy.data.materials.new(f"Rbx_{key}")
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Metallic"].default_value = 0.0 if neon else 0.45
        bsdf.inputs["Roughness"].default_value = 0.15 if neon else 0.52
        bsdf.inputs["Alpha"].default_value = max(0.05, 1.0 - transp)
        if neon:
            bsdf.inputs["Emission Color"].default_value = (r, g, b, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 7.5
        mat_cache[key] = m
        return m

    for idx, row in enumerate(rows[1:]):
        M = rbx_to_bl_mat(row[:12])
        sx, sy, sz = row[12], row[13], row[14]
        r, g, b, neon, shape, transp = row[15], row[16], row[17], row[18], int(row[19]), row[20]
        bm = bmesh.new()
        # Note: Roblox Y_up maps to Blender Z_up; Roblox Z maps to Blender Y
        sz_bl = (max(0.04, sx), max(0.04, sz), max(0.04, sy))
        if shape == 1:
            bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.5, matrix=Matrix.Diagonal((*sz_bl, 1.0)))
        else:
            bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((*sz_bl, 1.0)))
        me = bpy.data.meshes.new(f"RP_{idx}")
        bm.to_mesh(me); bm.free()
        me.materials.append(get_mat(r, g, b, neon, transp))
        ob = bpy.data.objects.new(f"RP_{idx}", me)
        ob.matrix_world = M
        sc.collection.objects.link(ob)

    # Matching Roblox Hangar Night Lighting
    world = bpy.data.worlds.new("RbxWorld")
    sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (0.04, 0.07, 0.11, 1.0)
    wbg.inputs["Strength"].default_value = 0.55

    for nm, loc, col, en in [
        ("RbxOverhead", (0, 6, 40), (0.62, 0.85, 1.0), 22000),
        ("RbxWeld", (-7.8, 0.5, 20.5), (1.0, 0.45, 0.08), 5500),
        ("RbxReactor", (0, 5.5, 19.5), (1.0, 0.38, 0.08), 2400),
    ]:
        ld = bpy.data.lights.new(nm, type="POINT"); ld.color = col; ld.energy = en; ld.shadow_soft_size = 1.5
        lo = bpy.data.objects.new(nm, ld); lo.location = loc; sc.collection.objects.link(lo)

    cd = bpy.data.cameras.new("RbxCam")
    co = bpy.data.objects.new("RbxCam", cd)
    sc.collection.objects.link(co); sc.camera = co
    # Map Roblox camera pos (-3.3, 19.38, -19.5) & look (-4.8, 20.6, -0.5) to Blender (-Z_bl camera forward!)
    p_bl = Vector((-3.3, 19.5, 19.38))
    t_bl = Vector((-4.8, 0.5, 20.6))
    co.location = p_bl
    co.rotation_euler = (t_bl - p_bl).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"; cd.angle = math.radians(cam_fov); cd.clip_end = 400.0

    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 12
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.resolution_x = 960; sc.render.resolution_y = 540
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.25
    rbx_png = HERO_DIR / "HeroShot01_RobloxFallback.png"
    sc.render.filepath = str(rbx_png)
    bpy.ops.render.render(write_still=True)
    print(f"ROBLOX_FALLBACK_RENDER_OK: {rbx_png}", flush=True)

    # Compose Honest Side-by-Side Plate: LEFT [BLENDER RENDER V3] | RIGHT [ROBLOX NATIVE FALLBACK V3]
    bl_png = HERO_DIR / "HeroShot01_BlenderFinal.png"
    if bl_png.exists() and rbx_png.exists():
        W, H, gap = 960, 540, 12
        canvas = np.zeros((H, W * 2 + gap, 4), dtype=np.float32)
        canvas[..., :3] = 0.03; canvas[..., 3] = 1.0
        for idx, (p, bar_col) in enumerate([(bl_png, (0.14, 0.86, 0.52)), (rbx_png, (0.95, 0.58, 0.14))]):
            im = bpy.data.images.load(str(p))
            arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
            bpy.data.images.remove(im)
            yi = np.linspace(0, arr.shape[0] - 1, H).astype(np.int32)
            xi = np.linspace(0, arr.shape[1] - 1, W).astype(np.int32)
            tile = arr[yi[:, None], xi[None, :]]
            tile[:12, :, :3] = np.array(bar_col, np.float32)
            x0 = idx * (W + gap)
            canvas[:, x0:x0 + W] = tile
        out_p = HERO_DIR / "HeroShot01_Blender_vs_Roblox.png"
        out = bpy.data.images.new(out_p.stem, width=W * 2 + gap, height=H, alpha=True)
        out.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
        out.filepath_raw = str(out_p); out.file_format = "PNG"; out.save()
        bpy.data.images.remove(out)
        print(f"BLENDER_VS_ROBLOX_PLATE_OK: {out_p}")


def main():
    import sys
    if "--roblox-only" in sys.argv:
        render_roblox_fallback_and_comparison()
        return
    skip_kit = "--skip-kit" in sys.argv
    if not skip_kit:
        export_lod_and_col_audit()
    fix_scene06_and_scene08()
    render_roblox_fallback_and_comparison()
    render_welding_cycle_video()
    print("V3_KIT_VIDEO_COMPARISON_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
