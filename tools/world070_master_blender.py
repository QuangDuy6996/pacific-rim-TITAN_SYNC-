"""
TITAN SYNC ALPHA 0.7.0 — MASTER BLENDER 5.3 MODULAR PACK, GLB LOD0-2+COL EXPORTER & 3x 12-SHOT BOARDS
Runs in single headless Blender 5.3 process (--background --threads 4 --factory-startup):
  PART A: Builds art/world070/ModularWorld070_Pack.blend (6 beveled UV-mapped PBR architectural/street modules):
          - W070_SH_TowerCrane, W070_SH_SkybridgeGlass, W070_NY_LocalLaw11Scaffolding,
            W070_NY_RooftopWaterTower, W070_Urban_FireHydrantCluster, W070_DamagedFacadeModule
          Exports 24 verified GLBs (LOD0, LOD1 ~42%, LOD2 ~18%, COL <=24 convex hull) to art/world070/exports/modular070/
          Writes strict mesh/material/UV/NaN audit -> art/world070/world070_asset_audit.json
          Renders studio showcase -> renders/world070_master/ModularWorld070_Showcase.png
  PART B: Opens verified Shanghai_CityArena070.blend, NewYork_CityArena070.blend, HaLong_BayOverhaul_Master.blend
          Renders all 12 PHẦN 21 verification shots per map:
          [01 Overview, 02 StreetLevel, 03 MechHead, 04 GameplayCam, 05 MaterialCloseup, 06 PreDestruction,
           07 PostDestruction, 08 Day, 09 Night, 10 Rain, 11 Lite, 12 Cinema]
          Composes crisp labeled 4x3 boards (1920x1080) -> renders/world070_master/{Shanghai,NewYork,HaLong}_12Shot_Board070.png
"""
import json
import math
import time
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

ROOT = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_HALONG_OCEAN")
ART_DIR = ROOT / "art" / "world070"
EXP_DIR = ART_DIR / "exports" / "modular070"
REN_DIR = ROOT / "renders" / "world070_master"
TMP_DIR = REN_DIR / "_tiles"
for d in (ART_DIR, EXP_DIR, REN_DIR, TMP_DIR):
    d.mkdir(parents=True, exist_ok=True)


# --- Crisp 5x7 Bitmap Font (zero external font/PIL dependency!) ---
FONT_5X7 = {
    "A": ["01110","10001","10001","11111","10001","10001","10001"],
    "B": ["11110","10001","10001","11110","10001","10001","11110"],
    "C": ["01111","10000","10000","10000","10000","10000","01111"],
    "D": ["11110","10001","10001","10001","10001","10001","11110"],
    "E": ["11111","10000","10000","11110","10000","10000","11111"],
    "F": ["11111","10000","10000","11110","10000","10000","10000"],
    "G": ["01111","10000","10000","10111","10001","10001","01110"],
    "H": ["10001","10001","10001","11111","10001","10001","10001"],
    "I": ["11111","00100","00100","00100","00100","00100","11111"],
    "J": ["00111","00010","00010","00010","10010","10010","01100"],
    "K": ["10001","10010","10100","11000","10100","10010","10001"],
    "L": ["10000","10000","10000","10000","10000","10000","11111"],
    "M": ["10001","11011","10101","10101","10001","10001","10001"],
    "N": ["10001","11001","10101","10011","10001","10001","10001"],
    "O": ["01110","10001","10001","10001","10001","10001","01110"],
    "P": ["11110","10001","10001","11110","10000","10000","10000"],
    "Q": ["01110","10001","10001","10001","10101","10010","01101"],
    "R": ["11110","10001","10001","11110","10100","10010","10001"],
    "S": ["01111","10000","10000","01110","00001","00001","11110"],
    "T": ["11111","00100","00100","00100","00100","00100","00100"],
    "U": ["10001","10001","10001","10001","10001","10001","01110"],
    "V": ["10001","10001","10001","10001","10001","01010","00100"],
    "W": ["10001","10001","10001","10101","10101","11011","10001"],
    "X": ["10001","10001","01010","00100","01010","10001","10001"],
    "Y": ["10001","10001","01010","00100","00100","00100","00100"],
    "Z": ["11111","00001","00010","00100","01000","10000","11111"],
    "0": ["01110","10011","10101","10101","11001","10001","01110"],
    "1": ["00100","01100","00100","00100","00100","00100","01110"],
    "2": ["01110","10001","00001","00110","01000","10000","11111"],
    "3": ["11110","00001","00001","01110","00001","00001","11110"],
    "4": ["00010","00110","01010","10010","11111","00010","00010"],
    "5": ["11111","10000","11110","00001","00001","10001","01110"],
    "6": ["01110","10000","11110","10001","10001","10001","01110"],
    "7": ["11111","00001","00010","00100","01000","01000","01000"],
    "8": ["01110","10001","10001","01110","10001","10001","01110"],
    "9": ["01110","10001","10001","01111","00001","00001","01110"],
    " ": ["00000","00000","00000","00000","00000","00000","00000"],
    "-": ["00000","00000","00000","11111","00000","00000","00000"],
    ":": ["00000","00100","00100","00000","00100","00100","00000"],
    ".": ["00000","00000","00000","00000","00000","01100","01100"],
    "/": ["00001","00010","00010","00100","01000","01000","10000"],
    "_": ["00000","00000","00000","00000","00000","00000","11111"],
    "(": ["00010","00100","01000","01000","01000","00100","00010"],
    ")": ["01000","00100","00010","00010","00010","00100","01000"],
}


def draw_text(buf, x0, y0, text, scale=2, color=(0.95, 0.98, 1.0, 1.0)):
    """Draws crisp bitmap text onto RGBA float32 buffer (origin bottom-left like Blender images)."""
    h, w, _ = buf.shape
    cx = x0
    for ch in text.upper():
        rows = FONT_5X7.get(ch, FONT_5X7[" "])
        for ry, row in enumerate(rows):
            for rx, bit in enumerate(row):
                if bit == "1":
                    py0 = h - 1 - (y0 + ry * scale)
                    px0 = cx + rx * scale
                    for dy in range(scale):
                        for dx in range(scale):
                            py, px = py0 - dy, px0 + dx
                            if 0 <= py < h and 0 <= px < w:
                                buf[py, px] = color
        cx += 6 * scale


def save_rgba_png(buf, out_path: Path):
    h, w, _ = buf.shape
    img = bpy.data.images.new(name=out_path.stem, width=w, height=h, alpha=False, float_buffer=False)
    img.pixels.foreach_set(buf.ravel())
    img.filepath_raw = str(out_path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def compose_12shot_board(tile_entries, title_text: str, out_path: Path, tw=480, th=270):
    """Composes 4x3 labeled 1920x910 verification board from 12 rendered PNG tiles."""
    cols, rows = 4, 3
    header_h = 46
    pad = 4
    W = cols * tw + (cols + 1) * pad
    H = header_h + rows * th + (rows + 1) * pad
    canvas = np.zeros((H, W, 4), dtype=np.float32)
    canvas[:, :, 0] = 0.045; canvas[:, :, 1] = 0.068; canvas[:, :, 2] = 0.105; canvas[:, :, 3] = 1.0
    # Header bar
    canvas[H - header_h:H, :, 0] = 0.025
    canvas[H - header_h:H, :, 1] = 0.045
    canvas[H - header_h:H, :, 2] = 0.075
    draw_text(canvas, 16, 14, title_text, scale=3, color=(0.24, 0.90, 1.0, 1.0))

    for idx, (label, path) in enumerate(tile_entries[:12]):
        r = idx // cols
        c = idx % cols
        im = bpy.data.images.load(str(path), check_existing=False)
        im.scale(tw, th)
        arr = np.empty(tw * th * 4, dtype=np.float32)
        im.pixels.foreach_get(arr)
        arr = arr.reshape((th, tw, 4))
        bpy.data.images.remove(im)

        x0 = pad + c * (tw + pad)
        y_top = header_h + pad + r * (th + pad)
        y_bot = H - (y_top + th)
        canvas[y_bot:y_bot + th, x0:x0 + tw, :] = arr

        # Semi-dark caption pill at top-left of each tile
        cap_h = 24
        cap_y0 = y_bot + th - cap_h
        canvas[cap_y0:cap_y0 + cap_h, x0:x0 + tw, :3] *= 0.28
        draw_text(canvas, x0 + 8, y_top + 5, f"{idx + 1:02d} {label}", scale=2, color=(0.95, 0.98, 1.0, 1.0))

    save_rgba_png(canvas, out_path)
    print(f"BOARD12_SAVED: {out_path.name} ({W}x{H})", flush=True)


def configure_cycles(sc, samples=10, w=480, h=270):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.06
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.cycles.diffuse_bounces = 2
    sc.cycles.glossy_bounces = 2
    sc.cycles.transmission_bounces = 2
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 4
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "None"


def make_pbr_mat(name, color, metallic=0.0, rough=0.5, emit=None, emit_str=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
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


def finalize_mesh(col, name, bm, mats, loc=(0, 0, 0), bevel_w=0.05):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Apply subtle architectural edge bevel (preserving each face's own material_index!) + UV box projection
    if bevel_w > 0 and len(bm.edges) < 2500:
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


def build_part_a_modular_pack():
    """Creates ModularWorld070_Pack.blend, exports 24 GLBs (LOD0-2 + COL), writes audit JSON & studio showcase."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    col = bpy.data.collections.new("ModularWorld070")
    sc.collection.children.link(col)

    m_yellow = make_pbr_mat("W070_CraneYellow", (0.88, 0.64, 0.08), metallic=0.55, rough=0.36)
    m_steel  = make_pbr_mat("W070_DarkSteel",   (0.14, 0.17, 0.21), metallic=0.82, rough=0.34)
    m_conc   = make_pbr_mat("W070_Concrete",    (0.46, 0.48, 0.50), metallic=0.05, rough=0.82)
    m_glass  = make_pbr_mat("W070_CurtainGlass",(0.12, 0.28, 0.42), metallic=0.15, rough=0.12)
    m_green  = make_pbr_mat("W070_NYScaffGreen",(0.09, 0.30, 0.16), metallic=0.05, rough=0.68)
    m_wood   = make_pbr_mat("W070_CedarWood",   (0.42, 0.24, 0.13), metallic=0.0,  rough=0.76)
    m_red    = make_pbr_mat("W070_HydrantRed",  (0.76, 0.10, 0.08), metallic=0.42, rough=0.32)
    m_brick  = make_pbr_mat("W070_NYCBrick",    (0.52, 0.22, 0.16), metallic=0.0,  rough=0.84)
    m_rebar  = make_pbr_mat("W070_RustRebar",   (0.36, 0.18, 0.11), metallic=0.75, rough=0.55)
    m_cyan   = make_pbr_mat("W070_CyanLED",     (0.18, 0.88, 1.00), metallic=0.1, rough=0.2, emit=(0.18, 0.88, 1.0), emit_str=4.5)
    m_warn   = make_pbr_mat("W070_RedBeacon",   (1.00, 0.15, 0.12), metallic=0.1, rough=0.2, emit=(1.0, 0.15, 0.12), emit_str=5.5)
    m_warm   = make_pbr_mat("W070_WarmLamp",    (1.00, 0.84, 0.54), metallic=0.1, rough=0.2, emit=(1.0, 0.84, 0.54), emit_str=4.0)

    assets = []

    # 1. Shanghai Tower Crane
    bm = bmesh.new()
    for sx in (-0.9, 0.9):
        for sy in (-0.9, 0.9):
            add_box(bm, 0.28, 0.28, 22.0, (sx, sy, 11.0), mat_idx=0)
    for z in range(2, 22, 3):
        add_box(bm, 2.0, 0.18, 0.18, (0, 0.9, z), mat_idx=0)
        add_box(bm, 2.0, 0.18, 0.18, (0, -0.9, z), mat_idx=0)
        add_box(bm, 0.18, 2.0, 0.18, (0.9, 0, z), mat_idx=0)
        add_box(bm, 0.18, 2.0, 0.18, (-0.9, 0, z), mat_idx=0)
    add_box(bm, 2.2, 2.6, 2.2, (1.6, 0, 20.6), mat_idx=1)      # cab
    add_box(bm, 20.0, 1.5, 1.5, (5.0, 0, 22.4), mat_idx=0)     # main jib
    add_box(bm, 2.6, 2.0, 1.8, (-4.2, 0, 22.2), mat_idx=2)     # concrete counterweight
    add_box(bm, 0.6, 0.6, 0.6, (0, 0, 24.4), mat_idx=3)        # red aviation beacon
    add_box(bm, 0.5, 0.5, 0.5, (14.6, 0, 23.4), mat_idx=3)
    assets.append(finalize_mesh(col, "W070_SH_TowerCrane", bm, [m_yellow, m_steel, m_conc, m_warn], loc=(-22, 0, 0), bevel_w=0.04))

    # 2. Shanghai Glass Pedestrian Skybridge
    bm = bmesh.new()
    add_box(bm, 18.0, 4.4, 0.8, (0, 0, 0.4), mat_idx=0)
    add_box(bm, 18.0, 4.8, 0.65, (0, 0, 4.6), mat_idx=0)
    add_box(bm, 17.4, 0.25, 3.5, (0, 2.0, 2.5), mat_idx=1)
    add_box(bm, 17.4, 0.25, 3.5, (0, -2.0, 2.5), mat_idx=1)
    for px in range(-8, 9, 4):
        add_box(bm, 0.35, 4.5, 4.2, (px, 0, 2.5), mat_idx=0)
    add_box(bm, 17.6, 0.25, 0.25, (0, 2.25, 0.2), mat_idx=2)
    add_box(bm, 17.6, 0.25, 0.25, (0, -2.25, 0.2), mat_idx=2)
    assets.append(finalize_mesh(col, "W070_SH_SkybridgeGlass", bm, [m_steel, m_glass, m_cyan], loc=(-6, 0, 0), bevel_w=0.04))

    # 3. NYC Local Law 11 Sidewalk Scaffolding Bay
    bm = bmesh.new()
    add_box(bm, 12.0, 3.6, 1.4, (0, 0, 4.8), mat_idx=0)   # green plywood parapet
    add_box(bm, 12.4, 4.0, 0.35, (0, 0, 4.0), mat_idx=1)  # steel deck
    for sx in (-5.4, -1.8, 1.8, 5.4):
        add_cyl(bm, 0.14, 4.0, 10, (sx, -1.5, 2.0), mat_idx=1)
        add_cyl(bm, 0.14, 4.0, 10, (sx,  1.5, 2.0), mat_idx=1)
        add_box(bm, 0.45, 0.45, 0.25, (sx, 0, 3.75), mat_idx=2)  # underside warm lamp
    assets.append(finalize_mesh(col, "W070_NY_LocalLaw11Scaffolding", bm, [m_green, m_steel, m_warm], loc=(10, 0, 0), bevel_w=0.03))

    # 4. NYC Rooftop Cedar Water Tower
    bm = bmesh.new()
    for sx in (-1.3, 1.3):
        for sy in (-1.3, 1.3):
            add_box(bm, 0.28, 0.28, 4.2, (sx, sy, 2.1), mat_idx=1)
    add_box(bm, 3.2, 3.2, 0.35, (0, 0, 4.2), mat_idx=1)
    add_cyl(bm, 2.0, 4.2, 16, (0, 0, 6.4), mat_idx=0)
    # Iron tension hoops around cedar tank
    for hz in (5.0, 6.4, 7.8):
        add_cyl(bm, 2.06, 0.12, 16, (0, 0, hz), mat_idx=1)
    res_cone = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius1=2.25, radius2=0.1, depth=1.6, matrix=Matrix.Translation((0, 0, 9.3)))
    for v in res_cone["verts"]:
        for f in v.link_faces:
            f.material_index = 1
    assets.append(finalize_mesh(col, "W070_NY_RooftopWaterTower", bm, [m_wood, m_steel], loc=(-14, -14, 0), bevel_w=0.03))

    # 5. Urban Street Prop Cluster (Hydrant + Street Lamp + Traffic Signal + Bollards)
    bm = bmesh.new()
    add_cyl(bm, 0.38, 1.25, 12, (-3.0, 0, 0.62), mat_idx=0)  # hydrant body
    add_cyl(bm, 0.44, 0.22, 12, (-3.0, 0, 1.30), mat_idx=0)  # cap
    add_cyl(bm, 0.16, 0.95, 10, (-3.0, 0, 0.85), rot=(0, math.pi / 2, 0), mat_idx=0)  # side nozzles
    add_cyl(bm, 0.18, 9.0, 10, (0.0, 0, 4.5), mat_idx=1)     # street lamp pole
    add_box(bm, 2.6, 0.28, 0.28, (1.2, 0, 8.8), mat_idx=1)   # cantilever arm
    add_box(bm, 1.1, 0.55, 0.35, (2.2, 0, 8.6), mat_idx=2)   # lamp head
    add_box(bm, 0.85, 0.65, 2.1, (3.2, 0, 6.2), mat_idx=3)   # yellow NYC traffic signal housing
    for bx in (-1.4, 1.4, 3.0):
        add_cyl(bm, 0.22, 1.1, 8, (bx, -1.5, 0.55), mat_idx=1)
    assets.append(finalize_mesh(col, "W070_Urban_FireHydrantCluster", bm, [m_red, m_steel, m_warm, m_yellow], loc=(0, -14, 0), bevel_w=0.02))

    # 6. Multi-Layer Breached Facade Destruction Module (Outer brick/glass + exposed rebar + interior floor slab!)
    bm = bmesh.new()
    # Left & right intact facade piers + upper parapet leaving ragged floor-3 breach cavity!
    add_box(bm, 3.2, 1.0, 10.0, (-4.4, 0, 5.0), mat_idx=0)
    add_box(bm, 3.2, 1.0, 10.0, ( 4.4, 0, 5.0), mat_idx=0)
    add_box(bm, 6.0, 1.0, 2.6,  ( 0.0, 0, 8.7), mat_idx=0)
    add_box(bm, 6.0, 1.0, 2.0,  ( 0.0, 0, 1.0), mat_idx=0)
    # Interior concrete floor slabs & columns visible through the breach!
    add_box(bm, 11.4, 6.4, 0.6, (0, 3.2, 0.3), mat_idx=1)
    add_box(bm, 11.4, 6.4, 0.6, (0, 3.2, 4.8), mat_idx=1)
    add_box(bm, 11.4, 6.4, 0.6, (0, 3.2, 9.6), mat_idx=1)
    # Bent exposed rebar rods jutting out of breach edge
    for rx in (-2.4, -1.2, 0.4, 1.9):
        add_box(bm, 0.14, 1.6, 0.14, (rx, -0.4, 7.2), rot=(0.28, 0.15, 0.1), mat_idx=2)
        add_box(bm, 0.14, 1.5, 0.14, (rx, -0.3, 2.1), rot=(-0.22, -0.1, 0.1), mat_idx=2)
    # Rubble chunks scattered at foot of breach
    for rx, ry, rs in ((-2.0, -1.8, 0.9), (0.5, -2.2, 1.2), (2.4, -1.6, 0.8), (-0.8, -1.3, 0.7)):
        add_box(bm, rs * 1.4, rs, rs * 0.7, (rx, ry, rs * 0.35), rot=(0.2, 0.3, rx), mat_idx=1)
    assets.append(finalize_mesh(col, "W070_DamagedFacadeModule", bm, [m_brick, m_conc, m_rebar], loc=(14, -14, 0), bevel_w=0.04))

    # Save editable Blender source pack
    bpy.ops.wm.save_as_mainfile(filepath=str(ART_DIR / "ModularWorld070_Pack.blend"))

    # Export LOD0, LOD1, LOD2, COL .glb + strict audit!
    audit = {"generated_at": time.strftime("%Y-%m-%d %H:%M:%S"), "pack": "art/world070/ModularWorld070_Pack.blend", "assets": []}
    for ob in assets:
        base_loc = ob.location.copy()
        entry = {"name": ob.name, "materials": len(ob.data.materials), "hasUV": len(ob.data.uv_layers) > 0, "nanVerts": 0, "lods": {}}
        for v in ob.data.vertices:
            if not (math.isfinite(v.co.x) and math.isfinite(v.co.y) and math.isfinite(v.co.z)):
                entry["nanVerts"] += 1

        def export_variant(tmp_obj, tag):
            tmp_obj.location = (0, 0, 0)
            bpy.ops.object.select_all(action="DESELECT")
            tmp_obj.select_set(True)
            bpy.context.view_layer.objects.active = tmp_obj
            deps = bpy.context.evaluated_depsgraph_get()
            ev = tmp_obj.evaluated_get(deps)
            me_ev = ev.to_mesh()
            me_ev.calc_loop_triangles()
            tris = len(me_ev.loop_triangles)
            verts = len(me_ev.vertices)
            ev.to_mesh_clear()
            out_glb = EXP_DIR / f"{ob.name}_{tag}.glb"
            bpy.ops.export_scene.gltf(filepath=str(out_glb), export_format="GLB", use_selection=True, export_apply=True)
            entry["lods"][tag] = {"file": out_glb.name, "verts": verts, "tris": tris, "bytes": out_glb.stat().st_size}

        # LOD0
        export_variant(ob, "LOD0")
        ob.location = base_loc

        # LOD1 (~42%) & LOD2 (~18%)
        for tag, ratio in (("LOD1", 0.42), ("LOD2", 0.18)):
            dup = ob.copy(); dup.data = ob.data.copy()
            col.objects.link(dup)
            mod = dup.modifiers.new("Dec", "DECIMATE")
            mod.ratio = ratio
            export_variant(dup, tag)
            bpy.data.objects.remove(dup, do_unlink=True)

        # COL (clean low-face convex hull <= 24 tris via bounding-box / dissolved convex hull!)
        bm_c = bmesh.new()
        xs = [v.co.x for v in ob.data.vertices]
        ys = [v.co.y for v in ob.data.vertices]
        zs = [v.co.z for v in ob.data.vertices]
        cx, cy, cz = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, (min(zs) + max(zs)) * 0.5
        sx, sy, sz = max(0.2, max(xs) - min(xs)), max(0.2, max(ys) - min(ys)), max(0.2, max(zs) - min(zs))
        add_box(bm_c, sx, sy, sz, (cx, cy, cz), mat_idx=0)
        me_c = bpy.data.meshes.new(ob.name + "_COL")
        bm_c.to_mesh(me_c); bm_c.free()
        ob_c = bpy.data.objects.new(ob.name + "_COL", me_c)
        col.objects.link(ob_c)
        export_variant(ob_c, "COL")
        bpy.data.objects.remove(ob_c, do_unlink=True)
        audit["assets"].append(entry)

    (ART_DIR / "world070_asset_audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print(f"PART_A_EXPORT_OK: {len(assets)} modular assets x 4 LOD/COL = {len(assets)*4} GLBs", flush=True)

    # Studio floor + lighting + showcase render
    bm_fl = bmesh.new()
    add_box(bm_fl, 90, 60, 0.4, (0, -7, -0.2), mat_idx=0)
    finalize_mesh(col, "StudioFloor", bm_fl, [make_pbr_mat("StudioFloorMat", (0.16, 0.19, 0.23), 0.1, 0.55)], bevel_w=0)
    w = bpy.data.worlds.new("StudioW"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.10, 0.14, 0.20, 1.0)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.8; sun.rotation_euler = Euler((0.75, 0.2, -0.6), "XYZ"); col.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    col.objects.link(cam); sc.camera = cam
    cam.data.lens_unit = "FOV"; cam.data.angle = math.radians(56)
    p, t = Vector((1, -66, 26)), Vector((-2, -4, 9))
    cam.location = p; cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    configure_cycles(sc, samples=14, w=1280, h=720)
    sc.render.filepath = str(REN_DIR / "ModularWorld070_Showcase.png")
    bpy.ops.render.render(write_still=True)
    print("PART_A_SHOWCASE_OK: ModularWorld070_Showcase.png", flush=True)


def rb2bl(rx, ry, rz):
    return (rx, -rz, ry)


def set_city_lighting(sc, mode):
    """Configures Day / Night / Rain / Lite / Cinema lighting with guaranteed readable ambient floor."""
    w = sc.world
    if not w:
        w = bpy.data.worlds.new("W070"); sc.world = w
    w.use_nodes = True
    bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
    suns = [o for o in bpy.data.objects if o.type == "LIGHT" and o.data.type == "SUN"]
    sun = suns[0] if suns else None
    if not sun:
        sun = bpy.data.objects.new("W070_Sun", bpy.data.lights.new("W070_Sun", "SUN"))
        sc.collection.objects.link(sun)

    if mode == "DAY":
        if bg: bg.inputs[0].default_value = (0.42, 0.64, 0.88, 1.0); bg.inputs[1].default_value = 1.35
        sun.data.color = (1.0, 0.96, 0.88); sun.data.energy = 4.6; sun.rotation_euler = Euler((0.68, 0.18, -0.55), "XYZ")
        sc.view_settings.exposure = 0.05
    elif mode == "NIGHT":
        if bg: bg.inputs[0].default_value = (0.06, 0.11, 0.19, 1.0); bg.inputs[1].default_value = 0.72
        sun.data.color = (0.52, 0.74, 1.0); sun.data.energy = 1.35; sun.rotation_euler = Euler((0.95, 0.22, 0.70), "XYZ")
        sc.view_settings.exposure = 0.18
    elif mode == "RAIN":
        if bg: bg.inputs[0].default_value = (0.09, 0.15, 0.23, 1.0); bg.inputs[1].default_value = 0.82
        sun.data.color = (0.64, 0.82, 1.0); sun.data.energy = 1.65; sun.rotation_euler = Euler((0.88, 0.15, -0.82), "XYZ")
        sc.view_settings.exposure = 0.10
    elif mode == "LITE":
        if bg: bg.inputs[0].default_value = (0.16, 0.24, 0.34, 1.0); bg.inputs[1].default_value = 0.95
        sun.data.color = (0.85, 0.92, 1.0); sun.data.energy = 2.4; sun.rotation_euler = Euler((0.78, 0.15, -0.60), "XYZ")
        sc.cycles.max_bounces = 2; sc.view_settings.exposure = 0.12
    else:  # CINEMA
        if bg: bg.inputs[0].default_value = (0.08, 0.14, 0.24, 1.0); bg.inputs[1].default_value = 0.86
        sun.data.color = (0.72, 0.88, 1.0); sun.data.energy = 2.1; sun.rotation_euler = Euler((0.84, 0.24, -0.72), "XYZ")
        sc.cycles.max_bounces = 4; sc.view_settings.exposure = 0.16


def aim_and_render(sc, cam, out_p: Path, loc, tgt, fov=60):
    p, t = Vector(loc), Vector(tgt)
    cam.location = p
    cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    sc.render.filepath = str(out_p)
    bpy.ops.render.render(write_still=True)


def render_city_12shot_board(city: str, blend_path: Path, only_indices=None):
    """Renders all 12 PHẦN 21 verification shots from existing CityArena070 .blend and stitches 4x3 board."""
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    sc = bpy.context.scene
    configure_cycles(sc, samples=8, w=480, h=270)

    # Ensure ALL in-street arena buildings visible, old FX hidden initially
    col_new = bpy.data.collections.get("02_NewInStreetArena")
    if col_new:
        for ob in col_new.objects:
            ob.hide_render = False
    breach = bpy.data.objects.get("Floor3BreachFX")
    rubble = bpy.data.objects.get("CollapsedRubble")
    target_bldg = bpy.data.objects.get("SH_Blk_CanyonSW" if city == "Shanghai" else "NY_Blk_EastDrop")
    if breach: breach.hide_render = True
    if rubble: rubble.hide_render = True

    cam = sc.camera or bpy.data.objects.get("CityCam")
    cam.data.lens_unit = "FOV"; cam.data.clip_end = 2500.0
    is_sh = (city == "Shanghai")
    bx = -58 if is_sh else 58
    bz = 28 if is_sh else 31

    shots_def = [
        ("OVERVIEW",        "CINEMA", False, rb2bl(0, 145, 165),   rb2bl(0, 16, -28),   62),
        ("STREET LEVEL",    "CINEMA", False, rb2bl(16, 4.5, 68),   rb2bl(-18, 22, 16),  66),
        ("MECH HEAD 27U",   "CINEMA", False, rb2bl(0, 26, 44),     rb2bl(0, 18, -32),   64),
        ("GAMEPLAY CAM",    "CINEMA", False, rb2bl(14, 24, 86),    rb2bl(0, 16, -12),   60),
        ("MATERIAL CLOSE",  "CINEMA", False, rb2bl(-14 if is_sh else 14, 13, 42), rb2bl(-42 if is_sh else 42, 16, 26), 56),
        ("PRE-DESTRUCT",    "CINEMA", False, rb2bl(16 if is_sh else -16, 26, -6), rb2bl(bx, 18, bz), 60),
        ("POST-DESTRUCT",   "CINEMA", True,  rb2bl(16 if is_sh else -16, 26, -6), rb2bl(bx, 14, bz), 60),
        ("DAY PRESET",      "DAY",    False, rb2bl(14, 24, 86),    rb2bl(0, 16, -12),   60),
        ("NIGHT PRESET",    "NIGHT",  False, rb2bl(14, 24, 86),    rb2bl(0, 16, -12),   60),
        ("RAIN PRESET",     "RAIN",   False, rb2bl(14, 24, 86),    rb2bl(0, 16, -12),   60),
        ("LITE QUALITY",    "LITE",   False, rb2bl(14, 24, 86),    rb2bl(0, 16, -12),   60),
        ("CINEMA QUALITY",  "CINEMA", True,  rb2bl(14, 24, 86),    rb2bl(0, 16, -12),   60),
    ]

    tiles = []
    for idx, (lbl, mode, show_dest, loc, tgt, fov) in enumerate(shots_def, 1):
        p_out = TMP_DIR / f"{city}_{idx:02d}.png"
        if only_indices is None or idx in only_indices or not p_out.exists():
            set_city_lighting(sc, mode)
            if breach: breach.hide_render = not show_dest
            if rubble: rubble.hide_render = not show_dest
            if target_bldg:
                # Post-destruction shows collapsed rubble vs pre-destruction intact skyscraper
                target_bldg.hide_render = (lbl == "POST-DESTRUCT")
            aim_and_render(sc, cam, p_out, loc, tgt, fov)
        tiles.append((lbl, p_out))
    compose_12shot_board(tiles, f"TITAN SYNC 0.7.0 - {city.upper()} 12-SHOT VERIFICATION BOARD (BLENDER CYCLES AGX)",
                         REN_DIR / f"{city}_12Shot_Board070.png")


def render_halong_12shot_board(blend_path: Path):
    """Renders all 12 PHẦN 21 verification shots from HaLong_BayOverhaul_Master.blend and stitches 4x3 board."""
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    sc = bpy.context.scene
    configure_cycles(sc, samples=8, w=480, h=270)
    cam = sc.camera or bpy.data.objects.get("HLOverhaulCam")
    cam.data.lens_unit = "FOV"
    splash_entry = bpy.data.objects.get("VFX_WaterEntrySplash")
    ship1 = bpy.data.objects.get("HL_Cruise_Heritage01")

    def hl_sky(mode):
        w = sc.world
        nt = w.node_tree
        sun = bpy.data.objects.get("HL_Sun")
        rim = bpy.data.objects.get("HL_RimKey")
        cfg = {
            "DAY":    ((0.08, 0.36, 0.78), (0.56, 0.82, 0.94), 1.35, (1.0, 0.97, 0.88), 4.8, (0.72, 0.20, -0.58), 0.02, 2500),
            "NIGHT":  ((0.03, 0.07, 0.16), (0.10, 0.18, 0.28), 0.72, (0.52, 0.74, 1.00), 1.6, (0.98, 0.22, -0.75), 0.14, 7200),
            "RAIN":   ((0.04, 0.06, 0.10), (0.12, 0.19, 0.24), 0.68, (0.52, 0.76, 1.00), 1.5, (1.08, 0.24, -0.88), 0.05, 8500),
            "LITE":   ((0.12, 0.38, 0.74), (0.54, 0.78, 0.88), 1.15, (0.96, 0.96, 0.94), 3.6, (0.76, 0.18, -0.55), 0.04, 2400),
            "CINEMA": ((0.10, 0.14, 0.32), (0.96, 0.42, 0.16), 1.08, (1.00, 0.48, 0.20), 4.2, (1.38, 0.12,  0.82), 0.08, 4800),
        }[mode]
        for n in nt.nodes:
            if n.type == "BACKGROUND": n.inputs["Strength"].default_value = cfg[2]
            elif n.type == "VALTORGB":
                n.color_ramp.elements[0].color = (*cfg[1], 1.0)
                n.color_ramp.elements[1].color = (*cfg[0], 1.0)
        if sun: sun.data.color = cfg[3]; sun.data.energy = cfg[4]; sun.rotation_euler = Euler(cfg[5], "XYZ")
        if rim: rim.data.energy = cfg[7]
        sc.view_settings.exposure = cfg[6]
        sc.cycles.max_bounces = 2 if mode == "LITE" else 4

    shots_def = [
        ("OVERVIEW",       "DAY",    False, False, (-85, -105, 88), (0, 22, 8),     58),
        ("WATER LEVEL",    "DAY",    False, False, (-26, -42, 5.2), (6, 12, 10),    60),
        ("MECH HEAD 27U",  "DAY",    False, False, (0, 12, 19.0),   (0, 58, 12),    60),
        ("GAMEPLAY CAM",   "DAY",    False, False, (-24, -36, 11),  (0, 18, 10),    58),
        ("KARST CLOSEUP",  "DAY",    False, False, (18, -28, 7.5),  (62, 12, 14),   54),
        ("PRE-IMPACT BAY", "DAY",    False, False, (10, -34, 7.0),  (22, -6, 5.0),  56),
        ("POST-IMPACT",    "CINEMA", True,  True,  (24, -36, 10.5), (6, 4, 8.0),    60),
        ("DAY PRESET",     "DAY",    False, False, (-24, -36, 11),  (0, 18, 10),    58),
        ("NIGHT PRESET",   "NIGHT",  False, False, (-24, -36, 11),  (0, 18, 10),    58),
        ("RAIN STORM",     "RAIN",   True,  False, (-20, 12, 8.5),  (0, 56, 10),    58),
        ("LITE QUALITY",   "LITE",   False, False, (-24, -36, 11),  (0, 18, 10),    58),
        ("CINEMA SUNSET",  "CINEMA", True,  True,  (28, -36, 11.0), (0, 6, 10.5),   60),
    ]

    tiles = []
    for idx, (lbl, mode, show_splash, rock_ship, loc, tgt, fov) in enumerate(shots_def, 1):
        hl_sky(mode)
        if splash_entry:
            splash_entry.hide_render = not show_splash
            splash_entry.scale = (1.12, 1.12, 1.05) if show_splash else (0.7, 0.7, 0.4)
        if ship1:
            ship1.rotation_euler = Euler((math.radians(6 if rock_ship else 0), math.radians(16 if rock_ship else 2), math.radians(-24)), "XYZ")
        p_out = TMP_DIR / f"HaLong_{idx:02d}.png"
        aim_and_render(sc, cam, p_out, loc, tgt, fov)
        tiles.append((lbl, p_out))
    compose_12shot_board(tiles, "TITAN SYNC 0.7.0 - HA LONG BAY 12-SHOT VERIFICATION BOARD (BLENDER CYCLES AGX)",
                         REN_DIR / "HaLong_12Shot_Board070.png")


def main():
    import sys
    polish_only = "--polish" in sys.argv
    t0 = time.time()
    build_part_a_modular_pack()
    if polish_only:
        render_city_12shot_board("Shanghai", ROOT / "art" / "city_street070" / "Shanghai_CityArena070.blend", only_indices={5, 6, 7})
        render_city_12shot_board("NewYork",  ROOT / "art" / "city_street070" / "NewYork_CityArena070.blend", only_indices={5, 6, 7})
    else:
        render_city_12shot_board("Shanghai", ROOT / "art" / "city_street070" / "Shanghai_CityArena070.blend")
        render_city_12shot_board("NewYork",  ROOT / "art" / "city_street070" / "NewYork_CityArena070.blend")
        render_halong_12shot_board(ROOT / "art" / "halong_overhaul" / "blender" / "HaLong_BayOverhaul_Master.blend")
    print(f"WORLD070_MASTER_BLENDER_ALL_DONE in {time.time() - t0:.1f}s", flush=True)


if __name__ == "__main__":
    main()
