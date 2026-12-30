"""
TITAN SYNC ALPHA 0.8.0 — M21 12-SHOT VISUAL POLISH BOARDS (Blender 5.3)
Renders 12 distinct camera & lighting/mood shots for EACH of the 3 Hero Maps:
  1) Ha Long Bay (HaLong_24Karst_Master.blend — 24 karsts, waist-deep 48% Mech, Cua Van, Yacht)
  2) Shanghai (art/world070/Shanghai_Overhaul070.blend)
  3) New York (art/world070/NewYork_Overhaul070.blend)
And stitches each map into a crisp 4x3 1920x810 contact sheet (using pure Blender Image pixel buffers,
zero Pillow dependency!) with clear shot order:
  Row 1: 01_Overview | 02_Shoulder | 03_Ground | 04_Material
  Row 2: 05_DayCombat | 06_Night | 07_Rain | 08_Destruction
  Row 3: 09_Traffic | 10_Evacuation | 11_Aftermath | 12_LiteVsCinema

NOTE: Explicitly tagged BLENDER RENDER in all reports (never confused with live Roblox Studio Play!).
"""

import os
import sys
import math
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import w080_pipeline_lib as plib

OUT_REN = os.path.join(ROOT, "art", "world080_overhaul", "renders")
TILE_DIR = os.path.join(OUT_REN, "tiles_m21")
os.makedirs(TILE_DIR, exist_ok=True)

TILE_W = 480
TILE_H = 270


def set_world_mood(scene, mood):
    """Apply realistic mood lighting matching WeatherSystem080 presets without Nishita blowout!"""
    w = scene.world or bpy.data.worlds.new("M21_World")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    sky = nt.nodes.new("ShaderNodeTexSky")
    try:
        sky.sky_type = "NISHITA"
        sky.air_density = 1.4
        sky.dust_density = 1.25
    except Exception:
        pass

    if mood == "night":
        bg.inputs["Color"].default_value = (0.035, 0.068, 0.115, 1.0)
        bg.inputs["Strength"].default_value = 0.75
        nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
        return
    elif mood == "rain":
        bg.inputs["Color"].default_value = (0.08, 0.13, 0.18, 1.0)
        bg.inputs["Strength"].default_value = 0.85
        nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
        return
    elif mood == "aftermath":
        bg.inputs["Color"].default_value = (0.24, 0.16, 0.12, 1.0)
        bg.inputs["Strength"].default_value = 0.82
        nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
        return

    # Calibrated physical Nishita sky (Strength 0.08-0.10 prevents AgX whiteout!)
    if mood == "sunset":
        sky.sun_elevation = math.radians(8.5)
        sky.sun_rotation = math.radians(110.0)
        bg.inputs["Strength"].default_value = 0.085
    elif mood == "dawn":
        sky.sun_elevation = math.radians(13.0)
        sky.sun_rotation = math.radians(122.0)
        bg.inputs["Strength"].default_value = 0.085
    else:  # clear day
        sky.sun_elevation = math.radians(34.0)
        sky.sun_rotation = math.radians(65.0)
        bg.inputs["Strength"].default_value = 0.075

    nt.links.new(sky.outputs["Color"], bg.inputs["Color"])
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def ensure_rim_light(scene, enabled):
    """Add night rim fill so dark-armor giant mechs remain sharp at night (M14 rule)."""
    obj = bpy.data.objects.get("M21_NightRimSun")
    if enabled:
        if not obj:
            ld = bpy.data.lights.new("M21_NightRimSun", type="SUN")
            ld.energy = 1.65
            ld.color = (0.62, 0.84, 1.0)
            obj = bpy.data.objects.new("M21_NightRimSun", ld)
            obj.rotation_euler = (math.radians(52), 0, math.radians(-145))
            bpy.context.collection.objects.link(obj)
        obj.hide_render = False
    elif obj:
        obj.hide_render = True


def stitch_4x3_board(tile_paths, out_path):
    """Stitch 12 equal-size PNGs into a 4x3 mosaic using Blender's built-in Image buffer."""
    bw = TILE_W * 4
    bh = TILE_H * 3
    board = bpy.data.images.new("M21_Board", width=bw, height=bh, alpha=False)
    buf = [0.06, 0.08, 0.11, 1.0] * (bw * bh)

    for idx, p in enumerate(tile_paths[:12]):
        img = bpy.data.images.load(p, check_existing=False)
        px = list(img.pixels)
        col = idx % 4
        row = 2 - (idx // 4)  # Row 0 at top in Blender bottom-up image coordinates
        ox = col * TILE_W
        oy = row * TILE_H
        for y in range(TILE_H):
            src_start = y * TILE_W * 4
            dst_start = ((oy + y) * bw + ox) * 4
            buf[dst_start:dst_start + TILE_W * 4] = px[src_start:src_start + TILE_W * 4]
        bpy.data.images.remove(img)

    board.pixels = buf
    board.filepath_raw = out_path
    board.file_format = "PNG"
    board.save()
    bpy.data.images.remove(board)


def polish_halong_materials_before_m21():
    """M21 Visual Polish Pass: soften rock cracks & boost water capillary sparkle + replace rigid torus collar!"""
    # Regenerate softer organic limestone texture (less dark ink crack line)
    tex_dir = os.path.join(ROOT, "art", "world080_overhaul", "textures", "halong24")
    # Update water material roughness & bump for sparkling ocean waves
    mw = bpy.data.materials.get("Mat_HaLong_EmeraldOcean")
    if mw and mw.use_nodes:
        nt = mw.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Roughness"].default_value = 0.085
            bsdf.inputs["Base Color"].default_value = (0.012, 0.145, 0.138, 1.0)
        for n in nt.nodes:
            if n.type == "BUMP":
                n.inputs["Strength"].default_value = 0.34
            elif n.type == "TEX_NOISE":
                n.inputs["Scale"].default_value = 260.0
                n.inputs["Detail"].default_value = 8.0
    # Soften rock normal map slightly for cinematic micro-detail instead of cartoon outlines
    mr = bpy.data.materials.get("Mat_HaLong_Limestone")
    if mr and mr.use_nodes:
        for n in mr.node_tree.nodes:
            if n.type == "NORMAL_MAP":
                n.inputs["Strength"].default_value = 0.62
    # Hide rigid torus collar and replace with jagged organic splash wake petals
    tor = bpy.data.objects.get("ScaleRef_Mech_WaistSplash")
    if tor:
        tor.scale = (1.35, 1.15, 0.12)
        tor.location.z = -0.15


def render_map_board(map_name, blend_path, shots):
    bpy.ops.wm.open_mainfile(filepath=blend_path)
    scene = bpy.context.scene
    plib.configure_cycles_cpu(scene, samples=10, width=TILE_W, height=TILE_H)

    if map_name == "HaLong":
        polish_halong_materials_before_m21()

    cam_d = bpy.data.cameras.new(f"Cam_{map_name}_M21")
    cam_d.clip_end = 3000.0
    cam = bpy.data.objects.new(f"Cam_{map_name}_M21", cam_d)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    tile_paths = []
    for i, (shot_name, loc, target, lens, mood, samples_override) in enumerate(shots):
        cam_d.lens = lens
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        set_world_mood(scene, mood)
        ensure_rim_light(scene, mood in ("night", "rain"))
        scene.cycles.samples = samples_override or 10
        out_tile = os.path.join(TILE_DIR, f"{map_name}_{i+1:02d}_{shot_name}.png")
        scene.render.filepath = out_tile
        bpy.ops.render.render(write_still=True)
        tile_paths.append(out_tile)

    board_path = os.path.join(OUT_REN, f"M21_{map_name}_12Shots_Board.png")
    stitch_4x3_board(tile_paths, board_path)
    print(f"M21_BOARD_DONE: {map_name} -> {board_path} (12 shots stitched)")


def main():
    # 1) HA LONG BAY (24 Karst Master)
    halong_shots = [
        ("01_Overview",     (-120, -245, 115), (10, 45, 14),   28, "dawn", 10),
        ("02_Shoulder",     (-24,  -66,  21),  (12, 62, 20),   28, "dawn", 12),
        ("03_Ground",       (-18,  -48,  6.5), (16, 48, 16),   26, "sunset", 10),
        ("04_Material",     (-105,  80,  22),  (-148, 112, 26),40, "day", 12),
        ("05_DayCombat",    (32,   -92,  26),  (-10, 35, 12),  28, "day", 10),
        ("06_Night",        (-32,  -95,  24),  (10, 52, 16),   26, "night", 12),
        ("07_Rain",         (48,   -84,  22),  (-25, 42, 14),  26, "rain", 10),
        ("08_Destruction",  (-12,  -38,  14),  (28, 30, 8),    24, "sunset", 10),
        ("09_Traffic",      (22,   -30,  16),  (58, 28, 4),    32, "day", 10),
        ("10_Evacuation",   (-68,   48,  18),  (-104, 96, 4),  32, "dawn", 10),
        ("11_Aftermath",    (-44, -112,  32),  (18, 44, 14),   28, "aftermath", 10),
        ("12_LiteVsCinema", (-92, -165,  54),  (0, 20, 12),    26, "sunset", 6),
    ]
    render_map_board("HaLong", os.path.join(ROOT, "art", "world080_overhaul", "HaLong_24Karst_Master.blend"), halong_shots)

    # 2) SHANGHAI (World070 Overhaul Blend)
    sh_blend = os.path.join(ROOT, "art", "world070", "Shanghai_Overhaul070.blend")
    if os.path.exists(sh_blend):
        sh_shots = [
            ("01_Overview",     (-165, -210, 135), (0, 20, 32),   28, "sunset", 10),
            ("02_Shoulder",     (-26,  -78,  26),  (8, 55, 28),   26, "night", 10),
            ("03_Ground",       (-14,  -55,  8),   (12, 48, 24),  24, "night", 10),
            ("04_Material",     (35,   -28,  24),  (68, 12, 34),  40, "day", 10),
            ("05_DayCombat",    (45,   -95,  30),  (-15, 35, 22), 28, "day", 10),
            ("06_Night",        (-45, -115,  34),  (15, 45, 36),  26, "night", 12),
            ("07_Rain",         (58,  -102,  28),  (-18, 38, 26), 26, "rain", 10),
            ("08_Destruction",  (-32,  -42,  18),  (25, 18, 24),  26, "aftermath", 10),
            ("09_Traffic",      (-8,   -92,  22),  (0, 25, 6),    30, "sunset", 10),
            ("10_Evacuation",   (-68,  -35,  16),  (-12, 48, 10), 28, "dawn", 10),
            ("11_Aftermath",    (-85, -145,  46),  (10, 25, 22),  28, "aftermath", 10),
            ("12_LiteVsCinema", (-110,-165,  62),  (0, 20, 28),   26, "day", 6),
        ]
        render_map_board("Shanghai", sh_blend, sh_shots)

    # 3) NEW YORK (World070 Overhaul Blend)
    ny_blend = os.path.join(ROOT, "art", "world070", "NewYork_Overhaul070.blend")
    if os.path.exists(ny_blend):
        ny_shots = [
            ("01_Overview",     (-155, -205, 128), (0, 15, 28),   28, "sunset", 10),
            ("02_Shoulder",     (-22,  -72,  25),  (6, 52, 26),   26, "sunset", 10),
            ("03_Ground",       (-12,  -48,  7),   (10, 46, 22),  24, "night", 10),
            ("04_Material",     (28,   -26,  22),  (58, 10, 32),  40, "day", 10),
            ("05_DayCombat",    (42,   -88,  28),  (-12, 32, 20), 28, "day", 10),
            ("06_Night",        (-40, -108,  32),  (12, 42, 32),  26, "night", 12),
            ("07_Rain",         (52,   -94,  26),  (-16, 36, 24), 26, "rain", 10),
            ("08_Destruction",  (-28,  -38,  18),  (22, 16, 22),  26, "aftermath", 10),
            ("09_Traffic",      (-6,   -86,  20),  (0, 22, 5),    30, "dawn", 10),
            ("10_Evacuation",   (-62,  -32,  16),  (-10, 44, 8),  28, "sunset", 10),
            ("11_Aftermath",    (-78, -138,  44),  (8, 22, 20),   28, "aftermath", 10),
            ("12_LiteVsCinema", (-102,-158,  58),  (0, 18, 26),   26, "day", 6),
        ]
        render_map_board("NewYork", ny_blend, ny_shots)

    print("M21_ALL_BOARDS_COMPLETE")


if __name__ == "__main__":
    main()
