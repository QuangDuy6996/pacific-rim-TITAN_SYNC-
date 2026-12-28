"""Build TITAN SYNC Alpha 0.4.0 Hero Mech (art/HeroMech_TS01.blend) and Dock 07 Hangar
(art/Hangar_Dock07_QA040.blend) in Blender 5.3:
- 10 PBR materials + Roblox-ready 1024x1024 textures (Albedo/Roughness/Metallic/Normal + Decal)
- Layered mechanical anatomy with detailed BACK view, 2-point hydraulic pistons, 5-finger fists,
  segmented 3-part feet (toe/mid/heel), cables, reactor glass, headlights & nav/rear lights
- Full hierarchical Armature + 4 Actions: TS01_Idle, TS01_Walk, TS01_PunchGuard, TS01_Launch
- Automated mesh & self-intersection audit + local Gameplay GLB/FBX export (never uploaded)
- Full multi-angle & multi-environment render suite in art/renders_hero040/
"""
import json
import math
import shutil
import sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Euler, Matrix

ROOT = Path.cwd()
sys.path.insert(0, str(ROOT / "tools"))
import gen_mech_textures

gen_mech_textures.generate_textures()

ART_DIR = ROOT / "art"
TEX_DIR = ART_DIR / "textures"
EXPORT_DIR = ART_DIR / "export"
RENDER_DIR = ART_DIR / "renders_hero040"
for d in (ART_DIR, TEX_DIR, EXPORT_DIR, RENDER_DIR):
    d.mkdir(parents=True, exist_ok=True)

orig_png = ART_DIR / "Dock07.png"
if orig_png.exists():
    shutil.copy2(orig_png, RENDER_DIR / "01_before_orig.png")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.context.preferences.filepaths.save_version = 0
scene.render.fps = 30
scene.frame_start = 1
scene.frame_end = 90

# ---------------------------------------------------------------------------
# 1. 10 ROBLOX-COMPATIBLE PBR MATERIALS (Standard Image Texture + Principled BSDF)
# ---------------------------------------------------------------------------
def load_img(path: Path, colorspace="sRGB"):
    img = bpy.data.images.load(str(path), check_existing=True)
    try:
        img.colorspace_settings.name = colorspace
    except Exception:
        pass
    img.pack()
    return img

IMG_ALBEDO = load_img(TEX_DIR / "ts01_albedo.png", "sRGB")
IMG_ROUGH = load_img(TEX_DIR / "ts01_roughness.png", "Non-Color")
IMG_METAL = load_img(TEX_DIR / "ts01_metallic.png", "Non-Color")
IMG_NORMAL = load_img(TEX_DIR / "ts01_normal.png", "Non-Color")
IMG_DECAL = load_img(TEX_DIR / "ts01_decal_plate.png", "sRGB")

def make_pbr(name, color, metallic=0.7, roughness=0.35, emit=0.0, coat=0.0, transmission=0.0, use_maps=False, use_decal=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    if transmission > 0.0 and "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = transmission
        bsdf.inputs["IOR"].default_value = 1.48
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit

    if use_maps or use_decal:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        if use_maps:
            mp.inputs["Scale"].default_value = (1.6, 1.6, 1.6)
        nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

        if use_decal:
            tex_c = nt.nodes.new("ShaderNodeTexImage")
            tex_c.image = IMG_DECAL
            nt.links.new(mp.outputs["Vector"], tex_c.inputs["Vector"])
            nt.links.new(tex_c.outputs["Color"], bsdf.inputs["Base Color"])
        elif use_maps:
            tex_c = nt.nodes.new("ShaderNodeTexImage")
            tex_c.image = IMG_ALBEDO
            nt.links.new(mp.outputs["Vector"], tex_c.inputs["Vector"])
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 0.55
            mix.inputs["B"].default_value = (color[0] * 1.65, color[1] * 1.65, color[2] * 1.65, 1.0)
            nt.links.new(tex_c.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])

            tex_r = nt.nodes.new("ShaderNodeTexImage")
            tex_r.image = IMG_ROUGH
            nt.links.new(mp.outputs["Vector"], tex_r.inputs["Vector"])
            nt.links.new(tex_r.outputs["Color"], bsdf.inputs["Roughness"])

            tex_m = nt.nodes.new("ShaderNodeTexImage")
            tex_m.image = IMG_METAL
            nt.links.new(mp.outputs["Vector"], tex_m.inputs["Vector"])
            nt.links.new(tex_m.outputs["Color"], bsdf.inputs["Metallic"])

            tex_n = nt.nodes.new("ShaderNodeTexImage")
            tex_n.image = IMG_NORMAL
            nmap = nt.nodes.new("ShaderNodeNormalMap")
            nmap.inputs["Strength"].default_value = 0.65
            nt.links.new(mp.outputs["Vector"], tex_n.inputs["Vector"])
            nt.links.new(tex_n.outputs["Color"], nmap.inputs["Color"])
            nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return m

# The 10 required PBR materials
M_TITANIUM = make_pbr("Titanium", (0.58, 0.65, 0.72), metallic=0.84, roughness=0.28, coat=0.12, use_maps=True)
M_GUNMETAL = make_pbr("Gunmetal", (0.20, 0.25, 0.30), metallic=0.82, roughness=0.34, use_maps=True)
M_DARKSTEEL = make_pbr("Dark_Steel", (0.07, 0.09, 0.12), metallic=0.76, roughness=0.40)
M_PAINTED = make_pbr("Painted_Armor", (0.32, 0.44, 0.56), metallic=0.58, roughness=0.35, coat=0.22, use_maps=True)
M_DECAL = make_pbr("Painted_Decal_TS07", (0.32, 0.44, 0.56), metallic=0.45, roughness=0.34, coat=0.25, use_decal=True)
M_CHROME = make_pbr("Hydraulic_Chrome", (0.88, 0.92, 0.96), metallic=0.98, roughness=0.11)
M_GLASS = make_pbr("Reactor_Glass", (0.55, 0.92, 1.0), metallic=0.05, roughness=0.08, transmission=0.82, coat=0.5)
M_RUBBER = make_pbr("Rubber_Cable", (0.04, 0.045, 0.055), metallic=0.04, roughness=0.72)
M_CERAMIC = make_pbr("Ceramic_HeatShield", (0.64, 0.60, 0.54), metallic=0.10, roughness=0.58)
M_WARNING = make_pbr("Warning_Paint", (0.94, 0.30, 0.04), metallic=0.28, roughness=0.33, coat=0.22)
M_EMIT_CYAN = make_pbr("Emissive_Energy", (0.08, 0.90, 1.0), metallic=0.05, roughness=0.12, emit=9.5)
M_EMIT_AMBER = make_pbr("Emissive_Warning", (1.0, 0.45, 0.06), metallic=0.05, roughness=0.15, emit=7.0)
M_EMIT_HEAD = make_pbr("Emissive_Headlight", (0.88, 0.96, 1.0), metallic=0.05, roughness=0.10, emit=14.0)
M_NAV_RED = make_pbr("Emissive_NavRed", (1.0, 0.10, 0.08), metallic=0.05, roughness=0.15, emit=8.0)
M_NAV_GREEN = make_pbr("Emissive_NavGreen", (0.10, 1.0, 0.36), metallic=0.05, roughness=0.15, emit=8.0)
M_BEAM_CONE = bpy.data.materials.new("Volumetric_HeadlightBeam")
M_BEAM_CONE.use_nodes = True
_bnt = M_BEAM_CONE.node_tree
_bnt.nodes.clear()
_out = _bnt.nodes.new("ShaderNodeOutputMaterial")
_mix = _bnt.nodes.new("ShaderNodeMixShader")
_transp = _bnt.nodes.new("ShaderNodeBsdfTransparent")
_emit = _bnt.nodes.new("ShaderNodeEmission")
_emit.inputs["Color"].default_value = (0.72, 0.92, 1.0, 1.0)
_emit.inputs["Strength"].default_value = 1.65
_lw = _bnt.nodes.new("ShaderNodeLayerWeight")
_lw.inputs["Blend"].default_value = 0.35
_math = _bnt.nodes.new("ShaderNodeMath")
_math.operation = "MULTIPLY"
_math.inputs[1].default_value = 0.13
_bnt.links.new(_lw.outputs["Facing"], _math.inputs[0])
_bnt.links.new(_math.outputs["Value"], _mix.inputs["Fac"])
_bnt.links.new(_transp.outputs["BSDF"], _mix.inputs[1])
_bnt.links.new(_emit.outputs["Emission"], _mix.inputs[2])
_bnt.links.new(_mix.outputs["Shader"], _out.inputs["Surface"])

col_mech = bpy.data.collections.new("HeroMech_TS01")
col_stage = bpy.data.collections.new("Stage_Environment")
scene.collection.children.link(col_mech)
scene.collection.children.link(col_stage)

# ---------------------------------------------------------------------------
# 2. MESH BUILDER WITH BOX-PROJECTION UVS, CLEAN PIVOTS, OUTWARD NORMALS
# ---------------------------------------------------------------------------
def add_tube_curve(bm, pts, radius, segs=8, mat_idx=0):
    """Build a segmented cylindrical hose/cable along a list of 3D points (closed manifold ends)."""
    rings = []
    for idx, p in enumerate(pts):
        p = Vector(p)
        if idx == 0:
            tangent = (Vector(pts[1]) - p).normalized()
        elif idx == len(pts) - 1:
            tangent = (p - Vector(pts[-2])).normalized()
        else:
            tangent = (Vector(pts[idx + 1]) - Vector(pts[idx - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(tangent.z) < 0.9 else Vector((1, 0, 0))
        side = tangent.cross(up).normalized()
        norm = side.cross(tangent).normalized()
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            v = bm.verts.new(p + (side * math.cos(a) + norm * math.sin(a)) * radius)
            ring.append(v)
        rings.append(ring)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            f = bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
            f.material_index = mat_idx
    # Cap both ends so signed volume stays positive and clean
    f_start = bm.faces.new(list(reversed(rings[0])))
    f_start.material_index = mat_idx
    f_end = bm.faces.new(rings[-1])
    f_end.material_index = mat_idx


def build_part(name, pivot_world, specs, collection, bevel_w=0.032, bevel_segs=1):
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    piv = Vector(pivot_world)
    obj.location = piv

    bm = bmesh.new()
    mat_map = {}

    def mat_i(mat):
        if mat.name not in mat_map:
            mat_map[mat.name] = len(obj.data.materials)
            obj.data.materials.append(mat)
        return mat_map[mat.name]

    for sp in specs:
        kind = sp["kind"]
        mi = mat_i(sp["mat"])
        before = set(bm.faces)
        if kind == "cable":
            pts_local = [Vector(p) - piv for p in sp["pts"]]
            add_tube_curve(bm, pts_local, sp["radius"], sp.get("segs", 8), mi)
        else:
            pos = Vector(sp["pos"]) - piv
            sz = sp["size"]
            rot = Euler(sp.get("rot", (0.0, 0.0, 0.0)), "XYZ")
            if kind == "box":
                xm = Matrix.Translation(pos) @ rot.to_matrix().to_4x4() @ Matrix.Diagonal((sz[0], sz[1], sz[2], 1.0))
                bmesh.ops.create_cube(bm, size=1.0, matrix=xm)
            elif kind == "cyl":
                xm = Matrix.Translation(pos) @ rot.to_matrix().to_4x4() @ Matrix.Diagonal((sz[0], sz[1], 1.0, 1.0))
                bmesh.ops.create_cone(
                    bm,
                    cap_ends=True,
                    cap_tris=False,
                    segments=sp.get("segs", 14),
                    radius1=1.0,
                    radius2=sp.get("top_ratio", 1.0),
                    depth=sz[2],
                    matrix=xm,
                )
            elif kind == "wedge":
                xm = Matrix.Translation(pos) @ rot.to_matrix().to_4x4()
                res = bmesh.ops.create_cube(bm, size=1.0)
                tx, ty = sp.get("tx", 0.80), sp.get("ty", 0.78)
                bx, by = sp.get("bx", 1.0), sp.get("by", 1.0)
                for v in res["verts"]:
                    vx, vy, vz = v.co.x * sz[0], v.co.y * sz[1], v.co.z * sz[2]
                    if v.co.z > 0:
                        vx *= tx
                        vy *= ty
                    else:
                        vx *= bx
                        vy *= by
                    v.co = xm @ Vector((vx, vy, vz))
            for f in bm.faces:
                if f not in before:
                    f.material_index = mi

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    if bevel_w > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel_w
        mod.segments = bevel_segs
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(33.0)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)

    # Generate clean cubic box-projection UVs for Roblox SurfaceAppearance & Blender PBR
    bm2 = bmesh.new()
    bm2.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    uv_layer = bm2.loops.layers.uv.verify()
    for f in bm2.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        if f.material_index < len(obj.data.materials) and obj.data.materials[f.material_index] == M_DECAL:
            # Map decal plate cleanly 0..1; flip U on rear-facing (+Y) plates so "TS-07" reads left-to-right from behind!
            xs = [l.vert.co.x for l in f.loops]
            zs = [l.vert.co.z for l in f.loops]
            minx, spanx = min(xs), max(0.01, max(xs) - min(xs))
            minz, spanz = min(zs), max(0.01, max(zs) - min(zs))
            flip_u = n.y > 0.0
            for l in f.loops:
                u = (l.vert.co.x - minx) / spanx
                if flip_u:
                    u = 1.0 - u
                l[uv_layer].uv = (u, (l.vert.co.z - minz) / spanz)
        else:
            for l in f.loops:
                co = l.vert.co
                if az >= ax and az >= ay:
                    u, v = co.x * 0.35 + 0.5, co.y * 0.35 + 0.5
                elif ax >= ay:
                    u, v = co.y * 0.35 + 0.5, co.z * 0.35 + 0.5
                else:
                    u, v = co.x * 0.35 + 0.5, co.z * 0.35 + 0.5
                l[uv_layer].uv = (u, v)
    bm2.to_mesh(obj.data)
    bm2.free()
    obj.data.update()
    return obj

# ---------------------------------------------------------------------------
# 3. HIERARCHICAL ARMATURE WITH 2-POINT HYDRAULIC PISTONS & SEGMENTED TOES
#    Hero Proportions (Video 1 & 2): 11.2m tall, broad 6.8m shoulders, compact head
# ---------------------------------------------------------------------------
arm_data = bpy.data.armatures.new("TS01_Armature")
arm_obj = bpy.data.objects.new("TS01_Hero_Rig", arm_data)
col_mech.objects.link(arm_obj)
bpy.context.view_layer.objects.active = arm_obj
arm_obj.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones

BONES = {
    "Root": ((0.0, 0.0, 0.0), (0.0, -1.2, 0.0), None, False),
    "Pelvis": ((0.0, 0.0, 5.15), (0.0, 0.0, 6.00), "Root", False),
    "Spine": ((0.0, 0.0, 6.00), (0.0, 0.0, 7.05), "Pelvis", True),
    "Torso": ((0.0, 0.0, 7.05), (0.0, 0.0, 9.35), "Spine", True),
    "Neck_Lower": ((0.0, -0.10, 9.35), (0.0, -0.15, 9.78), "Torso", False),
    "Head": ((0.0, -0.15, 9.78), (0.0, -0.20, 10.68), "Neck_Lower", True),
}

for side, s in [("L", -1.0), ("R", 1.0)]:
    # Legs + Segmented Toe (for heel-lift & toe-roll in Walk cycle)
    BONES[f"Thigh_{side}"] = ((s * 1.38, 0.0, 5.00), (s * 1.38, -0.12, 2.86), "Pelvis", False)
    BONES[f"Shin_{side}"] = ((s * 1.38, -0.12, 2.86), (s * 1.38, 0.08, 0.82), f"Thigh_{side}", True)
    BONES[f"Foot_{side}"] = ((s * 1.38, 0.08, 0.82), (s * 1.38, -0.92, 0.24), f"Shin_{side}", True)
    BONES[f"Toe_{side}"] = ((s * 1.38, -0.92, 0.24), (s * 1.38, -1.78, 0.16), f"Foot_{side}", True)

    # Broad armored shoulders & articulated arms
    BONES[f"Shoulder_{side}"] = ((s * 2.45, 0.0, 8.75), (s * 3.35, 0.0, 8.62), "Torso", False)
    BONES[f"UpperArm_{side}"] = ((s * 3.18, 0.0, 8.20), (s * 3.22, -0.06, 6.18), f"Shoulder_{side}", False)
    BONES[f"Forearm_{side}"] = ((s * 3.22, -0.06, 6.18), (s * 3.22, -0.36, 4.35), f"UpperArm_{side}", True)
    BONES[f"Hand_{side}"] = ((s * 3.22, -0.36, 4.35), (s * 3.22, -0.52, 3.42), f"Forearm_{side}", True)

    # 3 pairs of true 2-point Hydraulic Pistons per side (6 dynamic pistons total!)
    # 1) Thigh-to-Shin Knee Piston (rear/outer)
    BONES[f"KneePisTgt_{side}"] = ((s * 1.98, 0.42, 2.32), (s * 1.98, 0.42, 2.60), f"Shin_{side}", False)
    BONES[f"KneePis_{side}"] = ((s * 2.02, 0.34, 4.25), (s * 1.98, 0.42, 2.32), f"Thigh_{side}", False)
    # 2) Shin-to-Foot Ankle Piston (outer lateral)
    BONES[f"AnklePisTgt_{side}"] = ((s * 2.10, -0.18, 0.56), (s * 2.10, -0.18, 0.86), f"Foot_{side}", False)
    BONES[f"AnklePis_{side}"] = ((s * 2.08, 0.14, 2.45), (s * 2.10, -0.18, 0.56), f"Shin_{side}", False)
    # 3) UpperArm-to-Forearm Elbow Piston (outer/back)
    BONES[f"ElbowPisTgt_{side}"] = ((s * 3.74, 0.36, 5.45), (s * 3.74, 0.36, 5.72), f"Forearm_{side}", False)
    BONES[f"ElbowPis_{side}"] = ((s * 3.74, 0.32, 7.55), (s * 3.74, 0.36, 5.45), f"UpperArm_{side}", False)

for bname, (hd, tl, par, conn) in BONES.items():
    b = eb.new(bname)
    b.head = Vector(hd)
    b.tail = Vector(tl)
    if par:
        b.parent = eb[par]
        b.use_connect = conn

bpy.ops.object.mode_set(mode="POSE")
pb = arm_obj.pose.bones
for side in ("L", "R"):
    for pname, tname in [
        (f"KneePis_{side}", f"KneePisTgt_{side}"),
        (f"AnklePis_{side}", f"AnklePisTgt_{side}"),
        (f"ElbowPis_{side}", f"ElbowPisTgt_{side}"),
    ]:
        c = pb[pname].constraints.new("STRETCH_TO")
        c.target = arm_obj
        c.subtarget = tname
        c.volume = "NO_VOLUME"

bpy.ops.object.mode_set(mode="OBJECT")
arm_obj.select_set(False)

ATTACHED_PARTS = []
def attach(obj, bone_name):
    obj.parent = arm_obj
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    bone = arm_obj.data.bones[bone_name]
    obj.matrix_parent_inverse = (arm_obj.matrix_world @ bone.matrix_local @ Matrix.Translation((0, bone.length, 0))).inverted()
    ATTACHED_PARTS.append((obj, bone_name))

# ---------------------------------------------------------------------------
# 4. BUILD HERO MECH ANATOMY (LAYERED ARMOR, DETAILED BACK, REACTOR GLASS, 5 FINGERS)
# ---------------------------------------------------------------------------
# 4.1 Pelvis (load-bearing waist block, angled hip skirts, lateral shock mounts, rear maintenance hatch)
pelvis_specs = [
    {"kind": "box", "pos": (0, 0.0, 5.20), "size": (2.95, 1.96, 1.08), "mat": M_DARKSTEEL},
    {"kind": "wedge", "pos": (0, -0.96, 5.10), "size": (1.58, 0.72, 1.15), "mat": M_PAINTED, "tx": 0.68, "ty": 0.65},
    {"kind": "box", "pos": (0, -1.24, 4.86), "size": (0.82, 0.34, 0.44), "mat": M_WARNING},
    # Rear pelvic counterweight & hydraulic manifold (visible in back gameplay view)
    {"kind": "wedge", "pos": (0, 0.96, 5.22), "size": (2.15, 0.68, 0.98), "mat": M_GUNMETAL, "tx": 0.82, "ty": 0.76},
    {"kind": "box", "pos": (0, 1.32, 5.18), "size": (1.18, 0.14, 0.54), "mat": M_CERAMIC},
    {"kind": "box", "pos": (-0.75, 1.34, 5.18), "size": (0.18, 0.12, 0.38), "mat": M_EMIT_AMBER},
    {"kind": "box", "pos": (0.75, 1.34, 5.18), "size": (0.18, 0.12, 0.38), "mat": M_EMIT_AMBER},
    # Main hip axle cylinder
    {"kind": "cyl", "pos": (0, 0, 5.00), "size": (0.56, 0.56, 3.16), "rot": (0, math.pi / 2, 0), "mat": M_GUNMETAL, "segs": 16},
]
for s in (-1.0, 1.0):
    pelvis_specs.extend([
        {"kind": "wedge", "pos": (s * 1.66, 0.0, 5.34), "size": (0.42, 1.68, 0.88), "rot": (0, s * 0.22, 0), "mat": M_TITANIUM, "tx": 0.82, "ty": 0.85},
        {"kind": "box", "pos": (s * 1.88, -0.10, 5.32), "size": (0.08, 0.92, 0.12), "mat": M_EMIT_CYAN},
        {"kind": "cyl", "pos": (s * 1.15, 0.82, 4.92), "size": (0.16, 0.16, 0.76), "rot": (0.35, 0, 0), "mat": M_CHROME, "segs": 10},
    ])
attach(build_part("TS01_Pelvis", BONES["Pelvis"][0], pelvis_specs, col_mech), "Pelvis")

# 4.2 Spine (Tapered mechanical waist with hydraulic torso pistons, ribbed abdomen & exposed rear spine vertebrae)
spine_specs = [
    {"kind": "box", "pos": (0, 0.05, 6.50), "size": (2.15, 1.68, 1.30), "mat": M_DARKSTEEL},
]
for k in range(3):
    z = 6.02 + k * 0.38
    spine_specs.append({"kind": "wedge", "pos": (0, -0.88, z), "size": (1.76 + k * 0.18, 0.50, 0.28), "mat": M_TITANIUM, "tx": 0.90, "ty": 0.78})
    # Articulated rear dorsal spinal vertebrae (prominent from behind!)
    spine_specs.append({"kind": "wedge", "pos": (0, 0.96, z + 0.08), "size": (0.92, 0.44, 0.28), "mat": M_GUNMETAL, "tx": 0.75, "ty": 0.72})
    spine_specs.append({"kind": "box", "pos": (0, 1.18, z + 0.08), "size": (0.36, 0.12, 0.16), "mat": M_CERAMIC})
for s in (-1.0, 1.0):
    # Front abdominal hydraulic pistons
    spine_specs.append({"kind": "cyl", "pos": (s * 0.98, -0.54, 6.52), "size": (0.15, 0.15, 1.24), "rot": (0, -s * 0.14, 0), "mat": M_CHROME, "segs": 12})
    spine_specs.append({"kind": "cyl", "pos": (s * 0.95, -0.54, 6.24), "size": (0.24, 0.24, 0.56), "rot": (0, -s * 0.14, 0), "mat": M_GUNMETAL, "segs": 12})
    # Side rubber power cables curving from pelvis up into torso
    spine_specs.append({
        "kind": "cable",
        "pts": [(s * 1.18, 0.38, 5.75), (s * 1.38, 0.52, 6.22), (s * 1.44, 0.45, 6.72), (s * 1.26, 0.32, 7.18)],
        "radius": 0.11,
        "mat": M_RUBBER,
    })
    spine_specs.append({
        "kind": "cable",
        "pts": [(s * 1.02, 0.62, 5.80), (s * 1.24, 0.76, 6.32), (s * 1.20, 0.68, 6.85), (s * 1.06, 0.56, 7.22)],
        "radius": 0.08,
        "mat": M_WARNING,
    })
attach(build_part("TS01_Spine", BONES["Spine"][0], spine_specs, col_mech, bevel_w=0.025), "Spine")

# 4.3 Torso — Layered Armored Chest + Reactor Glass + Headlights + HIGH-DETAIL BACK PACK & COOLING FINS
torso_specs = [
    # Main load-bearing chassis core
    {"kind": "box", "pos": (0, 0.06, 8.20), "size": (4.40, 2.38, 2.26), "mat": M_GUNMETAL},
    {"kind": "wedge", "pos": (0, -0.86, 8.48), "size": (4.68, 1.25, 1.64), "mat": M_PAINTED, "tx": 0.90, "ty": 0.76},
    # Angled multi-layer pectoral armor plates (left + right with TS-07 decal plate on left chest)
    {"kind": "box", "pos": (-1.52, -1.44, 8.38), "size": (1.84, 0.54, 1.28), "rot": (0.12, 0.0, 0.25), "mat": M_TITANIUM},
    {"kind": "box", "pos": (1.52, -1.44, 8.38), "size": (1.84, 0.54, 1.28), "rot": (0.12, 0.0, -0.25), "mat": M_TITANIUM},
    # Front TS-07 stencil decal plate mounted cleanly on left breastplate
    {"kind": "box", "pos": (-1.62, -1.73, 8.46), "size": (1.02, 0.06, 0.72), "rot": (0.12, 0.0, 0.25), "mat": M_DECAL},
    # Twin Chest Headlights (housing + glowing lens)
    {"kind": "cyl", "pos": (-1.78, -1.68, 8.92), "size": (0.24, 0.24, 0.34), "rot": (math.pi / 2 + 0.14, 0, 0.12), "mat": M_DARKSTEEL, "segs": 14},
    {"kind": "cyl", "pos": (-1.80, -1.84, 8.90), "size": (0.18, 0.18, 0.08), "rot": (math.pi / 2 + 0.14, 0, 0.12), "mat": M_EMIT_HEAD, "segs": 14},
    {"kind": "cyl", "pos": (1.78, -1.68, 8.92), "size": (0.24, 0.24, 0.34), "rot": (math.pi / 2 + 0.14, 0, -0.12), "mat": M_DARKSTEEL, "segs": 14},
    {"kind": "cyl", "pos": (1.80, -1.84, 8.90), "size": (0.18, 0.18, 0.08), "rot": (math.pi / 2 + 0.14, 0, -0.12), "mat": M_EMIT_HEAD, "segs": 14},
    # Collar armor cowl & ceramic neck heat shield (wraps compact head deeply for giant scale!)
    {"kind": "wedge", "pos": (0, 0.16, 9.48), "size": (2.95, 2.15, 0.64), "mat": M_DARKSTEEL, "tx": 0.84, "ty": 0.85},
    {"kind": "box", "pos": (0, -0.92, 9.52), "size": (2.15, 0.34, 0.42), "mat": M_WARNING},
    {"kind": "box", "pos": (0, 0.86, 9.64), "size": (2.25, 0.62, 0.48), "mat": M_CERAMIC},

    # ---------------- HIGH-DETAIL BACK ARMOR (PRIMARY GAMEPLAY VIEW!) ----------------
    # Heavy rear armored backpack housing
    {"kind": "wedge", "pos": (0, 1.54, 8.26), "size": (3.42, 1.18, 2.28), "mat": M_PAINTED, "tx": 0.84, "ty": 0.78},
    # Central rear reactor inspection hatch + TS-07 decal visible from gameplay camera!
    {"kind": "box", "pos": (0, 2.14, 8.15), "size": (1.28, 0.14, 0.92), "mat": M_DECAL},
    # Rear glowing cyan identification bar & status strips
    {"kind": "box", "pos": (0, 2.18, 8.88), "size": (1.68, 0.12, 0.16), "mat": M_EMIT_CYAN},
    {"kind": "box", "pos": (0, 2.14, 7.36), "size": (0.96, 0.12, 0.16), "mat": M_EMIT_AMBER},
    # Upper & lower dorsal maintenance grab handles (chrome)
    {"kind": "box", "pos": (-1.10, 2.12, 8.70), "size": (0.42, 0.16, 0.08), "mat": M_CHROME},
    {"kind": "box", "pos": (1.10, 2.12, 8.70), "size": (0.42, 0.16, 0.08), "mat": M_CHROME},
]
# 6 layered Ceramic Heat-Sink Radiator Fins on back (3 left + 3 right angled V)
for s in (-1.0, 1.0):
    for k in range(3):
        z = 7.42 + k * 0.56
        torso_specs.append({"kind": "box", "pos": (s * 1.38, 1.88, z), "size": (0.98, 0.68, 0.18), "rot": (-0.28, s * 0.16, -s * 0.24), "mat": M_CERAMIC})
        torso_specs.append({"kind": "box", "pos": (s * 1.48, 2.02, z + 0.12), "size": (0.76, 0.16, 0.08), "rot": (-0.28, s * 0.16, -s * 0.24), "mat": M_EMIT_CYAN})
    # Twin tall dorsal reactor exhaust & gyro stabilizer towers (iconic giant-mech silhouette!)
    torso_specs.extend([
        {"kind": "wedge", "pos": (s * 1.72, 1.24, 9.85), "size": (0.86, 1.08, 2.65), "rot": (0.16, -s * 0.12, 0), "mat": M_DARKSTEEL, "tx": 0.72, "ty": 0.72},
        {"kind": "box", "pos": (s * 1.84, 1.46, 11.12), "size": (0.64, 0.72, 0.28), "rot": (0.16, -s * 0.12, 0), "mat": M_CERAMIC},
        {"kind": "box", "pos": (s * 1.86, 1.54, 11.30), "size": (0.48, 0.52, 0.12), "rot": (0.16, -s * 0.12, 0), "mat": M_EMIT_AMBER},
        # Rear hydraulic energy conduits looping from backpack to shoulder socket
        {
            "kind": "cable",
            "pts": [(s * 1.25, 1.85, 8.95), (s * 1.98, 1.72, 9.18), (s * 2.48, 1.12, 8.92), (s * 2.52, 0.45, 8.68)],
            "radius": 0.12,
            "mat": M_RUBBER,
        },
        {
            "kind": "cable",
            "pts": [(s * 1.45, 1.72, 7.62), (s * 2.08, 1.48, 7.82), (s * 2.38, 0.76, 8.15)],
            "radius": 0.09,
            "mat": M_CHROME,
        },
        # Aviation/Maritime Navigation Lights on upper dorsal pylons (Red Port / Green Starboard)
        {"kind": "cyl", "pos": (s * 2.18, 1.42, 10.65), "size": (0.14, 0.14, 0.24), "mat": M_NAV_RED if s < 0 else M_NAV_GREEN, "segs": 12},
    ])
attach(build_part("TS01_Torso", BONES["Torso"][0], torso_specs, col_mech), "Torso")

# 4.4 Separate Reactor Core with Reactor Glass Dome & Protective Cage
reactor_specs = [
    {"kind": "cyl", "pos": (0, -1.52, 8.05), "size": (1.02, 1.02, 0.36), "rot": (math.pi / 2, 0, 0), "mat": M_DARKSTEEL, "segs": 24},
    {"kind": "cyl", "pos": (0, -1.72, 8.05), "size": (0.86, 0.86, 0.24), "rot": (math.pi / 2, 0, 0), "mat": M_WARNING, "segs": 24},
    {"kind": "cyl", "pos": (0, -1.80, 8.05), "size": (0.64, 0.64, 0.18), "rot": (math.pi / 2, 0, 0), "mat": M_EMIT_CYAN, "segs": 24},
    # Transparent Reactor Glass outer containment lens
    {"kind": "cyl", "pos": (0, -1.90, 8.05), "size": (0.74, 0.74, 0.14), "rot": (math.pi / 2, 0, 0), "mat": M_GLASS, "segs": 24, "top_ratio": 0.82},
]
for k in range(6):
    ang = k * math.pi / 3.0
    reactor_specs.append({"kind": "box", "pos": (math.cos(ang) * 0.66, -1.96, 8.05 + math.sin(ang) * 0.66), "size": (0.38, 0.10, 0.11), "rot": (0, -ang, 0), "mat": M_GUNMETAL})
attach(build_part("TS01_ReactorCore", BONES["Torso"][0], reactor_specs, col_mech, bevel_w=0.015), "Torso")

# 4.5 Multi-Joint Neck + Compact Industrial Head (Small head = true giant-mech scale!)
neck_specs = [
    {"kind": "cyl", "pos": (0, -0.12, 9.56), "size": (0.56, 0.56, 0.56), "mat": M_DARKSTEEL, "segs": 14},
    {"kind": "cyl", "pos": (-0.42, -0.22, 9.58), "size": (0.09, 0.09, 0.52), "rot": (0.15, -0.18, 0), "mat": M_CHROME, "segs": 10},
    {"kind": "cyl", "pos": (0.42, -0.22, 9.58), "size": (0.09, 0.09, 0.52), "rot": (0.15, 0.18, 0), "mat": M_CHROME, "segs": 10},
    {"kind": "cable", "pts": [(-0.56, 0.10, 9.38), (-0.64, 0.05, 9.68), (-0.46, -0.05, 9.88)], "radius": 0.07, "mat": M_RUBBER},
    {"kind": "cable", "pts": [(0.56, 0.10, 9.38), (0.64, 0.05, 9.68), (0.46, -0.05, 9.88)], "radius": 0.07, "mat": M_RUBBER},
]
attach(build_part("TS01_Neck", BONES["Neck_Lower"][0], neck_specs, col_mech, bevel_w=0.012), "Neck_Lower")

head_specs = [
    {"kind": "box", "pos": (0, -0.16, 10.12), "size": (1.42, 1.56, 0.78), "mat": M_DARKSTEEL},
    {"kind": "wedge", "pos": (0, -0.18, 10.56), "size": (1.58, 1.72, 0.42), "mat": M_TITANIUM, "tx": 0.78, "ty": 0.80},
    # Recessed twin-pilot armored visor + sensor array
    {"kind": "box", "pos": (-0.32, -0.96, 10.16), "size": (0.48, 0.12, 0.18), "mat": M_EMIT_CYAN},
    {"kind": "box", "pos": (0.32, -0.96, 10.16), "size": (0.48, 0.12, 0.18), "mat": M_EMIT_CYAN},
    {"kind": "box", "pos": (0, -0.98, 10.16), "size": (0.12, 0.16, 0.30), "mat": M_GUNMETAL},
    # Rear head beacon & tactical comms mast
    {"kind": "box", "pos": (0, 0.66, 10.22), "size": (0.68, 0.14, 0.24), "mat": M_EMIT_CYAN},
    {"kind": "box", "pos": (0.72, 0.18, 10.95), "size": (0.10, 0.24, 0.96), "mat": M_TITANIUM},
    {"kind": "box", "pos": (0.72, 0.18, 11.45), "size": (0.12, 0.16, 0.14), "mat": M_EMIT_AMBER},
]
attach(build_part("TS01_Head", BONES["Head"][0], head_specs, col_mech, bevel_w=0.025), "Head")

# 4.6 Limbs (Left & Right): Layered Shoulders, 5-Finger Mechanical Fists, Segmented 3-Block Feet, 6 Pistons
for side, s in [("L", -1.0), ("R", 1.0)]:
    # Complex Multi-Layer Shoulder Assembly + Shoulder Spotlight
    sh_specs = [
        {"kind": "cyl", "pos": (s * 2.82, 0, 8.55), "size": (0.64, 0.64, 1.24), "rot": (0, math.pi / 2, 0), "mat": M_DARKSTEEL, "segs": 16},
        {"kind": "wedge", "pos": (s * 3.16, 0, 8.92), "size": (2.10, 2.72, 1.56), "rot": (0, -s * 0.20, 0), "mat": M_WARNING, "tx": 0.80, "ty": 0.84},
        {"kind": "wedge", "pos": (s * 3.42, 0, 9.28), "size": (1.56, 2.18, 0.56), "rot": (0, -s * 0.26, 0), "mat": M_TITANIUM, "tx": 0.82, "ty": 0.82},
        # Shoulder outer reactive plate & rear chevron light
        {"kind": "box", "pos": (s * 4.18, 0, 8.72), "size": (0.28, 1.96, 1.10), "rot": (0, -s * 0.14, 0), "mat": M_PAINTED},
        {"kind": "box", "pos": (s * 4.34, 0.25, 8.76), "size": (0.08, 1.24, 0.16), "mat": M_EMIT_CYAN},
        {"kind": "box", "pos": (s * 3.22, 1.38, 8.85), "size": (1.16, 0.16, 0.22), "mat": M_EMIT_AMBER},
        # Shoulder Front Floodlight Pod
        {"kind": "box", "pos": (s * 3.05, -1.42, 9.02), "size": (0.68, 0.34, 0.42), "mat": M_DARKSTEEL},
        {"kind": "box", "pos": (s * 3.05, -1.60, 9.02), "size": (0.52, 0.08, 0.26), "mat": M_EMIT_HEAD},
    ]
    for j in range(3):
        sh_specs.append({"kind": "box", "pos": (s * 3.22, -1.36, 8.32 + j * 0.22), "size": (0.98, 0.12, 0.09), "mat": M_DARKSTEEL})
    attach(build_part(f"TS01_Shoulder_{side}", BONES[f"Shoulder_{side}"][0], sh_specs, col_mech), f"Shoulder_{side}")

    # Upper Arm + Mechanical Elbow Drum
    ua_specs = [
        {"kind": "box", "pos": (s * 3.20, -0.02, 7.18), "size": (1.16, 1.36, 2.02), "mat": M_DARKSTEEL},
        {"kind": "wedge", "pos": (s * 3.74, -0.04, 7.22), "size": (0.44, 1.28, 1.66), "mat": M_PAINTED, "tx": 0.85, "ty": 0.85},
        {"kind": "box", "pos": (s * 3.20, 0.72, 7.18), "size": (0.88, 0.22, 1.44), "mat": M_CERAMIC},
        {"kind": "cyl", "pos": (s * 3.22, -0.06, 6.18), "size": (0.50, 0.50, 1.42), "rot": (0, math.pi / 2, 0), "mat": M_CHROME, "segs": 16},
        {"kind": "cyl", "pos": (s * 3.22, -0.06, 6.18), "size": (0.36, 0.36, 1.56), "rot": (0, math.pi / 2, 0), "mat": M_GUNMETAL, "segs": 14},
    ]
    attach(build_part(f"TS01_UpperArm_{side}", BONES[f"UpperArm_{side}"][0], ua_specs, col_mech), f"UpperArm_{side}")

    # Forearm (Left: heavy multi-layer impact shield; Right: twin-barrel plasma accelerator)
    fa_specs = [
        {"kind": "box", "pos": (s * 3.22, -0.22, 5.26), "size": (1.42, 1.72, 1.98), "mat": M_TITANIUM},
        {"kind": "box", "pos": (s * 3.22, -0.22, 5.26), "size": (1.08, 1.88, 1.56), "mat": M_GUNMETAL},
        {"kind": "box", "pos": (s * 3.22, 0.76, 5.26), "size": (0.76, 0.16, 1.28), "mat": M_EMIT_CYAN},
    ]
    if side == "L":
        fa_specs.extend([
            {"kind": "wedge", "pos": (-4.14, -0.28, 5.22), "size": (0.46, 2.26, 2.95), "mat": M_PAINTED, "tx": 0.86, "ty": 0.86},
            {"kind": "box", "pos": (-4.38, -0.28, 5.22), "size": (0.14, 1.64, 0.42), "mat": M_WARNING},
            {"kind": "box", "pos": (-4.38, -0.28, 5.76), "size": (0.10, 1.24, 0.14), "mat": M_EMIT_CYAN},
            {"kind": "box", "pos": (-4.38, -0.28, 4.68), "size": (0.10, 1.24, 0.14), "mat": M_EMIT_CYAN},
        ])
    else:
        fa_specs.extend([
            {"kind": "box", "pos": (4.06, -0.38, 5.38), "size": (0.64, 2.38, 0.94), "mat": M_GUNMETAL},
            {"kind": "cyl", "pos": (4.02, -1.78, 5.56), "size": (0.16, 0.16, 1.05), "rot": (math.pi / 2, 0, 0), "mat": M_CHROME, "segs": 14},
            {"kind": "cyl", "pos": (4.02, -1.78, 5.18), "size": (0.16, 0.16, 1.05), "rot": (math.pi / 2, 0, 0), "mat": M_CHROME, "segs": 14},
            {"kind": "box", "pos": (4.40, -0.45, 5.38), "size": (0.08, 1.56, 0.14), "mat": M_EMIT_CYAN},
            {"kind": "box", "pos": (4.06, 0.48, 5.38), "size": (0.56, 0.56, 0.72), "mat": M_CERAMIC},
        ])
    attach(build_part(f"TS01_Forearm_{side}", BONES[f"Forearm_{side}"][0], fa_specs, col_mech), f"Forearm_{side}")

    # Multi-Component Mechanical Fist with 5 Articulated Fingers (4 two-segment fingers + opposable thumb!)
    hd_specs = [
        {"kind": "cyl", "pos": (s * 3.22, -0.36, 4.30), "size": (0.44, 0.44, 0.36), "mat": M_CHROME, "segs": 14},
        {"kind": "box", "pos": (s * 3.22, -0.42, 3.86), "size": (1.18, 1.18, 0.78), "mat": M_DARKSTEEL},
        {"kind": "box", "pos": (s * 3.22, -1.04, 3.86), "size": (1.12, 0.24, 0.62), "mat": M_TITANIUM},
        # Opposable inner thumb (2 segments)
        {"kind": "box", "pos": (s * 2.54, -0.78, 3.68), "size": (0.24, 0.34, 0.36), "rot": (0.2, 0, -s * 0.4), "mat": M_GUNMETAL},
        {"kind": "box", "pos": (s * 2.48, -0.96, 3.42), "size": (0.22, 0.30, 0.32), "rot": (0.5, 0, -s * 0.5), "mat": M_TITANIUM},
    ]
    for fi in range(4):
        fx = s * (2.78 + fi * 0.29)
        # Proximal & distal finger phalanges curled naturally
        hd_specs.append({"kind": "box", "pos": (fx, -0.84, 3.36), "size": (0.21, 0.30, 0.38), "rot": (0.22, 0, 0), "mat": M_GUNMETAL})
        hd_specs.append({"kind": "box", "pos": (fx, -0.72, 3.04), "size": (0.19, 0.26, 0.34), "rot": (0.78, 0, 0), "mat": M_TITANIUM})
    attach(build_part(f"TS01_Hand_{side}", BONES[f"Hand_{side}"][0], hd_specs, col_mech, bevel_w=0.018), f"Hand_{side}")

    # Thigh (Layered heavy armor + rear hydraulic cable + twin knee joint drum)
    th_specs = [
        {"kind": "box", "pos": (s * 1.38, 0.0, 3.92), "size": (1.28, 1.48, 2.15), "mat": M_DARKSTEEL},
        {"kind": "wedge", "pos": (s * 1.42, -0.44, 3.98), "size": (1.52, 1.06, 1.92), "mat": M_PAINTED, "tx": 0.90, "ty": 0.85},
        {"kind": "box", "pos": (s * 2.10, -0.06, 3.94), "size": (0.34, 1.24, 1.56), "mat": M_TITANIUM},
        {"kind": "box", "pos": (s * 1.38, 0.78, 3.92), "size": (1.10, 0.34, 1.62), "mat": M_GUNMETAL},
        {"kind": "cyl", "pos": (s * 1.38, -0.12, 2.86), "size": (0.56, 0.56, 1.52), "rot": (0, math.pi / 2, 0), "mat": M_GUNMETAL, "segs": 16},
        {"kind": "cyl", "pos": (s * 1.38, -0.12, 2.86), "size": (0.34, 0.34, 1.68), "rot": (0, math.pi / 2, 0), "mat": M_CHROME, "segs": 14},
    ]
    attach(build_part(f"TS01_Thigh_{side}", BONES[f"Thigh_{side}"][0], th_specs, col_mech), f"Thigh_{side}")

    # Shin + Layered Knee Bumper + Rear Calf Thruster/Vent + Ankle Shock Collar
    shn_specs = [
        {"kind": "box", "pos": (s * 1.38, 0.04, 1.84), "size": (1.30, 1.52, 2.24), "mat": M_DARKSTEEL},
        {"kind": "wedge", "pos": (s * 1.38, -0.68, 1.80), "size": (1.26, 0.76, 1.92), "mat": M_TITANIUM, "tx": 0.86, "ty": 0.78},
        # Heavy hazard knee bumper
        {"kind": "wedge", "pos": (s * 1.38, -1.00, 2.82), "size": (1.32, 0.74, 0.98), "mat": M_WARNING, "tx": 0.84, "ty": 0.70},
        # Rear calf armor & ceramic exhaust vent (sharp from behind!)
        {"kind": "wedge", "pos": (s * 1.38, 0.86, 1.96), "size": (1.22, 0.64, 1.68), "mat": M_PAINTED, "tx": 0.80, "ty": 0.74},
        {"kind": "box", "pos": (s * 1.38, 1.18, 2.08), "size": (0.68, 0.16, 0.72), "mat": M_CERAMIC},
        {"kind": "box", "pos": (s * 1.38, 1.24, 1.50), "size": (0.54, 0.10, 0.16), "mat": M_EMIT_AMBER},
        # Outer stabilizer plate + cyan strip
        {"kind": "box", "pos": (s * 2.08, 0.0, 1.78), "size": (0.28, 1.08, 1.62), "mat": M_GUNMETAL},
        {"kind": "box", "pos": (s * 2.24, -0.10, 1.78), "size": (0.06, 0.62, 1.08), "mat": M_EMIT_CYAN},
        {"kind": "cable", "pts": [(s * 1.12, 0.72, 2.80), (s * 1.04, 0.92, 1.95), (s * 1.14, 0.76, 1.02)], "radius": 0.09, "mat": M_RUBBER},
    ]
    for j in range(3):
        shn_specs.append({"kind": "box", "pos": (s * 1.38, -1.08, 1.24 + j * 0.26), "size": (0.74, 0.10, 0.11), "mat": M_DARKSTEEL})
    attach(build_part(f"TS01_Shin_{side}", BONES[f"Shin_{side}"][0], shn_specs, col_mech), f"Shin_{side}")

    # Segmented Foot: Mid-chassis + Heavy Heel Counterweight (separate from articulated Toe!)
    ft_specs = [
        {"kind": "cyl", "pos": (s * 1.38, 0.08, 0.82), "size": (0.54, 0.54, 1.44), "rot": (0, math.pi / 2, 0), "mat": M_CHROME, "segs": 16},
        {"kind": "box", "pos": (s * 1.38, -0.10, 0.24), "size": (1.92, 1.88, 0.48), "mat": M_DARKSTEEL},
        {"kind": "wedge", "pos": (s * 1.38, -0.26, 0.62), "size": (1.76, 1.46, 0.44), "mat": M_TITANIUM, "tx": 0.84, "ty": 0.78},
        # Rear articulated heel stabilizer & shock pad
        {"kind": "wedge", "pos": (s * 1.38, 1.04, 0.36), "size": (1.62, 0.96, 0.62), "mat": M_GUNMETAL, "tx": 0.82, "ty": 0.76},
        {"kind": "box", "pos": (s * 1.38, 1.48, 0.20), "size": (1.42, 0.34, 0.32), "mat": M_RUBBER},
        {"kind": "box", "pos": (s * 2.34, -0.18, 0.38), "size": (0.08, 0.96, 0.14), "mat": M_EMIT_AMBER},
    ]
    attach(build_part(f"TS01_Foot_{side}", BONES[f"Foot_{side}"][0], ft_specs, col_mech, bevel_w=0.028), f"Foot_{side}")

    # Articulated Front Toe Segment (2 split toe claws + rubber ground pad)
    toe_specs = [
        {"kind": "wedge", "pos": (s * 0.92, -1.42, 0.28), "size": (0.82, 1.08, 0.46), "mat": M_TITANIUM, "tx": 0.78, "ty": 0.72},
        {"kind": "wedge", "pos": (s * 1.84, -1.42, 0.28), "size": (0.82, 1.08, 0.46), "mat": M_TITANIUM, "tx": 0.78, "ty": 0.72},
        {"kind": "box", "pos": (s * 1.38, -1.36, 0.09), "size": (1.76, 0.98, 0.18), "mat": M_RUBBER},
    ]
    attach(build_part(f"TS01_Toe_{side}", BONES[f"Toe_{side}"][0], toe_specs, col_mech, bevel_w=0.022), f"Toe_{side}")

    # 3 True 2-Point Hydraulic Pistons per Side
    for pname, outer_mat in [
        (f"KneePis_{side}", M_GUNMETAL),
        (f"AnklePis_{side}", M_WARNING),
        (f"ElbowPis_{side}", M_GUNMETAL),
    ]:
        ph = Vector(BONES[pname][0])
        pt = Vector(BONES[pname][1])
        plen = (pt - ph).length
        pdir = (pt - ph).normalized()
        prot = Vector((0, 0, 1)).rotation_difference(pdir).to_euler()
        pobj = build_part(
            f"TS01_{pname}",
            ph,
            [
                {"kind": "cyl", "pos": ph.lerp(pt, 0.28), "size": (0.20, 0.20, plen * 0.52), "rot": prot, "mat": outer_mat, "segs": 12},
                {"kind": "cyl", "pos": ph.lerp(pt, 0.64), "size": (0.11, 0.11, plen * 0.72), "rot": prot, "mat": M_CHROME, "segs": 12},
            ],
            col_mech,
            bevel_w=0.01,
        )
        attach(pobj, pname)

# Headlight Volumetric Beam Cones (narrow at chest lens Z=0, expanding outward & downward along -Y/-Z!)
beam_objs = []
for s in (-1.0, 1.0):
    bmesh_cone = bpy.data.meshes.new(f"HeadlightBeam_{s}")
    bobj = bpy.data.objects.new(f"HeadlightBeam_{s}", bmesh_cone)
    col_mech.objects.link(bobj)
    bm_c = bmesh.new()
    # Narrow radius2=0.22 at top (Z=0 lens), wide radius1=3.2 at bottom (Z=-22 hitting water surface)
    bmesh.ops.create_cone(
        bm_c,
        cap_ends=False,
        segments=24,
        radius1=3.2,
        radius2=0.22,
        depth=22.0,
        matrix=Matrix.Translation((0, 0, -11.0)),
    )
    bm_c.to_mesh(bmesh_cone)
    bm_c.free()
    bobj.data.materials.append(M_BEAM_CONE)
    bobj.location = Vector((s * 1.82, -1.94, 8.90))
    bobj.rotation_euler = Euler((math.radians(-64), 0, math.radians(-s * 5)), "XYZ")
    bobj.parent = arm_obj
    bobj.parent_type = "BONE"
    bobj.parent_bone = "Torso"
    bone_t = arm_obj.data.bones["Torso"]
    bobj.matrix_parent_inverse = (arm_obj.matrix_world @ bone_t.matrix_local @ Matrix.Translation((0, bone_t.length, 0))).inverted()
    bobj.hide_render = True
    bobj.hide_viewport = True
    beam_objs.append(bobj)

# ---------------------------------------------------------------------------
# 5. BUILD 4 COMPLETE BLENDER ACTIONS: TS01_Idle, TS01_Walk, TS01_PunchGuard, TS01_Launch
# ---------------------------------------------------------------------------
def build_action(name, keyframes):
    act = bpy.data.actions.new(name)
    arm_obj.animation_data_create()
    arm_obj.animation_data.action = act
    for b in arm_obj.pose.bones:
        b.rotation_mode = "XYZ"
        b.location = Vector((0, 0, 0))
        b.rotation_euler = Euler((0, 0, 0), "XYZ")
    for frame, pmap in keyframes:
        for bname, (loc, rot_deg) in pmap.items():
            pb = arm_obj.pose.bones[bname]
            pb.rotation_mode = "XYZ"
            if loc is not None:
                pb.location = Vector(loc)
                pb.keyframe_insert("location", frame=frame)
            if rot_deg is not None:
                pb.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
                pb.keyframe_insert("rotation_euler", frame=frame)
    act.use_fake_user = True
    return act

# Action 1: TS01_Idle (Heavy mechanical breathing, arms relaxed not stiff)
ACT_IDLE = build_action("TS01_Idle", [
    (1, {
        "Pelvis": ((0, 0, -0.06), (2, 0, 0)),
        "Torso": (None, (2, 0, 0)), "Head": (None, (-2, 0, 0)),
        "Thigh_L": (None, (-6, 0, 0)), "Shin_L": (None, (12, 0, 0)), "Foot_L": (None, (-6, 0, 0)), "Toe_L": (None, (0, 0, 0)),
        "Thigh_R": (None, (-6, 0, 0)), "Shin_R": (None, (12, 0, 0)), "Foot_R": (None, (-6, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Shoulder_L": (None, (0, 0, -2)), "UpperArm_L": (None, (4, 0, 9)), "Forearm_L": (None, (-18, 0, 0)),
        "Shoulder_R": (None, (0, 0, 2)), "UpperArm_R": (None, (4, 0, -9)), "Forearm_R": (None, (-18, 0, 0)),
    }),
    (30, {
        "Pelvis": ((0, 0, 0.04), (1, 0, 0)),
        "Torso": (None, (0, 0, 0)), "Head": (None, (-1, 4, 0)),
        "Thigh_L": (None, (-3, 0, 0)), "Shin_L": (None, (6, 0, 0)), "Foot_L": (None, (-3, 0, 0)), "Toe_L": (None, (0, 0, 0)),
        "Thigh_R": (None, (-3, 0, 0)), "Shin_R": (None, (6, 0, 0)), "Foot_R": (None, (-3, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Shoulder_L": (None, (0, 0, 2)), "UpperArm_L": (None, (2, 0, 11)), "Forearm_L": (None, (-22, 0, 0)),
        "Shoulder_R": (None, (0, 0, -2)), "UpperArm_R": (None, (2, 0, -11)), "Forearm_R": (None, (-22, 0, 0)),
    }),
    (60, {
        "Pelvis": ((0, 0, -0.06), (2, 0, 0)),
        "Torso": (None, (2, 0, 0)), "Head": (None, (-2, 0, 0)),
        "Thigh_L": (None, (-6, 0, 0)), "Shin_L": (None, (12, 0, 0)), "Foot_L": (None, (-6, 0, 0)), "Toe_L": (None, (0, 0, 0)),
        "Thigh_R": (None, (-6, 0, 0)), "Shin_R": (None, (12, 0, 0)), "Foot_R": (None, (-6, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Shoulder_L": (None, (0, 0, -2)), "UpperArm_L": (None, (4, 0, 9)), "Forearm_L": (None, (-18, 0, 0)),
        "Shoulder_R": (None, (0, 0, 2)), "UpperArm_R": (None, (4, 0, -9)), "Forearm_R": (None, (-18, 0, 0)),
    }),
])

# Action 2: TS01_Walk (60f weighted Giant Mech Locomotion from Video 2:
# weight shift -> heel lift -> knee bend -> step forward -> heavy landing dip -> opposite arm swing)
ACT_WALK = build_action("TS01_Walk", [
    # f1: Right contact & compression dip, Left heel starting lift, arms counter-swinging
    (1, {
        "Pelvis": ((0.18, 0.0, -0.26), (5, -8, 3)),
        "Spine": (None, (3, 4, -2)), "Torso": (None, (2, 5, -2)), "Head": (None, (-4, -1, 0)),
        "Thigh_R": (None, (-22, 0, -2)), "Shin_R": (None, (28, 0, 0)), "Foot_R": (None, (-6, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Thigh_L": (None, (16, 0, 2)), "Shin_L": (None, (18, 0, 0)), "Foot_L": (None, (-14, 0, 0)), "Toe_L": (None, (-18, 0, 0)),
        "Shoulder_L": (None, (0, 0, 3)), "UpperArm_L": (None, (-18, 0, 10)), "Forearm_L": (None, (-28, 0, 0)),
        "Shoulder_R": (None, (0, 0, -2)), "UpperArm_R": (None, (14, 0, -10)), "Forearm_R": (None, (-18, 0, 0)),
    }),
    # f15: Passing over planted Right leg (weight fully over R), Left leg lifted high (knee bend + toe drop)
    (15, {
        "Pelvis": ((0.28, 0.0, 0.06), (3, -2, 4)),
        "Spine": (None, (2, 2, -2)), "Torso": (None, (2, 1, -2)), "Head": (None, (-2, 0, 0)),
        "Thigh_R": (None, (-4, 0, -3)), "Shin_R": (None, (8, 0, 0)), "Foot_R": (None, (-4, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Thigh_L": (None, (-28, 0, 2)), "Shin_L": (None, (48, 0, 0)), "Foot_L": (None, (-12, 0, 0)), "Toe_L": (None, (10, 0, 0)),
        "Shoulder_L": (None, (0, 0, 0)), "UpperArm_L": (None, (4, 0, 10)), "Forearm_L": (None, (-22, 0, 0)),
        "Shoulder_R": (None, (0, 0, 0)), "UpperArm_R": (None, (-4, 0, -10)), "Forearm_R": (None, (-24, 0, 0)),
    }),
    # f30: Left contact & compression dip, Right heel lifting
    (30, {
        "Pelvis": ((-0.18, 0.0, -0.26), (5, 8, -3)),
        "Spine": (None, (3, -4, 2)), "Torso": (None, (2, -5, 2)), "Head": (None, (-4, 1, 0)),
        "Thigh_L": (None, (-22, 0, 2)), "Shin_L": (None, (28, 0, 0)), "Foot_L": (None, (-6, 0, 0)), "Toe_L": (None, (0, 0, 0)),
        "Thigh_R": (None, (16, 0, -2)), "Shin_R": (None, (18, 0, 0)), "Foot_R": (None, (-14, 0, 0)), "Toe_R": (None, (-18, 0, 0)),
        "Shoulder_L": (None, (0, 0, 2)), "UpperArm_L": (None, (14, 0, 10)), "Forearm_L": (None, (-18, 0, 0)),
        "Shoulder_R": (None, (0, 0, -3)), "UpperArm_R": (None, (-18, 0, -10)), "Forearm_R": (None, (-28, 0, 0)),
    }),
    # f45: Passing over planted Left leg, Right leg lifted high
    (45, {
        "Pelvis": ((-0.28, 0.0, 0.06), (3, 2, -4)),
        "Spine": (None, (2, -2, 2)), "Torso": (None, (2, -1, 2)), "Head": (None, (-2, 0, 0)),
        "Thigh_L": (None, (-4, 0, 3)), "Shin_L": (None, (8, 0, 0)), "Foot_L": (None, (-4, 0, 0)), "Toe_L": (None, (0, 0, 0)),
        "Thigh_R": (None, (-28, 0, -2)), "Shin_R": (None, (48, 0, 0)), "Foot_R": (None, (-12, 0, 0)), "Toe_R": (None, (10, 0, 0)),
        "Shoulder_L": (None, (0, 0, 0)), "UpperArm_L": (None, (-4, 0, 10)), "Forearm_L": (None, (-24, 0, 0)),
        "Shoulder_R": (None, (0, 0, 0)), "UpperArm_R": (None, (4, 0, -10)), "Forearm_R": (None, (-22, 0, 0)),
    }),
    (60, {
        "Pelvis": ((0.18, 0.0, -0.26), (5, -8, 3)),
        "Spine": (None, (3, 4, -2)), "Torso": (None, (2, 5, -2)), "Head": (None, (-4, -1, 0)),
        "Thigh_R": (None, (-22, 0, -2)), "Shin_R": (None, (28, 0, 0)), "Foot_R": (None, (-6, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Thigh_L": (None, (16, 0, 2)), "Shin_L": (None, (18, 0, 0)), "Foot_L": (None, (-14, 0, 0)), "Toe_L": (None, (-18, 0, 0)),
        "Shoulder_L": (None, (0, 0, 3)), "UpperArm_L": (None, (-18, 0, 10)), "Forearm_L": (None, (-28, 0, 0)),
        "Shoulder_R": (None, (0, 0, -2)), "UpperArm_R": (None, (14, 0, -10)), "Forearm_R": (None, (-18, 0, 0)),
    }),
])

# Action 3: TS01_PunchGuard (Wind-up -> Pelvis lead -> Full Punch Impact -> Recovery -> Braced Shield Guard)
ACT_COMBAT = build_action("TS01_PunchGuard", [
    # f1: Heavy wind-up (weight drop, right shoulder pulled back)
    (1, {
        "Pelvis": ((0.12, 0.15, -0.34), (6, -16, 2)),
        "Spine": (None, (4, -10, 0)), "Torso": (None, (3, -12, 0)), "Head": (None, (-3, 28, 0)),
        "Thigh_L": (None, (-22, 0, 4)), "Shin_L": (None, (34, 0, 0)), "Foot_L": (None, (-12, 0, 0)),
        "Thigh_R": (None, (12, 0, -4)), "Shin_R": (None, (22, 0, 0)), "Foot_R": (None, (-28, 0, 0)),
        "Shoulder_L": (None, (0, 0, 6)), "UpperArm_L": (None, (-28, 12, 12)), "Forearm_L": (None, (-62, 0, 0)),
        "Shoulder_R": (None, (0, 0, -4)), "UpperArm_R": (None, (26, -12, -16)), "Forearm_R": (None, (-46, 0, 0)),
    }),
    # f14: Full impact extension (Pelvis led -> Torso snapped -> Right fist driven forward)
    (14, {
        "Pelvis": ((-0.08, -0.32, -0.22), (8, 18, -2)),
        "Spine": (None, (5, 10, 0)), "Torso": (None, (4, 14, 0)), "Head": (None, (-6, -34, 0)),
        "Thigh_L": (None, (-26, -4, 4)), "Shin_L": (None, (34, 0, 0)), "Foot_L": (None, (-8, 0, 0)),
        "Thigh_R": (None, (20, 4, -4)), "Shin_R": (None, (14, 0, 0)), "Foot_R": (None, (-30, 0, 0)),
        "Shoulder_L": (None, (0, 0, 4)), "UpperArm_L": (None, (16, 0, 14)), "Forearm_L": (None, (-58, 0, 0)),
        "Shoulder_R": (None, (0, 0, -10)), "UpperArm_R": (None, (-76, -8, -10)), "Forearm_R": (None, (-12, 0, 0)),
    }),
    # f36: Braced Shield Guard (both feet planted wide, torso absorbing impact, left shield across front)
    (36, {
        "Pelvis": ((0.0, 0.12, -0.40), (7, 14, 0)),
        "Spine": (None, (5, 6, 0)), "Torso": (None, (4, 8, 0)), "Head": (None, (-5, -22, 0)),
        "Thigh_L": (None, (-26, 0, 8)), "Shin_L": (None, (42, 0, 0)), "Foot_L": (None, (-16, 0, 0)),
        "Thigh_R": (None, (14, 0, -8)), "Shin_R": (None, (24, 0, 0)), "Foot_R": (None, (-32, 0, 0)),
        "Shoulder_L": (None, (0, 0, 10)), "UpperArm_L": (None, (-54, 24, 16)), "Forearm_L": (None, (-82, 0, 0)),
        "Shoulder_R": (None, (0, 0, -4)), "UpperArm_R": (None, (-24, -10, -12)), "Forearm_R": (None, (-64, 0, 0)),
    }),
    (60, {
        "Pelvis": ((0.0, 0.0, -0.10), (3, 0, 0)),
        "Spine": (None, (2, 0, 0)), "Torso": (None, (2, 0, 0)), "Head": (None, (-2, 0, 0)),
        "Thigh_L": (None, (-10, 0, 3)), "Shin_L": (None, (18, 0, 0)), "Foot_L": (None, (-8, 0, 0)),
        "Thigh_R": (None, (-10, 0, -3)), "Shin_R": (None, (18, 0, 0)), "Foot_R": (None, (-8, 0, 0)),
        "Shoulder_L": (None, (0, 0, 2)), "UpperArm_L": (None, (-12, 0, 12)), "Forearm_L": (None, (-34, 0, 0)),
        "Shoulder_R": (None, (0, 0, -2)), "UpperArm_R": (None, (-12, 0, -12)), "Forearm_R": (None, (-34, 0, 0)),
    }),
])

# Action 4: TS01_Launch (Dock 07 startup -> clamps open -> head lift -> weighted first step -> ready)
ACT_LAUNCH = build_action("TS01_Launch", [
    (1, {
        "Pelvis": ((0, 0, -0.44), (6, 0, 0)),
        "Spine": (None, (5, 0, 0)), "Torso": (None, (4, 0, 0)), "Head": (None, (14, 0, 0)),
        "Thigh_L": (None, (-18, 0, 0)), "Shin_L": (None, (30, 0, 0)), "Foot_L": (None, (-12, 0, 0)), "Toe_L": (None, (0, 0, 0)),
        "Thigh_R": (None, (-18, 0, 0)), "Shin_R": (None, (30, 0, 0)), "Foot_R": (None, (-12, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Shoulder_L": (None, (0, 0, -4)), "UpperArm_L": (None, (8, 0, 8)), "Forearm_L": (None, (-20, 0, 0)),
        "Shoulder_R": (None, (0, 0, 4)), "UpperArm_R": (None, (8, 0, -8)), "Forearm_R": (None, (-20, 0, 0)),
    }),
    (36, {
        "Pelvis": ((-0.26, -0.10, -0.10), (3, 10, -3)),
        "Spine": (None, (1, -4, 2)), "Torso": (None, (0, -3, 1)), "Head": (None, (-4, -4, 0)),
        "Thigh_L": (None, (-6, -4, 3)), "Shin_L": (None, (12, 0, 0)), "Foot_L": (None, (-6, 0, 0)),
        "Thigh_R": (None, (-30, 0, 0)), "Shin_R": (None, (44, 0, 0)), "Foot_R": (None, (-14, 0, 0)), "Toe_R": (None, (8, 0, 0)),
        "Shoulder_L": (None, (0, 0, 6)), "UpperArm_L": (None, (-18, 0, 12)), "Forearm_L": (None, (-48, 0, 0)),
        "Shoulder_R": (None, (0, 0, -5)), "UpperArm_R": (None, (-12, 0, -12)), "Forearm_R": (None, (-36, 0, 0)),
    }),
    (64, {
        "Pelvis": ((0.06, -0.95, -0.34), (6, 10, 1)),
        "Spine": (None, (3, 2, 0)), "Torso": (None, (2, 5, 0)), "Head": (None, (-4, -14, 0)),
        "Thigh_L": (None, (20, -4, 2)), "Shin_L": (None, (14, 0, 0)), "Foot_L": (None, (-30, 0, 0)),
        "Thigh_R": (None, (-26, -6, -2)), "Shin_R": (None, (36, 0, 0)), "Foot_R": (None, (-10, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Shoulder_L": (None, (0, 0, 8)), "UpperArm_L": (None, (-38, 12, 12)), "Forearm_L": (None, (-66, 0, 0)),
        "Shoulder_R": (None, (0, 0, -7)), "UpperArm_R": (None, (-34, -8, -10)), "Forearm_R": (None, (-42, 0, 0)),
    }),
    (90, {
        "Pelvis": ((0.06, -0.95, -0.18), (3, 10, 1)),
        "Spine": (None, (2, 4, 0)), "Torso": (None, (1, 6, 0)), "Head": (None, (-3, -15, 0)),
        "Thigh_L": (None, (19, -4, 2)), "Shin_L": (None, (11, 0, 0)), "Foot_L": (None, (-26, 0, 0)),
        "Thigh_R": (None, (-23, -6, -2)), "Shin_R": (None, (28, 0, 0)), "Foot_R": (None, (-6, 0, 0)), "Toe_R": (None, (0, 0, 0)),
        "Shoulder_L": (None, (0, 0, 6)), "UpperArm_L": (None, (-36, 12, 12)), "Forearm_L": (None, (-64, 0, 0)),
        "Shoulder_R": (None, (0, 0, -6)), "UpperArm_R": (None, (-32, -8, -10)), "Forearm_R": (None, (-40, 0, 0)),
    }),
])

# ---------------------------------------------------------------------------
# 6. AUDIT MESH + CLEARANCE CHECK ACROSS ACTIONS + LOCAL GAMEPLAY EXPORTS
# ---------------------------------------------------------------------------
arm_obj.animation_data.action = ACT_IDLE
scene.frame_set(1)
bpy.context.view_layer.update()

audit_parts = []
total_tris = 0
scale_fail = pivot_fail = normal_fail = 0
for obj, bname in ATTACHED_PARTS:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    tris = len(bm.faces)
    vol = bm.calc_volume(signed=True)
    bm.free()
    total_tris += tris
    sc = obj.scale
    sc_ok = abs(sc.x - 1) < 1e-4 and abs(sc.y - 1) < 1e-4 and abs(sc.z - 1) < 1e-4
    piv_err = (obj.matrix_world.translation - (arm_obj.matrix_world @ arm_obj.pose.bones[bname].head)).length
    piv_ok = piv_err < 0.05
    norm_ok = vol > 0.0
    if not sc_ok: scale_fail += 1
    if not piv_ok: pivot_fail += 1
    if not norm_ok: normal_fail += 1
    audit_parts.append({
        "name": obj.name,
        "bone": bname,
        "triangles": tris,
        "scale_ok": sc_ok,
        "pivot_err_m": round(piv_err, 5),
        "pivot_ok": piv_ok,
        "normals_outward": norm_ok,
    })

# Verify non-clipping clearance between Left/Right thighs & forearms vs torso across Walk & Combat poses
def min_pair_clearance(action, frames):
    arm_obj.animation_data.action = action
    min_thigh_gap = 999.0
    min_arm_clear = 999.0
    for f in frames:
        scene.frame_set(f)
        bpy.context.view_layer.update()
        p_tl = arm_obj.matrix_world @ arm_obj.pose.bones["Thigh_L"].tail
        p_tr = arm_obj.matrix_world @ arm_obj.pose.bones["Thigh_R"].tail
        min_thigh_gap = min(min_thigh_gap, (p_tl - p_tr).length)
        p_tor = arm_obj.matrix_world @ arm_obj.pose.bones["Torso"].head
        for s in ("L", "R"):
            p_fa = arm_obj.matrix_world @ arm_obj.pose.bones[f"Forearm_{s}"].tail
            min_arm_clear = min(min_arm_clear, (p_fa - p_tor).length)
    return round(min_thigh_gap, 3), round(min_arm_clear, 3)

walk_clearance = min_pair_clearance(ACT_WALK, [1, 15, 30, 45])
combat_clearance = min_pair_clearance(ACT_COMBAT, [1, 14, 36])

audit_data = {
    "blender_version": bpy.app.version_string,
    "hero_parts": len(audit_parts),
    "hero_total_triangles": total_tris,
    "pbr_materials_count": 10,
    "textures_generated": sorted(p.name for p in TEX_DIR.glob("*.png")),
    "actions": ["TS01_Idle", "TS01_Walk", "TS01_PunchGuard", "TS01_Launch"],
    "scale_failures": scale_fail,
    "pivot_failures": pivot_fail,
    "normal_failures": normal_fail,
    "walk_min_clearance_m": {"thigh_pair": walk_clearance[0], "forearm_torso": walk_clearance[1]},
    "combat_min_clearance_m": {"thigh_pair": combat_clearance[0], "forearm_torso": combat_clearance[1]},
    "roblox_budget_ok": total_tris <= 25000 and scale_fail == 0 and pivot_fail == 0 and normal_fail == 0,
    "parts": audit_parts,
}
(EXPORT_DIR / "hero_mech_audit_040.json").write_text(json.dumps(audit_data, indent=2), encoding="utf-8")
print(
    f"HERO_AUDIT: parts={len(audit_parts)} tris={total_tris} scale_fail={scale_fail} "
    f"pivot_fail={pivot_fail} normal_fail={normal_fail} walk_clear={walk_clearance} combat_clear={combat_clearance}"
)

# Save clean standalone Hero Mech .blend BEFORE adding hangar stage
arm_obj.animation_data.action = ACT_IDLE
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(ART_DIR / "HeroMech_TS01.blend"))

# Export local gameplay GLB & FBX (Mech + Rig + 4 Actions, excluding headlight beam cones)
bpy.ops.object.select_all(action="DESELECT")
arm_obj.select_set(True)
for obj, _ in ATTACHED_PARTS:
    obj.select_set(True)
bpy.context.view_layer.objects.active = arm_obj
glb_out = EXPORT_DIR / "TitanSync_HeroMech_Gameplay.glb"
fbx_out = EXPORT_DIR / "TitanSync_HeroMech_Gameplay.fbx"
bpy.ops.export_scene.gltf(filepath=str(glb_out), export_format="GLB", use_selection=True, export_animations=True)
bpy.ops.export_scene.fbx(filepath=str(fbx_out), use_selection=True, add_leaf_bones=False, bake_anim=True, path_mode="AUTO")
print(f"HERO_EXPORTED: {glb_out.name} ({glb_out.stat().st_size} B), {fbx_out.name} ({fbx_out.stat().st_size} B)")

# ---------------------------------------------------------------------------
# 7. MULTI-ANGLE & MULTI-ENVIRONMENT STUDIO RENDERS + HANGAR DOCK 07 .BLEND
# ---------------------------------------------------------------------------
M_DECK = make_pbr("Stage_WetDeck", (0.06, 0.085, 0.12), metallic=0.45, roughness=0.18, coat=0.35)
M_WATER = make_pbr("Stage_OceanWater", (0.025, 0.065, 0.105), metallic=0.10, roughness=0.06, coat=0.6)
M_BAY = make_pbr("Stage_BaySteel", (0.09, 0.12, 0.16), metallic=0.68, roughness=0.38)
M_WHITE_LED = make_pbr("Stage_BayLED", (0.82, 0.94, 1.0), metallic=0.05, roughness=0.12, emit=6.5)

ground_obj = build_part("Stage_Floor", (0, 0, 0), [
    {"kind": "box", "pos": (0, 0, -0.30), "size": (90, 90, 0.60), "mat": M_DECK},
], col_stage, bevel_w=0.0)

water_obj = build_part("Stage_WaterSurface", (0, 0, 0), [
    {"kind": "box", "pos": (0, 0, 1.45), "size": (95, 95, 0.12), "mat": M_WATER},
], col_stage, bevel_w=0.0)
# Subtle translucent water splash droplets & broken wake rings (realistic Video 1 night-water interaction)
M_FOAM = make_pbr("Stage_WaterFoam", (0.76, 0.93, 1.0), metallic=0.05, roughness=0.28, emit=1.1)
splash_specs = []
for k in range(28):
    ang = k * (2 * math.pi / 28)
    rad = 2.4 + (k % 4) * 0.75
    sx = math.cos(ang) * rad * 1.35
    sy = math.sin(ang) * rad - 0.6
    sz = 1.62 + (k % 5) * 0.34
    r_drop = 0.16 + (k % 3) * 0.08
    splash_specs.append({"kind": "box", "pos": (sx, sy, sz), "size": (r_drop, r_drop * 1.3, r_drop * 1.8), "rot": (0.4, ang, 0.2), "mat": M_FOAM})
water_foam = build_part("Stage_WaterFoam", (0, 0, 0), splash_specs, col_stage, bevel_w=0.02)
water_obj.hide_render = True
water_foam.hide_render = True

# Build Detailed Dock 07 Hangar Bay (Video 3 inspired industrial bay + open launch clamps + overhead crane)
hangar_specs = [
    {"kind": "cyl", "pos": (0, -0.4, 0.04), "size": (5.4, 5.4, 0.16), "mat": M_BAY, "segs": 8},
    {"kind": "cyl", "pos": (0, -0.4, 0.06), "size": (4.7, 4.7, 0.14), "mat": M_DARKSTEEL, "segs": 8},
    # Corrugated blast gate behind mech
    {"kind": "box", "pos": (0, 15.5, 8.2), "size": (18.0, 0.6, 16.4), "mat": M_DARKSTEEL},
    {"kind": "box", "pos": (0, 15.1, 4.0), "size": (17.2, 0.4, 0.55), "mat": M_BAY},
    {"kind": "box", "pos": (0, 15.1, 8.0), "size": (17.2, 0.4, 0.55), "mat": M_BAY},
    {"kind": "box", "pos": (0, 15.1, 12.0), "size": (17.2, 0.4, 0.55), "mat": M_BAY},
    {"kind": "box", "pos": (-5.4, 14.9, 7.6), "size": (0.24, 0.22, 12.4), "mat": M_EMIT_CYAN},
    {"kind": "box", "pos": (5.4, 14.9, 7.6), "size": (0.24, 0.22, 12.4), "mat": M_EMIT_CYAN},
    # Overhead yellow/orange gantry crane bridge
    {"kind": "box", "pos": (0, -3.2, 15.6), "size": (22.0, 2.0, 1.25), "mat": M_WARNING},
    {"kind": "box", "pos": (0, -3.2, 14.9), "size": (5.8, 1.2, 0.24), "mat": M_WHITE_LED},
]
for s in (-1.0, 1.0):
    # Catwalks + dual launch clamp arms retracted slightly for clear view
    hangar_specs.append({"kind": "box", "pos": (s * 11.2, 0.0, 5.2), "size": (3.8, 28.0, 0.42), "mat": M_BAY})
    hangar_specs.append({"kind": "box", "pos": (s * 9.3, 0.0, 5.5), "size": (0.16, 28.0, 0.18), "mat": M_WARNING})
    for z in (3.4, 8.5):
        hangar_specs.append({"kind": "box", "pos": (s * 7.2, 0.0, z), "size": (3.8, 1.05, 0.82), "mat": M_WARNING})
        hangar_specs.append({"kind": "cyl", "pos": (s * 9.0, 0.0, z), "size": (0.26, 0.26, 2.8), "rot": (0, math.pi / 2, 0), "mat": M_CHROME, "segs": 12})
        hangar_specs.append({"kind": "box", "pos": (s * 5.25, -0.45, z), "size": (0.32, 0.96, 0.96), "mat": M_DARKSTEEL})
        hangar_specs.append({"kind": "box", "pos": (s * 5.06, -0.62, z), "size": (0.12, 0.24, 0.72), "mat": M_EMIT_AMBER})
    for j in range(5):
        y = -10.0 + j * 5.4
        hangar_specs.append({"kind": "box", "pos": (s * 9.6, y, 8.4), "size": (1.3, 1.3, 16.8), "mat": M_DARKSTEEL})
        hangar_specs.append({"kind": "box", "pos": (s * 8.9, y, 7.8), "size": (0.16, 0.48, 11.2), "mat": M_EMIT_CYAN})
        hangar_specs.append({"kind": "box", "pos": (s * 5.2, y, 0.03), "size": (0.16, 2.8, 0.06), "mat": M_EMIT_AMBER})

hangar_obj = build_part("Hangar_Dock07_Bay", (0, 0, 0), hangar_specs, col_stage, bevel_w=0.02)

# Lights + Camera helper
world = bpy.data.worlds.new("StudioWorld")
scene.world = world
world.use_nodes = True
wbg = world.node_tree.nodes.get("Background")

def aim(obj, tgt):
    obj.rotation_euler = (Vector(tgt) - obj.location).to_track_quat("-Z", "Y").to_euler()

def add_light(name, ltype, pos, col, energy, size=6.0, tgt=(0, 0, 5.5)):
    ld = bpy.data.lights.new(name, type=ltype)
    ld.color = col
    ld.energy = energy
    if ltype == "AREA":
        ld.size = size
    elif ltype == "SUN":
        ld.angle = math.radians(2.5)
    lo = bpy.data.objects.new(name, ld)
    col_stage.objects.link(lo)
    lo.location = Vector(pos)
    aim(lo, tgt)
    return lo

L_KEY = add_light("Key", "AREA", (-8.5, -13.5, 14.5), (0.82, 0.91, 1.0), 4600, 7.5, (0, 0, 5.2))
L_RIM = add_light("Rim", "AREA", (7.5, 11.5, 13.0), (0.16, 0.80, 1.0), 6400, 7.0, (0, 0, 5.8))
L_FILL = add_light("Fill", "AREA", (8.5, -9.5, 4.2), (1.0, 0.50, 0.18), 2600, 6.0, (0, 0, 3.2))
L_BACKFILL = add_light("BackFill", "AREA", (-6.0, 13.0, 7.5), (0.76, 0.88, 1.0), 3800, 6.5, (0, 1.0, 6.2))
L_SUN = add_light("SunsetSun", "SUN", (-14.0, -18.0, 9.5), (1.0, 0.64, 0.34), 4.2, tgt=(0, 0, 4.0))
L_SUN.hide_render = True

cam_d = bpy.data.cameras.new("RenderCam")
cam_d.lens = 32
cam = bpy.data.objects.new("RenderCam", cam_d)
col_stage.objects.link(cam)
scene.camera = cam

# Save full Hangar + Hero Mech combined scene (Deliverable #2)
arm_obj.animation_data.action = ACT_LAUNCH
scene.frame_set(64)
cam.location = Vector((8.6, -21.5, 5.6))
aim(cam, (0, -0.8, 5.3))
bpy.ops.wm.save_as_mainfile(filepath=str(ART_DIR / "Hangar_Dock07_QA040.blend"))

# Configure fast crisp Cycles CPU denoising
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.use_denoising = True
scene.render.image_settings.file_format = "PNG"

def render_shot(fname, pos, tgt, lens=32, res=(960, 540), samples=8, action=ACT_IDLE, frame=1, mode="studio"):
    arm_obj.animation_data.action = action
    scene.frame_set(frame)
    cam_d.lens = lens
    cam.location = Vector(pos)
    aim(cam, tgt)
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.cycles.samples = samples

    # Toggle environment modes cleanly
    hangar_obj.hide_render = (mode != "hangar")
    water_obj.hide_render = (mode != "night_rain")
    water_foam.hide_render = (mode != "night_rain")
    for b in beam_objs:
        b.hide_render = (mode != "night_rain")

    if mode == "daylight":
        wbg.inputs[0].default_value = (0.38, 0.24, 0.16, 1.0)
        wbg.inputs[1].default_value = 1.35
        L_SUN.hide_render = False
        L_KEY.data.energy = 1800
        L_RIM.data.energy = 2600
        L_FILL.data.energy = 1600
        L_BACKFILL.data.energy = 1200
    elif mode == "night_rain":
        wbg.inputs[0].default_value = (0.010, 0.026, 0.048, 1.0)
        wbg.inputs[1].default_value = 0.70
        L_SUN.hide_render = True
        L_KEY.data.energy = 2400
        L_RIM.data.energy = 6800
        L_FILL.data.energy = 1400
        L_BACKFILL.data.energy = 1200
    else:
        wbg.inputs[0].default_value = (0.022, 0.046, 0.078, 1.0)
        wbg.inputs[1].default_value = 0.90
        L_SUN.hide_render = True
        L_KEY.data.energy = 4600
        L_RIM.data.energy = 6400
        L_FILL.data.energy = 2600
        L_BACKFILL.data.energy = 4200 if "back" in fname or "gameplay" in fname else 1800

    scene.render.filepath = str(RENDER_DIR / fname)
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED: {fname}")

# Required full evaluation & comparison suite (Section XII)
render_shot("02_hero_front.png", (0.0, -21.5, 5.6), (0.0, 0.0, 5.4), lens=34, res=(1152, 648), samples=10, action=ACT_IDLE, frame=1, mode="studio")
render_shot("03_hero_back.png", (0.0, 21.5, 6.0), (0.0, 0.0, 5.5), lens=34, res=(1152, 648), samples=10, action=ACT_IDLE, frame=1, mode="studio")
render_shot("04_hero_side.png", (17.5, -13.5, 5.5), (0.0, 0.0, 5.3), lens=34, res=(960, 540), samples=8, action=ACT_IDLE, frame=1, mode="studio")
render_shot("05_hero_low.png", (6.2, -16.2, 1.4), (0.0, 0.0, 6.6), lens=26, res=(960, 540), samples=8, action=ACT_IDLE, frame=1, mode="studio")
render_shot("06_hero_gameplay.png", (7.8, 17.5, 9.2), (-0.4, -10.0, 5.4), lens=28, res=(1152, 648), samples=10, action=ACT_COMBAT, frame=36, mode="studio")
render_shot("07_hero_daylight_sunset.png", (7.4, -20.5, 5.2), (0.0, 0.0, 5.4), lens=32, res=(1152, 648), samples=10, action=ACT_WALK, frame=15, mode="daylight")
render_shot("08_hero_night_rain_water.png", (9.2, -21.0, 4.8), (0.0, -1.0, 5.2), lens=30, res=(1152, 648), samples=10, action=ACT_WALK, frame=30, mode="night_rain")
render_shot("09_hero_hangar_dock07.png", (8.6, -21.8, 5.4), (0.0, -0.8, 5.4), lens=30, res=(1280, 720), samples=10, action=ACT_LAUNCH, frame=64, mode="hangar")
render_shot("10a_walk_step.png", (12.8, -17.5, 4.8), (0.0, 0.0, 5.0), lens=32, res=(960, 540), samples=8, action=ACT_WALK, frame=15, mode="studio")
render_shot("10b_punch_impact.png", (10.5, -18.5, 5.2), (0.0, -0.5, 5.4), lens=32, res=(960, 540), samples=8, action=ACT_COMBAT, frame=14, mode="studio")

print("DONE_HERO_MECH_040")
