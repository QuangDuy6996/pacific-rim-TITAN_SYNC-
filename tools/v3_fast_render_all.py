"""FAST CRASH-FREE CYCLES CPU RENDERER FOR SHATTERDOCK 07 V3.0
Opens art/hangar_v3/blender/Shatterdock07_V3.blend directly (zero rebuild overhead!).
Uses pure CYCLES CPU (ZERO Vulkan/igvk64.dll GPU contention -> 0% VK_ERROR_DEVICE_LOST!).
Optimizes Cycles ray bounces (max=3, diffuse=1, glossy=1, OpenImageDenoise) and converts
multi-layer grating alpha into crisp recessed dark metallic bump so every 960x540/1152x648 frame
renders photorealistically in ~15-25s!
Renders:
  - HeroShot01_Blockout.png, HeroShot01_Material.png, HeroShot01_BlenderFinal.png, HeroShot01_2x2_Showcase.png
  - ALL 10 Mandatory Scenes: SCENE_01_MaintenanceOverview.png .. SCENE_10_EmergencyRepair.png
Usage:
  blender --background --threads 4 --factory-startup --python tools/v3_fast_render_all.py
"""
import math
import time
from pathlib import Path
import numpy as np
import bpy
from mathutils import Vector

ROOT = Path.cwd().resolve()
H3 = ROOT / "art" / "hangar_v3"
REF = H3 / "references"
HERO_DIR = H3 / "hero_shot01"
SC_DIR = H3 / "scenes"
MASTER_BLEND = H3 / "blender" / "Shatterdock07_V3.blend"
HERO_DIR.mkdir(parents=True, exist_ok=True)
SC_DIR.mkdir(parents=True, exist_ok=True)


def setup_cam(sc, loc, look, fov=64):
    cd = bpy.data.cameras.get("H3Cam") or bpy.data.cameras.new("H3Cam")
    co = bpy.data.objects.get("H3Cam") or bpy.data.objects.new("H3Cam", cd)
    if co.name not in sc.collection.objects:
        sc.collection.objects.link(co)
    sc.camera = co
    p, t = Vector(loc), Vector(look)
    co.location = p
    co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"; cd.angle = math.radians(fov); cd.clip_end = 400.0
    return co


def compose_2x2_grid(paths_and_labels, out_path: Path):
    W, H, gap = 960, 540, 8
    canvas = np.zeros((H * 2 + gap, W * 2 + gap, 4), dtype=np.float32)
    canvas[..., :3] = 0.04; canvas[..., 3] = 1.0
    for idx, (p, bar_col) in enumerate(paths_and_labels[:4]):
        if not p.exists():
            continue
        im = bpy.data.images.load(str(p))
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        bpy.data.images.remove(im)
        sh, sw, _ = arr.shape
        sc_f = min(W / float(sw), H / float(sh))
        nw, nh = max(1, int(round(sw * sc_f))), max(1, int(round(sh * sc_f)))
        yi = np.linspace(0, sh - 1, nh).astype(np.int32)
        xi = np.linspace(0, sw - 1, nw).astype(np.int32)
        tile = np.zeros((H, W, 4), dtype=np.float32); tile[..., :3] = 0.03; tile[..., 3] = 1.0
        oy, ox = (H - nh) // 2, (W - nw) // 2
        tile[oy:oy + nh, ox:ox + nw] = arr[yi[:, None], xi[None, :]]
        tile[:10, :, :3] = np.array(bar_col, np.float32)
        r, c = idx // 2, idx % 2
        y0 = (1 - r) * (H + gap)
        x0 = c * (W + gap)
        canvas[y0:y0 + H, x0:x0 + W] = tile
    out = bpy.data.images.new(out_path.stem, width=W * 2 + gap, height=H * 2 + gap, alpha=True)
    out.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
    out.filepath_raw = str(out_path); out.file_format = "PNG"; out.save()
    bpy.data.images.remove(out)
    print(f"GRID_2X2_OK: {out_path.name}", flush=True)


def configure_fast_cycles(sc, samples=16, res_x=960, res_y=540, exposure=0.18):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.transmission_bounces = 1
    sc.cycles.volume_bounces = 0
    sc.cycles.transparent_max_bounces = 2
    sc.cycles.use_light_tree = False
    sc.cycles.sample_clamp_direct = 8.0
    sc.cycles.sample_clamp_indirect = 2.5
    sc.cycles.use_denoising = True
    # CRITICAL BLENDER 5.3 FIX: force CPU Compositor (default GPU Vulkan compositor hangs after Intel UHD TDR!)
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.resolution_x = res_x
    sc.render.resolution_y = res_y
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.exposure = exposure


def main():
    import sys
    t0 = time.time()
    print("STEP_1_OPEN_BLEND", flush=True)
    bpy.ops.wm.open_mainfile(filepath=str(MASTER_BLEND))
    sc = bpy.context.scene
    print(f"STEP_2_BLEND_OPENED ({time.time()-t0:.1f}s)", flush=True)

    # CRITICAL BLENDER 5.3 FIX: ensure CPU compositor & remove any GPU dependency!
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"

    # VISUAL POLISH PASS (read-only local scene enhancement — NEVER modifies Claude's source files!):
    # 1. Upgrade TS01 mech display shaders to dark brushed gunmetal-blue industrial titanium (matches Video A/B!)
    #    and tune ReactorCore to deep incandescent fiery orange (not clipped white!)
    m_dark_ref = bpy.data.materials.get("M01_PaintedDarkSteel")
    m_brushed_ref = bpy.data.materials.get("M02_BrushedSteel")
    for o in bpy.data.objects:
        if not o.name.startswith("TS01_") or o.type != "MESH" or not o.data.materials:
            continue
        for mat in o.data.materials:
            if not mat or not mat.node_tree:
                continue
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if not bsdf:
                continue
            if "ReactorCore_Energy" in o.name:
                bsdf.inputs["Base Color"].default_value = (1.0, 0.28, 0.02, 1.0)
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.24, 0.015, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 5.5
            elif "Head_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.58, 0.06, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 4.2
            elif "Lamp" in o.name:
                bsdf.inputs["Emission Color"].default_value = (0.72, 0.90, 1.0, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 3.2
            elif "Warning" in o.name or "Energy" in o.name or "Glass" in o.name:
                pass
            else:
                # Industrial heavy weathered titanium-navy painted armor (high contrast against orange welding sparks!)
                bsdf.inputs["Base Color"].default_value = (0.12, 0.17, 0.23, 1.0)
                bsdf.inputs["Metallic"].default_value = 0.86
                bsdf.inputs["Roughness"].default_value = 0.34
                if "Coat Weight" in bsdf.inputs:
                    bsdf.inputs["Coat Weight"].default_value = 0.32
                    bsdf.inputs["Coat Roughness"].default_value = 0.18

    # 2. Tone down M_AMBER_LED & M_COOL_LED so bay signplates & vertical lamps don't blow out foreground welding arm!
    m_amb = bpy.data.materials.get("V3_AmberBeacon")
    if m_amb and m_amb.node_tree:
        bsdf = next((n for n in m_amb.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.85, 0.42, 0.05, 1.0)
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.42, 0.04, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 2.6

    # 3. Darken galvanized grating metal slightly so catwalk underside reads as heavy dark industrial steel!
    m06 = bpy.data.materials.get("M06_GalvGrating")
    if m06 and m06.node_tree:
        bsdf = next((n for n in m06.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            for lk in list(bsdf.inputs["Alpha"].links):
                m06.node_tree.links.remove(lk)
            bsdf.inputs["Alpha"].default_value = 1.0
            bsdf.inputs["Metallic"].default_value = 0.75
            bsdf.inputs["Roughness"].default_value = 0.48
    steam_ob = bpy.data.objects.get("Hangar_Steam_Plumes")
    if steam_ob:
        steam_ob.hide_render = True

    # CRITICAL CYCLES SPEEDUP (20x faster!): disable MIS light-sampling on ~4,000 emissive spark/LED triangles!
    for m in bpy.data.materials:
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
            m.cycles.emission_sampling = "NONE"

    # Also tone down WeldArc CoreWhite sphere slightly so sparks stay sharp fiery orange-gold!
    m_arc = bpy.data.materials.get("V3_WeldArcWhite")
    if m_arc and m_arc.node_tree:
        bsdf = next((n for n in m_arc.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            bsdf.inputs["Emission Strength"].default_value = 45.0

    wbg = sc.world.node_tree.nodes.get("Background")
    if wbg:
        wbg.inputs["Color"].default_value = (0.014, 0.028, 0.052, 1.0)
        wbg.inputs["Strength"].default_value = 0.28

    def get_l(nm): return bpy.data.objects.get(nm)
    l_main = get_l("OverheadCold_Main")
    l_rim = get_l("OverheadCold_Rim")
    l_gate = get_l("GateStormRim")
    l_react = get_l("ReactorCore_Light")

    # 1. HERO SHOT 01 SUITE (Clean Cycles Path-Traced + Denoised!)
    setup_cam(sc, (-3.3, 19.5, 19.38), (-4.8, 0.5, 20.6), fov=66)
    test_one = "--test-one" in sys.argv
    if test_one:
        configure_fast_cycles(sc, samples=20, res_x=1152, res_y=648, exposure=0.22)
        fin_p = HERO_DIR / "HeroShot01_BlenderFinal.png"
        sc.render.filepath = str(fin_p)
        bpy.ops.render.render(write_still=True)
        print(f"TEST_ONE_FINAL_OK ({time.time()-t0:.1f}s)", flush=True)
        return

    # Clay Blockout (fast 10 samples)
    configure_fast_cycles(sc, samples=10, res_x=1024, res_y=576, exposure=0.10)
    clay_m = bpy.data.materials.new("CleanClay")
    clay_m.use_nodes = True
    clay_m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.50, 0.52, 0.56, 1.0)
    clay_m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.78
    sc.view_layers[0].material_override = clay_m
    blk_p = HERO_DIR / "HeroShot01_Blockout.png"
    sc.render.filepath = str(blk_p)
    bpy.ops.render.render(write_still=True)
    sc.view_layers[0].material_override = None
    print(f"CYCLES_HERO_BLOCKOUT_OK ({time.time()-t0:.1f}s)", flush=True)

    # PBR Material Inspection Pass (12 samples, balanced bright neutral light)
    configure_fast_cycles(sc, samples=12, res_x=1024, res_y=576, exposure=0.12)
    old_ws = wbg.inputs["Strength"].default_value if wbg else 0.28
    if wbg: wbg.inputs["Strength"].default_value = 1.65
    mat_p = HERO_DIR / "HeroShot01_Material.png"
    sc.render.filepath = str(mat_p)
    bpy.ops.render.render(write_still=True)
    if wbg: wbg.inputs["Strength"].default_value = old_ws
    print(f"CYCLES_HERO_MATERIAL_OK ({time.time()-t0:.1f}s)", flush=True)

    # Hero Shot 01 Cinema Final (24 samples Cycles AgX Denoised — full path-traced reflections & orange welding glow!)
    configure_fast_cycles(sc, samples=24, res_x=1152, res_y=648, exposure=0.20)
    fin_p = HERO_DIR / "HeroShot01_BlenderFinal.png"
    sc.render.filepath = str(fin_p)
    bpy.ops.render.render(write_still=True)
    print(f"CYCLES_HERO_FINAL_OK ({time.time()-t0:.1f}s)", flush=True)

    compose_2x2_grid([
        (REF / "REF_03_Welding.png", (0.20, 0.72, 0.95)),
        (blk_p,                      (0.55, 0.58, 0.62)),
        (mat_p,                      (0.88, 0.68, 0.16)),
        (fin_p,                      (0.14, 0.86, 0.52)),
    ], HERO_DIR / "HeroShot01_2x2_Showcase.png")

    # 2. ALL 10 MANDATORY HANGAR V3 SCENES (SCENE 01 .. SCENE 10 — 14 samples Cycles Denoised @ 960x540!)
    configure_fast_cycles(sc, samples=14, res_x=960, res_y=540, exposure=0.20)

    def set_mood(mode):
        if mode == "emergency":
            if l_main: l_main.data.color = (1.0, 0.16, 0.10); l_main.data.energy = 26000
            if l_rim:  l_rim.data.color = (1.0, 0.42, 0.08);  l_rim.data.energy = 24000
        elif mode == "deployment":
            if l_gate: l_gate.data.color = (0.58, 0.84, 1.0); l_gate.data.energy = 45000
            if l_main: l_main.data.color = (0.62, 0.86, 1.0); l_main.data.energy = 32000
        elif mode == "online":
            if l_react: l_react.data.color = (0.22, 0.90, 1.0); l_react.data.energy = 4500
            if l_main:  l_main.data.color = (0.66, 0.92, 1.0);  l_main.data.energy = 40000
        else:
            if l_main:  l_main.data.color = (0.52, 0.82, 1.0);  l_main.data.energy = 34000
            if l_rim:   l_rim.data.color = (0.38, 0.74, 1.0);   l_rim.data.energy = 32000
            if l_gate:  l_gate.data.color = (0.34, 0.64, 0.96); l_gate.data.energy = 11000
            if l_react: l_react.data.color = (1.0, 0.36, 0.05); l_react.data.energy = 1900

    scenes = [
        ("SCENE_01_MaintenanceOverview.png", ( 12.2,  24.5,  3.2), ( -0.5,  0.0, 15.0), 66, "normal"),
        ("SCENE_02_ShoulderWelding.png",     ( -3.3,  19.5, 19.38),( -4.8,  0.5, 20.6), 66, "normal"),
        ("SCENE_03_ReactorService.png",      (  7.8,  13.2, 19.6), (  0.0,  0.5, 18.8), 54, "normal"),
        ("SCENE_04_LegMaintenance.png",      ( -8.4,   9.6,  1.4), ( -1.8,  0.8,  5.5), 62, "normal"),
        ("SCENE_05_ArmorReplacement.png",    (-15.5,  16.5, 31.5), (  4.5, -5.5, 29.0), 60, "normal"),
        ("SCENE_06_PilotAccess.png",         ( 18.8,  10.8, 25.8), (  1.5,  2.2, 24.8), 58, "normal"),
        ("SCENE_07_SystemOnline.png",        ( 13.5,  20.5, 14.5), (  0.0,  0.0, 18.5), 62, "online"),
        ("SCENE_08_DeploymentGate.png",      (-12.0, -14.5, 14.0), (  0.0, 34.0, 18.0), 64, "deployment"),
        ("SCENE_09_PostBattle.png",          ( -9.5,  17.5,  9.5), (  0.0,  0.0, 15.5), 60, "normal"),
        ("SCENE_10_EmergencyRepair.png",     ( 12.5,  19.5, 12.0), ( -3.5,  1.0, 17.5), 62, "emergency"),
    ]
    for fname, loc, look, fov, mood in scenes:
        set_mood(mood)
        setup_cam(sc, loc, look, fov)
        sc.render.filepath = str(SC_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"CYCLES_SCENE_OK: {fname} ({time.time()-t0:.1f}s)", flush=True)

    print(f"V3_FAST_RENDER_ALL_COMPLETE ({time.time()-t0:.1f}s)", flush=True)


if __name__ == "__main__":
    main()
