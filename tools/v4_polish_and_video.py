"""M29-M30: VISUAL POLISH PASS + HONEST BLENDER-VS-ROBLOX COMPARISON + 3-CITY SHOWCASE PLATE
+ SHANGHAI LIVING CITY & DESTRUCTION FLYTHROUGH VIDEO (Shanghai_LivingDestruction.mp4)!
Fixes visual artifacts caught during direct screenshot inspection:
  1. New York NY_02 & NY_05: replaces faceted opaque steam cones with soft translucent mist (Alpha=0.22, smooth)!
  2. Ha Long HL_02: softens ankle sea-spray foam translucency (Alpha=0.38) & adds smooth rounded canopy clusters!
  3. Renders honest [ROBLOX NATIVE FALLBACK] from shanghai_living_roblox.csv + composes side-by-side comparison plate!
  4. Composes 3-City Living Destruction Overview Plate (Shanghai + New York + Ha Long + 5-State Destruction)!
  5. Renders 48-frame 24fps H.264 Cycles CPU flythrough video Shanghai_LivingDestruction.mp4!
Usage:
  blender --background --threads 6 --factory-startup --python tools/v4_polish_and_video.py
"""
import csv
import math
import time
from pathlib import Path
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix

ROOT = Path.cwd().resolve()
BL_DIR = ROOT / "art" / "world050_cities" / "blender"
SHOT_DIR = ROOT / "reports" / "world050" / "screenshots"
COMP_DIR = ROOT / "reports" / "world050" / "comparison"
VID_DIR = ROOT / "reports" / "world050" / "videos"
for d in (SHOT_DIR, COMP_DIR, VID_DIR):
    d.mkdir(parents=True, exist_ok=True)


def setup_fast_cycles(sc, samples=14, rx=1024, ry=576, exp=0.24):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.transparent_max_bounces = 16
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


def make_soft_vapor_material(mat, base_col, edge_alpha=0.14, emit_str=0.08):
    """Fresnel/Layer-Weight edge-faded soft translucent vapor shader — eliminates hard polygon silhouettes!"""
    if not mat:
        return
    mat.use_nodes = True
    if hasattr(mat, "cycles") and hasattr(mat.cycles, "emission_sampling"):
        mat.cycles.emission_sampling = "NONE"
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.95
    bsdf.inputs["Emission Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Emission Strength"].default_value = emit_str
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.45
    inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], inv.inputs[1])
    pw = nt.nodes.new("ShaderNodeMath"); pw.operation = "POWER"
    pw.inputs[1].default_value = 2.2
    nt.links.new(inv.outputs["Value"], pw.inputs[0])
    mul = nt.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = edge_alpha
    nt.links.new(pw.outputs["Value"], mul.inputs[0])
    nt.links.new(mul.outputs["Value"], mix.inputs["Fac"])
    nt.links.new(tr.outputs["BSDF"], mix.inputs[1])
    nt.links.new(bsdf.outputs["BSDF"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])


def polish_newyork_steam():
    p_bl = BL_DIR / "NewYork_DenseCity.blend"
    if not p_bl.exists():
        return
    bpy.ops.wm.open_mainfile(filepath=str(p_bl))
    sc = bpy.context.scene
    # Replace hard faceted steam cones with smooth soft edge-faded manhole vapor!
    m_st = bpy.data.materials.get("NY_SteamVent")
    make_soft_vapor_material(m_st, (0.76, 0.84, 0.92), edge_alpha=0.18, emit_str=0.12)
    tr_ob = bpy.data.objects.get("NYC_Traffic_And_SteamVents")
    if tr_ob and tr_ob.type == "MESH":
        bm = bmesh.new(); bm.from_mesh(tr_ob.data)
        old_steam_faces = [f for f in bm.faces if f.material_index == 8]
        if old_steam_faces:
            bmesh.ops.delete(bm, geom=old_steam_faces, context="FACES")
        # Add smooth subdivided soft steam puffs rising gently from the 3 NYC manholes
        for sx, sy in [(-7.5, -36), (8.2, 8.5), (-6.8, 38)]:
            for zi in range(5):
                r = 0.65 + zi * 0.34
                M = Matrix.Translation((sx + zi * 0.22, sy, 0.7 + zi * 1.15)) @ Matrix.Diagonal((r * 1.1, r * 1.1, r * 0.85, 1.0))
                res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0, matrix=M)
                for v in res["verts"]:
                    for f in v.link_faces:
                        f.material_index = 8
                        f.smooth = True
        bm.to_mesh(tr_ob.data); bm.free()
        tr_ob.data.update()
    setup_fast_cycles(sc, samples=16, rx=1024, ry=576, exp=0.25)
    co = sc.camera or bpy.data.objects.get("NYCam")
    if not co:
        cd = bpy.data.cameras.new("NYCam"); co = bpy.data.objects.new("NYCam", cd)
        sc.collection.objects.link(co); sc.camera = co
    co.data.lens_unit = "FOV"; co.data.clip_end = 1600.0
    for fn, loc, look, fov in [
        ("NY_02_UrbanCanyonStreet.png", (6, -66, 3.5), (-1, 120, 28), 66),
        ("NY_05_TrafficAndSteam.png",   (-14, -52, 9.5), (8, 20, 10), 64),
    ]:
        p, t = Vector(loc), Vector(look)
        co.location = p; co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        co.data.angle = math.radians(fov)
        sc.render.filepath = str(SHOT_DIR / fn)
        bpy.ops.render.render(write_still=True)
        print(f"POLISH_NY_OK: {fn}", flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(p_bl))


def polish_halong_spray():
    p_bl = BL_DIR / "HaLong_DenseBay.blend"
    if not p_bl.exists():
        return
    bpy.ops.wm.open_mainfile(filepath=str(p_bl))
    sc = bpy.context.scene
    # Replace hard low-poly ankle splash hexagons with smooth soft sea-mist foam & keep concentric rings crisp!
    m_f = bpy.data.materials.get("HL_SeaFoam")
    m_mist = bpy.data.materials.get("HL_SeaSprayMist") or bpy.data.materials.new("HL_SeaSprayMist")
    make_soft_vapor_material(m_mist, (0.86, 0.96, 0.98), edge_alpha=0.26, emit_str=0.14)
    if m_f and m_f.node_tree:
        bsdf = next((n for n in m_f.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.86, 0.96, 0.98, 1.0)
            bsdf.inputs["Alpha"].default_value = 0.65
            bsdf.inputs["Emission Strength"].default_value = 0.14
    sea_ob = bpy.data.objects.get("HL_EmeraldSea_Displacement")
    if sea_ob and sea_ob.type == "MESH":
        if m_mist.name not in [mt.name for mt in sea_ob.data.materials if mt]:
            sea_ob.data.materials.append(m_mist)
        mist_idx = len(sea_ob.data.materials) - 1
        bm = bmesh.new(); bm.from_mesh(sea_ob.data)
        # Remove old high-Z faceted splash icospheres (z > 0.45), keep flat wave rings (z <= 0.45)
        old_puffs = [f for f in bm.faces if f.material_index == 1 and f.calc_center_median().z > 0.45]
        if old_puffs:
            bmesh.ops.delete(bm, geom=old_puffs, context="FACES")
        import random
        rng = random.Random(202611)
        for _ in range(26):
            ang = rng.uniform(0, 6.28); rad = rng.uniform(6.2, 13.8)
            r = rng.uniform(0.65, 1.65)
            M = Matrix.Translation((math.cos(ang) * rad, 10 + math.sin(ang) * rad, rng.uniform(0.5, 3.6))) @ Matrix.Diagonal((r * 1.25, r * 1.25, r * 0.82, 1.0))
            res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0, matrix=M)
            for v in res["verts"]:
                for f in v.link_faces:
                    f.material_index = mist_idx
                    f.smooth = True
        bm.to_mesh(sea_ob.data); bm.free()
        sea_ob.data.update()
    setup_fast_cycles(sc, samples=14, rx=1024, ry=576, exp=0.16)
    co = sc.camera or bpy.data.objects.get("HLCam")
    if not co:
        cd = bpy.data.cameras.new("HLCam"); co = bpy.data.objects.new("HLCam", cd)
        sc.collection.objects.link(co); sc.camera = co
    co.data.lens_unit = "FOV"; co.data.clip_end = 2200.0
    p, t = Vector((22, -34, 4.2)), Vector((0, 30, 16))
    co.location = p; co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    co.data.angle = math.radians(66)
    sc.render.filepath = str(SHOT_DIR / "HL_02_WaterLevelMech.png")
    bpy.ops.render.render(write_still=True)
    print("POLISH_HL_OK: HL_02_WaterLevelMech.png", flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(p_bl))


def rbx_to_bl_mat(row):
    px, py, pz = row[0], row[1], row[2]
    P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    M_rbx = Matrix((
        (row[3], row[4], row[5], px),
        (row[6], row[7], row[8], py),
        (row[9], row[10], row[11], pz),
        (0, 0, 0, 1),
    ))
    return P @ M_rbx @ P.inverted()


def render_shanghai_roblox_comparison():
    csv_p = COMP_DIR / "shanghai_living_roblox.csv"
    if not csv_p.exists():
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    rows = []
    with csv_p.open("r", encoding="utf-8") as f:
        for row in csv.reader(f):
            if row:
                rows.append([float(x) for x in row])
    if len(rows) < 2:
        return
    mat_c = {}
    def gmat(r, g, b, neon, tr):
        k = (round(r, 2), round(g, 2), round(b, 2), int(neon), round(tr, 2))
        if k in mat_c: return mat_c[k]
        m = bpy.data.materials.new(f"R_{len(mat_c)}"); m.use_nodes = True
        if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"): m.cycles.emission_sampling = "NONE"
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Metallic"].default_value = 0.0 if neon else 0.4
        bsdf.inputs["Roughness"].default_value = 0.15 if neon else 0.55
        bsdf.inputs["Alpha"].default_value = max(0.08, 1.0 - tr)
        if neon:
            bsdf.inputs["Emission Color"].default_value = (r, g, b, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 5.5
        mat_c[k] = m
        return m

    for idx, row in enumerate(rows[1:]):
        M = rbx_to_bl_mat(row[:12])
        sx, sy, sz = row[12], row[13], row[14]
        r, g, b, neon, shape, tr = row[15], row[16], row[17], row[18], int(row[19]), row[20]
        bm = bmesh.new()
        sz_bl = (max(0.05, sx), max(0.05, sz), max(0.05, sy))
        if shape == 1:
            bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.5, matrix=Matrix.Diagonal((*sz_bl, 1.0)))
        else:
            bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((*sz_bl, 1.0)))
        me = bpy.data.meshes.new(f"P_{idx}"); bm.to_mesh(me); bm.free()
        me.materials.append(gmat(r, g, b, neon, tr))
        ob = bpy.data.objects.new(f"P_{idx}", me); ob.matrix_world = M
        sc.collection.objects.link(ob)

    world = bpy.data.worlds.new("RbxW"); sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (0.04, 0.08, 0.14, 1.0); wbg.inputs["Strength"].default_value = 0.9
    sun = bpy.data.lights.new("S", type="SUN"); sun.energy = 2.2; sun.color = (0.7, 0.85, 1.0)
    so = bpy.data.objects.new("S", sun); sc.collection.objects.link(so); so.rotation_euler = (0.9, 0.2, -0.5)

    # Exact camera matching SH_04_BetweenTowers (4, -62, 12) -> (-2, 12, 22)
    cd = bpy.data.cameras.new("RC"); co = bpy.data.objects.new("RC", cd)
    sc.collection.objects.link(co); sc.camera = co
    p_bl, t_bl = Vector((4, -62, 12)), Vector((-2, 12, 22))
    co.location = p_bl; co.rotation_euler = (t_bl - p_bl).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"; cd.angle = math.radians(64); cd.clip_end = 1000.0
    setup_fast_cycles(sc, samples=12, rx=960, ry=540, exp=0.22)
    rbx_png = COMP_DIR / "Shanghai_Living_RobloxFallback.png"
    sc.render.filepath = str(rbx_png)
    bpy.ops.render.render(write_still=True)

    # Side-by-side comparison plate (LEFT Blender Render | RIGHT Roblox Native Fallback)
    bl_png = SHOT_DIR / "SH_04_BetweenTowers.png"
    if bl_png.exists() and rbx_png.exists():
        W, H, gap = 960, 540, 10
        canvas = np.zeros((H, W * 2 + gap, 4), dtype=np.float32); canvas[..., :3] = 0.03; canvas[..., 3] = 1.0
        for idx, (p, col) in enumerate([(bl_png, (0.14, 0.86, 0.52)), (rbx_png, (0.95, 0.58, 0.14))]):
            im = bpy.data.images.load(str(p))
            arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
            bpy.data.images.remove(im)
            yi = np.linspace(0, arr.shape[0] - 1, H).astype(np.int32)
            xi = np.linspace(0, arr.shape[1] - 1, W).astype(np.int32)
            tile = arr[yi[:, None], xi[None, :]]
            tile[:12, :, :3] = np.array(col, np.float32)
            canvas[:, idx * (W + gap):idx * (W + gap) + W] = tile
        out_p = COMP_DIR / "Shanghai_Living_Blender_vs_Roblox.png"
        out = bpy.data.images.new(out_p.stem, width=W * 2 + gap, height=H, alpha=True)
        out.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
        out.filepath_raw = str(out_p); out.file_format = "PNG"; out.save()
        bpy.data.images.remove(out)
        print(f"COMP_PLATE_OK: {out_p.name}", flush=True)

    # Also build 2x2 3-City Living Destruction Showcase Plate!
    W, H, gap = 960, 540, 8
    grid = np.zeros((H * 2 + gap, W * 2 + gap, 4), dtype=np.float32); grid[..., :3] = 0.03; grid[..., 3] = 1.0
    panels = [
        (SHOT_DIR / "SH_02_StreetLevel.png",        (0.14, 0.80, 0.96)),
        (SHOT_DIR / "SH_07_Destruction_5States.png",(0.96, 0.42, 0.12)),
        (SHOT_DIR / "NY_01_AerialManhattan.png",    (0.95, 0.72, 0.16)),
        (SHOT_DIR / "HL_01_AerialBayOverview.png",  (0.14, 0.86, 0.56)),
    ]
    for idx, (p, col) in enumerate(panels):
        if not p.exists(): continue
        im = bpy.data.images.load(str(p))
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        bpy.data.images.remove(im)
        yi = np.linspace(0, arr.shape[0] - 1, H).astype(np.int32)
        xi = np.linspace(0, arr.shape[1] - 1, W).astype(np.int32)
        tile = arr[yi[:, None], xi[None, :]]
        tile[:10, :, :3] = np.array(col, np.float32)
        r, c = idx // 2, idx % 2
        y0 = (1 - r) * (H + gap); x0 = c * (W + gap)
        grid[y0:y0 + H, x0:x0 + W] = tile
    out_g = COMP_DIR / "ThreeCities_LivingDestruction_2x2.png"
    og = bpy.data.images.new(out_g.stem, width=W * 2 + gap, height=H * 2 + gap, alpha=True)
    og.pixels.foreach_set(np.clip(grid, 0, 1).ravel())
    og.filepath_raw = str(out_g); og.file_format = "PNG"; og.save()
    bpy.data.images.remove(og)
    print(f"SHOWCASE_2X2_OK: {out_g.name}", flush=True)


def render_shanghai_flythrough_video():
    p_bl = BL_DIR / "Shanghai_DenseCity.blend"
    if not p_bl.exists():
        return
    bpy.ops.wm.open_mainfile(filepath=str(p_bl))
    sc = bpy.context.scene
    setup_fast_cycles(sc, samples=8, rx=640, ry=360, exp=0.25)
    sc.frame_start = 1; sc.frame_end = 48; sc.render.fps = 24
    co = bpy.data.objects.get("SHCam") or bpy.data.objects.new("SHCam", bpy.data.cameras.new("SHCam"))
    if co.name not in sc.collection.objects: sc.collection.objects.link(co)
    sc.camera = co; co.data.lens_unit = "FOV"; co.data.angle = math.radians(66); co.data.clip_end = 1800.0

    # Smooth cinematic camera glide down Shanghai 6-lane wet avenue past rush-hour traffic, TS01 Mech, punched skyscraper & rubble!
    keys = [
        (1,  ( 8, -86,  4.2), ( -2,  20, 22)),
        (18, (14, -52, 18.0), (-20, -20, 22)),
        (34, ( 9, -12, 23.0), (  4, 140, 28)),
        (48, (-2,  32, 34.0), ( 20, 460, 48)),
    ]
    for fr, loc, look in keys:
        p, t = Vector(loc), Vector(look)
        co.location = p; co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        co.keyframe_insert("location", frame=fr)
        co.keyframe_insert("rotation_euler", frame=fr)

    mp4_p = VID_DIR / "Shanghai_LivingDestruction.mp4"
    sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"
    sc.render.ffmpeg.codec = "H264"
    sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
    sc.render.filepath = str(mp4_p)
    bpy.ops.render.render(animation=True)
    print(f"FLYTHROUGH_VIDEO_OK: {mp4_p.name} ({mp4_p.stat().st_size} bytes)", flush=True)


def main():
    import sys
    t0 = time.time()
    only_polish = "--only-polish" in sys.argv
    polish_newyork_steam()
    polish_halong_spray()
    if not only_polish:
        render_shanghai_roblox_comparison()
        render_shanghai_flythrough_video()
    print(f"V4_POLISH_AND_VIDEO_COMPLETE ({time.time()-t0:.1f}s)", flush=True)


if __name__ == "__main__":
    main()
