"""Pictures from one stretch of a video at a chosen rate, for looking at here only (Blender has the decoder, this machine has no FFmpeg).

blender -b --factory-startup -P tools/video_grab060.py -- <video> <folder> <width> <first s> <last s> <pictures a second>      f_00001.jpg is the first frame of the film; tools/video_sheet050.py reads the folder
"""
import bpy, sys
a = sys.argv[sys.argv.index("--") + 1:]
c = bpy.data.movieclips.load(a[0]); w, h = c.size; fps = c.fps; n = c.frame_duration
sc = bpy.context.scene; ed = sc.sequence_editor_create()
s = (ed.strips if hasattr(ed, "strips") else ed.sequences).new_movie("m", a[0], 1, 1)
k, r = int(a[2]) / w, sc.render
r.resolution_x, r.resolution_y, r.resolution_percentage = int(a[2]), round(h * k / 2) * 2, 100
s.transform.scale_x = s.transform.scale_y = k
s.transform.filter = "BOX" if k < 0.6 else "BILINEAR"
sc.view_settings.view_transform = "Standard"
r.image_settings.file_format, r.image_settings.quality = "JPEG", 86
sc.frame_step = max(1, round(fps / float(a[5])))
sc.frame_start, sc.frame_end = max(1, round(float(a[3]) * fps) + 1), min(n, round(float(a[4]) * fps) + 1)
r.filepath = a[1] + "/f_#####"
bpy.ops.render.render(animation=True)
print("GRAB", a[1], round(fps, 3), sc.frame_step, len(range(sc.frame_start, sc.frame_end + 1, sc.frame_step)))
