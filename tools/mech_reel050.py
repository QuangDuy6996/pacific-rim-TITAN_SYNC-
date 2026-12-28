"""Draws what tools/mech_run050.luau recorded, with the game-ready model.

blender -b --factory-startup -P tools/mech_reel050.py -- <run.json> <frames dir> <side|front|play|three> [step first last height]
blender -b --factory-startup -P tools/mech_reel050.py -- join <frames dir> <out.mp4> <caption> [frames a second]

side: the camera stands still. A red mark lies where each foot came down, so a sliding foot shows at once. Lines lie 10 studs apart.
Pictures that exist are skipped, so a render can be stopped, started again or shared between two processes.
"""
import bpy, json, math, sys, time, zlib
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
a = sys.argv[sys.argv.index("--") + 1:]
AX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # game (x, y, z) -> blender; its own inverse for this order
AX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))


def material(name, base, rough, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    n.inputs["Base Color"].default_value, n.inputs["Roughness"].default_value, n.inputs["Metallic"].default_value = (*base, 1), rough, metal
    return m


def box(size, at, mat, turn=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=(0, 0, turn))
    o = bpy.context.object
    o.scale = size
    o.data.materials.append(mat)
    return o


def film(path, folder, shot, step, first, last, height):
    run = json.loads(Path(path).read_text())
    K, frames, order = run["scale"], run["frames"], run["joints"]
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "assets_local" / "game" / run["model"] / f"{run['model']}_game.blend"))
    scene, arm = bpy.context.scene, bpy.data.objects[f"{run['model']}_Joints"]
    for level in (1, 2):
        c = bpy.data.collections[f"{run['model']}_LOD{level}"]
        for o in list(c.objects):
            bpy.data.objects.remove(o)
    for o in bpy.data.collections[f"{run['model']}_LOD0"].objects:
        if "@" in o.name:
            o.hide_render = o.name.split("@")[1].split("_")[0] not in run.get("show", [])
    arm.scale = (K, K, K)
    rest = {b.name: b.head_local.copy() for b in arm.data.bones}
    basis = {b.name: b.matrix_local.copy() for b in arm.data.bones}
    back = {n: m.inverted() for n, m in basis.items()}
    to = AX.inverted()

    # studio: a pale deck with lines, a few things whose size everybody knows, sun and sky
    xs, zs = [f["at"][0] for f in frames], [f["at"][1] for f in frames]
    mid = to @ Vector(((min(xs) + max(xs)) / 2, 0, (min(zs) + max(zs)) / 2))
    deck, line, red = material("Deck", (0.23, 0.24, 0.25), 0.85), material("Line", (0.5, 0.5, 0.48), 0.8), material("Mark", (0.85, 0.05, 0.03), 0.6)
    bpy.ops.mesh.primitive_plane_add(size=6000, location=(0, 0, -0.02))
    bpy.context.object.data.materials.append(deck)
    for i in range(-14, 15):
        box((0.12, 300, 0.02), (mid.x + i * 10, mid.y, 0), line)
        box((300, 0.12, 0.02), (mid.x, mid.y + i * 10, 0), line)
    for f in frames:
        for e in f.get("events") or []:
            if e[0] == "step":
                p = to @ Vector(e[1])
                box((3.4, 0.16, 0.05), (p.x, p.y, 0.02), red)
    # a lorry (12 m, 1 stud is 0.41 m here) and stacked containers behind the walk
    steel, cab = material("Box", (0.33, 0.12, 0.07), 0.6), material("Cab", (0.62, 0.63, 0.6), 0.45)
    side_x = -1 if shot != "front" else 1
    for i, (dy, lift) in enumerate(((-34, 0), (-34, 2.7), (30, 0), (42, 0), (30, 2.7))):
        box((2.6, 6.6, 2.6), (mid.x + 24 * side_x * -1, mid.y + dy, 1.3 + lift), steel if i % 2 else material("Box2", (0.06, 0.16, 0.24), 0.6))
    box((2.5, 7.5, 2.6), (mid.x + 17 * -side_x, mid.y + 4, 2.0), cab)
    box((2.4, 1.9, 2.5), (mid.x + 17 * -side_x, mid.y - 1.4, 1.7), steel)
    world = bpy.data.worlds.new("Sky")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value, world.node_tree.nodes["Background"].inputs[1].default_value = (0.45, 0.55, 0.66, 1), 0.75
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    scene.collection.objects.link(sun)
    sun.data.energy, sun.data.angle, sun.rotation_euler = 3.6, math.radians(2), (math.radians(48), math.radians(-14), math.radians(35 if shot != "front" else 20))
    rim = bpy.data.objects.new("Rim", bpy.data.lights.new("Rim", "SUN"))
    scene.collection.objects.link(rim)
    rim.data.energy, rim.data.color, rim.rotation_euler = 1.4, (0.7, 0.82, 1), (math.radians(62), 0, math.radians(200))
    r = scene.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_y, r.resolution_x, r.resolution_percentage = height, height * 16 // 9, 100
    r.use_persistent_data = True
    r.image_settings.file_format, r.image_settings.color_mode, r.image_settings.compression = "PNG", "RGB", 20
    scene.eevee.taa_render_samples = 12
    scene.eevee.use_raytracing = False
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = 0.0
    cam = bpy.data.objects.new("Film", bpy.data.cameras.new("Film"))
    scene.collection.objects.link(cam)
    scene.camera, cam.data.clip_end, cam.data.sensor_fit, cam.data.sensor_height = cam, 3000, "VERTICAL", 24

    def look(at, target, fov):
        cam.matrix_world = Matrix.Translation(at) @ (target - at).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        cam.data.angle_y = math.radians(fov)

    if shot == "lens":  # a dark bay: the cameras and lights the clip itself asks for
        world.node_tree.nodes["Background"].inputs[0].default_value, world.node_tree.nodes["Background"].inputs[1].default_value = (0.03, 0.045, 0.07, 1), 0.35
        sun.data.energy, rim.data.energy = 0.0, 0.0
        for at, power, col, size in (((-22, -26, 34), 26000, (0.62, 0.78, 1), 9), ((26, -20, 24), 9000, (1, 0.72, 0.42), 7), ((10, 26, 36), 24000, (0.45, 0.66, 1), 8), ((-30, 10, 8), 5000, (1, 0.55, 0.25), 5), ((0, -34, 9), 3500, (0.8, 0.88, 1), 9)):
            l = bpy.data.objects.new("Bay", bpy.data.lights.new("Bay", "AREA"))
            scene.collection.objects.link(l)
            l.data.energy, l.data.color, l.data.size = power, col, size
            l.matrix_world = Matrix.Translation(at) @ (Vector((0, 0, 15)) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        fan = bpy.data.objects.new("Fan", bpy.data.lights.new("Fan", "POINT"))
        scene.collection.objects.link(fan)
        fan.data.color, fan.data.shadow_soft_size = (1, 0.42, 0.12), 0.4
        dark = material("Wall", (0.05, 0.055, 0.065), 0.7)
        for x in range(-9, 10):
            box((1.4, 1.4, 120), (x * 16, 34, 60), dark)
            box((0.5, 0.3, 26), (x * 16 + 5, 33, 20), material(f"Strip{x}", (0.2, 0.2, 0.2), 0.5))
            n = bpy.context.object.active_material.node_tree.nodes["Principled BSDF"]
            n.inputs["Emission Color"].default_value, n.inputs["Emission Strength"].default_value = (0.35, 0.7, 1, 1), 1.6
        box((320, 1, 140), (0, 37, 70), dark)
        box((320, 1, 140), (0, -90, 70), dark)
        for s in (-1, 1):
            box((1, 130, 140), (s * 95, -27, 70), dark)
        heat = []
        dials = {}  # emission of each lit mesh, by its own copy of the material
        for o in bpy.data.collections[f"{run['model']}_LOD0"].objects:
            kind = "Turbine" if "~Turbine" in o.name else "Visor" if "~Visor" in o.name else "Lights" if "Lights" in o.name else None
            if kind:
                m = o.data.materials[0].copy()
                o.data.materials[0] = m
                bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
                dials.setdefault(kind, []).append(bsdf.inputs["Emission Strength"])
                if kind == "Visor":
                    for l in list(bsdf.inputs["Emission Color"].links):
                        m.node_tree.links.remove(l)
                    bsdf.inputs["Emission Color"].default_value = (1, 0.62, 0.08, 1)
                if kind == "Turbine":  # the blades glow by their own shading, tinted by the heat
                    for l in list(bsdf.inputs["Emission Color"].links):
                        m.node_tree.links.remove(l)
                    heat.append(bsdf.inputs["Emission Color"])

    long = max(max(zs) - min(zs), max(xs) - min(xs))
    tall = run.get("tall", 27)
    if shot == "side":
        wide = max(long + tall * 0.85, tall * 1.9)
        d = wide / 16 * 9 / 2 / math.tan(math.radians(13))
        look(Vector((mid.x - d, mid.y - d * 0.16, tall * 0.42)), Vector((mid.x, mid.y, tall * 0.46)), 26)
    elif shot == "front":
        end = to @ Vector((xs[-1], 0, zs[-1]))
        look(end + Vector((-30, -46, 7)), end + Vector((0, 4, 13)), 34)
    out = Path(folder)
    out.mkdir(parents=True, exist_ok=True)
    began, made = time.time(), 0
    for n in range(max(1, first), min(last, len(frames)) + 1, step):
        file = out / f"{n:04d}.png"
        if file.exists():
            continue
        file.touch()
        f = frames[n - 1]
        for name, c in zip(order, f["j"]):
            R = AX.inverted() @ Matrix((c[3:6], c[6:9], c[9:12])) @ AX
            p = to @ Vector(c[:3]) / K
            deform = Matrix.Translation(p) @ R.to_4x4() @ Matrix.Translation(-rest[name])
            pb = arm.pose.bones[name]
            pb.matrix_basis = back[name] @ deform @ basis[name]
        if shot == "lens":
            c = f["lens"]
            at = to @ Vector(c[:3])
            look(at, at - to @ Vector((c[5], c[8], c[11])), f["fov"])
            for kind, v, full in (("Turbine", f["light"][0] ** 2, 0.85), ("Visor", f["light"][1], 0.9), ("Lights", f["light"][2], 12)):
                for s in dials.get(kind, []):
                    s.default_value = v * full
            fan.location = to @ Vector(f["j"][order.index("Turbine")][:3]) + Vector((0, -1.6, 0))
            u, w = min(f["light"][0] / 0.55, 1), min(max((f["light"][0] - 0.55) / 0.65, 0), 1)  # MechMaintenance.heatColor
            tint = (0.55 + 0.45 * u, 0.03 + 0.27 * u + 0.5 * w, 0.01 + 0.05 * u + 0.5 * w)
            for s in heat:
                s.default_value = (*(c ** 1.6 for c in tint), 1)
            fan.data.color, fan.data.energy = tint, 2600 * f["light"][0] ** 1.5
        if shot in ("play", "three", "hit", "far"):
            x, z, yaw = f["at"]
            view = lambda v: to @ Vector((x + v[0] * math.cos(yaw) + v[2] * math.sin(yaw), v[1], z - v[0] * math.sin(yaw) + v[2] * math.cos(yaw)))
            if shot == "play":
                look(view((8, 24, 34)), view((1.5, 13.5, -12)), 50)
            elif shot == "far":
                look(view((62, 26, -52)), view((0, 9, 0)), 38)
            elif shot == "hit":
                look(view((44, 11, -14)), view((0, 13, -5)), 36)
            else:
                look(view((26, 9, -30)), view((0, 13, 0)), 40)
        r.filepath = str(file)
        bpy.ops.render.render(write_still=True)
        made += 1
    print("REEL", shot, made, "frames", f"{(time.time() - began) / max(1, made):.2f} s each", flush=True)


def join(folder, out, caption, fps):
    files = sorted(Path(folder).glob("*.png"))
    for f in files:  # a broken picture kills Blender without a word
        b = f.read_bytes()
        i, data = 8, b""
        while i < len(b):
            n = int.from_bytes(b[i:i + 4], "big")
            if zlib.crc32(b[i + 4:i + 8 + n]) != int.from_bytes(b[i + 8 + n:i + 12 + n], "big"):
                sys.exit(f"REEL broken picture {f}: delete it and draw it again")
            i += 12 + n
    if [int(f.stem) for f in files] != list(range(int(files[0].stem), int(files[0].stem) + len(files))):
        sys.exit("REEL pictures are missing")
    scene = bpy.context.scene
    ed = scene.sequence_editor_create()
    im = bpy.data.images.load(str(files[0]))
    w, h = im.size
    strips = ed.strips if hasattr(ed, "strips") else ed.sequences
    s = strips.new_image("film", str(files[0]), 1, 1)
    for f in files[1:]:
        s.elements.append(f.name)
    s.frame_final_duration = len(files)
    t = strips.new_effect(name="cap", type="TEXT", channel=2, frame_start=1, **({"length": len(files)} if bpy.app.version >= (5, 0) else {"frame_end": len(files)}))
    t.text, t.font_size, t.location = caption, h * 0.026, (0.02, 0.035)
    t.anchor_x, t.anchor_y, t.use_shadow = "LEFT", "BOTTOM", True
    r = scene.render
    r.resolution_x, r.resolution_y, r.resolution_percentage, r.fps = w, h, 100, fps
    scene.frame_start, scene.frame_end = 1, len(files)
    scene.view_settings.view_transform = "Standard"
    if hasattr(r.image_settings, "media_type"):
        r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    r.ffmpeg.format, r.ffmpeg.codec, r.ffmpeg.constant_rate_factor, r.ffmpeg.gopsize = "MPEG4", "H264", "HIGH", 30
    r.filepath = out
    bpy.ops.render.render(animation=True)
    print("REEL joined", len(files), out)


if a[0] == "join":
    join(a[1], a[2], a[3], int(a[4]) if len(a) > 4 else 30)
else:
    more = [int(v) for v in a[3:]]
    film(a[0], a[1], a[2], *(more + [1, 1, 99999, 540][len(more):]))
