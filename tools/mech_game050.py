"""Turns a rigged working copy into skinned, textured meshes on the game's own small skeleton.

blender -b -Y --factory-startup -P tools/mech_game050.py -- <Gipsy|Striker|Atlas|Hunter|Leatherback|Otachi> [sheet side]

Reads assets_local/work/<name>.blend (never changed), writes only below assets_local/game/<name>:
<name>_game.blend with LOD0..2, the sheets as PNG, mech.json and lod<n>.bin / <sheet>_<map>.rgba for tools/mech_place050.py.
Nothing here may enter Git: the models belong to someone else.

 * The source's own UVs stay. Every material is baked on a flat square once, so no island is torn and no ray can miss.
 * Armour is rigid: a loose piece follows one joint. Only necks, cables and the two creatures keep soft weights.
 * Faces nobody can see are found with rays, against pieces of the same joint only, so nothing opens when a joint bends.
"""
import bpy, bmesh, json, math, re, sys, time
from collections import Counter
from pathlib import Path
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1]
args = [v for v in sys.argv[sys.argv.index("--") + 1:] if v != "list"]
NAME, SIDE = args[0], int(args[1]) if len(args) > 1 else 1024
OUT = ROOT / "assets_local" / "game" / NAME
OUT.mkdir(parents=True, exist_ok=True)
start = time.time()
say = lambda *a: print("GAME", NAME, f"{time.time() - start:5.1f}s", *a, flush=True)
sys.path.insert(0, str(Path(__file__).parent))
from mech_defs050 import MECHS  # noqa: E402
SET = MECHS[NAME]
SOFT = SET.get("soft", False)
APART = ("Sword", "Blade")
SIDED = ("Thrust", "Tube", "Plasma")
TABLE = SET["bones"]

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.open_mainfile(filepath=str(ROOT / "assets_local" / "work" / f"{NAME}.blend"), use_scripts=False)
scene = bpy.context.scene
rig = bpy.data.objects[SET["rig"]]
if rig.animation_data:
    rig.animation_data.action = None
for b in rig.pose.bones:
    b.matrix_basis = Matrix()
for o in scene.objects:
    for m in o.modifiers if o.type == "MESH" else ():
        if m.type == "MULTIRES":
            m.levels, m.show_viewport = SET["levels"], True
        elif m.type == "SUBSURF":
            m.levels = 1
rig.data.pose_position = "REST"
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()

# ---- joints ----------------------------------------------------------------------------------------------------------
SPLIT = re.compile(r"^(?:DEF-|ORG-|MCH-)?(.+?)(?:\.([LR]))?(?:\.(\d{3}))?$")


def look(name):
    m = SPLIT.match(name)
    base, side, part = m.groups()
    if side is None:
        base, part = re.sub(r"^(DEF-|ORG-|MCH-)", "", name), None
    joint = TABLE.get(f"{base}+{part}") or TABLE.get(base) or next((v for k, v in TABLE.items() if k.endswith("_") and base.startswith(k)), None)
    middle = joint in ("Pelvis", "Spine", "Waist", "Torso", "Neck", "Neck2", "Head", "Jaw") or (joint or "").startswith("Tail")
    return joint and (joint if middle or side is None else f"{joint}_{side}")


def joint_of(name):
    b = rig.data.bones.get(name)
    if not b and look(name):
        return look(name)
    while b:
        j = look(b.name)
        if j:
            return j
        b = b.parent
    raise SystemExit(f"no joint for bone {name!r}")


rest = {}
for b in rig.data.bones:  # a joint sits at the head of the first of its bones
    if not b.name.startswith("DEF-"):
        continue
    j = look(b.name)
    if j and j not in rest:
        rest[j] = rig.matrix_world @ b.head_local
for j, bone in SET.get("at_bone", {}).items():
    rest[j] = rig.matrix_world @ rig.data.bones[bone].head_local
for j, at in SET["at"].items():
    rest[j] = Vector(at)

# ---- pieces: every visible object, triangulated, with weights on joints -----------------------------------------------
pieces = []
CHAIN = [j for j in ("Pelvis", "Spine", "Waist", "Torso", "Neck", "Head") if j in rest]


def belt(z):
    """Soft waist for pieces the source bent with a cage: which joints hold a piece at this height."""
    at = [rest[j].z for j in CHAIN]
    k = max((i for i in range(len(at)) if at[i] <= z), default=0)
    if k + 1 == len(at):
        return {CHAIN[k]: 1.0}
    t = (z - at[k]) / (at[k + 1] - at[k])
    t = min(1, max(0, (t - 0.5) / 0.5)) if t > 0.5 else 0
    return {CHAIN[k]: 1 - 0.5 * t, CHAIN[k + 1]: 0.5 * t} if t else {CHAIN[k]: 1.0}


def shells(bm):
    seen, out = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        seen.add(v)
        stack, group = [v], []
        while stack:
            u = stack.pop()
            group.append(u)
            for e in u.link_edges:
                w = e.other_vert(u)
                if w not in seen:
                    seen.add(w)
                    stack.append(w)
        out.append(group)
    return out


if "kit" in SET:
    import mech_parts050
    kit = getattr(mech_parts050, SET["kit"])(dg)
    SET["objects"].update(kit)
    SET["raw"] = SET["raw"] | set(kit)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
joints = {}
index_of = lambda j: joints.setdefault(j, len(joints))
for o in sorted(scene.objects, key=lambda o: o.name):
    if o.type != "MESH" or o.name.startswith("WGT") or o.name in SET["skip"]:
        continue
    raw = o.name in SET["raw"]
    if not raw and (o.hide_render or not o.visible_get()):
        continue
    bm = bmesh.new()
    if raw:
        bm.from_mesh(o.data)
        if o.name in SET.get("solid", ()):  # the shape in which the author closed the blade's pieces up
            bm.verts.ensure_lookup_table()
            for v, d in zip(bm.verts, o.data.shape_keys.key_blocks[1].data):
                v.co = d.co
    else:
        e = o.evaluated_get(dg)
        m = e.to_mesh()
        bm.from_mesh(m)
        e.to_mesh_clear()
    if not bm.faces:
        bm.free()
        continue
    bm.transform(o.matrix_world)
    if o.matrix_world.determinant() < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    while len(bm.loops.layers.uv) > 1:
        bm.loops.layers.uv.remove(bm.loops.layers.uv[-1])
    if not len(bm.loops.layers.uv):
        bm.loops.layers.uv.new("UV")
    p = o
    while p and p.parent_type != "BONE" and p.parent and p.parent != rig:
        p = p.parent
    bone = p.parent_bone if p and p.parent_type == "BONE" else ""
    skinned = not raw and any(m.type == "ARMATURE" for m in o.modifiers) and o.vertex_groups
    bm.verts.ensure_lookup_table()
    n = len(bm.verts)
    hold = [None] * n
    source = bm.verts.layers.deform.active
    if o.name in SET["objects"]:
        hold = [{SET["objects"][o.name]: 1.0}] * n
        for group in shells(bm) if o.name in SET.get("split", {}) else ():  # one source object, several plates that come off on their own
            j = SET["split"][o.name](sum((v.co for v in group), Vector()) / len(group))
            for v in group:
                hold[v.index] = {j: 1.0}
    elif skinned and source:
        names = {}
        for g in o.vertex_groups:
            if g.name.startswith("DEF-") or g.name in rig.data.bones:
                names[g.index] = joint_of(g.name)
        for v in bm.verts:
            w = Counter()
            for g, x in v[source].items():
                if g in names and x > 0.004:
                    w[names[g]] += x
            hold[v.index] = dict(w.most_common(4))
        spare = joint_of(bone) if bone else CHAIN[0]
        for group in shells(bm):
            tot = Counter()
            for v in group:
                for j, x in hold[v.index].items():
                    tot[j] += x
            s = sum(tot.values())
            top = tot.most_common(1)[0] if s else (spare, 0)
            for v in group:
                if (not SOFT and s and top[1] / s > 0.6) or not hold[v.index]:
                    hold[v.index] = {top[0]: 1.0}
    elif bone:
        hold = [{joint_of(bone): 1.0}] * n
    else:
        for group in shells(bm):
            w = belt(sum(v.co.z for v in group) / len(group))
            for v in group:
                hold[v.index] = w
    while len(bm.verts.layers.deform):
        bm.verts.layers.deform.remove(bm.verts.layers.deform[-1])
    layer = bm.verts.layers.deform.new("joints")
    for v in bm.verts:
        w = hold[v.index]
        s = sum(w.values())
        for j, x in w.items():
            v[layer][index_of(j)] = x / s
    main = Counter(max(w, key=w.get) for w in hold).most_common(1)[0][0]
    pieces.append([o.name, main, bm, [s.material for s in o.material_slots]])
for j in joints:
    if j not in rest:  # a weapon without a bone of its own turns about its middle
        k = joints[j]
        rest[j] = sum((v.co for p in pieces for v in p[2].verts if k in v[p[2].verts.layers.deform.active]), Vector()) / sum(1 for p in pieces for v in p[2].verts if k in v[p[2].verts.layers.deform.active])
say("objects", len(pieces), "joints", len(joints), "triangles", sum(len(p[2].faces) for p in pieces))

# ---- hidden faces ------------------------------------------------------------------------------------------------------
if not SOFT:
    golden = [Vector((math.cos(i * 2.399963) * math.sqrt(1 - z * z), math.sin(i * 2.399963) * math.sqrt(1 - z * z), z)) for i in range(32) for z in [1 - (2 * i + 1) / 32]]
    gone = 0
    for joint in {p[1] for p in pieces}:
        group = [p for p in pieces if p[1] == joint]
        verts, tris = [], []
        for _, _, bm, _ in group:
            k = len(verts)
            bm.verts.index_update()
            verts += [v.co.copy() for v in bm.verts]
            tris += [[v.index + k for v in f.verts] for f in bm.faces]
        tree = BVHTree.FromPolygons(verts, tris, all_triangles=True)
        for _, _, bm, _ in group:
            dead = []
            for f in bm.faces:
                n = f.normal
                at = f.calc_center_median() + n * 0.02
                if not any(d.dot(n) > 0.05 and tree.ray_cast(at, d)[0] is None for d in golden):
                    dead.append(f)
            gone += len(dead)
            bmesh.ops.delete(bm, geom=dead, context="FACES")
    say("hidden faces removed", gone)

# ---- simplify ------------------------------------------------------------------------------------------------------------
sizes = [(name, bm, mats, len(bm.faces), sum(f.calc_area() for f in bm.faces)) for name, _, bm, mats in pieces if len(bm.faces)]


def heavy(name):
    d = SET["detail"]
    return d.get(name, d.get(name.split(".")[0], 1.0))


def goals(budget):
    lo, hi = 0.001, 400
    for _ in range(60):
        k = math.sqrt(lo * hi)
        want = [min(n, max(8, k * heavy(name) * math.sqrt(area) * n ** 0.38)) for name, _, _, n, area in sizes]
        lo, hi = (lo, k) if sum(want) > budget else (k, hi)
    return want


if "list" in sys.argv:  # which part gets how many triangles; writes nothing
    for (name, _, _, n, area), g in sorted(zip(sizes, goals(SET["budget"][0])), key=lambda x: -x[1]):
        say("part", name, "source", n, "keeps", round(g), "area", round(area, 1))
    sys.exit()
order = [j for j, _ in sorted(joints.items(), key=lambda x: x[1])]
base = []
for name, bm, mats, n, area in sizes:
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    o = bpy.data.objects.new(f"tmp_{name}", me)
    scene.collection.objects.link(o)
    for j in order:
        o.vertex_groups.new(name=j)
    base.append(o)
lods = []
for level, budget in enumerate(SET["budget"]):
    for o, goal in zip(base, goals(budget)):
        o.modifiers.clear()
        n = len(o.data.polygons)
        if goal < n * 0.97:
            d = o.modifiers.new("d", "DECIMATE")
            d.ratio, d.use_collapse_triangulate = goal / n, True
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    made = [bpy.data.meshes.new_from_object(o.evaluated_get(dg)) for o in base]
    lods.append(made)
    say("LOD", level, "triangles", sum(len(m.polygons) for m in made))
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)

# ---- sheets: every material on a flat square -------------------------------------------------------------------------------
scene.render.engine = "CYCLES"
scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising = "CPU", 1, False
scene.render.bake.margin = 0
bpy.ops.mesh.primitive_plane_add(size=1)
flat = bpy.context.object
sheets, shine = {}, set()
KINDS = (("color", "Base Color"), ("metal", "Metallic"), ("rough", "Roughness"), ("normal", None))


def bake(m, side):
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and (n.is_active_output or len([x for x in nt.nodes if x.type == "OUTPUT_MATERIAL"]) == 1))
    shader = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if shader is None:  # a plain lamp
        lamp = next(n for n in nt.nodes if n.type == "EMISSION")
        shader = nt.nodes.new("ShaderNodeBsdfPrincipled")
        shader.inputs["Base Color"].default_value = lamp.inputs["Color"].default_value
    emit, target = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeTexImage")
    flat.data.materials.clear()
    flat.data.materials.append(m)
    got = {}
    lit = shader.inputs["Emission Color"].is_linked and shader.inputs["Emission Strength"].default_value > 0 and m.name not in SET["shine"]
    for kind, socket in KINDS + ((("glow", "Emission Color"),) if lit else ()):
        im = bpy.data.images.new("bake", side, side, alpha=False)
        im.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
        target.image = im
        for n in nt.nodes:
            n.select = False
        target.select = True
        nt.nodes.active = target
        for l in list(emit.inputs["Color"].links):
            nt.links.remove(l)
        if socket:
            s = shader.inputs[socket]
            if s.is_linked:
                nt.links.new(s.links[0].from_socket, emit.inputs["Color"])
            else:
                v = s.default_value
                emit.inputs["Color"].default_value = v[:] if hasattr(v, "__len__") else (v, v, v, 1)
            nt.links.new(emit.outputs[0], out.inputs["Surface"])
        else:
            nt.links.new(shader.outputs[0], out.inputs["Surface"])
        bpy.ops.object.bake(type="EMIT" if socket else "NORMAL")
        px = np.empty(side * side * 4, np.float32)
        im.pixels.foreach_get(px)
        got[kind] = px.reshape(side, side, 4)[:, :, :3].copy()
        bpy.data.images.remove(im)
    return got


worn = {m.materials[p.material_index].name for m in lods[0] for p in m.polygons if m.materials}
done = {}
for name, (sheet, x, y, size) in SET["sheets"].items():
    if name not in worn:
        continue
    key = (sheet, x, y)
    if key in done:
        continue
    done[key] = name
    side = int(SIDE * size)
    got = bake(bpy.data.materials[name], side)
    s = sheets.setdefault(sheet, {k: np.full((SIDE, SIDE, 3), (0.5, 0.5, 1) if k == "normal" else 0.5, np.float32) for k, _ in KINDS} | {"glow": np.zeros((SIDE, SIDE, 3), np.float32)})
    row, col = SIDE - int(y * SIDE) - side, int(x * SIDE)
    for k in got:
        s[k][row:row + side, col:col + side] = got[k]
    if "glow" in got:
        s["glow"][row:row + side, col:col + side] = got["glow"].max(2, keepdims=True)
        shine.add(sheet)
    if name in SET["shine"]:
        lum = got["color"].max(2, keepdims=True)
        s["glow"][row:row + side, col:col + side] = SET["shine"][name] * np.clip(lum * 1.3 - 0.15, 0, 1)
        if name in SET.get("lit", ()):  # dark metal that gets hot: by its own relief, not by how pale it is
            top = max(float(np.quantile(lum, 0.97)), 1e-3)
            s["glow"][row:row + side, col:col + side] = 0.18 + 0.82 * np.clip(lum / top, 0, 1) ** 0.8
        shine.add(sheet)
    say("sheet", sheet, name, side, "mean colour", got["color"].mean((0, 1)).round(3).tolist(), "metal", round(float(got["metal"].mean()), 2), "rough", round(float(got["rough"].mean()), 2))
missing = worn - set(SET["sheets"]) - set(SET["glow"])
if missing:
    raise SystemExit(f"materials without a sheet: {missing}")
if hasattr(sys.modules["mech_defs050"], "grade"):
    sys.modules["mech_defs050"].grade(NAME, sheets, shine)

looks = {}
for sheet, got in sorted(sheets.items()):
    m = bpy.data.materials.new(f"{NAME}_{sheet}")
    m.use_nodes = True
    nt, shader = m.node_tree, m.node_tree.nodes["Principled BSDF"]
    for kind, socket in (("color", "Base Color"), ("metal", "Metallic"), ("rough", "Roughness"), ("normal", "Normal"), ("glow", "Emission Color")):
        if kind == "glow" and sheet not in shine:
            continue
        px = np.ones((SIDE, SIDE, 4), np.float32)
        px[:, :, :3] = np.clip(got[kind], 0, 1)
        (OUT / f"{sheet}_{kind}.rgba").write_bytes((px[::-1] * 255 + 0.5).astype(np.uint8).tobytes())
        im = bpy.data.images.new(f"{NAME}_{sheet}_{kind}", SIDE, SIDE, alpha=False)
        im.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
        im.pixels.foreach_set(px.ravel())
        im.filepath_raw, im.file_format = str(OUT / f"{sheet}_{kind}.png"), "PNG"
        im.save()
        im.pack()
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = im
        if kind == "normal":
            bump = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(n.outputs[0], bump.inputs["Color"])
            nt.links.new(bump.outputs[0], shader.inputs["Normal"])
        elif kind == "glow":
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs["Factor"].default_value = 1
            color = next(x for x in nt.nodes if x.type == "TEX_IMAGE" and x.image.name.endswith("_color"))
            nt.links.new(n.outputs[0], mix.inputs["A"])
            nt.links.new(color.outputs[0], mix.inputs["B"])
            nt.links.new(mix.outputs["Result"], shader.inputs["Emission Color"])
            shader.inputs["Emission Strength"].default_value = 3
        else:
            nt.links.new(n.outputs[0], shader.inputs[socket])
    looks[str(sheet)] = m
for name, (color, power) in SET["glow"].items():
    m = bpy.data.materials.new(f"{NAME}_{name}")
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    n.inputs["Base Color"].default_value = n.inputs["Emission Color"].default_value = (*color, 1)
    n.inputs["Emission Strength"].default_value = 3 * power
    looks[name] = m
    for tag in ("_L", "_R") if name in SIDED else ():
        looks[name + tag] = m.copy()
        looks[name + tag].name = f"{NAME}_{name}{tag}"

# ---- one mesh per look, at most 20,000 triangles, and what the game reads ---------------------------------------------------
bpy.data.objects.remove(flat)
place = {n: (str(s[0]), s[1], s[2], s[3]) for n, s in SET["sheets"].items()}
report, bones = {"name": NAME, "side": SIDE, "sheets": sorted(sheets), "shine": sorted(shine), "glow": {n + t: list(c) for n, (c, _) in SET["glow"].items() for t in (("_L", "_R") if n in SIDED else ("",))}, "lods": []}, None
arm = bpy.data.objects.new(f"{NAME}_Joints", bpy.data.armatures.new(f"{NAME}_Joints"))
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for j in sorted(rest):
    b = arm.data.edit_bones.new(j)
    b.head, b.tail = rest[j], rest[j] + Vector((0, 0, 2))
bpy.ops.object.mode_set(mode="OBJECT")
low, high = np.full(3, 1e9), np.full(3, -1e9)
soles = {}
for level, meshes in enumerate(lods):
    bins = {}
    for me in meshes:
        me.calc_loop_triangles()
        me.shade_smooth()
        if not SOFT:
            me.set_sharp_from_angle(angle=math.radians(40))
        n = len(me.loop_triangles)
        if not n:
            continue
        co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
        loops = np.empty(n * 3, np.int32); me.loop_triangles.foreach_get("loops", loops)
        slot = np.empty(n, np.int32); me.loop_triangles.foreach_get("material_index", slot)
        lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", lv)
        nor = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get("vector", nor); nor = nor.reshape(-1, 3)
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].uv.foreach_get("vector", uv); uv = uv.reshape(-1, 2)
        w = np.zeros((len(co), 4), np.float32); wi = np.zeros((len(co), 4), np.uint8)
        for v in me.vertices:
            g = sorted(((x.weight, x.group) for x in v.groups if x.weight > 0.01), reverse=True)[:4]
            t = sum(x for x, _ in g) or 1
            for k, (x, i) in enumerate(g):
                w[v.index, k], wi[v.index, k] = x / t, i
        T = loops.reshape(-1, 3)
        for s in np.unique(slot):
            mat = me.materials[s].name
            pick = T[slot == s]
            u = uv[pick.ravel()].reshape(-1, 3, 2).copy()
            if mat in place:
                look_, x, y, size = place[mat]
                whole = np.floor(u.mean(1) if size == 1 else u.min(1) + 1e-4)[:, None, :]
                u -= whole
                if size < 1:
                    edge = 2.0 / (SIDE * size)
                    u = np.clip(u, edge, 1 - edge)
                u[:, :, 0] = x + u[:, :, 0] * size
                u[:, :, 1] = 1 - y - size + u[:, :, 1] * size
            else:
                look_ = mat
            if mat in SET.get("lit", ()):  # a mesh of its own, so the game can switch it on
                look_ += "~" + mat
            held = wi[lv[pick.ravel()]].reshape(-1, 3, 4)[:, 0, 0]
            if mat in SIDED:  # the lamps of one arm only
                for tag in ("_L", "_R"):
                    own = np.isin(held, [i for j, i in joints.items() if j.endswith(tag)])
                    if own.any():
                        c = np.repeat(own, 3)
                        bins.setdefault(mat + tag, []).append((co[lv[pick.ravel()]][c], nor[pick.ravel()][c], u.reshape(-1, 2)[c], w[lv[pick.ravel()]][c], wi[lv[pick.ravel()]][c]))
                continue
            for tag in ("",) + APART:  # a weapon is a mesh of its own, so the game can hide it
                own = np.isin(held, [i for j, i in joints.items() if j[:-2].rstrip("0123456789") == tag]) if tag else ~np.isin(held, [i for j, i in joints.items() if j[:-2].rstrip("0123456789") in APART])
                if own.any():
                    c = np.repeat(own, 3)
                    bins.setdefault(look_ + (f"@{tag}" if tag else ""), []).append((co[lv[pick.ravel()]][c], nor[pick.ravel()][c], u.reshape(-1, 2)[c], w[lv[pick.ravel()]][c], wi[lv[pick.ravel()]][c]))
    blob, rows = bytearray(), []
    col = bpy.data.collections.new(f"{NAME}_LOD{level}")
    scene.collection.children.link(col)
    for look_, l in sorted(bins.items()):
        P, N, U, W, I = (np.concatenate([x[k] for x in l]) for k in range(5))
        total = len(P) // 3
        if level == 0:
            low, high = np.minimum(low, P.min(0)), np.maximum(high, P.max(0))
            for side in ("_L", "_R"):
                feet = [joints[j] for j in ("Foot" + side, "Toe" + side) if j in joints]
                near = P[np.isin(I[:, 0], feet) & (P[:, 2] < 2.2)]
                if len(near):
                    a, b = soles.get(side, (np.full(3, 1e9), np.full(3, -1e9)))
                    soles[side] = (np.minimum(a, near.min(0)), np.maximum(b, near.max(0)))
        cuts = max(1, math.ceil(total / 19500))
        rank = np.argsort(P.reshape(-1, 3, 3)[:, :, 2].mean(1), kind="stable")
        for part in range(cuts):
            tri = np.sort(rank[total * part // cuts: total * (part + 1) // cuts])
            c = (tri[:, None] * 3 + np.arange(3)).ravel()
            key = np.concatenate([np.round(P[c], 3), I[c], np.round(W[c], 2)], 1)
            _, first, vi = np.unique(key, axis=0, return_index=True, return_inverse=True)
            vi = vi.ravel()
            p, ww, ii = P[c][first], W[c][first], I[c][first]
            un, ni = np.unique(np.round(N[c] * 100).astype(np.int8), axis=0, return_inverse=True)
            uu, ui = np.unique(np.round(U[c] * 8192).astype(np.int32), axis=0, return_inverse=True)
            game = lambda v: np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1)
            row = {"look": look_, "tris": len(tri), "verts": len(p), "normals": len(un), "uvs": len(uu), "at": len(blob)}
            W8 = np.round(ww * 255).astype(np.uint8)
            blob += game(p).astype(np.float32).tobytes() + ii.tobytes() + W8.tobytes() + game(un).astype(np.int8).tobytes()
            blob += b"\0" * (-len(blob) % 4) + (uu.astype(np.float32) / 8192 * (1, -1) + (0, 1)).astype(np.float32).tobytes()
            blob += vi.astype(np.uint32).tobytes() + ni.ravel().astype(np.uint32).tobytes() + ui.ravel().astype(np.uint32).tobytes()
            rows.append(row)
            me = bpy.data.meshes.new(f"{NAME}_{look_}_{part}_LOD{level}")
            me.from_pydata(p.tolist(), [], vi.reshape(-1, 3).tolist())
            me.uv_layers.new(name="UV").uv.foreach_set("vector", U[c].astype(np.float32).ravel())
            me.shade_smooth()
            me.normals_split_custom_set(N[c].tolist())
            me.materials.append(looks[re.split("[@~]", look_)[0]])
            o = bpy.data.objects.new(me.name, me)
            col.objects.link(o)
            for j in order:
                o.vertex_groups.new(name=j)
            for k in range(4):
                for j in np.unique(ii[:, k]):
                    for x in np.unique(W8[(ii[:, k] == j), k]):
                        if x:
                            o.vertex_groups[int(j)].add(np.nonzero((ii[:, k] == j) & (W8[:, k] == x))[0].tolist(), float(x) / 255, "ADD")
            o.modifiers.new("Joints", "ARMATURE").object = arm
            o.parent = arm
    (OUT / f"lod{level}.bin").write_bytes(blob)
    report["lods"].append(rows)
    say("LOD", level, "meshes", len(rows), "triangles", sum(r["tris"] for r in rows), "bytes", len(blob))
turn = lambda v: [round(float(-v[0]), 4), round(float(v[2]), 4), round(float(v[1]), 4)]
report["joints"] = {j: turn(rest[j]) for j in sorted(rest)}
report["order"] = order
report["low"], report["high"] = [round(float(-high[0]), 3), round(float(low[2]), 3), round(float(low[1]), 3)], [round(float(-low[0]), 3), round(float(high[2]), 3), round(float(high[1]), 3)]
report["soles"] = {s: {"out": [round(float(a[0]), 2), round(float(b[0]), 2)], "toe": round(float(a[1]), 3), "heel": round(float(b[1]), 3), "low": round(float(a[2]), 3)} for s, (a, b) in soles.items()}
if (OUT / "arm.json").exists():  # tools/mech_caster050.py
    arm_ = json.loads((OUT / "arm.json").read_text())
    report["clips"] = {k: {look(n): [[round(v, 3) for v in row] for row in rows] for n, rows in arm_[k].items()} for k in ("caster", "sword")}
if "kit" in SET:
    report["sockets"] = mech_parts050.SOCKETS
(OUT / "mech.json").write_text(json.dumps(report), encoding="utf-8")
for m in [m for m in bpy.data.materials if m not in looks.values()]:
    bpy.data.materials.remove(m)
for level in (1, 2):
    bpy.data.collections[f"{NAME}_LOD{level}"].hide_render = True
bpy.data.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / f"{NAME}_game.blend"), compress=True)
say("saved; tall", report["high"][1], "soles", report["soles"])
