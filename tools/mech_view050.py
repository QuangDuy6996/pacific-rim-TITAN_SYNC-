"""Neutral pictures of one mech, always from the same cameras and lights, whatever its size in the file.

blender -b -Y --factory-startup -P tools/mech_view050.py -- <file.blend> <out prefix> [look|shape|both] [views] [keep] [object]

views   letters out of q (three quarter), f (front), s (side), b (back), r (rear three quarter); all when left out
keep    comma list of object names to draw; whatever the file shows when left out or -
object  close picture of this object instead of the whole mech
look    pictures in white light, shape: black on a pale ground
"""
import bpy, math, sys
from mathutils import Matrix, Vector

a = sys.argv[sys.argv.index("--") + 1:]
file, out = a[0], a[1]
what = a[2] if len(a) > 2 else "both"
views = a[3] if len(a) > 3 and a[3] != "-" else "qfsbr"
keep = set(a[4].split(",")) if len(a) > 4 and a[4] != "-" else None
close = a[5] if len(a) > 5 else None
YAW = {"q": -38, "f": 0, "s": -90, "b": 180, "r": 142}
bpy.ops.wm.open_mainfile(filepath=file, use_scripts=False)
s = bpy.context.scene
for o in list(s.objects):
    if o.type in ("LIGHT", "CAMERA"):
        bpy.data.objects.remove(o)
    elif o.type == "ARMATURE":
        o.data.pose_position = "REST"
for o in s.objects:  # layers of a working file that only its author needs
    if o.type == "MESH" and (o.hide_get() or not o.visible_get()):
        o.hide_render = True
bpy.context.view_layer.update()
shown = []
for o in s.objects:
    if o.type == "MESH":
        if keep is not None:
            o.hide_render = o.name not in keep
        if not o.hide_render:
            shown.append(o)
dg = bpy.context.evaluated_depsgraph_get()
lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
for o in ([bpy.data.objects[close]] if close else shown):
    e = o.evaluated_get(dg)
    m = e.to_mesh()
    for v in m.vertices:
        c = o.matrix_world @ v.co
        lo, hi = Vector(map(min, lo, c)), Vector(map(max, hi, c))
    e.to_mesh_clear()
tall, mid = hi.z - lo.z, Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2))
k = tall / 10  # everything below is for a mech ten metres tall
print("VIEW box", [round(x / k, 2) for x in hi - lo], "of 10 tall")
s.render.engine = "BLENDER_EEVEE"
s.eevee.taa_render_samples = 24
s.view_settings.view_transform = "Standard" if what == "shape" else "AgX"
s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = 760, 900, 100
s.render.film_transparent = False
w = bpy.data.worlds.new("Neutral")
s.world = w
w.use_nodes = True
back = w.node_tree.nodes["Background"]
for m in bpy.data.materials:
    n = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
    if n and not n.inputs["Emission Strength"].is_linked:
        n.inputs["Emission Strength"].default_value = min(n.inputs["Emission Strength"].default_value, 1.5)
lights = []
rig = bpy.data.objects.new("Look", None)
s.collection.objects.link(rig)
rig.location = mid
for at, power, size in (((-13, -20, 15), 7600, 7), ((17, -9, 5), 2300, 12), ((6, 20, 16), 5200, 7)):
    d = bpy.data.lights.new("Neutral", "AREA")
    d.energy, d.size = power * k * k, size * k
    o = bpy.data.objects.new("Neutral", d)
    o.matrix_world = Matrix.Translation(Vector(at) * k) @ (-Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    o.parent = rig
    s.collection.objects.link(o)
    lights.append(o)
cam = bpy.data.objects.new("View", bpy.data.cameras.new("View"))
cam.data.type, cam.data.lens, cam.data.clip_end = "PERSP", 90, 200 * k
s.collection.objects.link(cam)
s.camera = cam
black = bpy.data.materials.new("Black")
black.use_nodes = True
black.node_tree.nodes.clear()
em, end = black.node_tree.nodes.new("ShaderNodeEmission"), black.node_tree.nodes.new("ShaderNodeOutputMaterial")
em.inputs[0].default_value = (0, 0, 0, 1)
black.node_tree.links.new(em.outputs[0], end.inputs[0])
for kind in (("look", "shape") if what == "both" else (what,)):
    flat = kind == "shape"
    s.view_layers[0].material_override = black if flat else None
    s.view_settings.view_transform = "Standard" if flat else "AgX"
    back.inputs[0].default_value = (0.86, 0.86, 0.86, 1) if flat else (0.6, 0.6, 0.6, 1)
    back.inputs[1].default_value = 1 if flat else 0.7
    for v in views:
        yaw = math.radians(YAW[v])
        at = mid + Vector((math.sin(yaw) * 34, -math.cos(yaw) * 34, 0 if v in "fsb" else 3)) * k
        cam.matrix_world = Matrix.Translation(at) @ (mid - at).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        rig.rotation_euler.z = 0 if v in "qfs" else math.pi
        s.render.filepath = f"{out}_{kind}_{v}.png"
        bpy.ops.render.render(write_still=True)
