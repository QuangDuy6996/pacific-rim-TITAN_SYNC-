"""Render exact Roblox CSV scene snapshots (exported via Lune) in Blender 5.3 using fixed
camera presets so BEFORE and AFTER comparisons match millimeter-for-millimeter.
Also supports walkthrough MP4 rendering from exact Roblox scene geometry!
Usage:
  blender --background --python tools/render_csv_scene.py -- --csv reports/duel.csv --preset before_dock07
"""
import argparse
import json
import math
import sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd()
OUT_ROOT = ROOT / "art" / "world050"
OUT_ROOT.mkdir(parents=True, exist_ok=True)

# Coordinate mapping: Roblox (X, Y_up, Z_south) -> Blender (X, -Z_north, Y_up)
def rbx_to_bl_pos(x, y, z):
    return Vector((x, -z, y))

def rbx_to_bl_mat(row):
    """Convert Roblox CFrame 12 components (px,py,pz, r00..r22) to Blender 4x4 Matrix."""
    px, py, pz = row[0], row[1], row[2]
    r00, r01, r02 = row[3], row[4], row[5]
    r10, r11, r12 = row[6], row[7], row[8]
    r20, r21, r22 = row[9], row[10], row[11]
    # Change-of-basis matrix P: v_bl = P * v_rbx where P = [[1,0,0],[0,0,-1],[0,1,0]]
    P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    M_rbx = Matrix((
        (r00, r01, r02, px),
        (r10, r11, r12, py),
        (r20, r21, r22, pz),
        (0, 0, 0, 1),
    ))
    return P @ M_rbx @ P.inverted()

# Fixed locked camera coordinates (Roblox coordinates: X, Y_up, Z) for BEFORE/AFTER parity!
CAMERAS = {
    # Map 1 Shanghai: 3 locked BEFORE/AFTER cameras
    "shanghai_cam1_hangar": {
        "pos": (0, 16, 152), "look": (0, 16, -60), "fov": 64,
        "desc": "From Dock 07 hangar deck looking through open blast doors across Huangpu to Lujiazui",
    },
    "shanghai_cam2_convoy": {
        "pos": (-28, 22, 122), "look": (26, 12, 62), "fov": 64,
        "desc": "Over-shoulder at Shanghai convoy choke point: convoy Z=90, foe approach -Z, dodge lane & pylon",
    },
    "shanghai_cam3_boss": {
        "pos": (-94, 34, 24), "look": (18, 20, -120), "fov": 64,
        "desc": "Across Shanghai Boss freight dock arena toward Lujiazui skyline",
    },
    "shanghai_shoulder": {
        "pos": (18, 22, 122), "look": (-4, 24, -120), "fov": 64,
        "desc": "Shanghai over-the-shoulder gameplay view (no HUD) showing dark mech, convoy, Huangpu & full Lujiazui skyline",
    },
    # Map 2 New York: Lower Manhattan views & 3 mandatory spatial tests
    "newyork_shoulder": {
        "pos": (14, 22, 114), "look": (-12, 34, -220), "fov": 68,
        "desc": "New York over-the-shoulder along Lower Manhattan corridor toward full One WTC (no HUD)",
    },
    "newyork_intersection": {
        "pos": (-38, 24, 116), "look": (38, 20, 42), "fov": 68,
        "desc": "New York exposed flank intersection: cross-street threat + convoy turning lane + traffic lights",
    },
    "newyork_turn90_test": {
        "pos": (-42, 22, 14), "look": (56, 22, -32), "fov": 66,
        "desc": "New York 90-degree corner turn, Subway entrance & Brooklyn Bridge east check",
    },
    "newyork_waterfront": {
        "pos": (-78, 30, -35), "look": (-10, 38, -260), "fov": 66,
        "desc": "New York Hudson waterfront Boss clearing with full One WTC skyline",
    },
    # Map 3 Ha Long Bay: karst islands, Hon Trong Mai, channel wave reveal & Boss bay
    "halong_shoulder": {
        "pos": (14, 22, 104), "look": (8, 18, -140), "fov": 66,
        "desc": "Ha Long Bay over-the-shoulder through karst gap showing dark mech, boat, Leviathan wake & Hon Trong Mai (no HUD)",
    },
    "halong_wave_reveal": {
        "pos": (14, 18, 52), "look": (10, 14, -120), "fov": 64,
        "desc": "Ha Long channel reveal: Leviathan wake wave & Hon Trong Mai visible through island gap",
    },
    "halong_waterlevel": {
        "pos": (-48, 8, 22), "look": (24, 16, -125), "fov": 66,
        "desc": "Ha Long water-level camera checking undercut cliffs, buoys, Hon Trong Mai & Boss bay",
    },
}

LIGHT_PRESETS = {
    "night_rain": {
        "sky": (0.018, 0.036, 0.068), "sky_str": 1.1,
        "sun_col": (0.58, 0.76, 1.0), "sun_str": 1.35, "sun_rot": (52, 0, -35),
        "fog": False,
    },
    "overcast_day": {
        "sky": (0.34, 0.40, 0.48), "sky_str": 1.5,
        "sun_col": (0.86, 0.90, 0.96), "sun_str": 2.4, "sun_rot": (48, 0, -40),
        "fog": False,
    },
    "blackout": {
        "sky": (0.008, 0.014, 0.026), "sky_str": 0.55,
        "sun_col": (0.35, 0.48, 0.72), "sun_str": 0.45, "sun_rot": (52, 0, -35),
        "fog": False,
    },
    "ny_dusk": {
        "sky": (0.28, 0.21, 0.24), "sky_str": 1.25,
        "sun_col": (1.0, 0.68, 0.42), "sun_str": 2.8, "sun_rot": (66, 0, -55),
        "fog": False,
    },
    "halong_mist": {
        "sky": (0.24, 0.39, 0.44), "sky_str": 1.45,
        "sun_col": (0.90, 0.96, 0.94), "sun_str": 2.5, "sun_rot": (54, 0, 32),
        "fog": False,
    },
    "halong_lite": {
        "sky": (0.28, 0.44, 0.48), "sky_str": 1.65,
        "sun_col": (0.95, 0.98, 0.96), "sun_str": 2.7, "sun_rot": (50, 0, 30),
        "fog": False,
    },
}

def load_csv_into_blender(csv_path: Path, light_name: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.context.preferences.filepaths.save_version = 0

    lp = LIGHT_PRESETS.get(light_name, LIGHT_PRESETS["night_rain"])
    world = bpy.data.worlds.new("World050")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (*lp["sky"], 1.0)
    bg.inputs[1].default_value = lp["sky_str"]

    sun_d = bpy.data.lights.new("KeySun", type="SUN")
    sun_d.color = lp["sun_col"]
    sun_d.energy = lp["sun_str"]
    sun_d.angle = math.radians(6.0)
    sun_o = bpy.data.objects.new("KeySun", sun_d)
    scene.collection.objects.link(sun_o)
    sun_o.rotation_euler = Euler(tuple(math.radians(a) for a in lp["sun_rot"]), "XYZ")

    # Group parts by quantized (r,g,b,neon,alpha_bucket) into merged bmeshes -> ultra fast Cycles build!
    buckets = {}
    part_count = 0
    for line in csv_path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        vals = [float(x) for x in line.split(",")]
        if len(vals) < 20:
            continue
        part_count += 1
        sx, sy, sz = vals[12], vals[13], vals[14]
        cr, cg, cb = vals[15], vals[16], vals[17]
        is_neon = int(vals[18]) == 1
        shape = int(vals[19])
        alpha = vals[20] if len(vals) >= 21 else (0.62 if shape == 2 else 0.0)
        if alpha >= 0.95:
            continue
        # Detect water per-part before bucketing (below Y=0.15 in Roblox & marine/teal color -> smooth glossy water!)
        is_water_part = (not is_neon) and (vals[1] <= 0.15) and (cb > cr + 0.08) and (cg > cr + 0.03) and (cb < 0.72) and (alpha <= 0.45)
        key = (round(cr, 2), round(cg, 2), round(cb, 2), is_neon, round(alpha, 1), is_water_part)
        if key not in buckets:
            buckets[key] = bmesh.new()
        bm = buckets[key]
        mat_xform = rbx_to_bl_mat(vals)

        if shape == 1:
            # Ball
            scale_m = Matrix.Diagonal((sx * 0.5, sz * 0.5, sy * 0.5, 1.0))
            bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1.0, matrix=mat_xform @ scale_m)
        elif shape == 2:
            # Roblox Cylinder axis is local X -> rotate Z-cylinder around Y by 90 deg
            rot_x = Euler((0, math.pi / 2, 0), "XYZ").to_matrix().to_4x4()
            scale_m = Matrix.Diagonal((sx, sz * 0.5, sy * 0.5, 1.0))
            # After rot_x, height along local X, radius along Y/Z
            bmesh.ops.create_cone(
                bm, cap_ends=True, cap_tris=False, segments=14, radius1=1.0, radius2=1.0, depth=1.0,
                matrix=mat_xform @ scale_m @ rot_x,
            )
        else:
            # Block (note: Roblox Y is Blender Z, Roblox Z is Blender -Y; scale in local basis!)
            scale_m = Matrix.Diagonal((sx, sz, sy, 1.0))
            bmesh.ops.create_cube(bm, size=1.0, matrix=mat_xform @ scale_m)

    for idx, ((cr, cg, cb, is_neon, alpha, is_water), bm) in enumerate(buckets.items()):
        mesh = bpy.data.meshes.new(f"Batch_{idx}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"Batch_{idx}", mesh)
        scene.collection.objects.link(obj)
        mat = bpy.data.materials.new(f"Mat_{idx}")
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (cr, cg, cb, 1.0)
        if is_neon:
            bsdf.inputs["Emission Color"].default_value = (cr, cg, cb, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 3.8 if light_name != "blackout" else 4.5
            bsdf.inputs["Roughness"].default_value = 0.2
        elif is_water:
            bsdf.inputs["Metallic"].default_value = 0.12
            bsdf.inputs["Roughness"].default_value = 0.08
            if "Coat Weight" in bsdf.inputs:
                bsdf.inputs["Coat Weight"].default_value = 0.65
        else:
            bsdf.inputs["Metallic"].default_value = 0.35
            bsdf.inputs["Roughness"].default_value = 0.48
        if alpha > 0.05:
            bsdf.inputs["Alpha"].default_value = max(0.12, 1.0 - alpha)
        obj.data.materials.append(mat)

    print(f"LOADED_CSV: {csv_path.name} parts={part_count} batches={len(buckets)} light={light_name}")
    return scene

def make_camera(scene):
    cd = bpy.data.cameras.new("QACam")
    co = bpy.data.objects.new("QACam", cd)
    scene.collection.objects.link(co)
    scene.camera = co
    return co, cd

def aim_cam(co, cd, pos_rbx, look_rbx, fov_deg):
    p = rbx_to_bl_pos(*pos_rbx)
    t = rbx_to_bl_pos(*look_rbx)
    co.location = p
    co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"
    cd.angle = math.radians(fov_deg)

def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--csv", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--light", default="night_rain")
    ap.add_argument("--cams", default="", help="Comma-separated camera keys from CAMERAS")
    ap.add_argument("--width", type=int, default=1152)
    ap.add_argument("--height", type=int, default=648)
    ap.add_argument("--samples", type=int, default=8)
    ap.add_argument("--prefix", default="")
    ap.add_argument("--walkthrough", default="", help="Optional MP4 path for continuous Shanghai walkthrough")
    args = ap.parse_args(argv)

    scene = load_csv_into_blender(Path(args.csv), args.light)
    co, cd = make_camera(scene)

    out_dir = Path(args.out).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = args.width
    scene.render.resolution_y = args.height
    scene.render.image_settings.file_format = "PNG"

    for key in [k.strip() for k in args.cams.split(",") if k.strip() and k.strip() in CAMERAS]:
        spec = CAMERAS[key]
        aim_cam(co, cd, spec["pos"], spec["look"], spec["fov"])
        fname = f"{args.prefix}{key}.png"
        scene.render.filepath = str(out_dir / fname)
        bpy.ops.render.render(write_still=True)
        print(f"RENDERED_CAM: {fname}")

    if args.walkthrough:
        # Continuous 4-second walkthrough (60f @ 15fps) from Dock 07 hangar -> worker door -> convoy -> Boss dock
        wp_path = Path(args.walkthrough).resolve()
        wp_path.parent.mkdir(parents=True, exist_ok=True)
        waypoints = [
            (1, (0, 14, 158), (0, 15, -60), 64),
            (16, (2, 17, 130), (6, 15, -40), 64),
            (32, (-22, 23, 114), (22, 12, 58), 64),
            (46, (-36, 27, 40), (14, 18, -120), 64),
            (60, (-86, 34, 18), (22, 22, -140), 64),
        ]
        scene.frame_start = 1
        scene.frame_end = 60
        scene.render.fps = 15
        for f, pos, look, fov in waypoints:
            aim_cam(co, cd, pos, look, fov)
            co.keyframe_insert("location", frame=f)
            co.keyframe_insert("rotation_euler", frame=f)
        scene.render.resolution_x = 800
        scene.render.resolution_y = 450
        if hasattr(scene.render.image_settings, "media_type"):
            scene.render.image_settings.media_type = "VIDEO"
        scene.render.image_settings.file_format = "FFMPEG"
        scene.render.ffmpeg.format = "MPEG4"
        scene.render.ffmpeg.codec = "H264"
        scene.render.ffmpeg.constant_rate_factor = "MEDIUM"
        scene.render.filepath = str(wp_path)
        scene.render.engine = "BLENDER_EEVEE"
        if hasattr(scene.eevee, "taa_render_samples"):
            scene.eevee.taa_render_samples = 4
        if hasattr(scene.eevee, "use_raytracing"):
            scene.eevee.use_raytracing = False
        if hasattr(scene.eevee, "use_shadows"):
            scene.eevee.use_shadows = False
        bpy.ops.render.render(animation=True)
        print(f"RENDERED_WALKTHROUGH: {wp_path.name} ({wp_path.stat().st_size} B)")

if __name__ == "__main__":
    main()
