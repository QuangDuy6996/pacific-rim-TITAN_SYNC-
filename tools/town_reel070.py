"""Draws what tools/town_run070.luau recorded: both bodies with their own meshes, the town as the boxes the game has. A picture of Blender, not of Roblox.

blender -b --factory-startup -P tools/town_reel070.py -- <run.json> <out prefix> <width> <x y z of the eye> <x y z it looks at> <fov>      in studs, as in the game
"""
import bpy, json, math, sys
import numpy as np
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
a = sys.argv[sys.argv.index("--") + 1:]
shots, prefix, width, eye, aim, fov = json.loads(Path(a[0]).read_text()), a[1], int(a[2]), a[3:6], a[6:9], float(a[9])
AX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # game -> blender, as in mech_reel050.py
to = AX.inverted()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene, bodies = bpy.context.scene, []
for b in shots[0]["bodies"]:
    name, level = b["model"], f"{b['model']}_LOD0"
    with bpy.data.libraries.load(str(ROOT / "assets_local/game" / name / f"{name}_game.blend")) as (have, want):
        want.collections, want.objects = [level], [f"{name}_Joints"]
    arm = want.objects[0]
    if arm.name not in scene.collection.objects:
        scene.collection.objects.link(arm)
    scene.collection.children.link(want.collections[0])
    for o in want.collections[0].objects:
        o.hide_render = "@" in o.name
    arm.scale = (b["scale"],) * 3
    bodies.append((arm, {q.name: q.matrix_local.copy() for q in arm.data.bones}))

mat = bpy.data.materials.new("Town")
mat.use_nodes = True
tree, bsdf = mat.node_tree, mat.node_tree.nodes["Principled BSDF"]
tint = tree.nodes.new("ShaderNodeAttribute")
tint.attribute_name = "Tint"
tree.links.new(tint.outputs["Color"], bsdf.inputs["Base Color"])
tree.links.new(tint.outputs["Color"], bsdf.inputs["Emission Color"])
tree.links.new(tint.outputs["Alpha"], bsdf.inputs["Emission Strength"])
bsdf.inputs["Roughness"].default_value = 0.75
CUBE = np.array([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])
FACES = np.array([(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
world = bpy.data.worlds.new("Sky")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value, world.node_tree.nodes["Background"].inputs[1].default_value = (0.5, 0.58, 0.68, 1), 0.7
for energy, color, turn in ((3.4, (1, 0.93, 0.84), (50, -14, 215)), (1.0, (0.7, 0.82, 1), (62, 0, 30))):
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    scene.collection.objects.link(sun)
    sun.data.energy, sun.data.color, sun.rotation_euler = energy, color, [math.radians(v) for v in turn]
cam = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
scene.collection.objects.link(cam)
scene.camera, cam.data.clip_end = cam, 3000
at, target = (to @ Vector([float(v) for v in p]) for p in (eye, aim))
cam.matrix_world = Matrix.Translation(at) @ (target - at).to_track_quat("-Z", "Y").to_matrix().to_4x4()
cam.data.angle = math.radians(fov)
r = scene.render
r.engine, r.resolution_x, r.resolution_y = "BLENDER_EEVEE", width, width * 9 // 16
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
r.image_settings.file_format, r.image_settings.quality = "JPEG", 90
town = None
for shot in shots:
    if town:
        bpy.data.objects.remove(town)
    n = len(shot["boxes"])
    cf, size = np.array([b[0] for b in shot["boxes"]]), np.array([b[1] for b in shot["boxes"]])
    p = np.einsum("nij,nkj->nki", cf[:, 3:].reshape(n, 3, 3), CUBE[None] * size[:, None]) + cf[:, None, :3]
    p = p @ np.array(to).T
    mesh = bpy.data.meshes.new("Town")
    mesh.from_pydata(p.reshape(-1, 3), [], (FACES[None] + np.arange(n)[:, None, None] * 8).reshape(-1, 4).tolist())
    paint = np.array([[*(np.array(b[2]) ** 2.2), b[3] * 1.5] for b in shot["boxes"]], np.float32).repeat(24, 0)
    mesh.color_attributes.new("Tint", "FLOAT_COLOR", "CORNER").data.foreach_set("color", paint.ravel())
    mesh.materials.append(mat)
    town = bpy.data.objects.new("Town", mesh)
    scene.collection.objects.link(town)
    for (arm, basis), b in zip(bodies, shot["bodies"]):
        for name, c in b["joints"].items():
            if name not in basis:
                continue
            R = to @ Matrix((c[3:6], c[6:9], c[9:12])) @ AX
            deform = Matrix.Translation(to @ Vector(c[:3]) / b["scale"]) @ R.to_4x4() @ Matrix.Translation(-basis[name].to_translation())
            arm.pose.bones[name].matrix_basis = basis[name].inverted() @ deform @ basis[name]
    r.filepath = f"{prefix}_{shot['t']:.2f}.jpg"
    bpy.ops.render.render(write_still=True)
print("TOWN", len(shots), "pictures")
