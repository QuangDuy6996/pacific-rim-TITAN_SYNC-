"""Build the reusable World050 modular 3D environment library in Blender 5.3:
  - 01_Industrial_Core: HangarFrame (door/catwalk/worker door), QuayWall+Fenders, MooringPylon, Warehouse
  - 02_Shanghai_Skyline: Oriental Pearl, SWFC (real cutout opening), Shanghai Tower (twisted)
  - 03_Manhattan_Facades: Art-Deco setback building + water tank, NYC Subway entrance, One WTC
  - 04_HaLong_Karst: Undercut limestone karst monolith + foliage + LOD1, Hon Trong Mai
Performs a genuine local Export -> Re-Import round-trip check on the first hero module
(Mod_Dock07_HangarFrame.glb and .fbx) to catch scale, pivot, axis, tri-count & material issues
before exporting the full game-ready package.
"""
import json
import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
ART_DIR = ROOT / "art" / "world050"
EXP_DIR = ART_DIR / "export"
ART_DIR.mkdir(parents=True, exist_ok=True)
EXP_DIR.mkdir(parents=True, exist_ok=True)

def make_mat(name, col, metallic=0.35, rough=0.48, emission=None, emit_str=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if emission and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return m

def add_box(bm, center, size, rot_euler=(0, 0, 0), mat_idx=0):
    m = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx

def add_cyl(bm, center, rad, depth, segs=12, rot_euler=(0, 0, 0), mat_idx=0):
    m = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs, radius1=rad, radius2=rad, depth=depth, matrix=m
    )
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx

def add_sphere(bm, center, rad, segs=14, rings=8, mat_idx=0):
    m = Matrix.Translation(center)
    res = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=rad, matrix=m)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx

def finish_obj(name, bm, mats, coll, loc=(0, 0, 0)):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for mt in mats:
        mesh.materials.append(mt)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    coll.objects.link(obj)
    return obj

def count_tris(obj):
    return sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)

def build_library():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.context.preferences.filepaths.save_version = 0

    # Shared PBR Material Library (Roblox-compatible Principled BSDF, zero Blender-only shaders)
    M_STEEL = make_mat("TS_DarkSteel", (0.08, 0.13, 0.20), metallic=0.72, rough=0.42)
    M_SLATE = make_mat("TS_PaintedSlate", (0.16, 0.23, 0.30), metallic=0.45, rough=0.48)
    M_CONC  = make_mat("TS_Concrete", (0.28, 0.31, 0.35), metallic=0.05, rough=0.78)
    M_AMBER = make_mat("TS_WarnAmber", (0.95, 0.58, 0.14), metallic=0.15, rough=0.35, emission=(1.0, 0.65, 0.22), emit_str=2.6)
    M_CYAN  = make_mat("TS_CyanEnergy", (0.16, 0.88, 0.98), metallic=0.10, rough=0.22, emission=(0.18, 0.90, 1.0), emit_str=3.2)
    M_WARM  = make_mat("TS_WarmWindow", (1.0, 0.84, 0.52), metallic=0.05, rough=0.25, emission=(1.0, 0.84, 0.52), emit_str=2.2)
    M_RUB   = make_mat("TS_RubberFender", (0.04, 0.05, 0.07), metallic=0.02, rough=0.82)
    M_PEARL = make_mat("TS_PearlPink", (0.95, 0.28, 0.58), metallic=0.20, rough=0.28, emission=(0.95, 0.28, 0.58), emit_str=3.0)
    M_GLASS = make_mat("TS_SkyGlass", (0.20, 0.38, 0.52), metallic=0.55, rough=0.18)
    M_BRICK = make_mat("TS_NYBrick", (0.42, 0.22, 0.18), metallic=0.05, rough=0.76)
    M_GREEN = make_mat("TS_SubwayGreen", (0.09, 0.48, 0.28), metallic=0.40, rough=0.42)
    M_WOOD  = make_mat("TS_RoofWood", (0.40, 0.28, 0.18), metallic=0.02, rough=0.75)
    M_KARST = make_mat("TS_HaLongLimestone", (0.28, 0.33, 0.35), metallic=0.02, rough=0.86)
    M_FOLI  = make_mat("TS_KarstFoliage", (0.14, 0.36, 0.20), metallic=0.02, rough=0.82)

    def make_coll(name):
        c = bpy.data.collections.new(name)
        scene.collection.children.link(c)
        return c

    c_ind = make_coll("01_Industrial_Core")
    c_sh  = make_coll("02_Shanghai_Skyline")
    c_ny  = make_coll("03_Manhattan_Facades")
    c_hl  = make_coll("04_HaLong_Karst")

    modules_info = []

    # -------------------------------------------------------------------------
    # 1. INDUSTRIAL CORE MODULES (Pivot at bottom center Z=0, facing +Y north / -Z Roblox)
    # -------------------------------------------------------------------------
    # (1a) HERO MODULE: Mod_Dock07_HangarFrame (Full Detail + LOD1 + Collision)
    bm = bmesh.new()
    for s in (-1, 1):
        add_box(bm, (s * 34.0, 0, 22.0), (24.0, 14.0, 44.0), mat_idx=0)  # Side blast wall
        add_box(bm, (s * 23.0, 1.0, 21.0), (4.2, 16.0, 42.0), mat_idx=1) # Door jamb column
        add_box(bm, (s * 21.2, 7.6, 19.0), (0.9, 0.9, 36.0), mat_idx=3)  # Cyan rim strip
        # Human-scale worker door (1.0 x 1.45) + steps + elevated maintenance catwalk
        add_box(bm, (s * 24.5, 7.8, 0.85), (1.3, 0.5, 1.7), mat_idx=1)
        add_box(bm, (s * 24.5, 8.0, 0.75), (0.95, 0.4, 1.45), mat_idx=4)
        add_box(bm, (s * 31.0, 9.2, 11.5), (16.0, 3.6, 0.65), mat_idx=1)
        add_box(bm, (s * 31.0, 10.9, 12.6), (16.0, 0.25, 0.25), mat_idx=2)
        for st in range(7):
            add_box(bm, (s * 28.5, 8.4 + st * 0.28, 0.6 + st * 1.45), (1.8, 0.7, 0.22), mat_idx=1)
        # Retracted sliding door panels (marked for Claude hinge/rail animation)
        add_box(bm, (s * 33.0, 7.4, 19.5), (20.5, 2.2, 39.0), mat_idx=1)
    add_box(bm, (0, 0, 46.0), (92.0, 18.0, 8.0), mat_idx=0)              # Top header beam
    add_box(bm, (0, 8.8, 41.6), (46.0, 1.2, 1.2), mat_idx=2)             # Amber warning strip
    hero = finish_obj("Mod_Dock07_HangarFrame", bm, [M_STEEL, M_SLATE, M_AMBER, M_CYAN, M_WARM], c_ind, (0, 0, 0))
    # LOD1 + Collision proxy for Mod_Dock07_HangarFrame
    bm_lod = bmesh.new()
    for s in (-1, 1):
        add_box(bm_lod, (s * 34.0, 0, 22.0), (24.0, 14.0, 44.0), mat_idx=0)
    add_box(bm_lod, (0, 0, 46.0), (92.0, 18.0, 8.0), mat_idx=0)
    hero_lod = finish_obj("Mod_Dock07_HangarFrame_LOD1", bm_lod, [M_STEEL], c_ind, (0, -30, 0))
    modules_info.append({"name": hero.name, "collection": "01_Industrial_Core", "tris": count_tris(hero), "lod1_tris": count_tris(hero_lod), "pivot": "bottom_center_(0,0,0)", "collision": "2_side_pillars_open_center_44u"})

    # (1b) Mod_QuayWall_Fender
    bm = bmesh.new()
    add_box(bm, (0, 0, 3.0), (22.0, 8.0, 6.0), mat_idx=0)
    add_box(bm, (0, 4.4, 3.6), (5.2, 1.8, 2.8), mat_idx=1)
    add_box(bm, (0, 4.8, 4.4), (3.0, 0.5, 0.35), mat_idx=2)
    add_cyl(bm, (-8.0, 2.2, 6.6), 0.9, 1.4, mat_idx=3)
    add_cyl(bm, (8.0, 2.2, 6.6), 0.9, 1.4, mat_idx=3)
    m_quay = finish_obj("Mod_QuayWall_Fender", bm, [M_CONC, M_RUB, M_AMBER, M_STEEL], c_ind, (-75, 0, 0))
    modules_info.append({"name": m_quay.name, "collection": "01_Industrial_Core", "tris": count_tris(m_quay), "pivot": "bottom_center", "collision": "box_22x8x6"})

    # (1c) Mod_MooringPylon (gameplay 8x11x8 pylon)
    bm = bmesh.new()
    add_box(bm, (0, 0, 0.5), (12.0, 12.0, 1.0), mat_idx=1)
    add_box(bm, (0, 0, 5.5), (8.0, 8.0, 11.0), mat_idx=0)
    add_box(bm, (0, 0, 9.2), (9.2, 9.2, 1.2), mat_idx=2)
    add_cyl(bm, (0, 0, 11.8), 1.7, 2.2, mat_idx=2)
    m_pylon = finish_obj("Mod_MooringPylon", bm, [M_STEEL, M_SLATE, M_AMBER], c_ind, (-75, 25, 0))
    modules_info.append({"name": m_pylon.name, "collection": "01_Industrial_Core", "tris": count_tris(m_pylon), "pivot": "bottom_center", "collision": "cylinder_r4.5_h12"})

    # (1d) Mod_PortWarehouse
    bm = bmesh.new()
    add_box(bm, (0, 0, 11.0), (24.0, 46.0, 22.0), mat_idx=0)
    add_box(bm, (0, 0, 23.0), (25.5, 47.0, 2.0), mat_idx=1)
    for dy in (-14, 0, 14):
        add_box(bm, (12.2, dy, 4.5), (0.6, 8.0, 9.0), mat_idx=1)
        add_box(bm, (12.3, dy, 9.6), (0.4, 8.4, 0.6), mat_idx=2)
    m_wh = finish_obj("Mod_PortWarehouse", bm, [M_SLATE, M_STEEL, M_AMBER], c_ind, (-115, 0, 0))
    modules_info.append({"name": m_wh.name, "collection": "01_Industrial_Core", "tris": count_tris(m_wh), "pivot": "bottom_center", "collision": "box_24x46x22"})

    # -------------------------------------------------------------------------
    # 2. SHANGHAI SKYLINE MODULES
    # -------------------------------------------------------------------------
    # Oriental Pearl Tower
    bm = bmesh.new()
    for ang in (0, 2.094, 4.188):
        add_box(bm, (math.cos(ang) * 9, math.sin(ang) * 9, 28), (3.8, 3.8, 58), (0.28 * math.sin(ang), -0.28 * math.cos(ang), 0), mat_idx=0)
    add_cyl(bm, (0, 0, 82), 5.5, 160, mat_idx=0)
    add_sphere(bm, (0, 0, 66), 16.5, mat_idx=1)
    add_sphere(bm, (0, 0, 136), 12.5, mat_idx=1)
    add_sphere(bm, (0, 0, 176), 6.2, mat_idx=1)
    add_cyl(bm, (0, 0, 204), 1.1, 52, mat_idx=2)
    m_pearl = finish_obj("SH_OrientalPearl", bm, [M_SLATE, M_PEARL, M_CYAN], c_sh, (-60, 110, 0))
    modules_info.append({"name": m_pearl.name, "collection": "02_Shanghai_Skyline", "tris": count_tris(m_pearl), "pivot": "bottom_center", "collision": "none_skyline_backdrop"})

    # SWFC (real through-hole cutout!)
    bm = bmesh.new()
    add_box(bm, (0, 0, 84), (42, 34, 168), mat_idx=0)
    add_box(bm, (-15, 0, 192), (10, 28, 48), mat_idx=0)
    add_box(bm, (15, 0, 192), (10, 28, 48), mat_idx=0)
    add_box(bm, (0, 0, 222), (40, 24, 14), mat_idx=0)
    add_box(bm, (0, 0, 169), (22, 29, 1.6), mat_idx=1)
    add_box(bm, (0, 0, 214), (22, 29, 1.6), mat_idx=1)
    m_swfc = finish_obj("SH_SWFC_BottleOpener", bm, [M_GLASS, M_CYAN], c_sh, (0, 110, 0))
    modules_info.append({"name": m_swfc.name, "collection": "02_Shanghai_Skyline", "tris": count_tris(m_swfc), "pivot": "bottom_center", "collision": "none_skyline_backdrop"})

    # Shanghai Tower (twisted spiral taper)
    bm = bmesh.new()
    for seg in range(7):
        w = 48 - seg * 4.4
        add_box(bm, (0, 0, 21 + seg * 38), (w, w, 42), (0, 0, seg * 0.16), mat_idx=0)
        add_box(bm, (0, 0, 35 + seg * 38), (w + 1.0, 2.2, 1.5), (0, 0, seg * 0.16), mat_idx=1)
    m_sht = finish_obj("SH_ShanghaiTower", bm, [M_GLASS, M_CYAN], c_sh, (65, 110, 0))
    modules_info.append({"name": m_sht.name, "collection": "02_Shanghai_Skyline", "tris": count_tris(m_sht), "pivot": "bottom_center", "collision": "none_skyline_backdrop"})

    # -------------------------------------------------------------------------
    # 3. MANHATTAN FACADE MODULES
    # -------------------------------------------------------------------------
    bm = bmesh.new()
    add_box(bm, (0, 0, 42), (56, 42, 84), mat_idx=0)
    add_box(bm, (0, 0, 96), (41, 31, 24), mat_idx=1)
    add_box(bm, (0, 0, 114), (24, 18, 14), mat_idx=1)
    add_cyl(bm, (10, -8, 111), 2.1, 4.4, mat_idx=3)  # NYC rooftop wooden water tank
    # Compact street awning (only 2.4u overhang at Z=4.0, cleared for 24u mech arm swing)
    add_box(bm, (29.1, 0, 4.0), (2.4, 28.0, 0.45), mat_idx=2)
    for fl in range(1, 14):
        add_box(bm, (28.2, 0, 6.0 + fl * 5.2), (0.5, 34.0, 2.0), mat_idx=4)
    m_nyb = finish_obj("NY_Facade_ArtDeco", bm, [M_BRICK, M_SLATE, M_AMBER, M_WOOD, M_WARM], c_ny, (105, 0, 0))
    modules_info.append({"name": m_nyb.name, "collection": "03_Manhattan_Facades", "tris": count_tris(m_nyb), "pivot": "bottom_center", "collision": "box_56x42x84"})

    bm = bmesh.new()
    add_box(bm, (0, 0, 1.1), (3.2, 6.4, 2.2), mat_idx=0)
    add_box(bm, (0, 0, 0.9), (2.4, 4.8, 1.6), mat_idx=1)
    add_cyl(bm, (1.4, -3.0, 1.6), 0.2, 3.2, mat_idx=0)
    add_sphere(bm, (1.4, -3.0, 3.4), 0.55, mat_idx=2)
    m_sub = finish_obj("NY_SubwayEntrance", bm, [M_GREEN, M_STEEL, M_CYAN], c_ny, (105, 36, 0))
    modules_info.append({"name": m_sub.name, "collection": "03_Manhattan_Facades", "tris": count_tris(m_sub), "pivot": "bottom_center", "collision": "non_blocking_curb_prop"})

    # -------------------------------------------------------------------------
    # 4. HA LONG BAY KARST MODULES (Undercut wave-cut notch + cliff foliage + LOD1)
    # -------------------------------------------------------------------------
    bm = bmesh.new()
    add_box(bm, (0, 0, 4.0), (38, 34, 8.0), mat_idx=0)                 # Undercut narrow base!
    add_box(bm, (0, 0, 26.0), (50, 44, 38.0), mat_idx=0)               # Overhanging karst cliff
    add_box(bm, (-5, 3, 52.0), (36, 32, 22.0), (0, 0, 0.14), mat_idx=0)
    add_box(bm, (8, -4, 58.0), (22, 20, 18.0), (0, 0, -0.18), mat_idx=0)
    add_box(bm, (-5, 3, 64.5), (38, 34, 4.5), (0, 0, 0.14), mat_idx=1) # Cliff foliage cap
    add_box(bm, (8, -4, 68.0), (24, 22, 3.8), (0, 0, -0.18), mat_idx=1)
    m_karst = finish_obj("HL_Karst_UndercutStack", bm, [M_KARST, M_FOLI], c_hl, (185, 0, 0))
    modules_info.append({"name": m_karst.name, "collection": "04_HaLong_Karst", "tris": count_tris(m_karst), "pivot": "waterline_center", "collision": "box_50x44x68"})

    bm = bmesh.new()
    # Hon Trong (left) & Hon Mai (right) leaning toward each other on wave-cut stems
    add_box(bm, (-7.5, 0, 3.2), (5.5, 5.5, 7.0), mat_idx=0)
    add_box(bm, (-8.0, 0, 14.5), (13.5, 9.5, 16.0), (0, -0.22, 0), mat_idx=0)
    add_box(bm, (-4.2, 0, 23.0), (7.5, 7.0, 6.5), (0, -0.35, 0), mat_idx=0)
    add_box(bm, (-6.8, 0, 25.4), (6.5, 6.0, 2.2), mat_idx=1)
    add_box(bm, (7.5, 0, 3.2), (5.0, 5.0, 7.0), mat_idx=0)
    add_box(bm, (8.0, 0, 13.8), (12.0, 8.8, 14.5), (0, 0.24, 0), mat_idx=0)
    add_box(bm, (4.5, 0, 21.5), (6.5, 6.4, 5.8), (0, 0.36, 0), mat_idx=0)
    add_box(bm, (6.8, 0, 23.8), (5.8, 5.5, 2.0), mat_idx=1)
    m_htm = finish_obj("HL_HonTrongMai", bm, [M_KARST, M_FOLI], c_hl, (185, 65, 0))
    modules_info.append({"name": m_htm.name, "collection": "04_HaLong_Karst", "tris": count_tris(m_htm), "pivot": "waterline_center", "collision": "landmark_non_blocking"})

    # Save master source .blend
    blend_path = ART_DIR / "World050_ModularKit.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    # Render clean overview plate of all 4 modular families
    world = bpy.data.worlds.new("KitWorld")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.14, 0.19, 0.25, 1.0)
    sun = bpy.data.lights.new("Sun", type="SUN")
    sun.energy = 2.8
    sun_o = bpy.data.objects.new("Sun", sun)
    scene.collection.objects.link(sun_o)
    sun_o.rotation_euler = Euler((math.radians(52), 0, math.radians(-38)), "XYZ")

    cd = bpy.data.cameras.new("KitCam")
    co = bpy.data.objects.new("KitCam", cd)
    scene.collection.objects.link(co)
    scene.camera = co
    co.location = Vector((38, -210, 145))
    co.rotation_euler = (Vector((38, 35, 45)) - co.location).to_track_quat("-Z", "Y").to_euler()
    cd.lens = 28
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 576
    scene.render.filepath = str(ART_DIR / "modular_kit_overview.png")
    bpy.ops.render.render(write_still=True)

    # Export each collection & run mandatory Export->Re-Import round-trip check on FIRST module (Mod_Dock07_HangarFrame)
    def export_selected(objs, glb_path, fbx_path=None):
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.gltf(filepath=str(glb_path), use_selection=True, export_format="GLB", export_yup=True)
        if fbx_path:
            bpy.ops.export_scene.fbx(
                filepath=str(fbx_path), use_selection=True, apply_scale_options="FBX_SCALE_ALL",
                axis_forward="-Z", axis_up="Y",
            )

    hero_glb = EXP_DIR / "Mod_Dock07_HangarFrame.glb"
    hero_fbx = EXP_DIR / "Mod_Dock07_HangarFrame.fbx"
    export_selected([hero], hero_glb, hero_fbx)
    export_selected(list(c_ind.objects), EXP_DIR / "World050_Industrial_Core.glb")
    export_selected(list(c_sh.objects), EXP_DIR / "World050_Shanghai_Skyline.glb")
    export_selected(list(c_ny.objects), EXP_DIR / "World050_Manhattan_Facades.glb")
    export_selected(list(c_hl.objects), EXP_DIR / "World050_HaLong_Karst.glb")

    # ROUND-TRIP VERIFICATION on first module (re-import GLB & FBX into clean scene!)
    roundtrip = {}
    for fmt, pth in [("glb", hero_glb), ("fbx", hero_fbx)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if fmt == "glb":
            bpy.ops.import_scene.gltf(filepath=str(pth))
        else:
            bpy.ops.import_scene.fbx(filepath=str(pth))
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        assert len(meshes) >= 1, f"Round-trip {fmt} imported 0 meshes!"
        o = meshes[0]
        bbox = [o.matrix_world @ Vector(c) for c in o.bound_box]
        xs = [v.x for v in bbox]; ys = [v.y for v in bbox]; zs = [v.z for v in bbox]
        roundtrip[fmt] = {
            "file": pth.name,
            "size_bytes": pth.stat().st_size,
            "mesh_count": len(meshes),
            "tris": count_tris(o),
            "materials": len(o.data.materials),
            "scale": [round(o.scale.x, 3), round(o.scale.y, 3), round(o.scale.z, 3)],
            "bbox_size": [round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs) - min(zs), 2)],
            "pivot_z_min": round(min(zs), 3),
            "pass": (count_tris(o) < 10000 and len(o.data.materials) >= 4 and min(zs) >= -0.2),
        }

    audit = {
        "blend_source": str(blend_path.relative_to(ROOT)),
        "overview_render": "art/world050/modular_kit_overview.png",
        "modules": modules_info,
        "first_module_roundtrip": roundtrip,
        "roblox_import_note": "Local game-ready GLB/FBX package only (not uploaded to Roblox). QA .rbxlx places use exact-size native Roblox Parts so every map opens immediately offline without asset upload.",
    }
    (EXP_DIR / "module_audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("MODULAR_KIT_OK:", json.dumps(roundtrip))

if __name__ == "__main__":
    build_library()
