"""
TITAN SYNC ALPHA 0.8.0 — 3 NEW CITIES BLENDER SCENES (TOKYO, HONG KONG, SAN FRANCISCO),
6x 20-SHOT VERIFICATION BOARDS (+10 HA LONG MARITIME SHOTS) & FLYTHROUGH VIDEO (GIAI ĐOẠN 14-16 & 24)
Runs sequentially in single Blender 5.3 process (--background --threads 4 --factory-startup).
Outputs:
  * art/world080/{Tokyo,HongKong,SanFrancisco}_City080.blend
  * renders/world080/{Tokyo,HongKong,SanFrancisco}_Hero080.png + ThreeNewCities_Showcase080.png
  * renders/world080/{Shanghai,NewYork,Tokyo,HongKong,SanFrancisco}_20Shot_Board080.png (5x4 labeled grid)
  * renders/world080/HaLong_30Shot_Board080.png (6x5 labeled grid: 20 core + 10 maritime shots!)
  * renders/world080/LivingWorld080_NewCities_Flythrough.mp4 (24f @ 24fps H.264 showcase!)
"""
import math
import random
import shutil
import time
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

ROOT = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_LIVINGWORLD080")
ART_DIR = ROOT / "art" / "world080"
REN_DIR = ROOT / "renders" / "world080"
TMP_DIR = REN_DIR / "_tmp20"
for d in (ART_DIR, REN_DIR, TMP_DIR):
    d.mkdir(parents=True, exist_ok=True)


FONT_5X7 = {
    "A":["01110","10001","10001","11111","10001","10001","10001"],
    "B":["11110","10001","10001","11110","10001","10001","11110"],
    "C":["01111","10000","10000","10000","10000","10000","01111"],
    "D":["11110","10001","10001","10001","10001","10001","11110"],
    "E":["11111","10000","10000","11110","10000","10000","11111"],
    "F":["11111","10000","10000","11110","10000","10000","10000"],
    "G":["01111","10000","10000","10111","10001","10001","01110"],
    "H":["10001","10001","10001","11111","10001","10001","10001"],
    "I":["11111","00100","00100","00100","00100","00100","11111"],
    "J":["00111","00010","00010","00010","10010","10010","01100"],
    "K":["10001","10010","10100","11000","10100","10010","10001"],
    "L":["10000","10000","10000","10000","10000","10000","11111"],
    "M":["10001","11011","10101","10101","10001","10001","10001"],
    "N":["10001","11001","10101","10011","10001","10001","10001"],
    "O":["01110","10001","10001","10001","10001","10001","01110"],
    "P":["11110","10001","10001","11110","10000","10000","10000"],
    "Q":["01110","10001","10001","10001","10101","10010","01101"],
    "R":["11110","10001","10001","11110","10100","10010","10001"],
    "S":["01111","10000","10000","01110","00001","00001","11110"],
    "T":["11111","00100","00100","00100","00100","00100","00100"],
    "U":["10001","10001","10001","10001","10001","10001","01110"],
    "V":["10001","10001","10001","10001","10001","01010","00100"],
    "W":["10001","10001","10001","10101","10101","11011","10001"],
    "X":["10001","10001","01010","00100","01010","10001","10001"],
    "Y":["10001","10001","01010","00100","00100","00100","00100"],
    "Z":["11111","00001","00010","00100","01000","10000","11111"],
    "0":["01110","10011","10101","10101","11001","10001","01110"],
    "1":["00100","01100","00100","00100","00100","00100","01110"],
    "2":["01110","10001","00001","00110","01000","10000","11111"],
    "3":["11110","00001","00001","01110","00001","00001","11110"],
    "4":["00010","00110","01010","10010","11111","00010","00010"],
    "5":["11111","10000","11110","00001","00001","10001","01110"],
    "6":["01110","10000","11110","10001","10001","10001","01110"],
    "7":["11111","00001","00010","00100","01000","01000","01000"],
    "8":["01110","10001","10001","01110","10001","10001","01110"],
    "9":["01110","10001","10001","01111","00001","00001","01110"],
    " ":["00000"]*7, "-": ["00000","00000","00000","11111","00000","00000","00000"],
    ".":["00000","00000","00000","00000","00000","01100","01100"],
    "(":["00010","00100","01000","01000","01000","00100","00010"],
    ")":["01000","00100","00010","00010","00010","00100","01000"],
}


def draw_text(buf, x0, y0, text, scale=2, color=(0.95, 0.98, 1.0, 1.0)):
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
    im = bpy.data.images.new(name=out_path.stem, width=w, height=h, alpha=False, float_buffer=False)
    im.pixels.foreach_set(buf.ravel())
    im.filepath_raw = str(out_path); im.file_format = "PNG"; im.save()
    bpy.data.images.remove(im)


def compose_board(tile_entries, title_text: str, out_path: Path, cols=5, rows=4, tw=320, th=180):
    header_h, pad = 42, 4
    W = cols * tw + (cols + 1) * pad
    H = header_h + rows * th + (rows + 1) * pad
    canvas = np.zeros((H, W, 4), dtype=np.float32)
    canvas[:, :, 0] = 0.04; canvas[:, :, 1] = 0.06; canvas[:, :, 2] = 0.10; canvas[:, :, 3] = 1.0
    canvas[H - header_h:H, :, 0] = 0.02; canvas[H - header_h:H, :, 1] = 0.04; canvas[H - header_h:H, :, 2] = 0.07
    draw_text(canvas, 14, 12, title_text, scale=2, color=(0.24, 0.90, 1.0, 1.0))

    for idx, (label, path) in enumerate(tile_entries[: cols * rows]):
        r, c = idx // cols, idx % cols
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
        cap_h = 20
        canvas[y_bot + th - cap_h:y_bot + th, x0:x0 + tw, :3] *= 0.28
        draw_text(canvas, x0 + 6, y_top + 4, f"{idx + 1:02d} {label}", scale=2, color=(0.95, 0.98, 1.0, 1.0))

    save_rgba_png(canvas, out_path)
    print(f"BOARD_SAVED: {out_path.name} ({W}x{H}, {len(tile_entries)} shots)", flush=True)


def rb2bl(rx, ry, rz):
    return (rx, -rz, ry)


def configure_cycles(sc, samples=5, w=320, h=180):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.08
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


def link_mesh(col, name, bm, mats, loc=(0, 0, 0)):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new(name, me); ob.location = loc
    col.objects.link(ob)
    return ob


def add_titan_boss_proxies(col, mech_loc, boss_loc):
    m_titan = make_mat("P080_Titan", (0.19, 0.44, 0.62), 0.72, 0.34)
    m_joint = make_mat("P080_Joint", (0.14, 0.18, 0.24), 0.80, 0.40)
    m_core  = make_mat("P080_Core",  (0.18, 0.90, 1.00), 0.1, 0.2, emit=(0.18, 0.90, 1.0), emit_str=6.0)
    m_kaiju = make_mat("P080_Kaiju", (0.34, 0.20, 0.24), 0.15, 0.58)
    m_maw   = make_mat("P080_Maw",   (0.24, 0.96, 1.00), 0.1, 0.2, emit=(0.24, 0.96, 1.0), emit_str=6.5)

    bm = bmesh.new()
    for s in (-1, 1):
        add_box(bm, 3.6, 5.2, 2.2, (s * 3.4, 0.3, 1.1), mat_idx=0)
        add_box(bm, 3.2, 3.5, 10.2,(s * 3.5, 0.0, 7.2), mat_idx=0)
        add_box(bm, 4.8, 5.0, 4.8, (s * 7.0, 0.0, 21.8), mat_idx=0)
        add_box(bm, 3.0, 3.2, 10.4,(s * 7.5, -0.3, 14.5), mat_idx=1)
    add_box(bm, 9.6, 5.2, 3.2, (0, 0, 13.5), mat_idx=1)
    add_box(bm, 11.4, 6.2, 8.8,(0, 0, 19.6), mat_idx=0)
    add_box(bm, 3.2, 0.8, 3.2, (0, 3.2, 19.6), mat_idx=2)
    add_box(bm, 3.8, 3.8, 3.4, (0, 0.4, 25.4), mat_idx=0)
    add_box(bm, 2.8, 0.6, 1.0, (0, 2.3, 25.5), mat_idx=2)
    link_mesh(col, "TitanProxy080", bm, [m_titan, m_joint, m_core], loc=mech_loc)

    bm = bmesh.new()
    add_box(bm, 22, 24, 17, (0, 0, 17), mat_idx=0)
    add_box(bm, 11, 13, 10, (0, 16, 23), mat_idx=0)
    add_box(bm, 7.5, 2, 3.5,(0, 22.5, 22), mat_idx=1)
    for s in (-1, 1):
        add_box(bm, 7, 8, 18, (s * 13, 5, 10), mat_idx=0)
        add_box(bm, 6, 8, 15, (s * 10, -8, 8), mat_idx=0)
    link_mesh(col, "BossProxy080", bm, [m_kaiju, m_maw], loc=boss_loc)


def set_lighting(sc, mode):
    w = sc.world or bpy.data.worlds.new("W080"); sc.world = w; w.use_nodes = True
    bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
    suns = [o for o in bpy.data.objects if o.type == "LIGHT" and o.data.type == "SUN"]
    sun = suns[0] if suns else bpy.data.objects.new("Sun080", bpy.data.lights.new("Sun080", "SUN"))
    if sun.name not in sc.collection.objects: sc.collection.objects.link(sun)

    cfg = {
        "DAY":      ((0.40, 0.62, 0.86), 1.35, (1.00, 0.96, 0.88), 4.4, (0.68, 0.18, -0.55), 0.05),
        "NIGHT":    ((0.06, 0.11, 0.20), 0.72, (0.52, 0.74, 1.00), 1.4, (0.95, 0.22,  0.70), 0.18),
        "BLACKOUT": ((0.03, 0.05, 0.09), 0.48, (0.38, 0.56, 0.86), 0.9, (1.05, 0.20,  0.80), 0.10),
        "STORM":    ((0.08, 0.14, 0.22), 0.78, (0.62, 0.80, 1.00), 1.6, (0.88, 0.15, -0.82), 0.12),
        "SUNSET":   ((0.28, 0.20, 0.26), 1.08, (1.00, 0.52, 0.24), 3.8, (1.32, 0.14,  0.78), 0.08),
        "LITE":     ((0.18, 0.26, 0.36), 0.95, (0.86, 0.92, 1.00), 2.5, (0.76, 0.16, -0.60), 0.10),
    }[mode]
    if bg: bg.inputs[0].default_value = (*cfg[0], 1.0); bg.inputs[1].default_value = cfg[1]
    sun.data.color = cfg[2]; sun.data.energy = cfg[3]; sun.rotation_euler = Euler(cfg[4], "XYZ")
    sc.view_settings.exposure = cfg[5]


def aim_render(sc, cam, out_p: Path, loc, tgt, fov=60):
    p, t = Vector(loc), Vector(tgt)
    cam.location = p
    cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    sc.render.filepath = str(out_p)
    bpy.ops.render.render(write_still=True)


def add_flood_and_destruction_helpers(sc, col, target_bx, target_bz, base_y=0.0):
    """Adds toggleable Flood Plane, Local Breach Glow & Rubble Pile so 20-shot boards show real states."""
    m_flood  = make_mat("F080_FloodWater", (0.10, 0.24, 0.28), 0.05, 0.06)
    m_breach = make_mat("F080_BreachGlow", (1.00, 0.52, 0.16), 0.0, 0.3, emit=(1.0, 0.52, 0.16), emit_str=5.5)
    m_rubble = make_mat("F080_RubbleConc", (0.36, 0.38, 0.40), 0.05, 0.85)
    m_rescue = make_mat("F080_RescueRed",  (0.95, 0.18, 0.16), 0.1, 0.2, emit=(0.95, 0.18, 0.16), emit_str=6.0)

    bm = bmesh.new(); add_box(bm, 320, 320, 0.3, rb2bl(0, base_y + 2.4, 0), mat_idx=0)
    fl = link_mesh(col, "DynamicFloodPlane080", bm, [m_flood]); fl.hide_render = True

    bm = bmesh.new(); add_box(bm, 4.5, 11, 8.5, rb2bl(target_bx, base_y + 14, target_bz), mat_idx=0)
    br = link_mesh(col, "LocalBreach080", bm, [m_breach]); br.hide_render = True

    bm = bmesh.new(); rng = random.Random(808)
    for _ in range(16):
        add_box(bm, rng.uniform(3, 9), rng.uniform(3, 9), rng.uniform(2, 6),
                rb2bl(target_bx + rng.uniform(-12, 12), base_y + rng.uniform(1, 5), target_bz + rng.uniform(-12, 12)),
                (rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, 3)), mat_idx=0)
    rb = link_mesh(col, "CollapsedRubble080", bm, [m_rubble]); rb.hide_render = True

    bm = bmesh.new()
    for rx, rz in ((-24, 52), (24, 48), (-28, 36)):
        add_box(bm, 2.6, 6.2, 2.4, rb2bl(rx, base_y + 1.2, rz), mat_idx=0)
        add_box(bm, 2.0, 0.5, 0.5, rb2bl(rx, base_y + 2.7, rz), mat_idx=1)
    ev = link_mesh(col, "EvacRescueUnits080", bm, [make_mat("F080_AmbW", (0.9, 0.92, 0.95), 0.1, 0.35), m_rescue])
    ev.hide_render = True
    return fl, br, rb, ev


def build_new_city_blend(city: str):
    """Builds authentic Tokyo, Hong Kong or San Francisco Blender 5.3 scene & renders Hero shot."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    col = bpy.data.collections.new(f"City080_{city}"); sc.collection.children.link(col)
    rng = random.Random(8000 + len(city) * 31)

    m_road  = make_mat(f"{city}_Road",  (0.08, 0.10, 0.14), 0.15, 0.14)
    m_white = make_mat(f"{city}_White", (0.90, 0.94, 0.98), 0.05, 0.50)
    m_steel = make_mat(f"{city}_Steel", (0.20, 0.24, 0.30), 0.72, 0.36)
    m_warm  = make_mat(f"{city}_WarmW", (1.00, 0.86, 0.56), 0.05, 0.20, emit=(1.0, 0.86, 0.56), emit_str=4.2)
    m_cyan  = make_mat(f"{city}_CyanN", (0.16, 0.88, 1.00), 0.05, 0.20, emit=(0.16, 0.88, 1.0), emit_str=5.5)
    m_red   = make_mat(f"{city}_RedN",  (1.00, 0.20, 0.38), 0.05, 0.20, emit=(1.0, 0.20, 0.38), emit_str=5.5)
    m_amb   = make_mat(f"{city}_AmbN",  (1.00, 0.62, 0.20), 0.05, 0.20, emit=(1.0, 0.62, 0.20), emit_str=5.0)
    m_glass = make_mat(f"{city}_Glass", (0.10, 0.20, 0.34), 0.30, 0.15)
    m_sea   = make_mat(f"{city}_Sea",   (0.06, 0.28, 0.36), 0.08, 0.08)
    m_grass = make_mat(f"{city}_Grass", (0.12, 0.34, 0.18), 0.00, 0.82)
    m_sak   = make_mat(f"{city}_Sakura",(0.92, 0.58, 0.74), 0.00, 0.72)
    m_org   = make_mat(f"{city}_Bridge",(0.78, 0.24, 0.12), 0.55, 0.38)
    m_ferry = make_mat(f"{city}_FerryG",(0.10, 0.46, 0.30), 0.35, 0.38)

    hero_bldg = None
    if city == "Tokyo":
        bm = bmesh.new()
        add_box(bm, 360, 320, 2.0, rb2bl(0, -1.0, 0), mat_idx=0)
        add_box(bm, 1400, 600, 2.0, rb2bl(0, -2.5, -420), mat_idx=1)
        for k in range(-5, 6):
            add_box(bm, 4.2, 6.2, 0.15, rb2bl(k * 5.2, 0.1, k * 5.2), (0, 0, math.pi / 4), mat_idx=2)
            add_box(bm, 4.2, 6.2, 0.15, rb2bl(k * 5.2, 0.1, -k * 5.2), (0, 0, -math.pi / 4), mat_idx=2)
        link_mesh(col, "Tokyo_Ground", bm, [m_road, m_sea, m_white])
        # Elevated railway viaduct + 4-car Yamanote train
        bm = bmesh.new()
        add_box(bm, 290, 11, 2.8, rb2bl(0, 40, -28), mat_idx=0)
        for px in (-116, -44, 44, 116): add_box(bm, 3.8, 4.6, 38.5, rb2bl(px, 19.2, -28), mat_idx=0)
        for ci in range(4):
            add_box(bm, 15.5, 3.4, 3.6, rb2bl(-55 + ci * 17, 43.4, -28), mat_idx=1)
            add_box(bm, 14.0, 3.6, 1.3, rb2bl(-55 + ci * 17, 43.8, -28), mat_idx=2)
        link_mesh(col, "Tokyo_ElevatedRail", bm, [m_steel, m_white, m_warm])
        # Shinjuku/Shibuya Towers + Sakura park
        for idx, (cx, cz, sx, sy, sz, face, neon_i) in enumerate([
            (-60, 58, 34, 88, 36, 1, 2), (60, 58, 34, 96, 36, -1, 3),
            (-60, -76, 34, 80, 36, 1, 3), (60, -76, 34, 104, 36, -1, 2),
            (-134, 44, 28, 28, 44, 1, 2), (134, 44, 28, 32, 44, -1, 3),
            (-134, -72, 30, 74, 42, 1, 3), (134, -72, 30, 82, 42, -1, 2),
        ]):
            bm = bmesh.new()
            add_box(bm, sx, sz, sy, rb2bl(cx, sy * 0.5, cz), mat_idx=0)
            fx = cx + face * (sx * 0.5 + 0.4)
            add_box(bm, 0.8, 2.4, 18, rb2bl(fx + face * 0.6, 20, cz + 6), mat_idx=neon_i)
            add_box(bm, 0.8, 2.2, 14, rb2bl(fx + face * 0.6, 38, cz - 7), mat_idx=3 if neon_i == 2 else 2)
            for fl in range(2, int(sy // 6)):
                for wk in (-2, 0, 2):
                    if rng.random() < 0.68:
                        add_box(bm, 0.4, 3.8, 2.2, rb2bl(fx, fl * 6, cz + wk * 5.2), mat_idx=1)
            ob = link_mesh(col, f"TK_Tower_{idx}", bm, [m_glass, m_warm, m_red, m_cyan])
            if idx == 0: hero_bldg = ob
        bm = bmesh.new()
        add_box(bm, 36, 28, 0.4, rb2bl(-60, 0.2, 104), mat_idx=0)
        for tx, tz in ((-70, 98), (-50, 98), (-70, 110), (-50, 110)):
            add_box(bm, 5.2, 5.2, 5.0, rb2bl(tx, 6.2, tz), mat_idx=1)
        link_mesh(col, "Tokyo_SakuraPark", bm, [m_grass, m_sak])
        add_titan_boss_proxies(col, rb2bl(0, 0, 42), rb2bl(0, 0, -24))
        target_bx, target_bz, base_y = -60, 58, 0.0
        hero_cam, hero_tgt, hero_mode = rb2bl(16, 26, 98), rb2bl(0, 20, -26), "NIGHT"

    elif city == "HongKong":
        bm = bmesh.new()
        add_box(bm, 1600, 700, 2.0, rb2bl(0, -1.5, -430), mat_idx=0)  # Victoria Harbour water
        add_box(bm, 360, 240, 2.0, rb2bl(0, -1.0, 35), mat_idx=1)     # Waterfront & city deck
        # Ferry terminal & Star Ferry boat
        add_box(bm, 48, 22, 8.5, rb2bl(-54, 4.2, -72), mat_idx=2)
        add_box(bm, 52, 24, 1.4, rb2bl(-54, 9.2, -72), mat_idx=3)
        add_box(bm, 9.5, 24, 3.8, rb2bl(-20, 1.6, -112), mat_idx=2)
        add_box(bm, 9.8, 24.4, 1.5, rb2bl(-20, 0.4, -112), mat_idx=3)
        link_mesh(col, "HK_HarbourDeck", bm, [m_sea, m_road, m_white, m_ferry])
        # Dense towers + triangular X-braced glass landmark + overhead walkway + mountain backdrop!
        for idx, (cx, cz, sx, sy, sz, face, neon_i) in enumerate([
            (-58, -20, 34, 96, 34, 1, 2), (58, -20, 34, 114, 34, -1, 3),
            (-58, 36, 32, 88, 36, 1, 3), (58, 36, 32, 92, 36, -1, 2),
            (-134, 8, 28, 76, 54, 1, 2), (134, 8, 28, 84, 54, -1, 3),
        ]):
            bm = bmesh.new()
            add_box(bm, sx, sz, sy, rb2bl(cx, sy * 0.5, cz), mat_idx=0)
            fx = cx + face * (sx * 0.5 + 0.4)
            add_box(bm, 5.2, 0.8, 3.2, rb2bl(fx + face * 2.6, 15, cz + 7), mat_idx=neon_i)
            add_box(bm, 4.8, 0.8, 2.8, rb2bl(fx + face * 2.4, 25, cz - 7), mat_idx=3)
            for fl in range(2, int(sy // 5.5)):
                for wk in (-2, 0, 2):
                    if rng.random() < 0.72:
                        add_box(bm, 0.4, 3.5, 2.0, rb2bl(fx, fl * 5.5, cz + wk * 4.8), mat_idx=1)
            ob = link_mesh(col, f"HK_Tower_{idx}", bm, [m_glass, m_warm, m_cyan, m_amb])
            if idx == 0: hero_bldg = ob
        bm = bmesh.new()
        add_box(bm, 84, 6.2, 1.4, rb2bl(0, 39.2, 8), mat_idx=0)
        add_box(bm, 84, 6.6, 0.9, rb2bl(0, 44.0, 8), mat_idx=0)
        add_box(bm, 82, 0.5, 0.5, rb2bl(0, 38.6, 5.0), mat_idx=1)
        for hx, hz, hw, hh, hd in ((-110, 148, 120, 68, 72), (0, 162, 150, 96, 80), (115, 146, 120, 76, 74)):
            add_box(bm, hw, hd, hh, rb2bl(hx, hh * 0.5, hz), mat_idx=2)
        link_mesh(col, "HK_WalkwayAndPeak", bm, [m_steel, m_cyan, m_grass])
        add_titan_boss_proxies(col, rb2bl(0, 0, -56), rb2bl(0, -4, -108))
        target_bx, target_bz, base_y = -58, -20, 0.0
        hero_cam, hero_tgt, hero_mode = rb2bl(24, 24, -158), rb2bl(0, 24, 10), "NIGHT"

    else:  # SanFrancisco (Steep sloped hill + Victorian row houses + International Orange suspension bridge!)
        def sf_y(z):
            if z <= -95: return 0.0
            u = max(0.0, min(1.0, (z + 95.0) / 210.0))
            return 24.5 * (u * u * (3.0 - 2.0 * u))

        bm = bmesh.new()
        add_box(bm, 1800, 700, 2.0, rb2bl(0, -2.0, -450), mat_idx=0)  # Bay water
        add_box(bm, 340, 46, 2.5, rb2bl(0, -1.2, -108), mat_idx=1)    # Embarcadero Pier
        for i in range(14):
            z0 = -95 + i * 15.0; z1 = z0 + 15.0; zm = (z0 + z1) * 0.5
            y0, y1 = sf_y(z0), sf_y(z1); ym = (y0 + y1) * 0.5
            pitch = math.atan2(y1 - y0, z1 - z0)
            seg_len = math.hypot(z1 - z0, y1 - y0) + 0.8
            add_box(bm, 340, seg_len, 3.6, rb2bl(0, ym - 1.8, zm), (-pitch, 0, 0), mat_idx=1)
            add_box(bm, 76, seg_len, 0.25, rb2bl(0, ym + 0.1, zm), (-pitch, 0, 0), mat_idx=2)
        link_mesh(col, "SF_SlopedHill", bm, [m_sea, m_steel, m_road])

        # Colorful Victorian row houses stepping up slope + Financial pyramid tower
        vic_mats = [
            make_mat("SF_V1", (0.76, 0.42, 0.34), 0.05, 0.72),
            make_mat("SF_V2", (0.46, 0.60, 0.52), 0.05, 0.72),
            make_mat("SF_V3", (0.84, 0.76, 0.62), 0.05, 0.72),
            make_mat("SF_V4", (0.36, 0.48, 0.58), 0.05, 0.72),
        ]
        for row_i in range(6):
            rz = -62 + row_i * 30
            by = sf_y(rz)
            for s_i, side in enumerate((-1, 1)):
                rx = side * 56
                is_fin = (row_i <= 1 and side == 1)
                bh = 86 if is_fin else (28 + (row_i % 3) * 8)
                bm = bmesh.new()
                add_box(bm, 30, 24, bh + 12, rb2bl(rx, by + bh * 0.5 - 6, rz), mat_idx=0)
                if is_fin and row_i == 0:
                    add_box(bm, 20, 18, 28, rb2bl(rx, by + bh + 14, rz), mat_idx=0)
                    add_box(bm, 10, 10, 24, rb2bl(rx, by + bh + 38, rz), mat_idx=0)
                fx = rx - side * 15.6
                add_box(bm, 1.4, 9.0, bh * 0.55, rb2bl(fx, by + bh * 0.48, rz), mat_idx=1)
                mat_list = [m_white if is_fin else vic_mats[(row_i + s_i) % 4], m_warm]
                ob = link_mesh(col, f"SF_Blk_{row_i}_{s_i}", bm, mat_list)
                if row_i == 2 and side == -1: hero_bldg = ob

        # Iconic International Orange Art Deco Suspension Bridge!
        bm = bmesh.new()
        add_box(bm, 420, 16, 3.8, rb2bl(0, 38, -195), mat_idx=1)
        for tx in (-110, 110):
            add_box(bm, 5.5, 5.5, 118, rb2bl(tx, 59, -187), mat_idx=0)
            add_box(bm, 5.5, 5.5, 118, rb2bl(tx, 59, -203), mat_idx=0)
            for cy in (58, 84, 110): add_box(bm, 4.8, 20, 4.2, rb2bl(tx, cy, -195), mat_idx=0)
        for si in range(-9, 10):
            x = si * 11; u = x / 110.0; cy = 44 + 72 * (u * u)
            add_box(bm, 12.2, 1.4, 1.4, rb2bl(x, cy, -187), mat_idx=0)
            add_box(bm, 12.2, 1.4, 1.4, rb2bl(x, cy, -203), mat_idx=0)
            add_box(bm, 0.6, 0.6, max(2, cy - 38), rb2bl(x, (cy + 38) * 0.5, -187), mat_idx=0)
        link_mesh(col, "SF_SuspensionBridge", bm, [m_org, m_steel])
        add_titan_boss_proxies(col, rb2bl(0, sf_y(36), 36), rb2bl(0, sf_y(-32), -32))
        target_bx, target_bz, base_y = -56, -2, sf_y(-2)
        hero_cam, hero_tgt, hero_mode = rb2bl(16, sf_y(84) + 28, 88), rb2bl(0, 26, -155), "SUNSET"

    fl, br, rb, ev = add_flood_and_destruction_helpers(sc, col, target_bx, target_bz, base_y)
    cam = bpy.data.objects.new("Cam080", bpy.data.cameras.new("Cam080"))
    col.objects.link(cam); sc.camera = cam
    cam.data.lens_unit = "FOV"; cam.data.clip_end = 3000.0

    # Save editable Blender scene
    blend_out = ART_DIR / f"{city}_City080.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))

    # Render Hero 960x540 Shot
    set_lighting(sc, hero_mode)
    configure_cycles(sc, samples=10, w=960, h=540)
    aim_render(sc, cam, REN_DIR / f"{city}_Hero080.png", hero_cam, hero_tgt, fov=62)
    print(f"HERO_CITY_OK: {city}_Hero080.png", flush=True)

    # Render all 20 GIAI ĐOẠN 24 Verification Shots -> 5x4 labeled board!
    configure_cycles(sc, samples=4, w=320, h=180)
    by = base_y
    is_sf = (city == "SanFrancisco")
    st_cam = rb2bl(18, 28.0, 68) if is_sf else rb2bl(18, by + 5.5, 68)
    st_tgt = rb2bl(-16, 26.0, 0) if is_sf else rb2bl(-16, by + 22, 0)
    eye_cam = rb2bl(0, 44.0, 22) if is_sf else rb2bl(0, by + 26, 34)
    eye_tgt = rb2bl(0, 20.0, -70) if is_sf else rb2bl(0, by + 18, -50)
    dst_cam = rb2bl(14, 34.0, 24) if is_sf else rb2bl(18, by + 24, target_bz - 28)
    aft_cam = rb2bl(18, 36.0, 26) if is_sf else rb2bl(24, by + 26, target_bz - 32)
    shots_20 = [
        ("AERIAL",       hero_mode, False, False, False, False, False, rb2bl(0, by + 135, 160),   rb2bl(0, by + 14, -40), 62),
        ("STREET LVL",   hero_mode, False, False, False, False, False, st_cam,                    st_tgt,               64),
        ("MECH EYE 27U", hero_mode, False, False, False, False, False, eye_cam,                   eye_tgt,              64),
        ("GAMEPLAY CAM", hero_mode, False, False, False, False, False, hero_cam,                  hero_tgt,             60),
        ("ARCH CLOSE",   hero_mode, False, False, False, False, False, rb2bl(26, by + 32, 30),    rb2bl(-56, by + 36, -10), 54),
        ("MAT CLOSE",    hero_mode, False, False, False, False, False, rb2bl(-20, by + 12, 42),   rb2bl(-56, by + 16, 20), 52),
        ("TRAFFIC",      hero_mode, False, False, False, True,  False, rb2bl(16, by + 18, 76),    rb2bl(0, by + 6, 36),   58),
        ("EVACUATION",   "NIGHT",   False, False, False, True,  False, rb2bl(-8, by + 14, 72),    rb2bl(-24, by + 6, 40), 58),
        ("WEATHER",      "STORM",   False, False, False, False, False, hero_cam,                  hero_tgt,             60),
        ("NIGHT",        "NIGHT",   False, False, False, False, False, hero_cam,                  hero_tgt,             60),
        ("BLACKOUT",     "BLACKOUT",False, False, False, True,  False, hero_cam,                  hero_tgt,             60),
        ("FLOOD",        "STORM",   True,  False, False, True,  False, rb2bl(18, by + 16, 78),    rb2bl(0, by + 4, 0),    60),
        ("PRE-DESTR",    hero_mode, False, False, False, False, False, dst_cam,                   rb2bl(target_bx, by + 18, target_bz), 58),
        ("LOCAL DMG",    hero_mode, False, True,  False, False, False, dst_cam,                   rb2bl(target_bx, by + 16, target_bz), 58),
        ("PART COLL",    hero_mode, False, True,  True,  False, False, dst_cam,                   rb2bl(target_bx, by + 14, target_bz), 58),
        ("FULL DESTR",   hero_mode, False, True,  True,  False, True,  dst_cam,                   rb2bl(target_bx, by + 12, target_bz), 58),
        ("AFTERMATH",    "SUNSET",  False, False, True,  True,  True,  aft_cam,                   rb2bl(target_bx, by + 10, target_bz), 60),
        ("LITE",         "LITE",    False, False, False, False, False, hero_cam,                  hero_tgt,             60),
        ("BALANCED",     "DAY",     False, False, False, False, False, hero_cam,                  hero_tgt,             60),
        ("CINEMA",       hero_mode, False, True,  False, True,  False, hero_cam,                  hero_tgt,             60),
    ]
    tiles = []
    for idx, (lbl, mode, show_fl, show_br, show_rb, show_ev, hide_hb, loc, tgt, fov) in enumerate(shots_20, 1):
        set_lighting(sc, mode)
        fl.hide_render = not show_fl; br.hide_render = not show_br
        rb.hide_render = not show_rb; ev.hide_render = not show_ev
        if hero_bldg: hero_bldg.hide_render = hide_hb
        p_out = TMP_DIR / f"{city}_{idx:02d}.png"
        aim_render(sc, cam, p_out, loc, tgt, fov)
        tiles.append((lbl, p_out))
    compose_board(tiles, f"TITAN SYNC 0.8.0 - {city.upper()} 20-SHOT VERIFICATION BOARD (BLENDER RENDER)",
                  REN_DIR / f"{city}_20Shot_Board080.png", cols=5, rows=4, tw=320, th=180)


def render_existing_city_20shots(city: str, blend_path: Path):
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    sc = bpy.context.scene
    col = sc.collection
    col_new = bpy.data.collections.get("02_NewInStreetArena")
    if col_new:
        for ob in col_new.objects: ob.hide_render = False
    is_sh = (city == "Shanghai")
    bx, bz = (-58 if is_sh else 58), (28 if is_sh else 31)
    hero_bldg = bpy.data.objects.get("SH_Blk_CanyonSW" if is_sh else "NY_Blk_EastDrop")
    old_br = bpy.data.objects.get("Floor3BreachFX")
    old_rb = bpy.data.objects.get("CollapsedRubble")
    if old_br: old_br.hide_render = True
    if old_rb: old_rb.hide_render = True

    fl, br, rb, ev = add_flood_and_destruction_helpers(sc, col, bx, bz, 0.0)
    cam = sc.camera or bpy.data.objects.get("CityCam")
    cam.data.lens_unit = "FOV"; cam.data.clip_end = 2500.0
    configure_cycles(sc, samples=4, w=320, h=180)

    hero_cam, hero_tgt = rb2bl(14, 24, 86), rb2bl(0, 16, -12)
    dest_cam = rb2bl(18 if is_sh else -18, 26, -6)
    shots_20 = [
        ("AERIAL",       "NIGHT",   False, False, False, False, False, rb2bl(0, 145, 165),   rb2bl(0, 16, -28), 62),
        ("STREET LVL",   "NIGHT",   False, False, False, False, False, rb2bl(16, 4.5, 68),   rb2bl(-18, 22, 16), 66),
        ("MECH EYE 27U", "NIGHT",   False, False, False, False, False, rb2bl(0, 26, 44),     rb2bl(0, 18, -32), 64),
        ("GAMEPLAY CAM", "NIGHT",   False, False, False, False, False, hero_cam,             hero_tgt,          60),
        ("ARCH CLOSE",   "DAY",     False, False, False, False, False, rb2bl(24 if is_sh else -24, 34, 48), rb2bl(bx, 38, bz), 56),
        ("MAT CLOSE",    "NIGHT",   False, False, False, False, False, rb2bl(-14 if is_sh else 14, 13, 42), rb2bl(-42 if is_sh else 42, 16, 26), 56),
        ("TRAFFIC",      "DAY",     False, False, False, True,  False, rb2bl(16, 16, 74),    rb2bl(0, 4, 34),   58),
        ("EVACUATION",   "NIGHT",   False, False, False, True,  False, rb2bl(-10, 14, 72),   rb2bl(-24, 5, 42), 58),
        ("WEATHER",      "STORM",   False, False, False, False, False, hero_cam,             hero_tgt,          60),
        ("NIGHT",        "NIGHT",   False, False, False, False, False, hero_cam,             hero_tgt,          60),
        ("BLACKOUT",     "BLACKOUT",False, False, False, True,  False, hero_cam,             hero_tgt,          60),
        ("FLOOD",        "STORM",   True,  False, False, True,  False, rb2bl(14, 18, 82),    rb2bl(0, 6, 8),    60),
        ("PRE-DESTR",    "NIGHT",   False, False, False, False, False, dest_cam,             rb2bl(bx, 18, bz), 60),
        ("LOCAL DMG",    "NIGHT",   False, True,  False, False, False, dest_cam,             rb2bl(bx, 16, bz), 60),
        ("PART COLL",    "NIGHT",   False, True,  True,  False, False, dest_cam,             rb2bl(bx, 14, bz), 60),
        ("FULL DESTR",   "NIGHT",   False, True,  True,  False, True,  dest_cam,             rb2bl(bx, 12, bz), 60),
        ("AFTERMATH",    "SUNSET",  False, False, True,  True,  True,  dest_cam,             rb2bl(bx, 12, bz), 60),
        ("LITE",         "LITE",    False, False, False, False, False, hero_cam,             hero_tgt,          60),
        ("BALANCED",     "DAY",     False, False, False, False, False, hero_cam,             hero_tgt,          60),
        ("CINEMA",       "NIGHT",   False, True,  False, True,  False, hero_cam,             hero_tgt,          60),
    ]
    tiles = []
    for idx, (lbl, mode, show_fl, show_br, show_rb, show_ev, hide_hb, loc, tgt, fov) in enumerate(shots_20, 1):
        set_lighting(sc, mode)
        fl.hide_render = not show_fl; br.hide_render = not show_br
        rb.hide_render = not show_rb; ev.hide_render = not show_ev
        if hero_bldg: hero_bldg.hide_render = hide_hb
        p_out = TMP_DIR / f"{city}_{idx:02d}.png"
        aim_render(sc, cam, p_out, loc, tgt, fov)
        tiles.append((lbl, p_out))
    compose_board(tiles, f"TITAN SYNC 0.8.0 - {city.upper()} 20-SHOT VERIFICATION BOARD (BLENDER RENDER)",
                  REN_DIR / f"{city}_20Shot_Board080.png", cols=5, rows=4, tw=320, th=180)


def render_halong_30shots(blend_path: Path):
    """Renders 20 core + 10 maritime Ha Long shots -> 6x5 labeled master board."""
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    sc = bpy.context.scene
    configure_cycles(sc, samples=4, w=300, h=170)
    cam = sc.camera or bpy.data.objects.get("HLOverhaulCam")
    cam.data.lens_unit = "FOV"
    splash = bpy.data.objects.get("VFX_WaterEntrySplash")
    ship1 = bpy.data.objects.get("HL_Cruise_Heritage01")

    def hl_sky(mode):
        w = sc.world; nt = w.node_tree
        sun = bpy.data.objects.get("HL_Sun"); rim = bpy.data.objects.get("HL_RimKey")
        cfg = {
            "DAY":      ((0.08,0.36,0.78),(0.56,0.82,0.94),1.35,(1.0,0.97,0.88),4.8,(0.72,0.20,-0.58),0.02,2500),
            "NIGHT":    ((0.03,0.07,0.16),(0.10,0.18,0.28),0.72,(0.52,0.74,1.00),1.6,(0.98,0.22,-0.75),0.14,7200),
            "BLACKOUT": ((0.02,0.04,0.09),(0.07,0.12,0.20),0.55,(0.40,0.58,0.88),1.1,(1.04,0.24,-0.80),0.08,5800),
            "STORM":    ((0.04,0.06,0.10),(0.12,0.19,0.24),0.68,(0.52,0.76,1.00),1.5,(1.08,0.24,-0.88),0.05,8500),
            "SUNSET":   ((0.10,0.14,0.32),(0.96,0.42,0.16),1.08,(1.00,0.48,0.20),4.2,(1.38,0.12, 0.82),0.08,4800),
            "LITE":     ((0.12,0.38,0.74),(0.54,0.78,0.88),1.15,(0.96,0.96,0.94),3.6,(0.76,0.18,-0.55),0.04,2400),
        }[mode]
        for n in nt.nodes:
            if n.type == "BACKGROUND": n.inputs["Strength"].default_value = cfg[2]
            elif n.type == "VALTORGB":
                n.color_ramp.elements[0].color = (*cfg[1], 1.0); n.color_ramp.elements[1].color = (*cfg[0], 1.0)
        if sun: sun.data.color = cfg[3]; sun.data.energy = cfg[4]; sun.rotation_euler = Euler(cfg[5], "XYZ")
        if rim: rim.data.energy = cfg[7]
        sc.view_settings.exposure = cfg[6]

    shots_30 = [
        ("AERIAL",      "DAY",      False, False, (-85,-105,88),(0,22,8),58),
        ("WATER LVL",   "DAY",      False, False, (-26,-42,5.2),(6,12,10),60),
        ("MECH EYE",    "DAY",      False, False, (0,12,19),    (0,58,12),60),
        ("GAMEPLAY",    "DAY",      False, False, (-24,-36,11), (0,18,10),58),
        ("ARCH KARST",  "DAY",      False, False, (18,-28,7.5), (62,12,14),54),
        ("MAT CLOSE",   "DAY",      False, False, (28,-18,5.5), (58,8,10),50),
        ("TRAFFIC BAY", "DAY",      False, False, (12,-46,16),  (16,-4,4),58),
        ("EVAC COVE",   "DAY",      False, False, (-32,-38,9),  (-14,-18,3),58),
        ("WEATHER",     "STORM",    True,  False, (-24,-36,11), (0,18,10),58),
        ("NIGHT",       "NIGHT",    False, False, (-24,-36,11), (0,18,10),58),
        ("BLACKOUT",    "BLACKOUT", False, False, (-24,-36,11), (0,18,10),58),
        ("FLOOD SURGE", "STORM",    True,  True,  (10,-34,7.0), (24,-6,4),58),
        ("PRE-IMPACT",  "DAY",      False, False, (10,-34,7.0), (24,-6,4),56),
        ("LOCAL SPLASH","DAY",      True,  False, (22,-30,10),  (0,6,9),  58),
        ("HEAVY ROCK",  "SUNSET",   True,  True,  (12,-36,8.0), (24,-6,4),58),
        ("FULL BREACH", "STORM",    True,  True,  (-20,12,8.5), (0,56,10),58),
        ("AFTERMATH",   "SUNSET",   False, True,  (-42,-58,28), (4,12,6), 58),
        ("LITE",        "LITE",     False, False, (-24,-36,11), (0,18,10),58),
        ("BALANCED",    "DAY",      False, False, (-24,-36,11), (0,18,10),58),
        ("CINEMA",      "SUNSET",   True,  True,  (28,-36,11),  (0,6,10.5),60),
        # 10 Extra Maritime Shots (GIAI ĐOẠN 24)
        ("WATER SURF",  "DAY",      False, False, (-12,-28,2.4),(12,18,2),62),
        ("CLIFF CLOSE", "DAY",      False, False, (24,-22,6.0), (62,12,15),52),
        ("FISH VILL",   "DAY",      False, False, (-28,-38,7.0),(-14,-18,2),56),
        ("CRUISE SHIP", "DAY",      False, False, (8,-32,6.5),  (28,-8,4),54),
        ("UNDERWATER",  "NIGHT",    False, False, (-10,-22,-2.2),(0,8,-3),64),
        ("DOWNWASH",    "STORM",    True,  False, (22,-28,12),  (0,6,4),  58),
        ("WATER ENTRY", "SUNSET",   True,  True,  (28,-36,11),  (0,6,10.5),60),
        ("TYPHOON",     "STORM",    True,  True,  (-32,-44,14), (0,24,10),60),
        ("LARGE WAVE",  "STORM",    True,  True,  (-18,10,6.0), (0,56,10),58),
        ("OCEAN AFTER", "SUNSET",   False, False, (-60,-78,40), (0,20,6), 58),
    ]
    tiles = []
    for idx, (lbl, mode, show_sp, rock, loc, tgt, fov) in enumerate(shots_30, 1):
        hl_sky(mode)
        if splash:
            splash.hide_render = not show_sp
            splash.scale = (1.12, 1.12, 1.05) if show_sp else (0.7, 0.7, 0.4)
        if ship1:
            ship1.rotation_euler = Euler((math.radians(6 if rock else 0), math.radians(16 if rock else 2), math.radians(-24)), "XYZ")
        p_out = TMP_DIR / f"HaLong_{idx:02d}.png"
        aim_render(sc, cam, p_out, loc, tgt, fov)
        tiles.append((lbl, p_out))
    compose_board(tiles, "TITAN SYNC 0.8.0 - HA LONG BAY 30-SHOT MASTER MARITIME BOARD (20 CORE + 10 SEA)",
                  REN_DIR / "HaLong_30Shot_Board080.png", cols=6, rows=5, tw=300, th=170)


def render_newcities_flythrough_video():
    """Renders 24-frame smooth flythrough of San Francisco Bay Bridge & Steep Hill -> MP4 (Cycles AgX)."""
    bpy.ops.wm.open_mainfile(filepath=str(ART_DIR / "SanFrancisco_City080.blend"))
    sc = bpy.context.scene
    set_lighting(sc, "SUNSET")
    configure_cycles(sc, samples=6, w=640, h=360)
    if hasattr(sc.render.image_settings, "media_type"):
        sc.render.image_settings.media_type = "VIDEO"
    else:
        sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"
    sc.render.ffmpeg.codec = "H264"
    sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
    sc.render.fps = 24
    sc.frame_start = 1; sc.frame_end = 24
    sc.render.filepath = str(REN_DIR / "LivingWorld080_NewCities_Flythrough.mp4")

    cam = sc.camera
    cam.data.angle = math.radians(60)
    for f in range(1, 25):
        u = (f - 1) / 23.0
        p = Vector(rb2bl(34 * math.cos(u * 1.4), 56 - u * 18, 96 - u * 175))
        t = Vector(rb2bl(0, 26 + u * 6, -40 - u * 135))
        cam.location = p
        cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        cam.keyframe_insert(data_path="location", frame=f)
        cam.keyframe_insert(data_path="rotation_euler", frame=f)
    bpy.ops.render.render(animation=True)
    print("VIDEO_OK: LivingWorld080_NewCities_Flythrough.mp4 (24f @ 24fps)", flush=True)


def main():
    import sys
    t0 = time.time()
    if "--sf-polish-video" in sys.argv:
        build_new_city_blend("SanFrancisco")
        render_newcities_flythrough_video()
        shutil.rmtree(TMP_DIR, ignore_errors=True)
        print(f"WORLD080_SF_POLISH_VIDEO_DONE in {time.time()-t0:.1f}s", flush=True)
        return
    for city in ("Tokyo", "HongKong", "SanFrancisco"):
        build_new_city_blend(city)
    compose_board(
        [("TOKYO SHIBUYA-SHINJUKU", REN_DIR / "Tokyo_Hero080.png"),
         ("HONG KONG VICTORIA HARBOUR", REN_DIR / "HongKong_Hero080.png"),
         ("SAN FRANCISCO HILLS & BRIDGE", REN_DIR / "SanFrancisco_Hero080.png")],
        "TITAN SYNC 0.8.0 - 3 NEW CITIES SHOWCASE (BLENDER CYCLES AGX)",
        REN_DIR / "ThreeNewCities_Showcase080.png", cols=3, rows=1, tw=640, th=360
    )
    render_existing_city_20shots("Shanghai", ROOT / "art" / "city_street070" / "Shanghai_CityArena070.blend")
    render_existing_city_20shots("NewYork",  ROOT / "art" / "city_street070" / "NewYork_CityArena070.blend")
    render_halong_30shots(ROOT / "art" / "halong_overhaul" / "blender" / "HaLong_BayOverhaul_Master.blend")
    render_newcities_flythrough_video()
    shutil.rmtree(TMP_DIR, ignore_errors=True)
    print(f"WORLD080_20SHOTS_ALL_DONE in {time.time()-t0:.1f}s", flush=True)


if __name__ == "__main__":
    main()
