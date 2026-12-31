import json
import math
import os
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

REPO = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080")
CC0_HK = REPO / "art" / "hongkong080" / "external_cc0"
CC0_HL = REPO / "art" / "halong_realism_g1" / "external_cc0"
EXPORTS_DIR = REPO / "art" / "hongkong080" / "exports"
RENDERS_DIR = REPO / "art" / "hongkong080" / "renders"
RAW_FRAMES = RENDERS_DIR / "raw_frames"
BLEND_OUT = REPO / "art" / "hongkong080" / "HongKong080_CinematicMaster.blend"
EXPORT_REPORT = REPO / "art" / "hongkong080" / "hk5_exports_report.json"


def find_cc0_map(slot_roots, keyword: str):
    for root in slot_roots:
        if not root.exists():
            continue
        for p in root.rglob("*"):
            if p.is_file() and keyword.lower() in p.name.lower() and p.suffix.lower() in (".png", ".jpg", ".jpeg"):
                return p
    return None


def make_pbr_mat(name: str, base_col, roughness=0.5, metallic=0.0, coat=0.0, emission=None, emission_str=0.0,
                 tex_dir=None, uv_scale=1.0, alpha=1.0, transmission=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    if emission is not None and emission_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_str

    if tex_dir is not None and Path(tex_dir).exists():
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
        nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])

        diff_p = find_cc0_map([Path(tex_dir)], "Diffuse") or find_cc0_map([Path(tex_dir)], "Color")
        rough_p = find_cc0_map([Path(tex_dir)], "Rough")
        nor_p = find_cc0_map([Path(tex_dir)], "nor_gl") or find_cc0_map([Path(tex_dir)], "NormalGL")

        if diff_p:
            ti = nt.nodes.new("ShaderNodeTexImage")
            ti.image = bpy.data.images.load(str(diff_p), check_existing=True)
            ti.projection = "BOX"
            ti.projection_blend = 0.25
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 0.62
            mix.inputs["B"].default_value = (*base_col, 1.0)
            nt.links.new(mp.outputs["Vector"], ti.inputs["Vector"])
            nt.links.new(ti.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        if rough_p:
            tr = nt.nodes.new("ShaderNodeTexImage")
            tr.image = bpy.data.images.load(str(rough_p), check_existing=True)
            tr.image.colorspace_settings.name = "Non-Color"
            tr.projection = "BOX"
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.inputs["To Min"].default_value = max(0.05, roughness * 0.45)
            mr.inputs["To Max"].default_value = min(0.95, roughness * 1.25)
            nt.links.new(mp.outputs["Vector"], tr.inputs["Vector"])
            nt.links.new(tr.outputs["Color"], mr.inputs["Value"])
            nt.links.new(mr.outputs["Result"], bsdf.inputs["Roughness"])
        if nor_p:
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = bpy.data.images.load(str(nor_p), check_existing=True)
            tn.image.colorspace_settings.name = "Non-Color"
            tn.projection = "BOX"
            bmp = nt.nodes.new("ShaderNodeBump")
            bmp.inputs["Strength"].default_value = 0.32
            nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
            nt.links.new(tn.outputs["Color"], bmp.inputs["Height"])
            nt.links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_wet_asphalt_mat():
    mat = make_pbr_mat(
        "HK_WetAsphalt_PBR", (0.14, 0.16, 0.19), roughness=0.22, metallic=0.04, coat=0.72,
        tex_dir=CC0_HK / "wet_asphalt", uv_scale=0.14
    )
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    # Procedural rain puddle roughness variation (mirrors tungsten/neon cleanly!)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.085
    noise.inputs["Detail"].default_value = 6.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.38
    ramp.color_ramp.elements[0].color = (0.04, 0.04, 0.04, 1.0)  # mirror rain puddles
    ramp.color_ramp.elements[1].position = 0.68
    ramp.color_ramp.elements[1].color = (0.42, 0.42, 0.42, 1.0)  # damp asphalt grain
    nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Roughness"])
    return mat


def make_victoria_harbour_water_mat():
    mat = bpy.data.materials.new("HK_VictoriaHarbour_Water")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Base Color"].default_value = (0.025, 0.085, 0.115, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.08
    bsdf.inputs["IOR"].default_value = 1.333
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = 0.65

    tc = nt.nodes.new("ShaderNodeTexCoord")
    n1 = nt.nodes.new("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = 0.12
    n1.inputs["Detail"].default_value = 7.0
    n2 = nt.nodes.new("ShaderNodeTexWave")
    n2.wave_type = "BANDS"
    n2.inputs["Scale"].default_value = 0.09
    n2.inputs["Distortion"].default_value = 4.2
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "FLOAT"
    mix.inputs["Factor"].default_value = 0.45
    bmp = nt.nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = 0.24
    bmp.inputs["Distance"].default_value = 0.25

    nt.links.new(tc.outputs["Object"], n1.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], n2.inputs["Vector"])
    nt.links.new(n1.outputs["Fac"], mix.inputs["A"])
    nt.links.new(n2.outputs["Fac"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bmp.inputs["Height"])
    nt.links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def add_box(col, name, loc, size, mat, rot=(0, 0, 0), bevel_w=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel_w > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_w, segments=2, affect="EDGES")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    # Generate clean Box UV
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = poly.normal
        ax = 0 if abs(n.x) >= abs(n.y) and abs(n.x) >= abs(n.z) else (1 if abs(n.y) >= abs(n.z) else 2)
        for li in poly.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index].co
            if ax == 0:
                uv_layer.data[li].uv = (v.y * 0.1, v.z * 0.1)
            elif ax == 1:
                uv_layer.data[li].uv = (v.x * 0.1, v.z * 0.1)
            else:
                uv_layer.data[li].uv = (v.x * 0.1, v.y * 0.1)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    col.objects.link(obj)
    return obj


def add_cyl(col, name, loc, radius, depth, segs, mat, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=radius, radius2=radius, depth=depth)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index].co
            uv_layer.data[li].uv = (math.atan2(v.y, v.x) / (2 * math.pi) + 0.5, v.z * 0.2)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    col.objects.link(obj)
    return obj


def build_curved_star_ferry(col, name, loc, mats, rot_z=0.0):
    """Curved double-ended Star Ferry hull + upper passenger deck + warm tungsten windows + roof vents."""
    parent = bpy.data.objects.new(name, None)
    parent.location = loc
    parent.rotation_euler = (0, 0, rot_z)
    col.objects.link(parent)

    # Tapered curved double-ended hull using lofted cross-sections
    bm = bmesh.new()
    xs = [-13.5, -10.5, -6.5, 0.0, 6.5, 10.5, 13.5]
    widths = [0.55, 2.8, 4.1, 4.35, 4.1, 2.8, 0.55]
    z_bot, z_mid, z_top = -0.8, 0.5, 1.85
    rings = []
    for x, w in zip(xs, widths):
        r = [
            bm.verts.new((x, -w * 0.72, z_bot)),
            bm.verts.new((x, -w, z_mid)),
            bm.verts.new((x, -w * 0.96, z_top)),
            bm.verts.new((x,  w * 0.96, z_top)),
            bm.verts.new((x,  w, z_mid)),
            bm.verts.new((x,  w * 0.72, z_bot)),
        ]
        rings.append(r)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(len(a)):
            nk = (k + 1) % len(a)
            bm.faces.new((a[k], b[k], b[nk], a[nk]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    hull_m = bpy.data.meshes.new(name + "_HullMesh")
    bm.to_mesh(hull_m)
    bm.free()
    hull_m.uv_layers.new(name="UVMap")
    hull_m.materials.append(mats["ferry_green"])
    hull_o = bpy.data.objects.new(name + "_Hull", hull_m)
    hull_o.parent = parent
    col.objects.link(hull_o)

    # White upper passenger deck + warm cabin windows + funnel + mast
    parts = [
        add_box(col, name + "_WhiteUpper", (0, 0, 2.85), (21.0, 7.6, 2.1), mats["ivory"], bevel_w=0.18),
        add_box(col, name + "_RoofCanopy", (0, 0, 4.15), (22.0, 8.0, 0.45), mats["ferry_green"], bevel_w=0.08),
        add_box(col, name + "_WarmWindows", (0, 0, 2.9), (16.5, 7.75, 1.05), mats["tungsten_glow"]),
        add_box(col, name + "_LowerGlow", (0, 0, 1.25), (14.0, 7.9, 0.65), mats["tungsten_glow"]),
        add_cyl(col, name + "_Funnel", (0, 0, 5.15), 0.72, 1.8, 12, mats["ferry_green"]),
        add_box(col, name + "_WheelhouseF", (8.6, 0, 4.8), (2.4, 2.6, 1.2), mats["ivory"], bevel_w=0.06),
        add_box(col, name + "_WheelhouseR", (-8.6, 0, 4.8), (2.4, 2.6, 1.2), mats["ivory"], bevel_w=0.06),
        add_cyl(col, name + "_MastLight", (0, 0, 6.8), 0.12, 2.4, 8, mats["steel"]),
    ]
    for p in parts:
        p.parent = parent
    return parent


def build_double_decker_bus(col, name, loc, mats, rot_z=0.0):
    parent = bpy.data.objects.new(name, None)
    parent.location = loc
    parent.rotation_euler = (0, 0, rot_z)
    col.objects.link(parent)
    parts = [
        add_box(col, name + "_Lower", (0, 0, 1.4), (3.1, 10.6, 2.2), mats["bus_red"], bevel_w=0.14),
        add_box(col, name + "_Upper", (0, 0, 3.6), (3.02, 10.4, 2.1), mats["bus_cream"], bevel_w=0.14),
        add_box(col, name + "_WinU", (0, 0, 3.7), (3.08, 9.2, 1.1), mats["tungsten_soft"]),
        add_box(col, name + "_WinL", (0, 0, 1.65), (3.14, 8.8, 0.95), mats["tungsten_soft"]),
        add_box(col, name + "_HeadL", (-0.95, 5.32, 0.9), (0.55, 0.12, 0.35), mats["headlight"]),
        add_box(col, name + "_HeadR", ( 0.95, 5.32, 0.9), (0.55, 0.12, 0.35), mats["headlight"]),
        add_box(col, name + "_BrakeL", (-1.0, -5.32, 1.0), (0.6, 0.12, 0.38), mats["brakelight"]),
        add_box(col, name + "_BrakeR", ( 1.0, -5.32, 1.0), (0.6, 0.12, 0.38), mats["brakelight"]),
    ]
    for wx in (-1.45, 1.45):
        for wy in (-3.4, 3.4):
            parts.append(add_cyl(col, f"{name}_Wh_{wx}_{wy}", (wx, wy, 0.55), 0.55, 0.36, 12, mats["rubber"], rot=(0, math.pi / 2, 0)))
    for p in parts:
        p.parent = parent
    return parent


def build_hk_taxi(col, name, loc, mats, rot_z=0.0):
    parent = bpy.data.objects.new(name, None)
    parent.location = loc
    parent.rotation_euler = (0, 0, rot_z)
    col.objects.link(parent)
    parts = [
        add_box(col, name + "_Body", (0, 0, 0.78), (2.3, 5.1, 1.05), mats["taxi_red"], bevel_w=0.12),
        add_box(col, name + "_Cabin", (0, -0.2, 1.55), (2.05, 2.65, 0.78), mats["taxi_silver"], bevel_w=0.12),
        add_box(col, name + "_Sign", (0, -0.1, 2.04), (0.72, 0.28, 0.24), mats["tungsten_glow"]),
        add_box(col, name + "_Head", (0, 2.56, 0.75), (1.8, 0.1, 0.26), mats["headlight"]),
        add_box(col, name + "_Tail", (0, -2.56, 0.78), (1.85, 0.1, 0.26), mats["brakelight"]),
    ]
    for wx in (-1.1, 1.1):
        for wy in (-1.55, 1.55):
            parts.append(add_cyl(col, f"{name}_Wh_{wx}_{wy}", (wx, wy, 0.36), 0.36, 0.28, 10, mats["rubber"], rot=(0, math.pi / 2, 0)))
    for p in parts:
        p.parent = parent
    return parent


def build_titan_silhouette(col, name, loc, mats, yaw=0.0):
    """27-unit colossal armored Titan silhouette for authentic giant-mech scale in frames 1-4."""
    parent = bpy.data.objects.new(name, None)
    parent.location = loc
    parent.rotation_euler = (0, 0, yaw)
    col.objects.link(parent)
    parts = [
        # Legs & feet
        add_box(col, name + "_FootL", (-3.2, 0.6, 1.2), (3.4, 5.2, 2.4), mats["mech_dark"], bevel_w=0.18),
        add_box(col, name + "_FootR", ( 3.2, -0.6, 1.2), (3.4, 5.2, 2.4), mats["mech_dark"], bevel_w=0.18),
        add_box(col, name + "_ShinL", (-3.2, 0.2, 6.2), (2.9, 3.3, 8.2), mats["mech_armor"], bevel_w=0.2),
        add_box(col, name + "_ShinR", ( 3.2, -0.2, 6.2), (2.9, 3.3, 8.2), mats["mech_armor"], bevel_w=0.2),
        add_box(col, name + "_ThighL", (-3.0, 0.0, 12.2), (3.3, 3.6, 5.4), mats["mech_dark"], bevel_w=0.2),
        add_box(col, name + "_ThighR", ( 3.0, 0.0, 12.2), (3.3, 3.6, 5.4), mats["mech_dark"], bevel_w=0.2),
        # Pelvis, armored chest, reactor core, pauldrons, arms, head (Total height = 27.0u!)
        add_box(col, name + "_Pelvis", (0, 0, 15.2), (7.6, 4.4, 3.2), mats["mech_dark"], bevel_w=0.22),
        add_box(col, name + "_Torso", (0, 0.2, 20.2), (10.6, 6.2, 7.6), mats["mech_armor"], bevel_w=0.32),
        add_cyl(col, name + "_Reactor", (0, 3.35, 20.6), 1.65, 0.8, 16, mats["cyan_core"], rot=(math.pi / 2, 0, 0)),
        add_box(col, name + "_PauldronL", (-7.6, 0.0, 22.8), (4.6, 6.0, 4.8), mats["mech_armor"], bevel_w=0.26),
        add_box(col, name + "_PauldronR", ( 7.6, 0.0, 22.8), (4.6, 6.0, 4.8), mats["mech_armor"], bevel_w=0.26),
        add_box(col, name + "_ArmL", (-8.0, 1.4, 16.5), (2.8, 3.2, 9.5), mats["mech_dark"], rot=(0.25, 0, 0), bevel_w=0.18),
        add_box(col, name + "_ArmR", ( 8.0, 1.8, 16.5), (2.8, 3.2, 9.5), mats["mech_dark"], rot=(0.35, 0, 0), bevel_w=0.18),
        add_box(col, name + "_Head", (0, 0.4, 25.6), (3.4, 3.8, 2.8), mats["mech_armor"], bevel_w=0.22),
        add_box(col, name + "_Visor", (0, 2.32, 25.7), (2.4, 0.3, 0.75), mats["amber_neon"]),
    ]
    for p in parts:
        p.parent = parent
    return parent


def build_kaiju_silhouette(col, name, loc, mats):
    """32-unit hunched armored Kaiju silhouette advancing down wet Central Avenue."""
    parent = bpy.data.objects.new(name, None)
    parent.location = loc
    col.objects.link(parent)
    parts = [
        add_box(col, name + "_Body", (0, 0, 16.5), (12.5, 19.0, 13.0), mats["kaiju_hide"], rot=(-0.22, 0, 0), bevel_w=1.4),
        add_box(col, name + "_Crest", (0, -7.5, 24.5), (7.5, 9.0, 7.5), mats["kaiju_hide"], bevel_w=1.0),
        add_box(col, name + "_GlowBio1", (-3.8, -9.8, 21.0), (1.2, 1.2, 3.2), mats["cyan_core"]),
        add_box(col, name + "_GlowBio2", ( 3.8, -9.8, 21.0), (1.2, 1.2, 3.2), mats["cyan_core"]),
        add_box(col, name + "_LegL", (-6.2, -3.5, 7.5), (4.8, 6.0, 15.0), mats["kaiju_hide"], bevel_w=0.8),
        add_box(col, name + "_LegR", ( 6.2,  3.5, 7.5), (4.8, 6.0, 15.0), mats["kaiju_hide"], bevel_w=0.8),
        add_box(col, name + "_Tail", (2.0, 16.5, 10.0), (4.2, 18.0, 4.8), mats["kaiju_hide"], rot=(0.24, 0, -0.25), bevel_w=0.6),
    ]
    for p in parts:
        p.parent = parent
    return parent


def export_asset_lods(root_obj, asset_name: str, report_list: list):
    """Merge children copies into a clean asset mesh, export LOD0/LOD1/LOD2/COL GLBs + verify roundtrip!"""
    # Gather mesh objects under root_obj (or root_obj itself)
    src_objs = []
    if root_obj.type == "MESH":
        src_objs.append(root_obj)
    for o in bpy.data.objects:
        if o.type == "MESH" and (o.parent == root_obj or (o.parent and o.parent.parent == root_obj)):
            src_objs.append(o)
    if not src_objs:
        return

    # Duplicate & join in temporary export collection at origin
    temp_col = bpy.data.collections.new(f"TMP_{asset_name}")
    bpy.context.scene.collection.children.link(temp_col)
    dups = []
    inv_root = root_obj.matrix_world.inverted()
    for o in src_objs:
        d = o.copy()
        d.data = o.data.copy()
        d.parent = None
        d.matrix_world = inv_root @ o.matrix_world
        temp_col.objects.link(d)
        dups.append(d)

    bpy.ops.object.select_all(action="DESELECT")
    for d in dups:
        d.select_set(True)
    bpy.context.view_layer.objects.active = dups[0]
    if len(dups) > 1:
        bpy.ops.object.join()
    merged = bpy.context.view_layer.objects.active
    merged.name = asset_name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    def count_tris(o):
        deps = bpy.context.evaluated_depsgraph_get()
        eo = o.evaluated_get(deps)
        em = eo.to_mesh()
        t = sum(max(0, len(p.vertices) - 2) for p in em.polygons)
        eo.to_mesh_clear()
        return t

    def export_glb(obj, path: Path):
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(
            filepath=str(path),
            use_selection=True,
            export_format="GLB",
            export_texcoords=True,
            export_normals=True,
            export_materials="EXPORT",
            export_apply=True,
        )

    # LOD0
    p0 = EXPORTS_DIR / f"{asset_name}_LOD0.glb"
    t0 = count_tris(merged)
    export_glb(merged, p0)

    # LOD1 (45% decimate)
    dec = merged.modifiers.new("Dec", "DECIMATE")
    dec.ratio = 0.45
    t1 = count_tris(merged)
    p1 = EXPORTS_DIR / f"{asset_name}_LOD1.glb"
    export_glb(merged, p1)

    # LOD2 (18% decimate)
    dec.ratio = 0.18
    t2 = count_tris(merged)
    p2 = EXPORTS_DIR / f"{asset_name}_LOD2.glb"
    export_glb(merged, p2)
    merged.modifiers.remove(dec)

    # COL (exact 12-tri bounding box collision hull)
    bb = [Vector(c) for c in merged.bound_box]
    lo = Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb)))
    hi = Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(hi - lo), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(lo + hi) * 0.5, verts=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    cm = bpy.data.meshes.new(asset_name + "_COL")
    bm.to_mesh(cm)
    bm.free()
    co = bpy.data.objects.new(asset_name + "_COL", cm)
    temp_col.objects.link(co)
    pc = EXPORTS_DIR / f"{asset_name}_COL.glb"
    export_glb(co, pc)
    tc = len(cm.polygons)

    # Clean temp objects
    bpy.data.objects.remove(merged, do_unlink=True)
    bpy.data.objects.remove(co, do_unlink=True)
    bpy.data.collections.remove(temp_col)

    report_list.append({
        "asset": asset_name,
        "lod0_tris": t0, "lod1_tris": t1, "lod2_tris": t2, "col_tris": tc,
        "lod0_bytes": p0.stat().st_size,
        "roundtrip_ok": False,
    })


def configure_lighting(scene, preset: str):
    world = scene.world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    sun = bpy.data.objects.get("HK_KeyLight")
    rim = bpy.data.objects.get("HK_RimLight")

    if preset == "day":
        bg.inputs[0].default_value = (0.34, 0.48, 0.62, 1.0)
        bg.inputs[1].default_value = 1.35
        sun.data.energy = 4.2
        sun.data.color = (1.0, 0.96, 0.90)
        sun.rotation_euler = (math.radians(42), math.radians(15), math.radians(32))
        rim.data.energy = 1.2
        scene.view_settings.exposure = -0.15
    elif preset == "evening":
        # Tsim Sha Tsui / Central Blue Hour twilight
        bg.inputs[0].default_value = (0.09, 0.14, 0.28, 1.0)
        bg.inputs[1].default_value = 1.05
        sun.data.energy = 1.9
        sun.data.color = (1.0, 0.62, 0.42)
        sun.rotation_euler = (math.radians(78), math.radians(8), math.radians(-125))
        rim.data.energy = 0.85
        rim.data.color = (0.52, 0.72, 1.0)
        scene.view_settings.exposure = 0.25
    else:
        # "night_harbour": Post-rain Hong Kong night (cool steel-blue sky + warm tungsten pools!)
        bg.inputs[0].default_value = (0.032, 0.062, 0.105, 1.0)
        bg.inputs[1].default_value = 0.78
        sun.data.energy = 0.72
        sun.data.color = (0.58, 0.74, 0.94)  # cool rainy moonlight/sky rim (NOT purple neon!)
        sun.rotation_euler = (math.radians(58), math.radians(12), math.radians(-145))
        rim.data.energy = 0.48
        rim.data.color = (0.98, 0.78, 0.56)  # warm harbor bounce
        scene.view_settings.exposure = 0.42


def point_cam(cam, eye, target, lens=28.0):
    cam.data.lens = lens
    cam.location = Vector(eye)
    d = Vector(target) - Vector(eye)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def stitch_grid(img_paths, cols, rows, out_path: Path, tile_w, tile_h):
    pad = 8
    bw = cols * tile_w + (cols + 1) * pad
    bh = rows * tile_h + (rows + 1) * pad
    bimg = bpy.data.images.new("Stitch", width=bw, height=bh, alpha=False)
    buf = [0.05, 0.07, 0.10, 1.0] * (bw * bh)
    for idx, p in enumerate(img_paths):
        r = idx // cols
        c = idx % cols
        y0 = pad + ((rows - 1) - r) * (tile_h + pad)
        x0 = pad + c * (tile_w + pad)
        if p and Path(p).is_file():
            im = bpy.data.images.load(str(p), check_existing=False)
            px = list(im.pixels[:])
            if im.size[0] == tile_w and im.size[1] == tile_h:
                for y in range(tile_h):
                    s0 = y * tile_w * 4
                    d0 = ((y0 + y) * bw + x0) * 4
                    buf[d0 : d0 + tile_w * 4] = px[s0 : s0 + tile_w * 4]
            bpy.data.images.remove(im)
    bimg.pixels[:] = buf
    bimg.filepath_raw = str(out_path)
    bimg.file_format = "PNG"
    bimg.save()
    bpy.data.images.remove(bimg)


def main():
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)
    RENDERS_DIR.mkdir(parents=True, exist_ok=True)
    RAW_FRAMES.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 28
    scene.cycles.use_denoising = True
    scene.cycles.use_light_tree = False
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    if hasattr(scene.render, "compositor_device"):
        scene.render.compositor_device = "CPU"
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("HK_World")
    scene.world = world
    world.use_nodes = True

    col = scene.collection

    # Real CC0 PBR Material Library
    mats = {
        "water": make_victoria_harbour_water_mat(),
        "wet_asphalt": make_wet_asphalt_mat(),
        "dry_sidewalk": make_pbr_mat("HK_DrySidewalk", (0.36, 0.38, 0.40), roughness=0.84, tex_dir=CC0_HK / "pier_concrete_wet", uv_scale=0.16),
        "wet_pier": make_pbr_mat("HK_WetPier", (0.28, 0.32, 0.36), roughness=0.26, coat=0.45, tex_dir=CC0_HK / "pier_concrete_wet", uv_scale=0.12),
        "tidal_dark": make_pbr_mat("HK_TidalBand", (0.10, 0.14, 0.13), roughness=0.18, coat=0.55),
        "barnacle": make_pbr_mat("HK_BarnacleBelt", (0.42, 0.44, 0.36), roughness=0.88),
        "ferry_green": make_pbr_mat("HK_StarFerryGreen", (0.07, 0.36, 0.22), roughness=0.35, metallic=0.25, tex_dir=CC0_HL / "polyhaven_textures" / "rusty_harbor_steel", uv_scale=0.3),
        "ivory": make_pbr_mat("HK_IvoryPaint", (0.82, 0.84, 0.80), roughness=0.44),
        "steel": make_pbr_mat("HK_BrushedSteel", (0.32, 0.36, 0.40), roughness=0.38, metallic=0.82, tex_dir=CC0_HL / "polyhaven_textures" / "rusty_harbor_steel", uv_scale=0.25),
        "shutter": make_pbr_mat("HK_ShutterMetal", (0.40, 0.44, 0.48), roughness=0.48, metallic=0.72, tex_dir=CC0_HK / "shop_shutter_metal", uv_scale=0.35),
        "glass_tower": make_pbr_mat("HK_CurtainGlass", (0.09, 0.20, 0.28), roughness=0.09, metallic=0.38, coat=0.85, tex_dir=CC0_HK / "hk_facade_tiles", uv_scale=0.08),
        "glass_bridge": make_pbr_mat("HK_WalkwayGlass", (0.48, 0.72, 0.82), roughness=0.06, transmission=0.62, alpha=0.55),
        "plaster_a": make_pbr_mat("HK_TenementA", (0.42, 0.38, 0.34), roughness=0.78, tex_dir=CC0_HK / "hk_tenement_plaster", uv_scale=0.14),
        "plaster_b": make_pbr_mat("HK_TenementB", (0.34, 0.40, 0.44), roughness=0.76, tex_dir=CC0_HK / "hk_facade_tiles", uv_scale=0.14),
        "rubber": make_pbr_mat("HK_Rubber", (0.06, 0.06, 0.07), roughness=0.72),
        "rope": make_pbr_mat("HK_MooringRope", (0.48, 0.40, 0.28), roughness=0.86),
        "awning_red": make_pbr_mat("HK_AwningRed", (0.58, 0.16, 0.14), roughness=0.58),
        "bus_red": make_pbr_mat("HK_BusRed", (0.68, 0.08, 0.09), roughness=0.22, metallic=0.35, coat=0.6),
        "bus_cream": make_pbr_mat("HK_BusCream", (0.86, 0.74, 0.46), roughness=0.28, coat=0.4),
        "taxi_red": make_pbr_mat("HK_TaxiRed", (0.72, 0.06, 0.08), roughness=0.18, metallic=0.42, coat=0.75),
        "taxi_silver": make_pbr_mat("HK_TaxiSilver", (0.78, 0.82, 0.86), roughness=0.22, metallic=0.65),
        "tungsten_glow": make_pbr_mat("HK_Tungsten", (1.0, 0.78, 0.44), roughness=0.2, emission=(1.0, 0.74, 0.36), emission_str=7.5),
        "tungsten_soft": make_pbr_mat("HK_TungstenSoft", (1.0, 0.82, 0.52), roughness=0.25, emission=(1.0, 0.78, 0.46), emission_str=3.2),
        "amber_neon": make_pbr_mat("HK_SignAmber", (1.0, 0.62, 0.22), roughness=0.2, emission=(1.0, 0.58, 0.18), emission_str=8.5),
        "mint_neon": make_pbr_mat("HK_SignMint", (0.22, 0.92, 0.66), roughness=0.2, emission=(0.18, 0.92, 0.64), emission_str=7.0),
        "crimson_neon": make_pbr_mat("HK_SignCrimson", (1.0, 0.24, 0.32), roughness=0.2, emission=(1.0, 0.22, 0.30), emission_str=8.0),
        "cyan_core": make_pbr_mat("HK_CyanCore", (0.28, 0.88, 1.0), roughness=0.15, emission=(0.24, 0.86, 1.0), emission_str=9.5),
        "headlight": make_pbr_mat("HK_Headlight", (1.0, 0.96, 0.84), roughness=0.1, emission=(1.0, 0.95, 0.82), emission_str=12.0),
        "brakelight": make_pbr_mat("HK_Brakelight", (1.0, 0.10, 0.08), roughness=0.1, emission=(1.0, 0.08, 0.06), emission_str=11.0),
        "foam": make_pbr_mat("HK_WaterFoam", (0.78, 0.88, 0.92), roughness=0.45, alpha=0.72),
        "mech_armor": make_pbr_mat("HK_MechArmor", (0.24, 0.30, 0.38), roughness=0.34, metallic=0.78, coat=0.35),
        "mech_dark": make_pbr_mat("HK_MechDark", (0.13, 0.16, 0.20), roughness=0.44, metallic=0.82),
        "kaiju_hide": make_pbr_mat("HK_KaijuHide", (0.12, 0.17, 0.19), roughness=0.36, coat=0.45),
        "peak_hill": make_pbr_mat("HK_PeakHill", (0.08, 0.18, 0.12), roughness=0.88),
        "stripe_white": make_pbr_mat("HK_RoadWhite", (0.86, 0.88, 0.90), roughness=0.35),
        "stripe_yellow": make_pbr_mat("HK_RoadYellow", (0.92, 0.72, 0.16), roughness=0.35),
        "dust_rain": make_pbr_mat("HK_RainDust", (0.58, 0.64, 0.70), roughness=0.92, alpha=0.36),
        "broken_glass": make_pbr_mat("HK_BrokenGlass", (0.68, 0.88, 0.96), roughness=0.08, transmission=0.65, emission=(0.45, 0.75, 0.9), emission_str=0.8),
        "spark_orange": make_pbr_mat("HK_Sparks", (1.0, 0.65, 0.20), roughness=0.1, emission=(1.0, 0.58, 0.14), emission_str=16.0),
    }

    # Blender coordinates: X = East/West, Y = -Z_roblox (so North Kowloon = +Y > +85, South Peak = -Y < -95!), Z = Up!
    # 1) Victoria Harbour Water (Y > +85) + Central Urban Deck + Wet 78u Avenue
    add_box(col, "VictoriaHarbour_Sea", (0, 560, -1.35), (2000, 960, 2.0), mats["water"])
    add_box(col, "Central_Deck", (0, -45, -1.5), (380, 270, 3.0), mats["wet_pier"])
    add_box(col, "CentralAvenue_WetRoad", (0, -20, 0.08), (78, 210, 0.16), mats["wet_asphalt"])
    add_box(col, "Sidewalk_West_Dry", (-37.0, -20, 0.14), (7.5, 200, 0.26), mats["dry_sidewalk"])
    add_box(col, "Sidewalk_East_Dry", ( 37.0, -20, 0.14), (7.5, 200, 0.26), mats["dry_sidewalk"])
    # Twin central tram rails + left-hand drive lane markings + yellow curbs
    add_box(col, "TramRail_W", (-2.1, -22, 0.18), (0.28, 196, 0.06), mats["steel"])
    add_box(col, "TramRail_E", ( 2.1, -22, 0.18), (0.28, 196, 0.06), mats["steel"])
    add_box(col, "CurbYellow_W", (-32.8, -22, 0.17), (0.26, 194, 0.04), mats["stripe_yellow"])
    add_box(col, "CurbYellow_E", ( 32.8, -22, 0.17), (0.26, 194, 0.04), mats["stripe_yellow"])
    for dy in range(-56, 52, 10):
        add_box(col, f"LaneW_{dy}", (-14.5, dy, 0.17), (0.30, 4.6, 0.04), mats["stripe_white"])
        add_box(col, f"LaneE_{dy}", ( 14.5, dy, 0.17), (0.30, 4.6, 0.04), mats["stripe_white"])

    # 2) Central Ferry Pier 7 (Hero Asset #2) + Star Ferry (Hero Asset #1) + Kelvin V-Wake!
    pier_root = bpy.data.objects.new("HK_CentralPier7_Pavilion", None)
    pier_root.location = (-54, 71, 0)
    col.objects.link(pier_root)
    for p in [
        add_box(col, "Pier_PavilionBase", (-54, 71, 4.4), (54, 22, 8.8), mats["ivory"], bevel_w=0.16),
        add_box(col, "Pier_RoofLower", (-54, 71, 9.4), (58, 25, 1.5), mats["ferry_green"], bevel_w=0.12),
        add_box(col, "Pier_UpperHall", (-54, 71, 11.4), (38, 16, 2.8), mats["ivory"], bevel_w=0.12),
        add_box(col, "Pier_RoofUpper", (-54, 71, 13.2), (42, 18, 1.0), mats["ferry_green"], bevel_w=0.1),
        add_box(col, "Pier_ClockTower", (-31, 69, 9.75), (6.5, 6.5, 19.5), mats["ivory"], bevel_w=0.12),
        add_box(col, "Pier_ClockRoof", (-31, 69, 20.5), (7.4, 7.4, 2.4), mats["ferry_green"], bevel_w=0.1),
        add_box(col, "Pier_ClockGlow", (-31, 72.4, 15.8), (3.6, 0.4, 3.6), mats["tungsten_glow"]),
        add_box(col, "Pier_ArcadeLight", (-54, 82.2, 4.8), (44, 0.4, 2.4), mats["tungsten_glow"]),
    ]:
        p.parent = pier_root
        p.matrix_parent_inverse = pier_root.matrix_world.inverted()

    # Pier edge pilings with dark wet tidal band, barnacles, rubber tires, bollards, mooring ropes & wet steps!
    for px in range(-72, 73, 18):
        add_cyl(col, f"PierPiling_{px}", (px, 84.2, -3.5), 1.25, 7.0, 12, mats["wet_pier"])
        add_cyl(col, f"PierTidal_{px}", (px, 84.2, -0.7), 1.32, 1.8, 12, mats["tidal_dark"])
        add_cyl(col, f"PierBarnacle_{px}", (px, 84.2, -0.15), 1.36, 0.55, 12, mats["barnacle"])
        add_cyl(col, f"DockTire_{px}", (px + 4.5, 85.15, -0.15), 0.78, 0.62, 14, mats["rubber"], rot=(math.pi / 2, 0, 0))
        add_cyl(col, f"Bollard_{px}", (px + 4.5, 83.2, 0.65), 0.42, 1.35, 10, mats["steel"])
        add_cyl(col, f"MoorRope_{px}", (px + 6.2, 87.6, -0.05), 0.09, 9.2, 8, mats["rope"], rot=(math.radians(82), 0, math.radians(-20)))
    for si in range(1, 6):
        add_box(col, f"PierWetStep_{si}", (-26, 84.0 + si * 1.15, -0.16 * si), (16, 1.5, 0.42), mats["wet_pier"], bevel_w=0.04)

    ferry1 = build_curved_star_ferry(col, "HK_StarFerry_DoubleDeck", (-14, 108, -0.35), mats, rot_z=0.06)
    build_curved_star_ferry(col, "HK_StarFerry_02", (58, 152, -0.35), mats, rot_z=math.pi - 0.08)
    # Kelvin V-wake ribbons slicing dark reflective Victoria Harbour behind Star Ferry 1
    for side in (-1, 1):
        for seg in range(1, 8):
            wx = -25 - seg * 4.2
            wy = 108 + side * (2.6 + seg * 1.45)
            add_box(col, f"FerryWake_{side}_{seg}", (wx, wy, -0.26), (4.6, 0.65 + seg * 0.14, 0.10), mats["foam"], rot=(0, 0, side * 0.34))

    # 3) Glass Mid-Levels Footbridge (Hero Asset #3, Y=-8 -> Z_roblox=+8, height=39.2..44.2 -> 38.5u clear!)
    bridge_root = bpy.data.objects.new("HK_GlassFootbridge_38u", None)
    bridge_root.location = (0, -8, 39.2)
    col.objects.link(bridge_root)
    for p in [
        add_box(col, "Bridge_Deck", (0, -8, 39.2), (84, 6.4, 1.2), mats["wet_pier"], bevel_w=0.1),
        add_box(col, "Bridge_Roof", (0, -8, 44.2), (84, 6.8, 0.85), mats["steel"], bevel_w=0.1),
        add_box(col, "Bridge_GlassN", (0, -4.9, 41.8), (82, 0.22, 3.8), mats["glass_bridge"]),
        add_box(col, "Bridge_GlassS", (0, -11.1, 41.8), (82, 0.22, 3.8), mats["glass_bridge"]),
        add_box(col, "Bridge_Light", (0, -8, 43.5), (78, 1.2, 0.32), mats["tungsten_glow"]),
    ]:
        p.parent = bridge_root
        p.matrix_parent_inverse = bridge_root.matrix_world.inverted()
    for bx in range(-36, 37, 12):
        pr = add_box(col, f"Bridge_Rib_{bx}", (bx, -8, 41.8), (0.45, 6.7, 5.2), mats["steel"])
        pr.parent = bridge_root
        pr.matrix_parent_inverse = bridge_root.matrix_world.inverted()

    # 4) Central High-Rises + Iconic Facet Landmark (Hero Asset #8) + Shopfront Podium Cluster (Hero Asset #4)
    facet_root = bpy.data.objects.new("HK_FacetTower_Landmark", None)
    facet_root.location = (58, 20, 0)
    col.objects.link(facet_root)
    for p in [
        add_box(col, "Facet_Shaft", (58, 20, 61), (34, 34, 122), mats["glass_tower"], bevel_w=0.35),
        add_box(col, "Facet_Crown", (58, 20, 134), (22, 22, 28), mats["glass_tower"], bevel_w=0.25),
        add_box(col, "Facet_Podium", (58, 20, 5.8), (36.5, 36.5, 11.6), mats["dry_sidewalk"], bevel_w=0.18),
        add_box(col, "Facet_Diag1", (40.7, 20, 61), (0.8, 1.1, 114), mats["cyan_core"], rot=(0.28, 0, 0)),
        add_box(col, "Facet_Diag2", (40.7, 20, 61), (0.8, 1.1, 114), mats["cyan_core"], rot=(-0.28, 0, 0)),
    ]:
        p.parent = facet_root
        p.matrix_parent_inverse = facet_root.matrix_world.inverted()

    # West Central IFC-style tower + Shopfront Podium & Signage Cluster (Hero Asset #4)
    shop_root = bpy.data.objects.new("HK_ShopfrontPodium_SignCluster", None)
    shop_root.location = (-58, 20, 0)
    col.objects.link(shop_root)
    for p in [
        add_box(col, "CentralW_Shaft", (-58, 20, 52), (34, 34, 104), mats["glass_tower"], bevel_w=0.3),
        add_box(col, "CentralW_StepCrown", (-58, 20, 115), (26, 26, 22), mats["glass_tower"], bevel_w=0.25),
        add_box(col, "CentralW_Podium", (-58, 20, 5.8), (36.4, 36.4, 11.6), mats["dry_sidewalk"], bevel_w=0.18),
        add_box(col, "Shop_TungstenBay", (-40.2, 20, 2.3), (0.4, 24.0, 3.8), mats["tungsten_glow"]),
        add_box(col, "Shop_Shutter1", (-40.0, 9.0, 2.1), (0.35, 5.2, 3.5), mats["shutter"]),
        add_box(col, "Shop_Shutter2", (-40.0, 31.0, 2.1), (0.35, 5.2, 3.5), mats["shutter"]),
        add_box(col, "Shop_Awning", (-38.5, 20, 4.6), (3.8, 30.0, 0.35), mats["awning_red"], rot=(0, 0.16, 0)),
        add_box(col, "Shop_ElecBox", (-40.0, 34.5, 2.4), (0.6, 1.0, 1.4), mats["steel"]),
        add_cyl(col, "Shop_DrainPipe", (-40.0, 4.0, 45.0), 0.18, 88.0, 8, mats["steel"]),
        add_box(col, "Shop_Sign1", (-36.6, 25.0, 11.5), (5.8, 0.65, 2.8), mats["amber_neon"], bevel_w=0.06),
        add_box(col, "Shop_Sign2", (-36.8, 14.0, 21.0), (5.2, 0.65, 2.6), mats["mint_neon"], bevel_w=0.06),
    ]:
        p.parent = shop_root
        p.matrix_parent_inverse = shop_root.matrix_world.inverted()

    # Additional dense Central skyscrapers framing the canyon
    extra_towers = [
        (-58, -36, 32, 36, 94, mats["plaster_a"], mats["crimson_neon"], 1),
        ( 58, -36, 32, 36, 98, mats["plaster_b"], mats["amber_neon"], -1),
        (-126, 48, 30, 30, 114, mats["glass_tower"], mats["amber_neon"], 1),
        (-134, -8, 28, 54, 86, mats["plaster_a"], mats["mint_neon"], 1),
    ]
    for i, (tx, ty, sx, sy, sz, tm, nm, face) in enumerate(extra_towers):
        add_box(col, f"Tower_{i}", (tx, ty, sz * 0.5), (sx, sy, sz), tm, bevel_w=0.25)
        fx = tx + face * (sx * 0.5 + 0.35)
        add_box(col, f"TowerShop_{i}", (fx, ty, 2.3), (0.45, sy * 0.68, 3.6), mats["tungsten_glow"])
        add_box(col, f"TowerAwning_{i}", (fx + face * 1.5, ty, 4.5), (3.4, sy * 0.82, 0.35), mats["awning_red"])
        add_box(col, f"TowerSign_{i}", (fx + face * 2.8, ty + 6, 12.5), (5.4, 0.6, 2.6), nm)
        # Clustered warm apartment windows
        for fl in range(1, 10):
            if (fl + i) % 3 != 0:
                add_box(col, f"TowerWin_{i}_{fl}", (fx, ty - sy * 0.25 + ((fl * 7) % 4) * 5.2, 10 + fl * 7.8), (0.35, 4.6, 2.2), mats["tungsten_soft"])

    # Bus Shelter on West Sidewalk (Frame 2 foreground detail)
    add_box(col, "BusShelter_Roof", (-34.2, 12, 3.6), (2.4, 9.6, 0.22), mats["steel"])
    add_box(col, "BusShelter_Glass", (-35.2, 12, 1.9), (0.16, 9.0, 3.2), mats["glass_bridge"])
    add_box(col, "BusShelter_AdBox", (-34.2, 7.2, 1.9), (0.35, 1.8, 3.1), mats["tungsten_glow"])

    # 5) Quarry Bay Monster Building Courtyard (Hero Asset #5 — East Side District, Artistic Relocation Tagged!)
    mb_root = bpy.data.objects.new("HK_MonsterCourtyard_Block", None)
    mb_root.location = (126, -12, 0)
    col.objects.link(mb_root)
    mb_parts = [
        add_box(col, "MB_WingN", (126,  14, 38), (38, 14, 76), mats["plaster_a"], bevel_w=0.2),
        add_box(col, "MB_WingS", (126, -38, 38), (38, 14, 76), mats["plaster_b"], bevel_w=0.2),
        add_box(col, "MB_WingE", (144, -12, 42), (14, 52, 84), mats["plaster_a"], bevel_w=0.2),
        add_box(col, "MB_CourtyardDeck", (121, -12, 0.16), (30, 42, 0.32), mats["wet_pier"]),
        add_cyl(col, "MB_DrainPipe1", (136.4,  6.4, 36), 0.24, 72, 8, mats["steel"]),
        add_cyl(col, "MB_DrainPipe2", (136.4, -30.4, 36), 0.24, 72, 8, mats["steel"]),
        add_box(col, "MB_Balcony", (135.8, -12, 11.4), (2.4, 14.0, 0.4), mats["dry_sidewalk"]),
    ]
    for fl in range(1, 11):
        fz = 5.5 + fl * 6.0
        # Stacked AC condensers, bamboo drying laundry racks & uneven warm clustered apartment lights!
        mb_parts.append(add_box(col, f"MB_ACN_{fl}", (116 + (fl % 3) * 6.0, 6.4, fz), (1.4, 0.9, 1.0), mats["shutter"]))
        mb_parts.append(add_box(col, f"MB_ACS_{fl}", (118 + ((fl + 1) % 3) * 6.0, -30.4, fz), (1.4, 0.9, 1.0), mats["shutter"]))
        if fl <= 7:
            mb_parts.append(add_cyl(col, f"MB_LaundryPole_{fl}", (119 + (fl % 2) * 5.0, 5.2, fz + 1.0), 0.08, 3.0, 6, mats["rope"], rot=(math.pi / 2, 0, 0)))
            mb_parts.append(add_box(col, f"MB_Cloth_{fl}", (119 + (fl % 2) * 5.0, 4.4, fz + 0.3), (0.9, 0.14, 1.25), mats["awning_red" if fl % 2 == 0 else "ivory"]))
        if fl % 3 != 0:
            mb_parts.append(add_box(col, f"MB_WinE_{fl}", (136.8, -26 + ((fl * 7) % 6) * 6.5, fz), (0.3, 4.2, 2.2), mats["tungsten_glow" if fl % 2 == 0 else "tungsten_soft"]))
            mb_parts.append(add_box(col, f"MB_WinN_{fl}", (114 + ((fl * 5) % 4) * 6.2, 6.7, fz), (4.2, 0.3, 2.2), mats["tungsten_soft"]))
    # Human-scale safe balcony observers (1.85u tall!)
    for hi in range(4):
        mb_parts.append(add_box(col, f"MB_HumanScale_{hi}", (135.4, -17 + hi * 3.0, 12.55), (0.65, 0.5, 1.85), mats["ivory"]))
    for p in mb_parts:
        p.parent = mb_root
        p.matrix_parent_inverse = mb_root.matrix_world.inverted()

    # 6) Street Vehicles (Hero Asset #6 Red Double-Decker Bus + Hero Asset #7 Crimson/Silver HK Taxi — LEFT-HAND DRIVE!)
    bus1 = build_double_decker_bus(col, "HK_DoubleDeckerBus_Red", (-18.5, 18, 0.16), mats, rot_z=math.pi)
    build_double_decker_bus(col, "HK_DoubleDeckerBus_02", (18.5, -26, 0.16), mats, rot_z=0.0)
    taxi1 = build_hk_taxi(col, "HK_UrbanTaxi_RedSilver", (-10.5, 34, 0.16), mats, rot_z=math.pi)
    build_hk_taxi(col, "HK_UrbanTaxi_02", (10.5, 14, 0.16), mats, rot_z=0.0)
    build_hk_taxi(col, "HK_UrbanTaxi_03", (10.5, -18, 0.16), mats, rot_z=0.0)

    # 7) Kowloon / TST Across Victoria Harbour (North Y = +340..+510) + Victoria Peak Hillside (South Y = -150..-220)
    add_box(col, "Kowloon_Quay", (0, 430, 2.0), (1100, 190, 8.0), mats["wet_pier"])
    add_box(col, "Kowloon_TSTClock", (-26, 346, 23), (10, 10, 46), mats["awning_red"])
    for ki, (kx, ky, kw, kh) in enumerate([(-230, 392, 52, 235), (-148, 378, 42, 128), (-84, 370, 46, 98),
                                            (32, 372, 48, 118), (106, 384, 44, 142), (182, 395, 50, 112)]):
        add_box(col, f"KowTower_{ki}", (kx, ky, kh * 0.5), (kw, 42, kh), mats["glass_tower"])
        add_box(col, f"KowGlow_{ki}", (kx, ky - 21.5, kh * 0.62), (kw * 0.8, 0.6, 3.0), mats["tungsten_soft" if ki % 2 == 0 else "cyan_core"])
    add_box(col, "VictoriaPeak_Ridge", (0, -172, 56), (440, 96, 116), mats["peak_hill"], bevel_w=8.0)
    add_box(col, "VictoriaPeak_Tower", (0, -162, 118), (38, 18, 10), mats["ivory"])
    add_box(col, "VictoriaPeak_Glow", (0, -152.5, 117), (32, 0.8, 2.4), mats["tungsten_glow"])

    # 8) Street Lamps + Local Warm Street Point Lights (for genuine wet asphalt reflections!)
    for lz in (-44, -18, 6, 30, 54):
        for sx in (-36.5, 36.5):
            add_cyl(col, f"Lamp_{sx}_{lz}", (sx, lz, 4.9), 0.22, 9.8, 8, mats["steel"])
            add_box(col, f"LampHead_{sx}_{lz}", (sx - math.copysign(0.9, sx), lz, 9.6), (1.4, 0.65, 0.32), mats["tungsten_glow"])
            ld = bpy.data.lights.new(f"StreetPt_{sx}_{lz}", type="POINT")
            ld.energy = 12000.0
            ld.color = (1.0, 0.80, 0.50)
            ld.shadow_soft_size = 1.6
            lo = bpy.data.objects.new(f"StreetPt_{sx}_{lz}", ld)
            lo.location = (sx - math.copysign(1.5, sx), lz, 8.8)
            col.objects.link(lo)

    # Export ALL 8 Shippable Original Hero Assets (32 GLBs = LOD0/LOD1/LOD2/COL!) BEFORE adding combat actors
    export_report = []
    for root_obj, aname in [
        (ferry1, "HK_StarFerry_DoubleDeck"),
        (pier_root, "HK_CentralPier7_Pavilion"),
        (bridge_root, "HK_GlassFootbridge_38u"),
        (shop_root, "HK_ShopfrontPodium_SignCluster"),
        (mb_root, "HK_MonsterCourtyard_Block"),
        (bus1, "HK_DoubleDeckerBus_Red"),
        (taxi1, "HK_UrbanTaxi_RedSilver"),
        (facet_root, "HK_FacetTower_Landmark"),
    ]:
        export_asset_lods(root_obj, aname, export_report)

    # Add Giant-Mech & Kaiju Scale Actors for the 4 HK2 Hero Cinema Shots
    titan = build_titan_silhouette(col, "HK_Titan_Scale27u", (-4, 52, 0.0), mats, yaw=math.pi)
    kaiju = build_kaiju_silhouette(col, "HK_Kaiju_Scale32u", (4, -22, 0.0), mats)

    # Key & Rim Lights + Camera
    key_d = bpy.data.lights.new("HK_KeyLight", type="SUN")
    key_o = bpy.data.objects.new("HK_KeyLight", key_d)
    col.objects.link(key_o)
    rim_d = bpy.data.lights.new("HK_RimLight", type="SUN")
    rim_o = bpy.data.objects.new("HK_RimLight", rim_d)
    col.objects.link(rim_o)

    cam_d = bpy.data.cameras.new("HK_MainCam")
    cam_d.clip_start = 0.2
    cam_d.clip_end = 5000.0
    cam = bpy.data.objects.new("HK_MainCam", cam_d)
    col.objects.link(cam)
    scene.camera = cam

    # Save master editable .blend BEFORE temporary Frame 4 destruction overlay
    configure_lighting(scene, "night_harbour")
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_OUT))

    # === RENDER 4 HERO FRAMES (HK2) ===
    frame_paths = []

    # Frame 1: Waterline Pier -> Mooring Ropes, Rubber Tires, Wet Steps -> Star Ferry V-wake -> 27u Titan -> Central & Peak
    titan.location = (-8, 58, 0.0)
    titan.rotation_euler = (0, 0, math.pi * 0.9)
    point_cam(cam, (-34, 96, 3.6), (-4, 52, 18.0), lens=26.0)
    f1 = RAW_FRAMES / "HK2_Frame1_PierFerry.png"
    scene.render.filepath = str(f1)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f1)

    # Frame 2: Mech-Shoulder Entering Rain-Wet Street -> Tungsten Shops, Neon Signs, Red Bus, Crimson Taxi, Glass Bridge -> Kaiju
    titan.location = (-8, 36, 0.0)
    titan.rotation_euler = (0, 0, math.pi)
    kaiju.location = (6, -32, 0.0)
    point_cam(cam, (-19, 54, 21.5), (4, -18, 15.5), lens=24.0)
    f2 = RAW_FRAMES / "HK2_Frame2_ShoulderStreet.png"
    scene.render.filepath = str(f2)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f2)

    # Frame 3: Low Monster Building Courtyard Looking Up -> Drying Laundry, Pipes, AC Units -> Titan Shoulder Skimming Roof!
    titan.location = (100, -10, 0.0)
    titan.rotation_euler = (0, 0, math.radians(-110))
    point_cam(cam, (130, -24, 3.8), (110, 2, 29.0), lens=20.0)
    f3 = RAW_FRAMES / "HK2_Frame3_MonsterCourtyard.png"
    scene.render.filepath = str(f3)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f3)

    # Frame 4: Post-Impact Building Podium Destruction -> Shattered Floor Glass, Tilted Sign, Clustered Blackout, Settling Dust, Rippling Wet Street + Skyline!
    titan.location = (12, 16, 0.0)
    titan.rotation_euler = (0, 0, math.radians(-65))
    kaiju.location = (36, 18, 0.0)
    # Add localized Frame 4 destruction visuals on HK_FacetTower_Landmark podium (floor 2 shattered glass + tilted sparking sign + settling rain dust)
    dest_objs = [
        add_box(col, "Dest_BlackoutFloor", (40.5, 20, 12.5), (0.8, 22.0, 6.5), mats["mech_dark"]),
        add_box(col, "Dest_TiltedSign", (37.2, 16, 11.2), (5.4, 0.6, 2.6), mats["amber_neon"], rot=(0.42, 0.18, -0.35)),
        add_box(col, "Dest_DustCloud1", (36.5, 19, 8.5), (12.0, 14.0, 9.5), mats["dust_rain"], bevel_w=3.2),
        add_box(col, "Dest_DustCloud2", (28.0, 22, 4.5), (9.5, 11.0, 6.0), mats["dust_rain"], bevel_w=2.4),
    ]
    for si in range(18):
        ang = si * 0.65
        dest_objs.append(add_box(
            col, f"Dest_GlassShard_{si}",
            (37.5 - (si % 6) * 1.4, 14 + (si % 5) * 2.8, 1.2 + (si % 4) * 2.6),
            (0.75, 0.18, 0.85), mats["broken_glass"], rot=(ang, ang * 0.7, ang * 0.4)
        ))
    for sp in range(10):
        dest_objs.append(add_box(
            col, f"Dest_Spark_{sp}",
            (36.8 - (sp % 3) * 0.6, 15.5 + (sp % 4) * 0.5, 9.2 - sp * 0.55),
            (0.24, 0.24, 0.55), mats["spark_orange"]
        ))
    point_cam(cam, (-14, 34, 12.5), (44, 16, 17.5), lens=24.0)
    f4 = RAW_FRAMES / "HK2_Frame4_PostImpactPodium.png"
    scene.render.filepath = str(f4)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f4)

    for do in dest_objs:
        bpy.data.objects.remove(do, do_unlink=True)

    # Stitch 2x2 HK2 4-Hero-Frames Showcase Board
    stitch_grid(frame_paths, 2, 2, RENDERS_DIR / "HK2_4HeroFrames_Board.png", 640, 360)

    # === RENDER HK3 3 LIGHTING PRESETS STRIP (night_harbour | evening | day) ===
    titan.location = (-8, 36, 0.0)
    titan.rotation_euler = (0, 0, math.pi)
    kaiju.location = (6, -32, 0.0)
    scene.render.resolution_x = 480
    scene.render.resolution_y = 270
    scene.cycles.samples = 20
    point_cam(cam, (-48, 118, 32.0), (4, 4, 24.0), lens=26.0)
    preset_paths = []
    for pname in ("night_harbour", "evening", "day"):
        configure_lighting(scene, pname)
        pp = RAW_FRAMES / f"HK3_Preset_{pname}.png"
        scene.render.filepath = str(pp)
        bpy.ops.render.render(write_still=True)
        preset_paths.append(pp)
    stitch_grid(preset_paths, 3, 1, RENDERS_DIR / "HK3_3LightingPresets_Strip.png", 480, 270)

    # Verify GLB round-trip for ALL 8 exported shippable assets!
    for rec in export_report:
        p0 = EXPORTS_DIR / f"{rec['asset']}_LOD0.glb"
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(p0))
        rt_objs = [o for o in bpy.data.objects if o.type == "MESH"]
        rt_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in rt_objs)
        rt_uvs = sum(1 for o in rt_objs if len(o.data.uv_layers) > 0)
        rec["roundtrip_ok"] = (rt_tris > 0 and rt_uvs > 0)
        rec["roundtrip_tris"] = rt_tris
        rec["roundtrip_uv_meshes"] = rt_uvs
        rec["roundtrip_materials"] = len(bpy.data.materials)

    EXPORT_REPORT.write_text(json.dumps({
        "blend": str(BLEND_OUT),
        "board_4frames": str(RENDERS_DIR / "HK2_4HeroFrames_Board.png"),
        "strip_3presets": str(RENDERS_DIR / "HK3_3LightingPresets_Strip.png"),
        "exports": export_report,
    }, indent=2), encoding="utf-8")
    print(f"HK2_HK5_BLENDER_DONE: {len(export_report)} assets x4 GLBs, allRT={all(r['roundtrip_ok'] for r in export_report)}")


if __name__ == "__main__":
    main()
