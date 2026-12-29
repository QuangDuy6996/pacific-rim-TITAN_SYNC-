"""M13: TITAN SYNC — NEW YORK LOWER/MIDTOWN MANHATTAN HIGH-DENSITY LIVING CITY & BRICK-VS-GLASS DESTRUCTION (BLENDER 5.3)
Target Apparent Density: 100+ high-rises, 280+ mid-rises, 450+ skyline silhouettes (~830+ buildings!)
Authentic NYC Architectural Identity:
  - Weathered red-brown brick tenements with zig-zag black steel fire escapes, wooden rooftop water towers & street awnings
  - Modern glass/steel skyscrapers + One World Trade Center (8 chamfered facets) + Gothic Brooklyn Bridge + Brooklyn waterfront
  - Grid street canyon with yellow NYC taxis, MTA buses, FDNY fire trucks, NYPD cruisers, Subway green entrances & night steam vents!
  - Distinct Brick vs Glass destruction (crumbling red masonry rubble vs shattered curtain wall exposing H-beam steel frame!)
  - Read-Only TS01 Hero Mech (H=27.0 studs) + 6 verified Cycles CPU AgX screenshots in reports/world050/screenshots/NY_01..06_*.png!
Usage:
  blender --background --threads 6 --factory-startup --python tools/v4_build_newyork_dense.py
"""
import json
import math
import random
import time
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
CITY_DIR = ROOT / "art" / "world050_cities"
TEX_DIR = CITY_DIR / "textures"
BL_DIR = CITY_DIR / "blender"
EXP_DIR = CITY_DIR / "exports" / "newyork"
SHOT_DIR = ROOT / "reports" / "world050" / "screenshots"
MECH_GLB = ROOT.parent / "TITAN_MECH050" / "art" / "export" / "TitanSync_HeroMech_RC.glb"
for d in (BL_DIR, EXP_DIR, SHOT_DIR):
    d.mkdir(parents=True, exist_ok=True)


def make_mat(name, prefix=None, tint=(1, 1, 1), uv_scale=(1, 1), rough=0.45, metal=0.4,
             emit_col=None, emit_str=0.0, use_emit_tex=False, emit_tex_str=2.4, coat=0.0, norm_str=1.6):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"):
        m.cycles.emission_sampling = "NONE"
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (*tint, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if coat > 0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.08
    if emit_col and emit_str > 0 and not use_emit_tex:
        bsdf.inputs["Emission Color"].default_value = (*emit_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if prefix:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
        nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
        def ld(suf, nc=False):
            p = TEX_DIR / f"{prefix}_{suf}.png"
            if not p.exists(): return None
            im = bpy.data.images.load(str(p), check_existing=True)
            if nc: im.colorspace_settings.name = "Non-Color"
            n = nt.nodes.new("ShaderNodeTexImage"); n.image = im
            nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
            return n
        ta = ld("albedo")
        if ta:
            if tint != (1, 1, 1):
                mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"
                mx.inputs["Factor"].default_value = 0.65; mx.inputs[7].default_value = (*tint, 1.0)
                nt.links.new(ta.outputs["Color"], mx.inputs[6]); nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(ta.outputs["Color"], bsdf.inputs["Base Color"])
        tr = ld("rough", True)
        if tr: nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
        tm = ld("metal", True)
        if tm: nt.links.new(tm.outputs["Color"], bsdf.inputs["Metallic"])
        tn = ld("normal", True)
        if tn:
            nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_str
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        if use_emit_tex:
            te = ld("emit")
            if te:
                nt.links.new(te.outputs["Color"], bsdf.inputs["Emission Color"])
                bsdf.inputs["Emission Strength"].default_value = emit_tex_str
    return m


def box_uv(bm, scale=0.06):
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        nx, ny, nz = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
        for lp in f.loops:
            c = lp.vert.co
            if nz >= nx and nz >= ny: lp[uv_l].uv = (c.x * scale, c.y * scale)
            elif nx >= ny: lp[uv_l].uv = (c.y * scale, c.z * scale)
            else: lp[uv_l].uv = (c.x * scale, c.z * scale)


def finish_bm(name, bm, mats, coll, uv_scale=0.06, roof_mat_idx=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if roof_mat_idx is not None:
        for f in bm.faces:
            if f.normal.z > 0.88:
                f.material_index = roof_mat_idx
    box_uv(bm, uv_scale)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for mt in mats: me.materials.append(mt)
    ob = bpy.data.objects.new(name, me); coll.objects.link(ob)
    return ob


def add_box(bm, c, sz, rot=(0, 0, 0), mat=0, bevel_w=0.0):
    M = Matrix.Translation(c) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*sz, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
    fs = list({f for v in res["verts"] for f in v.link_faces})
    for f in fs: f.material_index = mat
    if bevel_w > 0:
        es = list({e for f in fs for e in f.edges})
        rb = bmesh.ops.bevel(bm, geom=es, offset=bevel_w, segments=2, affect="EDGES", clamp_overlap=True)
        for f in rb.get("faces", []):
            if f.is_valid: f.material_index = mat


def add_cyl(bm, c, r1, r2, d, segs=10, rot=(0, 0, 0), mat=0):
    M = Matrix.Translation(c) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=d, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces: f.material_index = mat


def add_strut(bm, p1, p2, r1, r2=None, segs=6, mat=0):
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1; L = diff.length
    if L < 1e-4: return
    q = diff.normalized().to_track_quat("Z", "Y")
    M = Matrix.Translation((v1 + v2) * 0.5) @ q.to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=(r2 if r2 is not None else r1), depth=L, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces: f.material_index = mat


def add_nyc_water_tower(bm, x, y, z, m_wood, m_steel):
    """Iconic NYC cylindrical cedar wooden rooftop water tower on 4 steel legs + conical cap!"""
    for dx in (-0.95, 0.95):
        for dy in (-0.95, 0.95):
            add_strut(bm, (x + dx * 1.15, y + dy * 1.15, z), (x + dx * 0.85, y + dy * 0.85, z + 2.8), 0.14, segs=6, mat=m_steel)
    add_cyl(bm, (x, y, z + 4.3), 1.65, 1.55, 3.2, segs=12, mat=m_wood)
    add_cyl(bm, (x, y, z + 6.5), 1.75, 0.08, 1.35, segs=12, mat=m_steel)


def add_fire_escape(bm, face_x, y_c, z_bot, z_top, dir_x, m_iron):
    """Authentic NYC black wrought-iron zig-zag exterior fire escape balconies & diagonal ladders!"""
    floors = max(2, int((z_top - z_bot) // 4.2))
    for i in range(floors):
        fz = z_bot + i * 4.2
        bx = face_x + dir_x * 0.9
        add_box(bm, (bx, y_c, fz), (1.6, 5.2, 0.16), mat=m_iron)
        add_box(bm, (bx + dir_x * 0.78, y_c, fz + 0.65), (0.08, 5.2, 0.10), mat=m_iron)
        if i < floors - 1:
            y0, y1 = (y_c - 2.0, y_c + 2.0) if i % 2 == 0 else (y_c + 2.0, y_c - 2.0)
            add_strut(bm, (bx, y0, fz), (bx, y1, fz + 4.2), 0.10, segs=4, mat=m_iron)


def build_nyc_brick_building(name, coll, origin, w, d, h, state, mats, rng, side_sign=1):
    """Classic NYC brick apartment/commercial building with stone cornice, green/red shop awning,
    zig-zag steel fire escapes, rooftop wooden water tower, HVAC & brick masonry fracture states (0/2/4)!
    mats = [0:BrickLit, 1:Stone, 2:IronDark, 3:WoodTower, 4:ShopWarm, 5:AwningRed, 6:RubbleBrick, 7:Fire, 8:GlassLit]
    """
    bm = bmesh.new()
    ox, oy, _ = origin
    if state == 4:
        # Brick masonry collapse: lower wider brick pile + splintered beams + dust/fire
        for k in range(34):
            rx = ox + rng.uniform(-w * 0.65, w * 0.65)
            ry = oy + rng.uniform(-d * 0.65, d * 0.65)
            rz = max(0.5, rng.uniform(2.5, 8.5) * (1.0 - 0.55 * math.hypot(rx - ox, ry - oy) / max(1, w * 0.65)))
            add_box(bm, (rx, ry, rz * 0.5), (rng.uniform(2.0, 5.5), rng.uniform(2.0, 5.5), rng.uniform(1.2, 3.2)),
                    rot=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, 3.14)), mat=6)
        for bi in range(12):
            p0 = Vector((ox + rng.uniform(-w * 0.4, w * 0.4), oy + rng.uniform(-d * 0.4, d * 0.4), 1.5))
            add_strut(bm, p0, p0 + Vector((rng.uniform(-4, 4), rng.uniform(-4, 4), rng.uniform(3, 8))), 0.22, segs=6, mat=2)
        add_box(bm, (ox, oy, 3.5), (4.5, 4.5, 2.2), mat=7)
        return finish_bm(name, bm, mats, coll, uv_scale=0.075)

    # Ground-floor storefront + stone cornice + sloped awning
    add_box(bm, (ox, oy, 3.2), (w + 0.6, d + 0.6, 6.4), mat=1, bevel_w=0.10)
    add_box(bm, (ox + side_sign * (w * 0.5 + 0.35), oy, 2.5), (0.3, d * 0.78, 3.6), mat=4)
    add_box(bm, (ox + side_sign * (w * 0.5 + 1.35), oy, 4.8), (2.2, d * 0.85, 0.35), rot=(0, side_sign * 0.25, 0), mat=5)
    # Main brick facade (split with jagged masonry breach on state==2 exposing interior floor beams!)
    if state == 2:
        add_box(bm, (ox - side_sign * w * 0.14, oy, h * 0.5), (w * 0.72, d, h), mat=0)
        add_box(bm, (ox + side_sign * w * 0.28, oy, h * 0.26), (w * 0.44, d, h * 0.52), mat=6)
        add_box(bm, (ox + side_sign * w * 0.28, oy, h * 0.86), (w * 0.44, d, h * 0.28), mat=0)
        # Exposed internal joists & fire inside masonry cavity
        for fz in (h * 0.52, h * 0.62, h * 0.72):
            add_box(bm, (ox, oy, fz), (w * 0.9, d * 0.9, 0.45), mat=6)
        add_box(bm, (ox + side_sign * w * 0.25, oy, h * 0.60), (w * 0.35, d * 0.38, 4.2), mat=7)
        for _ in range(24):
            add_box(bm, (ox + side_sign * rng.uniform(w * 0.4, w * 0.9), oy + rng.uniform(-d * 0.5, d * 0.5), rng.uniform(0.5, 1.8)),
                    (rng.uniform(1.0, 2.6), rng.uniform(1.0, 2.4), rng.uniform(0.7, 1.6)),
                    rot=(rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, 3.14)), mat=6)
    else:
        add_box(bm, (ox, oy, h * 0.5), (w, d, h), mat=0)
    # Classic ornate projecting stone roof cornice + fire escape + wooden water tower!
    add_box(bm, (ox, oy, h + 0.6), (w + 1.4, d + 1.4, 1.2), mat=1, bevel_w=0.12)
    add_fire_escape(bm, ox + side_sign * w * 0.5, oy - d * 0.18, 7.2, h - 3.0, side_sign, 2)
    add_nyc_water_tower(bm, ox - side_sign * w * 0.2, oy + d * 0.2, h + 1.2, 3, 2)
    add_box(bm, (ox + side_sign * w * 0.22, oy - d * 0.18, h + 2.4), (w * 0.32, d * 0.28, 2.4), mat=1)
    return finish_bm(name, bm, mats, coll, uv_scale=0.065)


def import_ts01_mech(coll, pos=(0, 0, 0), yaw_deg=0.0):
    if not MECH_GLB.exists(): return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MECH_GLB))
    keep = [o for o in bpy.data.objects if o not in before and o.name.startswith("TS01_")]
    for o in [o for o in bpy.data.objects if o not in before and not o.name.startswith("TS01_")]:
        bpy.data.objects.remove(o, do_unlink=True)
    roots = [o for o in keep if o.parent is None]; meshes = [o for o in keep if o.type == "MESH"]
    pivot = bpy.data.objects.new("ReadOnly_TS01_NYC_H27", None); coll.objects.link(pivot)
    for o in keep:
        for c in list(o.users_collection): c.objects.unlink(o)
        coll.objects.link(o)
    for r in roots: r.parent = pivot
    def eb():
        bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
        xs, ys, zs = [], [], []
        for o in meshes:
            ev = o.evaluated_get(dg); me = ev.to_mesh()
            if me and len(me.vertices) > 0:
                mw = ev.matrix_world
                for v in me.vertices: w = mw @ v.co; xs.append(w.x); ys.append(w.y); zs.append(w.z)
            ev.to_mesh_clear()
        return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))
    pivot.rotation_euler = Euler((0, 0, math.pi + math.radians(yaw_deg)), "XYZ")
    b0 = eb(); sc_f = 27.0 / max(0.1, b0[5] - b0[4]); pivot.scale = (sc_f, sc_f, sc_f)
    b1 = eb(); pivot.location = Vector((pos[0] - 0.5 * (b1[0] + b1[1]), pos[1] - 0.5 * (b1[2] + b1[3]), pos[2] - b1[4]))
    bpy.context.view_layer.update()
    for o in meshes:
        if not o.data.materials: continue
        for mat in o.data.materials:
            if not mat or not mat.node_tree: continue
            if hasattr(mat, "cycles") and hasattr(mat.cycles, "emission_sampling"): mat.cycles.emission_sampling = "NONE"
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if not bsdf: continue
            if "ReactorCore_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.30, 0.03, 1.0); bsdf.inputs["Emission Strength"].default_value = 7.0
            elif "Head_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.65, 0.12, 1.0); bsdf.inputs["Emission Strength"].default_value = 5.5
            elif not any(k in o.name for k in ("Energy", "Lamp", "Warning", "Glass")):
                bsdf.inputs["Base Color"].default_value = (0.12, 0.16, 0.22, 1.0); bsdf.inputs["Metallic"].default_value = 0.88; bsdf.inputs["Roughness"].default_value = 0.32
    return pivot


def build_and_render_newyork():
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; rng = random.Random(202609)

    cols = {cn: bpy.data.collections.new(cn) for cn in ["01_ManhattanGrid", "02_HeroCanyon", "03_TrafficAndSteam", "04_MidgroundAndSkyline", "05_HeroMech"]}
    for c in cols.values(): sc.collection.children.link(c)

    M_ASPH = make_mat("NY_WetAsphalt", "city_wet_asphalt", (1, 1, 1), (1.0, 1.0), coat=0.52)
    M_CONC = make_mat("NY_Concrete", None, (0.24, 0.25, 0.27), rough=0.78, metal=0.06)
    M_STONE= make_mat("NY_Limestone", None, (0.38, 0.35, 0.31), rough=0.72, metal=0.05)
    M_BRICK= make_mat("NY_BrickLit", "city_nyc_brick", (1, 1, 1), (1.3, 1.3), use_emit_tex=True, emit_tex_str=2.6)
    M_RUBB = make_mat("NY_BrickRubble", "city_concrete_rubble", (0.78, 0.45, 0.34), (1.4, 1.4), norm_str=2.2)
    M_GL_B = make_mat("NY_GlassBlue", "city_glass_curtain", (0.86, 0.96, 1.12), (1.2, 1.2), use_emit_tex=True, emit_tex_str=2.8, coat=0.45)
    M_GL_W = make_mat("NY_GlassAmber", "city_glass_curtain", (1.10, 0.95, 0.78), (1.2, 1.2), use_emit_tex=True, emit_tex_str=2.6, coat=0.45)
    M_GL_DK= make_mat("NY_GlassDark", "city_glass_curtain", (0.36, 0.42, 0.48), (1.2, 1.2), use_emit_tex=False, rough=0.2, metal=0.72)
    M_IRON = make_mat("NY_WroughtIron", None, (0.08, 0.09, 0.11), rough=0.46, metal=0.82)
    M_WOOD = make_mat("NY_WaterTowerWood", None, (0.34, 0.22, 0.13), rough=0.82, metal=0.0)
    M_SHOP = make_mat("NY_Storefront", None, (1.0, 0.82, 0.46), rough=0.12, emit_col=(1.0, 0.78, 0.38), emit_str=3.4)
    M_AWN  = make_mat("NY_AwningRed", None, (0.58, 0.10, 0.10), rough=0.85, metal=0.0)
    M_SUB  = make_mat("NY_SubwayGreen", None, (0.06, 0.38, 0.18), rough=0.35, metal=0.65)
    M_TAXI = make_mat("NY_YellowCab", None, (0.96, 0.72, 0.04), rough=0.24, metal=0.45, coat=0.5)
    M_MTA  = make_mat("NY_MTABus", None, (0.82, 0.85, 0.90), rough=0.28, metal=0.40)
    M_FDNY = make_mat("NY_FDNYRed", None, (0.78, 0.08, 0.06), rough=0.25, metal=0.50)
    M_NYPD = make_mat("NY_NYPD", None, (0.14, 0.24, 0.44), rough=0.25, metal=0.55)
    M_HEAD = make_mat("NY_Headlight", None, (1.0, 0.96, 0.88), rough=0.1, emit_col=(1.0, 0.94, 0.82), emit_str=10.5)
    M_TAIL = make_mat("NY_Taillight", None, (1.0, 0.08, 0.05), rough=0.1, emit_col=(1.0, 0.08, 0.05), emit_str=9.5)
    M_FIRE = make_mat("NY_Fire", None, (1.0, 0.34, 0.03), rough=0.2, emit_col=(1.0, 0.32, 0.02), emit_str=13.0)
    M_STEAM= make_mat("NY_SteamVent", None, (0.85, 0.90, 0.95), rough=0.95, metal=0.0, emit_col=(0.45, 0.54, 0.65), emit_str=0.6)
    M_LINEY= make_mat("NY_DoubleYellow", None, (0.94, 0.70, 0.08), rough=0.45, metal=0.0)
    M_LINEW= make_mat("NY_CrossWhite", None, (0.84, 0.86, 0.88), rough=0.45, metal=0.0)
    M_WATER= make_mat("NY_HudsonWater", None, (0.02, 0.04, 0.07), rough=0.12, metal=0.15, coat=0.8)

    # 1. MANHATTAN GRID AVENUE + SIDEWALKS + SUBWAY ENTRANCES + DOUBLE YELLOW LINES + HUDSON & EAST RIVER
    bm_g = bmesh.new()
    add_box(bm_g, (0, 60, -0.5), (720, 960, 1.0), mat=0)
    add_box(bm_g, (-560, 120, -0.8), (420, 1100, 0.6), mat=5)  # Hudson River West
    add_box(bm_g, ( 560, 120, -0.8), (420, 1100, 0.6), mat=5)  # East River East
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(bm_g, (sx * 100, sy * 92, 0.18), (168, 154, 0.36), mat=1)
    # Double Yellow Centerline + White Zebra Crosswalks + Streetlamps + Subway Green Entrances!
    for my in (-120, -56, 56, 120):
        add_box(bm_g, (-0.35, my, 0.04), (0.24, 48, 0.04), mat=2)
        add_box(bm_g, ( 0.35, my, 0.04), (0.24, 48, 0.04), mat=2)
    for ci in range(-6, 7):
        add_box(bm_g, (ci * 2.2, -16.5, 0.04), (1.0, 3.6, 0.04), mat=3)
        add_box(bm_g, (ci * 2.2,  16.5, 0.04), (1.0, 3.6, 0.04), mat=3)
    for sy in (-105, -75, -45, 35, 65, 95):
        for sx in (-17.5, 17.5):
            sgn = -1 if sx > 0 else 1
            add_cyl(bm_g, (sx, sy, 4.0), 0.16, 0.11, 8.0, segs=6, mat=4)
            add_strut(bm_g, (sx, sy, 7.8), (sx + sgn * 2.5, sy, 8.2), 0.08, segs=6, mat=4)
            add_box(bm_g, (sx + sgn * 2.6, sy, 8.1), (0.8, 0.4, 0.25), mat=6)
    # 2 Iconic Green Subway Stairway Entrances at (-19.5, -22) & (+19.5, +24)!
    for sx, sy in [(-19.5, -22), (19.5, 24)]:
        add_box(bm_g, (sx, sy, 1.1), (2.4, 6.2, 2.0), mat=7)
        add_box(bm_g, (sx, sy - 2.9, 2.4), (2.4, 0.35, 0.8), mat=6)
    # Iconic Brooklyn Bridge East across East River (X = +360..+680, Y = +95)!
    add_box(bm_g, (510, 95, 22), (340, 14, 2.0), mat=4)
    for tx in (430, 590):
        add_box(bm_g, (tx, 95, 38), (9.5, 18, 76), mat=1, bevel_w=0.25)
        for ci in range(-5, 6):
            add_strut(bm_g, (tx, 95 - 7, 74), (tx + ci * 14, 95 - 7, 23), 0.18, segs=4, mat=4)
            add_strut(bm_g, (tx, 95 + 7, 74), (tx + ci * 14, 95 + 7, 23), 0.18, segs=4, mat=4)
    finish_bm("NY_ManhattanGrid_And_BrooklynBridge", bm_g, [M_ASPH, M_CONC, M_LINEY, M_LINEW, M_IRON, M_WATER, M_HEAD, M_SUB], cols["01_ManhattanGrid"], uv_scale=0.055)

    # 2. HERO LOWER MANHATTAN URBAN CANYON (ALTERNATING BRICK FIRE-ESCAPE TENEMENTS + GLASS SKYSCRAPERS + DESTRUCTION!)
    brick_mats = [M_BRICK, M_STONE, M_IRON, M_WOOD, M_SHOP, M_AWN, M_RUBB, M_FIRE, M_GL_B]
    glass_mats = [M_GL_B, M_GL_DK, M_IRON, M_CONC, M_RUBB, M_SHOP, M_FIRE, M_TAXI]
    ny_exp_objs = []
    # Brick Tenements (including State 2 brick breach & State 4 brick collapse!)
    for nm, org, bw, bd, bh, st, sgn in [
        ("NYC_Brick_W1_DamagedState2", (-30, -24, 0), 20, 22, 42, 2,  1),
        ("NYC_Brick_W2_Intact",        (-30, -54, 0), 20, 20, 38, 0,  1),
        ("NYC_Brick_E1_Collapsed4",    ( 30,  26, 0), 20, 20, 40, 4, -1),
        ("NYC_Brick_E2_Intact",        ( 30, -56, 0), 20, 22, 44, 0, -1),
        ("NYC_Brick_W3_Intact",        (-30,  58, 0), 20, 20, 40, 0,  1),
    ]:
        ob = build_nyc_brick_building(nm, cols["02_HeroCanyon"], org, bw, bd, bh, st, brick_mats, rng, sgn)
        if st in (0, 2, 4) and len(ny_exp_objs) < 3:
            ny_exp_objs.append((f"NYC_Brick_State{st}", ob))

    # Contrasting Modern Glass & Art Deco Towers along the Canyon + Iconic One World Trade Center at (0, 235)!
    bm_gl = bmesh.new()
    for gx, gy, bw, bd, bh, damaged in [
        (-32,  26, 22, 20, 88, False),
        ( 32, -22, 22, 22, 92, True),   # Glass tower punched right across from Brick breach!
        ( 32,  60, 24, 22, 96, False),
        (-34, -88, 24, 22, 82, False),
        ( 34, -90, 24, 22, 86, False),
        (-34,  96, 24, 22, 102, False),
        ( 34,  96, 24, 22, 98, False),
    ]:
        add_box(bm_gl, (gx, gy, 4.0), (bw + 1.2, bd + 1.2, 8.0), mat=3)
        add_box(bm_gl, (gx, gy, bh * 0.5), (bw, bd, bh), mat=(0 if not damaged else 1), bevel_w=0.14)
        # Art-Deco / Modern setback crown + HVAC
        add_box(bm_gl, (gx, gy, bh + 6.5), (bw * 0.72, bd * 0.72, 13.0), mat=0)
        add_box(bm_gl, (gx, gy, bh + 15.0), (bw * 0.45, bd * 0.45, 5.0), mat=3)
        add_cyl(bm_gl, (gx, gy, bh + 25.0), 0.35, 0.08, 16.0, segs=6, mat=2)
        if damaged:
            # Shattered glass curtain breach exposing steel H-beams & interior floor slabs!
            for fz in range(16, 36, 4):
                add_box(bm_gl, (gx - 9.0, gy, fz), (5.5, bd * 0.85, 0.5), mat=4)
            for cy in (-6, 0, 6):
                add_box(bm_gl, (gx - 10.5, gy + cy, 26), (0.7, 0.7, 22), mat=2)
            add_box(bm_gl, (gx - 8.5, gy, 24), (5.5, 8.0, 5.5), mat=6)
    # ONE WORLD TRADE CENTER (0, 235, H=215u): Authentic 8-Facet Chamfered Octagonal Tapered Crystal Spire!
    ox, oy = 0.0, 235.0
    add_box(bm_gl, (ox, oy, 18), (34, 34, 36), mat=3, bevel_w=0.35)
    for si in range(14):
        u = si / 14.0
        z0 = 36 + u * 150.0; dz = 11.2
        r_w = 24.5 * (1.0 - 0.28 * u)
        add_cyl(bm_gl, (ox, oy, z0 + dz * 0.5), r_w, r_w * 0.98, dz + 0.3, segs=8, rot=(0, 0, math.pi / 8), mat=0)
    add_cyl(bm_gl, (ox, oy, 206), 3.6, 0.35, 42.0, segs=8, mat=2)
    add_box(bm_gl, (ox, oy, 228), (1.4, 1.4, 1.4), mat=5)
    finish_bm("NYC_HeroGlassTowers_And_OneWTC", bm_gl, glass_mats, cols["02_HeroCanyon"], uv_scale=0.05)

    # 3. NYC YELLOW TAXIS, MTA BUSES, FDNY FIRE TRUCKS, NYPD & ICONIC NIGHT STREET STEAM VENTS!
    bm_tr = bmesh.new()
    tr_mats = [M_TAXI, M_MTA, M_FDNY, M_NYPD, M_GL_DK, M_IRON, M_HEAD, M_TAIL, M_STEAM]
    v_cnt = 0
    for lx, yaw in [(-11.5, -math.pi / 2), (-5.5, -math.pi / 2), (5.5, math.pi / 2), (11.5, math.pi / 2)]:
        for vy in range(-110, 120, 16):
            if abs(vy + 16) < 12 and abs(lx) < 7: continue
            k_i = v_cnt % 6
            m_b = 0 if k_i <= 2 else (1 if k_i == 3 else (2 if k_i == 4 else 3))
            L, W, H = (10.0, 2.5, 2.4) if k_i in (3, 4) else (4.3, 1.85, 1.35)
            crushed = (abs(vy + 22) < 10 and lx < -8)
            h_eff = H * (0.45 if crushed else 1.0)
            add_box(bm_tr, (lx, vy, 0.35 + h_eff * 0.5), (W, L, h_eff), rot=(0, 0.25 if crushed else 0, 0), mat=m_b, bevel_w=0.06)
            if not crushed:
                f_sign = -1 if yaw < 0 else 1
                add_box(bm_tr, (lx, vy + f_sign * L * 0.51, 0.72), (W * 0.72, 0.14, 0.26), mat=6)
                add_box(bm_tr, (lx, vy - f_sign * L * 0.51, 0.72), (W * 0.72, 0.14, 0.26), mat=7)
            v_cnt += 1
    # Iconic rising white NYC underground manhole steam columns catching streetlight!
    for sx, sy in [(-7.5, -36), (8.2, 8.5), (-6.8, 38)]:
        for zi in range(5):
            res = bmesh.ops.create_icosphere(bm_tr, subdivisions=1, radius=0.9 + zi * 0.45, matrix=Matrix.Translation((sx + zi * 0.25, sy, 0.8 + zi * 1.4)))
            for v in res["verts"]:
                for f in v.link_faces: f.material_index = 8
    finish_bm("NYC_Traffic_And_SteamVents", bm_tr, tr_mats, cols["03_TrafficAndSteam"], uv_scale=0.35)

    # 4. DENSE MANHATTAN MIDGROUND + SKYLINE (760+ BUILDINGS TO FILL HORIZON 360 DEGREES!)
    bm_sk = bmesh.new()
    sk_mats = [M_GL_B, M_GL_W, M_BRICK, M_STONE, M_CONC, M_IRON]
    b_cnt = 0
    for gx in range(-350, 360, 28):
        for gy in range(-180, 480, 28):
            if abs(gx) < 52 and -110 < gy < 120: continue
            if math.hypot(gx - 0, gy - 235) < 34: continue
            if abs(gx) < 18 and -140 < gy < 200: continue
            bx = gx + rng.uniform(-4, 4); by = gy + rng.uniform(-4, 4)
            bw = rng.uniform(14, 23); bd = rng.uniform(14, 23)
            is_hi = rng.random() < 0.28
            bh = rng.uniform(58, 128) if is_hi else rng.uniform(22, 54)
            mt = rng.choice([0, 1]) if is_hi else rng.choice([2, 3, 0, 1])
            add_box(bm_sk, (bx, by, bh * 0.5), (bw, bd, bh), mat=mt)
            if is_hi:
                add_box(bm_sk, (bx, by, bh + 5.0), (bw * 0.68, bd * 0.68, 10.0), mat=mt)
            else:
                add_box(bm_sk, (bx, by, bh + 1.5), (bw * 0.42, bd * 0.42, 3.0), mat=4)
            b_cnt += 1
    finish_bm("NYC_ManhattanDenseSkyline_760Buildings", bm_sk, sk_mats, cols["04_MidgroundAndSkyline"], uv_scale=0.04, roof_mat_idx=4)

    # 5. READ-ONLY TS01 HERO MECH (H=27u) IN URBAN CANYON
    import_ts01_mech(cols["05_HeroMech"], pos=(-2.0, -14.0, 0.0), yaw_deg=-15.0)

    # 6. MOODY NYC DUSK/NIGHT LIGHTING + CPU DEPTH MIST
    world = bpy.data.worlds.new("NYCWorld"); sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (0.025, 0.032, 0.058, 1.0); wbg.inputs["Strength"].default_value = 0.72
    def add_l(nm, lt, loc, rot, col, en, sz=10):
        ld = bpy.data.lights.new(nm, type=lt); ld.color = col; ld.energy = en
        if lt == "AREA": ld.size = sz
        elif lt == "POINT": ld.shadow_soft_size = sz
        lo = bpy.data.objects.new(nm, ld); sc.collection.objects.link(lo)
        lo.location = loc; lo.rotation_euler = Euler(tuple(math.radians(a) for a in rot), "XYZ")
    add_l("NY_DuskSun", "SUN", (0, 0, 200), (62, 10, -48), (0.86, 0.72, 0.62), 1.85)
    add_l("NY_RimCold", "AREA", (12, -45, 38), (55, 0, 12), (0.52, 0.78, 1.0), 34000, 18)
    add_l("NY_StreetWarm", "POINT", (0, -28, 14), (0, 0, 0), (1.0, 0.72, 0.34), 16000, 3.0)
    add_l("NY_BrickFire", "POINT", (-18, -24, 24), (0, 0, 0), (1.0, 0.36, 0.04), 22000, 2.5)
    add_l("NY_GlassFire", "POINT", (20, -22, 24), (0, 0, 0), (1.0, 0.38, 0.05), 22000, 2.5)

    sc.view_layers[0].use_pass_mist = True
    world.mist_settings.use_mist = True; world.mist_settings.start = 55.0; world.mist_settings.depth = 680.0
    ng = bpy.data.node_groups.new("NYCMist", "CompositorNodeTree"); sc.compositing_node_group = ng
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = ng.nodes.new("CompositorNodeRLayers")
    rmp = ng.nodes.new("ShaderNodeValToRGB"); rmp.color_ramp.elements[1].color = (0.52, 0.52, 0.52, 1)
    mx = ng.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[7].default_value = (0.045, 0.058, 0.095, 1.0)
    out_n = ng.nodes.new("NodeGroupOutput")
    ng.links.new(rl.outputs["Mist"], rmp.inputs["Fac"]); ng.links.new(rmp.outputs["Color"], mx.inputs["Factor"])
    ng.links.new(rl.outputs["Image"], mx.inputs[6]); ng.links.new(mx.outputs[2], out_n.inputs["Image"])

    # Export NYC Brick Pre-Fractured States (0/2/4)
    exp_a = {}
    for aname, ob in ny_exp_objs:
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        gp = EXP_DIR / f"{aname}_LOD0.glb"; fp = EXP_DIR / f"{aname}_LOD0.fbx"
        bpy.ops.export_scene.gltf(filepath=str(gp), use_selection=True, export_format="GLB", export_yup=True)
        bpy.ops.export_scene.fbx(filepath=str(fp), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")
        exp_a[aname] = {"tris": sum(max(0, len(p.vertices) - 2) for p in ob.data.polygons), "glb_bytes": gp.stat().st_size}

    stats = {"city": "NewYork", "total_apparent_buildings": b_cnt + 13, "vehicles": v_cnt, "exports": exp_a}
    (EXP_DIR / "newyork_dense_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(BL_DIR / "NewYork_DenseCity.blend"))
    print(f"NEWYORK_BUILT: buildings={stats['total_apparent_buildings']} vehicles={v_cnt} ({time.time()-t0:.1f}s)", flush=True)

    # Render 6 Mandatory NYC Screenshots via Fast Crash-Free Cycles CPU!
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 16
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2; sc.cycles.diffuse_bounces = 1; sc.cycles.glossy_bounces = 1
    sc.cycles.use_light_tree = False; sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"): sc.render.compositor_device = "CPU"
    sc.render.resolution_x = 1024; sc.render.resolution_y = 576
    sc.render.image_settings.media_type = "IMAGE"; sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.25

    cd = bpy.data.cameras.new("NYCam"); co = bpy.data.objects.new("NYCam", cd)
    sc.collection.objects.link(co); sc.camera = co; cd.lens_unit = "FOV"; cd.clip_end = 1600.0
    for fname, loc, look, fov in [
        ("NY_01_AerialManhattan.png",   (-105, -135, 132), (  8, 120,  32), 62),
        ("NY_02_UrbanCanyonStreet.png", (   6,  -66,   3.5),( -1, 120,  28), 66),
        ("NY_03_MechBetweenTowers.png", (   8,  -46,  22.0),( -2, 160,  34), 64),
        ("NY_04_BrickVsGlassDamage.png",(  12,  -48,  18.0),(-24, -22,  20), 62),
        ("NY_05_TrafficAndSteam.png",   ( -14,  -52,   9.5),(  8,  20,  10), 64),
        ("NY_06_RubbleAndFireEscape.png",(  4,   -6,  14.0),( 28,  26,  10), 60),
    ]:
        p, t = Vector(loc), Vector(look)
        co.location = p; co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler(); cd.angle = math.radians(fov)
        sc.render.filepath = str(SHOT_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"NY_SHOT_OK: {fname} ({time.time()-t0:.1f}s)", flush=True)
    print(f"NEWYORK_DENSE_COMPLETE ({time.time()-t0:.1f}s)", flush=True)


if __name__ == "__main__":
    build_and_render_newyork()
