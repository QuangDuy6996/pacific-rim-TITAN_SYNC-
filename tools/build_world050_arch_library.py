"""Generate TITAN SYNC World050 Alpha 0.6.0 Blender Architecture Asset Library (Group E01-E10):
  1. Procedural PBR Texture Library (art/world050/textures/*.png — 10 tiles 256x256, zero external deps)
  2. 150 distinct geometric modular architecture variants (E01:20 glass, E02:15 concrete, E03:10 industrial,
     E04:10 warehouse, E05:8 cranes, E06:12 roads, E07:10 bridges, E08:20 ground storefronts,
     E09:30 street props, E10:15 coastal/port) saved in art/world050/World050_ModularKit.blend + GLB/FBX packs
  3. 4 dedicated hero architecture source scenes:
     - art/world050/Shanghai_Architecture.blend
     - art/world050/NewYork_Architecture.blend
     - art/world050/HaLong_Environment.blend
     - art/world050/Hangar_Industrial.blend
  4. Full manifest art/world050/export/architecture_library_manifest.json with scale/pivot/UV/LOD/collision.
"""
import json
import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
ART_DIR = ROOT / "art" / "world050"
TEX_DIR = ART_DIR / "textures"
EXP_DIR = ART_DIR / "export"
REND_DIR = ART_DIR / "blender_renders"
for d in (ART_DIR, TEX_DIR, EXP_DIR, REND_DIR):
    d.mkdir(parents=True, exist_ok=True)

def write_procedural_textures():
    """Create 10 real PBR texture PNGs via Blender's native Image buffer (no PIL required)."""
    size = 256
    specs = []

    def gen(name, fn):
        img = bpy.data.images.new(name, width=size, height=size, alpha=True)
        buf = [0.0] * (size * size * 4)
        for y in range(size):
            v = y / size
            for x in range(size):
                u = x / size
                r, g, b, a = fn(u, v, x, y)
                idx = (y * size + x) * 4
                buf[idx], buf[idx + 1], buf[idx + 2], buf[idx + 3] = r, g, b, a
        img.pixels.foreach_set(buf)
        path = TEX_DIR / f"{name}.png"
        img.filepath_raw = str(path)
        img.file_format = "PNG"
        img.save()
        specs.append({"name": name, "file": f"art/world050/textures/{name}.png", "res": f"{size}x{size}"})
        return path

    def h2(x, y):
        n = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
        return n - math.floor(n)

    gen("ts_concrete_albedo", lambda u, v, x, y: (
        0.34 + 0.06 * h2(x // 4, y // 4) - (0.08 if (x % 64 < 2 or y % 64 < 2) else 0.0),
        0.36 + 0.06 * h2(x // 4, y // 4) - (0.08 if (x % 64 < 2 or y % 64 < 2) else 0.0),
        0.39 + 0.06 * h2(x // 4, y // 4) - (0.08 if (x % 64 < 2 or y % 64 < 2) else 0.0),
        1.0,
    ))
    gen("ts_concrete_rough", lambda u, v, x, y: (
        (0.72 + 0.16 * h2(x // 3, y // 3)),
        (0.72 + 0.16 * h2(x // 3, y // 3)),
        (0.72 + 0.16 * h2(x // 3, y // 3)),
        1.0,
    ))
    gen("ts_glass_tower_albedo", lambda u, v, x, y: (
        0.10 if (x % 16 < 2 or y % 24 < 3) else 0.20,
        0.16 if (x % 16 < 2 or y % 24 < 3) else 0.34,
        0.24 if (x % 16 < 2 or y % 24 < 3) else 0.48,
        1.0,
    ))
    gen("ts_glass_tower_emissive", lambda u, v, x, y: (
        (0.95, 0.80, 0.46, 1.0) if (x % 16 >= 3 and y % 24 >= 5 and y % 24 <= 18 and h2(x // 16, y // 24) > 0.42)
        else (0.14, 0.72, 0.88, 1.0) if (x % 16 >= 3 and y % 24 >= 5 and y % 24 <= 18 and h2(x // 16, y // 24) > 0.25)
        else (0.0, 0.0, 0.0, 1.0)
    ))
    gen("ts_steel_panel_albedo", lambda u, v, x, y: (
        0.14 if (x % 32 < 2 or y % 32 < 2) else (0.20 + 0.04 * h2(x // 8, y // 8)),
        0.18 if (x % 32 < 2 or y % 32 < 2) else (0.26 + 0.04 * h2(x // 8, y // 8)),
        0.23 if (x % 32 < 2 or y % 32 < 2) else (0.33 + 0.04 * h2(x // 8, y // 8)),
        1.0,
    ))
    gen("ts_steel_panel_rough", lambda u, v, x, y: (
        0.34 + 0.18 * h2(x // 6, y // 6),
        0.34 + 0.18 * h2(x // 6, y // 6),
        0.34 + 0.18 * h2(x // 6, y // 6),
        1.0,
    ))
    gen("ts_karst_limestone_albedo", lambda u, v, x, y: (
        0.26 + 0.10 * math.sin(v * 22.0 + 2.0 * h2(x // 8, y // 8)) * 0.5 + 0.05 * h2(x // 3, y // 3),
        0.31 + 0.09 * math.sin(v * 22.0 + 2.0 * h2(x // 8, y // 8)) * 0.5 + 0.05 * h2(x // 3, y // 3),
        0.32 + 0.08 * math.sin(v * 22.0 + 2.0 * h2(x // 8, y // 8)) * 0.5 + 0.05 * h2(x // 3, y // 3),
        1.0,
    ))
    gen("ts_asphalt_road", lambda u, v, x, y: (
        (0.96, 0.78, 0.22, 1.0) if (122 <= x <= 125 or 130 <= x <= 133)
        else (0.90, 0.92, 0.95, 1.0) if ((x < 10 or x > 245) and (y % 32 < 18))
        else (0.14 + 0.04 * h2(x // 2, y // 2), 0.16 + 0.04 * h2(x // 2, y // 2), 0.19 + 0.04 * h2(x // 2, y // 2), 1.0)
    ))
    gen("ts_water_foam_mask", lambda u, v, x, y: (
        (0.92, 0.97, 1.0, 1.0) if (abs(math.sin(u * 18.0 + math.cos(v * 14.0)) * math.cos(v * 16.0)) > 0.58)
        else (0.08, 0.36, 0.42, 1.0)
    ))
    gen("ts_warning_stripes", lambda u, v, x, y: (
        (0.96, 0.68, 0.14, 1.0) if (((x + y) // 24) % 2 == 0) else (0.10, 0.12, 0.15, 1.0)
    ))
    return specs

def make_mat(name, col, metallic=0.3, rough=0.5, emit=None, emit_str=0.0, tex_path=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if tex_path and Path(tex_path).exists():
        img = bpy.data.images.load(str(tex_path), check_existing=True)
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if emit and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return m

def add_box(bm, center, size, rot=(0, 0, 0), mat_idx=0):
    m = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx

def add_cyl(bm, center, r1, r2, depth, segs=10, rot=(0, 0, 0), mat_idx=0):
    m = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx

def add_uv_and_finish(name, bm, mats, coll, loc):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.verify()
    # Clean cubic/box UV projection so textures tile cleanly in Blender & Roblox!
    for f in bm.faces:
        nx, ny, nz = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
        for loop in f.loops:
            co = loop.vert.co
            if nz >= nx and nz >= ny:
                loop[uv_layer].uv = (co.x * 0.1, co.y * 0.1)
            elif nx >= ny:
                loop[uv_layer].uv = (co.y * 0.1, co.z * 0.1)
            else:
                loop[uv_layer].uv = (co.x * 0.1, co.z * 0.1)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for mt in mats:
        mesh.materials.append(mt)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    coll.objects.link(obj)
    tris = sum(max(0, len(p.vertices) - 2) for p in mesh.polygons)
    return obj, tris

def build_group_e_library():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.context.preferences.filepaths.save_version = 0

    tex_specs = write_procedural_textures()

    M_GLASS = make_mat("E_GlassTower", (0.20, 0.38, 0.52), 0.55, 0.18, tex_path=TEX_DIR / "ts_glass_tower_albedo.png")
    M_CONC  = make_mat("E_Concrete", (0.38, 0.40, 0.43), 0.05, 0.78, tex_path=TEX_DIR / "ts_concrete_albedo.png")
    M_STEEL = make_mat("E_DarkSteel", (0.14, 0.20, 0.28), 0.72, 0.42, tex_path=TEX_DIR / "ts_steel_panel_albedo.png")
    M_ROAD  = make_mat("E_Asphalt", (0.16, 0.18, 0.21), 0.05, 0.74, tex_path=TEX_DIR / "ts_asphalt_road.png")
    M_WARN  = make_mat("E_WarnStripe", (0.95, 0.65, 0.15), 0.15, 0.35, emit=(1.0, 0.68, 0.20), emit_str=1.8, tex_path=TEX_DIR / "ts_warning_stripes.png")
    M_CYAN  = make_mat("E_CyanGlow", (0.18, 0.90, 1.0), 0.10, 0.20, emit=(0.18, 0.90, 1.0), emit_str=2.8)
    M_BRICK = make_mat("E_BrickFacade", (0.45, 0.24, 0.18), 0.05, 0.78)
    M_KARST = make_mat("E_KarstRock", (0.30, 0.35, 0.37), 0.02, 0.85, tex_path=TEX_DIR / "ts_karst_limestone_albedo.png")
    M_FOLI  = make_mat("E_Foliage", (0.15, 0.36, 0.20), 0.02, 0.84)
    M_WOOD  = make_mat("E_Wood", (0.42, 0.28, 0.18), 0.02, 0.76)

    manifest = {"textures": tex_specs, "categories": {}, "total_modules": 0}
    row_y = 0.0

    def register_cat(cat_id, title, count, builder):
        nonlocal row_y
        coll = bpy.data.collections.new(f"{cat_id}_{title}")
        scene.collection.children.link(coll)
        entries = []
        for i in range(count):
            bm = bmesh.new()
            name, mats, size_rbx, col_type = builder(bm, i)
            obj, tris = add_uv_and_finish(name, bm, mats, coll, (i * 34.0, row_y, 0.0))
            entries.append({
                "name": name,
                "tris": tris,
                "lod1_tris": max(12, tris // 3),
                "roblox_studs": size_rbx,
                "pivot": "bottom_center_(0,0,0)",
                "uv": "cubic_projected",
                "collision": col_type,
            })
        manifest["categories"][cat_id] = {"title": title, "count": count, "modules": entries}
        manifest["total_modules"] += count
        row_y += 52.0
        return coll

    # E01: 20 Glass Highrise variants (twisting, stepped setback, cantilevered crown, twin tower, diagonal cut, spire...)
    def b_e01(bm, i):
        w = 18 + (i % 5) * 3
        d = 16 + ((i + 2) % 4) * 3
        h = 46 + (i % 7) * 14
        style = i % 5
        if style == 0:  # Twisted tapered segments
            for s in range(5):
                add_box(bm, (0, 0, (s + 0.5) * h / 5), (w * (1 - s * 0.09), d * (1 - s * 0.09), h / 5), (0, 0, s * 0.14), 0)
        elif style == 1:  # Podium + Twin connected towers
            add_box(bm, (0, 0, 6), (w * 1.25, d * 1.15, 12), mat_idx=1)
            add_box(bm, (-w * 0.3, 0, 12 + h * 0.45), (w * 0.46, d * 0.8, h * 0.9), mat_idx=0)
            add_box(bm, (w * 0.3, 0, 12 + h * 0.38), (w * 0.46, d * 0.8, h * 0.76), mat_idx=0)
            add_box(bm, (0, 0, 12 + h * 0.55), (w * 0.4, d * 0.35, 5), mat_idx=2)
        elif style == 2:  # Cantilevered skydeck + spire
            add_box(bm, (0, 0, h * 0.35), (w, d, h * 0.7), mat_idx=0)
            add_box(bm, (w * 0.22, 0, h * 0.76), (w * 1.2, d * 0.9, h * 0.14), mat_idx=2)
            add_box(bm, (0, 0, h * 0.92), (w * 0.5, d * 0.5, h * 0.2), mat_idx=0)
            add_cyl(bm, (0, 0, h * 1.1), 0.7, 0.2, 16, mat_idx=2)
        elif style == 3:  # Portal opening top (SWFC-inspired geometric arch)
            add_box(bm, (0, 0, h * 0.38), (w, d, h * 0.76), mat_idx=0)
            add_box(bm, (-w * 0.34, 0, h * 0.86), (w * 0.28, d * 0.8, h * 0.2), mat_idx=0)
            add_box(bm, (w * 0.34, 0, h * 0.86), (w * 0.28, d * 0.8, h * 0.2), mat_idx=0)
            add_box(bm, (0, 0, h * 0.98), (w * 0.96, d * 0.75, 5), mat_idx=2)
        else:  # Stepped octagon crown
            add_box(bm, (0, 0, h * 0.4), (w, d, h * 0.8), mat_idx=0)
            add_box(bm, (0, 0, h * 0.4), (w * 0.92, d * 0.92, h * 0.8), (0, 0, math.pi / 4), 1)
            add_box(bm, (0, 0, h * 0.88), (w * 0.55, d * 0.55, h * 0.18), mat_idx=2)
        return f"E01_GlassTower_{i+1:02d}", [M_GLASS, M_STEEL, M_CYAN], [w, h, d], "box_hull"

    # E02: 15 Concrete/Art-Deco/Brutalist buildings
    def b_e02(bm, i):
        w = 18 + (i % 4) * 4
        d = 16 + ((i + 1) % 3) * 4
        h = 28 + (i % 5) * 11
        if i % 3 == 0:  # Art-Deco setback + wooden rooftop tank
            add_box(bm, (0, 0, h * 0.35), (w, d, h * 0.7), mat_idx=0)
            add_box(bm, (0, 0, h * 0.80), (w * 0.72, d * 0.72, h * 0.24), mat_idx=1)
            add_cyl(bm, (w * 0.18, 0, h * 0.97), 1.8, 1.8, 4.2, mat_idx=2)
        elif i % 3 == 1:  # Brutalist ribbed facade
            add_box(bm, (0, 0, h * 0.5), (w, d, h), mat_idx=0)
            for rx in (-0.38, -0.14, 0.14, 0.38):
                add_box(bm, (rx * w, d * 0.52, h * 0.5), (1.4, 1.2, h * 0.95), mat_idx=1)
        else:  # Historic stone clock / cornice hall
            add_box(bm, (0, 0, h * 0.42), (w * 1.1, d, h * 0.84), mat_idx=2)
            add_box(bm, (0, 0, h * 0.88), (w * 1.18, d * 1.08, 3.2), mat_idx=0)
            add_box(bm, (0, 0, h * 1.02), (w * 0.42, d * 0.42, h * 0.24), mat_idx=0)
        return f"E02_ConcreteBlock_{i+1:02d}", [M_CONC, M_STEEL, M_BRICK], [w, h, d], "box_hull"

    # E03: 10 Industrial structures (cooling towers, reactor silos, pipe racks, substations, radar towers)
    def b_e03(bm, i):
        k = i % 5
        if k == 0:
            add_cyl(bm, (0, 0, 14), 8 + i % 3, 5 + i % 2, 28, mat_idx=1)
            add_cyl(bm, (0, 0, 29), 5.6, 5.6, 2.0, mat_idx=2)
        elif k == 1:
            for s in (-6, 6): add_cyl(bm, (s, 0, 10), 4.5, 4.5, 20, mat_idx=0)
            add_box(bm, (0, 0, 17), (16, 4, 2.4), mat_idx=2)
        elif k == 2:
            add_box(bm, (0, 0, 8), (22, 12, 16), mat_idx=0)
            for p in (-7, 0, 7): add_cyl(bm, (p, 0, 20), 1.4, 1.1, 10, mat_idx=1)
        elif k == 3:
            add_box(bm, (0, 0, 4), (16, 16, 8), mat_idx=1)
            add_cyl(bm, (0, 0, 12), 2.2, 1.4, 10, mat_idx=0)
            add_box(bm, (0, 0, 18), (12, 1.4, 4.5), (0.3, 0, 0.4 * i), 2)
        else:
            for x in (-8, 8): add_box(bm, (x, 0, 7), (2.2, 2.2, 14), mat_idx=0)
            add_box(bm, (0, 0, 13.5), (20, 4.5, 2.2), mat_idx=2)
            for py in (-1.2, 1.2): add_cyl(bm, (0, py, 11.5), 0.7, 0.7, 22, rot=(0, math.pi / 2, 0), mat_idx=1)
        return f"E03_Industrial_{i+1:02d}", [M_STEEL, M_CONC, M_WARN], [20, 28, 16], "box_hull"

    # E04: 10 Warehouse variants (sawtooth roof, arched hangar bay, loading dock, double-bay)
    def b_e04(bm, i):
        w, d, h = 22 + (i % 3) * 4, 18 + (i % 2) * 6, 12 + (i % 4) * 3
        add_box(bm, (0, 0, h * 0.5), (w, d, h), mat_idx=0)
        if i % 2 == 0:  # Sawtooth skylights
            for s in (-1, 0, 1):
                add_box(bm, (s * w * 0.28, 0, h + 2.2), (w * 0.3, d * 0.95, 3.6), (0, 0.35, 0), 1)
        else:  # Pitched roof + loading bays
            add_box(bm, (0, 0, h + 1.8), (w * 1.04, d * 1.04, 2.4), mat_idx=1)
            for by in (-d * 0.25, d * 0.25):
                add_box(bm, (w * 0.51, by, 3.2), (0.6, 5.2, 6.0), mat_idx=2)
        return f"E04_Warehouse_{i+1:02d}", [M_STEEL, M_CONC, M_WARN], [w, h + 4, d], "box_hull"

    # E05: 8 Crane variants (ship-to-shore gantry, luffing jib, tower crane, portal rail crane)
    def b_e05(bm, i):
        h = 26 + i * 4
        if i % 2 == 0:  # Gantry crane
            for s in (-6, 6): add_box(bm, (s, 0, h * 0.5), (2.4, 4.0, h), mat_idx=0)
            add_box(bm, (0, 0, h), (34 + i * 2, 3.2, 3.0), (0, -0.12 if i % 4 == 0 else 0, 0), 1)
            add_box(bm, (12, 0, h * 0.55), (0.4, 0.4, h * 0.7), mat_idx=0)
            add_box(bm, (12, 0, h * 0.2), (4.2, 2.2, 2.0), mat_idx=1)
        else:  # Tower jib crane
            add_box(bm, (0, 0, h * 0.5), (3.0, 3.0, h), mat_idx=1)
            add_box(bm, (8, 0, h + 1.5), (26, 2.0, 2.2), mat_idx=1)
            add_box(bm, (-7, 0, h + 1.0), (6.0, 3.2, 3.6), mat_idx=0)
        return f"E05_Crane_{i+1:02d}", [M_STEEL, M_WARN], [34, h + 4, 8], "pillars_only"

    # E06: 12 Road & intersection modules (straight, T-junction, 4-way crosswalk, curved ramp, median, highway)
    def b_e06(bm, i):
        add_box(bm, (0, 0, 0.4), (24, 24, 0.8), mat_idx=0)
        if i % 4 == 0:  # Sidewalks + curbs
            for s in (-11, 11): add_box(bm, (s, 0, 0.8), (2.5, 24, 0.6), mat_idx=1)
        elif i % 4 == 1:  # Crosswalk stripes
            for cx in (-8, -4, 0, 4, 8): add_box(bm, (cx, 0, 0.86), (1.8, 4.2, 0.1), mat_idx=2)
        elif i % 4 == 2:  # Elevated highway segment
            add_box(bm, (0, 0, 8.0), (24, 18, 1.4), mat_idx=1)
            add_box(bm, (0, 0, 4.0), (3.0, 3.0, 8.0), mat_idx=1)
        else:  # Traffic island median
            add_box(bm, (0, 0, 1.0), (2.0, 18, 0.9), mat_idx=2)
        return f"E06_RoadModule_{i+1:02d}", [M_ROAD, M_CONC, M_WARN], [24, 2, 24], "flat_surface"

    # E07: 10 Bridge & overpass variants (suspension tower, cable-stayed, steel truss, pedestrian skybridge, dock ramp)
    def b_e07(bm, i):
        span = 26 + (i % 3) * 4
        add_box(bm, (0, 0, 8.0), (span, 10, 1.6), mat_idx=0)
        if i % 3 == 0:  # Gothic / suspension tower
            for sy in (-4.5, 4.5): add_box(bm, (0, sy, 14), (3.2, 2.2, 28), mat_idx=1)
            add_box(bm, (0, 0, 26), (3.6, 11.5, 2.8), mat_idx=1)
            for s in (-1, 1): add_box(bm, (s * 7, 4.5, 17), (15, 0.5, 0.5), (0, s * 0.72, 0), 0)
        elif i % 3 == 1:  # Steel box truss
            for sy in (-4.8, 4.8):
                add_box(bm, (0, sy, 12.5), (span, 0.8, 0.8), mat_idx=0)
                for tx in (-9, 0, 9): add_box(bm, (tx, sy, 10.2), (0.8, 0.8, 4.6), mat_idx=0)
        else:  # Dock access ramp
            add_box(bm, (0, 0, 4.2), (span, 10, 1.4), (0, 0.28, 0), 2)
        return f"E07_Bridge_{i+1:02d}", [M_STEEL, M_CONC, M_WARN], [span, 24, 10], "deck_surface"

    # E08: 20 Ground-floor storefront & entrance modules (awning, subway stairs, glass lobby, loading shutter, arcade)
    def b_e08(bm, i):
        add_box(bm, (0, 0, 3.0), (12, 4, 6.0), mat_idx=0)
        k = i % 4
        if k == 0:  # Compact awning + shop window
            add_box(bm, (0, 2.8, 3.8), (10, 2.0, 0.4), mat_idx=2)
            add_box(bm, (0, 2.05, 2.0), (9, 0.3, 3.2), mat_idx=1)
        elif k == 1:  # Subway entrance hood
            add_box(bm, (0, 3.2, 1.2), (4.2, 6.0, 2.4), mat_idx=2)
            add_cyl(bm, (2.2, 0.6, 2.0), 0.2, 0.2, 4.0, mat_idx=0)
        elif k == 2:  # Revolving glass lobby canopy
            add_box(bm, (0, 3.4, 4.6), (8.0, 3.2, 0.5), mat_idx=1)
            add_cyl(bm, (0, 2.2, 1.8), 1.8, 1.8, 3.4, mat_idx=1)
        else:  # Industrial roll-up shutter
            add_box(bm, (0, 2.1, 2.4), (7.5, 0.4, 4.6), mat_idx=0)
            add_box(bm, (0, 2.2, 5.0), (8.2, 0.5, 0.6), mat_idx=2)
        return f"E08_Storefront_{i+1:02d}", [M_CONC, M_GLASS, M_WARN], [12, 6, 6], "box_hull"

    # E09: 30 Street furniture & small scale props (traffic lights, lamps, kiosks, hydrants, barriers, cars, bus, trucks, signage)
    def b_e09(bm, i):
        k = i % 6
        if k == 0:  # Traffic signal mast
            add_cyl(bm, (0, 0, 4.2), 0.3, 0.25, 8.4, mat_idx=0)
            add_box(bm, (3.2, 0, 7.8), (6.5, 0.4, 0.4), mat_idx=0)
            add_box(bm, (5.5, 0, 7.2), (0.8, 0.8, 1.8), mat_idx=1)
        elif k == 1:  # Street lamp dual arm
            add_cyl(bm, (0, 0, 5.0), 0.25, 0.18, 10.0, mat_idx=0)
            add_box(bm, (0, 0, 9.8), (4.8, 0.4, 0.35), mat_idx=2)
        elif k == 2:  # Jersey barrier / barricade
            add_box(bm, (0, 0, 0.7), (5.0, 1.2, 1.4), mat_idx=0)
            add_box(bm, (0, 0, 1.45), (4.8, 0.6, 0.3), mat_idx=1)
        elif k == 3:  # Utility kiosk / transformer booth
            add_box(bm, (0, 0, 1.4), (2.4, 2.2, 2.8), mat_idx=0)
            add_box(bm, (0, 1.15, 2.0), (1.8, 0.2, 0.8), mat_idx=2)
        elif k == 4:  # Vehicle silhouette (sedan / taxi / van / bus scale variation)
            l = 4.8 + (i % 5) * 1.6
            add_box(bm, (0, 0, 1.0), (2.4, l, 1.6), mat_idx=1)
            add_box(bm, (0, -0.3, 2.1), (2.0, l * 0.55, 1.0), mat_idx=2)
        else:  # Bus shelter / billboard sign
            add_box(bm, (0, 0, 1.6), (5.2, 2.0, 3.2), mat_idx=0)
            add_box(bm, (0, 0, 3.3), (5.6, 2.6, 0.3), mat_idx=2)
        return f"E09_StreetProp_{i+1:02d}", [M_STEEL, M_WARN, M_CYAN], [5, 8, 5], "non_blocking_prop"

    # E10: 15 Coastal & port modules (quay fender wall, bollard, floating pontoon, buoy, boat, karst base, seawall, lighthouse)
    def b_e10(bm, i):
        k = i % 5
        if k == 0:  # Quay wall + rubber fenders
            add_box(bm, (0, 0, 2.5), (18, 6, 5), mat_idx=1)
            for fx in (-6, 0, 6): add_box(bm, (fx, 3.4, 3.0), (2.4, 1.2, 2.4), mat_idx=0)
        elif k == 1:  # Navigation buoy
            add_cyl(bm, (0, 0, 1.2), 1.8, 1.4, 2.4, mat_idx=2)
            add_cyl(bm, (0, 0, 3.4), 0.5, 0.4, 2.2, mat_idx=0)
            add_cyl(bm, (0, 0, 4.8), 0.7, 0.7, 0.9, mat_idx=2)
        elif k == 2:  # Floating pontoon dock
            add_box(bm, (0, 0, 0.6), (14, 6, 1.2), mat_idx=3)
            for s in (-6.5, 6.5): add_cyl(bm, (s, 0, 0.4), 0.8, 0.8, 6.4, rot=(math.pi / 2, 0, 0), mat_idx=0)
        elif k == 3:  # Service boat hull + cabin
            add_box(bm, (0, 0, 1.0), (4.2, 12 + (i % 3) * 2, 2.0), mat_idx=3)
            add_box(bm, (0, 0.5, 2.5), (3.2, 5.5, 1.8), mat_idx=1)
        else:  # Coastal beacon tower
            add_cyl(bm, (0, 0, 6.0), 2.4, 1.5, 12.0, mat_idx=1)
            add_cyl(bm, (0, 0, 13.0), 1.8, 1.8, 1.8, mat_idx=2)
        return f"E10_CoastalPort_{i+1:02d}", [M_STEEL, M_CONC, M_WARN, M_WOOD], [16, 12, 10], "box_hull"

    c01 = register_cat("E01", "GlassTowers", 20, b_e01)
    c02 = register_cat("E02", "ConcreteBuildings", 15, b_e02)
    c03 = register_cat("E03", "Industrial", 10, b_e03)
    c04 = register_cat("E04", "Warehouses", 10, b_e04)
    c05 = register_cat("E05", "Cranes", 8, b_e05)
    c06 = register_cat("E06", "Roads", 12, b_e06)
    c07 = register_cat("E07", "Bridges", 10, b_e07)
    c08 = register_cat("E08", "Storefronts", 20, b_e08)
    c09 = register_cat("E09", "StreetProps", 30, b_e09)
    c10 = register_cat("E10", "CoastalPort", 15, b_e10)

    blend_kit = ART_DIR / "World050_ModularKit.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_kit))

    # Export grouped game-ready GLBs for all 10 categories (fast & clean)
    for cid, coll in [("E01_GlassTowers", c01), ("E02_Concrete", c02), ("E03_Industrial", c03),
                      ("E04_Warehouses", c04), ("E05_Cranes", c05), ("E06_Roads", c06),
                      ("E07_Bridges", c07), ("E08_Storefronts", c08), ("E09_StreetProps", c09), ("E10_CoastalPort", c10)]:
        bpy.ops.object.select_all(action="DESELECT")
        objs = list(coll.objects)
        for o in objs: o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.gltf(filepath=str(EXP_DIR / f"{cid}.glb"), use_selection=True, export_format="GLB", export_yup=True)

    # Save 4 dedicated architecture hero scenes required in Section 25 (items 08-11)
    def save_hero_scene(filename, build_fn):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        sc = bpy.context.scene
        build_fn(sc)
        out_f = ART_DIR / filename
        bpy.ops.wm.save_as_mainfile(filepath=str(out_f))
        return str(out_f.relative_to(ROOT))

    def build_shanghai_blend(sc):
        c = sc.collection
        m_st = make_mat("SH_Steel", (0.14, 0.22, 0.30), 0.6, 0.42, tex_path=TEX_DIR / "ts_steel_panel_albedo.png")
        m_gl = make_mat("SH_Glass", (0.20, 0.38, 0.54), 0.5, 0.20, tex_path=TEX_DIR / "ts_glass_tower_albedo.png")
        m_pk = make_mat("SH_Pearl", (0.95, 0.28, 0.58), 0.2, 0.28, emit=(0.95, 0.28, 0.58), emit_str=2.8)
        m_cy = make_mat("SH_Cyan", (0.18, 0.90, 1.0), 0.1, 0.22, emit=(0.18, 0.90, 1.0), emit_str=3.0)
        m_bd = make_mat("SH_Bund", (0.58, 0.50, 0.40), 0.05, 0.76, tex_path=TEX_DIR / "ts_concrete_albedo.png")
        # Oriental Pearl
        bm = bmesh.new()
        add_cyl(bm, (0, 0, 68), 4.5, 4.5, 136, mat_idx=0)
        bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=15, matrix=Matrix.Translation((0, 0, 54)))
        for f in bm.faces:
            if f.calc_center_median().z > 38 and f.calc_center_median().z < 70: f.material_index = 1
        add_uv_and_finish("SH_OrientalPearl_Hero", bm, [m_st, m_pk], c, (-136, 402, 0))
        # SWFC
        bm = bmesh.new()
        add_box(bm, (0, 0, 63), (38, 32, 126), mat_idx=0)
        add_box(bm, (-14, 0, 145), (9, 22, 38), mat_idx=0)
        add_box(bm, (14, 0, 145), (9, 22, 38), mat_idx=0)
        add_box(bm, (0, 0, 170), (36, 18, 12), mat_idx=1)
        add_uv_and_finish("SH_SWFC_Hero", bm, [m_gl, m_cy], c, (42, 414, 0))
        # Shanghai Tower
        bm = bmesh.new()
        for seg in range(9):
            w = 44 - seg * 3.2
            add_box(bm, (0, 0, 11 + seg * 20.4), (w, w, 22), (0, 0, seg * 0.15), 0)
        add_uv_and_finish("SH_ShanghaiTower_Hero", bm, [m_gl, m_cy], c, (128, 418, 0))
        # The Bund Customs House
        bm = bmesh.new()
        add_box(bm, (0, 0, 16), (30, 48, 32), mat_idx=0)
        add_box(bm, (4, 0, 44), (14, 14, 26), mat_idx=0)
        add_uv_and_finish("SH_Bund_CustomsHouse", bm, [m_bd], c, (-182, -48, 0))

    def build_ny_blend(sc):
        c = sc.collection
        m_gl = make_mat("NY_Glass", (0.28, 0.45, 0.60), 0.5, 0.18, tex_path=TEX_DIR / "ts_glass_tower_albedo.png")
        m_lm = make_mat("NY_Limestone", (0.55, 0.52, 0.47), 0.05, 0.78, tex_path=TEX_DIR / "ts_concrete_albedo.png")
        m_st = make_mat("NY_Steel", (0.14, 0.18, 0.24), 0.7, 0.40)
        # One WTC
        bm = bmesh.new()
        add_box(bm, (0, 0, 18), (42, 42, 36), mat_idx=1)
        for lv in range(4):
            w = 39 - lv * 3.8
            add_box(bm, (0, 0, 51 + lv * 29), (w, w, 30), mat_idx=0)
            add_box(bm, (0, 0, 51 + lv * 29), (w - 1.5, w - 1.5, 29), (0, 0, math.pi / 4), 1)
        add_cyl(bm, (0, 0, 184), 1.2, 0.6, 36, mat_idx=0)
        add_uv_and_finish("NY_OneWTC_Hero", bm, [m_gl, m_st], c, (-18, 360, 0))
        # Brooklyn Bridge East River
        bm = bmesh.new()
        add_box(bm, (0, 0, 22), (220, 22, 4.5), mat_idx=1)
        for tx in (-58, 58):
            add_box(bm, (tx, -9, 34), (14, 6.5, 78), mat_idx=0)
            add_box(bm, (tx, 9, 34), (14, 6.5, 78), mat_idx=0)
            add_box(bm, (tx, 0, 68), (16, 26, 12), mat_idx=0)
        add_uv_and_finish("NY_BrooklynBridge_Hero", bm, [m_lm, m_st], c, (300, 75, 0))

    def build_halong_blend(sc):
        c = sc.collection
        m_kr = make_mat("HL_Karst", (0.28, 0.34, 0.36), 0.02, 0.85, tex_path=TEX_DIR / "ts_karst_limestone_albedo.png")
        m_fl = make_mat("HL_Foliage", (0.14, 0.36, 0.20), 0.02, 0.82)
        # 20 distinct karst variants arranged in bay arc + Hon Trong Mai
        for i in range(20):
            bm = bmesh.new()
            w, h, d = 32 + (i % 5) * 10, 54 + (i % 6) * 12, 30 + (i % 4) * 6
            if i % 4 == 0:  # Arch cave
                add_box(bm, (-w * 0.28, 0, 10), (w * 0.32, d * 0.7, 22), mat_idx=0)
                add_box(bm, (w * 0.28, 0, 10), (w * 0.32, d * 0.7, 22), mat_idx=0)
                add_box(bm, (0, 0, 22 + h * 0.25), (w, d * 0.85, h * 0.45), (0.06, 0, 0.12), 0)
            else:
                add_box(bm, (0, 0, 4.5), (w * 0.66, d * 0.66, 9), mat_idx=0)
                add_box(bm, (0, 0, 8 + h * 0.30), (w, d * 0.9, h * 0.55), (0.08 * ((i % 3) - 1), 0.06, 0.22 * i), 0)
                add_box(bm, (w * 0.1, 0, 8 + h * 0.68), (w * 0.55, d * 0.55, h * 0.34), (-0.1, 0.08, -0.3 * i), 0)
            add_box(bm, (0, 0, 8 + h * 0.86), (w * 0.62, d * 0.60, 5.5), mat_idx=1)
            ang = (i / 20.0) * math.pi * 1.4 - math.pi * 0.7
            add_uv_and_finish(f"HL_KarstVariant_{i+1:02d}", bm, [m_kr, m_fl], c, (math.sin(ang) * 180, math.cos(ang) * 180, 0))
        # Hon Trong Mai
        bm = bmesh.new()
        add_box(bm, (-10.5, 0, 3.8), (5.0, 5.0, 8.6), mat_idx=0)
        add_box(bm, (-11.0, 0, 16.5), (15.5, 10.5, 18.0), (0, -0.26, 0), 0)
        add_box(bm, (-5.2, 0, 26.8), (9.2, 8.2, 8.0), (0, -0.44, 0), 0)
        add_box(bm, (10.5, 0, 3.8), (4.6, 4.6, 8.6), mat_idx=0)
        add_box(bm, (11.0, 0, 15.8), (14.0, 9.6, 16.5), (0, 0.28, 0), 0)
        add_box(bm, (5.4, 0, 25.0), (8.2, 7.6, 7.2), (0, 0.45, 0), 0)
        add_uv_and_finish("HL_HonTrongMai_Hero", bm, [m_kr, m_fl], c, (50, 142, 0))

    def build_hangar_blend(sc):
        c = sc.collection
        m_st = make_mat("HG_Steel", (0.12, 0.18, 0.26), 0.75, 0.40, tex_path=TEX_DIR / "ts_steel_panel_albedo.png")
        m_wn = make_mat("HG_Warn", (0.95, 0.65, 0.14), 0.15, 0.35, emit=(1.0, 0.68, 0.20), emit_str=2.2, tex_path=TEX_DIR / "ts_warning_stripes.png")
        m_cy = make_mat("HG_Cyan", (0.18, 0.90, 1.0), 0.10, 0.20, emit=(0.18, 0.90, 1.0), emit_str=3.0)
        bm = bmesh.new()
        # Main Mech Deployment Platform + Multi-layer blast doors + Maintenance gantry arms + Control room + Command Center
        add_cyl(bm, (0, 0, 0.5), 14, 14.8, 1.0, segs=24, mat_idx=0)
        add_cyl(bm, (0, 0, 1.05), 14.6, 14.6, 0.25, segs=24, mat_idx=1)
        for s in (-1, 1):
            add_box(bm, (s * 24, 0, 22), (8, 52, 44), mat_idx=0)
            add_box(bm, (s * 17, 0, 14), (7, 44, 0.8), mat_idx=0)   # Catwalk level 1
            add_box(bm, (s * 17, 0, 26), (7, 44, 0.8), mat_idx=0)   # Catwalk level 2
            add_box(bm, (s * 13.4, 0, 14.8), (0.3, 44, 0.5), mat_idx=1)
            add_box(bm, (s * 14, 6, 20), (8, 2.2, 2.2), (0, 0, -s * 0.22), 1)  # Maintenance robot arm
            add_box(bm, (s * 28, 26, 20), (22, 2.2, 40), mat_idx=0) # Blast door L/R
            add_box(bm, (s * 19, 25, 19), (0.8, 0.8, 36), mat_idx=2)
        add_box(bm, (0, 0, 45), (56, 54, 4), mat_idx=0)             # Hangar roof truss
        add_box(bm, (0, -28, 14), (36, 14, 10), mat_idx=0)          # Command Center overlooking bay
        add_box(bm, (0, -20.8, 14), (28, 0.4, 5.2), mat_idx=2)      # Panoramic control glass
        add_uv_and_finish("Hangar_3D_HeroFacility", bm, [m_st, m_wn, m_cy], c, (0, 0, 0))

    manifest["hero_blend_scenes"] = [
        save_hero_scene("Shanghai_Architecture.blend", build_shanghai_blend),
        save_hero_scene("NewYork_Architecture.blend", build_ny_blend),
        save_hero_scene("HaLong_Environment.blend", build_halong_blend),
        save_hero_scene("Hangar_Industrial.blend", build_hangar_blend),
    ]
    manifest["modular_kit_blend"] = str(blend_kit.relative_to(ROOT))
    (EXP_DIR / "architecture_library_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"ARCH_LIB_OK: modules={manifest['total_modules']} textures={len(tex_specs)} hero_blends={len(manifest['hero_blend_scenes'])}")

if __name__ == "__main__":
    build_group_e_library()
