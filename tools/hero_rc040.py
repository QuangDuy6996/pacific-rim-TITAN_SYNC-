"""Builds the release candidate of the hero mech from art/HeroMech_TS01.blend, which is only read.

blender -b --factory-startup -P tools/hero_rc040.py -- build
blender -b --factory-startup -P tools/hero_rc040.py -- motion <motion.json>      (from tools/hero_motion.luau)
blender -b --factory-startup -P tools/hero_rc040.py -- render <motion.json> <frames dir> [step] [shot ...]
blender -b --factory-startup -P tools/hero_rc040.py -- join <frames dir> <out.mp4>

render writes one picture per frame and skips those already there, so it can be stopped and started again.

What the candidate changes, and why:
 * The source faces -Y with its "right" parts on +X, which is the mech's own left. The whole body is mirrored, so
   the cannon sits on the arm the game fires from, the shield on the other, red lamp to port and green to starboard.
 * Every part carried 2 to 14 materials. Roblox gives a MeshPart one set of textures, so armour is baked into one
   atlas and everything that glows becomes a part of its own that the game can switch off.
 * Pistons were one mesh stretched by scale, which Roblox animation cannot do. They are now a sleeve and a rod, with
   a tube between them at the ankle, where a sideways step asks for three times the shortest length.
 * Clips are baked from the game's own gait and strike code, so the soles stay where the game puts them.
"""
import bpy, bmesh, json, math, sys
from pathlib import Path
import numpy as np
from mathutils import Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
ART, TEX, OUT = ROOT / "art", ROOT / "art" / "textures", ROOT / "art" / "export"
SOURCE, TARGET = ART / "HeroMech_TS01.blend", ART / "HeroMech_TS01_RC.blend"
STUDS = 2.42  # studs per metre: puts the hero's hips at the 12.1 studs the game's rig uses
SIZE = 2048
args = sys.argv[sys.argv.index("--") + 1:]
mode = args[0]

GLOW = {"Emissive_Energy": "Energy", "Emissive_Warning": "Warning", "Emissive_Headlight": "Lamp", "Emissive_NavRed": "Port",
        "Emissive_NavGreen": "Starboard", "Reactor_Glass": "Glass"}
GLOW_COLOR = {"Energy": (0.08, 0.9, 1.0, 6), "Warning": (1.0, 0.45, 0.06, 5), "Lamp": (0.88, 0.96, 1.0, 9), "Port": (1.0, 0.1, 0.08, 6),
              "Starboard": (0.1, 1.0, 0.36, 6), "Glass": (0.55, 0.92, 1.0, 0)}


def roblox(v):
    """Blender (faces -Y, Z up) to Roblox (faces -Z, Y up). Both are right handed, so the mech's right stays its right."""
    return (-v[0], v[2], v[1])


def fcurve_bag(action, target):
    slot = action.slots.new(id_type="OBJECT", name=target.name)
    layer = action.layers.new("Layer")
    strip = layer.strips.new(type="KEYFRAME")
    return slot, strip.channelbag(slot, ensure=True)


# ---------------------------------------------------------------------------------------------------------------------
def shells(bm):
    """Faces of every separate closed piece."""
    seen, found = set(), []
    for f in bm.faces:
        if f in seen:
            continue
        stack, piece = [f], []
        seen.add(f)
        while stack:
            g = stack.pop()
            piece.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen:
                        seen.add(h)
                        stack.append(h)
        found.append(piece)
    return found


def hidden_faces(bm):
    """Faces that lie wholly inside one other convex piece of the same part. Nobody can ever see them."""
    pieces, solid, gone = shells(bm), [], set()
    for piece in pieces:
        verts = {v for f in piece for v in f.verts}
        planes = [(f.normal.copy(), f.normal.dot(f.verts[0].co)) for f in piece if f.calc_area() > 1e-8]
        convex = all(n.dot(v.co) <= d + 1e-3 for n, d in planes for v in verts)
        if convex:
            solid.append((piece, np.array([n[:] for n, _ in planes]), np.array([d for _, d in planes])))
    for piece in pieces:
        for f in piece:
            co = np.array([v.co[:] for v in f.verts])
            for other, n, d in solid:
                if other is not piece and (co @ n.T <= d - 1e-3).all():
                    gone.add(f)
                    break
    return gone


def build():
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
    scene = bpy.context.scene
    old = bpy.data.objects["TS01_Hero_Rig"]
    old.data.pose_position = "REST"
    bpy.context.view_layer.update()
    flip = lambda v: Vector((-v[0], v[1], v[2]))
    bones = {b.name: (flip(b.head_local), flip(b.tail_local), b.parent and b.parent.name) for b in old.data.bones}
    report = {"mirrored": True, "removed_thin_faces": 0, "hidden_faces": 0}
    body, glow = [], []

    col = bpy.data.collections.new("HeroMech_TS01_RC")
    scene.collection.children.link(col)

    def put(name, bm, origin, joint, materials):
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        for m in materials:
            mesh.materials.append(m)
        o = bpy.data.objects.new(name, mesh)
        o.location = origin
        o["joint"] = joint
        col.objects.link(o)
        return o

    for o in sorted((o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("TS01_")), key=lambda o: o.name):
        joint, name = o.parent_bone, o.name
        if "Pis" in joint:
            continue
        o.name = "Source_" + name  # frees the name for the new part
        origin = bones[joint][0]
        slots = [s.material for s in o.material_slots]
        bm = bmesh.new()
        bm.from_mesh(o.data)
        uv = bm.loops.layers.uv.active
        before = len(bm.faces)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
        report["removed_thin_faces"] += before - len(bm.faces)
        for v in bm.verts:
            v.co.x = -v.co.x
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        for f in bm.faces:
            if slots[f.material_index].name == "Painted_Decal_TS07":
                for l in f.loops:
                    l[uv].uv.x = 1 - l[uv].uv.x  # keep the lettering readable
        bm.normal_update()
        for piece in shells(bm):
            volume = sum(f.calc_center_median().dot(f.normal) * f.calc_area() for f in piece) / 3
            assert volume > 0, f"{name}: a piece is inside out"
        for role in sorted({GLOW.get(slots[f.material_index].name, "") for f in bm.faces}):
            part = bm.copy()
            bmesh.ops.delete(part, geom=[f for f in part.faces if GLOW.get(slots[f.material_index].name, "") != role], context="FACES")
            if role == "":
                gone = hidden_faces(part)
                report["hidden_faces"] += len(gone)
                bmesh.ops.delete(part, geom=list(gone), context="FACES")
                body.append(put(name, part, origin, joint, slots))
            else:
                part.loops.layers.uv.remove(part.loops.layers.uv.active)
                for f in part.faces:
                    f.material_index = 0
                g = put(f"{name}_{role}", part, origin, joint, [])
                g["role"] = role
                glow.append(g)
            part.free()
        bm.free()

    # Pistons: a sleeve on the upper anchor and a rod on the lower one, both rigid. With each a share s of the length at
    # rest, the pair works from s (rod all the way in) to 2 s (rod about to leave the sleeve). The source hid them
    # inside the side plates, with anchors that asked for more travel than that. A tube of share mid floats halfway.
    chrome, gun, warn = (bpy.data.materials[n] for n in ("Hydraulic_Chrome", "Gunmetal", "Warning_Paint"))
    for s, side in ((1, "L"), (-1, "R")):
        for kind, upper, lower, paint, share, mid, top, end in (
                ("Knee", "Thigh", "Shin", gun, 0.56, 0, (2.42, 0.30, 4.05), (2.38, 0.16, 2.52)),
                ("Ankle", "Shin", "Foot", warn, 0.49, 0.52, (2.26, 0.66, 2.20), (2.26, 0.62, 0.55)),
                ("Elbow", "UpperArm", "Forearm", gun, 0.90, 0, (3.66, 0.92, 7.35), (3.66, 0.76, 6.03))):
            bones.pop(f"{kind}Pis_{side}")
            bones.pop(f"{kind}PisTgt_{side}")
            top, end = Vector((s * top[0], *top[1:])), Vector((s * end[0], *end[1:]))
            for name, at, to, parent, reach, radius, paints in (
                    (f"{kind}Sleeve_{side}", top, end, upper, share, 0.16, (paint, gun)), (f"{kind}Rod_{side}", end, top, lower, share, 0.09, (chrome, gun))):
                axis = to - at
                turn = Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
                bm = bmesh.new()
                bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=radius, radius2=radius, depth=axis.length * reach,
                                      matrix=turn @ Matrix.Translation((0, 0, axis.length * reach / 2)))
                for f in bm.faces:
                    f.material_index = 0
                count = len(bm.faces)
                # The pin the piston turns on, across the joint.
                bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=radius + 0.05, radius2=radius + 0.05, depth=0.3,
                                      matrix=Matrix.Rotation(math.pi / 2, 4, "Y"))
                bm.faces.ensure_lookup_table()
                for f in bm.faces[count:]:
                    f.material_index = 1
                bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 1], offset=0.02, segments=1, affect="EDGES")
                uv = bm.loops.layers.uv.new("UVMap")
                for f in bm.faces:
                    for l in f.loops:
                        l[uv].uv = (l.vert.co.x * 0.35 + 0.5, l.vert.co.z * 0.35 + 0.5)
                body.append(put(f"TS01_{name}", bm, at, name, list(paints)))
                bm.free()
                bones[name] = (at.copy(), to.copy(), f"{parent}_{side}")
            if mid:
                name, at, axis = f"{kind}Mid_{side}", (top + end) / 2, end - top
                turn = Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
                bm = bmesh.new()
                bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.125, radius2=0.125, depth=axis.length * mid, matrix=turn)
                for z in (-1, 1):  # a collar at each end
                    bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.145, radius2=0.145, depth=0.07,
                                          matrix=turn @ Matrix.Translation((0, 0, z * (axis.length * mid / 2 - 0.05))))
                bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 1], offset=0.012, segments=1, affect="EDGES")
                uv = bm.loops.layers.uv.new("UVMap")
                for f in bm.faces:
                    f.material_index = 0
                    for l in f.loops:
                        l[uv].uv = (l.vert.co.x * 0.35 + 0.5, l.vert.co.z * 0.35 + 0.5)
                body.append(put(f"TS01_{name}", bm, at, name, [gun]))
                bm.free()
                bones[name] = (at.copy(), end.copy(), f"{upper}_{side}")
    bones["Neck"] = bones.pop("Neck_Lower")
    bones = {n: (h, t, "Neck" if p == "Neck_Lower" else p) for n, (h, t, p) in bones.items()}
    for o in body + glow:
        if o["joint"] == "Neck_Lower":
            o["joint"] = "Neck"

    for o in [o for o in bpy.data.objects if o not in body and o not in glow]:
        bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for c in list(scene.collection.children):
        if c is not col:
            scene.collection.children.unlink(c)
            bpy.data.collections.remove(c)

    bake(scene, body)

    for role, (r, g, b, power) in GLOW_COLOR.items():
        m = bpy.data.materials.new(f"TS01_RC_{role}")
        n = m.node_tree.nodes["Principled BSDF"]
        n.inputs["Base Color"].default_value = (r, g, b, 1)
        n.inputs["Emission Color"].default_value = (r, g, b, 1)
        n.inputs["Emission Strength"].default_value = power
        n.inputs["Roughness"].default_value = 0.12
        if role == "Glass":
            n.inputs["Alpha"].default_value = 0.35
        for o in glow:
            if o["role"] == role:
                o.data.materials.append(m)
    for m in [m for m in bpy.data.materials if not m.name.startswith("TS01_RC")]:
        bpy.data.materials.remove(m)
    for im in [i for i in bpy.data.images if not i.name.startswith("ts01rc")]:
        bpy.data.images.remove(im)

    # Rig: rigid bones only, no constraints and no scale.
    data = bpy.data.armatures.new("TS01_RC_Rig")
    rig = bpy.data.objects.new("TS01_RC_Rig", data)
    col.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    order = []
    while len(order) < len(bones):
        order += [n for n, (_, _, p) in bones.items() if n not in order and (not p or p in order)]
    for n in order:
        h, t, p = bones[n]
        b = data.edit_bones.new(n)
        b.head, b.tail = h, t
        if p:
            b.parent = data.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in body + glow:
        hang(o, rig, o["joint"], Matrix.Translation(o.location))

    # Named points for lamps, effects and hands. The _Att ending is the one Studio's importer reads as an attachment.
    for name, joint, at in (("Muzzle_Att", "Forearm_R", (-4.02, -2.31, 5.37)), ("Shield_Att", "Forearm_L", (4.45, -0.28, 5.22)),
                            ("ChestLamp_Att", "Torso", (0, -1.94, 8.9)), ("Core_Att", "Torso", (0, -2.0, 8.05)), ("Vent_Att", "Torso", (0, 2.3, 8.2)),
                            ("Fist_L_Att", "Hand_L", (3.22, -0.9, 3.6)), ("Fist_R_Att", "Hand_R", (-3.22, -0.9, 3.6)),
                            ("Sole_L_Att", "Foot_L", (1.38, 0.08, 0)), ("Sole_R_Att", "Foot_R", (-1.38, 0.08, 0)), ("Eyes_Att", "Head", (0, -1.05, 10.16))):
        e = bpy.data.objects.new(name, None)
        e.empty_display_size = 0.2
        col.objects.link(e)
        hang(e, rig, joint, Matrix.Translation(at))
    bpy.context.view_layer.update()

    write_manifest(bones, body + glow)
    report["body_parts"], report["glow_parts"] = len(body), len(glow)
    report["triangles"] = sum(len(p.vertices) - 2 for o in body + glow for p in o.data.polygons)
    scene.render.fps = 30
    bpy.ops.wm.save_as_mainfile(filepath=str(TARGET), compress=True)
    print("RC " + json.dumps(report))


def hang(o, rig, joint, world):
    bone = rig.data.bones[joint]
    o.parent, o.parent_type, o.parent_bone = rig, "BONE", joint
    o.matrix_parent_inverse = (rig.matrix_world @ bone.matrix_local @ Matrix.Translation((0, bone.length, 0))).inverted()
    o.matrix_basis = world


# ---------------------------------------------------------------------------------------------------------------------
def bake(scene, body):
    """One set of textures for all armour: colour with contact shading, metalness, roughness, normal."""
    for o in body:
        m = o.data
        used = sorted({p.material_index for p in m.polygons})
        mats = [m.materials[i] for i in used]
        index = [used.index(p.material_index) for p in m.polygons]
        m.materials.clear()
        for mat in mats:
            m.materials.append(mat)
        m.polygons.foreach_set("material_index", index)
        m.uv_layers[0].name = "Source"
        m.uv_layers.new(name="Atlas", do_init=False)
        m.uv_layers["Source"].active_render = True
        m.uv_layers.active = m.uv_layers["Atlas"]

    def select(objects):
        bpy.ops.object.select_all(action="DESELECT")
        for o in objects:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]

    select(body)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Lettering gets three times the pixels, laid out as the plate was.
    for o in body:
        names = [m.name for m in o.data.materials]
        if "Painted_Decal_TS07" not in names:
            continue
        spot = names.index("Painted_Decal_TS07")
        src, dst = o.data.uv_layers["Source"].data, o.data.uv_layers["Atlas"].data
        # Smart projection keeps one scale for all parts. Read it off this part's other faces.
        ratio = []
        for p in o.data.polygons:
            if p.area > 0.05:
                q = [dst[i].uv for i in p.loop_indices]
                ratio.append(abs(sum(a.x * b.y - b.x * a.y for a, b in zip(q, q[1:] + q[:1]))) / 2 / p.area)
        unit = math.sqrt(sorted(ratio)[len(ratio) // 2]) * 3
        for p in o.data.polygons:
            if p.material_index == spot and abs(p.normal.y) > 0.7:
                co = [o.data.vertices[v].co for v in p.vertices]
                wide = max(c.x for c in co) - min(c.x for c in co)
                tall = max(c.z for c in co) - min(c.z for c in co)
                for i in p.loop_indices:
                    dst[i].uv = (src[i].uv.x * wide * unit, src[i].uv.y * tall * unit)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.0016, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    area, uv_area = 0, 0
    for o in body:
        d = o.data.uv_layers["Atlas"].data
        for p in o.data.polygons:
            q = [d[i].uv for i in p.loop_indices]
            uv_area += abs(sum(a.x * b.y - b.x * a.y for a, b in zip(q, q[1:] + q[:1]))) / 2
            area += p.area
    print(f"RC atlas filled {uv_area:.0%}, {SIZE * math.sqrt(uv_area / area):.0f} pixels per metre over {area:.0f} m2")

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.render.bake.margin = 6
    scene.render.bake.use_selected_to_active = False
    mats = {m for o in body for m in o.data.materials}
    nodes = {}
    for m in mats:
        nt = m.node_tree
        shader = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        emit, target = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeTexImage")
        nt.nodes.active = target
        nodes[m] = (nt, shader, out, emit, target)

    def image(name, size, color):
        im = bpy.data.images.new(name, size, size, alpha=False)
        im.colorspace_settings.name = "sRGB" if color else "Non-Color"
        for _, _, _, _, target in nodes.values():
            target.image = im
        return im

    def through_emission(name):
        for nt, shader, out, emit, _ in nodes.values():
            socket = shader.inputs[name]
            for l in list(emit.inputs["Color"].links):
                nt.links.remove(l)
            if socket.is_linked:
                nt.links.new(socket.links[0].from_socket, emit.inputs["Color"])
            else:
                v = socket.default_value
                emit.inputs["Color"].default_value = v[:] if hasattr(v, "__len__") else (v, v, v, 1)
            nt.links.new(emit.outputs[0], out.inputs["Surface"])

    select(body)
    images = {}
    for name, socket, color in (("ts01rc_color", "Base Color", True), ("ts01rc_metalness", "Metallic", False), ("ts01rc_roughness", "Roughness", False)):
        images[name] = image(name, SIZE, color)
        through_emission(socket)
        bpy.ops.object.bake(type="EMIT")
    for nt, shader, out, _, _ in nodes.values():
        nt.links.new(shader.outputs[0], out.inputs["Surface"])
    images["ts01rc_normal"] = image("ts01rc_normal", SIZE, False)
    bpy.ops.object.bake(type="NORMAL")
    # Contact shading only from parts on the same joint. A thigh that rests on a knee guard would leave a dark patch
    # there, in plain sight as soon as the knee bends. So every joint stands apart while this is baked.
    shade = image("ts01rc_shade", SIZE // 2, False)
    scene.cycles.samples = 12
    scene.world = scene.world or bpy.data.worlds.new("World")
    scene.world.light_settings.distance = 0.7
    movable = [o for o in scene.objects if "joint" in o]
    row = sorted({o["joint"] for o in movable})
    for o in movable:
        o.location.x += 40 * row.index(o["joint"])
    bpy.ops.object.bake(type="AO")
    for o in movable:
        o.location.x -= 40 * row.index(o["joint"])

    def pixels(im):
        px = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
        im.pixels.foreach_get(px)
        return px.reshape(im.size[1], im.size[0], 4)

    ao = pixels(shade)[:, :, 0]
    ao = sum(np.roll(ao, (y, x), (0, 1)) for y in (-1, 0, 1) for x in (-1, 0, 1)) / 9  # evens out the few samples
    ao = ao.repeat(2, 0).repeat(2, 1)
    px = pixels(images["ts01rc_color"])
    px[:, :, :3] *= (0.42 + 0.58 * ao)[:, :, None]
    images["ts01rc_color"].pixels.foreach_set(px.ravel())
    for name in ("ts01rc_metalness", "ts01rc_roughness"):
        images[name].scale(SIZE // 2, SIZE // 2)
    for name, im in images.items():
        im.filepath_raw = str(TEX / f"{name}.png")
        im.file_format = "PNG"
        im.save()
        im.filepath = f"//textures/{name}.png"
    bpy.data.images.remove(shade)

    m = bpy.data.materials.new("TS01_RC_Armor")
    nt = m.node_tree
    shader = nt.nodes["Principled BSDF"]
    for name, socket in (("ts01rc_color", "Base Color"), ("ts01rc_metalness", "Metallic"), ("ts01rc_roughness", "Roughness"), ("ts01rc_normal", "Normal")):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = images[name]
        if socket == "Normal":
            bump = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(n.outputs[0], bump.inputs["Color"])
            nt.links.new(bump.outputs[0], shader.inputs["Normal"])
        else:
            nt.links.new(n.outputs[0], shader.inputs[socket])
    for o in body:
        o.data.uv_layers.remove(o.data.uv_layers["Source"])
        o.data.materials.clear()
        o.data.materials.append(m)
        o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))


# ---------------------------------------------------------------------------------------------------------------------
def write_manifest(bones, objects):
    """The shape the game's loader checks a model against: joint, middle and size of every part, in metres."""
    f = lambda v: "%.4g" % (0 if abs(v) < 5e-5 else v)
    rows, shapes = [], []
    ball = bmesh.new()
    bmesh.ops.create_icosphere(ball, subdivisions=3, radius=1)
    around = np.array([v.co[:] for v in ball.verts])
    ball.free()
    for o in sorted(objects, key=lambda o: o.name):
        co = np.array([v.co[:] for v in o.data.vertices])
        low, high = co.min(0), co.max(0)
        middle = roblox((low + high) / 2 + np.array(o.matrix_world.translation))
        size = [abs(v) for v in roblox(high - low)]
        rows.append(f'\t\t{{ "{o.name}", "{o["joint"]}", "{o.get("role", "Armor")}", {", ".join(map(f, middle))}, {", ".join(map(f, size))} }},')
        if not o.get("role"):
            outer = co[sorted(set((co @ around.T).argmax(0)))] - (low + high) / 2
            shapes.append(f'\t{o.name} = {{ {", ".join(f(v) for c in outer for v in roblox(c))} }},')
    joints = [f'\t\t{n} = {{ {", ".join(f(v) for v in roblox(h))} }},' for n, (h, _, _) in sorted(bones.items())]
    (ROOT / "src" / "client" / "HeroParts.luau").write_text(
        "--!strict\n-- Written by tools/hero_rc040.py. Do not edit by hand.\n"
        "-- Metres, Roblox axes: right +X, up +Y, forward -Z, the sole on Y = 0.\n"
        f"return {{\n\tstuds = {STUDS},\n\t-- Joints at rest\n\tjoints = {{\n" + "\n".join(joints) +
        "\n\t} :: { [string]: { number } },\n\t-- name, joint, role, middle x y z, size x y z\n\tparts = {\n" + "\n".join(rows) +
        "\n\t} :: { { any } },\n}\n", encoding="utf-8", newline="\n")
    (ROOT / "tests" / "rc_hero_shape.luau").write_text(
        "-- Library, not a suite. Written by tools/hero_rc040.py: the outermost corners of every armour mesh, x y z one after\n"
        "-- the other, seen from the middle of its box. Metres, Roblox axes. Tests use it to see what really touches the ground.\n"
        "return {\n" + "\n".join(shapes) + "\n}\n", encoding="utf-8", newline="\n")


# ---------------------------------------------------------------------------------------------------------------------
AXES = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Roblox to Blender, its own inverse
FPS = 30


def blender_frame(c):
    """Twelve numbers of a CFrame in studs to a matrix in metres. The mesh at rest has no turn in either program."""
    turn = AXES @ Matrix((c[3:6], c[6:9], c[9:12])) @ AXES
    return Matrix.Translation(AXES @ Vector(c[:3]) / STUDS) @ turn.to_4x4()


def key_curves(bag, path, group, columns):
    n = len(columns[0])
    for index, values in enumerate(columns):
        fc = bag.fcurves.new(path, index=index, group_name=group)
        fc.keyframe_points.add(n)
        co = np.empty(n * 2)
        co[0::2], co[1::2] = np.arange(1, n + 1), values
        fc.keyframe_points.foreach_set("co", co)
        fc.keyframe_points.foreach_set("interpolation", [1] * n)  # linear: every frame is keyed
        fc.update()


def motion(path):
    """Turns joints recorded from the game into one action per clip, then writes the local export files."""
    clips = json.loads(Path(path).read_text(encoding="utf-8"))["clips"]
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.open_mainfile(filepath=str(TARGET))
    scene = bpy.context.scene
    rig = bpy.data.objects["TS01_RC_Rig"]
    rig.animation_data_clear()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    bones = [b for b in rig.data.bones]
    rest = {b.name: b.matrix_local.copy() for b in bones}
    for b in rig.pose.bones:
        b.rotation_mode = "QUATERNION"
    for clip, frames in sorted(clips.items()):
        action = bpy.data.actions.new(f"RC_{clip}")
        action.use_fake_user = True
        slot, bag = fcurve_bag(action, rig)
        keys = {b.name: [] for b in bones}
        last = {}
        for f in frames:
            pose = {}
            for b in bones:  # parents come first
                if b.name == "Root":
                    # The root carries the walk: under the hips on the ground, turned as they are.
                    hips = blender_frame(f["joints"]["Pelvis"])
                    look = hips.to_3x3() @ Vector((0, -1, 0))
                    pose["Root"] = Matrix.Translation((hips[0][3], hips[1][3], 0)) @ Matrix.Rotation(math.atan2(look.x, -look.y), 4, "Z") @ rest["Root"].to_3x3().to_4x4()
                    local = rest["Root"].inverted() @ pose["Root"]
                else:
                    pose[b.name] = blender_frame(f["joints"][b.name]) @ rest[b.name].to_3x3().to_4x4()
                    up = b.parent.name
                    local = (rest[up].inverted() @ rest[b.name]).inverted() @ (pose[up].inverted() @ pose[b.name])
                q = local.to_quaternion()
                if b.name in last and last[b.name].dot(q) < 0:
                    q.negate()
                last[b.name] = q
                keys[b.name].append((*local.translation, *q))
        for name, rows in keys.items():
            columns = np.array(rows).T
            key_curves(bag, f'pose.bones["{name}"].location', name, columns[:3])
            key_curves(bag, f'pose.bones["{name}"].rotation_quaternion', name, columns[3:])
        rig.animation_data_create()
        rig.animation_data.action, rig.animation_data.action_slot = action, slot
    walk = bpy.data.actions["RC_Walk"]
    rig.animation_data.action, rig.animation_data.action_slot = walk, walk.slots[0]
    scene.render.fps = FPS
    scene.frame_start, scene.frame_end = 1, len(clips["Walk"])
    scene.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath=str(TARGET), compress=True)

    # Rig and clips, without pictures: for other 3D programs.
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(OUT / "TitanSync_HeroMech_RC.glb"), export_format="GLB", use_selection=True, export_animations=True,
                              export_image_format="NONE", export_optimize_animation_size=True)
    bpy.ops.export_scene.fbx(filepath=str(OUT / "TitanSync_HeroMech_RC.fbx"), use_selection=True, add_leaf_bones=False, bake_anim=True,
                             bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0.2, path_mode="RELATIVE")
    # Plain parts at rest, with their textures: this is the file for Studio. No bones, nothing to interpret.
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    for o in [o for o in bpy.data.objects if o.type in ("MESH", "EMPTY")]:
        at = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = at
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.data.objects:
        o.select_set(o.type in ("MESH", "EMPTY"))
    bpy.ops.export_scene.gltf(filepath=str(OUT / "TitanSync_HeroMech_RC_Parts.glb"), export_format="GLB", use_selection=True, export_animations=False)
    print("RC motion " + json.dumps({k: len(v) for k, v in clips.items()}))


# ---------------------------------------------------------------------------------------------------------------------
# name, clip, first and last frame, caption
SHOTS = [
    ("body", "Walk", 8, 150, "Đi bộ, toàn thân"),
    ("feet", "Walk", 20, 134, "Bàn chân sát đất, vạch nền cách nhau 1 m"),
    ("shoulder", "Walk", 8, 150, "Đi bộ, camera sau vai của game"),
    ("punch", "Punch", 8, 102, "Đấm phải, thu tay, đấm trái"),
    ("punch_shoulder", "Punch", 8, 102, "Cú đấm, camera sau vai của game"),
]
CLEAR = (1280, 720)


def stage(scene):
    """Flat light, a pale deck with a line every metre and dark blocks far off, so nothing competes with the legs."""
    n, m = 640, 5  # one tile covers five metres
    y, x = np.mgrid[0:n, 0:n] / n * m
    edge = lambda v, step: np.abs((v + step / 2) % step - step / 2)
    tile = np.full((n, n), 0.42)
    tile[(edge(x, 1) < 0.018) | (edge(y, 1) < 0.018)] = 0.17
    color = np.repeat(tile[:, :, None], 3, 2) * np.array((0.94, 0.98, 1.0))
    color[(edge(x, 5) < 0.05) | (edge(y, 5) < 0.05)] = (0.75, 0.46, 0.1)
    image = bpy.data.images.new("RC_Deck", n, n)
    image.pixels.foreach_set(np.dstack([color, np.ones((n, n))]).astype(np.float32).ravel())
    image.pack()

    def material(name, base, rough):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        node = mat.node_tree.nodes["Principled BSDF"]
        node.inputs["Base Color"].default_value = (*base, 1)
        node.inputs["Roughness"].default_value = rough
        return mat, node

    half = 200
    mesh = bpy.data.meshes.new("RC_Deck")
    mesh.from_pydata([(-half, -half, 0), (half, -half, 0), (half, half, 0), (-half, half, 0)], [], [(0, 1, 2, 3)])
    uv = mesh.uv_layers.new(name="UV")
    for loop in mesh.loops:
        co = mesh.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = (co.x / m, co.y / m)
    deck = bpy.data.objects.new("RC_Deck", mesh)
    scene.collection.objects.link(deck)
    mat, node = material("RC_Deck", (1, 1, 1), 0.85)
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    mat.node_tree.links.new(tex.outputs["Color"], node.inputs["Base Color"])
    mesh.materials.append(mat)

    dark, _ = material("RC_Block", (0.05, 0.075, 0.1), 0.9)
    bm = bmesh.new()
    for i in range(-14, 15):
        for side in (-1, 1):
            tall = 9 + 5 * math.sin(i * 2.3 + side)
            bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((side * (36 + 3 * math.cos(i)), i * 13, tall / 2)) @ Matrix.Diagonal((12, 10, tall, 1)))
    blocks = bpy.data.meshes.new("RC_Blocks")
    bm.to_mesh(blocks)
    blocks.materials.append(dark)
    scene.collection.objects.link(bpy.data.objects.new("RC_Blocks", blocks))

    world = bpy.data.worlds.new("RC_Sky")
    scene.world = world
    world.use_nodes = True
    sky = world.node_tree.nodes["Background"]
    sky.inputs[0].default_value, sky.inputs[1].default_value = (0.36, 0.45, 0.56, 1), 0.75
    for toward, power, tint in (((-0.55, 0.5, -1), 3.4, (1, 0.95, 0.88)), ((0.8, -0.5, -0.6), 1.3, (0.7, 0.85, 1))):
        light = bpy.data.lights.new("RC_Sun", "SUN")
        light.energy, light.color, light.angle = power, tint, 0.01
        o = bpy.data.objects.new("RC_Sun", light)
        o.rotation_euler = Vector(toward).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(o)


def render(path, folder, step, names):
    clips = json.loads(Path(path).read_text(encoding="utf-8"))["clips"]
    folder = Path(folder)
    bpy.ops.wm.open_mainfile(filepath=str(TARGET))
    scene, rig = bpy.context.scene, bpy.data.objects["TS01_RC_Rig"]
    rig.hide_render = True
    for m in bpy.data.materials:  # full strength burns out to white without a glow effect
        node = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
        if node:
            node.inputs["Emission Strength"].default_value *= 0.22
    stage(scene)
    r = scene.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x, r.resolution_y = CLEAR
    r.resolution_percentage = 100
    r.use_persistent_data = True
    r.image_settings.file_format, r.image_settings.color_mode, r.image_settings.compression = "PNG", "RGB", 30
    scene.eevee.taa_render_samples = 8
    scene.eevee.use_raytracing = False
    scene.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("RC_Camera", bpy.data.cameras.new("RC_Camera"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.clip_end = 500
    cam.data.sensor_fit = "VERTICAL"

    def aim(at, to, lens):
        cam.matrix_world = Matrix.Translation(at) @ (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        cam.data.angle_y = math.radians(lens)

    import time
    for name, clip, first, last, _ in SHOTS:
        if names and name not in names:
            continue
        action = bpy.data.actions[f"RC_{clip}"]
        rig.animation_data.action, rig.animation_data.action_slot = action, action.slots[0]
        out = folder / name
        out.mkdir(parents=True, exist_ok=True)
        frames, took, done = clips[clip], time.time(), 0
        for f in range(first, min(last, len(frames)) + 1, step):
            file = out / f"{f:04d}.png"
            if file.exists():
                continue
            scene.frame_set(f)
            hips = blender_frame(frames[f - 1]["joints"]["Pelvis"]).translation
            x, y = hips.x, hips.y
            if name == "body":
                aim((x - 15, y - 11, 3.6), (x, y, 5.1), 40)
            elif name == "feet":
                aim((x - 9.5, y - 1.2, 1.15), (x, y - 0.2, 1.35), 30)
            elif name == "punch":
                aim((x - 14, y - 12, 5.4), (x, y - 1.2, 5.1), 40)
            else:
                c = frames[f - 1]["cam"]
                cam.matrix_world = Matrix.Translation(AXES @ Vector(c[:3]) / STUDS) @ (AXES @ Matrix((c[3:6], c[6:9], c[9:12]))).to_4x4()
                cam.data.angle_y = math.radians(c[12])
            r.filepath = str(file)
            bpy.ops.render.render(write_still=True)
            done += 1
        if done:
            print(f"RC shot {name}: {done} pictures, {(time.time() - took) / done:.2f} s each", flush=True)


def join(folder, target):
    """The pictures of every shot, with a caption, as one film."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    editor, at = scene.sequence_editor_create(), 1
    for name, _, first, _, caption in SHOTS:
        files = sorted((Path(folder) / name).glob("*.png"))
        numbers = [int(f.stem) for f in files]
        assert numbers and numbers == list(range(numbers[0], numbers[-1] + 1)), f"{name}: pictures missing"
        strip = editor.strips.new_image(name, str(files[0]), 1, at)
        for f in files[1:]:
            strip.elements.append(f.name)
        text = editor.strips.new_effect(name + "_text", "TEXT", 2, at, length=len(files))
        text.text, text.font_size, text.location = caption, 30, (0.03, 0.05)
        text.anchor_x, text.anchor_y, text.alignment_x = "LEFT", "BOTTOM", "LEFT"
        text.use_shadow, text.use_box, text.box_color = False, True, (0.02, 0.05, 0.08, 0.75)
        at += len(files)
    scene.frame_start, scene.frame_end = 1, at - 1
    r = scene.render
    r.fps, r.resolution_percentage = FPS, 100
    r.resolution_x, r.resolution_y = CLEAR
    scene.view_settings.view_transform = "Standard"
    r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    r.ffmpeg.format, r.ffmpeg.codec, r.ffmpeg.constant_rate_factor, r.ffmpeg.gopsize = "MPEG4", "H264", "MEDIUM", 30
    r.filepath = str(Path(target).resolve())
    bpy.ops.render.render(animation=True)
    print(f"RC film {at - 1} pictures, {(at - 1) / FPS:.1f} s, {Path(target).stat().st_size / 1e6:.1f} MB")


if mode == "build":
    build()
elif mode == "motion":
    motion(args[1])
elif mode == "render":
    render(args[1], args[2], int(args[3]) if len(args) > 3 else 1, args[4:])
elif mode == "join":
    join(args[1], args[2])
else:
    raise SystemExit("build, motion, render or join")
