"""Render TITAN SYNC World050 Alpha 0.6.0 Showcase Stills (T01-T07), 10 Group-D Prototype Previews
(D01-D10), Destruction Demo Video, Weather/Time Transition Video, and Consolidated Project Showcase MP4
using Blender 5.3 fast EEVEE + Blender Video Sequence Editor (VSE) — single process, CPU/RAM friendly!
"""
import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
REP_DIR = ROOT / "reports"
ART_DIR = ROOT / "art" / "world050"
SHOW_DIR = ART_DIR / "showcase"
PROTO_DIR = ART_DIR / "prototypes"
SHOW_DIR.mkdir(parents=True, exist_ok=True)
PROTO_DIR.mkdir(parents=True, exist_ok=True)

def rbx_to_bl_pos(x, y, z):
    return Vector((x, -z, y))

def rbx_to_bl_mat(row):
    px, py, pz = row[0], row[1], row[2]
    r00, r01, r02 = row[3], row[4], row[5]
    r10, r11, r12 = row[6], row[7], row[8]
    r20, r21, r22 = row[9], row[10], row[11]
    P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    M = Matrix(((r00, r01, r02, px), (r10, r11, r12, py), (r20, r21, r22, pz), (0, 0, 0, 1)))
    return P @ M @ P.inverted()

LIGHT_MOODS = {
    "night_rain": ((0.02, 0.04, 0.08), 1.2, (0.60, 0.78, 1.0), 1.6, (52, 0, -35)),
    "sunset":     ((0.36, 0.19, 0.16), 1.4, (1.0, 0.62, 0.34), 3.0, (70, 0, -48)),
    "overcast":   ((0.36, 0.42, 0.50), 1.6, (0.88, 0.92, 0.96), 2.4, (48, 0, -40)),
    "ny_dusk":    ((0.28, 0.21, 0.24), 1.3, (1.0, 0.68, 0.42), 2.8, (66, 0, -55)),
    "halong":     ((0.24, 0.40, 0.45), 1.5, (0.90, 0.96, 0.94), 2.5, (54, 0, 32)),
    "storm":      ((0.08, 0.12, 0.16), 0.9, (0.55, 0.68, 0.78), 1.2, (58, 0, 22)),
    "hangar":     ((0.06, 0.09, 0.13), 1.1, (0.85, 0.92, 1.0), 2.0, (46, 0, -25)),
}

def load_scene(csv_path: Path, mood: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.context.preferences.filepaths.save_version = 0

    sky, sky_s, sun_c, sun_s, sun_r = LIGHT_MOODS.get(mood, LIGHT_MOODS["night_rain"])
    world = bpy.data.worlds.new("W")
    sc.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (*sky, 1.0)
    bg.inputs[1].default_value = sky_s

    sd = bpy.data.lights.new("Sun", type="SUN")
    sd.color = sun_c
    sd.energy = sun_s
    so = bpy.data.objects.new("Sun", sd)
    sc.collection.objects.link(so)
    so.rotation_euler = Euler(tuple(math.radians(a) for a in sun_r), "XYZ")

    buckets = {}
    for line in csv_path.read_text(encoding="utf-8").splitlines():
        if not line.strip(): continue
        vals = [float(x) for x in line.split(",")]
        if len(vals) < 20: continue
        sx, sy, sz = vals[12], vals[13], vals[14]
        cr, cg, cb = vals[15], vals[16], vals[17]
        is_neon = int(vals[18]) == 1
        shape = int(vals[19])
        alpha = vals[20] if len(vals) >= 21 else 0.0
        if alpha >= 0.95: continue
        is_water = (not is_neon) and (vals[1] <= 0.15) and (cb > cr + 0.08) and (cg > cr + 0.03) and (cb < 0.72)
        key = (round(cr, 2), round(cg, 2), round(cb, 2), is_neon, round(alpha, 1), is_water)
        if key not in buckets: buckets[key] = bmesh.new()
        bm = buckets[key]
        mx = rbx_to_bl_mat(vals)
        if shape == 1:
            bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1.0, matrix=mx @ Matrix.Diagonal((sx * 0.5, sz * 0.5, sy * 0.5, 1.0)))
        elif shape == 2:
            rot_x = Euler((0, math.pi / 2, 0), "XYZ").to_matrix().to_4x4()
            bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=14, radius1=1.0, radius2=1.0, depth=1.0, matrix=mx @ Matrix.Diagonal((sx, sz * 0.5, sy * 0.5, 1.0)) @ rot_x)
        else:
            bmesh.ops.create_cube(bm, size=1.0, matrix=mx @ Matrix.Diagonal((sx, sz, sy, 1.0)))

    for idx, ((cr, cg, cb, is_neon, alpha, is_water), bm) in enumerate(buckets.items()):
        me = bpy.data.meshes.new(f"B{idx}")
        bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(f"B{idx}", me)
        sc.collection.objects.link(ob)
        mt = bpy.data.materials.new(f"M{idx}")
        mt.use_nodes = True
        bsdf = mt.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (cr, cg, cb, 1.0)
        if is_neon:
            bsdf.inputs["Emission Color"].default_value = (cr, cg, cb, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 3.6
            bsdf.inputs["Roughness"].default_value = 0.2
        elif is_water:
            bsdf.inputs["Metallic"].default_value = 0.15
            bsdf.inputs["Roughness"].default_value = 0.10
        else:
            bsdf.inputs["Metallic"].default_value = 0.30
            bsdf.inputs["Roughness"].default_value = 0.52
        if alpha > 0.05:
            bsdf.inputs["Alpha"].default_value = max(0.15, 1.0 - alpha)
        ob.data.materials.append(mt)

    sc.render.engine = "BLENDER_EEVEE"
    if hasattr(sc.eevee, "taa_render_samples"): sc.eevee.taa_render_samples = 6
    if hasattr(sc.eevee, "use_raytracing"): sc.eevee.use_raytracing = False
    if hasattr(sc.eevee, "use_shadows"): sc.eevee.use_shadows = False

    cd = bpy.data.cameras.new("Cam")
    co = bpy.data.objects.new("Cam", cd)
    sc.collection.objects.link(co)
    sc.camera = co
    return sc, co, cd, bg, sd, so

def aim(co, cd, pos, look, fov=64):
    p = rbx_to_bl_pos(*pos)
    t = rbx_to_bl_pos(*look)
    co.location = p
    co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"
    cd.angle = math.radians(fov)

def render_still(csv_name, mood, pos, look, out_path: Path, fov=64, w=960, h=540):
    sc, co, cd, _, _, _ = load_scene(REP_DIR / csv_name, mood)
    aim(co, cd, pos, look, fov)
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    print(f"STILL_OK: {out_path.name}")

def render_mp4_orbit(csv_name, mood, waypoints, out_path: Path, frames=45, fps=15):
    sc, co, cd, bg, sd, so = load_scene(REP_DIR / csv_name, mood)
    sc.frame_start = 1; sc.frame_end = frames; sc.render.fps = fps
    for f, pos, look, fov in waypoints:
        aim(co, cd, pos, look, fov)
        co.keyframe_insert("location", frame=f)
        co.keyframe_insert("rotation_euler", frame=f)
    sc.render.resolution_x = 800; sc.render.resolution_y = 450
    if hasattr(sc.render.image_settings, "media_type"): sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"; sc.render.ffmpeg.codec = "H264"
    sc.render.filepath = str(out_path)
    bpy.ops.render.render(animation=True)
    print(f"VIDEO_OK: {out_path.name} ({out_path.stat().st_size} B)")

def render_weather_time_video(csv_name, out_path: Path):
    """T09: Continuous time-of-day & weather transition (Overcast Day -> Golden Sunset -> Night Rain -> Blackout) on Shanghai!"""
    sc, co, cd, bg, sd, so = load_scene(REP_DIR / csv_name, "overcast")
    sc.frame_start = 1; sc.frame_end = 60; sc.render.fps = 15
    aim(co, cd, (-12, 24, 134), (4, 24, -220), 66)
    co.keyframe_insert("location", frame=1); co.keyframe_insert("rotation_euler", frame=1)
    aim(co, cd, (16, 26, 118), (-4, 24, -220), 66)
    co.keyframe_insert("location", frame=60); co.keyframe_insert("rotation_euler", frame=60)

    stages = [
        (1,  (0.36, 0.42, 0.50, 1.0), 1.6, (0.88, 0.92, 0.96), 2.5, (48, 0, -40)),
        (20, (0.42, 0.21, 0.16, 1.0), 1.5, (1.00, 0.58, 0.28), 3.1, (72, 0, -52)),
        (42, (0.02, 0.04, 0.08, 1.0), 1.1, (0.58, 0.76, 1.00), 1.5, (52, 0, -35)),
        (60, (0.008, 0.014, 0.026, 1.0), 0.5, (0.35, 0.48, 0.72), 0.45, (52, 0, -35)),
    ]
    for f, sky, skys, sunc, suns, sunr in stages:
        bg.inputs[0].default_value = sky; bg.inputs[0].keyframe_insert("default_value", frame=f)
        bg.inputs[1].default_value = skys; bg.inputs[1].keyframe_insert("default_value", frame=f)
        sd.color = sunc; sd.keyframe_insert("color", frame=f)
        sd.energy = suns; sd.keyframe_insert("energy", frame=f)
        so.rotation_euler = Euler(tuple(math.radians(a) for a in sunr), "XYZ")
        so.keyframe_insert("rotation_euler", frame=f)

    sc.render.resolution_x = 800; sc.render.resolution_y = 450
    if hasattr(sc.render.image_settings, "media_type"): sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"; sc.render.ffmpeg.codec = "H264"
    sc.render.filepath = str(out_path)
    bpy.ops.render.render(animation=True)
    print(f"VIDEO_OK: {out_path.name} ({out_path.stat().st_size} B)")

def assemble_master_reel(slides, out_path: Path):
    """T10: Assemble consolidated project environment showcase reel via Blender Video Sequence Editor!"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.sequence_editor_create()
    seq = sc.sequence_editor
    cur_f = 1
    fps = 15
    strips = seq.strips if hasattr(seq, "strips") else seq.sequences
    for pth, dur_f in slides:
        if pth.exists():
            st = strips.new_image(name=pth.stem, filepath=str(pth), channel=1, frame_start=cur_f)
            st.frame_final_duration = dur_f
            cur_f += dur_f
    sc.frame_start = 1; sc.frame_end = max(15, cur_f - 1); sc.render.fps = fps
    sc.render.resolution_x = 960; sc.render.resolution_y = 540
    if hasattr(sc.render.image_settings, "media_type"): sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"; sc.render.ffmpeg.codec = "H264"
    sc.render.filepath = str(out_path)
    bpy.ops.render.render(animation=True)
    print(f"SHOWCASE_REEL_OK: {out_path.name} ({out_path.stat().st_size} B)")

def main():
    # T01–T07 Showcase Stills
    render_still("world050_shanghai_night.csv", "night_rain", (-110, 46, 138), (18, 22, -160), SHOW_DIR / "T01_shanghai_panorama.png", 68)
    render_still("world050_newyork.csv", "ny_dusk", (-56, 38, 128), (10, 30, -180), SHOW_DIR / "T02_newyork_panorama.png", 68)
    render_still("world050_halong.csv", "halong", (-46, 34, 126), (12, 16, -140), SHOW_DIR / "T03_halong_panorama.png", 68)
    render_still("world050_hangar3d.csv", "hangar", (28, 20, 32), (0, 14, -18), SHOW_DIR / "T04_hangar3d.png", 66)
    render_still("world050_shanghai_sunset.csv", "sunset", (0, 18, 146), (0, 24, -220), SHOW_DIR / "T05_shanghai_sunset.png", 66)
    render_still("world050_halong_storm.csv", "storm", (14, 22, 104), (8, 18, -140), SHOW_DIR / "T06_halong_storm.png", 66)
    render_still("world050_shanghai_night.csv", "night_rain", (-84, 28, 108), (-172, 16, 18), SHOW_DIR / "T07_before_destruction.png", 64)
    render_still("world050_shanghai_destroyed.csv", "night_rain", (-84, 28, 108), (-172, 16, 18), SHOW_DIR / "T07_after_destruction.png", 64)

    # 10 Group-D Prototype Previews (D01–D10)
    protos = [
        ("D01_Tokyo", "night_rain"), ("D02_HongKong", "night_rain"), ("D03_SanFrancisco", "ny_dusk"),
        ("D04_Sydney", "overcast"), ("D05_Singapore", "night_rain"), ("D06_Busan", "ny_dusk"),
        ("D07_Dubai", "sunset"), ("D08_TPHCM", "ny_dusk"), ("D09_DaNang", "night_rain"), ("D10_PacificBase", "night_rain"),
    ]
    proto_imgs = []
    for pid, mood in protos:
        out_p = PROTO_DIR / f"proto_{pid}.png"
        render_still(f"world050_proto_{pid}.csv", mood, (18, 24, 118), (0, 32, -260), out_p, 66, w=800, h=450)
        proto_imgs.append(out_p)

    # Videos: Destruction Demo + Weather/Time Demo + Consolidated Project Reel
    render_mp4_orbit(
        "world050_shanghai_destroyed.csv", "night_rain",
        [(1, (-66, 22, 122), (-172, 16, 22), 64), (22, (-92, 30, 88), (-174, 14, 10), 64), (45, (-104, 24, 34), (-170, 14, -14), 64)],
        ART_DIR / "demo_destruction.mp4", frames=45, fps=15,
    )
    render_weather_time_video("world050_shanghai_night.csv", ART_DIR / "demo_weather_time.mp4")

    slides = [
        (SHOW_DIR / "T01_shanghai_panorama.png", 18),
        (SHOW_DIR / "T05_shanghai_sunset.png", 15),
        (SHOW_DIR / "T07_before_destruction.png", 14),
        (SHOW_DIR / "T07_after_destruction.png", 18),
        (SHOW_DIR / "T02_newyork_panorama.png", 18),
        (SHOW_DIR / "T03_halong_panorama.png", 18),
        (SHOW_DIR / "T06_halong_storm.png", 15),
        (SHOW_DIR / "T04_hangar3d.png", 18),
    ] + [(p, 10) for p in proto_imgs]
    assemble_master_reel(slides, ART_DIR / "world050_showcase.mp4")

if __name__ == "__main__":
    main()
