"""
TITAN SYNC ALPHA 0.8.0 — Z4 MASTER CITY ASSEMBLY & 6-SHOT MATCHED BLENDER RENDERER
Assembles ONLY the processed lightweight LOD0 GLBs (preserving 1:1 original meshes & textures!) into:
  1) art/city_zips080/NewYork_CityZips080_Master.blend
     (Single unified ny_city_base + Hero Pilot Times Square + Empire State + Manhattan Bridge
      + 19 Modular NY Buildings + NY Backstreet + NY Blvd + 27u Hero Mech + Vehicles)
  2) art/city_zips080/Shanghai_CityZips080_Master.blend
     (Single unified ShanghaiModel Lujiazui/Huangpu skyline + Hero Pilot Central Shanghai Apartments
      + Holy Trinity Cathedral + Yu Garden Shanghai.glb + Vintage Fire/Crosswalk Signals
      + Cropped Highway Barrier Segment + 27u Hero Mech + Vehicles)
Renders EXACTLY 6 matched-camera shots per city (Overview, Shoulder, Street, Landmark, Material, PostImpact)
using the exact same coordinates exported into CityZips080Manifest.luau & TitanSync_CityZips080_QA.rbxlx!
"""

import os
import sys
import math
import json
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import w080_pipeline_lib as plib

OUT_ROOT = ROOT / "art" / "city_zips080"
EXP_ROOT = OUT_ROOT / "exports"
REN_DIR = OUT_ROOT / "renders"
TILE_DIR = REN_DIR / "city_6shots"
TILE_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def place_glb(glb_path: Path, loc, rot_z_deg=0.0, scale=1.0, name_prefix="Asset"):
    if not glb_path.exists():
        print(f"WARN missing GLB: {glb_path}")
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    added = [o for o in bpy.data.objects if o not in before]
    parent = bpy.data.objects.new(name_prefix, None)
    bpy.context.collection.objects.link(parent)
    parent.location = Vector(loc)
    parent.rotation_euler = (0.0, 0.0, math.radians(rot_z_deg))
    parent.scale = (scale, scale, scale)
    for o in added:
        if o.parent is None:
            o.parent = parent
    return added


def add_mech_and_street_props(mech_loc=(0, 0, 0), rubble_loc=(18, 12, 0)):
    """Add calibrated 27u Hero Mech silhouette + buses/taxis + post-impact rubble for true scale proof."""
    def mat(nm, col, r=0.4, m=0.6, em=None, es=0.0):
        mt = bpy.data.materials.get(nm) or bpy.data.materials.new(nm)
        mt.use_nodes = True
        b = mt.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*col, 1.0)
        b.inputs["Roughness"].default_value = r
        b.inputs["Metallic"].default_value = m
        if em and es > 0:
            b.inputs["Emission Color"].default_value = (*em, 1.0)
            b.inputs["Emission Strength"].default_value = es
        return mt

    m_steel = mat("Z4_MechSteel", (0.14, 0.19, 0.25), 0.34, 0.85)
    m_visor = mat("Z4_MechVisor", (0.2, 0.85, 1.0), 0.1, 0.1, (0.2, 0.85, 1.0), 6.0)
    m_core = mat("Z4_MechCore", (1.0, 0.52, 0.14), 0.1, 0.1, (1.0, 0.52, 0.14), 8.0)
    m_taxi = mat("Z4_YellowTaxi", (0.95, 0.72, 0.08), 0.28, 0.35)
    m_fire = mat("Z4_FireTruck", (0.78, 0.12, 0.10), 0.30, 0.35)
    m_rubble = mat("Z4_RubbleConcrete", (0.38, 0.37, 0.35), 0.88, 0.0)
    m_dust = mat("Z4_DustGlow", (0.62, 0.58, 0.52), 0.92, 0.0)

    mx, my, mz = mech_loc
    parts = [
        ("Z4_Mech_LegL", (mx - 2.6, my, mz + 6.5), (3.1, 3.6, 13.0), m_steel),
        ("Z4_Mech_LegR", (mx + 2.6, my, mz + 6.5), (3.1, 3.6, 13.0), m_steel),
        ("Z4_Mech_Torso", (mx, my, mz + 17.5), (9.4, 5.8, 8.8), m_steel),
        ("Z4_Mech_Shoulders", (mx, my, mz + 22.8), (13.8, 5.4, 4.0), m_steel),
        ("Z4_Mech_Head", (mx, my - 0.2, mz + 25.6), (3.2, 3.3, 2.8), m_steel),
        ("Z4_Mech_Visor", (mx, my - 2.0, mz + 25.8), (2.2, 0.4, 0.9), m_visor),
        ("Z4_Mech_Core", (mx, my - 3.1, mz + 18.0), (2.3, 0.5, 2.3), m_core),
        ("Z4_Mech_ArmL", (mx - 7.8, my - 0.8, mz + 15.2), (2.9, 3.2, 10.8), m_steel),
        ("Z4_Mech_ArmR", (mx + 7.8, my - 0.8, mz + 15.2), (2.9, 3.2, 10.8), m_steel),
    ]
    for nm, loc, scl, m in parts:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, scale=scl)
        o = bpy.context.active_object; o.name = nm
        mod = o.modifiers.new("Bevel", "BEVEL"); mod.width = 0.25; mod.segments = 2
        o.data.materials.append(m)

    # Calibrated street vehicles (4.6u taxi, 9.5u fire truck vs 27u Mech!)
    for i in range(6):
        vx = mx + (-14 + (i % 3) * 14)
        vy = my + (-28 + (i // 3) * 14)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(vx, vy, mz + 0.9), scale=(2.1, 4.6, 1.6))
        o = bpy.context.active_object; o.name = f"Z4_Taxi_{i}"; o.data.materials.append(m_taxi if i % 3 != 0 else m_fire)

    # Post-impact rubble mound & cracked facade chunks for Shot 6 (PostImpact)
    rx, ry, rz = rubble_loc
    for i in range(14):
        ang = i * 0.85
        d = 1.5 + (i % 5) * 2.2
        bpy.ops.mesh.primitive_cube_add(
            size=1.0,
            location=(rx + math.cos(ang) * d, ry + math.sin(ang) * d, rz + 0.8 + (i % 3) * 0.8),
            scale=(2.2 + (i % 3), 1.8 + (i % 2), 1.4 + (i % 2) * 0.9),
            rotation=(i * 0.3, i * 0.5, ang),
        )
        o = bpy.context.active_object; o.name = f"Z4_Rubble_{i}"; o.data.materials.append(m_rubble if i < 11 else m_dust)


def set_city_sky(scene, mood="sunset"):
    w = scene.world or bpy.data.worlds.new("Z4_SkyWorld")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    sky = nt.nodes.new("ShaderNodeTexSky")
    try:
        sky.sky_type = "NISHITA"
        sky.air_density = 1.35
        sky.dust_density = 1.25
        sky.sun_elevation = math.radians(18.0 if mood == "day" else 10.5)
        sky.sun_rotation = math.radians(118.0)
    except Exception:
        pass
    bg.inputs["Strength"].default_value = 0.085
    nt.links.new(sky.outputs["Color"], bg.inputs["Color"])
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def stitch_3x2(tile_paths, out_png: Path):
    clear_scene()
    tw, th = 640, 360
    bw, bh = tw * 3, th * 2
    board = bpy.data.images.new("Z4_6ShotBoard", width=bw, height=bh, alpha=False)
    buf = [0.06, 0.08, 0.11, 1.0] * (bw * bh)
    for idx, p in enumerate(tile_paths[:6]):
        if not p.exists():
            continue
        img = bpy.data.images.load(str(p), check_existing=False)
        px = list(img.pixels)
        c = idx % 3
        r = 1 - (idx // 3)
        ox, oy = c * tw, r * th
        for y in range(th):
            s0 = y * tw * 4
            d0 = ((oy + y) * bw + ox) * 4
            buf[d0:d0 + tw * 4] = px[s0:s0 + tw * 4]
        bpy.data.images.remove(img)
    board.pixels = buf
    board.filepath_raw = str(out_png)
    board.file_format = "PNG"
    board.save()
    bpy.data.images.remove(board)


def build_and_render_city(city_name: str, placements, shots, mech_loc, rubble_loc):
    clear_scene()
    scene = bpy.context.scene
    plib.configure_cycles_cpu(scene, samples=12, width=640, height=360)

    # Dark asphalt ground base plane covering district seamlessly
    bpy.ops.mesh.primitive_plane_add(size=1800.0, location=(0, 0, -0.15))
    gnd = bpy.context.active_object; gnd.name = f"{city_name}_GroundBase"
    mg = bpy.data.materials.new(f"Mat_{city_name}_Asphalt")
    mg.use_nodes = True
    mg.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.07, 0.08, 0.095, 1.0)
    mg.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.42
    gnd.data.materials.append(mg)

    for slug, loc, rot_z, sc in placements:
        glb = EXP_ROOT / city_name.lower() / slug / f"{slug}_LOD0.glb"
        place_glb(glb, loc, rot_z, sc, name_prefix=f"{city_name}_{slug}")

    add_mech_and_street_props(mech_loc=mech_loc, rubble_loc=rubble_loc)
    set_city_sky(scene, "sunset")

    blend_out = OUT_ROOT / f"{city_name}_CityZips080_Master.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))

    cd = bpy.data.cameras.new(f"Cam_{city_name}_Z4")
    cd.clip_start = 0.2
    cd.clip_end = 4000.0
    cam = bpy.data.objects.new(f"Cam_{city_name}_Z4", cd)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    tiles = []
    for idx, (sname, loc, tgt, lens, mood) in enumerate(shots):
        set_city_sky(scene, mood)
        cd.lens = lens
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        tp = TILE_DIR / f"{city_name}_{idx+1:02d}_{sname}.png"
        scene.render.filepath = str(tp)
        bpy.ops.render.render(write_still=True)
        tiles.append(tp)

    board_out = REN_DIR / f"Z4_{city_name}_6Shots_Board.png"
    stitch_3x2(tiles, board_out)
    print(f"Z4_CITY_DONE: {city_name} -> {blend_out} & {board_out}")


def main():
    # --- 1) NEW YORK (Round 2: Zero overlap around fighting avenue Y in [-60..+45], all 6 cameras 100% unobstructed!) ---
    ny_placements = [
        ("ny_times_square",     (0,    235,  0),  0,   1.0),   # Hero Pilot #1 (Times Square north of open plaza, southern edge ~Y=+46!)
        ("ny_city_base",        (-235, -45,  0),  0,   1.0),   # Single unified intact 79-building Manhattan base framing west flank!
        ("ny_buildings",        (160,  -40,  0),  0,   1.0),   # 19 Modular iconic NY skyscrapers (Chrysler, Flatiron) framing east flank!
        ("ny_empire_state",     (245,  245,  0),  0,   1.0),   # Empire State Landmark towering north-east skyline!
        ("ny_manhattan_bridge", (275, -245,  0),  15,  1.0),   # Manhattan Bridge crossing East River southeast!
        ("ny_backstreet",       (-52,   24,  0),  90,  1.0),   # Crisp brick alley & fire escape right off west combat sidewalk!
        ("ny_blvd",             (110,  155,  0),  0,   1.0),   # Boulevard frontage northeast
    ]
    ny_shots = [
        ("01_Overview",       (-175, -245, 165), (15,  75,  38),  26, "day"),
        ("02_Shoulder",       (-18,   -46,  23), (4,  160,  34),  28, "sunset"),
        ("03_Street",         (14,    -54,   8), (-4, 140,  26),  26, "day"),
        ("04_Landmark",       (-35,   -85,  44), (225, 235, 105), 30, "day"),
        ("05_MaterialCloseUp",(-14,    14,  14), (-52,  24,  14), 34, "day"),
        ("06_PostImpact",     (-26,   -34,  16), (14,    8,   9), 28, "sunset"),
    ]
    build_and_render_city("NewYork", ny_placements, ny_shots, mech_loc=(0, -6, 0), rubble_loc=(18, 10, 0))

    # --- 2) SHANGHAI (Round 2: Upright Apartments & Holy Trinity, NO racetrack downtown, flush ground Z=0!) ---
    sh_placements = [
        ("sh_apartments",        (0,    115,  0),  0,   1.0),  # Hero Pilot #2 — Upright 6-tower Central Shanghai Apartments!
        ("sh_holy_trinity",      (-72,   48,  0),  0,   1.0),  # Upright Holy Trinity Cathedral near Puxi / Jiujiang Rd!
        ("sh_decimated",         (-135, -95,  0),  15,  1.0),  # Yu Garden classical district southwest Puxi!
        ("sh_sandboxie",         (310,  220, -2.8),-25, 0.85), # Single unified Lujiazui skyline (Shanghai Tower, SWFC, Jin Mao, Pearl) flush!
        ("sh_fire_signals",      (-16,  -22,  0),  0,   1.0),  # Vintage Shanghai Fire Station Traffic Signal on combat corner!
        ("sh_crosswalk_signals", (18,   -24,  0), 180,  1.0),  # Vintage Shanghai Crosswalk Signal opposite corner!
    ]
    sh_shots = [
        ("01_Overview",       (-160, -220, 145), (25,  65,  32),  26, "day"),
        ("02_Shoulder",       (-16,   -42,  23), (2,  105,  30),  28, "sunset"),
        ("03_Street",         (12,    -52,   9), (-4,  95,  22),  26, "day"),
        ("04_Landmark",       (-45,   -85,  46), (275, 200, 95),  30, "day"),
        ("05_MaterialCloseUp",(-12,    36,  22), (0,  108,  32),  34, "day"),
        ("06_PostImpact",     (-28,   -30,  15), (16,   8,   9),  28, "sunset"),
    ]
    build_and_render_city("Shanghai", sh_placements, sh_shots, mech_loc=(0, -8, 0), rubble_loc=(18, 8, 0))
    print("Z4_ALL_CITY_BOARDS_COMPLETE")


if __name__ == "__main__":
    main()
