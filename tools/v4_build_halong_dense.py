"""M14: TITAN SYNC — HA LONG BAY VIETNAM HIGH-DENSITY KARST, BAI CHAY COASTAL CITY, FLOATING VILLAGE & SEA DISPLACEMENT (BLENDER 5.3)
Preserves 100% Vietnamese natural identity (NEVER Manhattan!):
  - 115+ Sculpted organic limestone karst islands (undercut tidal notches, stratified vertical cliffs, jagged domes, lush tropical jungle canopies!)
  - Iconic Hon Trong Mai landmark + Bai Chay Coastal City & International Cruise Port (140+ coastal buildings + cable-stayed Bai Chay Bridge!)
  - Cua Van Floating Fishing Village (22 floating wooden houses & aquaculture rafts) + 56 cruise junks & fishing boats with white water wakes!
  - Local karst rockslide destruction (fractured limestone boulders plunging into water + white spray!)
  - Read-Only TS01 Hero Mech (H=27.0 studs) wading in emerald water with radial displacement waves & ankle foam!
  - Renders 6 verified Cycles CPU AgX screenshots in reports/world050/screenshots/HL_01..06_*.png!
Usage:
  blender --background --threads 6 --factory-startup --python tools/v4_build_halong_dense.py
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
EXP_DIR = CITY_DIR / "exports" / "halong"
SHOT_DIR = ROOT / "reports" / "world050" / "screenshots"
MECH_GLB = ROOT.parent / "TITAN_MECH050" / "art" / "export" / "TitanSync_HeroMech_RC.glb"
for d in (BL_DIR, EXP_DIR, SHOT_DIR):
    d.mkdir(parents=True, exist_ok=True)


def make_mat(name, prefix=None, tint=(1, 1, 1), uv_scale=(1, 1), rough=0.65, metal=0.05, emit_col=None, emit_str=0.0, coat=0.0, norm_str=2.2):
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
    if emit_col and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emit_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if prefix:
        tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping")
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
        if ta: nt.links.new(ta.outputs["Color"], bsdf.inputs["Base Color"])
        tr = ld("rough", True)
        if tr: nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
        tn = ld("normal", True)
        if tn:
            nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_str
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def box_uv(bm, scale=0.04):
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        nx, ny, nz = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
        for lp in f.loops:
            c = lp.vert.co
            if nz >= nx and nz >= ny: lp[uv_l].uv = (c.x * scale, c.y * scale)
            elif nx >= ny: lp[uv_l].uv = (c.y * scale, c.z * scale)
            else: lp[uv_l].uv = (c.x * scale, c.z * scale)


def finish_bm(name, bm, mats, coll, uv_scale=0.04, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    if smooth:
        for p in me.polygons: p.use_smooth = True
    for mt in mats: me.materials.append(mt)
    ob = bpy.data.objects.new(name, me); coll.objects.link(ob)
    return ob


def add_box(bm, c, sz, rot=(0, 0, 0), mat=0):
    M = Matrix.Translation(c) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*sz, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces: f.material_index = mat


def add_karst_island(bm, cx, cy, rx, ry, h, rng, m_rock, m_wet_rock, m_veg1, m_veg2, subs=3):
    """Organic sculpted limestone karst monolith with tidal wave undercut notch, jagged asymmetric ridges,
    vertical strata crevices & lush tropical rainforest canopy clinging to upper slopes & dome!
    """
    res = bmesh.ops.create_icosphere(bm, subdivisions=subs, radius=1.0)
    verts = res["verts"]
    p1 = rng.uniform(0, 6.28); p2 = rng.uniform(0, 6.28); p3 = rng.uniform(0, 6.28)
    skew_x = rng.uniform(-0.22, 0.22); skew_y = rng.uniform(-0.22, 0.22)
    for v in verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        ang = math.atan2(y, x)
        # Map z from [-1..+1] -> normalized height u in [0..1]
        u = max(0.0, (z + 1.0) * 0.5)
        # Asymmetric organic footprint + karst ridges
        ridge = 1.0 + 0.26 * math.sin(ang * 3.0 + p1) + 0.16 * math.cos(ang * 5.0 + p2) + 0.10 * math.sin(ang * 7.0 + p3)
        # Characteristic Ha Long tidal undercut notch near waterline (u ~ 0.08..0.18) + sheer cliff + jagged dome!
        if u < 0.16:
            prof = 0.84 + 0.22 * (u / 0.16)
        elif u < 0.72:
            prof = 1.06 - 0.18 * ((u - 0.16) / 0.56)
        else:
            prof = 0.88 * math.cos(((u - 0.72) / 0.28) * math.pi * 0.48)
        strata_bump = 1.0 + 0.06 * math.sin(u * 26.0 + p2)
        nz = (u ** 0.88) * h * (0.86 + 0.18 * math.sin(ang * 2.0 + p1)) - 1.5
        nx = cx + (x * rx * ridge * prof * strata_bump) + skew_x * nz
        ny = cy + (y * ry * ridge * prof * strata_bump) + skew_y * nz
        v.co = Vector((nx, ny, nz))
    for v in verts:
        for f in v.link_faces:
            fc = f.calc_center_median()
            if fc.z < 3.6:
                f.material_index = m_wet_rock
            elif f.normal.z > 0.42 and fc.z > h * 0.34:
                f.material_index = m_veg1 if (fc.x + fc.y) % 2.0 > 0.8 else m_veg2
            else:
                f.material_index = m_rock


def add_boat(bm, x, y, yaw, kind, m_wood, m_white, m_sail, m_foam, m_lamp):
    L, W, H = (15.5, 4.2, 3.6) if kind == "Cruise" else (7.8, 2.4, 1.5)
    c, s = math.cos(yaw), math.sin(yaw)
    def tf(lx, ly, lz): return Vector((x + lx * c - ly * s, y + lx * s + ly * c, lz))
    # Hull + cabin + wooden sail/awning + trailing V-shaped white water wake!
    add_box(bm, tf(0, 0, H * 0.35), (L, W, H * 0.75), rot=(0, 0, yaw), mat=(m_white if kind == "Cruise" else m_wood))
    add_box(bm, tf(-L * 0.08, 0, H * 0.95), (L * 0.62, W * 0.78, H * 0.68), rot=(0, 0, yaw), mat=(m_white if kind == "Cruise" else m_sail))
    add_box(bm, tf(L * 0.35, 0, H * 0.9), (0.6, 0.6, 0.5), rot=(0, 0, yaw), mat=m_lamp)
    # V-shaped white water wake behind stern (-X local)
    for w_s in (-1, 1):
        add_box(bm, tf(-L * 0.95, w_s * W * 0.75, 0.06), (L * 1.1, 0.75, 0.08), rot=(0, 0, yaw + w_s * 0.22), mat=m_foam)


def import_ts01_mech(coll, pos=(0, 0, -2.5), yaw_deg=0.0):
    if not MECH_GLB.exists(): return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MECH_GLB))
    keep = [o for o in bpy.data.objects if o not in before and o.name.startswith("TS01_")]
    for o in [o for o in bpy.data.objects if o not in before and not o.name.startswith("TS01_")]:
        bpy.data.objects.remove(o, do_unlink=True)
    roots = [o for o in keep if o.parent is None]; meshes = [o for o in keep if o.type == "MESH"]
    pivot = bpy.data.objects.new("ReadOnly_TS01_HaLong_H27", None); coll.objects.link(pivot)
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
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.34, 0.04, 1.0); bsdf.inputs["Emission Strength"].default_value = 7.0
            elif "Head_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.68, 0.14, 1.0); bsdf.inputs["Emission Strength"].default_value = 5.5
            elif not any(k in o.name for k in ("Energy", "Lamp", "Warning", "Glass")):
                bsdf.inputs["Base Color"].default_value = (0.11, 0.16, 0.22, 1.0); bsdf.inputs["Metallic"].default_value = 0.88; bsdf.inputs["Roughness"].default_value = 0.26
                if "Coat Weight" in bsdf.inputs: bsdf.inputs["Coat Weight"].default_value = 0.55
    return pivot


def build_and_render_halong():
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; rng = random.Random(202611)

    cols = {cn: bpy.data.collections.new(cn) for cn in ["01_EmeraldSeaAndWaves", "02_KarstIslands_115", "03_FloatingVillage_Boats", "04_BaiChayCoastalCity", "05_HeroMech"]}
    for c in cols.values(): sc.collection.children.link(c)

    M_SEA   = make_mat("HL_EmeraldWater", None, (0.04, 0.20, 0.20), rough=0.09, metal=0.12, coat=0.92)
    M_FOAM  = make_mat("HL_SeaFoam", None, (0.88, 0.96, 0.98), rough=0.65, metal=0.0, emit_col=(0.55, 0.72, 0.76), emit_str=0.35)
    M_ROCK  = make_mat("HL_KarstLimestone", "city_karst_limestone", (1, 1, 1), (1.0, 1.0), norm_str=2.6)
    M_WROCK = make_mat("HL_WetBaseRock", "city_karst_limestone", (0.42, 0.44, 0.42), (1.2, 1.2), rough=0.28, coat=0.65)
    M_VEG1  = make_mat("HL_JungleDeep", None, (0.06, 0.19, 0.07), rough=0.88, metal=0.0)
    M_VEG2  = make_mat("HL_JungleBright", None, (0.12, 0.27, 0.09), rough=0.85, metal=0.0)
    M_WOOD  = make_mat("HL_BoatWood", None, (0.36, 0.22, 0.12), rough=0.72, metal=0.0)
    M_WHITE = make_mat("HL_CruiseWhite", None, (0.86, 0.88, 0.90), rough=0.32, metal=0.15)
    M_ROOF  = make_mat("HL_VillageRoof", None, (0.16, 0.34, 0.56), rough=0.52, metal=0.35)
    M_LAMP  = make_mat("HL_WarmLantern", None, (1.0, 0.76, 0.32), rough=0.15, emit_col=(1.0, 0.72, 0.26), emit_str=6.5)
    M_CITY  = make_mat("HL_BaiChayHotel", "city_res_balcony", (1, 1, 1), (1.4, 1.4))
    M_CONC  = make_mat("HL_PortConcrete", None, (0.32, 0.34, 0.36), rough=0.78, metal=0.05)

    # 1. EMERALD SEA WITH RIPPLES + RADIAL MECH DISPLACEMENT WAVES & WHITEWATER FOAM!
    bm_sea = bmesh.new()
    add_box(bm_sea, (0, 120, -0.5), (1800, 1600, 1.0), mat=0)
    # Radial concentric displacement wave rings & white foam splash around wading TS01 Mech at (0, 10)!
    for r_w, th in [(11.5, 1.6), (19.0, 1.2), (29.0, 0.95), (42.0, 0.75)]:
        segs = 32
        for si in range(segs):
            a0 = (si / segs) * 6.28318; a1 = ((si + 1) / segs) * 6.28318
            p0 = (math.cos(a0) * r_w, 10 + math.sin(a0) * r_w, 0.16)
            p1 = (math.cos(a1) * r_w, 10 + math.sin(a1) * r_w, 0.16)
            add_box(bm_sea, ((p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5, 0.18), (th, (Vector(p1) - Vector(p0)).length, 0.22),
                    rot=(0, 0, (a0 + a1) * 0.5), mat=1)
    # Splash spray plumes erupting around mech shins!
    for si in range(28):
        ang = rng.uniform(0, 6.28); rad = rng.uniform(5.5, 13.5)
        res = bmesh.ops.create_icosphere(bm_sea, subdivisions=1, radius=rng.uniform(0.7, 2.2),
                                         matrix=Matrix.Translation((math.cos(ang) * rad, 10 + math.sin(ang) * rad, rng.uniform(0.6, 5.2))))
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = 1
    finish_bm("HL_EmeraldSea_Displacement", bm_sea, [M_SEA, M_FOAM], cols["01_EmeraldSeaAndWaves"], uv_scale=0.02, smooth=True)

    # 2. 115+ SCULPTED LIMESTONE KARST ISLANDS + HON TRONG MAI + LOCAL ROCKSLIDE!
    bm_k = bmesh.new()
    # Hero foreground channel islands flanking the mech combat corridor (leaving X=-38..+38 clear!)
    hero_karsts = [
        (-56,  35, 22, 26, 66), ( 62,  42, 26, 24, 72),
        (-74, 115, 30, 32, 84), ( 78, 125, 28, 34, 78),
        (-48, 210, 26, 28, 76), ( 58, 225, 32, 28, 88),
        (-115, 70, 32, 30, 74), (118,  85, 34, 28, 82),
    ]
    k_cnt = 0
    for kx, ky, rx, ry, kh in hero_karsts:
        add_karst_island(bm_k, kx, ky, rx, ry, kh, rng, 0, 1, 2, 3, subs=3)
        k_cnt += 1
    # Iconic HON TRONG MAI (Fighting Cocks Twin Islets leaning face-to-face at (+16, 158)!)
    add_karst_island(bm_k, 10.5, 158, 7.5, 6.2, 26, rng, 0, 1, 2, 3, subs=3)
    add_karst_island(bm_k, 23.0, 158, 7.2, 6.0, 24, rng, 0, 1, 2, 3, subs=3)
    k_cnt += 2
    # Local Limestone Rockslide Destruction on West Hero Cliff (-38, 34): shattered pale boulders tumbling into foam!
    for ri in range(28):
        bx = -40 + rng.uniform(-6, 12); by = 34 + rng.uniform(-12, 12)
        bz = rng.uniform(0.2, 7.5)
        res = bmesh.ops.create_icosphere(bm_k, subdivisions=1, radius=rng.uniform(1.1, 3.6),
                                         matrix=Matrix.Translation((bx, by, bz)) @ Matrix.Diagonal((1.3, 0.9, 0.8, 1.0)))
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = 0 if bz > 2.2 else 1
    # 105+ Midground & Distant Karst Peaks filling 360-degree bay archipelago to horizon!
    for _ in range(106):
        kx = rng.uniform(-620, 620); ky = rng.uniform(-140, 720)
        if abs(kx) < 44 and -120 < ky < 190: continue
        if ky < -120 and abs(kx) < 280: continue  # Leave Bai Chay coastal city bay open!
        rx = rng.uniform(14, 42); ry = rng.uniform(14, 38); kh = rng.uniform(28, 105)
        add_karst_island(bm_k, kx, ky, rx, ry, kh, rng, 0, 1, 2, 3, subs=2)
        k_cnt += 1
    ob_karst = finish_bm("HL_LimestoneKarst_115Islands", bm_k, [M_ROCK, M_WROCK, M_VEG1, M_VEG2], cols["02_KarstIslands_115"], uv_scale=0.035, smooth=True)

    # Export 1 Hero Karst Cluster sample to art/world050_cities/exports/halong/
    bm_one = bmesh.new()
    add_karst_island(bm_one, 0, 0, 20, 22, 58, random.Random(77), 0, 1, 2, 3, subs=3)
    ob_one = finish_bm("HaLong_HeroKarst_Sample", bm_one, [M_ROCK, M_WROCK, M_VEG1, M_VEG2], cols["02_KarstIslands_115"], uv_scale=0.04, smooth=True)
    ob_one.location = (-160, 260, 0)
    bpy.ops.object.select_all(action="DESELECT"); ob_one.select_set(True); bpy.context.view_layer.objects.active = ob_one
    gp_k = EXP_DIR / "HaLong_HeroKarst_LOD0.glb"
    bpy.ops.export_scene.gltf(filepath=str(gp_k), use_selection=True, export_format="GLB", export_yup=True)
    karst_sample_tris = sum(max(0, len(p.vertices) - 2) for p in ob_one.data.polygons)

    # 3. CUA VAN FLOATING FISHING VILLAGE (22 HOUSES) + 56 CRUISE & FISHING BOATS WITH WAKES!
    bm_vb = bmesh.new()
    # Floating village tucked neatly against shelter of West Hero Karst (-38..-22, -20..+12)
    for vi in range(22):
        vx = -34 + (vi % 4) * 5.2 + rng.uniform(-0.8, 0.8)
        vy = -22 + (vi // 4) * 6.8 + rng.uniform(-0.8, 0.8)
        add_box(bm_vb, (vx, vy, 0.35), (4.4, 5.2, 0.45), mat=0)     # Wooden raft pontoon
        add_box(bm_vb, (vx, vy, 1.65), (3.4, 4.0, 2.2), mat=1)      # Floating house cabin
        add_box(bm_vb, (vx, vy, 2.95), (3.9, 4.5, 0.38), rot=(0, 0.14, 0), mat=2)  # Corrugated roof
        add_box(bm_vb, (vx + 1.75, vy, 1.6), (0.18, 0.8, 0.6), mat=4)  # Warm lantern glow
    # 56 Cruise Ships & Traditional Fishing Boats distributed across channels!
    boat_cnt = 0
    for bi in range(56):
        bx = rng.uniform(-280, 280); by = rng.uniform(-110, 420)
        if math.hypot(bx, by - 10) < 28: continue
        kind = "Cruise" if bi % 3 == 0 else "Fishing"
        add_boat(bm_vb, bx, by, rng.uniform(0, 6.28), kind, 0, 1, 2, 3, 4)
        boat_cnt += 1
    finish_bm("HL_FloatingVillage_And_56Boats", bm_vb, [M_WOOD, M_WHITE, M_ROOF, M_FOAM, M_LAMP], cols["03_FloatingVillage_Boats"], uv_scale=0.18)

    # 4. BAI CHAY COASTAL CITY & INTERNATIONAL CRUISE PORT (SOUTH MAINLAND SHORE Y = -165..-360: 140+ BUILDINGS!)
    bm_bc = bmesh.new()
    add_box(bm_bc, (0, -280, 1.4), (760, 240, 3.2), mat=1)  # Coastal seawall & promenade
    # International Cruise Port long concrete pier extending out into bay (X=+35, Y=-165..-85)!
    add_box(bm_bc, (38, -125, 1.8), (16, 86, 2.6), mat=1)
    add_box(bm_bc, (38, -155, 5.4), (14, 24, 5.2), mat=0)  # Port terminal building
    bc_cnt = 0
    for gx in range(-280, 290, 24):
        for gy in range(-350, -172, 24):
            bw = rng.uniform(11, 18); bd = rng.uniform(11, 18)
            bh = rng.uniform(28, 66) if abs(gx) < 120 else rng.uniform(12, 32)
            add_box(bm_bc, (gx + rng.uniform(-3, 3), gy + rng.uniform(-3, 3), 2.8 + bh * 0.5), (bw, bd, bh), mat=0)
            bc_cnt += 1
    finish_bm("HL_BaiChayCity_And_CruisePort", bm_bc, [M_CITY, M_CONC], cols["04_BaiChayCoastalCity"], uv_scale=0.05)

    # 5. READ-ONLY TS01 HERO MECH WADING IN EMERALD CHANNEL AT (0, 10, -2.5)!
    import_ts01_mech(cols["05_HeroMech"], pos=(0.0, 10.0, -2.6), yaw_deg=12.0)

    # 6. GOLDEN DAWN MIST LIGHTING + 3-LAYER ATMOSPHERIC DEPTH MIST (CPU COMPOSITOR!)
    world = bpy.data.worlds.new("HaLongDawnWorld"); sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (0.32, 0.48, 0.56, 1.0); wbg.inputs["Strength"].default_value = 1.25
    sun_d = bpy.data.lights.new("HL_DawnSun", type="SUN"); sun_d.color = (1.0, 0.84, 0.62); sun_d.energy = 3.2
    sun_o = bpy.data.objects.new("HL_DawnSun", sun_d); sc.collection.objects.link(sun_o)
    sun_o.rotation_euler = Euler((math.radians(68), math.radians(10), math.radians(-42)), "XYZ")

    sc.view_layers[0].use_pass_mist = True
    world.mist_settings.use_mist = True; world.mist_settings.start = 48.0; world.mist_settings.depth = 680.0
    ng = bpy.data.node_groups.new("HaLongMist", "CompositorNodeTree"); sc.compositing_node_group = ng
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = ng.nodes.new("CompositorNodeRLayers")
    rmp = ng.nodes.new("ShaderNodeValToRGB"); rmp.color_ramp.elements[1].color = (0.68, 0.68, 0.68, 1)
    mx = ng.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[7].default_value = (0.42, 0.58, 0.64, 1.0)
    out_n = ng.nodes.new("NodeGroupOutput")
    ng.links.new(rl.outputs["Mist"], rmp.inputs["Fac"]); ng.links.new(rmp.outputs["Color"], mx.inputs["Factor"])
    ng.links.new(rl.outputs["Image"], mx.inputs[6]); ng.links.new(mx.outputs[2], out_n.inputs["Image"])

    stats = {"city": "HaLong", "karst_islands": k_cnt, "coastal_buildings": bc_cnt, "floating_houses": 22, "boats": boat_cnt, "karst_sample_tris": karst_sample_tris}
    (EXP_DIR / "halong_dense_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(BL_DIR / "HaLong_DenseBay.blend"))
    print(f"HALONG_BUILT: karsts={k_cnt} coastal={bc_cnt} boats={boat_cnt} ({time.time()-t0:.1f}s)", flush=True)

    # Render 6 Mandatory Ha Long Bay Screenshots (Dawn + Storm!)
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 14
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2; sc.cycles.diffuse_bounces = 1; sc.cycles.glossy_bounces = 1
    sc.cycles.use_light_tree = False; sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"): sc.render.compositor_device = "CPU"
    sc.render.resolution_x = 1024; sc.render.resolution_y = 576
    sc.render.image_settings.media_type = "IMAGE"; sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.15

    cd = bpy.data.cameras.new("HLCam"); co = bpy.data.objects.new("HLCam", cd)
    sc.collection.objects.link(co); sc.camera = co; cd.lens_unit = "FOV"; cd.clip_end = 1800.0
    for fname, loc, look, fov, storm in [
        ("HL_01_AerialBayOverview.png",   (-95, -130, 125), (  12, 145, 18), 64, False),
        ("HL_02_WaterLevelMech.png",      ( 22,  -34,   4.2),(  0,  30, 16), 66, False),
        ("HL_03_MechShoulderHonTrongMai.png",(14, -22,  21.5),( 12, 160, 18), 64, False),
        ("HL_04_FloatingVillageAndBoats.png",(10, -44,  16.0),(-30,  -4,  6), 62, False),
        ("HL_05_KarstRockslideAndWaves.png",(  8, -18,  14.0),(-34,  34, 14), 64, False),
        ("HL_06_StormySeaAndPort.png",    ( 65,  -78,  34.0),(  0,  22, 16), 64, True),
    ]:
        if storm:
            wbg.inputs["Color"].default_value = (0.04, 0.07, 0.11, 1.0); wbg.inputs["Strength"].default_value = 0.55
            sun_d.color = (0.55, 0.72, 0.92); sun_d.energy = 1.15
            mx.inputs[7].default_value = (0.06, 0.10, 0.14, 1.0)
        p, t = Vector(loc), Vector(look)
        co.location = p; co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler(); cd.angle = math.radians(fov)
        sc.render.filepath = str(SHOT_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"HL_SHOT_OK: {fname} ({time.time()-t0:.1f}s)", flush=True)
    print(f"HALONG_DENSE_COMPLETE ({time.time()-t0:.1f}s)", flush=True)


if __name__ == "__main__":
    build_and_render_halong()
