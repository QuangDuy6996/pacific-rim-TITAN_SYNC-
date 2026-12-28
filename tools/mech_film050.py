"""Films the playable sequence of TS01, TITAN SYNC's own mech, from the joints tools/mech_sequence050.luau recorded.

blender -b --factory-startup -P tools/mech_film050.py -- render <sequence.json> <frames dir> <side|play> [step] [first] [last]
blender -b --factory-startup -P tools/mech_film050.py -- join <frames dir> <side|play> <out.mp4>

side: the camera never moves, and a red mark lies where each foot came down, so a sliding foot shows at once.
play: the player's own camera. The dark post stands where the foe is; it is a stand-in, not the foe's model.
Nothing in art/ is changed. Pictures that exist are skipped, so a render can be stopped and started again.
"""
import sys
from pathlib import Path

own = sys.argv[sys.argv.index("--") + 1:]
source = (Path(__file__).parent / "hero_rc040.py").read_text(encoding="utf-8")
sys.argv = sys.argv[:sys.argv.index("--") + 1] + ["none"]
__file__ = str(Path(__file__).resolve().parent / "hero_rc040.py")
exec(compile(source[:source.index('\nif mode == "build"')], "hero_rc040.py", "exec"))


def film(path, folder, shot, step, first, last):
    frames = json.loads(Path(path).read_text(encoding="utf-8"))["clips"]["Sequence"]
    bpy.ops.wm.open_mainfile(filepath=str(TARGET))
    scene, rig = bpy.context.scene, bpy.data.objects["TS01_RC_Rig"]
    rig.hide_render = True
    rig.animation_data_clear()
    rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    for m in bpy.data.materials:
        node = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
        if node:
            node.inputs["Emission Strength"].default_value *= 0.22
    stage(scene)
    bpy.ops.mesh.primitive_plane_add(size=8000, location=(0, 0, -0.05))  # the tiled deck ends in sight of the player's camera
    far = bpy.context.object

    def plain(name, base, rough):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        node = mat.node_tree.nodes["Principled BSDF"]
        node.inputs["Base Color"].default_value, node.inputs["Roughness"].default_value = (*base, 1), rough
        return mat

    far.data.materials.append(plain("Far", (0.36, 0.38, 0.39), 0.9))
    spot = lambda x, y, z=0.0: AXES @ Vector((x, y, z)) / STUDS
    bpy.ops.mesh.primitive_cylinder_add(radius=1.0, depth=9, vertices=24)
    post = bpy.context.object
    post.data.materials.append(plain("Post", (0.09, 0.1, 0.12), 0.7))
    red = plain("Mark", (0.9, 0.04, 0.03), 0.6)
    for side in "LR":  # one mark per landing, at the outer edge of the sole and level with the ankle
        held = None
        for f in frames:
            j = f["joints"][f"Foot_{side}"]
            down = j[7] > 0.9995 and j[1] < 2.02
            if down and (held is None or abs(j[2] - held) > 0.6):
                held = j[2]
                at = spot(j[0], 0, j[2])
                bpy.ops.mesh.primitive_cube_add(size=1, location=(at.x, at.y, 0.02))
                bpy.context.object.scale = (5.4, 0.07, 0.03)
                bpy.context.object.data.materials.append(red)

    r = scene.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x, r.resolution_y, r.resolution_percentage = *CLEAR, 100
    r.use_persistent_data = True
    r.image_settings.file_format, r.image_settings.color_mode, r.image_settings.compression = "PNG", "RGB", 30
    scene.eevee.taa_render_samples, scene.eevee.use_raytracing = 8, False
    scene.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("Film", bpy.data.cameras.new("Film"))
    scene.collection.objects.link(cam)
    scene.camera, cam.data.clip_end, cam.data.sensor_fit = cam, 500, "VERTICAL"
    if shot == "side":
        middle = spot(0, 0, 20)
        at = Vector((middle.x - 31, middle.y, 3.4))  # the mech's right side: the leading foot and the fist are on it
        cam.matrix_world = Matrix.Translation(at) @ (Vector((middle.x, middle.y, 4.9)) - at).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        cam.data.angle_y = math.radians(27)

    out = Path(folder) / shot
    out.mkdir(parents=True, exist_ok=True)
    for n in range(first, min(last, len(frames)) + 1, step):
        file = out / f"{n:04d}.png"
        if file.exists():
            continue
        f = frames[n - 1]
        for b in rig.data.bones:  # parents come first
            if b.name == "Root":
                pose = Matrix.Translation(blender_frame(f["joints"]["Pelvis"]).translation * Vector((1, 1, 0))) @ rest["Root"].to_3x3().to_4x4()
            else:
                pose = blender_frame(f["joints"][b.name]) @ rest[b.name].to_3x3().to_4x4()
            pb = rig.pose.bones[b.name]
            pb["_"] = 0
            WORLD[b.name] = pose
            up = b.parent
            local = rest[b.name].inverted() @ pose if up is None else (rest[up.name].inverted() @ rest[b.name]).inverted() @ (WORLD[up.name].inverted() @ pose)
            pb.rotation_mode = "QUATERNION"
            pb.location, pb.rotation_quaternion = local.translation, local.to_quaternion()
        at = spot(f["foe"][0], 0, f["foe"][1])
        post.location = (at.x, at.y, 4.5)
        if shot == "play":
            c = f["cam"]
            cam.matrix_world = Matrix.Translation(AXES @ Vector(c[:3]) / STUDS) @ (AXES @ Matrix((c[3:6], c[6:9], c[9:12]))).to_4x4()
            cam.data.angle_y = math.radians(c[12])
        r.filepath = str(file)
        bpy.ops.render.render(write_still=True)
    print("FILM", shot, "done", flush=True)


WORLD = {}
if own[0] == "render":
    more = [int(v) for v in own[4:]]
    film(own[1], own[2], own[3], *(more + [1, 1, 9999][len(more):]))
elif own[0] == "join":
    captions = {"side": "TS01 · camera ngang cố định, vạch đỏ là chỗ chân đặt xuống", "play": "TS01 · camera người chơi"}
    count = len(list((Path(own[1]) / own[2]).glob("*.png")))
    SHOTS = [(own[2], "Sequence", 1, count, captions[own[2]])]
    join(own[1], own[3])
