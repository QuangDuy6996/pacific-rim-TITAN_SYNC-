"""Puts the pilot together in Blender and writes what the game reads.
blender -b --factory-startup -P tools/pilot_scene060.py -- <work folder> [save] [shot=<out.png>:<name,name>[:cell[:lod]]]
work folder: hero|lod0|lod1|lod2.npz (tools/pilot_mesh060.py), *_skin.npz and maps_hero.npz, maps_game.npz (tools/pilot_bake060.py)"""
import bpy, json, math, sys
import numpy as np
from pathlib import Path
from mathutils import Matrix, Vector, Quaternion
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from pilot_field060 import JOINTS, PARENT
a = sys.argv[sys.argv.index("--") + 1:]
W = Path(a[0])
GAME = ROOT / "assets_local" / "game" / "Pilot"
PAINT = {"Slate": (.115, .15, .20), "Bone": (.66, .64, .58), "Rust": (.40, .085, .035), "Olive": (.13, .17, .085)}  # linear light
turn = lambda q: Vector((-q[0], q[2], q[1]))
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
scene = bpy.context.scene
arm = bpy.data.objects.new("Pilot_Joints", bpy.data.armatures.new("Pilot_Joints"))
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for j, at in JOINTS.items():
    b = arm.data.edit_bones.new(j)
    b.head, b.tail = turn(at), turn(at) + Vector((0, 0, .05))  # every bone stands upright: its frame is the game's frame
for j, up in PARENT.items():
    if up:
        arm.data.edit_bones[j].parent = arm.data.edit_bones[up]
bpy.ops.object.mode_set(mode="OBJECT")


def picture(name, px, data):
    im = bpy.data.images.new(name, px.shape[1], px.shape[0], alpha=True)
    im.colorspace_settings.name = "Non-Color" if data else "sRGB"
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(px.astype(np.float32).ravel())
    im.pack()
    return im


def coat(name, maps):
    one = np.ones(maps.shape[:2] + (1,), np.float32)
    three = lambda k: np.concatenate([np.repeat(maps[:, :, k:k + 1], 3, 2), one], 2)
    pics = {"color": picture(name + "_color", maps[:, :, :4], False), "normal": picture(name + "_normal", np.concatenate([maps[:, :, 4:7], one], 2), True),
            "metal": picture(name + "_metal", three(7), True), "rough": picture(name + "_rough", three(8), True), "glow": picture(name + "_glow", three(9), True)}
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    sh = nt.nodes["Principled BSDF"]
    tex = {}
    for k, im in pics.items():
        tex[k] = nt.nodes.new("ShaderNodeTexImage"); tex[k].image = im
    who = nt.nodes.new("ShaderNodeObjectInfo")
    mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"
    nt.links.new(tex["color"].outputs["Alpha"], mix.inputs["Factor"])
    nt.links.new(who.outputs["Color"], mix.inputs[6]); nt.links.new(tex["color"].outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], sh.inputs["Base Color"])
    nt.links.new(tex["metal"].outputs["Color"], sh.inputs["Metallic"]); nt.links.new(tex["rough"].outputs["Color"], sh.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tex["normal"].outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs[0], sh.inputs["Normal"])
    nt.links.new(tex["color"].outputs["Color"], sh.inputs["Emission Color"])
    mul = nt.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 5
    nt.links.new(tex["glow"].outputs["Color"], mul.inputs[0]); nt.links.new(mul.outputs[0], sh.inputs["Emission Strength"])
    return m


def body(key, name, mat):
    m, s = np.load(W / f"{key}.npz"), np.load(W / f"{key}_skin.npz")
    P, T, N, U = m["P"], m["T"], m["N"], m["U"]
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(P)); me.vertices.foreach_set("co", np.stack([-P[:, 0], P[:, 2], P[:, 1]], 1).ravel())
    me.loops.add(T.size); me.loops.foreach_set("vertex_index", T.ravel().astype(np.int32))
    me.polygons.add(len(T)); me.polygons.foreach_set("loop_start", np.arange(0, T.size, 3, dtype=np.int32))
    me.update(calc_edges=True)
    me.uv_layers.new(name="UV").uv.foreach_set("vector", U.astype(np.float32).ravel())
    me.shade_smooth()
    me.normals_split_custom_set(np.stack([-N[:, 0], N[:, 2], N[:, 1]], 1).tolist())
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    bones = [str(b) for b in s["bones"]]
    I, w = s["I"], np.round(s["W"] * 255) / 255
    for b in bones:
        o.vertex_groups.new(name=b)
    for k in range(4):
        for b in np.unique(I[:, k]):
            on = np.nonzero((I[:, k] == b) & (w[:, k] > 0))[0]
            for x in np.unique(w[on, k]):
                o.vertex_groups[int(b)].add(on[w[on, k] == x].tolist(), float(x), "ADD")
    o.modifiers.new("Joints", "ARMATURE").object = arm
    o.parent = arm
    o.color = (*PAINT["Slate"], 1)
    return o


def pose(turns):
    """turns: joint -> (pitch, yaw, roll) in radians, the game's way: about x (right), then y (up), then z (back)"""
    for b in arm.pose.bones:
        x, y, z = turns.get(b.name, (0, 0, 0))
        b.rotation_mode = "QUATERNION"
        # game x -> -x, game y -> z, game z -> y
        q = Quaternion((0, 0, 1), y) @ Quaternion((-1, 0, 0), x) @ Quaternion((0, 1, 0), z)
        m = b.bone.matrix_local.to_3x3().to_quaternion()
        b.rotation_quaternion = m.inverted() @ q @ m


have = {k: (W / f"maps_{k}.npz").exists() for k in ("hero", "game")}
skins = {k: coat(f"Pilot_{k}", np.load(W / f"maps_{k}.npz")["img"]) for k in have if have[k]}
KEYS = [("hero", "Pilot_Hero", "hero"), ("lod0", "Pilot_Gameplay", "game"), ("lod1", "Pilot_LOD1", "game"), ("lod2", "Pilot_LOD2", "game")]
men = {k: body(k, n, skins.get(m) or next(iter(skins.values()))) for k, n, m in KEYS if (W / f"{k}_skin.npz").exists()}

if "save" in a:
    GAME.mkdir(parents=True, exist_ok=True)
    order = [str(b) for b in np.load(W / "lod0_skin.npz")["bones"]]
    spec = {"name": "Pilot", "sheets": [0], "glow": {"None": [0, 0, 0]}, "lods": [], "order": order, "parent": {k: v for k, v in PARENT.items() if v},
            "joints": {j: [round(float(x), 4) for x in p] for j, p in JOINTS.items()}}
    for level in range(3):
        m, s = np.load(W / f"lod{level}.npz"), np.load(W / f"lod{level}_skin.npz")
        P, T, N, U = m["P"], m["T"], m["N"], m["U"]
        un, ni = np.unique(np.round(N * 100).astype(np.int8), axis=0, return_inverse=True)
        uu, ui = np.unique(np.round(U * 8192).astype(np.int32), axis=0, return_inverse=True)
        w8 = np.round(s["W"] * 255).astype(np.uint8)
        blob = bytearray(P.astype(np.float32).tobytes() + s["I"].astype(np.uint8).tobytes() + w8.tobytes() + un.tobytes())
        blob += b"\0" * (-len(blob) % 4) + (uu.astype(np.float32) / 8192 * (1, -1) + (0, 1)).astype(np.float32).tobytes()
        blob += T.astype(np.uint32).tobytes() + ni.ravel().astype(np.uint32).tobytes() + ui.ravel().astype(np.uint32).tobytes()
        (GAME / f"lod{level}.bin").write_bytes(blob)
        spec["lods"].append([{"look": "0", "tris": len(T), "verts": len(P), "normals": len(un), "uvs": len(uu), "at": 0}])
        print("PILOT lod", level, len(T), "triangles", len(blob), "bytes", flush=True)
    img = np.load(W / "maps_game.npz")["img"]
    def put(kind, px, side):
        k = img.shape[0] // side
        px = px.reshape(side, k, side, k, 4).mean((1, 3))
        (GAME / f"0_{kind}.rgba").write_bytes((np.clip(px[::-1], 0, 1) * 255 + .5).astype(np.uint8).tobytes())
    one = np.ones(img.shape[:2] + (1,), np.float32)
    put("color", img[:, :, :4], 1024)
    put("normal", np.concatenate([img[:, :, 4:7], one], 2), 1024)
    for kind, k in (("metal", 7), ("rough", 8), ("glow", 9)):
        put(kind, np.concatenate([np.repeat(img[:, :, k:k + 1], 3, 2), one], 2), 512)
    (GAME / "mech.json").write_text(json.dumps(spec), encoding="utf-8")

POSES = {
    "rest": {},
    "stand": {"ArmR": (.05, 0, -.52), "ArmL": (.05, 0, .52), "ForeR": (.35, 0, .05), "ForeL": (.35, 0, -.05), "Head": (0, .25, 0), "Chest": (0, .06, 0)},
    "tpose": {"ArmR": (0, 0, 1.0), "ArmL": (0, 0, -1.0)},
    "bend": {"ArmR": (1.2, 0, 0), "ForeR": (1.4, 0, 0), "LegR": (1.2, 0, 0), "ShinR": (-1.6, 0, 0), "Chest": (-.3, .3, 0), "Head": (.2, -.6, 0)},
    "drive": {"Hip": (0, .05, 0), "Chest": (-.10, -.18, 0), "Head": (.05, .15, 0), "ArmR": (1.15, .1, -.45), "ForeR": (.55, 0, -.1), "ArmL": (.75, -.2, .35), "ForeL": (1.1, 0, .2), "LegR": (.25, 0, .02), "ShinR": (-.45, 0, 0), "FootR": (.2, 0, 0), "LegL": (-.12, 0, -.05), "ShinL": (-.12, 0, 0), "FootL": (.18, 0, 0),
              **{f"{f}{i}{n}": (0, 0, (.75 if i == 1 else 1.0) * (-1 if n == "R" else 1)) for f in ("Index", "Middle", "Ring", "Pinky") for i in (1, 2) for n in "LR"}},
}
SHOTS = {"front": (0, 4, .95, 2.0, .55), "side": (90, 4, .95, 2.0, .5), "back": (180, 4, .95, 2.0, .55), "three": (32, 6, .95, 2.0, .6), "head": (28, 4, 1.68, .50, 1), "headb": (150, 10, 1.62, .55, 1), "chest": (18, 8, 1.33, .62, 1), "hand": (75, 5, 1.0, .36, 1), "handin": (-70, 5, 1.0, .36, 1), "boot": (35, 15, .15, .42, 1), "backc": (200, 10, 1.32, .62, 1)}
for x in a:
    if not x.startswith("shot="):
        continue
    bits = x[5:].replace(":/", "|/").split(":")
    out, names = bits[0].replace("|/", ":/"), bits[1].split(",")
    cell, key = int(bits[2]) if len(bits) > 2 else 700, bits[3] if len(bits) > 3 else "lod0"
    for k, o in men.items():
        o.hide_render = k != key
    r = scene.render
    r.engine = "CYCLES"; scene.cycles.samples = 24; scene.cycles.use_denoising = True; scene.cycles.device = "CPU"; scene.cycles.max_bounces = 4
    r.film_transparent = False; scene.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.045, .055, .075, 1)
    for loc, col, power, size in (((-2.2, -2.6, 2.8), (1, .93, .84), 170, 1.2), ((2.6, -1.4, 1.6), (.45, .65, 1), 90, 1.6), ((.8, 2.6, 2.4), (1, .55, .25), 160, .8), ((-2.4, 1.9, 1.2), (.4, .7, 1), 90, .8)):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy, l.data.color, l.data.size = power, col, size
        l.location = loc; l.rotation_euler = (Vector((0, 0, 1.1)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); scene.collection.objects.link(l)
    bpy.ops.mesh.primitive_plane_add(size=400); fl = bpy.context.object; fm = bpy.data.materials.new("floor"); fm.use_nodes = True
    fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.05, .055, .06, 1); fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .35; fl.data.materials.append(fm)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); scene.collection.objects.link(cam); scene.camera = cam
    rows = []
    for n in names:
        shot, _, more = n.partition("@"); ps, _, paint = more.partition("+")
        pose(POSES[ps or "rest"]); men[key].color = (*PAINT[paint or "Slate"], 1)
        yaw, up, y, size, wide = SHOTS[shot]
        r.resolution_x, r.resolution_y, r.resolution_percentage = int(cell * wide) // 2 * 2, cell, 100
        cam.data.lens = 85
        fov = 2 * math.atan(18 / 85); dist = size / 2 / math.tan(fov / 2) / max(wide, 1)
        cam.data.sensor_fit = "VERTICAL"; cam.data.sensor_height = 36
        t = Vector(({"hand": -.60, "handin": -.60, "boot": -.13}.get(shot, 0), 0, y)); q, e = math.radians(yaw), math.radians(up)
        d = Vector((-math.sin(q) * math.cos(e), -math.cos(q) * math.cos(e), math.sin(e)))
        side = Vector((0, 0, 1)).cross(d).normalized(); up_ = d.cross(side)
        cam.matrix_world = Matrix.Translation(t + d * dist) @ Matrix((side, up_, d)).transposed().to_4x4()
        r.filepath = out + ".tmp.png"; r.image_settings.color_mode = "RGB"; bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(r.filepath); px = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(px)
        rows.append(px.reshape(im.size[1], im.size[0], 4)); bpy.data.images.remove(im)
    al = np.concatenate(rows, 1); im = bpy.data.images.new("o", al.shape[1], al.shape[0]); im.pixels.foreach_set(al.ravel()); im.filepath_raw = out; im.file_format = "PNG"; im.save()
    Path(out + ".tmp.png").unlink()
if "save" in a:
    dst = ROOT / "art" / "pilot060"; dst.mkdir(parents=True, exist_ok=True)
    pose({})
    for k, o in men.items():
        o.hide_render = k != "hero"
    bpy.ops.wm.save_as_mainfile(filepath=str(dst / "Pilot060.blend"), compress=True)
    print("PILOT saved", round((dst / "Pilot060.blend").stat().st_size / 1e6, 1), "MB", flush=True)
