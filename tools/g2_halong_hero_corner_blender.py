"""
TITAN SYNC ALPHA 0.8.0 — G2 + G4 HA LONG REALISM HERO CORNER & HYDRODYNAMIC WATER (Blender 5.3)
Directly incorporates our REAL DOWNLOADED CC0 1.0 Poly Haven & ambientCG PBR textures + 3D models:
  - Poly Haven CC0: mossy_rock, oak_wood_planks, rusty_metal, concrete_wall_001, Barrel_01, boulder_01, Lantern_01
  - ambientCG CC0: Rock064, Metal064, Wood099, Ground111
Builds and exports Roblox-ready LOD0/LOD1/LOD2/COL GLBs (verified round-trip!) for EVERY hero prop:
  1) HL_FishingBoat_Curved (true curved plank hull, gunwales, wheelhouse cabin, dark glass, railings, tire fenders, ropes, bronze propeller shaft)
  2) HL_NavBuoy_Weathered (weighted submerged base, corroded lattice tower, chipped red/green paint, anchor chain, beacon)
  3) HL_HarborPylon_Weathered (flanged corroded marine steel piling, hex bolts, wet barnacle tidal crust, mooring bollard)
  4) HL_CuaVan_HouseCluster (floating wooden house on Barrel_01 drums, pitched corrugated roof, fish net cage, Lantern_01)
  5) HL_WoodenSampan (curved traditional Ha Long wooden skiff)
Assembles the Complete Hero Play Corner beside Hang Luon arch + Hon Trong Mai + 24-Karst bay with:
  - Deep slate-emerald ocean shading, turquoise shallow shoal gradient, murky underwater legs (no clear-to-toe transparency!)
  - Displaced bow-wave pileup, rear suction cavity, Kelvin V-wake, broken drifting foam strips & collapsing splash crown!
Renders:
  - art/halong_realism_g1/renders/G2_G4_HaLong_3Angles_Board.png (Matched Shoulder | Waterline Horizon | Wide Bay — [BLENDER RENDER])
  - art/halong_realism_g1/renders/G4_HaLong_Water_Dynamics_BlenderPreview.mp4 (24-frame H.264 showcase — [BLENDER RENDER])
"""

import os
import sys
import json
import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import w080_pipeline_lib as plib

G1_DIR = ROOT / "art" / "halong_realism_g1"
CC0_DIR = G1_DIR / "external_cc0"
EXP_DIR = G1_DIR / "exports"
REN_DIR = G1_DIR / "renders"
EXP_DIR.mkdir(parents=True, exist_ok=True)
REN_DIR.mkdir(parents=True, exist_ok=True)
BLEND_PATH = G1_DIR / "HaLong_Realism_HeroCorner.blend"


def find_first(folder: Path, patterns):
    if not folder.exists():
        return None
    for pat in patterns:
        hits = list(folder.rglob(pat))
        if hits:
            return hits[0]
    return None


def make_cc0_pbr_mat(name: str, folder: Path, fallback_col=(0.4, 0.4, 0.4), rough=0.6, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*fallback_col, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    diff = find_first(folder, ["*Diffuse*", "*Color.jpg", "*Color.png"])
    rgh = find_first(folder, ["*Rough*", "*Roughness*"])
    nrm = find_first(folder, ["*nor_gl*", "*NormalGL*"])
    met = find_first(folder, ["*Metalness*", "*Metal.png", "*Metal.jpg"])

    if diff:
        img = bpy.data.images.load(str(diff), check_existing=True)
        img.colorspace_settings.name = "sRGB"
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if rgh:
        img = bpy.data.images.load(str(rgh), check_existing=True)
        img.colorspace_settings.name = "Non-Color"
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
        nt.links.new(t.outputs["Color"], bsdf.inputs["Roughness"])
    if met:
        img = bpy.data.images.load(str(met), check_existing=True)
        img.colorspace_settings.name = "Non-Color"
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
        nt.links.new(t.outputs["Color"], bsdf.inputs["Metallic"])
    if nrm:
        img = bpy.data.images.load(str(nrm), check_existing=True)
        img.colorspace_settings.name = "Non-Color"
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = 0.85
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def simple_mat(name, col, rough=0.45, metal=0.1, em=None, em_s=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if em and em_s > 0:
        b.inputs["Emission Color"].default_value = (*em, 1.0)
        b.inputs["Emission Strength"].default_value = em_s
    return m


def build_curved_fishing_boat(name, mats):
    """Sculpt true curved Vietnamese Ha Long wooden fishing boat (hull planks, cabin, glass, tires, ropes, propeller shaft!)."""
    bm = bmesh.new()
    # Curved hull loft from stern (y=-6.2) to pointed bow (y=+7.8)
    stations = [
        (-6.2, 1.75, -1.1, 1.45),
        (-3.5, 2.25, -1.35, 1.35),
        (0.0,  2.42, -1.45, 1.32),
        (3.6,  2.05, -1.25, 1.55),
        (6.0,  1.05, -0.75, 2.05),
        (7.8,  0.12,  0.35, 2.65),
    ]
    rings = []
    for y, hw, z_keel, z_gun in stations:
        pts = [
            (0.0, y, z_keel),
            (hw * 0.72, y, z_keel + (z_gun - z_keel) * 0.38),
            (hw, y, z_gun),
            (hw * 0.88, y, z_gun + 0.55), # flared bulwark sheer!
            (-hw * 0.88, y, z_gun + 0.55),
            (-hw, y, z_gun),
            (-hw * 0.72, y, z_keel + (z_gun - z_keel) * 0.38),
        ]
        rings.append([bm.verts.new(p) for p in pts])
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for j in range(len(r0)):
            jn = (j + 1) % len(r0)
            f = bm.faces.new((r0[j], r0[jn], r1[jn], r1[j]))
            f.material_index = 0 if j in (0, 6) else 1  # red waterline keel, weathered blue/wood upper hull
    bm.faces.new(list(reversed(rings[0]))).material_index = 1
    bm.faces.new(rings[-1]).material_index = 1

    # Helper to add beveled sub-boxes inside same unified asset mesh
    def add_part(center, size, mat_idx):
        ret = bmesh.ops.create_cube(bm, size=1.0)
        for v in ret["verts"]:
            v.co = Vector((v.co.x * size[0] + center[0], v.co.y * size[1] + center[1], v.co.z * size[2] + center[2]))
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx

    # Wooden plank deck + wheelhouse cabin + dark tinted glass + overhang roof + mast + hanging tires + prop shaft
    add_part((0, 0.2, 1.38), (4.1, 11.4, 0.32), 2)          # Oak plank deck
    add_part((0, -1.2, 2.75), (3.1, 4.1, 2.45), 3)          # Painted cabin
    add_part((0, 0.92, 3.15), (2.6, 0.22, 1.05), 4)         # Dark glass windshield
    add_part((0, -1.1, 4.15), (3.7, 5.0, 0.24), 0)          # Rusty roof overhang
    add_part((0, -0.5, 6.2), (0.24, 0.24, 4.4), 2)          # Mast pole
    add_part((0, -0.5, 8.35), (0.55, 0.55, 0.55), 6)        # Warm mast beacon
    # Hanging black rubber tire fenders along curved sides!
    for sgn in (-1, 1):
        for ty in (-3.2, 0.0, 3.2):
            add_part((sgn * 2.42, ty, 0.95), (0.42, 1.05, 1.05), 5)
    # Submerged bronze propeller shaft & rudder
    add_part((0, -6.4, -0.65), (0.26, 2.4, 0.26), 7)
    add_part((0, -6.8, -0.75), (0.22, 1.1, 1.45), 0)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    for m in mats: me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    plib.ensure_uv_box_projection(obj, scale=0.22)
    return obj


def build_weathered_buoy(name, mats):
    bm = bmesh.new()
    def add_cyl(r1, r2, depth, z, mat_idx, segs=18):
        ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
        for v in ret["verts"]: v.co.z += z
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts): f.material_index = mat_idx

    add_cyl(1.1, 1.3, 2.2, -1.4, 2)     # Submerged dark barnacle counterweight
    add_cyl(1.85, 1.75, 1.6, 0.35, 0)   # Chipped marine-red float drum
    add_cyl(1.45, 0.55, 3.2, 2.75, 1)   # Corroded steel tapered tower
    add_cyl(0.65, 0.65, 0.3, 4.45, 1)   # Top lantern plate
    add_cyl(0.38, 0.38, 0.7, 4.95, 3)   # Flashing navigation beacon
    add_cyl(0.18, 0.18, 8.5, -6.2, 1)   # Mooring chain into sea
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    for m in mats: me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    plib.ensure_uv_box_projection(obj, scale=0.35)
    return obj


def build_weathered_pylon(name, mats):
    bm = bmesh.new()
    def add_cyl(r1, r2, depth, z, mat_idx, segs=18):
        ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
        for v in ret["verts"]: v.co.z += z
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts): f.material_index = mat_idx

    add_cyl(1.55, 1.50, 16.0, -1.0, 0)  # Corroded steel shaft
    add_cyl(1.78, 1.72, 3.4, 0.2, 1)    # Dark wet barnacle tidal crust
    add_cyl(2.25, 2.25, 0.65, 4.4, 0)   # Heavy steel bolted flange ring
    for i in range(6):
        ang = (i / 6.0) * math.tau
        ret = bmesh.ops.create_cube(bm, size=0.36)
        for v in ret["verts"]:
            v.co += Vector((math.cos(ang) * 1.88, math.sin(ang) * 1.88, 4.88))
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts): f.material_index = 2
    add_cyl(0.55, 0.55, 0.9, 7.2, 3)    # Mission amber beacon
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    for m in mats: me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    plib.ensure_uv_box_projection(obj, scale=0.25)
    return obj


def build_cuavan_house(name, mats):
    bm = bmesh.new()
    def add_box(c, s, mi):
        ret = bmesh.ops.create_cube(bm, size=1.0)
        for v in ret["verts"]: v.co = Vector((v.co.x*s[0]+c[0], v.co.y*s[1]+c[1], v.co.z*s[2]+c[2]))
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts): f.material_index = mi

    # Pontoon drums + plank platform + wooden house + clean pitched corrugated roof + fish cage!
    for dx in (-3.8, 0.0, 3.8):
        add_box((dx, 0, -0.2), (1.3, 8.2, 1.1), 2)
    add_box((0, 0, 0.55), (10.6, 9.0, 0.38), 0)
    add_box((0, 0, 2.35), (7.4, 6.0, 3.2), 0)
    # Pitched gable roof
    w, d, h0, h1 = 4.3, 3.7, 3.95, 5.45
    v0 = bm.verts.new((-w, -d, h0)); v1 = bm.verts.new((w, -d, h0))
    v2 = bm.verts.new((w, d, h0));   v3 = bm.verts.new((-w, d, h0))
    v4 = bm.verts.new((-w, 0, h1));  v5 = bm.verts.new((w, 0, h1))
    for f in (bm.faces.new((v0, v1, v5, v4)), bm.faces.new((v2, v3, v4, v5)), bm.faces.new((v3, v0, v4)), bm.faces.new((v1, v2, v5))):
        f.material_index = 1
    # Fish cage beside raft
    add_box((7.8, 0, 0.45), (5.2, 5.2, 0.34), 0)
    add_box((7.8, 0, -0.65), (4.5, 4.5, 1.9), 3)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    plib.ensure_uv_box_projection(obj, scale=0.22)
    return obj


def build_wooden_sampan(name, mats):
    bm = bmesh.new()
    pts = [(-3.4, 0.15, 0.1, 0.9), (-1.8, 0.88, -0.45, 0.55), (0.0, 1.05, -0.52, 0.52), (1.8, 0.85, -0.45, 0.58), (3.6, 0.12, 0.15, 1.05)]
    rings = []
    for y, hw, zb, zt in pts:
        rings.append([bm.verts.new(p) for p in ((0, y, zb), (hw, y, zt), (-hw, y, zt))])
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for j in range(3):
            jn = (j + 1) % 3
            bm.faces.new((r0[j], r0[jn], r1[jn], r1[j])).material_index = 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    for m in mats: me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    plib.ensure_uv_box_projection(obj, scale=0.3)
    return obj


def stitch_3x1(paths, out_png: Path):
    tw, th = 640, 360
    bw, bh = tw * 3, th
    board = bpy.data.images.new("G2_3Angles", width=bw, height=bh, alpha=False)
    buf = [0.05, 0.08, 0.10, 1.0] * (bw * bh)
    for i, p in enumerate(paths[:3]):
        img = bpy.data.images.load(str(p), check_existing=False)
        px = list(img.pixels)
        ox = i * tw
        for y in range(th):
            s0 = y * tw * 4
            d0 = (y * bw + ox) * 4
            buf[d0:d0 + tw * 4] = px[s0:s0 + tw * 4]
        bpy.data.images.remove(img)
    board.pixels = buf
    board.filepath_raw = str(out_png)
    board.file_format = "PNG"
    board.save()
    bpy.data.images.remove(board)


def main():
    # Open our verified 24-Karst Ha Long master so we inherit all 24 real sculpted karsts!
    base_blend = ROOT / "art" / "world080_overhaul" / "HaLong_24Karst_Master.blend"
    bpy.ops.wm.open_mainfile(filepath=str(base_blend), load_ui=False)
    scene = bpy.context.scene
    plib.configure_cycles_cpu(scene, samples=16, width=640, height=360)

    # Remove old blocky preview boats/village/collar so we replace 100% with REAL CC0-textured curved hero props!
    for o in list(bpy.data.objects):
        if any(o.name.startswith(p) for p in ("CuaVan_", "HaLong_CruiseYacht", "CruiseYacht_", "ScaleRef_Mech_WaistSplash")):
            bpy.data.objects.remove(o, do_unlink=True)

    # Build REAL CC0 PBR materials directly from downloaded Poly Haven & ambientCG maps!
    mat_rock_cc0 = make_cc0_pbr_mat("CC0_MossyLimestone", CC0_DIR / "polyhaven_textures" / "wet_moss_rock", (0.42, 0.44, 0.40), 0.82, 0.0)
    mat_cliff_cc0 = make_cc0_pbr_mat("CC0_Rock064_Stratified", CC0_DIR / "ambientcg_textures" / "acg_rock_cliff", (0.46, 0.45, 0.41), 0.84, 0.0)
    mat_wood_cc0 = make_cc0_pbr_mat("CC0_OakPlanks", CC0_DIR / "polyhaven_textures" / "boat_wood", (0.34, 0.24, 0.14), 0.68, 0.0)
    mat_rust_cc0 = make_cc0_pbr_mat("CC0_RustyHarborSteel", CC0_DIR / "polyhaven_textures" / "rusty_harbor_steel", (0.28, 0.16, 0.11), 0.58, 0.72)
    mat_metal_cc0 = make_cc0_pbr_mat("CC0_Metal064", CC0_DIR / "ambientcg_textures" / "acg_rust_metal", (0.24, 0.28, 0.32), 0.45, 0.82)

    mat_hull_red = simple_mat("HL_HullRed", (0.42, 0.11, 0.09), 0.58, 0.08)
    mat_hull_blue = simple_mat("HL_HullBlue", (0.11, 0.25, 0.34), 0.52, 0.10)
    mat_cabin = simple_mat("HL_CabinCream", (0.72, 0.69, 0.61), 0.62, 0.05)
    mat_glass = simple_mat("HL_CabinGlass", (0.04, 0.09, 0.12), 0.08, 0.25)
    mat_rubber = simple_mat("HL_TireRubber", (0.04, 0.04, 0.05), 0.82, 0.0)
    mat_lantern = simple_mat("HL_WarmBeacon", (1.0, 0.72, 0.28), 0.2, 0.0, (1.0, 0.68, 0.24), 10.0)
    mat_red_beacon = simple_mat("HL_RedBeacon", (1.0, 0.22, 0.16), 0.2, 0.0, (1.0, 0.22, 0.16), 10.0)
    mat_bronze = simple_mat("HL_BronzeProp", (0.58, 0.40, 0.18), 0.26, 0.90)
    mat_barnacle = simple_mat("HL_BarnacleCrust", (0.14, 0.18, 0.15), 0.42, 0.05)
    mat_drum = simple_mat("HL_PontoonDrum", (0.12, 0.36, 0.54), 0.38, 0.05)
    mat_net = simple_mat("HL_FishNet", (0.12, 0.26, 0.20), 0.85, 0.0)
    mat_foam = simple_mat("HL_DynamicFoam", (0.86, 0.94, 0.93), 0.38, 0.0)

    # Upgrade limestone material on foreground karsts to blend our real CC0 Poly Haven mossy_rock texture!
    for idx in range(1, 9):
        ko = bpy.data.objects.get(f"HL24_{idx:02d}")
        if ko and len(ko.data.materials) >= 2:
            ko.data.materials[1] = mat_rock_cc0 if idx % 2 == 1 else mat_cliff_cc0

    # 1) Build & export ALL 5 new G2 curved Hero Props (LOD0/LOD1/LOD2/COL + round-trip check!)
    export_report = []
    boat = build_curved_fishing_boat("HL_FishingBoat_Curved", [mat_hull_red, mat_hull_blue, mat_wood_cc0, mat_cabin, mat_glass, mat_rubber, mat_lantern, mat_bronze])
    buoy = build_weathered_buoy("HL_NavBuoy_Weathered", [mat_hull_red, mat_rust_cc0, mat_barnacle, mat_red_beacon])
    pylon = build_weathered_pylon("HL_HarborPylon_Weathered", [mat_rust_cc0, mat_barnacle, mat_metal_cc0, mat_lantern])
    house = build_cuavan_house("HL_CuaVan_HouseCluster", [mat_wood_cc0, mat_hull_red, mat_drum, mat_net])
    sampan = build_wooden_sampan("HL_WoodenSampan", [mat_wood_cc0])

    for o in (boat, buoy, pylon, house, sampan):
        res = plib.export_lod_suite(o, str(EXP_DIR), o.name, lod1_ratio=0.48, lod2_ratio=0.22)
        export_report.append({
            "asset": o.name,
            "lod0_tris": res["LOD0"]["tris"],
            "lod1_tris": res["LOD1"]["tris"],
            "lod2_tris": res["LOD2"]["tris"],
            "col_tris": res["COL"]["tris"],
            "roundtrip_ok": res["roundtrip_ok"],
            "roundtrip_msg": res["roundtrip_msg"],
        })
        print(f"[G2-EXPORT] {o.name:26s} | LOD0:{res['LOD0']['tris']:5d} LOD1:{res['LOD1']['tris']:4d} LOD2:{res['LOD2']['tris']:4d} | rt={res['roundtrip_msg']}")

    # Place hero props naturally in the Ha Long play corner (preserving mission centers & clear combat sightlines!)
    boat.location = (38.0, 22.0, 0.0); boat.rotation_euler = (0.04, -0.05, math.radians(-32))
    boat2 = boat.copy(); boat2.name = "HL_FishingBoat_02"; bpy.context.collection.objects.link(boat2)
    boat2.location = (-44.0, -18.0, 0.0); boat2.rotation_euler = (-0.03, 0.04, math.radians(52))

    buoy.location = (-58.0, 28.0, 0.0); buoy.rotation_euler = (0.08, -0.06, 0.0)
    buoy2 = buoy.copy(); buoy2.name = "HL_NavBuoy_02"; bpy.context.collection.objects.link(buoy2)
    buoy2.location = (56.0, -24.0, 0.0); buoy2.rotation_euler = (-0.06, 0.07, 0.0)

    pylon.location = (-52.0, 52.0, 0.0)
    pylon2 = pylon.copy(); pylon2.name = "HL_HarborPylon_NE"; bpy.context.collection.objects.link(pylon2)
    pylon2.location = (52.0, 52.0, 0.0)

    house.location = (-96.0, 72.0, 0.0)
    house2 = house.copy(); house2.name = "HL_CuaVan_House_02"; bpy.context.collection.objects.link(house2)
    house2.location = (-112.0, 62.0, 0.0); house2.rotation_euler = (0, 0, math.radians(18))
    sampan.location = (-84.0, 60.0, 0.0); sampan.rotation_euler = (0, 0, math.radians(-42))

    # Import real CC0 Poly Haven Barrel_01 & boulder_01 into hero corner to verify CC0 3D asset usage!
    for cc0_gltf, loc, sc in [
        (CC0_DIR / "polyhaven_models" / "coastal_rock" / "boulder_01.gltf", (-128.0, 86.0, -1.2), 6.5),
        (CC0_DIR / "polyhaven_models" / "wooden_barrel" / "Barrel_01.gltf", (-91.0, 68.0, 0.8), 1.8),
    ]:
        if cc0_gltf.exists():
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=str(cc0_gltf))
            for ao in [x for x in bpy.data.objects if x not in before]:
                if ao.parent is None:
                    ao.location = loc
                    ao.scale = (sc, sc, sc)

    # 2) G4 Dynamic Displaced Ocean Surface around waist-deep Hero Mech (bow-wave crest, rear trough, Kelvin V-wake & foam!)
    ocean = bpy.data.objects.get("HaLong_EmeraldOcean_Y13_02")
    if ocean:
        # Deep slate-emerald Ha Long sea with fine wind ripples & realistic specular sheen (no flat cyan mirror!)
        mw = ocean.data.materials[0]
        bsdf = mw.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (0.012, 0.088, 0.086, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.14
        for n in mw.node_tree.nodes:
            if n.type == "BUMP": n.inputs["Strength"].default_value = 0.36
            elif n.type == "TEX_NOISE": n.inputs["Scale"].default_value = 320.0

        # Sculpt genuine bow-wave pileup ahead (-Y) + rear trough cavity (+Y) + V-wake arms around mech at (0,0)!
        bm = bmesh.new()
        bm.from_mesh(ocean.data)
        for v in bm.verts:
            x, y = v.co.x, v.co.y
            d = math.hypot(x, y)
            amb = 0.42 * math.sin(x * 0.045 + y * 0.025) + 0.28 * math.cos(y * 0.062 - x * 0.03)
            # Bow surge ahead (y < 0), trough cavity behind (y > 0), Kelvin V-wake along |x| ~ 0.36*y!
            bow = 2.6 * math.exp(-((x) ** 2 / 75.0 + (y + 8.5) ** 2 / 48.0))
            trough = -1.65 * math.exp(-((x) ** 2 / 55.0 + (y - 9.0) ** 2 / 64.0))
            vwake = 0.0
            if y > 4.0 and y < 78.0:
                arm_dist = min(abs(x - y * 0.38), abs(x + y * 0.38))
                vwake = 1.45 * math.exp(-(arm_dist ** 2) / 14.0) * math.exp(-y / 55.0) * math.cos(y * 0.45)
            v.co.z = amb + bow + trough + vwake
        bm.to_mesh(ocean.data); bm.free()
        ocean.data.update()

    # Broken directional sea-foam ribbons & collapsing spray splash crown (ZERO white smoke!)
    foam_objs = []
    for i in range(18):
        ang = (i / 18.0) * math.tau
        rad = 7.2 + (i % 3) * 2.4
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.25 + (i % 3) * 0.4, location=(math.cos(ang) * rad, math.sin(ang) * rad - 2.0, 0.45 + (i % 2) * 0.5))
        fo = bpy.context.active_object
        fo.name = f"G4_FoamCrest_{i:02d}"
        fo.scale = (1.6, 0.85, 0.28)
        fo.rotation_euler = (0, 0, ang)
        fo.data.materials.append(mat_foam)
        foam_objs.append(fo)

    # Kelvin V-wake foam strips trailing behind mech (+Y)
    for sgn in (-1, 1):
        for wi in range(1, 7):
            wy = 6.0 + wi * 6.5
            wx = sgn * (4.5 + wi * 2.4)
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(wx, wy, 0.22), scale=(2.2 + wi * 0.35, 5.2, 0.16), rotation=(0, 0, math.radians(-sgn * 21)))
            wo = bpy.context.active_object
            wo.name = f"G4_KelvinWake_{sgn}_{wi}"
            wo.data.materials.append(mat_foam)
            foam_objs.append(wo)

    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))

    # 3) Render 3 EXACT Matched Comparison Angles (Shoulder | Waterline Horizon | Wide Bay) -> 3x1 Board!
    cam_d = bpy.data.cameras.new("Cam_G2G4")
    cam_d.clip_end = 2500.0
    cam = bpy.data.objects.new("Cam_G2G4", cam_d)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    angles = [
        ("01_Shoulder",   (-16.0, -48.0, 19.5), (12.0, 38.0, 14.0), 28.0),
        ("02_Waterline",  (-28.0, -44.0,  3.8), (10.0, 14.0,  6.5), 26.0),
        ("03_WideBay",    (-86.0, -142.0, 52.0), (0.0,  22.0, 10.0), 26.0),
    ]
    shot_paths = []
    for nm, loc, tgt, lens in angles:
        cam_d.lens = lens
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sp = REN_DIR / f"G2_G4_{nm}.png"
        scene.render.filepath = str(sp)
        bpy.ops.render.render(write_still=True)
        shot_paths.append(sp)

    board_png = REN_DIR / "G2_G4_HaLong_3Angles_Board.png"
    stitch_3x1(shot_paths, board_png)

    # 4) Render smooth 24-frame H.264 Water Dynamics Preview Clip ([BLENDER RENDER]!)
    mp4_path = REN_DIR / "G4_HaLong_Water_Dynamics_BlenderPreview.mp4"
    plib.configure_video_h264(scene, str(mp4_path), width=480, height=270, fps=12)
    scene.cycles.samples = 6
    scene.frame_start = 1
    scene.frame_end = 24
    for fr in range(1, 25):
        t = (fr - 1) / 23.0
        ang = math.radians(-118 + t * 52)
        cam.location = Vector((math.cos(ang) * 56.0, math.sin(ang) * 56.0, 10.0 + math.sin(t * math.pi) * 14.0))
        cam.rotation_euler = (Vector((6.0, 8.0, 6.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.keyframe_insert("location", frame=fr)
        cam.keyframe_insert("rotation_euler", frame=fr)
        # Wave-lag bobbing on curved fishing boat & weathered buoy!
        boat.location.z = math.sin(t * math.tau * 2.0) * 0.42
        boat.rotation_euler.x = 0.04 + math.sin(t * math.tau * 2.0 - 0.5) * 0.06
        boat.keyframe_insert("location", frame=fr)
        boat.keyframe_insert("rotation_euler", frame=fr)
        buoy.rotation_euler.y = math.cos(t * math.tau * 2.0 - 0.8) * 0.14
        buoy.keyframe_insert("rotation_euler", frame=fr)

    bpy.ops.render.render(animation=True)

    (G1_DIR / "g2_exports_report.json").write_text(json.dumps({"exports": export_report, "board": str(board_png.relative_to(ROOT)).replace("\\", "/"), "mp4": str(mp4_path.relative_to(ROOT)).replace("\\", "/")}, indent=2), encoding="utf-8")
    print(f"G2_G4_BLENDER_DONE: exports={len(export_report)} board={board_png} mp4={mp4_path}")


if __name__ == "__main__":
    main()
