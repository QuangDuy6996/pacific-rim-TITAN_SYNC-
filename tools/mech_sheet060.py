"""One picture of many moves: a row for each, time to the right. Shapes only (workbench), to judge weight and to find limbs that go wrong.

blender -b --factory-startup -P tools/mech_sheet060.py -- <poses.json> <out.png> [side|three|front] [cell width] [level of detail, 2]
"""
import bpy, json, math, sys
import numpy as np
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
a = sys.argv[sys.argv.index("--") + 1:]
run, out, view, cell = json.loads(Path(a[0]).read_text()), a[1], a[2] if len(a) > 2 else "three", int(a[3]) if len(a) > 3 else 200
AX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
to, K, order, model = AX.inverted(), run["scale"], run["joints"], run["model"]
bpy.ops.wm.open_mainfile(filepath=str(ROOT / "assets_local" / "game" / model / f"{model}_game.blend"))
scene, arm = bpy.context.scene, bpy.data.objects[f"{model}_Joints"]
LOD = int(a[4]) if len(a) > 4 else 2  # the plain shape is enough here
for level in {0, 1, 2} - {LOD}:
    for o in list(bpy.data.collections[f"{model}_LOD{level}"].objects):
        bpy.data.objects.remove(o)
def show(layer, name):
    if layer.name == name:
        layer.exclude = layer.hide_viewport = layer.collection.hide_viewport = layer.collection.hide_render = False
    for c in layer.children:
        show(c, name)


show(bpy.context.view_layer.layer_collection, f"{model}_LOD{LOD}")
bodies = []
for o in bpy.data.collections[f"{model}_LOD{LOD}"].objects:
    o.hide_render = "@" in o.name
    if not o.hide_render:
        bodies.append(o)
arm.scale = (K, K, K)
rest = {b.name: b.head_local.copy() for b in arm.data.bones}
basis = {b.name: b.matrix_local.copy() for b in arm.data.bones}
back = {n: m.inverted() for n, m in basis.items()}
bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, -0.03))
floor = bpy.context.object
floor.color = (0.32, 0.34, 0.36, 1)
for o in bodies:
    o.color = (0.72, 0.74, 0.78, 1)
r = scene.render
r.engine = "BLENDER_WORKBENCH"
s = scene.display.shading
s.light, s.color_type, s.show_cavity, s.show_shadows, s.shadow_intensity = "STUDIO", "OBJECT", True, True, 0.45
scene.display.render_aa = "5"
r.resolution_x, r.resolution_y, r.resolution_percentage = cell, cell * 3 // 4, 100
r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGB"
scene.view_settings.view_transform = "Standard"
cam = bpy.data.objects.new("Sheet", bpy.data.cameras.new("Sheet"))
scene.collection.objects.link(cam)
scene.camera, cam.data.clip_end = cam, 2000
at = {"side": (62, 9, -1), "three": (40, 17, -44), "front": (2, 12, -62)}[view]
goal = to @ Vector((0, 9.5, 0))
eye = to @ Vector(at)
cam.matrix_world = Matrix.Translation(eye) @ (goal - eye).to_track_quat("-Z", "Y").to_matrix().to_4x4()
cam.data.angle = math.radians(47)
tmp = Path(out).with_suffix(".cell.png")
h = cell * 3 // 4
sheet = None
for y, row in enumerate(run["rows"]):
    for x, shot in enumerate(row["shots"]):
        for name, c in zip(order, shot["j"]):
            pb = arm.pose.bones.get(name)
            if not pb: continue
            p = to @ Vector(c[:3])
            turn = to @ Matrix((c[3:6], c[6:9], c[9:12])) @ AX
            deform = Matrix.Translation(p / K) @ turn.to_4x4() @ Matrix.Translation(-rest[name])
            pb.matrix_basis = back[name] @ deform @ basis[name]
        r.filepath = str(tmp)
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(str(tmp), check_existing=False)
        px = np.empty(cell * h * 4, np.float32)
        im.pixels.foreach_get(px)
        bpy.data.images.remove(im)
        px = px.reshape(h, cell, 4)[::-1]
        if sheet is None:
            sheet = np.ones((len(run["rows"]) * h, len(row["shots"]) * cell, 4), np.float32)
        px[0], px[:, 0] = 0, 0
        sheet[y * h:(y + 1) * h, x * cell:(x + 1) * cell] = px
im = bpy.data.images.new("Sheet", sheet.shape[1], sheet.shape[0])
im.pixels.foreach_set(sheet[::-1].ravel())
im.filepath_raw, im.file_format = out, "PNG"
im.save()
tmp.unlink()
print("SHEET", out, sheet.shape[:2], ", ".join(row["name"] for row in run["rows"]))
