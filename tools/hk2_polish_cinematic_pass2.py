import json
import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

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


def build_sculpted_victoria_peak(col, mat_hill, mat_tower, mat_warm, mat_cool):
    """Replace boxy green VictoriaPeak_Ridge with a true multi-ridge coastal mountain + Mid-Levels terraced towers."""
    for old_name in ("VictoriaPeak_Ridge", "VictoriaPeak_Tower", "VictoriaPeak_Glow"):
        o = bpy.data.objects.get(old_name)
        if o:
            bpy.data.objects.remove(o, do_unlink=True)

    # Sculpted 40x16 terrain grid sloping smoothly up from Y=-145 (Z=0) to Peak ridge Y=-290 (Z=148)
    bm = bmesh.new()
    nx, ny = 36, 16
    verts_grid = []
    for iy in range(ny):
        row = []
        v = iy / (ny - 1)  # 0 at foothills Y=-130, 1 at back ridge Y=-360
        y = -130.0 - v * 230.0
        for ix in range(nx):
            u = (ix / (nx - 1)) * 2.0 - 1.0  # -1..+1 -> X=-380..+380
            x = u * 380.0
            # Multi-peak ridge profile (Victoria Peak central high peak + High West & Mount Gough flanks)
            ridge_env = math.sin(v * math.pi * 0.82) ** 1.25
            peak1 = math.exp(-((u + 0.05) ** 2) / 0.14) * 145.0
            peak2 = math.exp(-((u - 0.55) ** 2) / 0.18) * 112.0
            peak3 = math.exp(-((u + 0.62) ** 2) / 0.16) * 105.0
            undul = 12.0 * math.sin(u * 9.0 + v * 4.5) + 6.5 * math.cos(u * 17.0 - v * 7.0)
            z = max(0.0, ridge_env * (48.0 + peak1 + peak2 + peak3) + ridge_env * undul)
            if iy == 0:
                z = -1.0
            row.append(bm.verts.new((x, y, z)))
        verts_grid.append(row)

    for iy in range(ny - 1):
        for ix in range(nx - 1):
            v00 = verts_grid[iy][ix]
            v10 = verts_grid[iy][ix + 1]
            v11 = verts_grid[iy + 1][ix + 1]
            v01 = verts_grid[iy + 1][ix]
            bm.faces.new((v00, v10, v11, v01))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("VictoriaPeak_SculptedRidge")
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    mesh.materials.append(mat_hill)
    obj = bpy.data.objects.new("VictoriaPeak_SculptedRidge", mesh)
    col.objects.link(obj)

    # Mid-Levels terraced skyscraper skyline climbing the foothills + iconic Peak Tower crest!
    rng = random.Random(808)
    for mx, my, mz, mw, mh in [
        (-165, -155, 22, 22, 92), (-118, -148, 18, 24, 118), (-72, -142, 16, 22, 104),
        (-28, -160, 28, 26, 126), (22, -156, 26, 24, 114), (74, -146, 18, 24, 108),
        (124, -152, 20, 22, 96), (172, -158, 22, 24, 88),
        (-95, -192, 48, 20, 72), (-12, -205, 58, 22, 82), (82, -196, 50, 20, 76),
    ]:
        add_box(col, f"MidLevels_Tw_{mx}_{my}", (mx, my, mz + mh * 0.5), (mw, mw * 0.85, mh), mat_tower, bevel_w=0.2)
        # Warm/cool clustered lit window strips facing North (+Y toward Harbour)
        for fl in range(2, int(mh // 7)):
            if rng.random() > 0.32:
                m = mat_warm if rng.random() > 0.35 else mat_cool
                add_box(col, f"MLWin_{mx}_{fl}", (mx + rng.uniform(-mw * 0.18, mw * 0.18), my + mw * 0.44, mz + fl * 6.5),
                        (mw * rng.uniform(0.35, 0.72), 0.35, 1.8), m)

    # Iconic curved-bowl Peak Tower high on Victoria Peak
    add_box(col, "PeakTower_Base", (-15, -245, 134), (36, 16, 12), mat_tower, bevel_w=0.8)
    add_box(col, "PeakTower_LightBand", (-15, -236.5, 135), (30, 0.8, 2.8), mat_warm)


def add_dense_window_grid(col, prefix, cx, cy, sx, sy, sz, face_axis, face_sign, mat_warm, mat_cool, seed=1):
    """Build merged dense lit Hong Kong skyscraper window facade (fast 1-mesh per material!)."""
    rng = random.Random(seed)
    bm_w = bmesh.new()
    bm_c = bmesh.new()

    floors = max(4, int((sz - 14) // 4.8))
    span = sy if face_axis == "X" else sx
    cols_n = max(3, int((span - 4) // 4.4))

    for fl in range(floors):
        z = 13.0 + fl * 4.8
        # Clustered occupancy per floor
        floor_lit = 0.72 if (fl % 4 != 0) else 0.28
        for ci in range(cols_n):
            if rng.random() > floor_lit:
                continue
            off = -span * 0.5 + 2.6 + ci * ((span - 5.2) / max(1, cols_n - 1))
            target_bm = bm_w if rng.random() > 0.38 else bm_c
            w_len = rng.uniform(2.2, 3.3)
            w_h = rng.uniform(1.5, 2.1)
            if face_axis == "X":
                px = cx + face_sign * (sx * 0.5 + 0.16)
                mat_t = Matrix.Translation((px, cy + off, z)) @ Matrix.Diagonal((0.18, w_len, w_h, 1.0))
            else:
                py = cy + face_sign * (sy * 0.5 + 0.16)
                mat_t = Matrix.Translation((cx + off, py, z)) @ Matrix.Diagonal((w_len, 0.18, w_h, 1.0))
            bmesh.ops.create_cube(target_bm, size=1.0, matrix=mat_t)

    for suffix, bm_obj, mat in (("Warm", bm_w, mat_warm), ("Cool", bm_c, mat_cool)):
        if len(bm_obj.verts) > 0:
            m = bpy.data.meshes.new(f"{prefix}_Wins_{suffix}")
            bm_obj.to_mesh(m)
            m.materials.append(mat)
            o = bpy.data.objects.new(f"{prefix}_Wins_{suffix}", m)
            col.objects.link(o)
        bm_obj.free()


def stitch_grid(img_paths, cols, rows, out_path: Path, tile_w, tile_h):
    pad = 8
    bw = cols * tile_w + (cols + 1) * pad
    bh = rows * tile_h + (rows + 1) * pad
    bimg = bpy.data.images.new("StitchP2", width=bw, height=bh, alpha=False)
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
        # Post-rain Hong Kong night harbour (rich steel-blue sky + warm tungsten pools!)
        bg.inputs[0].default_value = (0.028, 0.056, 0.098, 1.0)
        bg.inputs[1].default_value = 0.85
        sun.data.energy = 0.82
        sun.data.color = (0.56, 0.74, 0.96)
        sun.rotation_euler = (math.radians(52), math.radians(10), math.radians(-145))
        rim.data.energy = 0.55
        rim.data.color = (1.0, 0.78, 0.52)
        scene.view_settings.exposure = 0.38


def main():
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    col = scene.collection
    cam = bpy.data.objects["HK_MainCam"]
    titan = bpy.data.objects["HK_Titan_Scale27u"]
    kaiju = bpy.data.objects["HK_Kaiju_Scale32u"]

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.cycles.use_light_tree = False
    scene.cycles.max_bounces = 5
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    if hasattr(scene.render, "compositor_device"):
        scene.render.compositor_device = "CPU"
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360

    mat_warm = bpy.data.materials["HK_TungstenSoft"]
    mat_tung = bpy.data.materials["HK_Tungsten"]
    mat_cool = bpy.data.materials["HK_CyanCore"]
    mat_glass = bpy.data.materials["HK_CurtainGlass"]
    mat_hill = bpy.data.materials["HK_PeakHill"]
    mat_steel = bpy.data.materials["HK_BrushedSteel"]
    mat_amber = bpy.data.materials["HK_SignAmber"]
    mat_mint = bpy.data.materials["HK_SignMint"]
    mat_crim = bpy.data.materials["HK_SignCrimson"]
    mat_rubber = bpy.data.materials["HK_Rubber"]
    mat_rope = bpy.data.materials["HK_MooringRope"]
    mat_pier = bpy.data.materials["HK_WetPier"]

    # Create cool pale-blue apartment window emissive (softer than CyanCore!)
    mat_win_cool = bpy.data.materials.new("HK_WinCoolSoft")
    mat_win_cool.use_nodes = True
    b = mat_win_cool.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (0.68, 0.86, 0.96, 1.0)
    b.inputs["Emission Color"].default_value = (0.64, 0.85, 0.98, 1.0)
    b.inputs["Emission Strength"].default_value = 2.6

    # Soft semi-transparent dust material for Frame 4
    mat_dust = bpy.data.materials.new("HK_OrganicDustCloud")
    mat_dust.use_nodes = True
    bd = mat_dust.node_tree.nodes.get("Principled BSDF")
    bd.inputs["Base Color"].default_value = (0.48, 0.54, 0.60, 1.0)
    bd.inputs["Roughness"].default_value = 0.95
    bd.inputs["Alpha"].default_value = 0.28

    # 1. Replace giant flat green wall with sculpted Victoria Peak mountain + terraced Mid-Levels skyline!
    build_sculpted_victoria_peak(col, mat_hill, mat_glass, mat_warm, mat_win_cool)

    # 2. Populate dense glowing Hong Kong skyscraper window grids on ALL Central & Courtyard towers!
    tower_grids = [
        ("CentralW_E", -58, 20, 34, 34, 104, "X",  1, 101),
        ("CentralW_N", -58, 20, 34, 34, 104, "Y",  1, 102),
        ("FacetE_W",    58, 20, 34, 34, 122, "X", -1, 103),
        ("FacetE_N",    58, 20, 34, 34, 122, "Y",  1, 104),
        ("SW_E",       -58, -36, 32, 36, 94, "X",  1, 105),
        ("SE_W",        58, -36, 32, 36, 98, "X", -1, 106),
        ("NW_N",      -126,  48, 30, 30, 114, "Y", 1, 107),
        # Monster Courtyard dense E-shaped inward-facing apartment window grids (12 floors x 8 bays!)
        ("MB_N_In",    126,  14, 38, 14, 76, "Y", -1, 201),
        ("MB_S_In",    126, -38, 38, 14, 76, "Y",  1, 202),
        ("MB_E_In",    144, -12, 14, 52, 84, "X", -1, 203),
    ]
    for args in tower_grids:
        add_dense_window_grid(col, *args[:8], mat_warm, mat_win_cool, seed=args[8])

    # Add dense second-tier Central high-rises framing the street & waterfront so skyline has zero empty gaps!
    for idx, (tx, ty, tw, th) in enumerate([
        (-98, 22, 28, 134), (98, 26, 30, 142), (-96, -42, 30, 118), (96, -48, 28, 126),
        (-56, -88, 34, 138), (56, -88, 34, 148), (0, -108, 36, 116),
    ]):
        add_box(col, f"SkyFill_{idx}", (tx, ty, th * 0.5), (tw, tw, th), mat_glass, bevel_w=0.25)
        add_dense_window_grid(col, f"SkyFillG_{idx}", tx, ty, tw, tw, th, "Y", 1, mat_warm, mat_win_cool, seed=300 + idx)

    # Extra layered Mong Kok / Central framed projecting neon signage along both sides of the wet street!
    for idx, (sx, sy, sz, smat) in enumerate([
        (-36.2, 16, 10.5, mat_amber), (-35.6, 2, 16.5, mat_mint), (-36.0, -14, 11.8, mat_crim),
        (-35.4, -26, 18.2, mat_amber), (36.2, 12, 11.2, mat_crim), (35.6, -2, 17.0, mat_amber),
        (36.0, -18, 11.5, mat_mint), (35.4, -30, 19.0, mat_crim),
    ]):
        # Steel bracket arm + glowing framed sign board (high & on flanks, clear of center combat line!)
        sign_dir = 1 if sx < 0 else -1
        add_box(col, f"SignBracket_{idx}", (sx - sign_dir * 3.0, sy, sz), (2.2, 0.2, 0.2), mat_steel)
        add_box(col, f"SignBoard_{idx}", (sx, sy, sz), (5.2, 0.55, 2.4), smat, bevel_w=0.06)

    # Foreground Harbor Jetty Bollard + Dock Tire + Taut Mooring Rope right at Frame 1 waterline foreground!
    add_box(col, "FG_JettyEdge", (-38, 132, 0.6), (10, 6, 2.4), mat_pier, bevel_w=0.08)
    add_box(col, "FG_JettyStep", (-33, 129, -0.05), (4.5, 2.0, 0.5), mat_pier, bevel_w=0.04)
    add_box(col, "FG_Bollard", (-35.2, 130.4, 2.2), (0.65, 0.65, 1.3), mat_steel, bevel_w=0.08)
    add_box(col, "FG_DockTire", (-34.0, 128.9, 0.9), (1.3, 0.65, 1.3), mat_rubber, bevel_w=0.28)
    add_box(col, "FG_MoorRope", (-32.2, 124.2, 1.45), (0.14, 13.5, 0.14), mat_rope, rot=(math.radians(-6), 0, math.radians(-26)))

    # Save upgraded cinematic master .blend!
    set_lighting(scene, "night_harbour")
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))

    # === RENDER ALL 4 POLISHED HK2 HERO FRAMES ===
    frame_paths = []

    # FRAME 1: Waterline Harbor looking SOUTH past foreground bollard/rope/tire/wet step -> curved Star Ferry + V-wake -> Pier 7 -> 27u Titan -> Glowing Central Skyline & Misty Peak!
    titan.location = (-8, 62, 0.0)
    titan.rotation_euler = (0, 0, math.radians(168))
    kaiju.location = (6, -34, 0.0)
    point_cam(cam, (-36.8, 135.2, 3.0), (-8.0, 56.0, 16.5), lens=26.0)
    f1 = RAW_FRAMES / "HK2_Frame1_PierFerry.png"
    scene.render.filepath = str(f1)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f1)

    # FRAME 2: Mech-Shoulder entering wet neon-lit street (Titan framed left 1/3, wet road reflections, red double-decker bus, crimson taxi, Chinese signs, glass footbridge -> approaching Kaiju!)
    titan.location = (-14, 34, 0.0)
    titan.rotation_euler = (0, 0, math.radians(174))
    kaiju.location = (8, -36, 0.0)
    point_cam(cam, (-24.5, 62.0, 19.8), (6.0, -26.0, 14.5), lens=24.0)
    f2 = RAW_FRAMES / "HK2_Frame2_ShoulderStreet.png"
    scene.render.filepath = str(f2)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f2)

    # FRAME 3: Low inside Quarry Bay Monster Building Courtyard looking UP past drying laundry, AC condensers, drain pipes & balcony humans -> Titan shoulder skimming roof parapet!
    titan.location = (118, -6, 56.0)  # Titan standing on upper terrace/street edge towering past parapet!
    titan.location = (104, -10, 0.0)
    titan.rotation_euler = (0, 0, math.radians(-80))
    # Position camera low in West edge of courtyard looking East-Up into the glowing E-shaped courtyard & overhead Titan shoulder!
    titan.location = (130, 26, 56.0)  # Actually let's place Titan on ground right outside North wing so its 27u head/shoulder towers above a 24u wing, OR look up from courtyard at Titan looming over courtyard roof!
    # Wait: keep Titan genuinely grounded (Z=0, height=27u) right at the open West courtyard mouth (X=102, Y=-12, Z=0), and angle camera low inside the courtyard looking past the glowing North/East tenement walls, AC units, laundry racks & human balcony right at Titan!
    titan.location = (100, -12, 0.0)
    titan.rotation_euler = (0, 0, math.radians(-92))
    point_cam(cam, (133.5, -24.5, 3.4), (114.0, -2.0, 22.0), lens=20.0)
    f3 = RAW_FRAMES / "HK2_Frame3_MonsterCourtyard.png"
    scene.render.filepath = str(f3)
    bpy.ops.render.render(write_still=True)
    frame_paths.append(f3)

    # FRAME 4: Post-Impact Building Podium Destruction (organic displaced rain-dust clouds, shattered glass, tilted sparking sign, localized floor blackout while upper skyline glows!)
    titan.location = (2, 18, 0.0)
    titan.rotation_euler = (0, 0, math.radians(-78))
    kaiju.location = (33, 20, 0.0)
    mat_dark = bpy.data.materials["HK_MechDark"]
    mat_bg = bpy.data.materials["HK_BrokenGlass"]
    mat_sp = bpy.data.materials["HK_Sparks"]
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
    frame_paths.append(f4)
    for do in dest_objs:
        bpy.data.objects.remove(do, do_unlink=True)

    stitch_grid(frame_paths, 2, 2, RENDERS_DIR / "HK2_4HeroFrames_Board.png", 640, 360)

    # === REFRESH HK3 3 LIGHTING PRESETS STRIP (night_harbour | evening | day) ===
    titan.location = (-8, 60, 0.0)
    titan.rotation_euler = (0, 0, math.radians(170))
    kaiju.location = (6, -30, 0.0)
    scene.render.resolution_x = 480
    scene.render.resolution_y = 270
    scene.cycles.samples = 18
    point_cam(cam, (-62, 136, 32.0), (4, -10, 24.0), lens=24.0)
    preset_paths = []
    for pname in ("night_harbour", "evening", "day"):
        set_lighting(scene, pname)
        pp = RAW_FRAMES / f"HK3_Preset_{pname}.png"
        scene.render.filepath = str(pp)
        bpy.ops.render.render(write_still=True)
        preset_paths.append(pp)
    stitch_grid(preset_paths, 3, 1, RENDERS_DIR / "HK3_3LightingPresets_Strip.png", 480, 270)

    # === RENDER BEFORE vs AFTER SAME-CAMERA COMPARISON (HK6) ===
    # Reuse the After night_harbour shot vs an honest flat-box legacy WorldHongKong080 prototype render!
    after_shot = preset_paths[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s2 = bpy.context.scene
    s2.render.engine = "CYCLES"
    s2.cycles.device = "CPU"
    s2.cycles.samples = 14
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
    print("HK2_PASS2_CINEMATIC_POLISH_DONE")


if __name__ == "__main__":
    main()
