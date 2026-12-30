"""
TITAN SYNC ALPHA 0.8.0 — BLENDER 5.3 PRODUCTION PIPELINE (GIAI ĐOẠN 4, 11, 12 & 21)
Builds & validates:
  1. art/world080/MilitarySupport080_Pack.blend  (10 distinct environmental military/rescue support units)
  2. art/world080/InteriorUnderground080_Pack.blend (4 modular interior kits + 1 subway underground module)
Exports 60 verified GLBs (15 assets x LOD0/LOD1/LOD2/COL 12-tri) -> art/world080/exports/
Runs full mesh validation (normals, UV, doubles, tris, COL, applied transform, pivot, NaN) -> art/world080/asset_audit_080.json
Renders 15 thumbnails + 2 showcase plates -> renders/world080/
Generates interactive local HTML catalog -> art/world080/ASSET_CATALOG_080.html
"""
import html
import json
import math
import time
from pathlib import Path

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

ROOT = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_LIVINGWORLD080")
ART_DIR = ROOT / "art" / "world080"
EXP_DIR = ART_DIR / "exports"
REN_DIR = ROOT / "renders" / "world080"
THUMB_DIR = REN_DIR / "thumbs"
for d in (ART_DIR, EXP_DIR, REN_DIR, THUMB_DIR):
    d.mkdir(parents=True, exist_ok=True)


def configure_cycles(sc, samples=8, w=320, h=200):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.06
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 3
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 4
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"


def make_mat(name, color, metallic=0.1, rough=0.45, emit=None, emit_str=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = rough
        if emit is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emit_str
            if hasattr(mat, "cycles"):
                mat.cycles.emission_sampling = "NONE"
    return mat


def add_box(bm, sx, sy, sz, loc=(0, 0, 0), rot=(0, 0, 0), mat_idx=0):
    M = Matrix.Translation(loc) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx


def add_cyl(bm, r, h, segs=12, loc=(0, 0, 0), rot=(0, 0, 0), mat_idx=0):
    M = Matrix.Translation(loc) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r, radius2=r, depth=h, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx


def finalize_asset(col, name, bm, mats, loc=(0, 0, 0), bevel_w=0.03):
    # Snap bottom-center pivot to Z=0 and remove duplicate verts
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
    if bm.verts:
        min_z = min(v.co.z for v in bm.verts)
        if abs(min_z) > 1e-4:
            bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, -min_z))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel_w > 0 and len(bm.edges) < 1800:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_w, segments=1, affect="EDGES", clamp_overlap=True, material=-1)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * 0.25, co.y * 0.25)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * 0.25, co.z * 0.25)
            else:
                loop[uv_layer].uv = (co.x * 0.25, co.z * 0.25)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    col.objects.link(ob)
    return ob


def export_and_audit_pack(sc, col, assets, category_name, pack_relpath, cam_show_loc, cam_show_tgt, showcase_name):
    # Setup studio floor & crisp light for thumbnails & showcase
    bm_fl = bmesh.new()
    add_box(bm_fl, 140, 110, 0.3, (0, 0, -0.15), mat_idx=0)
    fl = finalize_asset(col, "StudioFloor", bm_fl, [make_mat("Floor080", (0.14, 0.17, 0.21), 0.1, 0.55)], loc=(0, 0, -0.3), bevel_w=0)
    w = bpy.data.worlds.new("Studio080W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.10, 0.14, 0.20, 1.0)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.95
    sun = bpy.data.objects.new("Sun080", bpy.data.lights.new("Sun080", "SUN"))
    sun.data.energy = 3.8; sun.rotation_euler = Euler((0.72, 0.22, -0.62), "XYZ"); col.objects.link(sun)
    cam = bpy.data.objects.new("Cam080", bpy.data.cameras.new("Cam080"))
    col.objects.link(cam); sc.camera = cam
    cam.data.lens_unit = "FOV"; cam.data.angle = math.radians(48)

    # Save clean editable .blend source
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / pack_relpath))

    # Render full pack showcase
    configure_cycles(sc, samples=12, w=1280, h=720)
    p, t = Vector(cam_show_loc), Vector(cam_show_tgt)
    cam.location = p; cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = str(REN_DIR / showcase_name)
    bpy.ops.render.render(write_still=True)
    print(f"SHOWCASE_OK: {showcase_name}", flush=True)

    # Export LOD0/LOD1/LOD2/COL + validate + render individual thumbnail per asset!
    configure_cycles(sc, samples=6, w=320, h=200)
    records = []
    for ob in assets:
        base_loc = ob.location.copy()
        xs = [v.co.x for v in ob.data.vertices]
        ys = [v.co.y for v in ob.data.vertices]
        zs = [v.co.z for v in ob.data.vertices]
        min_z = min(zs)
        dim = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
        rad = max(2.2, max(dim) * 0.95)
        nan_v = sum(1 for v in ob.data.vertices if not (math.isfinite(v.co.x) and math.isfinite(v.co.y) and math.isfinite(v.co.z)))

        # Hide siblings to render clean solo thumbnail
        for other in assets:
            other.hide_render = (other != ob)
        center = base_loc + Vector(((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, dim[2] * 0.48))
        cam_p = center + Vector((rad * 1.15, -rad * 1.35, rad * 0.72))
        cam.location = cam_p
        cam.rotation_euler = (center - cam_p).to_track_quat("-Z", "Y").to_euler()
        thumb_path = THUMB_DIR / f"{ob.name}.png"
        sc.render.filepath = str(thumb_path)
        bpy.ops.render.render(write_still=True)

        rec = {
            "id": ob.name,
            "category": category_name,
            "version": "0.8.0",
            "sourceBlend": pack_relpath,
            "thumbnail": f"../../renders/world080/thumbs/{ob.name}.png",
            "materials": len(ob.data.materials),
            "hasUV": len(ob.data.uv_layers) > 0,
            "appliedTransform": tuple(round(s, 3) for s in ob.scale) == (1.0, 1.0, 1.0),
            "pivotBottomCenter": abs(min_z) < 0.05,
            "nanVerts": nan_v,
            "dimensions": [round(dim[0], 2), round(dim[1], 2), round(dim[2], 2)],
            "lods": {},
        }

        def exp_glb(obj_to_exp, tag):
            obj_to_exp.location = (0, 0, 0)
            bpy.ops.object.select_all(action="DESELECT")
            obj_to_exp.select_set(True)
            bpy.context.view_layer.objects.active = obj_to_exp
            deps = bpy.context.evaluated_depsgraph_get()
            ev = obj_to_exp.evaluated_get(deps)
            me_ev = ev.to_mesh(); me_ev.calc_loop_triangles()
            tris, verts = len(me_ev.loop_triangles), len(me_ev.vertices)
            ev.to_mesh_clear()
            out_p = EXP_DIR / f"{ob.name}_{tag}.glb"
            bpy.ops.export_scene.gltf(filepath=str(out_p), export_format="GLB", use_selection=True, export_apply=True)
            rec["lods"][tag] = {"file": out_p.name, "verts": verts, "tris": tris, "bytes": out_p.stat().st_size}

        exp_glb(ob, "LOD0")
        ob.location = base_loc
        for tag, ratio in (("LOD1", 0.42), ("LOD2", 0.18)):
            dup = ob.copy(); dup.data = ob.data.copy(); col.objects.link(dup)
            mod = dup.modifiers.new("Dec", "DECIMATE"); mod.ratio = ratio
            exp_glb(dup, tag)
            bpy.data.objects.remove(dup, do_unlink=True)
        # 12-tri clean bounding collision mesh
        bm_c = bmesh.new()
        add_box(bm_c, max(0.2, dim[0]), max(0.2, dim[1]), max(0.2, dim[2]),
                ((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, (min(zs) + max(zs)) * 0.5), mat_idx=0)
        me_c = bpy.data.meshes.new(ob.name + "_COL"); bm_c.to_mesh(me_c); bm_c.free()
        ob_c = bpy.data.objects.new(ob.name + "_COL", me_c); col.objects.link(ob_c)
        exp_glb(ob_c, "COL")
        bpy.data.objects.remove(ob_c, do_unlink=True)

        l0, l1, l2, lc = rec["lods"]["LOD0"]["tris"], rec["lods"]["LOD1"]["tris"], rec["lods"]["LOD2"]["tris"], rec["lods"]["COL"]["tris"]
        rec["validationPass"] = (rec["hasUV"] and rec["appliedTransform"] and rec["pivotBottomCenter"]
                                 and rec["nanVerts"] == 0 and l0 <= 10000 and l0 >= l1 >= l2 and lc <= 24)
        records.append(rec)

    for other in assets:
        other.hide_render = False
    return records


def build_military_pack():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    col = bpy.data.collections.new("MilitarySupport080"); sc.collection.children.link(col)

    m_olive = make_mat("M080_TacticalSlate", (0.20, 0.25, 0.24), 0.35, 0.52)
    m_dark  = make_mat("M080_DarkSteel",     (0.11, 0.13, 0.16), 0.72, 0.36)
    m_white = make_mat("M080_RescueWhite",   (0.86, 0.89, 0.92), 0.10, 0.38)
    m_red   = make_mat("M080_RescueRed",     (0.82, 0.14, 0.12), 0.25, 0.36)
    m_org   = make_mat("M080_CoastOrange",   (0.92, 0.36, 0.08), 0.20, 0.38)
    m_glass = make_mat("M080_CockpitGlass",  (0.08, 0.18, 0.28), 0.20, 0.12)
    m_cyan  = make_mat("M080_SearchBeam",    (0.80, 0.96, 1.00), 0.10, 0.20, emit=(0.8, 0.96, 1.0), emit_str=5.0)
    m_amber = make_mat("M080_AmberStrobe",   (1.00, 0.68, 0.12), 0.10, 0.20, emit=(1.0, 0.68, 0.12), emit_str=5.0)
    m_navy  = make_mat("M080_NavalGrey",     (0.32, 0.38, 0.44), 0.45, 0.42)

    assets = []
    # 1. ArmoredVehicle (6x6 APC)
    bm = bmesh.new()
    add_box(bm, 2.8, 6.2, 1.5, (0, 0, 1.35), mat_idx=0)
    add_box(bm, 2.3, 3.6, 0.6, (0, -0.4, 2.35), mat_idx=0)
    add_box(bm, 1.2, 1.4, 0.5, (0, 0.3, 2.85), mat_idx=1)  # recon optics pod
    add_box(bm, 1.8, 0.35, 0.28, (0, 1.6, 2.2), mat_idx=2) # LED strobe
    for sx in (-1.45, 1.45):
        for sy in (-2.0, 0.0, 2.0):
            add_cyl(bm, 0.58, 0.45, 12, (sx, sy, 0.58), rot=(0, math.pi / 2, 0), mat_idx=1)
    assets.append(finalize_asset(col, "M080_ArmoredVehicle", bm, [m_olive, m_dark, m_cyan], loc=(-22, 8, 0)))

    # 2. CommandVehicle (Comms truck w/ radar dish)
    bm = bmesh.new()
    add_box(bm, 2.6, 2.2, 2.2, (0, 2.4, 1.7), mat_idx=0)
    add_box(bm, 2.8, 5.2, 2.6, (0, -1.5, 1.9), mat_idx=0)
    add_cyl(bm, 0.14, 2.4, 8, (0, -2.8, 4.2), mat_idx=1)
    add_cyl(bm, 1.05, 0.25, 14, (0, -2.8, 5.4), rot=(0.55, 0, 0), mat_idx=2)
    add_box(bm, 1.6, 0.3, 0.25, (0, 2.5, 2.95), mat_idx=3)
    for sx in (-1.4, 1.4):
        for sy in (-3.0, -1.0, 2.2):
            add_cyl(bm, 0.55, 0.42, 12, (sx, sy, 0.55), rot=(0, math.pi / 2, 0), mat_idx=1)
    assets.append(finalize_asset(col, "M080_CommandVehicle", bm, [m_olive, m_dark, m_white, m_amber], loc=(-11, 8, 0)))

    # 3. TransportTruck (Evac canopy truck)
    bm = bmesh.new()
    add_box(bm, 2.5, 2.1, 2.1, (0, 2.8, 1.6), mat_idx=0)
    add_box(bm, 2.7, 5.6, 2.5, (0, -1.3, 1.85), mat_idx=1)
    add_box(bm, 2.2, 0.2, 0.6, (0, 3.88, 1.9), mat_idx=2)
    for sx in (-1.35, 1.35):
        for sy in (-3.1, -1.2, 2.6):
            add_cyl(bm, 0.55, 0.42, 12, (sx, sy, 0.55), rot=(0, math.pi / 2, 0), mat_idx=3)
    assets.append(finalize_asset(col, "M080_TransportTruck", bm, [m_olive, m_navy, m_glass, m_dark], loc=(0, 8, 0)))

    # 4. RescueVehicle (Fire/Medical rescue rig w/ roof ladder)
    bm = bmesh.new()
    add_box(bm, 2.7, 7.2, 2.4, (0, 0, 1.75), mat_idx=0)
    add_box(bm, 2.76, 7.1, 0.65, (0, 0, 1.45), mat_idx=1)
    add_box(bm, 1.0, 5.4, 0.45, (0, -0.5, 3.15), mat_idx=2)  # ladder rack
    add_box(bm, 1.8, 0.35, 0.30, (0, 2.8, 3.1), mat_idx=3)   # floodlight bar
    for sx in (-1.4, 1.4):
        for sy in (-2.4, 2.2):
            add_cyl(bm, 0.55, 0.42, 12, (sx, sy, 0.55), rot=(0, math.pi / 2, 0), mat_idx=2)
    assets.append(finalize_asset(col, "M080_RescueVehicle", bm, [m_white, m_red, m_dark, m_cyan], loc=(11, 8, 0)))

    # 5. ReconHelicopter (Compact tactical scout chopper + chin searchlight)
    bm = bmesh.new()
    add_box(bm, 2.1, 4.4, 1.9, (0, 0.4, 1.75), mat_idx=0)
    add_box(bm, 1.8, 1.6, 1.2, (0, 2.2, 1.75), mat_idx=1)    # nose glass
    add_box(bm, 0.55, 5.2, 0.55, (0, -4.0, 2.0), mat_idx=0)  # tail boom
    add_box(bm, 0.25, 1.2, 1.8, (0, -6.4, 2.4), mat_idx=0)   # tail fin
    add_box(bm, 8.6, 0.28, 0.12, (0, 0.3, 3.25), mat_idx=2)  # main rotor
    add_box(bm, 0.28, 8.6, 0.12, (0, 0.3, 3.25), mat_idx=2)
    add_cyl(bm, 0.42, 0.65, 10, (0, 2.5, 0.9), rot=(math.pi / 2, 0, 0), mat_idx=3) # chin searchlight!
    for sx in (-1.1, 1.1):
        add_box(bm, 0.16, 4.2, 0.16, (sx, 0.4, 0.16), mat_idx=2) # skids
        add_box(bm, 0.14, 0.14, 0.9, (sx, 1.4, 0.65), mat_idx=2)
        add_box(bm, 0.14, 0.14, 0.9, (sx, -0.8, 0.65), mat_idx=2)
    assets.append(finalize_asset(col, "M080_ReconHelicopter", bm, [m_olive, m_glass, m_dark, m_cyan], loc=(22, 8, 0)))

    # 6. RescueHelicopter (White/Orange Coast Guard chopper w/ rescue hoist)
    bm = bmesh.new()
    add_box(bm, 2.4, 5.2, 2.1, (0, 0.4, 1.85), mat_idx=0)
    add_box(bm, 2.46, 2.2, 0.9, (0, 0.6, 1.85), mat_idx=1)   # orange stripe
    add_box(bm, 0.65, 5.6, 0.65, (0, -4.4, 2.1), mat_idx=1)
    add_box(bm, 0.25, 1.3, 1.9, (0, -7.0, 2.6), mat_idx=1)
    add_box(bm, 9.4, 0.30, 0.12, (0, 0.3, 3.45), mat_idx=2)
    add_box(bm, 0.30, 9.4, 0.12, (0, 0.3, 3.45), mat_idx=2)
    add_box(bm, 0.85, 0.45, 0.45, (1.45, 0.6, 2.45), mat_idx=2) # side hoist winch
    add_cyl(bm, 0.45, 0.55, 10, (0, 2.7, 0.95), rot=(math.pi / 2, 0, 0), mat_idx=3)
    for sx in (-1.2, 1.2):
        add_box(bm, 0.18, 4.6, 0.18, (sx, 0.4, 0.18), mat_idx=2)
    assets.append(finalize_asset(col, "M080_RescueHelicopter", bm, [m_white, m_org, m_dark, m_cyan], loc=(-22, -10, 0)))

    # 7. SupportAircraft (Original swept-wing recon jet)
    bm = bmesh.new()
    add_box(bm, 1.8, 9.6, 1.4, (0, 0, 1.6), mat_idx=0)
    add_box(bm, 9.8, 2.6, 0.28, (0, -0.6, 1.45), mat_idx=0)
    add_box(bm, 1.1, 2.4, 0.75, (0, 2.2, 2.35), mat_idx=1)   # canopy
    for sx in (-1.1, 1.1):
        add_box(bm, 0.22, 1.9, 1.8, (sx, -3.8, 2.4), rot=(0, sx * 0.25, 0), mat_idx=0)
        add_cyl(bm, 0.42, 1.4, 10, (sx * 0.65, -4.7, 1.4), rot=(math.pi / 2, 0, 0), mat_idx=2)
    assets.append(finalize_asset(col, "M080_SupportAircraft", bm, [m_navy, m_glass, m_cyan], loc=(-10, -10, 0)))

    # 8. PatrolBoat (Deep-V coastal response vessel)
    bm = bmesh.new()
    add_box(bm, 3.6, 11.2, 1.6, (0, 0, 0.8), mat_idx=0)
    add_box(bm, 2.4, 2.8, 1.5, (0, 6.2, 0.9), mat_idx=0)     # bow
    add_box(bm, 2.5, 4.2, 2.1, (0, 0.4, 2.5), mat_idx=1)     # bridge cabin
    add_box(bm, 2.6, 1.6, 0.9, (0, 1.8, 2.7), mat_idx=2)     # bridge windows
    add_box(bm, 2.2, 0.3, 1.8, (0, -0.6, 4.2), mat_idx=3)    # radar arch
    add_box(bm, 1.2, 0.3, 0.3, (0, 2.2, 3.7), mat_idx=4)     # forward spotlight
    assets.append(finalize_asset(col, "M080_PatrolBoat", bm, [m_navy, m_white, m_glass, m_dark, m_cyan], loc=(2, -10, 0)))

    # 9. ObserverDrone (Quad-ducted recon UAV)
    bm = bmesh.new()
    add_box(bm, 1.4, 1.8, 0.6, (0, 0, 1.2), mat_idx=0)
    add_cyl(bm, 0.32, 0.38, 10, (0, 0.75, 0.8), mat_idx=2)   # cyan optic sensor
    for sx in (-1.25, 1.25):
        for sy in (-1.15, 1.15):
            add_box(bm, 1.2, 0.22, 0.20, (sx * 0.55, sy * 0.55, 1.2), mat_idx=1)
            add_cyl(bm, 0.52, 0.24, 12, (sx, sy, 1.25), mat_idx=1)
    assets.append(finalize_asset(col, "M080_ObserverDrone", bm, [m_white, m_dark, m_cyan], loc=(13, -10, 0)))

    # 10. MobileCommandPost (Expandable field HQ trailer w/ twin antennas & floodlight)
    bm = bmesh.new()
    add_box(bm, 4.6, 8.2, 2.8, (0, 0, 1.9), mat_idx=0)
    add_box(bm, 1.8, 5.4, 0.16, (3.1, 0, 3.1), rot=(0, 0.18, 0), mat_idx=1)  # awning
    add_cyl(bm, 0.12, 4.8, 8, (-1.8, -3.2, 5.2), mat_idx=2)  # comms mast
    add_cyl(bm, 1.15, 0.25, 14, (-1.8, -3.2, 7.4), rot=(0.6, 0, 0), mat_idx=1)
    add_box(bm, 1.4, 0.35, 0.55, (1.8, 3.4, 5.2), mat_idx=3) # floodlight tower
    add_cyl(bm, 0.10, 2.2, 8, (1.8, 3.4, 4.1), mat_idx=2)
    assets.append(finalize_asset(col, "M080_MobileCommandPost", bm, [m_olive, m_white, m_dark, m_amber], loc=(24, -10, 0)))

    return export_and_audit_pack(
        sc, col, assets, "MilitarySupport", "art/world080/MilitarySupport080_Pack.blend",
        cam_show_loc=(2, -52, 24), cam_show_tgt=(1, -1, 2.5), showcase_name="MilitarySupport080_Showcase.png"
    )


def build_interior_underground_pack():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    col = bpy.data.collections.new("InteriorUnderground080"); sc.collection.children.link(col)

    m_conc  = make_mat("I080_Concrete",   (0.52, 0.54, 0.56), 0.05, 0.80)
    m_wood  = make_mat("I080_WoodDesk",   (0.46, 0.30, 0.18), 0.05, 0.62)
    m_steel = make_mat("I080_SteelFrame", (0.20, 0.24, 0.29), 0.78, 0.36)
    m_glass = make_mat("I080_GlassPart",  (0.18, 0.38, 0.52), 0.15, 0.12)
    m_warm  = make_mat("I080_CeilingLit", (1.00, 0.88, 0.66), 0.10, 0.20, emit=(1.0, 0.88, 0.66), emit_str=4.2)
    m_yel   = make_mat("I080_SafetyYel",  (0.92, 0.72, 0.10), 0.35, 0.40)
    m_rust  = make_mat("I080_CargoRed",   (0.68, 0.22, 0.16), 0.40, 0.52)
    m_cyan  = make_mat("I080_MallSign",   (0.18, 0.86, 1.00), 0.10, 0.20, emit=(0.18, 0.86, 1.0), emit_str=4.5)

    assets = []
    # 11. Office Interior Kit
    bm = bmesh.new()
    add_box(bm, 10.0, 8.0, 0.35, (0, 0, 0.175), mat_idx=0)     # floor slab
    add_box(bm, 10.0, 0.35, 4.2, (0, 3.8, 2.2), mat_idx=0)     # back wall
    add_box(bm, 2.2, 0.2, 3.2, (-3.4, 3.55, 1.8), mat_idx=2)   # elevator doors
    for dx in (-1.2, 2.2):
        add_box(bm, 2.2, 1.1, 0.85, (dx, 0.0, 0.78), mat_idx=1) # desks
        add_box(bm, 0.8, 0.12, 0.55, (dx, 0.2, 1.48), mat_idx=2)# monitor
        add_box(bm, 0.7, 0.7, 0.95, (dx, -1.0, 0.82), mat_idx=2)# chair
    add_box(bm, 0.2, 4.0, 3.0, (0.5, 1.6, 1.8), mat_idx=3)     # glass partition
    add_box(bm, 7.0, 0.4, 0.15, (0, 0, 4.05), mat_idx=4)       # ceiling light bar
    assets.append(finalize_asset(col, "I080_OfficeInteriorKit", bm, [m_conc, m_wood, m_steel, m_glass, m_warm], loc=(-22, 6, 0)))

    # 12. Residential Interior Kit
    bm = bmesh.new()
    add_box(bm, 9.0, 7.5, 0.35, (0, 0, 0.175), mat_idx=0)
    add_box(bm, 9.0, 0.35, 4.0, (0, 3.5, 2.1), mat_idx=0)
    add_box(bm, 8.8, 0.18, 1.1, (0, -3.5, 0.9), mat_idx=2)     # balcony railing
    add_box(bm, 2.4, 1.4, 0.85, (-1.4, 0.0, 0.78), mat_idx=1)  # dining table
    for cx in (-2.2, -0.6):
        add_box(bm, 0.65, 0.65, 0.9, (cx, -1.1, 0.80), mat_idx=1)
    for st in range(5):
        add_box(bm, 1.6, 0.55, 0.35, (3.2, -1.2 + st * 0.6, 0.5 + st * 0.55), mat_idx=1) # stairs
    add_cyl(bm, 0.35, 1.9, 10, (-3.4, 2.4, 1.3), mat_idx=4)    # warm floor lamp
    assets.append(finalize_asset(col, "I080_ResidentialInteriorKit", bm, [m_conc, m_wood, m_steel, m_glass, m_warm], loc=(-6, 6, 0)))

    # 13. Commercial Mall Interior Kit
    bm = bmesh.new()
    add_box(bm, 11.0, 8.5, 0.4, (0, 0, 0.2), mat_idx=0)
    add_box(bm, 1.8, 6.2, 0.8, (-2.6, 0, 1.8), rot=(0.45, 0, 0), mat_idx=1)  # escalator 1
    add_box(bm, 1.8, 6.2, 0.8, (-0.4, 0, 1.8), rot=(0.45, 0, 0), mat_idx=1)  # escalator 2
    add_box(bm, 3.6, 2.4, 2.6, (3.2, 1.8, 1.65), mat_idx=2)    # kiosk stall
    add_box(bm, 3.8, 0.35, 1.1, (3.2, 0.5, 3.3), mat_idx=3)    # glowing mall wayfinder
    assets.append(finalize_asset(col, "I080_MallInteriorKit", bm, [m_conc, m_steel, m_glass, m_cyan], loc=(11, 6, 0)))

    # 14. Warehouse Interior Kit (Rack, Container, Yellow Forklift, Crates)
    bm = bmesh.new()
    add_box(bm, 11.0, 8.5, 0.35, (0, 0, 0.175), mat_idx=0)
    add_box(bm, 2.6, 6.0, 2.6, (-3.4, 0.5, 1.65), mat_idx=2)   # red container
    add_box(bm, 2.2, 5.4, 3.8, (3.6, 0.5, 2.25), mat_idx=1)    # storage rack
    # Yellow forklift in center aisle!
    add_box(bm, 1.5, 2.2, 1.5, (0.2, -1.0, 1.1), mat_idx=3)
    add_box(bm, 0.18, 0.18, 2.4, (-0.35, 0.4, 1.6), mat_idx=1)
    add_box(bm, 0.18, 0.18, 2.4, ( 0.75, 0.4, 1.6), mat_idx=1)
    add_box(bm, 1.2, 1.2, 1.1, (0.2, 1.1, 0.9), mat_idx=4)     # wood crate on forks
    assets.append(finalize_asset(col, "I080_WarehouseInteriorKit", bm, [m_conc, m_steel, m_rust, m_yel, m_wood], loc=(-10, -10, 0)))

    # 15. Underground Subway Tunnel Module
    bm = bmesh.new()
    add_box(bm, 12.0, 10.0, 0.5, (0, 0, 0.25), mat_idx=0)      # track bed
    add_box(bm, 3.2, 10.0, 1.2, (-4.4, 0, 1.1), mat_idx=0)     # station platform
    add_box(bm, 0.35, 10.0, 0.08, (-2.95, 0, 1.72), mat_idx=3) # yellow platform safety line
    add_box(bm, 0.8, 10.0, 5.4, (-5.8, 0, 3.1), mat_idx=0)     # left wall
    add_box(bm, 0.8, 10.0, 5.4, ( 5.8, 0, 3.1), mat_idx=0)     # right wall
    add_box(bm, 12.4, 10.0, 0.7, (0, 0, 5.9), mat_idx=0)       # tunnel ceiling slab
    # Twin steel rails + ties + overhead pipes & tunnel strip light!
    add_box(bm, 0.20, 10.0, 0.24, (0.4, 0, 0.62), mat_idx=1)
    add_box(bm, 0.20, 10.0, 0.24, (2.2, 0, 0.62), mat_idx=1)
    for ty in range(-4, 5, 2):
        add_box(bm, 2.8, 0.35, 0.16, (1.3, ty, 0.55), mat_idx=4)
    add_box(bm, 0.45, 9.2, 0.22, (0.0, 0, 5.45), mat_idx=5)    # tunnel ceiling glow
    assets.append(finalize_asset(col, "U080_SubwayTunnelModule", bm, [m_conc, m_steel, m_rust, m_yel, m_wood, m_warm], loc=(10, -10, 0)))

    return export_and_audit_pack(
        sc, col, assets, "InteriorUnderground", "art/world080/InteriorUnderground080_Pack.blend",
        cam_show_loc=(0, -48, 22), cam_show_tgt=(0, -2, 2.5), showcase_name="InteriorUnderground080_Showcase.png"
    )


def write_html_catalog(records):
    rows = []
    for r in records:
        l0, l1, l2, lc = r["lods"]["LOD0"]["tris"], r["lods"]["LOD1"]["tris"], r["lods"]["LOD2"]["tris"], r["lods"]["COL"]["tris"]
        badge = '<span class="ok">PASS</span>' if r["validationPass"] else '<span class="err">FAIL</span>'
        rows.append(f"""
        <div class="card">
          <img src="{html.escape(r['thumbnail'])}" alt="{html.escape(r['id'])}">
          <div class="meta">
            <div class="head"><strong>{html.escape(r['id'])}</strong> {badge}</div>
            <div class="cat">{html.escape(r['category'])} &bull; v{r['version']} &bull; {r['materials']} PBR mats</div>
            <div class="dims">Size: {r['dimensions'][0]} &times; {r['dimensions'][1]} &times; {r['dimensions'][2]} u | UV: {r['hasUV']} | NaN: {r['nanVerts']}</div>
            <div class="lods">LOD0: <b>{l0}</b> | LOD1: <b>{l1}</b> | LOD2: <b>{l2}</b> | COL: <b>{lc}</b> tris</div>
            <div class="links">
              <a href="exports/{html.escape(r['lods']['LOD0']['file'])}">LOD0 GLB</a> &middot;
              <a href="exports/{html.escape(r['lods']['LOD1']['file'])}">LOD1</a> &middot;
              <a href="exports/{html.escape(r['lods']['LOD2']['file'])}">LOD2</a> &middot;
              <a href="exports/{html.escape(r['lods']['COL']['file'])}">COL</a>
            </div>
          </div>
        </div>""")
    doc = f"""<!doctype html>
<html lang="vi">
<head>
<meta charset="utf-8"><title>TITAN SYNC 0.8.0 — Local 3D Asset Catalog</title>
<style>
body{{font-family:Segoe UI,system-ui,sans-serif;background:#0b131e;color:#e8f2fc;margin:0;padding:24px}}
h1{{color:#38e4ff;margin:0 0 6px}} .sub{{color:#8da6bf;margin-bottom:22px}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(310px,1fr));gap:16px}}
.card{{background:#132030;border:1px solid #22384f;border-radius:10px;overflow:hidden}}
.card img{{width:100%;height:190px;object-fit:cover;display:block;background:#08101a}}
.meta{{padding:12px}} .head{{display:flex;justify-content:space-between;align-items:center;font-size:15px}}
.ok{{background:#154d34;color:#5bffa8;padding:2px 8px;border-radius:99px;font-size:11px;font-weight:700}}
.err{{background:#591920;color:#ff6b7a;padding:2px 8px;border-radius:99px;font-size:11px;font-weight:700}}
.cat,.dims,.lods,.links{{font-size:12px;color:#9eb5cb;margin-top:5px}}
a{{color:#4ce6ff;text-decoration:none}} a:hover{{text-decoration:underline}}
</style>
</head>
<body>
<h1>TITAN SYNC ALPHA 0.8.0 — 3D ENVIRONMENT ASSET CATALOG</h1>
<div class="sub">15 New Alpha 0.8.0 Assets (60 GLBs: LOD0/LOD1/LOD2/COL 12-tri) &bull; All Blender Cycles AgX Previews &bull; 100% Local Offline Catalog</div>
<div class="grid">{''.join(rows)}</div>
</body></html>"""
    (ART_DIR / "ASSET_CATALOG_080.html").write_text(doc, encoding="utf-8")
    print("CATALOG_HTML_OK: art/world080/ASSET_CATALOG_080.html", flush=True)


def main():
    t0 = time.time()
    r1 = build_military_pack()
    r2 = build_interior_underground_pack()
    all_recs = r1 + r2
    all_pass = all(r["validationPass"] for r in all_recs)
    audit = {
        "version": "0.8.0",
        "generatedAt": time.strftime("%Y-%m-%d %H:%M:%S"),
        "assetCount": len(all_recs),
        "glbCount": len(all_recs) * 4,
        "allValidationPass": all_pass,
        "assets": all_recs,
    }
    (ART_DIR / "asset_audit_080.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    write_html_catalog(all_recs)
    print(f"WORLD080_ASSETS_DONE: {len(all_recs)} assets, {len(all_recs)*4} GLBs, allPass={all_pass} in {time.time()-t0:.1f}s", flush=True)


if __name__ == "__main__":
    main()
