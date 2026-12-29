"""Renders flagship 21_FullCityDestructionShowcase.mp4 directly inside our REAL Shanghai_World060.blend
city scene (dense illuminated Pudong skyline, wet reflections, Hero Mech, AssetLab060 emergency vehicles,
translucent burst hydrant jet, crushed cars, evacuating crowd & rain) with a smooth crane camera sweep!
"""
import math
import time
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path.cwd().resolve()
SH_BL = ROOT / "art" / "world060" / "blender" / "Shanghai_World060.blend"
OUT_MP4 = ROOT / "renders" / "world060" / "videos" / "21_FullCityDestructionShowcase.mp4"
OUT_KEY = ROOT / "renders" / "world060" / "videos" / "21_FullCityDestructionShowcase_keyframe.png"

t0 = time.time()
bpy.ops.wm.open_mainfile(filepath=str(SH_BL))
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 8
sc.cycles.use_adaptive_sampling = True
sc.cycles.adaptive_threshold = 0.06
sc.cycles.max_bounces = 2
sc.cycles.diffuse_bounces = 1
sc.cycles.glossy_bounces = 1
sc.cycles.transparent_max_bounces = 6
sc.cycles.use_light_tree = False
sc.cycles.use_denoising = True
if hasattr(sc.render, "compositor_device"):
    sc.render.compositor_device = "CPU"
sc.render.resolution_x = 640
sc.render.resolution_y = 360
sc.render.fps = 12
sc.frame_start = 1
sc.frame_end = 24
sc.view_settings.view_transform = "AgX"
sc.view_settings.exposure = 0.28

cam = sc.camera or bpy.data.objects.get("SHCam")
if cam is None:
    cam = bpy.data.objects.new("SHCam", bpy.data.cameras.new("SHCam"))
    sc.collection.objects.link(cam)
sc.camera = cam
cam.data.lens_unit = "FOV"
cam.data.angle = math.radians(62)
cam.data.clip_end = 2000.0
cam.animation_data_clear()

# Dramatic 3-point crane sweep: Low street near emergency trucks -> sweeping right & rising past Mech -> Combat overview
waypoints = [
    ( 1, (  6.0, -74.0,  3.8), ( -1.5,   6.0, 15.0)),
    (12, ( -7.5, -62.0,  7.5), (  1.0,  14.0, 16.5)),
    (24, ( 16.0, -52.0, 15.5), ( -3.0, -14.0, 12.5)),
]
for fr, loc, tgt in waypoints:
    p, t = Vector(loc), Vector(tgt)
    cam.location = p
    cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cam.keyframe_insert("location", frame=fr)
    cam.keyframe_insert("rotation_euler", frame=fr)

sc.render.image_settings.media_type = "VIDEO"
sc.render.image_settings.file_format = "FFMPEG"
sc.render.ffmpeg.format = "MPEG4"
sc.render.ffmpeg.codec = "H264"
sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
sc.render.filepath = str(OUT_MP4)
bpy.ops.render.render(animation=True)

sc.frame_set(12)
sc.render.image_settings.media_type = "IMAGE"
sc.render.image_settings.file_format = "PNG"
sc.render.filepath = str(OUT_KEY)
bpy.ops.render.render(write_still=True)
print(f"HERO_SHOWCASE_OK: {OUT_MP4.name} ({OUT_MP4.stat().st_size//1024} KB) in {time.time()-t0:.1f}s", flush=True)
