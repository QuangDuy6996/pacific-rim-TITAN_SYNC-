"""Takes pictures out of a video, as Blender has the decoder and this machine has no FFmpeg.

blender -b --factory-startup -P tools/video_frames050.py -- <video> <folder> <width> [first last]     every frame as f_00001.jpg; prints size, rate, length
"""
import bpy, sys
a = sys.argv[sys.argv.index("--") + 1:]
c = bpy.data.movieclips.load(a[0])
w, h = c.size
print("CLIP", w, h, round(c.fps, 3), c.frame_duration, flush=True)
if len(a) > 1:
    sc = bpy.context.scene
    ed = sc.sequence_editor_create()
    s = (ed.strips if hasattr(ed, "strips") else ed.sequences).new_movie("m", a[0], 1, 1)
    k, r = int(a[2]) / w, sc.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = int(a[2]), round(h * k / 2) * 2, 100
    s.transform.scale_x = s.transform.scale_y = k
    s.transform.filter = "BOX" if k < 0.6 else "BILINEAR"
    sc.view_settings.view_transform = "Standard"
    r.image_settings.file_format, r.image_settings.quality = "JPEG", 88
    sc.frame_start, sc.frame_end = (int(a[3]), int(a[4])) if len(a) > 4 else (1, c.frame_duration)
    r.filepath = a[1] + "/f_#####"
    bpy.ops.render.render(animation=True)
