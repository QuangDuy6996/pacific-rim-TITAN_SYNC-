import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

REPO = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080")
BLEND_PATH = REPO / "art" / "hongkong080" / "HongKong080_CinematicMaster.blend"
RENDERS_DIR = REPO / "art" / "hongkong080" / "renders"
RAW_FRAMES = RENDERS_DIR / "raw_frames"


def point_cam(cam, eye, target, lens=26.0):
    cam.data.lens = lens
    cam.location = Vector(eye)
    d = Vector(target) - Vector(eye)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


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
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    col.objects.link(obj)
    return obj


def add_organic_cloud(col, name, loc, radius, mat, seed=1):
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=radius)
    for v in bm.verts:
        nx = math.sin(v.co.x * 0.7 + seed) * math.cos(v.co.y * 0.6 - seed)
        ny = math.sin(v.co.z * 0.8 + seed * 1.7)
        scale = 0.75 + 0.32 * nx + 0.22 * ny + rng.uniform(-0.08, 0.08)
        v.co.x *= scale * 1.25
        v.co.y *= scale * 1.15
        v.co.z *= scale * 0.78
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    col.objects.link(obj)
    return obj


def stitch_grid(img_paths, cols, rows, out_path: Path, tile_w, tile_h):
    pad = 8
    bw = cols * tile_w + (cols + 1) * pad
    bh = rows * tile_h + (rows + 1) * pad
    bimg = bpy.data.images.new("StitchFin", width=bw, height=bh, alpha=False)
    buf = [0.04, 0.06, 0.09, 1.0] * (bw * bh)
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


def set_lighting(scene, preset: str):
    bg = scene.world.node_tree.nodes.get("Background")
    sun = bpy.data.objects.get("HK_KeyLight")
    rim = bpy.data.objects.get("HK_RimLight")
    if preset == "day":
        bg.inputs[0].default_value = (0.36, 0.50, 0.64, 1.0)
        bg.inputs[1].default_value = 1.35
        sun.data.energy = 4.0
        sun.data.color = (1.0, 0.96, 0.90)
        sun.rotation_euler = (math.radians(42), math.radians(15), math.radians(32))
        rim.data.energy = 1.1
        scene.view_settings.exposure = -0.15
    elif preset == "evening":
        bg.inputs[0].default_value = (0.08, 0.14, 0.30, 1.0)
        bg.inputs[1].default_value = 1.10
        sun.data.energy = 1.85
        sun.data.color = (1.0, 0.58, 0.38)
        sun.rotation_euler = (math.radians(76), math.radians(8), math.radians(-125))
        rim.data.energy = 0.85
        rim.data.color = (0.48, 0.72, 1.0)
        scene.view_settings.exposure = 0.25
    else:
        bg.inputs[0].default_value = (0.028, 0.056, 0.098, 1.0)
        bg.inputs[1].default_value = 0.85
        sun.data.energy = 0.82
        sun.data.color = (0.56, 0.74, 0.96)
        sun.rotation_euler = (math.radians(52), math.radians(10), math.radians(-145))
        rim.data.energy = 0.55
        rim.data.color = (1.0, 0.78, 0.52)
        scene.view_settings.exposure = 0.38


def get_or_make_mat(name, base_col, roughness=0.5, alpha=1.0, emission=None, em_str=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*base_col, 1.0)
    bs.inputs["Roughness"].default_value = roughness
    if "Alpha" in bs.inputs:
        bs.inputs["Alpha"].default_value = alpha
    if emission and em_str > 0:
        bs.inputs["Emission Color"].default_value = (*emission, 1.0)
        bs.inputs["Emission Strength"].default_value = em_str
    return m


def main():
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    col = scene.collection
    cam = bpy.data.objects["HK_MainCam"]
    titan = bpy.data.objects["HK_Titan_Scale27u"]
    kaiju = bpy.data.objects["HK_Kaiju_Scale32u"]

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 22
    scene.cycles.use_denoising = True
    scene.cycles.use_light_tree = False
    scene.cycles.max_bounces = 5
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    if hasattr(scene.render, "compositor_device"):
        scene.render.compositor_device = "CPU"

    # === FRAME 4: Post-Impact Building Podium Destruction (organic dust, glass shards, sparks, floor blackout, glowing skyline) ===
    set_lighting(scene, "night_harbour")
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    titan.location = (2, 18, 0.0)
    titan.rotation_euler = (0, 0, math.radians(-78))
    kaiju.location = (33, 20, 0.0)

    mat_dark = bpy.data.materials["HK_MechDark"]
    mat_amber = bpy.data.materials["HK_SignAmber"]
    mat_dust = get_or_make_mat("HK_OrganicDustCloud", (0.48, 0.54, 0.60), roughness=0.95, alpha=0.30)
    mat_bg = get_or_make_mat("HK_BrokenGlass", (0.68, 0.88, 0.96), roughness=0.08, alpha=0.68, emission=(0.45, 0.78, 0.94), em_str=1.2)
    mat_sp = get_or_make_mat("HK_Sparks", (1.0, 0.65, 0.20), roughness=0.1, emission=(1.0, 0.58, 0.14), em_str=16.0)

    dest_objs = [
        add_box(col, "P2_BlackoutBand", (40.6, 20, 12.5), (0.9, 24.0, 6.2), mat_dark),
        add_box(col, "P2_TiltedSign", (37.2, 14, 11.0), (5.4, 0.55, 2.5), mat_amber, rot=(0.48, 0.16, -0.32)),
        add_organic_cloud(col, "P2_Dust1", (34.5, 19.0, 7.2), 6.2, mat_dust, seed=11),
        add_organic_cloud(col, "P2_Dust2", (26.5, 23.0, 4.4), 4.6, mat_dust, seed=23),
        add_organic_cloud(col, "P2_Dust3", (38.0, 12.0, 4.8), 4.2, mat_dust, seed=37),
    ]
    for si in range(22):
        ang = si * 0.72
        dest_objs.append(add_box(
            col, f"P2_Shard_{si}",
            (37.2 - (si % 7) * 1.4, 11 + (si % 6) * 2.8, 1.0 + (si % 5) * 2.2),
            (0.68, 0.16, 0.78), mat_bg, rot=(ang, ang * 0.6, ang * 0.3)
        ))
    for sp in range(16):
        dest_objs.append(add_box(
            col, f"P2_Spark_{sp}",
            (36.8 - (sp % 4) * 0.65, 13.8 + (sp % 5) * 0.45, 9.6 - (sp % 8) * 0.9),
            (0.18, 0.18, 0.62), mat_sp, rot=(0.2, 0.3, sp * 0.5)
        ))
    point_cam(cam, (-24.0, 42.0, 12.8), (44.0, 14.0, 18.5), lens=24.0)
    f4 = RAW_FRAMES / "HK2_Frame4_PostImpactPodium.png"
    scene.render.filepath = str(f4)
    bpy.ops.render.render(write_still=True)
    for do in dest_objs:
        bpy.data.objects.remove(do, do_unlink=True)

    # Stitch 2x2 HK2 4-Hero-Frames Board!
    frame_paths = [
        RAW_FRAMES / "HK2_Frame1_PierFerry.png",
        RAW_FRAMES / "HK2_Frame2_ShoulderStreet.png",
        RAW_FRAMES / "HK2_Frame3_MonsterCourtyard.png",
        f4,
    ]
    stitch_grid(frame_paths, 2, 2, RENDERS_DIR / "HK2_4HeroFrames_Board.png", 640, 360)

    # === HK3 3 LIGHTING PRESETS STRIP (night_harbour | evening | day) ===
    titan.location = (-8, 60, 0.0)
    titan.rotation_euler = (0, 0, math.radians(170))
    kaiju.location = (6, -30, 0.0)
    scene.render.resolution_x = 480
    scene.render.resolution_y = 270
    scene.cycles.samples = 16
    point_cam(cam, (-62, 136, 32.0), (4, -10, 24.0), lens=24.0)
    preset_paths = []
    for pname in ("night_harbour", "evening", "day"):
        set_lighting(scene, pname)
        pp = RAW_FRAMES / f"HK3_Preset_{pname}.png"
        scene.render.filepath = str(pp)
        bpy.ops.render.render(write_still=True)
        preset_paths.append(pp)
    stitch_grid(preset_paths, 3, 1, RENDERS_DIR / "HK3_3LightingPresets_Strip.png", 480, 270)

    # === HK6 BEFORE vs AFTER SAME-CAMERA COMPARISON ===
    after_shot = preset_paths[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s2 = bpy.context.scene
    s2.render.engine = "CYCLES"
    s2.cycles.device = "CPU"
    s2.cycles.samples = 12
    s2.cycles.use_denoising = True
    s2.cycles.use_light_tree = False
    s2.render.threads_mode = "FIXED"
    s2.render.threads = 4
    if hasattr(s2.render, "compositor_device"):
        s2.render.compositor_device = "CPU"
    s2.render.resolution_x = 480
    s2.render.resolution_y = 270
    s2.view_settings.view_transform = "AgX"
    w2 = bpy.data.worlds.new("BeforeW")
    s2.world = w2
    w2.use_nodes = True
    w2.node_tree.nodes["Background"].inputs[0].default_value = (0.06, 0.10, 0.15, 1.0)
    c2 = s2.collection

    def simple_m(n, rgb, em=0.0):
        m = bpy.data.materials.new(n); m.use_nodes = True
        bs = m.node_tree.nodes["Principled BSDF"]
        bs.inputs["Base Color"].default_value = (*rgb, 1.0)
        bs.inputs["Roughness"].default_value = 0.72
        if em > 0:
            bs.inputs["Emission Color"].default_value = (*rgb, 1.0)
            bs.inputs["Emission Strength"].default_value = em
        return m

    m_sea = simple_m("B_Sea", (0.06, 0.30, 0.38))
    m_road = simple_m("B_Road", (0.10, 0.13, 0.17))
    m_box = simple_m("B_Box", (0.24, 0.28, 0.33))
    m_hill = simple_m("B_Hill", (0.12, 0.30, 0.20))
    m_neon = simple_m("B_Neon", (0.26, 1.0, 0.66), 3.0)
    add_box(c2, "B_Sea", (0, 535, -2.1), (1800, 900, 4), m_sea)
    add_box(c2, "B_Deck", (0, -40, -1.5), (340, 250, 3), m_road)
    add_box(c2, "B_Pier", (-54, 72, 4.25), (48, 22, 8.5), m_box)
    add_box(c2, "B_FerryBox", (-22, 108, 1.4), (9, 24, 4.0), m_box)
    for tx, ty, th in [(-58, 20, 96), (58, 20, 112), (-58, -36, 88), (58, -36, 92)]:
        add_box(c2, f"B_Tw_{tx}_{ty}", (tx, ty, th * 0.5), (34, 34, th), m_box)
    add_box(c2, "B_Bridge", (0, -8, 39.2), (84, 6, 1.2), m_neon)
    add_box(c2, "B_Hill", (0, -162, 46), (150, 80, 92), m_hill)
    sun2 = bpy.data.objects.new("S2", bpy.data.lights.new("S2", "SUN"))
    sun2.data.energy = 1.6
    sun2.rotation_euler = (math.radians(52), 0, math.radians(-145))
    c2.objects.link(sun2)
    cam2 = bpy.data.objects.new("C2", bpy.data.cameras.new("C2"))
    cam2.data.clip_end = 5000.0
    c2.objects.link(cam2)
    s2.camera = cam2
    point_cam(cam2, (-62, 136, 32.0), (4, -10, 24.0), lens=24.0)
    before_shot = RAW_FRAMES / "HK6_Before_LegacyBoxy.png"
    s2.render.filepath = str(before_shot)
    bpy.ops.render.render(write_still=True)

    stitch_grid([before_shot, after_shot], 2, 1, RENDERS_DIR / "HK2_BeforeAfter_CentralHarbour.png", 480, 270)
    print("HK2_FRAME4_AND_ALL_BOARDS_DONE")


if __name__ == "__main__":
    main()
