"""Build TITAN SYNC Alpha 0.4.0 detailed Dock 07 mech, hangar, rig, 3s weighted animation,
automated mesh audit (pivot/scale/normals/tris), local GLB/FBX export, before/after stills & 3s video.
Run from TITAN_QA040 root with Blender 5.3:
  blender --background --python tools/dock07_qa040.py
"""
import json
import math
import shutil
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Euler, Matrix

ROOT = Path.cwd()
ART_DIR = ROOT / "art"
EXPORT_DIR = ART_DIR / "export"
PREVIEW_DIR = ART_DIR / "preview_qa040"
ART_DIR.mkdir(exist_ok=True)
EXPORT_DIR.mkdir(exist_ok=True)
PREVIEW_DIR.mkdir(exist_ok=True)

# Keep original Dock07.png untouched as BEFORE reference copy
orig_png = ART_DIR / "Dock07.png"
if orig_png.exists():
    shutil.copy2(orig_png, PREVIEW_DIR / "before_dock07_orig.png")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.context.preferences.filepaths.save_version = 0

scene.render.fps = 30
scene.frame_start = 1
scene.frame_end = 90

# World: Night Harbor industrial blue ambient (avoid 1-9s pitch-black underexposure)
world = bpy.data.worlds.new("NightHarbor_QA040")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
bg.inputs[0].default_value = (0.018, 0.042, 0.075, 1.0)
bg.inputs[1].default_value = 0.85

# ---------------------------------------------------------------------------
# 1. PBR MATERIALS (Industrial Military Sci-Fi palette)
# ---------------------------------------------------------------------------
def make_mat(name, color, metallic=0.65, roughness=0.32, emit=0.0, coat=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    return m

M_TITANIUM = make_mat("Armor_Titanium", (0.28, 0.39, 0.50), metallic=0.78, roughness=0.30, coat=0.15)
M_SLATE = make_mat("Armor_Slate", (0.12, 0.19, 0.28), metallic=0.72, roughness=0.36)
M_CARBON = make_mat("Frame_Carbon", (0.045, 0.065, 0.095), metallic=0.55, roughness=0.44)
M_HAZARD = make_mat("Trim_Hazard", (0.94, 0.28, 0.04), metallic=0.25, roughness=0.34, coat=0.20)
M_CHROME = make_mat("Chrome_Piston", (0.82, 0.88, 0.94), metallic=0.96, roughness=0.14)
M_DECK = make_mat("Deck_WetSteel", (0.055, 0.082, 0.118), metallic=0.45, roughness=0.19, coat=0.35)
M_BAY = make_mat("Bay_Steel", (0.085, 0.118, 0.160), metallic=0.68, roughness=0.38)
M_CYAN = make_mat("Emissive_Cyan", (0.06, 0.88, 1.0), metallic=0.10, roughness=0.15, emit=7.5)
M_AMBER = make_mat("Emissive_Amber", (1.0, 0.42, 0.05), metallic=0.10, roughness=0.20, emit=5.8)
M_WHITE_LED = make_mat("Emissive_BayLamp", (0.78, 0.92, 1.0), metallic=0.05, roughness=0.15, emit=6.5)

# Collections
col_mech = bpy.data.collections.new("Mech_TS_MK1")
col_bay = bpy.data.collections.new("Hangar_Dock07")
col_lights = bpy.data.collections.new("Lights_Camera")
scene.collection.children.link(col_mech)
scene.collection.children.link(col_bay)
scene.collection.children.link(col_lights)

# ---------------------------------------------------------------------------
# 2. CLEAN GEOMETRY BUILDER (guaranteed pivot, applied scale, outward normals)
# ---------------------------------------------------------------------------
def build_part_mesh(name, pivot_world, shapes, collection, bevel_width=0.045, bevel_segs=2):
    """Build a multi-primitive clean mesh with origin at pivot_world, scale (1,1,1),
    outward normals, real plate thickness/bevels, and per-face materials."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj.location = Vector(pivot_world)

    bm = bmesh.new()
    mat_index_map = {}

    def get_mat_idx(mat):
        if mat.name not in mat_index_map:
            mat_index_map[mat.name] = len(obj.data.materials)
            obj.data.materials.append(mat)
        return mat_index_map[mat.name]

    piv = Vector(pivot_world)
    for spec in shapes:
        kind = spec["kind"]
        pos = Vector(spec["pos"]) - piv
        size = spec["size"]
        rot = Euler(spec.get("rot", (0.0, 0.0, 0.0)), "XYZ")
        mat_idx = get_mat_idx(spec["mat"])

        before_faces = set(bm.faces)
        if kind == "box":
            mat_xform = Matrix.Translation(pos) @ rot.to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
            bmesh.ops.create_cube(bm, size=1.0, matrix=mat_xform)
        elif kind == "cyl":
            # size = (radius_x, radius_y, depth)
            segs = spec.get("segs", 16)
            mat_xform = Matrix.Translation(pos) @ rot.to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], 1.0, 1.0))
            bmesh.ops.create_cone(
                bm,
                cap_ends=True,
                cap_tris=False,
                segments=segs,
                radius1=1.0,
                radius2=spec.get("top_ratio", 1.0),
                depth=size[2],
                matrix=mat_xform,
            )
        elif kind == "wedge":
            # Tapered armor plate (wider bottom or slanted front)
            mat_xform = Matrix.Translation(pos) @ rot.to_matrix().to_4x4()
            res = bmesh.ops.create_cube(bm, size=1.0)
            verts = res["verts"]
            sx, sy, sz = size[0], size[1], size[2]
            taper_x = spec.get("taper_x", 0.82)
            taper_y = spec.get("taper_y", 0.78)
            for v in verts:
                vx, vy, vz = v.co.x * sx, v.co.y * sy, v.co.z * sz
                if v.co.z > 0:
                    vx *= taper_x
                    vy *= taper_y
                v.co = mat_xform @ Vector((vx, vy, vz))

        for f in bm.faces:
            if f not in before_faces:
                f.material_index = mat_idx

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    if bevel_width > 0.0:
        mod = obj.modifiers.new("ArmorBevel", "BEVEL")
        mod.width = bevel_width
        mod.segments = bevel_segs
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(32.0)
        mod.harden_normals = False
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)

    # Final outward normal verification pass
    bm2 = bmesh.new()
    bm2.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    bm2.to_mesh(obj.data)
    bm2.free()
    obj.data.update()
    return obj

# ---------------------------------------------------------------------------
# 3. ARMATURE (HIERARCHICAL MECH RIG WITH HYDRAULIC PISTON BONES)
# ---------------------------------------------------------------------------
arm_data = bpy.data.armatures.new("TS_MK1_Armature")
arm_obj = bpy.data.objects.new("TS_MK1_Rig", arm_data)
col_mech.objects.link(arm_obj)
bpy.context.view_layer.objects.active = arm_obj
arm_obj.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones

BONE_DEF = {
    # name: (head, tail, parent, use_connect)
    "Root": ((0.0, 0.0, 0.0), (0.0, -1.0, 0.0), None, False),
    "Pelvis": ((0.0, 0.0, 4.30), (0.0, 0.0, 5.10), "Root", False),
    "Spine": ((0.0, 0.0, 5.10), (0.0, 0.0, 5.95), "Pelvis", True),
    "Torso": ((0.0, 0.0, 5.95), (0.0, 0.0, 7.85), "Spine", True),
    "Head": ((0.0, -0.05, 7.95), (0.0, -0.05, 9.05), "Torso", False),
}

for side, sgn in [("L", -1.0), ("R", 1.0)]:
    BONE_DEF[f"Thigh_{side}"] = ((sgn * 1.18, 0.0, 4.15), (sgn * 1.18, -0.08, 2.38), "Pelvis", False)
    BONE_DEF[f"Shin_{side}"] = ((sgn * 1.18, -0.08, 2.38), (sgn * 1.18, 0.05, 0.72), f"Thigh_{side}", True)
    BONE_DEF[f"Foot_{side}"] = ((sgn * 1.18, 0.05, 0.72), (sgn * 1.18, -1.05, 0.18), f"Shin_{side}", True)

    BONE_DEF[f"Shoulder_{side}"] = ((sgn * 2.18, 0.0, 7.20), (sgn * 2.86, 0.0, 7.12), "Torso", False)
    BONE_DEF[f"UpperArm_{side}"] = ((sgn * 2.75, 0.0, 6.85), (sgn * 2.75, -0.10, 5.18), f"Shoulder_{side}", False)
    BONE_DEF[f"Forearm_{side}"] = ((sgn * 2.75, -0.10, 5.18), (sgn * 2.75, -0.42, 3.68), f"UpperArm_{side}", True)
    BONE_DEF[f"Hand_{side}"] = ((sgn * 2.75, -0.42, 3.68), (sgn * 2.75, -0.58, 2.95), f"Forearm_{side}", True)

    # Hydraulic piston bone pairs (positioned on outer lateral shin & front-chest shoulder so visibly flexing!)
    BONE_DEF[f"AnklePistonTarget_{side}"] = ((sgn * 1.96, -0.15, 0.56), (sgn * 1.96, -0.15, 0.85), f"Foot_{side}", False)
    BONE_DEF[f"AnklePiston_{side}"] = ((sgn * 1.94, 0.08, 2.18), (sgn * 1.96, -0.15, 0.56), f"Shin_{side}", False)

    BONE_DEF[f"ShoulderPistonTarget_{side}"] = ((sgn * 2.24, -0.68, 6.82), (sgn * 2.24, -0.68, 7.12), f"Shoulder_{side}", False)
    BONE_DEF[f"ShoulderPiston_{side}"] = ((sgn * 1.18, -0.78, 5.72), (sgn * 2.24, -0.68, 6.82), "Torso", False)

for bname, (head, tail, parent, conn) in BONE_DEF.items():
    bone = eb.new(bname)
    bone.head = Vector(head)
    bone.tail = Vector(tail)
    if parent:
        bone.parent = eb[parent]
        bone.use_connect = conn

bpy.ops.object.mode_set(mode="POSE")
pb = arm_obj.pose.bones
for side in ("L", "R"):
    # Ankle piston stretches/tracks dynamically with ankle/foot motion
    ap = pb[f"AnklePiston_{side}"]
    c1 = ap.constraints.new("STRETCH_TO")
    c1.target = arm_obj
    c1.subtarget = f"AnklePistonTarget_{side}"
    c1.volume = "NO_VOLUME"

    # Shoulder hydraulic strut tracks shoulder armor lift
    sp = pb[f"ShoulderPiston_{side}"]
    c2 = sp.constraints.new("STRETCH_TO")
    c2.target = arm_obj
    c2.subtarget = f"ShoulderPistonTarget_{side}"
    c2.volume = "NO_VOLUME"

bpy.ops.object.mode_set(mode="OBJECT")
arm_obj.select_set(False)

# Helper: parent separated joint mesh directly to its bone (keeping world pivot exact)
JOINT_OBJECTS = []
def attach_to_bone(obj, bone_name):
    obj.parent = arm_obj
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    # Compensate Blender's bone-tail attachment so object origin sits cleanly at bone HEAD
    bone = arm_obj.data.bones[bone_name]
    obj.matrix_parent_inverse = (arm_obj.matrix_world @ bone.matrix_local @ Matrix.Translation((0, bone.length, 0))).inverted()
    JOINT_OBJECTS.append((obj, bone_name, Vector(BONE_DEF[bone_name][0])))

# ---------------------------------------------------------------------------
# 4. BUILD DETAILED SEPARATED JOINT MESHES (REAL THICKNESS, PISTONS, REACTOR)
# ---------------------------------------------------------------------------
# Pelvis
pelvis_obj = build_part_mesh(
    "Mech_Pelvis",
    BONE_DEF["Pelvis"][0],
    [
        {"kind": "box", "pos": (0, 0, 4.35), "size": (2.55, 1.72, 0.96), "mat": M_CARBON},
        {"kind": "wedge", "pos": (0, -0.78, 4.32), "size": (1.42, 0.56, 0.92), "mat": M_TITANIUM, "taper_x": 0.72, "taper_y": 0.70},
        {"kind": "box", "pos": (0, -0.96, 4.10), "size": (0.76, 0.36, 0.42), "mat": M_HAZARD},
        {"kind": "cyl", "pos": (0, 0, 4.15), "size": (0.48, 0.48, 2.68), "rot": (0, math.pi / 2, 0), "mat": M_CARBON, "segs": 16},
        {"kind": "box", "pos": (-1.38, 0.0, 4.46), "size": (0.34, 1.32, 0.72), "rot": (0, -0.18, 0), "mat": M_SLATE},
        {"kind": "box", "pos": (1.38, 0.0, 4.46), "size": (0.34, 1.32, 0.72), "rot": (0, 0.18, 0), "mat": M_SLATE},
        {"kind": "box", "pos": (-1.52, -0.15, 4.46), "size": (0.08, 0.76, 0.10), "mat": M_CYAN},
        {"kind": "box", "pos": (1.52, -0.15, 4.46), "size": (0.08, 0.76, 0.10), "mat": M_CYAN},
    ],
    col_mech,
    bevel_width=0.04,
)
attach_to_bone(pelvis_obj, "Pelvis")

# Spine (abdomen layered hydraulic ribs)
spine_shapes = [
    {"kind": "box", "pos": (0, 0.05, 5.48), "size": (1.92, 1.48, 1.12), "mat": M_CARBON},
]
for k in range(3):
    z = 5.08 + k * 0.33
    spine_shapes.append({"kind": "wedge", "pos": (0, -0.78, z), "size": (1.58 + k * 0.14, 0.42, 0.25), "mat": M_TITANIUM, "taper_x": 0.90, "taper_y": 0.75})
for sgn in (-1.0, 1.0):
    spine_shapes.append({"kind": "cyl", "pos": (sgn * 0.88, -0.45, 5.45), "size": (0.14, 0.14, 1.02), "mat": M_CHROME, "segs": 12})
    spine_shapes.append({"kind": "cyl", "pos": (sgn * 0.88, -0.45, 5.20), "size": (0.20, 0.20, 0.46), "mat": M_SLATE, "segs": 12})
spine_obj = build_part_mesh("Mech_Spine", BONE_DEF["Spine"][0], spine_shapes, col_mech, bevel_width=0.03)
attach_to_bone(spine_obj, "Spine")

# Torso + Heavy Chest Armor + Twin Vent Stacks + Silhouette Rim Strips
torso_shapes = [
    {"kind": "box", "pos": (0, 0.08, 6.86), "size": (3.76, 2.02, 1.92), "mat": M_SLATE},
    {"kind": "wedge", "pos": (0, -0.68, 7.12), "size": (3.92, 1.05, 1.38), "mat": M_TITANIUM, "taper_x": 0.92, "taper_y": 0.78},
    # Angled pectoral armor plates (real thickness)
    {"kind": "box", "pos": (-1.28, -1.16, 7.05), "size": (1.56, 0.44, 1.08), "rot": (0.10, 0.0, 0.24), "mat": M_TITANIUM},
    {"kind": "box", "pos": (1.28, -1.16, 7.05), "size": (1.56, 0.44, 1.08), "rot": (0.10, 0.0, -0.24), "mat": M_TITANIUM},
    # Rim cyan strips on chest edges for instant silhouette read
    {"kind": "box", "pos": (-1.42, -1.42, 7.16), "size": (0.98, 0.08, 0.11), "rot": (0.10, 0.0, 0.24), "mat": M_CYAN},
    {"kind": "box", "pos": (1.42, -1.42, 7.16), "size": (0.98, 0.08, 0.11), "rot": (0.10, 0.0, -0.24), "mat": M_CYAN},
    # Collar / neck guard
    {"kind": "box", "pos": (0, 0.12, 7.88), "size": (2.25, 1.72, 0.36), "mat": M_CARBON},
    {"kind": "box", "pos": (0, -0.78, 7.92), "size": (1.85, 0.28, 0.34), "mat": M_HAZARD},
    # Twin dorsal reactor exhaust stacks & amber heat beacons
    {"kind": "box", "pos": (-1.42, 0.96, 7.85), "size": (0.62, 0.82, 2.45), "rot": (0.12, -0.10, 0), "mat": M_CARBON},
    {"kind": "box", "pos": (1.42, 0.96, 7.85), "size": (0.62, 0.82, 2.45), "rot": (0.12, 0.10, 0), "mat": M_CARBON},
    {"kind": "box", "pos": (-1.52, 1.08, 9.08), "size": (0.56, 0.68, 0.22), "mat": M_AMBER},
    {"kind": "box", "pos": (1.52, 1.08, 9.08), "size": (0.56, 0.68, 0.22), "mat": M_AMBER},
    # Back reactor spine glow strip (for over-the-shoulder gameplay readability)
    {"kind": "box", "pos": (0, 1.15, 6.90), "size": (0.42, 0.18, 1.48), "mat": M_CYAN},
]
torso_obj = build_part_mesh("Mech_Torso", BONE_DEF["Torso"][0], torso_shapes, col_mech, bevel_width=0.04)
attach_to_bone(torso_obj, "Torso")

# Separate Reactor Core Assembly (Cage + Multi-Ring Turbine + Glowing Ion Core)
reactor_shapes = [
    {"kind": "cyl", "pos": (0, -1.24, 6.72), "size": (0.86, 0.86, 0.32), "rot": (math.pi / 2, 0, 0), "mat": M_CARBON, "segs": 24},
    {"kind": "cyl", "pos": (0, -1.40, 6.72), "size": (0.72, 0.72, 0.22), "rot": (math.pi / 2, 0, 0), "mat": M_HAZARD, "segs": 24},
    {"kind": "cyl", "pos": (0, -1.50, 6.72), "size": (0.56, 0.56, 0.18), "rot": (math.pi / 2, 0, 0), "mat": M_CARBON, "segs": 24},
    {"kind": "cyl", "pos": (0, -1.56, 6.72), "size": (0.43, 0.43, 0.16), "rot": (math.pi / 2, 0, 0), "mat": M_CYAN, "segs": 24},
]
# 6 protective armored cage ribs over the reactor core
for k in range(6):
    ang = k * (math.pi / 3.0)
    rx = math.cos(ang) * 0.54
    rz = 6.72 + math.sin(ang) * 0.54
    reactor_shapes.append({"kind": "box", "pos": (rx, -1.58, rz), "size": (0.34, 0.10, 0.10), "rot": (0, -ang, 0), "mat": M_SLATE})
reactor_obj = build_part_mesh("Mech_ReactorCore", BONE_DEF["Torso"][0], reactor_shapes, col_mech, bevel_width=0.02, bevel_segs=1)
attach_to_bone(reactor_obj, "Torso")

# Head / Dual-Pilot Conn-Pod (Twin visor slits expressing 2 pilots, 1 machine)
head_obj = build_part_mesh(
    "Mech_Head",
    BONE_DEF["Head"][0],
    [
        {"kind": "box", "pos": (0, -0.05, 8.38), "size": (1.58, 1.54, 0.96), "mat": M_CARBON},
        {"kind": "wedge", "pos": (0, -0.06, 8.86), "size": (1.76, 1.76, 0.44), "mat": M_TITANIUM, "taper_x": 0.84, "taper_y": 0.84},
        # Dual-seat split visor (Left & Right cockpit pods)
        {"kind": "box", "pos": (-0.36, -0.84, 8.42), "size": (0.56, 0.14, 0.18), "mat": M_CYAN},
        {"kind": "box", "pos": (0.36, -0.84, 8.42), "size": (0.56, 0.14, 0.18), "mat": M_CYAN},
        {"kind": "box", "pos": (0.0, -0.86, 8.42), "size": (0.14, 0.18, 0.34), "mat": M_SLATE},
        # Asymmetric tactical sensor mast
        {"kind": "box", "pos": (0.78, 0.25, 9.24), "size": (0.10, 0.22, 0.88), "mat": M_TITANIUM},
        {"kind": "box", "pos": (0.78, 0.25, 9.68), "size": (0.12, 0.16, 0.14), "mat": M_AMBER},
    ],
    col_mech,
    bevel_width=0.03,
)
attach_to_bone(head_obj, "Head")

# Limbs (Left & Right) + Hydraulic Pistons
for side, sgn in [("L", -1.0), ("R", 1.0)]:
    # Thigh
    thigh_obj = build_part_mesh(
        f"Mech_Thigh_{side}",
        BONE_DEF[f"Thigh_{side}"][0],
        [
            {"kind": "box", "pos": (sgn * 1.18, 0.0, 3.30), "size": (1.10, 1.24, 1.72), "mat": M_CARBON},
            {"kind": "wedge", "pos": (sgn * 1.22, -0.32, 3.34), "size": (1.28, 0.92, 1.56), "rot": (0, 0, -sgn * 0.06), "mat": M_TITANIUM, "taper_x": 0.92, "taper_y": 0.88},
            {"kind": "box", "pos": (sgn * 1.76, -0.05, 3.32), "size": (0.28, 0.96, 1.24), "mat": M_SLATE},
            {"kind": "cyl", "pos": (sgn * 1.18, -0.08, 2.38), "size": (0.46, 0.46, 1.26), "rot": (0, math.pi / 2, 0), "mat": M_CARBON, "segs": 16},
        ],
        col_mech,
        bevel_width=0.04,
    )
    attach_to_bone(thigh_obj, f"Thigh_{side}")

    # Shin + Layered Knee Guard + Vent Slats
    shin_shapes = [
        {"kind": "box", "pos": (sgn * 1.18, 0.04, 1.56), "size": (1.14, 1.30, 1.98), "mat": M_CARBON},
        {"kind": "wedge", "pos": (sgn * 1.18, -0.58, 1.54), "size": (1.08, 0.62, 1.66), "mat": M_TITANIUM, "taper_x": 0.88, "taper_y": 0.80},
        # Heavy hazard knee bumper
        {"kind": "wedge", "pos": (sgn * 1.18, -0.84, 2.36), "size": (1.14, 0.64, 0.84), "mat": M_HAZARD, "taper_x": 0.86, "taper_y": 0.72},
        # Side shin stabilizer plate + rim strip
        {"kind": "box", "pos": (sgn * 1.76, 0.02, 1.52), "size": (0.26, 0.94, 1.44), "mat": M_SLATE},
        {"kind": "box", "pos": (sgn * 1.90, -0.10, 1.52), "size": (0.06, 0.52, 0.96), "mat": M_CYAN},
    ]
    for j in range(3):
        shin_shapes.append({"kind": "box", "pos": (sgn * 1.18, -0.92, 1.08 + j * 0.24), "size": (0.64, 0.10, 0.10), "mat": M_CARBON})
    shin_obj = build_part_mesh(f"Mech_Shin_{side}", BONE_DEF[f"Shin_{side}"][0], shin_shapes, col_mech, bevel_width=0.035)
    attach_to_bone(shin_obj, f"Shin_{side}")

    # Load-Bearing Foot (Wide forefoot pad, heel counterweight, ankle clamp, amber load beacons)
    foot_obj = build_part_mesh(
        f"Mech_Foot_{side}",
        BONE_DEF[f"Foot_{side}"][0],
        [
            # Sole compression block
            {"kind": "box", "pos": (sgn * 1.18, -0.36, 0.18), "size": (1.72, 2.74, 0.36), "mat": M_CARBON},
            # Sloped armored forefoot
            {"kind": "wedge", "pos": (sgn * 1.18, -0.78, 0.54), "size": (1.64, 1.62, 0.48), "mat": M_TITANIUM, "taper_x": 0.86, "taper_y": 0.72},
            # Heel anchor counterweight
            {"kind": "box", "pos": (sgn * 1.18, 0.76, 0.48), "size": (1.42, 0.76, 0.46), "mat": M_SLATE},
            # Toe grip claws
            {"kind": "box", "pos": (sgn * 0.72, -1.72, 0.16), "size": (0.48, 0.34, 0.28), "mat": M_SLATE},
            {"kind": "box", "pos": (sgn * 1.64, -1.72, 0.16), "size": (0.48, 0.34, 0.28), "mat": M_SLATE},
            # Ankle collar & amber ground-load strip
            {"kind": "cyl", "pos": (sgn * 1.18, 0.05, 0.72), "size": (0.48, 0.48, 1.24), "rot": (0, math.pi / 2, 0), "mat": M_CARBON, "segs": 16},
            {"kind": "box", "pos": (sgn * 2.02, -0.42, 0.36), "size": (0.08, 0.96, 0.12), "mat": M_AMBER},
        ],
        col_mech,
        bevel_width=0.03,
    )
    attach_to_bone(foot_obj, f"Foot_{side}")

    # Shoulder Pauldron (Thick beveled hazard armor + cooling fins)
    sh_shapes = [
        {"kind": "wedge", "pos": (sgn * 2.66, 0.0, 7.26), "size": (1.74, 2.34, 1.44), "rot": (0, -sgn * 0.18, 0), "mat": M_HAZARD, "taper_x": 0.84, "taper_y": 0.86},
        {"kind": "box", "pos": (sgn * 2.52, 0.0, 6.95), "size": (1.30, 1.80, 0.92), "mat": M_CARBON},
        {"kind": "box", "pos": (sgn * 3.46, 0.0, 7.22), "size": (0.14, 1.56, 0.16), "mat": M_CYAN},
    ]
    for j in range(3):
        sh_shapes.append({"kind": "box", "pos": (sgn * 2.68, -1.16, 6.90 + j * 0.22), "size": (0.86, 0.12, 0.09), "mat": M_CARBON})
    sh_obj = build_part_mesh(f"Mech_Shoulder_{side}", BONE_DEF[f"Shoulder_{side}"][0], sh_shapes, col_mech, bevel_width=0.04)
    attach_to_bone(sh_obj, f"Shoulder_{side}")

    # Upper Arm
    uarm_obj = build_part_mesh(
        f"Mech_UpperArm_{side}",
        BONE_DEF[f"UpperArm_{side}"][0],
        [
            {"kind": "box", "pos": (sgn * 2.75, -0.02, 5.98), "size": (1.02, 1.22, 1.72), "mat": M_CARBON},
            {"kind": "box", "pos": (sgn * 3.24, -0.04, 6.02), "size": (0.34, 1.06, 1.38), "mat": M_SLATE},
            {"kind": "cyl", "pos": (sgn * 2.75, -0.10, 5.18), "size": (0.42, 0.42, 1.18), "rot": (0, math.pi / 2, 0), "mat": M_CHROME, "segs": 16},
        ],
        col_mech,
        bevel_width=0.035,
    )
    attach_to_bone(uarm_obj, f"UpperArm_{side}")

    # Forearm (Left has integrated ballistic shield bumper; Right has plasma cannon rail pod)
    farm_shapes = [
        {"kind": "box", "pos": (sgn * 2.75, -0.26, 4.42), "size": (1.24, 1.54, 1.76), "mat": M_TITANIUM},
        {"kind": "box", "pos": (sgn * 2.75, -0.26, 4.42), "size": (0.94, 1.66, 1.36), "mat": M_CARBON},
    ]
    if side == "L":
        farm_shapes.extend([
            {"kind": "wedge", "pos": (-3.50, -0.32, 4.42), "size": (0.34, 1.88, 2.30), "mat": M_SLATE, "taper_x": 0.90, "taper_y": 0.88},
            {"kind": "box", "pos": (-3.68, -0.32, 4.42), "size": (0.08, 1.24, 0.18), "mat": M_HAZARD},
            {"kind": "box", "pos": (-3.68, -0.32, 4.82), "size": (0.08, 0.94, 0.10), "mat": M_CYAN},
        ])
    else:
        farm_shapes.extend([
            {"kind": "box", "pos": (3.44, -0.44, 4.52), "size": (0.46, 1.92, 0.72), "mat": M_SLATE},
            {"kind": "cyl", "pos": (3.48, -1.52, 4.52), "size": (0.16, 0.16, 0.82), "rot": (math.pi / 2, 0, 0), "mat": M_CHROME, "segs": 14},
            {"kind": "box", "pos": (3.70, -0.50, 4.52), "size": (0.07, 1.15, 0.12), "mat": M_CYAN},
        ])
    farm_obj = build_part_mesh(f"Mech_Forearm_{side}", BONE_DEF[f"Forearm_{side}"][0], farm_shapes, col_mech, bevel_width=0.035)
    attach_to_bone(farm_obj, f"Forearm_{side}")

    # Hand / Hydraulic Fist
    hand_shapes = [
        {"kind": "box", "pos": (sgn * 2.75, -0.46, 3.36), "size": (1.02, 1.06, 0.76), "mat": M_CARBON},
        {"kind": "box", "pos": (sgn * 2.75, -0.98, 3.36), "size": (0.94, 0.24, 0.56), "mat": M_TITANIUM},
    ]
    for f_idx in range(4):
        fx = sgn * (2.38 + f_idx * 0.24)
        hand_shapes.append({"kind": "box", "pos": (fx, -0.82, 2.94), "size": (0.18, 0.36, 0.48), "mat": M_SLATE})
    hand_obj = build_part_mesh(f"Mech_Hand_{side}", BONE_DEF[f"Hand_{side}"][0], hand_shapes, col_mech, bevel_width=0.025)
    attach_to_bone(hand_obj, f"Hand_{side}")

    # Hydraulic Ankle Piston Mesh (oriented along bone local Y -> stretches cleanly with STRETCH_TO)
    ap_head = Vector(BONE_DEF[f"AnklePiston_{side}"][0])
    ap_tail = Vector(BONE_DEF[f"AnklePiston_{side}"][1])
    ap_len = (ap_tail - ap_head).length
    ap_mid_upper = ap_head.lerp(ap_tail, 0.28)
    ap_mid_rod = ap_head.lerp(ap_tail, 0.62)
    ap_dir = (ap_tail - ap_head).normalized()
    ap_rot = Vector((0, 0, 1)).rotation_difference(ap_dir).to_euler()
    ap_obj = build_part_mesh(
        f"Mech_AnklePiston_{side}",
        ap_head,
        [
            {"kind": "cyl", "pos": ap_mid_upper, "size": (0.20, 0.20, ap_len * 0.54), "rot": ap_rot, "mat": M_HAZARD, "segs": 14},
            {"kind": "cyl", "pos": ap_mid_rod, "size": (0.11, 0.11, ap_len * 0.76), "rot": ap_rot, "mat": M_CHROME, "segs": 12},
        ],
        col_mech,
        bevel_width=0.012,
        bevel_segs=1,
    )
    attach_to_bone(ap_obj, f"AnklePiston_{side}")

    # Hydraulic Shoulder Strut Piston
    sp_head = Vector(BONE_DEF[f"ShoulderPiston_{side}"][0])
    sp_tail = Vector(BONE_DEF[f"ShoulderPiston_{side}"][1])
    sp_len = (sp_tail - sp_head).length
    sp_dir = (sp_tail - sp_head).normalized()
    sp_rot = Vector((0, 0, 1)).rotation_difference(sp_dir).to_euler()
    sp_obj = build_part_mesh(
        f"Mech_ShoulderPiston_{side}",
        sp_head,
        [
            {"kind": "cyl", "pos": sp_head.lerp(sp_tail, 0.30), "size": (0.17, 0.17, sp_len * 0.52), "rot": sp_rot, "mat": M_SLATE, "segs": 12},
            {"kind": "cyl", "pos": sp_head.lerp(sp_tail, 0.65), "size": (0.10, 0.10, sp_len * 0.72), "rot": sp_rot, "mat": M_CHROME, "segs": 12},
        ],
        col_mech,
        bevel_width=0.01,
        bevel_segs=1,
    )
    attach_to_bone(sp_obj, f"ShoulderPiston_{side}")

# ---------------------------------------------------------------------------
# 5. DOCK 07 HANGAR BAY & ANIMATED RELEASE CLAMPS
# ---------------------------------------------------------------------------
bay_static = [
    # Wet steel launch deck
    {"kind": "box", "pos": (0, -4, -0.30), "size": (46, 56, 0.60), "mat": M_DECK},
    # Octagonal launch turntable pad under mech feet
    {"kind": "cyl", "pos": (0, -0.5, 0.02), "size": (4.6, 4.6, 0.14), "mat": M_BAY, "segs": 8},
    {"kind": "cyl", "pos": (0, -0.5, 0.04), "size": (4.0, 4.0, 0.12), "mat": M_CARBON, "segs": 8},
    # Rear hangar bulkhead framing (leaving open industrial launch bay glow)
    {"kind": "box", "pos": (-12.5, 13.5, 8.0), "size": (9.0, 1.4, 16.0), "mat": M_BAY},
    {"kind": "box", "pos": (12.5, 13.5, 8.0), "size": (9.0, 1.4, 16.0), "mat": M_BAY},
    {"kind": "box", "pos": (0, 13.5, 14.5), "size": (18.0, 1.6, 3.2), "mat": M_BAY},
    # Industrial corrugated hangar blast door behind mech (dark carbon ribs + narrow cyan rim lights for clean silhouette)
    {"kind": "box", "pos": (0, 13.8, 6.6), "size": (14.0, 0.50, 12.6), "mat": M_CARBON},
    {"kind": "box", "pos": (0, 13.45, 3.0), "size": (13.6, 0.36, 0.45), "mat": M_BAY},
    {"kind": "box", "pos": (0, 13.45, 6.4), "size": (13.6, 0.36, 0.45), "mat": M_BAY},
    {"kind": "box", "pos": (0, 13.45, 9.8), "size": (13.6, 0.36, 0.45), "mat": M_BAY},
    {"kind": "box", "pos": (-4.4, 13.30, 6.4), "size": (0.20, 0.18, 10.6), "mat": M_CYAN},
    {"kind": "box", "pos": (4.4, 13.30, 6.4), "size": (0.20, 0.18, 10.6), "mat": M_CYAN},
    {"kind": "box", "pos": (0, 13.35, 11.4), "size": (9.2, 0.20, 0.22), "mat": M_AMBER},
    # Overhead gantry crane bridge
    {"kind": "box", "pos": (0, -2.5, 13.6), "size": (18.8, 1.8, 1.1), "mat": M_HAZARD},
    {"kind": "box", "pos": (0, -2.5, 12.95), "size": (4.6, 1.2, 0.22), "mat": M_WHITE_LED},
]
for sgn in (-1.0, 1.0):
    # Catwalk floor & safety rails
    bay_static.append({"kind": "box", "pos": (sgn * 9.8, 0.5, 4.4), "size": (3.4, 24.0, 0.35), "mat": M_BAY})
    bay_static.append({"kind": "box", "pos": (sgn * 8.15, 0.5, 4.65), "size": (0.14, 24.0, 0.16), "mat": M_HAZARD})
    # Launch runway amber guide rails
    for j in range(7):
        y = -11.0 + j * 3.6
        bay_static.append({"kind": "box", "pos": (sgn * 4.4, y, 0.03), "size": (0.14, 2.4, 0.05), "mat": M_AMBER})
        bay_static.append({"kind": "box", "pos": (sgn * 4.9, y, 0.03), "size": (0.08, 2.4, 0.04), "mat": M_CYAN})
    # 5 structural gantry pillars with vertical cyan strip lights & steel collars
    for j in range(5):
        y = -8.5 + j * 4.6
        bay_static.append({"kind": "box", "pos": (sgn * 8.4, y, 7.2), "size": (1.15, 1.15, 14.4), "mat": M_CARBON})
        bay_static.append({"kind": "box", "pos": (sgn * 7.78, y, 6.8), "size": (0.14, 0.42, 9.6), "mat": M_CYAN})
        for k in range(4):
            bay_static.append({"kind": "box", "pos": (sgn * 8.4, y, 1.8 + k * 3.1), "size": (1.55, 1.50, 0.32), "mat": M_TITANIUM})
        # Overhead diagonal arch truss
        bay_static.append({"kind": "box", "pos": (sgn * 6.4, y, 13.8), "size": (4.4, 0.65, 0.72), "rot": (0, sgn * 0.24, 0), "mat": M_BAY})

bay_obj = build_part_mesh("Bay_Dock07_Structure", (0, 0, 0), bay_static, col_bay, bevel_width=0.025, bevel_segs=1)

# Animated Hydraulic Launch Release Clamps (Left & Right)
clamps = {}
for side, sgn in [("L", -1.0), ("R", 1.0)]:
    c_shapes = []
    for z in (2.85, 6.95):
        c_shapes.extend([
            {"kind": "box", "pos": (sgn * 5.25, 0.0, z), "size": (3.25, 0.96, 0.74), "mat": M_HAZARD},
            {"kind": "cyl", "pos": (sgn * 6.85, 0.0, z), "size": (0.22, 0.22, 2.40), "rot": (0, math.pi / 2, 0), "mat": M_CHROME, "segs": 12},
            {"kind": "box", "pos": (sgn * 3.62, -0.45, z), "size": (0.28, 0.92, 0.88), "mat": M_CARBON},
            {"kind": "box", "pos": (sgn * 3.46, -0.60, z), "size": (0.12, 0.22, 0.68), "mat": M_AMBER},
        ])
    c_obj = build_part_mesh(f"Bay_ReleaseClamp_{side}", (sgn * 5.25, 0.0, 4.90), c_shapes, col_bay, bevel_width=0.03, bevel_segs=1)
    clamps[side] = c_obj

# ---------------------------------------------------------------------------
# 6. WEIGHTED 3-SECOND LAUNCH & STEP ANIMATION (90 FRAMES @ 30 FPS)
#    Principles: low launch release -> weight shift -> Pelvis leads Torso ->
#    planted stance foot (0 slide) -> heavy landing dip -> combat ready & recoil settle.
# ---------------------------------------------------------------------------
def set_bone_key(bone_name, frame, loc=None, rot_deg=None):
    pbone = arm_obj.pose.bones[bone_name]
    pbone.rotation_mode = "XYZ"
    if loc is not None:
        pbone.location = Vector(loc)
        pbone.keyframe_insert("location", frame=frame)
    if rot_deg is not None:
        pbone.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        pbone.keyframe_insert("rotation_euler", frame=frame)

# Clamp retraction: locked f1..f16, hydraulically retracts f16..f38
for side, sgn in [("L", -1.0), ("R", 1.0)]:
    c_obj = clamps[side]
    base_x = sgn * 5.25
    for f, dx in [(1, 0.0), (14, 0.0), (24, 1.35), (38, 2.85), (90, 2.85)]:
        c_obj.location.x = base_x + sgn * dx
        c_obj.keyframe_insert("location", frame=f)

# Keyframes:
# f1..18: Compressed launch lock pose (knees slightly bent, reactor charging)
# f28: Unlock rise + shift weight left over Foot_L (Foot_L stays planted!)
# f38: Pelvis leads yaw (+11 deg) BEFORE Torso (+3 deg), Foot_R lifts cleanly
# f50: Heavy right foot landing impact + knee absorption dip + hydraulic piston compression
# f64: Weight settles forward, Torso catches up & arms raise into guard/cannon combat stance
# f72: Hero pose (clear feet, shoulders, reactor, shield & cannon silhouette)
# f90: Subtle weighted idle breathing settle
POSE_KEYS = [
    # Frame 1: Locked compressed launch stance
    (1, {
        "Pelvis": ((0.0, 0.0, -0.34), (4, 0, 0)),
        "Spine": (None, (4, 0, 0)),
        "Torso": (None, (3, 0, 0)),
        "Head": (None, (5, 0, 0)),
        "Thigh_L": (None, (-14, 0, 0)), "Shin_L": (None, (24, 0, 0)), "Foot_L": (None, (-10, 0, 0)),
        "Thigh_R": (None, (-14, 0, 0)), "Shin_R": (None, (24, 0, 0)), "Foot_R": (None, (-10, 0, 0)),
        "Shoulder_L": (None, (0, 0, -4)), "UpperArm_L": (None, (6, 0, 8)), "Forearm_L": (None, (-18, 0, 0)),
        "Shoulder_R": (None, (0, 0, 4)), "UpperArm_R": (None, (6, 0, -8)), "Forearm_R": (None, (-18, 0, 0)),
    }),
    # Frame 18: Clamps releasing, reactor surges, slight pre-lift anticipation
    (18, {
        "Pelvis": ((0.0, 0.0, -0.38), (5, 0, 0)),
        "Spine": (None, (4, 0, 0)),
        "Torso": (None, (3, 0, 0)),
        "Head": (None, (2, 0, 0)),
        "Thigh_L": (None, (-16, 0, 0)), "Shin_L": (None, (26, 0, 0)), "Foot_L": (None, (-10, 0, 0)),
        "Thigh_R": (None, (-16, 0, 0)), "Shin_R": (None, (26, 0, 0)), "Foot_R": (None, (-10, 0, 0)),
        "Shoulder_L": (None, (0, 0, -2)), "UpperArm_L": (None, (8, 0, 6)), "Forearm_L": (None, (-22, 0, 0)),
        "Shoulder_R": (None, (0, 0, 2)), "UpperArm_R": (None, (8, 0, -6)), "Forearm_R": (None, (-22, 0, 0)),
    }),
    # Frame 30: Weight shifts cleanly onto planted Left leg; Pelvis rotates BEFORE Torso
    (30, {
        "Pelvis": ((-0.26, -0.10, -0.08), (2, 10, -3)),
        "Spine": (None, (1, -4, 2)),
        "Torso": (None, (0, -3, 1)),
        "Head": (None, (-2, -4, 0)),
        "Thigh_L": (None, (-6, -6, 3)), "Shin_L": (None, (10, 0, 0)), "Foot_L": (None, (-4, 0, 0)),
        "Thigh_R": (None, (-32, 0, 0)), "Shin_R": (None, (46, 0, 0)), "Foot_R": (None, (-14, 0, 0)),
        "Shoulder_L": (None, (0, 0, 4)), "UpperArm_L": (None, (-10, 0, 6)), "Forearm_L": (None, (-36, 0, 0)),
        "Shoulder_R": (None, (0, 0, -3)), "UpperArm_R": (None, (12, 0, -8)), "Forearm_R": (None, (-28, 0, 0)),
    }),
    # Frame 42: Mid-stride drive forward; Pelvis leads strongly, Right foot extends to contact
    (42, {
        "Pelvis": ((-0.12, -0.58, -0.02), (4, 14, -1)),
        "Spine": (None, (2, -5, 1)),
        "Torso": (None, (1, -4, 0)),
        "Head": (None, (-3, -5, 0)),
        "Thigh_L": (None, (14, -6, 2)), "Shin_L": (None, (8, 0, 0)), "Foot_L": (None, (-20, 0, 0)),
        "Thigh_R": (None, (-28, -4, 0)), "Shin_R": (None, (20, 0, 0)), "Foot_R": (None, (8, 0, 0)),
        "Shoulder_L": (None, (0, 0, 6)), "UpperArm_L": (None, (-22, 0, 10)), "Forearm_L": (None, (-52, 0, 0)),
        "Shoulder_R": (None, (0, 0, -4)), "UpperArm_R": (None, (6, 0, -10)), "Forearm_R": (None, (-38, 0, 0)),
    }),
    # Frame 50: HEAVY LANDING IMPACT — Right foot plants firmly, deep mechanical knee dip!
    (50, {
        "Pelvis": ((0.06, -0.92, -0.36), (7, 12, 2)),
        "Spine": (None, (5, -2, -1)),
        "Torso": (None, (4, 4, -1)),
        "Head": (None, (-5, -8, 0)),
        "Thigh_L": (None, (22, -4, 0)), "Shin_L": (None, (18, 0, 0)), "Foot_L": (None, (-34, 0, 0)),
        "Thigh_R": (None, (-30, -6, -2)), "Shin_R": (None, (42, 0, 0)), "Foot_R": (None, (-12, 0, 0)),
        "Shoulder_L": (None, (0, 0, 8)), "UpperArm_L": (None, (-34, 6, 12)), "Forearm_L": (None, (-68, 0, 0)),
        "Shoulder_R": (None, (0, 0, -6)), "UpperArm_R": (None, (-14, -4, -10)), "Forearm_R": (None, (-54, 0, 0)),
    }),
    # Frame 64: Hydraulic rebound + Torso catches up, combat guard & cannon lock-on
    (64, {
        "Pelvis": ((0.08, -0.96, -0.14), (3, 10, 1)),
        "Spine": (None, (2, 4, 0)),
        "Torso": (None, (1, 6, 0)),
        "Head": (None, (-2, -16, 0)),
        "Thigh_L": (None, (20, -4, 0)), "Shin_L": (None, (10, 0, 0)), "Foot_L": (None, (-26, 0, 0)),
        "Thigh_R": (None, (-22, -6, -1)), "Shin_R": (None, (26, 0, 0)), "Foot_R": (None, (-6, 0, 0)),
        "Shoulder_L": (None, (0, 0, 7)), "UpperArm_L": (None, (-42, 10, 10)), "Forearm_L": (None, (-72, 0, 0)),
        "Shoulder_R": (None, (0, 0, -7)), "UpperArm_R": (None, (-36, -6, -8)), "Forearm_R": (None, (-46, 0, 0)),
    }),
    # Frame 72: Hero Ready Stance (clear feet, hip lead, shield left, cannon right, glowing core)
    (72, {
        "Pelvis": ((0.08, -0.96, -0.18), (3, 10, 1)),
        "Spine": (None, (2, 4, 0)),
        "Torso": (None, (1, 7, 0)),
        "Head": (None, (-2, -17, 0)),
        "Thigh_L": (None, (20, -4, 0)), "Shin_L": (None, (12, 0, 0)), "Foot_L": (None, (-28, 0, 0)),
        "Thigh_R": (None, (-23, -6, -1)), "Shin_R": (None, (28, 0, 0)), "Foot_R": (None, (-7, 0, 0)),
        "Shoulder_L": (None, (0, 0, 6)), "UpperArm_L": (None, (-40, 12, 10)), "Forearm_L": (None, (-70, 0, 0)),
        "Shoulder_R": (None, (0, 0, -6)), "UpperArm_R": (None, (-34, -8, -8)), "Forearm_R": (None, (-44, 0, 0)),
    }),
    # Frame 90: Weighted idle settle
    (90, {
        "Pelvis": ((0.08, -0.96, -0.15), (3, 10, 1)),
        "Spine": (None, (1, 4, 0)),
        "Torso": (None, (1, 7, 0)),
        "Head": (None, (-2, -17, 0)),
        "Thigh_L": (None, (20, -4, 0)), "Shin_L": (None, (11, 0, 0)), "Foot_L": (None, (-27, 0, 0)),
        "Thigh_R": (None, (-22, -6, -1)), "Shin_R": (None, (27, 0, 0)), "Foot_R": (None, (-7, 0, 0)),
        "Shoulder_L": (None, (0, 0, 6)), "UpperArm_L": (None, (-38, 12, 10)), "Forearm_L": (None, (-68, 0, 0)),
        "Shoulder_R": (None, (0, 0, -6)), "UpperArm_R": (None, (-33, -8, -8)), "Forearm_R": (None, (-42, 0, 0)),
    }),
]

for frame, pose_map in POSE_KEYS:
    for bname, (loc, rot_deg) in pose_map.items():
        set_bone_key(bname, frame, loc=loc, rot_deg=rot_deg)

# ---------------------------------------------------------------------------
# 7. LIGHTING (SOLVING 1-9s UNDEREXPOSURE + STRONG INDUSTRIAL RIM SEPARATION)
# ---------------------------------------------------------------------------
def aim_at(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

LIGHTS = [
    # Key: Crisp cool industrial overhead front-left
    ("Light_Key", (-6.5, -10.5, 12.2), (0.78, 0.90, 1.0), 3200, 6.5, (0.0, -0.5, 4.6)),
    # Rim: Strong cyan backlight aimed downward at mech shoulders/head (keeps blast door dark!)
    ("Light_RimCyan", (5.2, 5.8, 11.4), (0.12, 0.80, 1.0), 5400, 5.5, (0.0, -0.6, 4.8)),
    # Warm low bay fill: illuminates load-bearing feet, lateral pistons & release clamps (fixes 1-9s dark floor!)
    ("Light_FloorFill", (7.4, -7.8, 2.8), (1.0, 0.46, 0.14), 2200, 5.0, (0.0, -0.6, 1.8)),
    # Secondary low cool kick on left shin, foot & shield
    ("Light_LowRimL", (-7.6, -6.2, 2.6), (0.35, 0.78, 1.0), 1600, 4.8, (0.0, -0.6, 2.0)),
]
for lname, lpos, lcol, lwatts, lsize, ltarget in LIGHTS:
    ldata = bpy.data.lights.new(lname, type="AREA")
    ldata.energy = lwatts
    ldata.color = lcol
    ldata.size = lsize
    lobj = bpy.data.objects.new(lname, ldata)
    col_lights.objects.link(lobj)
    lobj.location = Vector(lpos)
    aim_at(lobj, ltarget)

# ---------------------------------------------------------------------------
# 8. CAMERA (SMOOTH LOW LAUNCH -> CLEAR FEET, SHOULDERS & FORWARD TARGET)
#    No sudden framing jump (fixing 9.7-12.3s), no nausea roll (fixing 13-17s).
# ---------------------------------------------------------------------------
cam_data = bpy.data.cameras.new("Cam_Dock07_QA040")
cam_data.lens = 30
cam_obj = bpy.data.objects.new("Cam_Dock07_QA040", cam_data)
col_lights.objects.link(cam_obj)
scene.camera = cam_obj

CAM_KEYS = [
    (1, (4.2, -15.4, 2.4), (0.0, -0.2, 4.0)),    # Low full-body deck reveal: BOTH feet + clamps clearly visible!
    (28, (5.6, -16.8, 3.8), (0.0, -0.4, 4.4)),   # Rising smoothly as clamps retract
    (52, (6.8, -18.2, 4.4), (0.0, -0.8, 4.4)),   # Full silhouette during weighted step & lateral piston flex
    (72, (7.8, -19.2, 4.9), (0.0, -0.9, 4.6)),   # Hero framing (full feet to sensor mast + bay cranes)
    (90, (8.2, -19.8, 5.2), (0.0, -0.9, 4.7)),   # Steady combat framing
]
for f, cpos, ctgt in CAM_KEYS:
    cam_obj.location = Vector(cpos)
    aim_at(cam_obj, ctgt)
    cam_obj.keyframe_insert("location", frame=f)
    cam_obj.keyframe_insert("rotation_euler", frame=f)

# ---------------------------------------------------------------------------
# 9. AUTOMATED MESH AUDIT (PIVOT, SCALE, NORMALS, TRIANGLES) + LOCAL EXPORTS
# ---------------------------------------------------------------------------
scene.frame_set(1)
bpy.context.view_layer.update()

audit_parts = []
total_mech_tris = 0
scale_failures = 0
pivot_failures = 0
normal_failures = 0

for obj, bone_name, expected_pivot in JOINT_OBJECTS:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    tris = len(bm.faces)
    signed_vol = bm.calc_volume(signed=True)
    bm.free()

    total_mech_tris += tris
    sc = obj.scale
    sc_ok = abs(sc.x - 1.0) < 1e-4 and abs(sc.y - 1.0) < 1e-4 and abs(sc.z - 1.0) < 1e-4
    # In rest pose (frame 1 before animation or comparing local mesh origin vs bone head)
    world_origin = obj.matrix_world.translation
    bone_head_world = arm_obj.matrix_world @ arm_obj.pose.bones[bone_name].head
    piv_err = (world_origin - bone_head_world).length
    piv_ok = piv_err < 0.05
    norm_ok = signed_vol > 0.0

    if not sc_ok:
        scale_failures += 1
    if not piv_ok:
        pivot_failures += 1
    if not norm_ok:
        normal_failures += 1

    audit_parts.append({
        "name": obj.name,
        "bone": bone_name,
        "triangles": tris,
        "scale": [round(sc.x, 4), round(sc.y, 4), round(sc.z, 4)],
        "scale_ok": sc_ok,
        "pivot_err_m": round(piv_err, 5),
        "pivot_ok": piv_ok,
        "signed_volume": round(signed_vol, 4),
        "normals_outward": norm_ok,
    })

bm_bay = bmesh.new()
bm_bay.from_mesh(bay_obj.data)
bmesh.ops.triangulate(bm_bay, faces=bm_bay.faces)
bay_tris = len(bm_bay.faces)
bm_bay.free()

audit_report = {
    "blender_version": bpy.app.version_string,
    "mech_parts_count": len(audit_parts),
    "mech_total_triangles": total_mech_tris,
    "bay_structure_triangles": bay_tris,
    "scale_failures": scale_failures,
    "pivot_failures": pivot_failures,
    "normal_failures": normal_failures,
    "roblox_budget_ok": total_mech_tris <= 25000 and scale_failures == 0 and pivot_failures == 0 and normal_failures == 0,
    "parts": audit_parts,
}
audit_path = EXPORT_DIR / "mesh_audit_qa040.json"
audit_path.write_text(json.dumps(audit_report, indent=2), encoding="utf-8")
print(
    f"MESH_AUDIT: parts={len(audit_parts)} mech_tris={total_mech_tris} bay_tris={bay_tris} "
    f"scale_fail={scale_failures} pivot_fail={pivot_failures} normal_fail={normal_failures}"
)

# Local test exports (Mech + Rig ONLY — never uploaded!)
bpy.ops.object.select_all(action="DESELECT")
arm_obj.select_set(True)
for obj, _, _ in JOINT_OBJECTS:
    obj.select_set(True)
bpy.context.view_layer.objects.active = arm_obj

glb_path = EXPORT_DIR / "TitanSync_MK1_QA040.glb"
fbx_path = EXPORT_DIR / "TitanSync_MK1_QA040.fbx"
bpy.ops.export_scene.gltf(
    filepath=str(glb_path),
    export_format="GLB",
    use_selection=True,
    export_animations=True,
    export_apply=False,
)
bpy.ops.export_scene.fbx(
    filepath=str(fbx_path),
    use_selection=True,
    add_leaf_bones=False,
    bake_anim=True,
    path_mode="AUTO",
)
print(f"EXPORTED: {glb_path.name} ({glb_path.stat().st_size} B), {fbx_path.name} ({fbx_path.stat().st_size} B)")

# Save .blend file cleanly
blend_path = ART_DIR / "Dock07_QA040.blend"
bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

# ---------------------------------------------------------------------------
# 10. RENDER STILLS (BEFORE/AFTER + LAUNCH + WEIGHTED STEP) & 3-SECOND VIDEO
# ---------------------------------------------------------------------------
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 10
scene.cycles.use_denoising = True
scene.render.image_settings.file_format = "PNG"
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100

for frame_no, fname in [(18, "after_launch_f18.png"), (50, "after_step_f50.png"), (72, "after_hero_f72.png")]:
    scene.frame_set(frame_no)
    scene.render.filepath = str(PREVIEW_DIR / fname)
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED STILL: {fname}")

# Render 3-second preview video (90 frames @ 30fps) using fast EEVEE if headless GPU available,
# falling back cleanly to low-sample denoised Cycles (640x360) if EEVEE lacks display context.
video_path = PREVIEW_DIR / "dock07_qa040_3s.mp4"
scene.render.resolution_x = 640
scene.render.resolution_y = 360
if hasattr(scene.render.image_settings, "media_type"):
    scene.render.image_settings.media_type = "VIDEO"
scene.render.image_settings.file_format = "FFMPEG"
scene.render.ffmpeg.format = "MPEG4"
scene.render.ffmpeg.codec = "H264"
scene.render.ffmpeg.constant_rate_factor = "MEDIUM"
scene.render.filepath = str(video_path)

rendered_video = False
try:
    scene.render.engine = "BLENDER_EEVEE"
    bpy.ops.render.render(animation=True)
    rendered_video = video_path.exists() and video_path.stat().st_size > 1000
    print(f"RENDERED VIDEO (EEVEE): {video_path.name} ({video_path.stat().st_size} B)")
except Exception as exc:
    print(f"EEVEE headless fallback to Cycles: {exc}")

if not rendered_video:
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 3
    scene.cycles.use_denoising = True
    bpy.ops.render.render(animation=True)
    print(f"RENDERED VIDEO (CYCLES 3spp): {video_path.name} ({video_path.stat().st_size} B)")

print("DONE_DOCK07_QA040")
