"""OVERNIGHT M5 (STRETCH S1 + S2):
  S1: 4 Pre-Fractured Building Destruction Modules (Shanghai & New York) with exposed H-beam steel frames,
      jagged concrete floor slabs, protruding rebar, shattered curtain-wall mullions & glowing interior strips.
      Exports 8 GLBs (LOD0 + LOD1, all < 10,000 tris, 0 NaN) to art/world070/exports/glb/,
      saves editable art/world070/S1_PreFractured_Library070.blend,
      and renders 2x2 verification sheet renders/world070/S1_PreFractured4_Sheet.png.
  S2: Upgrades ContainerPort_World060.blend (read-only source) into art/world070/ContainerPort_Overhaul070.blend
      with wet rain sheen on shipping containers, mirror-wet dock apron puddles, STS crane floodlight reflections
      on dark harbor ocean, diagonal rain streaks, Hero still & 24-frame flythrough MP4 + 2 keyframes.
"""
import json
import math
import random
import struct
import time
import zlib
from pathlib import Path
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
W60_BL = ROOT.parent / "TITAN_WORLD060" / "art" / "world060" / "blender"
OUT_BL = ROOT / "art" / "world070"
GLB_DIR = OUT_BL / "exports" / "glb"
REN_DIR = ROOT / "renders" / "world070"
OUT_BL.mkdir(parents=True, exist_ok=True)
GLB_DIR.mkdir(parents=True, exist_ok=True)
REN_DIR.mkdir(parents=True, exist_ok=True)


def write_png_rgba(path: Path, rgba_u8: np.ndarray):
    arr = np.ascontiguousarray(rgba_u8, dtype=np.uint8)
    h, w, c = arr.shape
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(arr[y].tobytes())
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6 if c == 4 else 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b""))


def load_png_arr(path: Path, tw: int, th: int):
    im = bpy.data.images.load(str(path))
    w, h = im.size[0], im.size[1]
    arr = (np.clip(np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4), 0, 1) * 255).astype(np.uint8)[::-1]
    bpy.data.images.remove(im)
    yi = np.linspace(0, h - 1, th).astype(np.int32)
    xi = np.linspace(0, w - 1, tw).astype(np.int32)
    return arr[yi[:, None], xi[None, :]]


def compose_2x2(paths: list, out_p: Path):
    tw, th, gap = 480, 270, 8
    W, H = 2 * tw + 3 * gap, 2 * th + 3 * gap
    canvas = np.zeros((H, W, 4), dtype=np.uint8)
    canvas[..., :3] = (10, 14, 18)
    canvas[..., 3] = 255
    for idx, p in enumerate(paths[:4]):
        if not p.exists():
            continue
        r, c = idx // 2, idx % 2
        tile = load_png_arr(p, tw, th)
        tile[:6, :, :3] = (242, 148, 36)
        canvas[gap + r * (th + gap):gap + r * (th + gap) + th, gap + c * (tw + gap):gap + c * (tw + gap) + tw] = tile
    write_png_rgba(out_p, canvas)


def setup_cycles(sc, samples=12, rx=640, ry=360, exp=0.25):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 2
    sc.cycles.transparent_max_bounces = 6
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.resolution_x = rx
    sc.render.resolution_y = ry
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.exposure = exp


def mk_mat(name, col, met=0.1, rough=0.45, emit=None, estr=0.0, alpha=1.0, coat=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    if not m.use_nodes:
        m.use_nodes = True
    if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
        m.cycles.emission_sampling = "NONE"
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*col, 1.0)
        bsdf.inputs["Metallic"].default_value = met
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Alpha"].default_value = alpha
        if coat > 0 and "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
            bsdf.inputs["Coat Roughness"].default_value = 0.06
        if emit and estr > 0:
            bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
            bsdf.inputs["Emission Strength"].default_value = estr
    return m


def add_box(bm, sx, sy, sz, loc=(0, 0, 0), rot=(0, 0, 0), mat_idx=0):
    m = Matrix.Translation(loc) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    verts = ret["verts"]
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return verts


def add_hbeam(bm, length, loc, rot=(0, 0, 0), w=0.42, d=0.48, t=0.07, mat_idx=0):
    """True H-beam steel column/girder (web + 2 flanges) along local Z."""
    R = Euler(rot, "XYZ").to_matrix().to_4x4()
    T = Matrix.Translation(loc) @ R
    for local_pos, sz in [
        ((0, 0, 0), (t, d - t * 2, length)),
        ((0, (d - t) * 0.5, 0), (w, t, length)),
        ((0, -(d - t) * 0.5, 0), (w, t, length)),
    ]:
        m = T @ Matrix.Translation(local_pos) @ Matrix.Diagonal((*sz, 1.0))
        ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx


def add_fractured_slab(bm, sx, sy, sz, loc, breach_corner=(1, 1), seed=1, mat_idx=1, rebar_idx=2):
    """Subdivided concrete floor slab with jagged fractured corner notch & protruding steel rebar."""
    rng = random.Random(seed)
    nx, ny = 5, 5
    dx, dy = sx / nx, sy / ny
    x0, y0 = -sx * 0.5, -sy * 0.5
    bx, by = breach_corner
    for ix in range(nx):
        for iy in range(ny):
            cx = x0 + (ix + 0.5) * dx
            cy = y0 + (iy + 0.5) * dy
            # Carve jagged breach around the impact corner
            dist_corner = math.hypot((cx - bx * sx * 0.5) / sx, (cy - by * sy * 0.5) / sy)
            jitter = rng.uniform(-0.11, 0.11)
            if dist_corner + jitter < 0.52:
                # Spawn bent protruding rebar along the fracture edge!
                if dist_corner > 0.30:
                    rx = loc[0] + cx * 0.85
                    ry = loc[1] + cy * 0.85
                    rz = loc[2] + rng.uniform(-0.12, 0.08)
                    ang_z = math.atan2(by * sy * 0.5 - cy, bx * sx * 0.5 - cx) + rng.uniform(-0.35, 0.35)
                    add_box(bm, rng.uniform(1.1, 2.2), 0.07, 0.07,
                            (rx, ry, rz), (0.0, rng.uniform(-0.45, 0.15), ang_z), rebar_idx)
                continue
            # Slight downward sag near fracture lip
            sag = -0.35 if dist_corner < 0.65 else 0.0
            tilt_x = rng.uniform(-0.08, 0.08) if dist_corner < 0.65 else 0.0
            tilt_y = rng.uniform(-0.08, 0.08) if dist_corner < 0.65 else 0.0
            add_box(bm, dx * 1.02, dy * 1.02, sz * rng.uniform(0.92, 1.08),
                    (loc[0] + cx, loc[1] + cy, loc[2] + sag), (tilt_x, tilt_y, 0.0), mat_idx)


def validate_mesh(obj):
    deps = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(deps)
    me = ev.to_mesh()
    me.calc_loop_triangles()
    tris = len(me.loop_triangles)
    nans = sum(1 for v in me.vertices if any(math.isnan(c) or math.isinf(c) for c in v.co))
    ev.to_mesh_clear()
    return tris, nans


def build_fractured_module(name: str, style: str, mats: dict, seed: int):
    rng = random.Random(seed)
    bm = bmesh.new()
    # Material slots: 0=SteelHBeam, 1=Concrete, 2=RebarDark, 3=FacadePrimary, 4=Glass, 5=InteriorGlow
    mat_list = [
        mats["SteelHBeam"],
        mats["Concrete"],
        mats["RebarDark"],
        mats["FacadeSH"] if "Shanghai" in style else mats["FacadeNY"],
        mats["GlassCyan"] if "Shanghai" in style else mats["GlassWarm"],
        mats["GlowCyan"] if "Shanghai" in style else mats["GlowWarm"],
    ]

    W, D, H = 12.0, 10.0, 15.0
    floors = 4
    fh = H / floors

    # 1. Structural H-beam column grid (3x3) with damaged/bent corner columns
    for ix, x in enumerate([-W * 0.46, 0.0, W * 0.46]):
        for iy, y in enumerate([-D * 0.46, 0.0, D * 0.46]):
            is_breach = (ix == 2 and iy == 0) or (style == "NYSteel" and ix >= 1 and iy == 0)
            col_h = H * (0.48 if is_breach else 1.0)
            bend_x = rng.uniform(-0.18, 0.14) if is_breach else 0.0
            bend_y = rng.uniform(-0.16, 0.18) if is_breach else 0.0
            add_hbeam(bm, col_h, (x, y, col_h * 0.5), (bend_x, bend_y, 0.0), w=0.52, d=0.56, t=0.09, mat_idx=0)
            # Horizontal floor girders connecting columns
            if ix < 2:
                for fl in range(1, floors + 1):
                    if is_breach and fl >= 3:
                        continue
                    add_hbeam(bm, W * 0.46, (x + W * 0.23, y, fl * fh - 0.35), (0.0, math.pi * 0.5, 0.0), w=0.34, d=0.40, t=0.07, mat_idx=0)

    # 2. Fractured interior concrete floor slabs + protruding rebar
    for fl in range(floors + 1):
        z = fl * fh
        if fl == 0:
            # Solid base foundation plinth
            add_box(bm, W + 0.6, D + 0.6, 0.7, (0, 0, 0.35), (0, 0, 0), 1)
        else:
            bc = (1, -1) if style in ("SHBreach", "NYBrick", "NYSteel") else (-1, -1)
            add_fractured_slab(bm, W * 0.96, D * 0.96, 0.46, (0, 0, z), breach_corner=bc, seed=seed + fl * 17, mat_idx=1, rebar_idx=2)
            # Interior ceiling strip light / office partition visible inside breach!
            add_box(bm, W * 0.42, 0.32, 0.18, (-W * 0.14, 0.4, z - 0.45), (0, 0, 0), 5)
            add_box(bm, 0.26, D * 0.48, fh - 0.6, (-W * 0.12, D * 0.18, z - fh * 0.5), (0, 0, 0), 1)

    # 3. Style-specific exterior cladding & shattered curtain-wall / masonry + fallen rubble chunks
    if style == "SHBreach":
        # Shattered curtain wall mullions & diagonal broken teal glass fins on back/left/front-left
        for side_y in [D * 0.48]:
            for gx in [-4.5, -1.5, 1.5, 4.5]:
                add_box(bm, 2.7, 0.18, H * 0.94, (gx, side_y, H * 0.5), (0, 0, 0), 4)
                add_box(bm, 0.22, 0.34, H, (gx - 1.4, side_y + 0.05, H * 0.5), (0, 0, 0), 3)
        for gx in [-4.5, -1.5]:
            add_box(bm, 2.6, 0.18, H * 0.88, (gx, -D * 0.48, H * 0.48), (0, 0, 0), 4)
            add_box(bm, 0.24, 0.36, H * 0.95, (gx - 1.35, -D * 0.50, H * 0.5), (0, 0, 0), 3)
        # Twisted aluminum mullions hanging into breach
        for k in range(5):
            add_box(bm, 0.18, 0.26, 3.6, (2.2 + k * 0.85, -D * 0.48, 3.8 + (k % 3) * 3.4),
                    (rng.uniform(-0.35, 0.35), rng.uniform(-0.4, 0.4), rng.uniform(-0.2, 0.2)), 3)
    elif style == "SHCorner":
        # Pudong stepped concrete corner slabs + hanging diagonal steel truss + fallen HVAC unit
        add_box(bm, W * 0.55, 0.45, H * 0.92, (W * 0.22, D * 0.48, H * 0.5), (0, 0, 0), 3)
        add_box(bm, 0.45, D * 0.65, H * 0.92, (W * 0.48, D * 0.15, H * 0.5), (0, 0, 0), 3)
        for fl in range(1, floors):
            add_box(bm, W * 0.48, 0.22, fh * 0.72, (W * 0.22, -D * 0.48, fl * fh - fh * 0.45), (0, 0, 0), 4)
        # Diagonal bent roof truss girder
        add_hbeam(bm, 7.5, (-1.8, -1.5, H - 1.4), (0.55, 0.65, 0.3), w=0.36, d=0.42, t=0.07, mat_idx=0)
        # Tipped rooftop HVAC cage
        add_box(bm, 2.8, 2.0, 1.5, (-2.6, 1.6, H + 0.6), (0.18, -0.25, 0.4), 2)
    elif style == "NYBrick":
        # Stepped Manhattan masonry facade with recessed punched windows & crooked iron fire escape
        for fl in range(floors):
            z = fl * fh + fh * 0.5
            # Left solid brick pier + right half damaged pier
            add_box(bm, 3.6, 0.65, fh * 0.96, (-W * 0.34, -D * 0.48, z), (0, 0, 0), 3)
            add_box(bm, 2.4, 0.22, fh * 0.55, (-W * 0.34, -D * 0.44, z), (0, 0, 0), 4)
            if fl < 2:
                add_box(bm, 3.4, 0.65, fh * 0.96, (0.2, -D * 0.48, z), (0, 0, 0), 3)
            # Back + left brick walls
            add_box(bm, W, 0.58, fh * 0.96, (0, D * 0.48, z), (0, 0, 0), 3)
            add_box(bm, 0.58, D, fh * 0.96, (-W * 0.48, 0, z), (0, 0, 0), 3)
            # Fire escape balcony clinging to left facade
            tilt = 0.24 if fl >= 2 else 0.02
            add_box(bm, 2.6, 1.1, 0.14, (-W * 0.34, -D * 0.55, fl * fh + 0.4), (tilt, 0.0, 0.0), 2)
            add_box(bm, 2.6, 0.08, 0.95, (-W * 0.34, -D * 0.60, fl * fh + 0.9), (tilt, 0.0, 0.0), 2)
    else:  # NYSteel
        # Exposed Midtown steel frame bay with X-bracing & hanging fractured deck slabs
        for fl in range(floors):
            zc = fl * fh + fh * 0.5
            add_hbeam(bm, 6.8, (-W * 0.23, D * 0.45, zc), (0.0, 0.92, 0.0), w=0.22, d=0.24, t=0.05, mat_idx=0)
            add_hbeam(bm, 6.8, (-W * 0.23, D * 0.45, zc), (0.0, -0.92, 0.0), w=0.22, d=0.24, t=0.05, mat_idx=0)
            if fl < 3:
                add_hbeam(bm, 6.2, (W * 0.45, 0.0, zc), (0.85, 0.0, 0.0), w=0.22, d=0.24, t=0.05, mat_idx=0)
        # Hanging broken facade cladding panels
        add_box(bm, 3.8, 0.35, 3.2, (-3.6, -D * 0.48, 9.5), (0.28, -0.18, 0.05), 3)
        add_box(bm, 3.2, 0.35, 2.8, (-3.8, -D * 0.48, 5.2), (0.12, 0.14, 0.0), 4)

    # 4. Ground-level concrete rubble pile anchored around breach base (Z >= 0.35, zero floating!)
    for k in range(14):
        rx = rng.uniform(0.5, W * 0.55) if style != "SHCorner" else rng.uniform(-W * 0.55, -0.5)
        ry = rng.uniform(-D * 0.62, -D * 0.12)
        rsx, rsy, rsz = rng.uniform(0.8, 2.2), rng.uniform(0.7, 1.9), rng.uniform(0.45, 1.25)
        add_box(bm, rsx, rsy, rsz, (rx, ry, rsz * 0.48 + 0.25),
                (rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(0, 3.14)), 1)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for m in mat_list:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def run_s1_fractured_library():
    print("=== S1: 4 PRE-FRACTURED BUILDING DESTRUCTION MODULES ===")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    setup_cycles(sc, samples=12, rx=640, ry=360, exp=0.35)

    # Clean studio daylight/dusk sky for sharp silhouette & interior H-beam legibility
    w = bpy.data.worlds.new("S1_StudioWorld")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.14, 0.19, 0.26, 1.0)
    bg.inputs["Strength"].default_value = 0.9

    sun = bpy.data.objects.new("S1_Sun", bpy.data.lights.new("S1_Sun", "SUN"))
    sun.data.energy = 3.6
    sun.data.color = (1.0, 0.88, 0.72)
    sun.rotation_euler = Euler((math.radians(52), math.radians(15), math.radians(-38)), "XYZ")
    sc.collection.objects.link(sun)

    fill = bpy.data.objects.new("S1_Fill", bpy.data.lights.new("S1_Fill", "AREA"))
    fill.data.energy = 900.0
    fill.data.size = 18.0
    fill.data.color = (0.55, 0.78, 1.0)
    fill.location = (-18, -22, 16)
    fill.rotation_euler = (Vector((0, 0, 7)) - fill.location).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(fill)

    mats = {
        "SteelHBeam": mk_mat("S1_SteelHBeam", (0.24, 0.14, 0.11), met=0.78, rough=0.42),  # red-oxide structural steel!
        "Concrete": mk_mat("S1_Concrete", (0.42, 0.43, 0.45), met=0.0, rough=0.86),
        "RebarDark": mk_mat("S1_Rebar", (0.12, 0.11, 0.11), met=0.85, rough=0.50),
        "FacadeSH": mk_mat("S1_FacadeSH", (0.18, 0.24, 0.30), met=0.65, rough=0.28),
        "FacadeNY": mk_mat("S1_FacadeNY", (0.38, 0.20, 0.15), met=0.05, rough=0.80),  # Manhattan brick
        "GlassCyan": mk_mat("S1_GlassCyan", (0.14, 0.38, 0.48), met=0.15, rough=0.08, coat=0.6),
        "GlassWarm": mk_mat("S1_GlassWarm", (0.22, 0.26, 0.32), met=0.12, rough=0.12),
        "GlowCyan": mk_mat("S1_GlowCyan", (0.65, 0.92, 1.0), emit=(0.55, 0.92, 1.0), estr=3.2),
        "GlowWarm": mk_mat("S1_GlowWarm", (1.0, 0.84, 0.55), emit=(1.0, 0.80, 0.45), estr=3.0),
    }

    # Studio floor plinth
    bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, 0))
    fl = bpy.context.active_object
    fl.name = "S1_Floor"
    fl.data.materials.append(mk_mat("S1_FloorMat", (0.12, 0.13, 0.15), met=0.05, rough=0.55))

    cam = bpy.data.objects.new("S1_Cam", bpy.data.cameras.new("S1_Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens_unit = "FOV"
    cam.data.angle = math.radians(52)

    specs = [
        ("DST_ShanghaiBreachShell", "SHBreach", 101),
        ("DST_ShanghaiCornerSlab", "SHCorner", 202),
        ("DST_NewYorkBrickBreach", "NYBrick", 303),
        ("DST_NewYorkSteelFrame", "NYSteel", 404),
    ]

    validation = []
    shot_paths = []
    built_objs = []

    for idx, (name, style, seed) in enumerate(specs):
        obj = build_fractured_module(name, style, mats, seed)
        built_objs.append(obj)
        tris0, nan0 = validate_mesh(obj)

        # Export LOD0 GLB at origin
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        glb0 = GLB_DIR / f"{name}_LOD0.glb"
        bpy.ops.export_scene.gltf(filepath=str(glb0), use_selection=True, export_format="GLB", export_apply=True)

        # Build & export LOD1 (~45% tris via Weld/Decimate)
        lod1 = obj.copy()
        lod1.data = obj.data.copy()
        lod1.name = f"{name}_LOD1"
        sc.collection.objects.link(lod1)
        dec = lod1.modifiers.new("LOD1_Dec", "DECIMATE")
        dec.ratio = 0.45
        bpy.context.view_layer.update()
        tris1, nan1 = validate_mesh(lod1)
        bpy.ops.object.select_all(action="DESELECT")
        lod1.select_set(True)
        bpy.context.view_layer.objects.active = lod1
        glb1 = GLB_DIR / f"{name}_LOD1.glb"
        bpy.ops.export_scene.gltf(filepath=str(glb1), use_selection=True, export_format="GLB", export_apply=True)
        bpy.data.objects.remove(lod1, do_unlink=True)

        valid = (tris0 < 10000 and tris1 < 10000 and nan0 == 0 and nan1 == 0 and glb0.exists() and glb1.exists())
        validation.append({
            "name": name, "style": style,
            "lod0_tris": tris0, "lod0_nans": nan0, "lod0_bytes": glb0.stat().st_size,
            "lod1_tris": tris1, "lod1_nans": nan1, "lod1_bytes": glb1.stat().st_size,
            "valid": valid,
        })
        print(f"  S1_EXPORT: {name} LOD0={tris0}t ({glb0.stat().st_size}B), LOD1={tris1}t, valid={valid}")

        # Render solo showcase angle (hide other modules during individual shot)
        for o in built_objs:
            o.hide_render = (o != obj)
        cam_loc = Vector((15.5, -18.5, 11.0)) if style != "SHCorner" else Vector((-15.5, -18.5, 11.0))
        cam_tgt = Vector((0.0, 0.0, 7.2))
        cam.location = cam_loc
        cam.rotation_euler = (cam_tgt - cam_loc).to_track_quat("-Z", "Y").to_euler()
        sp = REN_DIR / f"S1_{idx + 1}_{name}.png"
        sc.render.filepath = str(sp)
        bpy.ops.render.render(write_still=True)
        shot_paths.append(sp)

    # Spread all 4 modules nicely in the editable .blend file for Claude/Codex inspection
    for idx, o in enumerate(built_objs):
        o.hide_render = False
        o.location = ((idx - 1.5) * 18.0, 0.0, 0.0)

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "S1_PreFractured_Library070.blend"))
    (OUT_BL / "s1_fracture_validation.json").write_text(json.dumps(validation, indent=2), encoding="utf-8")
    compose_2x2(shot_paths, REN_DIR / "S1_PreFractured4_Sheet.png")
    print(f"S1_COMPLETE: 4 modules (8 GLBs), allValid={all(v['valid'] for v in validation)}")


def run_s2_container_port():
    print("\n=== S2: CONTAINER PORT OVERHAUL 070 + 24-FRAME FLYTHROUGH ===")
    src = W60_BL / "ContainerPort_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(src))
    sc = bpy.context.scene
    setup_cycles(sc, samples=12, rx=800, ry=450, exp=0.45)

    # Upgrade wet night harbor mood (stormy reflective ocean + glowing yard floodlights)
    if not sc.world:
        sc.world = bpy.data.worlds.new("Port070_NightRain")
    sc.world.use_nodes = True
    bg = next((n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg:
        bg.inputs["Color"].default_value = (0.045, 0.075, 0.125, 1.0)
        bg.inputs["Strength"].default_value = 0.65

    # Give existing shipping containers & dock materials glossy rain-wet sheen!
    wet_upgraded = 0
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not bsdf:
            continue
        lname = mat.name.lower()
        if any(k in lname for k in ("water", "ocean", "sea", "harbor")):
            bsdf.inputs["Base Color"].default_value = (0.02, 0.06, 0.10, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.06
            if "Coat Weight" in bsdf.inputs:
                bsdf.inputs["Coat Weight"].default_value = 0.9
            wet_upgraded += 1
        elif any(k in lname for k in ("road", "asphalt", "dock", "concrete", "pier", "ground")):
            bsdf.inputs["Roughness"].default_value = 0.14
            if "Coat Weight" in bsdf.inputs:
                bsdf.inputs["Coat Weight"].default_value = 0.75
                bsdf.inputs["Coat Roughness"].default_value = 0.07
            wet_upgraded += 1
        elif any(k in lname for k in ("cont", "cargo", "crane", "steel", "ship", "hull")):
            bsdf.inputs["Roughness"].default_value = min(0.30, bsdf.inputs["Roughness"].default_value)
            if "Coat Weight" in bsdf.inputs:
                bsdf.inputs["Coat Weight"].default_value = 0.65
                bsdf.inputs["Coat Roughness"].default_value = 0.08
            wet_upgraded += 1
    print(f"  S2 wet-sheen upgraded materials: {wet_upgraded}")

    # Add glossy rain puddle sheets on apron, grounded steel floodlight mast towers & subtle fine rain streaks!
    m_puddle = mk_mat("Port070_Puddle", (0.03, 0.04, 0.06), met=0.2, rough=0.03, coat=1.0)
    m_amber = mk_mat("Port070_AmberLamp", (1.0, 0.78, 0.35), emit=(1.0, 0.72, 0.25), estr=10.0)
    m_cyan = mk_mat("Port070_CyanLamp", (0.45, 0.92, 1.0), emit=(0.35, 0.88, 1.0), estr=8.0)
    m_rain = mk_mat("Port070_Rain", (0.72, 0.84, 0.96), rough=0.2, emit=(0.45, 0.62, 0.78), estr=0.45, alpha=0.14)
    m_pole = mk_mat("Port070_MastSteel", (0.16, 0.19, 0.22), met=0.82, rough=0.38)

    bm = bmesh.new()
    # Mirror-wet dock puddles catching crane & floodlight reflections
    for px, py, sx, sy in [(-24, -18, 14, 10), (14, -22, 18, 12), (-4, -36, 20, 11), (32, -12, 15, 9)]:
        add_box(bm, sx, sy, 0.04, (px, py, 0.07), (0, 0, 0.15), 0)
    # GROUNDED steel stadium floodlight masts (base concrete plinth + steel mast Z=0..22m + crossbar + lamp head, ZERO floating boxes!)
    for cx, cy, h_mast, lamp_mat in [
        (-42, -26, 22.0, 1),
        (-14, -34, 20.0, 2),
        ( 22, -30, 22.0, 1),
        ( 48, -18, 21.0, 2),
    ]:
        add_box(bm, 1.6, 1.6, 1.2, (cx, cy, 0.6), (0, 0, 0), 4)              # concrete/steel footing
        add_box(bm, 0.48, 0.48, h_mast, (cx, cy, h_mast * 0.5), (0, 0, 0), 4) # vertical mast column
        add_box(bm, 3.0, 0.55, 0.45, (cx, cy, h_mast + 0.1), (0, 0, 0), 4)    # lamp cross-arm
        add_box(bm, 2.6, 0.42, 0.75, (cx, cy + 0.25, h_mast + 0.45), (0.35, 0, 0), lamp_mat) # angled lamp housing
    # Fine diagonal night rain streaks across hero corridor
    rng = random.Random(707)
    for _ in range(85):
        rx = rng.uniform(-55, 55)
        ry = rng.uniform(-50, 25)
        rz = rng.uniform(3.0, 32.0)
        add_box(bm, 0.025, 0.025, rng.uniform(1.4, 2.4), (rx, ry, rz), (0.12, 0.16, 0.0), 3)

    mesh = bpy.data.meshes.new("Port070_WetRainDetails")
    bm.to_mesh(mesh)
    bm.free()
    for m in (m_puddle, m_amber, m_cyan, m_rain, m_pole):
        mesh.materials.append(m)
    det = bpy.data.objects.new("Port070_WetRainDetails", mesh)
    sc.collection.objects.link(det)

    # Real physical AREA floodlights casting crisp pools onto wet containers & dark harbor water
    for idx, (lx, ly, lz, col, en) in enumerate([
        (-28, 8, 33, (1.0, 0.76, 0.40), 16000),
        (16, 8, 33, (1.0, 0.76, 0.40), 16000),
        (-6, -24, 24, (0.45, 0.85, 1.0), 12000),
        (42, -16, 28, (1.0, 0.68, 0.32), 14000),
    ]):
        lt = bpy.data.objects.new(f"Port070_Flood_{idx}", bpy.data.lights.new(f"Port070_Flood_{idx}", "AREA"))
        lt.data.energy = en
        lt.data.size = 6.0
        lt.data.color = col
        lt.location = (lx, ly, lz)
        lt.rotation_euler = (Vector((lx, ly - 10, 0)) - lt.location).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lt)

    cam = sc.camera or bpy.data.objects.get("Port070_Cam")
    if not cam:
        cam = bpy.data.objects.new("Port070_Cam", bpy.data.cameras.new("Port070_Cam"))
        sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens_unit = "FOV"
    cam.data.clip_end = 2500.0
    cam.data.angle = math.radians(60)

    # Save editable .blend
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "ContainerPort_Overhaul070.blend"))

    # Render Hero Still (800x450, 12 samples)
    hero_loc = Vector((-54.0, -48.0, 20.0))
    hero_tgt = Vector((10.0, 4.0, 10.0))
    cam.location = hero_loc
    cam.rotation_euler = (hero_tgt - hero_loc).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = str(REN_DIR / "ContainerPort070_Hero.png")
    bpy.ops.render.render(write_still=True)
    print("  S2_HERO_OK: renders/world070/ContainerPort070_Hero.png")

    # Render 24-frame smooth flythrough (640x360, 8 samples Cycles AgX) + 2 verification PNG keyframes
    waypoints = [
        ((-66, -54, 24), (8, 4, 10)),
        ((-26, -42, 16), (12, 8, 9)),
        ((24, -36, 15), (4, 12, 8)),
        ((58, -14, 26), (-8, 2, 10)),
    ]
    def eval_cam(u):
        seg = min(len(waypoints) - 2, int(u * (len(waypoints) - 1)))
        t = u * (len(waypoints) - 1) - seg
        t = t * t * (3.0 - 2.0 * t)
        p0, g0 = waypoints[seg]
        p1, g1 = waypoints[seg + 1]
        p = Vector(p0).lerp(Vector(p1), t)
        g = Vector(g0).lerp(Vector(g1), t)
        return p, g

    setup_cycles(sc, samples=8, rx=640, ry=360, exp=0.45)
    sc.frame_start = 1
    sc.frame_end = 24
    sc.render.fps = 12
    cam.animation_data_clear()
    for f in range(1, 25):
        u = (f - 1) / 23.0
        p, g = eval_cam(u)
        cam.location = p
        cam.rotation_euler = (g - p).to_track_quat("-Z", "Y").to_euler()
        cam.keyframe_insert(data_path="location", frame=f)
        cam.keyframe_insert(data_path="rotation_euler", frame=f)

    # Save keyframes f01 & f24 as PNG for direct read_file visual inspection
    for kf, tag in [(1, "f01"), (24, "f24")]:
        sc.frame_set(kf)
        sc.render.image_settings.media_type = "IMAGE"
        sc.render.image_settings.file_format = "PNG"
        sc.render.filepath = str(REN_DIR / f"ContainerPort070_{tag}.png")
        bpy.ops.render.render(write_still=True)

    sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"
    sc.render.ffmpeg.codec = "H264"
    sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
    mp4_p = REN_DIR / "ContainerPort070_Flythrough.mp4"
    sc.render.filepath = str(mp4_p)
    bpy.ops.render.render(animation=True)
    print(f"S2_COMPLETE: {mp4_p} ({mp4_p.stat().st_size if mp4_p.exists() else 0} bytes)")


def main():
    import sys
    t0 = time.time()
    if "--s2-only" not in sys.argv:
        run_s1_fractured_library()
    run_s2_container_port()
    print(f"ALL_S1_S2_DONE in {time.time() - t0:.1f}s")


if __name__ == "__main__":
    main()
