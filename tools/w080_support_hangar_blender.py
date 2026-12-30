"""
TITAN SYNC ALPHA 0.8.0 — M16 AUXILIARY INDUSTRIAL SUPPORT HANGAR (Blender 5.3)
Shipyard / heavy steel mill / aircraft assembly / offshore rig inspired staging & repair bay.
ISOLATED from Claude's main Hangar, Deployment & Cinematics!
Includes:
- Structural steel I-beam ribs, 3-tier grated scaffolding, overhead 200T gantry crane on rails,
  hydraulic maintenance arms & pistons, double pressure pipes, multi-story glazed control tower,
  pilot boarding catwalk, split blast doors, split roof hatch, armor racks, mobile parts carts,
  exhaust fans, floor drainage channels, wet concrete floor puddles, warm sodium + cool cyan bay lighting,
  human technician scale markers (5.5u) & 27u Hero Mech maintenance pad reference.
- Exports ALL 7 exact Anchors as Empty markers in .blend + GLB + manifest + Hero Cycles AgX render!
"""

import os
import sys
import json
import math
import bpy
import bmesh
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import w080_pipeline_lib as plib

OUT_BASE = os.path.join(ROOT, "art", "world080_overhaul")
TEX_DIR = os.path.join(OUT_BASE, "textures", "support_hangar")
EXP_DIR = os.path.join(OUT_BASE, "exports", "support_hangar")
REN_DIR = os.path.join(OUT_BASE, "renders")
BLEND_PATH = os.path.join(OUT_BASE, "SupportHangar080.blend")


def add_bevel_box(name, loc, scl, mat, bevel=0.14):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, scale=scl)
    o = bpy.context.active_object
    o.name = name
    if bevel > 0:
        mod = o.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    o.data.materials.append(mat)
    return o


def add_cyl(name, loc, rad, depth, mat, rot=(0, 0, 0), segs=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=rad, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(mat)
    return o


def make_mat(name, col, rough=0.5, metal=0.2, em=None, em_str=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if em and em_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*em, 1.0)
        bsdf.inputs["Emission Strength"].default_value = em_str
    return m


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    plib.configure_cycles_cpu(scene, samples=24, width=960, height=540)
    os.makedirs(TEX_DIR, exist_ok=True)
    os.makedirs(EXP_DIR, exist_ok=True)
    os.makedirs(REN_DIR, exist_ok=True)

    maps_steel = plib.generate_pbr_texture_set(TEX_DIR, "Hangar_WeatheredSteel", preset="weathered_steel", size=256, seed=91)
    mat_steel = plib.make_pbr_material_from_maps("Mat_Hangar_Steel", maps_steel)
    mat_dark = make_mat("Mat_Hangar_DarkSteel", (0.09, 0.11, 0.14), rough=0.44, metal=0.82)
    mat_rust = make_mat("Mat_Hangar_RustPipe", (0.28, 0.14, 0.09), rough=0.68, metal=0.45)
    mat_chrome = make_mat("Mat_Hangar_Chrome", (0.78, 0.82, 0.86), rough=0.14, metal=0.96)
    mat_yellow = make_mat("Mat_Hangar_HazardYellow", (0.88, 0.62, 0.06), rough=0.38, metal=0.25)
    mat_deck = make_mat("Mat_Hangar_WetConcrete", (0.14, 0.15, 0.17), rough=0.26, metal=0.04)
    mat_puddle = make_mat("Mat_Hangar_Puddle", (0.04, 0.06, 0.08), rough=0.04, metal=0.05)
    mat_glass = make_mat("Mat_Hangar_ControlGlass", (0.06, 0.15, 0.22), rough=0.08, metal=0.3)
    mat_sodium = make_mat("Mat_Hangar_Sodium", (1.0, 0.64, 0.22), rough=0.2, metal=0.0, em=(1.0, 0.58, 0.16), em_str=14.0)
    mat_cyan = make_mat("Mat_Hangar_Cyan", (0.25, 0.86, 1.0), rough=0.2, metal=0.0, em=(0.22, 0.82, 1.0), em_str=12.0)
    mat_spark = make_mat("Mat_Hangar_WeldSpark", (1.0, 0.72, 0.26), rough=0.1, metal=0.0, em=(1.0, 0.66, 0.18), em_str=28.0)

    # 1) Wet concrete repair deck, drainage channels, puddles & yellow caution bay pad
    add_bevel_box("Deck_Floor", (0, 0, -1.0), (80, 86, 2.0), mat_deck, 0.05)
    add_bevel_box("Drainage_W", (-16, 0, 0.05), (2.2, 76, 0.18), mat_dark, 0.02)
    add_bevel_box("Drainage_E", (16, 0, 0.05), (2.2, 76, 0.18), mat_dark, 0.02)
    add_bevel_box("Hazard_N", (0, 15, 0.06), (28, 1.2, 0.10), mat_yellow, 0.02)
    add_bevel_box("Hazard_S", (0, -15, 0.06), (28, 1.2, 0.10), mat_yellow, 0.02)
    add_bevel_box("Puddle_Wet1", (5.5, 4.5, 0.04), (13.0, 11.0, 0.04), mat_puddle, 0.0)
    add_bevel_box("Puddle_Wet2", (-8.0, -7.5, 0.04), (11.0, 8.5, 0.04), mat_puddle, 0.0)

    # 2) Massive shipyard steel ribs, side walls, pressure pipes, scaffolding & overhead 200T gantry crane
    for i in range(-2, 3):
        y = i * 16.0
        add_bevel_box(f"Rib_W_{i}", (-35, y, 29), (3.4, 3.8, 58), mat_steel, 0.18)
        add_bevel_box(f"Rib_E_{i}", (35, y, 29), (3.4, 3.8, 58), mat_steel, 0.18)
        add_cyl(f"Pipe_W_{i}", (-32.2, y + 2.5, 26), 0.72, 52, mat_rust)
        add_cyl(f"Pipe_E_{i}", (32.2, y - 2.5, 26), 0.72, 52, mat_rust)
        # Overhead roof truss beam
        add_bevel_box(f"RoofTruss_{i}", (0, y, 56.5), (72, 1.8, 2.6), mat_dark, 0.1)

    add_bevel_box("Wall_West", (-38, 0, 29), (2.0, 86, 58), mat_dark, 0.05)
    add_bevel_box("Wall_East", (38, 0, 29), (2.0, 86, 58), mat_dark, 0.05)
    add_bevel_box("Wall_North_BlastL", (-23, 42, 19), (22, 3.0, 38), mat_steel, 0.2)
    add_bevel_box("Wall_North_BlastR", (23, 42, 19), (22, 3.0, 38), mat_steel, 0.2)
    # Split overhead roof hatch (open shaft letting cool moonlight/blue skylight pour into bay!)
    add_bevel_box("RoofHatch_W", (-25, 0, 58.2), (26, 58, 2.0), mat_dark, 0.12)
    add_bevel_box("RoofHatch_E", (25, 0, 58.2), (26, 58, 2.0), mat_dark, 0.12)

    # Overhead crane rails + yellow 200T gantry crane + winch + cables
    add_bevel_box("CraneRail_W", (-31, 0, 47), (2.2, 82, 2.8), mat_yellow, 0.1)
    add_bevel_box("CraneRail_E", (31, 0, 47), (2.2, 82, 2.8), mat_yellow, 0.1)
    add_bevel_box("GantryCrane_200T", (0, 22, 49.5), (64, 5.2, 3.4), mat_yellow, 0.16)
    add_cyl("CraneCable_L", (-11, 22, 37), 0.24, 24, mat_chrome)
    add_cyl("CraneCable_R", (11, 22, 37), 0.24, 24, mat_chrome)

    # 3-Tier scaffolding + grated walkways + sodium work lights + hydraulic maintenance arm + welding sparks
    for tier in range(1, 4):
        z = tier * 9.5
        add_bevel_box(f"Scaff_W_{tier}", (-26, 0, z), (9.5, 58, 0.65), mat_dark, 0.06)
        add_bevel_box(f"Scaff_E_{tier}", (26, 0, z), (9.5, 58, 0.65), mat_dark, 0.06)
        # Safety railings
        add_bevel_box(f"Rail_W_{tier}", (-21.4, 0, z + 1.4), (0.22, 58, 0.22), mat_yellow, 0.02)
        add_bevel_box(f"Rail_E_{tier}", (21.4, 0, z + 1.4), (0.22, 58, 0.22), mat_yellow, 0.02)
        add_bevel_box(f"Lamp_Sodium_W_{tier}", (-21.8, (tier - 2) * 14, z + 3.2), (1.0, 4.4, 0.8), mat_sodium, 0.05)
        add_bevel_box(f"Lamp_Sodium_E_{tier}", (21.8, (tier - 2) * 14, z + 3.2), (1.0, 4.4, 0.8), mat_sodium, 0.05)

    # Articulated hydraulic maintenance arms flanking mech shoulders
    add_bevel_box("MaintArm_BaseW", (-21.5, 0, 22), (5.5, 4.4, 4.2), mat_rust, 0.16)
    add_cyl("MaintArm_PistonW", (-14.5, 0, 22), 0.85, 10.0, mat_chrome, rot=(0, math.radians(90), 0))
    add_bevel_box("MaintArm_BaseE", (21.5, 0, 22), (5.5, 4.4, 4.2), mat_rust, 0.16)
    add_cyl("MaintArm_PistonE", (14.5, 0, 22), 0.85, 10.0, mat_chrome, rot=(0, math.radians(90), 0))

    # Welding spark cluster at tier-2 scaffolding
    for si in range(10):
        add_bevel_box(f"WeldSpark_{si}", (-17.5 + (si % 3) * 0.6, 2.5 - si * 0.45, 20.5 - si * 0.75), (0.22, 0.22, 0.9), mat_spark, 0.0)

    # Multi-story control tower + boarding catwalk + exhaust fan + spare armor rack + parts cart + technician scale refs
    add_bevel_box("ControlTower", (0, -34, 18), (26, 14, 36), mat_steel, 0.22)
    add_bevel_box("ControlGlass", (0, -26.8, 25), (20, 1.0, 7.2), mat_glass, 0.05)
    add_bevel_box("ControlGlow", (0, -27.4, 27.6), (18, 0.5, 1.1), mat_cyan, 0.04)
    add_bevel_box("PilotCatwalk", (0, -19.5, 24.1), (4.2, 14.0, 0.8), mat_dark, 0.08)
    add_bevel_box("ArmorRack", (23, -18, 5.0), (4.2, 12.0, 10.0), mat_rust, 0.14)
    add_bevel_box("PartsCart", (18, 12, 1.2), (4.6, 7.8, 2.2), mat_yellow, 0.12)
    # Technician scale markers (5.5u)
    add_bevel_box("TechScale_1", (-21.8, 4.0, 12.4), (1.4, 1.2, 5.5), mat_yellow, 0.1)
    add_bevel_box("TechScale_2", (1.8, -16.5, 27.2), (1.4, 1.2, 5.5), mat_yellow, 0.1)

    # 27u Hero Mech Pad silhouette at RepairStationAnchor (0,0,0) for clear scale verification
    mech_ref = [
        ("PadMech_Legs", (0, 0, 6.8), (8.2, 4.6, 13.4)),
        ("PadMech_Torso", (0, 0, 17.5), (9.8, 6.2, 8.6)),
        ("PadMech_Shoulders", (0, 0, 22.8), (14.4, 5.8, 4.2)),
        ("PadMech_Head", (0, 0.3, 25.6), (3.2, 3.4, 2.8)),
        ("PadMech_ArmL", (-8.2, 0, 15.2), (3.0, 3.2, 11.2)),
        ("PadMech_ArmR", (8.2, 0, 15.2), (3.0, 3.2, 11.2)),
    ]
    for nm, loc, scl in mech_ref:
        add_bevel_box(nm, loc, scl, mat_steel, 0.28)
    add_bevel_box("PadMech_Core", (0, 3.2, 18.2), (2.4, 0.5, 2.4), mat_sodium, 0.1)
    add_bevel_box("PadMech_Visor", (0, 2.1, 25.8), (2.2, 0.4, 0.8), mat_cyan, 0.05)

    # 3) Export ALL 7 Exact Integration Anchors as Blender Empties + JSON manifest
    anchors = {
        "RoofDoorAnchor":        [0.0, 0.0, 58.0],
        "HelicopterLiftAnchor":  [0.0, 0.0, 76.0],
        "MaintenanceArmAnchor":  [-15.0, 0.0, 22.0],
        "CraneRailAnchor":       [0.0, 26.0, 47.0],
        "RepairStationAnchor":   [0.0, 0.0, 0.0],
        "PilotEntryAnchor":      [0.0, -13.5, 24.5],
        "DeploymentCableAnchor": [14.0, 0.0, 34.0],
    }
    for aname, apos in anchors.items():
        emp = bpy.data.objects.new(aname, None)
        emp.empty_display_type = "ARROWS"
        emp.empty_display_size = 3.5
        emp.location = tuple(apos)
        bpy.context.collection.objects.link(emp)

    # Export clean GLB + manifest
    glb_path = os.path.join(EXP_DIR, "SupportHangar080_LOD0.glb")
    bpy.ops.export_scene.gltf(filepath=glb_path, export_format="GLB", export_apply=True, export_yup=True)
    ok, msg = plib.verify_glb_roundtrip(glb_path)
    with open(os.path.join(EXP_DIR, "manifest_support_hangar080.json"), "w", encoding="utf-8") as f:
        json.dump({
            "version": "0.8.0-M16",
            "isolatedFromMainHangar": True,
            "anchors": anchors,
            "glb": os.path.relpath(glb_path, ROOT).replace("\\", "/"),
            "bytes": os.path.getsize(glb_path),
            "roundtrip_ok": ok,
            "roundtrip_msg": msg,
            "roblox_status": "IMPORT_READY",
        }, f, indent=2)

    # Dramatic industrial lighting: cool blue shaft through open roof hatch + warm sodium work areas + welding glow
    world = bpy.data.worlds.new("SupportHangar_World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.015, 0.025, 0.042, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.35

    def add_area(nm, loc, energy, col, size, rot=(0, 0, 0)):
        ld = bpy.data.lights.new(nm, type="AREA")
        ld.energy = energy
        ld.color = col
        ld.size = size
        lo = bpy.data.objects.new(nm, ld)
        lo.location = loc
        lo.rotation_euler = rot
        bpy.context.collection.objects.link(lo)

    add_area("RoofSkylight_Shaft", (0, 2, 55), 32000, (0.58, 0.80, 1.0), 18.0, (0, 0, 0))
    add_area("Sodium_KeyW", (-18, 8, 22), 14000, (1.0, 0.62, 0.24), 8.0, (0, math.radians(-68), 0))
    add_area("Sodium_KeyE", (18, 12, 18), 11000, (1.0, 0.66, 0.28), 8.0, (0, math.radians(68), 0))
    add_area("Weld_Fill", (-15, 4, 19), 6500, (1.0, 0.72, 0.26), 3.0, (0, math.radians(-45), 0))

    # Dramatic low-angle shipyard hero shot showing 27u mech pad, wet floor reflection, gantry crane, scaffolding & control room!
    cam_d = bpy.data.cameras.new("Cam_SupportHangar_Hero")
    cam_d.lens = 24.0
    cam = bpy.data.objects.new("Cam_SupportHangar_Hero", cam_d)
    bpy.context.collection.objects.link(cam)
    cam.location = (-22.0, 34.0, 12.5)
    cam.rotation_euler = (Vector((2.0, -4.0, 21.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    out_png = os.path.join(REN_DIR, "M16_SupportHangar080_Hero.png")
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"M16_HANGAR_DONE: anchors=7 roundtrip_ok={ok} ({msg}) blend={BLEND_PATH} render={out_png}")


if __name__ == "__main__":
    main()
