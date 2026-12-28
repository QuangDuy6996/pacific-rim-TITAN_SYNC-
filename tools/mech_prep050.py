"""A light working copy of a downloaded, rigged mech. The download is only read.

blender -b -Y --factory-startup -P tools/mech_prep050.py -- <source.blend> <copy.blend> [pixels]

Pictures shrink to `pixels` (1024), those nothing uses go, embedded scripts go. Everything stays in assets_local.
"""
import bpy, sys

a = sys.argv[sys.argv.index("--") + 1:]
pixels = int(a[2]) if len(a) > 2 else 1024
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.open_mainfile(filepath=a[0], use_scripts=False)
for t in list(bpy.data.texts):
    print("PREP dropped script", t.name)
    bpy.data.texts.remove(t)
used = {n.image for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image}
for im in list(bpy.data.images):
    if im.type != "IMAGE":
        continue
    if im not in used:
        print("PREP dropped picture nothing uses", im.name, "missing" if not im.packed_file else "")
        bpy.data.images.remove(im)
        continue
    if not im.has_data and im.size[0] == 0:
        print("PREP MISSING", im.name, im.filepath)
        continue
    if max(im.size) > pixels:
        k = pixels / max(im.size)
        im.scale(round(im.size[0] * k), round(im.size[1] * k))
        im.pack()
    im.buffers_free()
bpy.ops.wm.save_as_mainfile(filepath=a[1], compress=True, copy=False)
print("PREP saved", a[1])
