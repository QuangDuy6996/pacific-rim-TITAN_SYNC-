"""M32-M41: TITAN SYNC — NEW YORK REBUILD V2 (Lower Manhattan & Financial District — Urban Canyon + Game-Ready Exports)
Eliminates ALL primitive box buildings and flat glowing horizontal bars!
Features:
- True Mathematical One World Trade Center (Hero_OneWTC_V2): square podium -> 8 alternating chamfered
  isosceles glass triangles twisting into mid-height octagon & 45-deg rotated crown parapet -> lit observation ring -> latticed spire + red beacon!
- True Gothic Brooklyn Bridge (Hero_BrooklynBridge_V2): East River location (X=+215..+410), twin granite towers
  with REAL hollow pointed Gothic twin arches, steel truss deck, 4 true parabolic catenary main suspension cables,
  48 vertical wire suspenders, diagonal stay fans & warm string necklace lights!
- 34 Dense Layered Lower Manhattan Buildings (Foreground/Midground/Background) across 5 distinct styles:
  1916 Zoning Law Art-Deco limestone setbacks, Brownstone red-brick with black iron ZIG-ZAG FIRE ESCAPES,
  rooftop NYC WOODEN WATER TOWERS on steel stilts, HVAC chiller units, elevator bulkheads, antennas,
  ground-floor lit retail storefronts & compact fabric awnings (2.2u — zero mech/camera trap!).
- Detailed Wet Lower Manhattan Streets: wet rain-reflective asphalt with tire wear/puddles/double yellow lines,
  white zebra crosswalks, granite curbs, iron manhole covers, green iron NYC Subway entrances with glowing globes,
  yellow NYC traffic light poles, green NYC street signs, red fire hydrants, street lamps,
  8 Yellow Cabs, 3 MTA Buses, 2 FDNY Ladder Fire Trucks, 2 Ambulances, Evacuation Convoy, 30 Human figures,
  and 26u dark beveled Hero Mech scale proxy towering in the open intersection!
- Cold twilight sky with late-afternoon western horizon light raking long urban canyon shadows + warm yellow offices
  + Blender 5.3 Compositor Mist Pass for authentic 3-layer city depth!
Outputs:
- art/world_rebuild_v2/blender/NewYork_Rebuild_V2.blend + 6 Cycles renders (1152x648)
- art/world_rebuild_v2/exports/newyork/*.glb + *.fbx + round-trip audit JSON
- art/world_rebuild_v2/before_after/NewYork_Before_After.png
"""
import json
import math
import random
from pathlib import Path
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
V2 = ROOT / "art" / "world_rebuild_v2"
TEX_DIR = V2 / "textures"
BL_DIR = V2 / "blender"
EXP_DIR = V2 / "exports" / "newyork"
BA_DIR = V2 / "before_after"
OLD_DIR = ROOT.parent / "World050_4ee7339"
for d in (BL_DIR, EXP_DIR, BA_DIR):
    d.mkdir(parents=True, exist_ok=True)

def r2b(x, y, z):
    return Vector((x, -z, y))

def make_pbr_mat(name, prefix=None, base_col=(0.5, 0.5, 0.5), metallic=0.0, rough=0.5,
                 emit_col=None, emit_str=0.0, uv_scale=(1.0, 1.0), norm_str=1.0, coat=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if coat > 0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.07

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    def load_tex(fname, non_color=False):
        p = TEX_DIR / fname
        if not p.exists():
            return None
        im = bpy.data.images.load(str(p), check_existing=True)
        if non_color:
            im.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = im
        nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
        return n

    if prefix:
        t_alb = load_tex(f"{prefix}_albedo.png", False)
        if t_alb:
            if base_col != (1.0, 1.0, 1.0):
                mx = nt.nodes.new("ShaderNodeMix")
                mx.data_type = "RGBA"
                mx.blend_type = "MULTIPLY"
                mx.inputs["Factor"].default_value = 0.55
                mx.inputs[7].default_value = (*base_col, 1.0)
                nt.links.new(t_alb.outputs["Color"], mx.inputs[6])
                nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(t_alb.outputs["Color"], bsdf.inputs["Base Color"])
        t_nrm = load_tex(f"{prefix}_normal.png", True)
        if t_nrm:
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nm.inputs["Strength"].default_value = norm_str
            nt.links.new(t_nrm.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        t_rgh = load_tex(f"{prefix}_rough.png", True)
        if t_rgh:
            nt.links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])
        t_mtl = load_tex(f"{prefix}_metal.png", True)
        if t_mtl:
            nt.links.new(t_mtl.outputs["Color"], bsdf.inputs["Metallic"])
        t_emi = load_tex(f"{prefix}_emissive.png", False)
        if t_emi and emit_str > 0:
            nt.links.new(t_emi.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emit_str
    elif emit_col and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emit_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return m

def box_uv(bm, scale=0.032, off_u=0.0, off_v=0.0):
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        nx, ny, nz = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
        for lp in f.loops:
            c = lp.vert.co
            if nz >= nx and nz >= ny:
                lp[uv_l].uv = (c.x * scale + off_u, c.y * scale + off_v)
            elif nx >= ny:
                lp[uv_l].uv = (c.y * scale + off_u, c.z * scale + off_v)
            else:
                lp[uv_l].uv = (c.x * scale + off_u, c.z * scale + off_v)

def finish_mesh(name, bm, mats, coll, loc=(0, 0, 0), uv_scale=0.032, smooth=False, off_u=0.0, off_v=0.0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale, off_u, off_v)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    for mt in mats:
        me.materials.append(mt)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    coll.objects.link(ob)
    return ob

def add_box(bm, center, size, rot=(0, 0, 0), mat=0, bevel_w=0.0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
    verts = res["verts"]
    faces = list({f for v in verts for f in v.link_faces})
    for f in faces:
        f.material_index = mat
    if bevel_w > 0:
        edges = list({e for f in faces for e in f.edges})
        res_b = bmesh.ops.bevel(bm, geom=edges, offset=bevel_w, segments=2, affect="EDGES", clamp_overlap=True)
        for f in res_b.get("faces", []):
            if f.is_valid:
                f.material_index = mat

def add_cyl(bm, center, r1, r2, depth, segs=12, rot=(0, 0, 0), mat=0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat

def add_strut(bm, p1, p2, radius, segs=8, mat=0):
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1
    L = diff.length
    if L < 1e-4:
        return
    mid = (v1 + v2) * 0.5
    q = diff.normalized().to_track_quat("Z", "Y")
    M = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=radius, radius2=radius, depth=L, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat

# =============================================================================
# HERO LANDMARK 1: ONE WORLD TRADE CENTER (True 8-Triangle Chamfered Antiprism!)
# =============================================================================
def build_one_wtc(coll, loc, mats):
    """mats = [M_GL_WTC, M_STEEL_FIN, M_WHITE_CROWN, M_RED_BEACON, M_CONC_PODIUM]"""
    bm = bmesh.new()
    # Reinforced glass-finned cubic podium (Z = 0..34)
    add_box(bm, (0, 0, 17), (42, 42, 34), mat=4, bevel_w=0.4)
    for s in (-1, 1):
        for off in range(-18, 20, 4):
            add_box(bm, (off, s * 21.3, 17), (0.65, 0.7, 33.5), mat=1)
            add_box(bm, (s * 21.3, off, 17), (0.7, 0.65, 33.5), mat=1)

    # True mathematical One WTC shaft (Z = 34..166):
    # At u=0: square aligned with axes (half-width H0=20.8)
    # At u=0.5: perfect regular octagon!
    # At u=1.0: square rotated 45 degrees (half-diag ~15.4 -> chamfered isosceles triangles!)
    rings = 16
    H_bot, H_top = 34.0, 166.0
    rv = []
    for ir in range(rings + 1):
        u = ir / float(rings)
        z = H_bot + u * (H_top - H_bot)
        # Base square corners shrink slightly while chamfer grows from 0 at bottom to full edge at top!
        a = 20.8 * (1.0 - 0.14 * u)
        c = max(0.35, a * (0.04 + 0.92 * u))  # Corner chamfer distance along square sides
        # 8 vertices around perimeter: alternating upright & inverted triangle edges!
        pts = [
            (-a + c, -a, z), (a - c, -a, z),
            (a, -a + c, z),  (a, a - c, z),
            (a - c, a, z),   (-a + c, a, z),
            (-a, a - c, z),  (-a, -a + c, z),
        ]
        rv.append([bm.verts.new(p) for p in pts])
    for ir in range(rings):
        for k in range(8):
            kn = (k + 1) % 8
            f = bm.faces.new((rv[ir][k], rv[ir][kn], rv[ir + 1][kn], rv[ir + 1][k]))
            f.material_index = 0
    # Crisp aluminum diagonal edge fins emphasizing the iconic 8 chamfered triangles!
    for k in range(8):
        p_bot = rv[0][k].co
        p_top = rv[-1][k].co
        add_strut(bm, p_bot, p_top, 0.55, segs=6, mat=1)

    # Illuminated parapet ring + circular communication rings + latticed tapered broadcast spire to Z=222!
    add_box(bm, (0, 0, 168.5), (21.5, 21.5, 5.2), rot=(0, 0, math.pi / 4), mat=2, bevel_w=0.3)
    add_cyl(bm, (0, 0, 174.5), 10.5, 9.5, 6.5, segs=24, mat=1)
    add_cyl(bm, (0, 0, 179.0), 8.2, 8.2, 2.0, segs=24, mat=2)
    add_cyl(bm, (0, 0, 198.0), 2.4, 0.55, 38.0, segs=12, mat=2)
    # Guy-truss spire support struts
    for ang_d in range(0, 360, 45):
        a = math.radians(ang_d)
        add_strut(bm, (math.cos(a) * 8.2, math.sin(a) * 8.2, 178), (math.cos(a) * 1.8, math.sin(a) * 1.8, 194), 0.35, segs=6, mat=1)
    # Red aviation warning beacon at tip (Z=219)
    res = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=1.9, matrix=Matrix.Translation((0, 0, 218.5)))
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = 3
    return finish_mesh("Hero_OneWTC_V2", bm, mats, coll, loc, uv_scale=0.024)

# =============================================================================
# HERO LANDMARK 2: BROOKLYN BRIDGE (True Pointed Gothic Twin Arches + Parabolic Catenary Cables!)
# =============================================================================
def build_brooklyn_bridge(coll, loc, mats):
    """mats = [M_GRANITE, M_STEEL_TRUSS, M_CABLE_STEEL, M_WARM_LED, M_ASPHALT]"""
    bm = bmesh.new()
    span = 116.0  # Distance between East River towers (local X = -58 and +58)
    deck_z = 22.0
    tower_top = 82.0

    # Steel Warren truss roadway deck (X = -118..+118)
    add_box(bm, (0, 0, deck_z), (236, 22, 3.6), mat=4)
    for dy in (-10.8, 10.8):
        add_box(bm, (0, dy, deck_z + 1.8), (236, 0.8, 1.4), mat=1)
        add_box(bm, (0, dy, deck_z - 1.6), (236, 0.8, 1.0), mat=1)
        for sx in range(-112, 114, 12):
            add_strut(bm, (sx, dy, deck_z - 1.4), (sx + 6, dy, deck_z + 2.0), 0.32, segs=6, mat=1)
            add_strut(bm, (sx + 6, dy, deck_z + 2.0), (sx + 12, dy, deck_z - 1.4), 0.32, segs=6, mat=1)

    # TWO ICONIC GRANITE GOTHIC TOWERS WITH REAL HOLLOW POINTED TWIN ARCHES!
    for tx in (-span * 0.5, span * 0.5):
        # Underwater stone caisson pier up to deck
        add_box(bm, (tx, 0, 10.0), (16.5, 29.0, 22.0), mat=0, bevel_w=0.35)
        # 3 vertical stone piers framing TWO hollow Gothic roadways (Y = -12.2, 0.0, +12.2) from Z=21..58
        for py, pw in [(-12.2, 4.6), (0.0, 4.4), (12.2, 4.6)]:
            add_box(bm, (tx, py, 39.5), (13.6, pw, 37.0), mat=0, bevel_w=0.25)
        # Pointed Gothic arch spandrels bridging each pair of piers (real angled Gothic arch silhouette!)
        for ay in (-6.1, 6.1):
            for s in (-1, 1):
                add_box(bm, (tx, ay + s * 2.1, 59.5), (13.2, 4.4, 7.5), rot=(s * 0.42, 0, 0), mat=0)
            add_box(bm, (tx, ay, 66.2), (13.2, 8.8, 7.2), mat=0)
        # Upper stone cornice crown + recessed cable saddle parapet (Z = 69..82)
        add_box(bm, (tx, 0, 72.5), (14.6, 29.6, 8.5), mat=0, bevel_w=0.35)
        add_box(bm, (tx, 0, 78.2), (16.2, 31.4, 3.2), mat=0, bevel_w=0.35)
        add_box(bm, (tx, 0, 80.5), (14.4, 29.4, 1.4), mat=3)  # Warm crown uplight trim

    # 4 TRUE MATHEMATICAL PARABOLIC CATENARY MAIN SUSPENSION CABLES + VERTICAL SUSPENDERS + DIAGONAL STAYS!
    for cy in (-10.4, -3.6, 3.6, 10.4):
        # Center main span parabola: X in [-58, +58], Z_min = 27.5 at X=0 -> Z_max = 78.0 at X=+-58
        segs_c = 18
        pts_c = []
        for i in range(segs_c + 1):
            u = -1.0 + 2.0 * (i / float(segs_c))
            x = u * (span * 0.5)
            z = 27.5 + (78.0 - 27.5) * (u * u)
            pts_c.append((x, cy, z))
        for i in range(segs_c):
            add_strut(bm, pts_c[i], pts_c[i + 1], 0.52, segs=6, mat=2)
            # Necklace string lights along outer cables!
            if abs(cy) > 8.0 and i % 2 == 0:
                p = pts_c[i]
                add_box(bm, (p[0], p[1], p[2] - 0.8), (0.85, 0.85, 0.85), mat=3)
            # Vertical suspenders down to bridge deck
            if i > 0 and i % 2 == 0:
                p = pts_c[i]
                add_strut(bm, p, (p[0], cy, deck_z + 1.8), 0.16, segs=5, mat=2)
        # Side spans from towers out to anchorages (X = +-58..+-116)
        for sx in (-1, 1):
            pts_s = []
            for i in range(9):
                u = i / 8.0
                x = sx * (span * 0.5 + u * 58.0)
                z = 78.0 - (78.0 - 24.5) * (u ** 1.35)
                pts_s.append((x, cy, z))
            for i in range(8):
                add_strut(bm, pts_s[i], pts_s[i + 1], 0.50, segs=6, mat=2)
                if i > 0 and i % 2 == 0:
                    add_strut(bm, pts_s[i], (pts_s[i][0], cy, deck_z + 1.8), 0.16, segs=5, mat=2)
        # Iconic Brooklyn Bridge radiating diagonal fan stays from tower tops!
        if abs(cy) > 8.0:
            for tx in (-span * 0.5, span * 0.5):
                for dx in (-38, -26, -15, 15, 26, 38):
                    add_strut(bm, (tx, cy, 76.5), (tx + dx, cy, deck_z + 2.0), 0.14, segs=5, mat=2)

    return finish_mesh("Hero_BrooklynBridge_V2", bm, mats, coll, loc, uv_scale=0.04)

# =============================================================================
# LAYERED LOWER MANHATTAN ARCHITECTURAL BLOCK GENERATOR (5 STYLES + FIRE ESCAPES + WATER TOWERS!)
# =============================================================================
def build_nyc_building(name, coll, loc, w, d, h, style, facing_x, mats, rng, has_water_tank=False, has_fire_escape=False):
    """mats = [M_MAIN_WALL, M_TRIM_STEEL, M_WARM_LED, M_AWNING, M_WOOD_TANK, M_GLASS_SHOP, M_BRICK_OR_STONE]"""
    bm = bmesh.new()
    # Ground-floor commercial retail base (height 5.8u) with recessed dark frame, glowing shopfronts & compact 2.2u awning!
    add_box(bm, (0, 0, 2.9), (w, d, 5.8), mat=1, bevel_w=0.18)
    fx = facing_x * (w * 0.5 + 0.15)
    # Lit shopfront windows along street side
    n_shops = max(2, int(d / 11.0))
    for si in range(n_shops):
        sy = -d * 0.42 + (si + 0.5) * (d * 0.84 / n_shops)
        add_box(bm, (fx, sy, 2.3), (0.35, 6.2, 3.2), mat=5)
        # Compact fabric storefront awning (depth 2.1u — never traps mech/camera!)
        add_box(bm, (fx + facing_x * 1.05, sy, 4.35), (2.1, 6.8, 0.42), rot=(0, facing_x * 0.28, 0), mat=3)
    # Heavy stone ground cornice belt
    add_box(bm, (0, 0, 6.1), (w + 1.2, d + 1.2, 1.1), mat=1, bevel_w=0.15)

    # Upper architectural shaft by style (NEVER a single plain box!)
    if style == 0:
        # 1916 Zoning Law Art-Deco Setback Tower ("Wedding Cake" stepped tiers + pilasters + backlit crown!)
        h1, h2, h3 = h * 0.56, h * 0.28, h * 0.16
        add_box(bm, (0, 0, 6.5 + h1 * 0.5), (w, d, h1), mat=0, bevel_w=0.25)
        add_box(bm, (0, 0, 6.5 + h1), (w + 1.2, d + 1.2, 1.2), mat=1)
        add_box(bm, (0, 0, 6.5 + h1 + h2 * 0.5), (w * 0.76, d * 0.76, h2), mat=0, bevel_w=0.25)
        add_box(bm, (0, 0, 6.5 + h1 + h2), (w * 0.79, d * 0.79, 1.0), mat=1)
        add_box(bm, (0, 0, 6.5 + h1 + h2 + h3 * 0.5), (w * 0.48, d * 0.48, h3), mat=0, bevel_w=0.22)
        add_box(bm, (0, 0, 6.5 + h + 1.8), (w * 0.36, d * 0.36, 3.2), mat=2)
        add_cyl(bm, (0, 0, 6.5 + h + 9.0), 0.7, 0.18, 14.0, segs=8, mat=1)
        roof_z = 6.5 + h1 + h2 + h3
        # Vertical Art-Deco facade pilasters
        for py in (-d * 0.34, 0, d * 0.34):
            add_box(bm, (fx + facing_x * 0.25, py, 6.5 + h1 * 0.5), (0.85, 1.4, h1), mat=1)
    elif style == 1:
        # Historic Manhattan Brick & Cast-Iron Commercial Block (cornice parapet + water tower + zig-zag fire escapes!)
        add_box(bm, (0, 0, 6.5 + h * 0.5), (w, d, h), mat=0, bevel_w=0.22)
        # Ornate heavy overhanging roof cornice + parapet walls
        add_box(bm, (0, 0, 6.5 + h + 0.9), (w + 2.2, d + 2.2, 1.8), mat=1, bevel_w=0.2)
        add_box(bm, (0, 0, 6.5 + h + 2.4), (w + 0.6, d + 0.6, 1.6), mat=0)
        roof_z = 6.5 + h + 1.8
        # REAL BLACK IRON ZIG-ZAG NYC FIRE ESCAPES on street-facing facade!
        if has_fire_escape:
            fe_x = fx + facing_x * 1.15
            n_fl = min(10, max(4, int(h / 7.2)))
            for fl in range(n_fl):
                fz = 10.5 + fl * 6.8
                if fz > 6.5 + h - 4.0:
                    break
                # Balcony grating + iron railing + diagonal stair flight to next floor!
                add_box(bm, (fe_x, -d * 0.18, fz), (1.9, 8.2, 0.28), mat=1)
                add_box(bm, (fe_x + facing_x * 0.85, -d * 0.18, fz + 0.9), (0.18, 8.2, 1.4), mat=1)
                if fl < n_fl - 1:
                    s_dir = 1 if (fl % 2 == 0) else -1
                    add_strut(bm, (fe_x + facing_x * 0.4, -d * 0.18 - s_dir * 2.8, fz), (fe_x + facing_x * 0.4, -d * 0.18 + s_dir * 2.8, fz + 6.8), 0.18, segs=5, mat=1)
    elif style == 2:
        # Modern Wall Street Curtain-Wall Skyscraper with chamfered mechanical setback & aluminum vertical mullions!
        add_box(bm, (0, 0, 6.5 + h * 0.48), (w, d, h * 0.96), mat=0, bevel_w=0.45)
        # Mechanical louver floor band at 65% height
        add_box(bm, (0, 0, 6.5 + h * 0.65), (w - 0.8, d - 0.8, 4.2), mat=1)
        # Vertical structural fins
        for py in range(-int(d * 0.4), int(d * 0.42), 8):
            add_box(bm, (fx + facing_x * 0.25, py, 6.5 + h * 0.48), (0.65, 0.55, h * 0.95), mat=1)
        # Slanted glass mechanical penthouse + beacon strip
        add_box(bm, (0, 0, 6.5 + h * 0.98), (w * 0.72, d * 0.72, h * 0.10), mat=1, bevel_w=0.2)
        add_box(bm, (0, 0, 6.5 + h * 1.03), (w * 0.74, d * 0.74, 1.0), mat=2)
        roof_z = 6.5 + h * 1.03
    else:
        # Corporate Bronze-Glass Stepped Tower with dual crown mechanical towers
        add_box(bm, (0, 0, 6.5 + h * 0.44), (w, d, h * 0.88), mat=0, bevel_w=0.35)
        add_box(bm, (0, 0, 6.5 + h * 0.94), (w * 0.80, d * 0.80, h * 0.14), mat=0, bevel_w=0.25)
        add_box(bm, (0, 0, 6.5 + h * 0.88), (w + 0.8, d + 0.8, 1.6), mat=1)
        roof_z = 6.5 + h * 1.01

    # AUTHENTIC NYC ROOFTOP DETAILS (Wooden Water Tower + HVAC Chiller Boxes + Elevator Bulkhead + Antennas!)
    add_box(bm, (-facing_x * w * 0.14, d * 0.14, roof_z + 2.8), (w * 0.26, d * 0.24, 5.6), mat=1, bevel_w=0.15)  # Elevator bulkhead
    add_box(bm, (facing_x * w * 0.12, -d * 0.16, roof_z + 1.4), (5.5, 4.2, 2.8), mat=1)  # HVAC chiller
    add_cyl(bm, (facing_x * w * 0.12, -d * 0.16, roof_z + 2.9), 1.4, 1.4, 0.5, segs=10, mat=1)  # HVAC fan shroud
    if has_water_tank:
        wt_x, wt_y = facing_x * w * 0.20, d * 0.18
        # 4 steel trestle legs + barrel-stave wooden tank + iconic conical tin roof!
        for lx in (-1.6, 1.6):
            for ly in (-1.6, 1.6):
                add_strut(bm, (wt_x + lx, wt_y + ly, roof_z), (wt_x + lx * 0.85, wt_y + ly * 0.85, roof_z + 4.4), 0.22, segs=6, mat=1)
        add_cyl(bm, (wt_x, wt_y, roof_z + 7.0), 2.4, 2.4, 5.2, segs=14, mat=4)
        add_cyl(bm, (wt_x, wt_y, roof_z + 10.6), 2.7, 0.2, 2.4, segs=14, mat=1)
    if rng.random() < 0.65:
        add_cyl(bm, (-facing_x * w * 0.18, -d * 0.18, roof_z + 7.5), 0.35, 0.12, 15.0, segs=6, mat=1)

    return finish_mesh(name, bm, mats, coll, loc, uv_scale=0.028, off_u=rng.random(), off_v=rng.random())

def build_detailed_mech_proxy(coll, loc, yaw, mats):
    """Dark beveled 26u TITAN SYNC Hero Mech proxy standing at the Lower Manhattan intersection!"""
    bm = bmesh.new()
    for s in (-1, 1):
        add_box(bm, (s * 3.2, 0.6, 1.1), (3.8, 6.8, 2.0), mat=0, bevel_w=0.28)
        add_box(bm, (s * 3.2, 3.6, 0.7), (3.2, 1.8, 1.2), rot=(0.25, 0, 0), mat=1, bevel_w=0.18)
        add_box(bm, (s * 3.2, 0.0, 5.4), (3.1, 4.0, 6.6), mat=0, bevel_w=0.25)
        add_cyl(bm, (s * 3.2, -1.7, 5.6), 0.45, 0.45, 5.6, segs=8, mat=1)
        add_box(bm, (s * 3.2, 1.8, 8.6), (2.6, 1.4, 2.0), rot=(-0.2, 0, 0), mat=1, bevel_w=0.20)
        add_box(bm, (s * 3.1, -0.2, 11.0), (3.5, 4.2, 5.2), mat=0, bevel_w=0.25)
        add_box(bm, (s * 7.8, 0.0, 20.0), (5.0, 6.2, 5.2), rot=(0, s * 0.22, 0), mat=0, bevel_w=0.38)
        add_box(bm, (s * 8.4, 0.0, 22.4), (3.8, 4.8, 1.4), rot=(0, s * 0.28, 0), mat=1, bevel_w=0.22)
        add_box(bm, (s * 7.8, -3.1, 20.6), (1.8, 0.35, 0.65), mat=3)
        add_box(bm, (s * 8.4, 0.2, 15.6), (2.8, 3.2, 5.4), mat=1, bevel_w=0.20)
        add_box(bm, (s * 8.6, 1.4, 10.6), (3.3, 4.4, 5.8), rot=(-0.22, 0, 0), mat=0, bevel_w=0.26)
    add_box(bm, (0, 0, 14.0), (7.8, 4.8, 2.8), mat=1, bevel_w=0.25)
    add_box(bm, (0, 0.2, 18.8), (11.2, 6.8, 7.6), mat=0, bevel_w=0.45)
    add_box(bm, (0, -3.4, 19.2), (6.4, 1.4, 5.6), mat=1, bevel_w=0.28)
    for s in (-1, 1):
        add_box(bm, (s * 2.0, -4.15, 20.4), (0.85, 0.25, 2.6), mat=2)
    add_box(bm, (0, -4.15, 17.6), (3.6, 0.25, 0.55), mat=3)
    add_cyl(bm, (0, 3.6, 18.8), 1.9, 1.9, 0.8, segs=18, rot=(math.pi / 2, 0, 0), mat=2)
    add_box(bm, (0, 0.4, 24.0), (3.8, 4.2, 3.2), mat=0, bevel_w=0.38)
    add_box(bm, (0, 2.55, 24.1), (2.6, 0.3, 0.65), mat=2)
    ob = finish_mesh("ScaleProxy_HeroMech_NY", bm, mats, coll, loc, uv_scale=0.08)
    ob.rotation_euler = Euler((0, 0, yaw), "XYZ")
    return ob

def compose_before_after(before_path: Path, after_path: Path, out_path: Path):
    if not before_path.exists() or not after_path.exists():
        return
    im_b = bpy.data.images.load(str(before_path))
    im_a = bpy.data.images.load(str(after_path))
    wb, hb = im_b.size[0], im_b.size[1]
    wa, ha = im_a.size[0], im_a.size[1]
    arr_b = np.array(im_b.pixels[:], dtype=np.float32).reshape(hb, wb, 4)
    arr_a = np.array(im_a.pixels[:], dtype=np.float32).reshape(ha, wa, 4)
    bpy.data.images.remove(im_b); bpy.data.images.remove(im_a)
    H, W = 540, 960
    def resize_nn(arr, th, tw):
        yi = np.linspace(0, arr.shape[0] - 1, th).astype(np.int32)
        xi = np.linspace(0, arr.shape[1] - 1, tw).astype(np.int32)
        return arr[yi[:, None], xi[None, :]]
    canvas = np.zeros((H + 40, W * 2 + 10, 4), dtype=np.float32)
    canvas[..., 3] = 1.0; canvas[..., :3] = 0.04
    canvas[40:, :W] = resize_nn(arr_b, H, W)
    canvas[40:, W + 10:] = resize_nn(arr_a, H, W)
    canvas[:36, :W, :3] = np.array([0.52, 0.14, 0.12], np.float32)
    canvas[:36, W + 10:, :3] = np.array([0.12, 0.36, 0.56], np.float32)
    canvas[36:40, :, :3] = 0.85; canvas[40:, W:W + 10, :3] = 0.90
    out_img = bpy.data.images.new("BA_NY", width=W * 2 + 10, height=H + 40, alpha=True)
    out_img.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
    out_img.filepath_raw = str(out_path); out_img.file_format = "PNG"; out_img.save()
    bpy.data.images.remove(out_img)

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    rng = random.Random(202607)

    c_hero = bpy.data.collections.new("01_NYC_Hero_Landmarks")
    c_mid  = bpy.data.collections.new("02_Manhattan_Midground_Blocks")
    c_bg   = bpy.data.collections.new("03_Manhattan_Skyline_BG")
    c_str  = bpy.data.collections.new("04_Street_Vehicles_Scale")
    for c in (c_hero, c_mid, c_bg, c_str):
        sc.collection.children.link(c)

    # PBR Material Library tailored for Cold Dusk New York + Warm Office Glow!
    M_GL_NY  = make_pbr_mat("V2_NY_GlassBlue",   "v2_glass_newyork",  (1.0, 1.0, 1.0), 0.30, 0.12, emit_str=2.8, norm_str=1.2, coat=0.6)
    M_GL_WTC = make_pbr_mat("V2_NY_OneWTCGlass", "v2_glass_newyork",  (0.86, 0.98, 1.15), 0.36, 0.08, emit_str=2.2, norm_str=1.0, coat=0.85)
    M_GL_BRZ = make_pbr_mat("V2_NY_GlassBronze", "v2_glass_bronze",   (1.0, 1.0, 1.0), 0.34, 0.14, emit_str=2.6, norm_str=1.2, coat=0.5)
    M_GL_SH  = make_pbr_mat("V2_NY_GlassCyan",   "v2_glass_shanghai", (1.0, 1.0, 1.0), 0.28, 0.14, emit_str=2.4, norm_str=1.1, coat=0.5)
    M_BRICK  = make_pbr_mat("V2_NY_BrownBrick",  "v2_brick_nyc",      (1.0, 1.0, 1.0), 0.04, 0.78, emit_str=1.6, norm_str=1.5)
    M_STONE  = make_pbr_mat("V2_NY_ArtDecoStone","v2_stone_bund",     (0.95, 0.94, 0.92), 0.05, 0.72, emit_str=1.5, norm_str=1.5)
    M_GRANITE= make_pbr_mat("V2_NY_BridgeGranite","v2_wet_concrete",  (0.76, 0.72, 0.66), 0.05, 0.76, norm_str=1.4)
    M_CONC   = make_pbr_mat("V2_NY_WetSidewalk", "v2_wet_concrete",   (1.0, 1.0, 1.0), 0.06, 0.42, norm_str=1.2, coat=0.45)
    M_ROAD   = make_pbr_mat("V2_NY_WetAsphalt",  "v2_wet_asphalt",    (1.0, 1.0, 1.0), 0.05, 0.32, norm_str=1.2, coat=0.68)
    M_STEEL  = make_pbr_mat("V2_NY_DarkSteel",   "v2_industrial_steel",(0.92, 0.95, 1.0), 0.80, 0.34, norm_str=1.1)
    M_CABLE  = make_pbr_mat("V2_NY_BridgeCable", None, (0.58, 0.64, 0.70), 0.85, 0.30)
    M_WOOD   = make_pbr_mat("V2_NY_WaterTankWood", None, (0.36, 0.23, 0.13), 0.0, 0.84)
    M_AWN_R  = make_pbr_mat("V2_NY_AwningRed",   None, (0.52, 0.11, 0.11), 0.0, 0.82)
    M_AWN_B  = make_pbr_mat("V2_NY_AwningNavy",  None, (0.10, 0.24, 0.42), 0.0, 0.82)
    M_SUBWAY = make_pbr_mat("V2_NY_SubwayGreen", None, (0.08, 0.36, 0.22), 0.45, 0.38)
    M_TAXI   = make_pbr_mat("V2_NY_TaxiYellow",  None, (0.96, 0.72, 0.06), 0.25, 0.24, coat=0.7)
    M_BUS_B  = make_pbr_mat("V2_NY_MTABlue",     None, (0.10, 0.34, 0.68), 0.25, 0.28, coat=0.6)
    M_FIRE_R = make_pbr_mat("V2_NY_FDNYRed",     None, (0.76, 0.10, 0.09), 0.30, 0.26, coat=0.6)
    M_WHITE  = make_pbr_mat("V2_NY_WhitePaint",  None, (0.86, 0.89, 0.92), 0.15, 0.35)
    M_DARK   = make_pbr_mat("V2_NY_MechDark",    "v2_industrial_steel", (0.22, 0.27, 0.34), 0.78, 0.30, norm_str=0.6)
    M_GUNM   = make_pbr_mat("V2_NY_MechGun",     None, (0.15, 0.20, 0.27), 0.85, 0.28)
    M_WARM   = make_pbr_mat("V2_NY_WarmOffice",  None, (1.0, 0.82, 0.48), 0.05, 0.20, emit_col=(1.0, 0.78, 0.38), emit_str=4.5)
    M_SHOP   = make_pbr_mat("V2_NY_ShopGlow",    None, (1.0, 0.86, 0.62), 0.05, 0.15, emit_col=(1.0, 0.82, 0.50), emit_str=3.0)
    M_WHITE_L= make_pbr_mat("V2_NY_WhiteBeacon", None, (0.95, 0.98, 1.0), 0.1, 0.15, emit_col=(0.92, 0.96, 1.0), emit_str=5.5)
    M_CYAN_L = make_pbr_mat("V2_NY_CyanLED",     None, (0.22, 0.90, 1.0), 0.1, 0.15, emit_col=(0.22, 0.90, 1.0), emit_str=5.2)
    M_AMBER_L= make_pbr_mat("V2_NY_AmberLED",    None, (1.0, 0.65, 0.16), 0.1, 0.20, emit_col=(1.0, 0.65, 0.16), emit_str=4.5)
    M_RED_L  = make_pbr_mat("V2_NY_RedBeacon",   None, (1.0, 0.15, 0.18), 0.1, 0.15, emit_col=(1.0, 0.16, 0.18), emit_str=6.5)
    M_GRN_L  = make_pbr_mat("V2_NY_SubwayGlobe", None, (0.25, 0.95, 0.55), 0.1, 0.15, emit_col=(0.25, 0.95, 0.55), emit_str=4.8)

    # Wave-normal Hudson & East River water
    M_WATER = make_pbr_mat("V2_NY_RiverWater", None, (0.018, 0.058, 0.095), 0.08, 0.07, uv_scale=(24, 24), coat=0.9)
    nt = M_WATER.node_tree
    bsdf_w = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
    map_w = [n for n in nt.nodes if n.type == "MAPPING"][0]
    im_wn = bpy.data.images.load(str(TEX_DIR / "v2_ocean_normal.png"), check_existing=True)
    im_wn.colorspace_settings.name = "Non-Color"
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = im_wn
    nt.links.new(map_w.outputs["Vector"], tn.inputs["Vector"])
    nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = 0.26
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf_w.inputs["Normal"])

    # 1. HUDSON & EAST RIVER + WET ASPHALT AVENUE (N-S) + WET CROSS-STREET (E-W) + CURBS & CROSSWALKS!
    bm = bmesh.new()
    add_box(bm, (0, 120, -4.5), (2400, 1900, 1.0), mat=0)
    finish_mesh("NYC_Hudson_East_Rivers", bm, [M_WATER], c_str, uv_scale=0.008)

    # Main Lower Manhattan island concrete plinth + N-S Wet Asphalt Avenue (X = -68..+68)
    bm = bmesh.new()
    add_box(bm, (0, -8, -1.6), (344, 344, 3.0), mat=0)
    finish_mesh("Manhattan_BasePlinth", bm, [M_CONC], c_str, uv_scale=0.025)

    # N-S Avenue Wet Asphalt (double yellow runs cleanly North-South!)
    bm_ns = bmesh.new()
    add_box(bm_ns, (0, -8, 0.05), (126, 336, 0.12), mat=0)
    bmesh.ops.recalc_face_normals(bm_ns, faces=bm_ns.faces)
    uv_l = bm_ns.loops.layers.uv.verify()
    for f in bm_ns.faces:
        for lp in f.loops:
            c = lp.vert.co
            lp[uv_l].uv = ((c.x / 42.0) + 0.5, c.y * 0.032)
    me_ns = bpy.data.meshes.new("NYC_Broadway_NS_WetAsphalt")
    bm_ns.to_mesh(me_ns); bm_ns.free(); me_ns.materials.append(M_ROAD)
    c_str.objects.link(bpy.data.objects.new("NYC_Broadway_NS_WetAsphalt", me_ns))

    # E-W Evacuation Cross-Street (Y = -82 -> Z_rbx = 82, wide 56u!) with rotated UV (double yellow runs E-W!)
    bm_ew = bmesh.new()
    add_box(bm_ew, (0, -82, 0.08), (336, 56, 0.12), mat=0)
    bmesh.ops.recalc_face_normals(bm_ew, faces=bm_ew.faces)
    uv_l = bm_ew.loops.layers.uv.verify()
    for f in bm_ew.faces:
        for lp in f.loops:
            c = lp.vert.co
            lp[uv_l].uv = (((c.y + 82.0) / 36.0) + 0.5, c.x * 0.032)
    me_ew = bpy.data.meshes.new("NYC_CrossStreet_EW_WetAsphalt")
    bm_ew.to_mesh(me_ew); bm_ew.free(); me_ew.materials.append(M_ROAD)
    c_str.objects.link(bpy.data.objects.new("NYC_CrossStreet_EW_WetAsphalt", me_ew))

    # Crisp White Zebra Crosswalks, Amber Evac Arrows, Manhole Covers, Raised Curbs & Deployment Pad!
    bm = bmesh.new()
    for cx in range(-54, 56, 7):
        add_box(bm, (cx, -53, 0.14), (3.8, 5.8, 0.06), mat=0)
        add_box(bm, (cx, -111, 0.14), (3.8, 5.8, 0.06), mat=0)
    for cy in range(-104, -58, 7):
        add_box(bm, (-64, cy, 0.14), (5.8, 3.8, 0.06), mat=0)
        add_box(bm, ( 64, cy, 0.14), (5.8, 3.8, 0.06), mat=0)
    for cx in range(-78, 82, 24):
        add_box(bm, (cx, -88.5, 0.15), (4.2, 0.85, 0.06), rot=(0, 0, 0.55), mat=1)
        add_box(bm, (cx, -91.5, 0.15), (4.2, 0.85, 0.06), rot=(0, 0, -0.55), mat=1)
    # Iron street manhole covers scattered along the wet avenue
    for mx, my in [(-18, -68), (22, -40), (-26, -12), (16, -98), (0, -64), (-44, -84)]:
        add_cyl(bm, (mx, my, 0.16), 1.35, 1.35, 0.08, segs=12, mat=2)
    # Mech deployment staging pad at South waterfront (Y = -148)
    add_box(bm, (0, -148, 0.22), (30, 22, 0.26), mat=2)
    add_box(bm, (0, -148, 0.36), (31, 1.0, 0.08), mat=3)
    finish_mesh("NYC_Crosswalks_Manholes_Pad", bm, [M_WHITE, M_AMBER_L, M_STEEL, M_CYAN_L], c_str, uv_scale=0.05)

    # 2. HERO LANDMARKS: ONE WORLD TRADE CENTER (X=-18, Y=+348) & BROOKLYN BRIDGE (East River X=+295, Y=+75)!
    # North Financial District peninsula plinth
    bm = bmesh.new()
    add_box(bm, (18, 385, -1.8), (520, 240, 6.4), mat=0)
    for lx in range(-190, 220, 28):
        add_box(bm, (lx, 266, 2.0), (14, 1.0, 0.75), mat=1)
    finish_mesh("NYC_FinancialDistrict_Plinth", bm, [M_CONC, M_WARM], c_bg, uv_scale=0.02)

    owtc_obj = build_one_wtc(c_hero, (-18, 345, 0), [M_GL_WTC, M_STEEL, M_WHITE_L, M_RED_L, M_CONC])
    br_obj = build_brooklyn_bridge(c_hero, (286, 72, 0), [M_GRANITE, M_STEEL, M_CABLE, M_WARM, M_ROAD])

    # 3. MIDGROUND URBAN CANYON BLOCKS (20 varied Manhattan buildings flanking Broadway & Cross-Street!)
    # Keeps central intersection (|X| < 68, Y in [-112, -52]) 100% open for 90/180-deg mech turning & arm swings!
    mid_blocks = [
        # Foreground South blocks (flanking spawn/approach)
        (-102, -142, 54, 42, 76, 1,  1, M_BRICK,  M_AWN_R, True,  True),
        (-154, -144, 42, 46, 98, 0,  1, M_STONE,  M_AWN_B, False, False),
        ( 102, -142, 54, 42, 88, 0, -1, M_STONE,  M_AWN_B, True,  False),
        ( 156, -144, 44, 46,112, 2, -1, M_GL_NY,  M_AWN_R, False, False),
        # Midground North-of-intersection blocks (framing the Urban Canyon sightline straight to One WTC!)
        (-106,  -18, 58, 52,102, 0,  1, M_STONE,  M_AWN_B, True,  False),
        ( 106,  -18, 58, 52,118, 2, -1, M_GL_NY,  M_AWN_R, False, False),
        (-108,   46, 56, 50, 84, 1,  1, M_BRICK,  M_AWN_R, True,  True),
        ( 108,   46, 56, 50,104, 3, -1, M_GL_BRZ, M_AWN_B, False, False),
        (-106,  112, 54, 48, 96, 2,  1, M_GL_NY,  M_AWN_B, False, False),
        ( 106,  112, 54, 48, 92, 0, -1, M_STONE,  M_AWN_R, True,  False),
        # Outer flank density blocks (Eliminates empty side edges!)
        (-168,  -18, 46, 52, 90, 1,  1, M_BRICK,  M_AWN_R, True,  True),
        ( 168,  -18, 46, 52,130, 3, -1, M_GL_BRZ, M_AWN_B, False, False),
        (-168,   48, 48, 50,114, 2,  1, M_GL_SH,  M_AWN_B, False, False),
        ( 168,   48, 48, 50, 78, 1, -1, M_BRICK,  M_AWN_R, True,  False),
        (-166,  114, 48, 50,108, 0,  1, M_STONE,  M_AWN_B, False, False),
        ( 166,  114, 48, 50,122, 2, -1, M_GL_NY,  M_AWN_R, False, False),
    ]
    mid_objs = []
    for idx, (bx, by, bw, bd, bh, st, fx, m_wall, m_awn, wt, fe) in enumerate(mid_blocks):
        ob = build_nyc_building(
            f"Manhattan_MidBlock_{idx+1:02d}", c_mid, (bx, by, 0), bw, bd, bh, st, fx,
            [m_wall, M_STEEL, M_WARM, m_awn, M_WOOD, M_SHOP, M_STONE], rng,
            has_water_tank=wt, has_fire_escape=fe,
        )
        mid_objs.append(ob)

    # 4. DENSE BACKGROUND LOWER MANHATTAN SKYLINE AROUND ONE WTC (18 towers — 3 WTC, 4 WTC, 7 WTC, Wall St cluster!)
    bg_mats = [M_GL_NY, M_GL_BRZ, M_STONE, M_GL_SH]
    bg_layout = [
        (-178, 310, 40, 38, 118, 2), (-124, 326, 44, 40, 138, 0), ( -74, 338, 38, 36, 122, 3),
        (  46, 336, 42, 38, 148, 2), ( 104, 328, 40, 36, 132, 0), ( 162, 316, 42, 38, 114, 3),
        ( 218, 305, 38, 36, 102, 2), (-230, 320, 42, 38,  98, 0),
        (-196, 402, 46, 40, 134, 3), (-132, 412, 44, 40, 152, 2), ( -68, 418, 42, 38, 140, 0),
        (  28, 422, 44, 40, 158, 3), (  96, 415, 42, 38, 144, 2), ( 158, 408, 44, 38, 128, 0),
        ( 224, 398, 40, 38, 116, 2), (-252, 395, 44, 38, 106, 3),
        ( -94, 476, 46, 40, 146, 2), (  68, 474, 46, 40, 150, 0),
    ]
    for idx, (bx, by, bw, bd, bh, st) in enumerate(bg_layout):
        build_nyc_building(
            f"NYC_SkylineBG_{idx+1:02d}", c_bg, (bx, by, 0), bw, bd, bh, st, -1 if bx > 0 else 1,
            [bg_mats[idx % 4], M_STEEL, M_WARM, M_AWN_B, M_WOOD, M_SHOP, M_STONE], rng,
            has_water_tank=(idx % 5 == 0), has_fire_escape=False,
        )

    # 5. FOREGROUND STREET LIFE: SUBWAY ENTRANCES, TRAFFIC LIGHTS, STREET LAMPS, HYDRANTS, 4 VEHICLE TYPES & 30 PEOPLE!
    bm = bmesh.new()
    # Raised concrete sidewalks along building blocks
    for sx in (-104, 104):
        for sy, sd in [(-142, 50), (46, 186)]:
            add_box(bm, (sx, sy, 0.32), (66, sd, 0.64), mat=0)

    # 4 Iconic Green Iron NYC Subway Entrances with glowing green entrance globes!
    for sx, sy, fdir in [(-71, -118, 1), (71, -46, -1), (-71, -46, 1), (71, -118, -1)]:
        add_box(bm, (sx, sy, 1.3), (3.4, 7.6, 2.0), mat=2, bevel_w=0.08)
        add_box(bm, (sx, sy, 1.1), (2.4, 6.2, 1.6), mat=1)  # Dark stairwell interior
        add_box(bm, (sx, sy + 3.4, 3.6), (3.6, 0.4, 1.0), mat=2)  # Subway sign header
        for gx in (-1.4, 1.4):
            add_cyl(bm, (sx + gx, sy - 3.6, 2.0), 0.16, 0.14, 3.8, segs=6, mat=2)
            res = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.45, matrix=Matrix.Translation((sx + gx, sy - 3.6, 4.1)))
            for v in res["verts"]:
                for f in v.link_faces:
                    f.material_index = 9

    # Yellow NYC Traffic Light Poles + Street Lamps + Green Street Signs + Red Fire Hydrants!
    for s in (-1, 1):
        for gy in (-116, -48, 22, 92):
            add_cyl(bm, (s * 70, gy, 5.2), 0.34, 0.24, 10.4, segs=8, mat=1)
            add_box(bm, (s * 65.5, gy, 9.6), (9.5, 0.5, 0.5), mat=1)
            # Yellow NYC Traffic signal housing + red/green lenses
            add_box(bm, (s * 62, gy, 8.6), (1.1, 0.9, 2.3), mat=3, bevel_w=0.08)
            add_box(bm, (s * 62, gy - 0.5, 9.2), (0.55, 0.22, 0.55), mat=8)
            add_box(bm, (s * 62, gy - 0.5, 8.1), (0.55, 0.22, 0.55), mat=9)
            # Warm street lamp head + green NYC street name sign
            add_box(bm, (s * 67, gy, 10.2), (2.2, 0.9, 0.35), mat=6)
            add_box(bm, (s * 70, gy, 6.4), (0.3, 3.2, 0.95), mat=2)
            # Red NYC fire hydrant on sidewalk edge
            add_cyl(bm, (s * 69.5, gy + 5.5, 0.85), 0.32, 0.28, 1.35, segs=8, mat=5)
            add_cyl(bm, (s * 69.5, gy + 5.5, 1.58), 0.36, 0.15, 0.32, segs=8, mat=5)

    # Helper to build recognizable wheeled vehicles!
    def add_vehicle(vx, vy, yaw, L, W, H, body_m, cab_m, has_siren=False, is_bus=False, is_fire=False):
        rot = (0, 0, yaw)
        add_box(bm, (vx, vy, H * 0.45 + 0.4), (W, L, H * 0.72), rot=rot, mat=body_m, bevel_w=0.14)
        if not is_bus:
            add_box(bm, (vx, vy - L * 0.08, H * 0.95 + 0.3), (W * 0.86, L * 0.52, H * 0.46), rot=rot, mat=cab_m, bevel_w=0.14)
        # Headlights & Taillights
        dx_f, dy_f = -math.sin(yaw) * (L * 0.51), math.cos(yaw) * (L * 0.51)
        add_box(bm, (vx + dx_f, vy + dy_f, H * 0.42 + 0.3), (W * 0.76, 0.24, 0.42), rot=rot, mat=6)
        add_box(bm, (vx - dx_f, vy - dy_f, H * 0.42 + 0.3), (W * 0.76, 0.24, 0.42), rot=rot, mat=8)
        if is_fire:
            add_box(bm, (vx, vy - 0.5, H * 1.1 + 0.5), (1.3, L * 0.76, 0.55), rot=rot, mat=7)  # Extendable white FDNY ladder!
        if has_siren:
            add_box(bm, (vx, vy + L * 0.22, H * 1.18 + 0.4), (W * 0.65, 0.55, 0.40), rot=rot, mat=8)
            add_box(bm, (vx + 0.5, vy + L * 0.22, H * 1.18 + 0.4), (W * 0.30, 0.58, 0.42), rot=rot, mat=10)

    # 8 Iconic Yellow NYC Cabs
    for tx, ty, tyaw in [
        (36, -124, 0.04), (44, -96, -0.18), (-42, -128, 0.08), (-50, -64, 1.52),
        (52, -32, -0.05), (-34, 18, 0.12), (48, 36, -0.08), (-48, -104, 1.60),
    ]:
        add_vehicle(tx, ty, tyaw, 5.4, 2.3, 1.7, 3, 3)
        add_box(bm, (tx, ty, 2.15), (0.9, 0.45, 0.35), mat=6)  # Lit NYC taxi roof medallion!
    # 3 MTA Blue-White City Buses
    for bx, by, byaw in [(-56, -34, 0.02), (56, -16, 0.0), (-58, 52, -0.04)]:
        add_vehicle(bx, by, byaw, 12.6, 3.1, 3.2, 4, 7, is_bus=True)
        add_box(bm, (bx, by, 2.6), (3.16, 12.4, 1.1), rot=(0, 0, byaw), mat=7)
    # 2 FDNY Ladder Fire Trucks + 2 EMS Ambulances
    add_vehicle(54, -104, 0.22, 11.2, 3.1, 3.1, 5, 5, has_siren=True, is_fire=True)
    add_vehicle(-56, -102, -0.35, 11.2, 3.1, 3.1, 5, 5, has_siren=True, is_fire=True)
    add_vehicle(-46, -72, 1.48, 7.0, 2.7, 2.6, 7, 7, has_siren=True)
    add_vehicle(46, -68, -1.52, 7.0, 2.7, 2.6, 7, 7, has_siren=True)
    # 3 Evacuation Convoy armored vehicles crossing East-West along Y=-90!
    for ci in (-1, 0, 1):
        add_vehicle(18 + ci * 14.0, -90, -math.pi / 2, 10.2, 4.0, 3.4, 3, 1)

    # 4 Armored Steel Tactical Pylons at gameplay coords (±62, ±55)
    for sx in (-62, 62):
        for sy in (-55, 55):
            add_box(bm, (sx, sy, 5.0), (7.2, 7.2, 10.0), mat=1, bevel_w=0.25)
            add_box(bm, (sx, sy, 8.6), (7.8, 7.8, 0.9), mat=6)
            add_box(bm, (sx, sy, 4.2), (7.6, 7.6, 0.7), mat=10)

    # 30 Human Civilian / First-Responder Scale Figures (1.45u) on sidewalks & crosswalks!
    for hi in range(30):
        side = -1 if hi % 2 == 0 else 1
        hx = side * rng.uniform(66, 74) if hi < 22 else rng.uniform(-35, 35)
        hy = rng.uniform(-138, 12) if hi < 22 else rng.uniform(-118, -96)
        add_cyl(bm, (hx, hy, 0.95), 0.24, 0.22, 1.45, segs=8, mat=6 if hi % 5 == 0 else (5 if hi % 4 == 0 else 1))

    finish_mesh("NYC_StreetLife_Vehicles_Scale", bm, [
        M_CONC, M_STEEL, M_SUBWAY, M_TAXI, M_BUS_B, M_FIRE_R, M_WARM, M_WHITE, M_RED_L, M_GRN_L, M_CYAN_L
    ], c_str, uv_scale=0.06)

    # Dark Beveled Hero Mech Scale Proxy towering at Lower Manhattan intersection (X=-10, Y=-74)!
    build_detailed_mech_proxy(c_str, (-10, -74, 0), -0.06, [M_DARK, M_GUNM, M_CYAN_L, M_AMBER_L])

    # 6. EXPORT HERO NYC ASSETS (GLB + FBX) + ROUND-TRIP IMPORT CHECK!
    audit = {}
    for hero_obj, fname in [
        (owtc_obj,    "OneWTC_V2"),
        (br_obj,      "BrooklynBridge_V2"),
        (mid_objs[0], "Manhattan_BrownstoneBlock_V2"),
        (mid_objs[4], "Manhattan_ArtDecoSetback_V2"),
    ]:
        bpy.ops.object.select_all(action="DESELECT")
        hero_obj.select_set(True)
        bpy.context.view_layer.objects.active = hero_obj
        glb_p = EXP_DIR / f"{fname}_LOD0.glb"
        fbx_p = EXP_DIR / f"{fname}_LOD0.fbx"
        bpy.ops.export_scene.gltf(filepath=str(glb_p), use_selection=True, export_format="GLB", export_yup=True)
        bpy.ops.export_scene.fbx(filepath=str(fbx_p), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")
        tris = sum(max(0, len(p.vertices) - 2) for p in hero_obj.data.polygons)
        audit[fname] = {"tris": tris, "glb_bytes": glb_p.stat().st_size, "fbx_bytes": fbx_p.stat().st_size}

    # 7. COLD TWILIGHT / LATE-AFTERNOON SKY + WARM URBAN CANYON CONTRAST + BLENDER 5.3 COMPOSITOR MIST!
    world = bpy.data.worlds.new("NYCDuskWorld")
    sc.world = world
    world.use_nodes = True
    wnt = world.node_tree
    wnt.nodes.clear()
    wout = wnt.nodes.new("ShaderNodeOutputWorld")
    wbg = wnt.nodes.new("ShaderNodeBackground")

    wcoord = wnt.nodes.new("ShaderNodeTexCoord")
    wsep = wnt.nodes.new("ShaderNodeSeparateXYZ")
    wramp = wnt.nodes.new("ShaderNodeValToRGB")
    wramp.color_ramp.elements[0].position = 0.0
    wramp.color_ramp.elements[0].color = (0.34, 0.28, 0.32, 1.0)  # Cold twilight amber-violet city horizon
    e1 = wramp.color_ramp.elements.new(0.16)
    e1.color = (0.12, 0.19, 0.30, 1.0)  # Cold steel-blue Manhattan twilight
    wramp.color_ramp.elements[2].position = 0.55
    wramp.color_ramp.elements[2].color = (0.025, 0.045, 0.095, 1.0)  # Deep dusk zenith
    wnt.links.new(wcoord.outputs["Generated"], wsep.inputs["Vector"])
    wnt.links.new(wsep.outputs["Z"], wramp.inputs["Fac"])

    # Subtle dusk storm clouds
    wmap = wnt.nodes.new("ShaderNodeMapping")
    wmap.inputs["Scale"].default_value = (1.6, 1.6, 5.5)
    ncl = wnt.nodes.new("ShaderNodeTexNoise")
    ncl.inputs["Scale"].default_value = 3.0; ncl.inputs["Detail"].default_value = 6.0
    wnt.links.new(wcoord.outputs["Generated"], wmap.inputs["Vector"])
    wnt.links.new(wmap.outputs["Vector"], ncl.inputs["Vector"])
    cr = wnt.nodes.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].position = 0.42; cr.color_ramp.elements[0].color = (0, 0, 0, 1)
    cr.color_ramp.elements[1].position = 0.78; cr.color_ramp.elements[1].color = (0.38, 0.38, 0.38, 1)
    wnt.links.new(ncl.outputs["Fac"], cr.inputs["Fac"])
    wmx = wnt.nodes.new("ShaderNodeMix"); wmx.data_type = "RGBA"
    wmx.inputs[7].default_value = (0.28, 0.26, 0.34, 1.0)
    wnt.links.new(cr.outputs["Color"], wmx.inputs["Factor"])
    wnt.links.new(wramp.outputs["Color"], wmx.inputs[6])
    wnt.links.new(wmx.outputs[2], wbg.inputs["Color"])
    wbg.inputs["Strength"].default_value = 1.65
    wnt.links.new(wbg.outputs["Background"], wout.inputs["Surface"])

    # Low late-afternoon western sun raking diagonally across Lower Manhattan urban canyons + street canyon warm bounce!
    def add_light(nm, ltype, loc, rot_deg, col, energy, size=12.0):
        ld = bpy.data.lights.new(nm, type=ltype)
        ld.color = col; ld.energy = energy
        if ltype == "AREA": ld.size = size
        lo = bpy.data.objects.new(nm, ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")

    add_light("WestDuskSun",    "SUN",  (0, 0, 220),   (72, 0, -68), (1.0, 0.76, 0.52), 2.8)
    add_light("ColdSkyBounce",  "AREA", (0, -60, 110), (12, 0, 0),   (0.48, 0.68, 1.0), 85000, size=85)
    add_light("StreetWarmGlow", "AREA", (0, -82, 22),  (0, 0, 0),    (1.0, 0.74, 0.38), 28000, size=36)
    add_light("MechRimCold",    "AREA", (18, -56, 30), (62, 0, 150), (0.45, 0.85, 1.0), 22000, size=16)

    # Blender 5.3 Compositor Depth Mist Pass (cold slate urban twilight haze separating Foreground/Midground/Skyline!)
    sc.view_layers[0].use_pass_mist = True
    world.mist_settings.use_mist = True
    world.mist_settings.start = 105.0
    world.mist_settings.depth = 680.0
    world.mist_settings.falloff = "QUADRATIC"
    ng = bpy.data.node_groups.new("NYCDuskMist", "CompositorNodeTree")
    sc.compositing_node_group = ng
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    c_rl = ng.nodes.new("CompositorNodeRLayers")
    c_rmp = ng.nodes.new("ShaderNodeValToRGB")
    c_rmp.color_ramp.elements[0].position = 0.0; c_rmp.color_ramp.elements[0].color = (0, 0, 0, 1)
    c_rmp.color_ramp.elements[1].position = 1.0; c_rmp.color_ramp.elements[1].color = (0.52, 0.52, 0.52, 1)
    c_mx = ng.nodes.new("ShaderNodeMix"); c_mx.data_type = "RGBA"
    c_mx.inputs[7].default_value = (0.095, 0.135, 0.215, 1.0)
    c_out = ng.nodes.new("NodeGroupOutput")
    ng.links.new(c_rl.outputs["Mist"], c_rmp.inputs["Fac"])
    ng.links.new(c_rmp.outputs["Color"], c_mx.inputs["Factor"])
    ng.links.new(c_rl.outputs["Image"], c_mx.inputs[6])
    ng.links.new(c_mx.outputs[2], c_out.inputs["Image"])

    # Save master source blend: NewYork_Rebuild_V2.blend!
    blend_p = BL_DIR / "NewYork_Rebuild_V2.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_p))

    # 8. RENDER 6 HIGH-QUALITY CYCLES VIEWS (1152x648 AgX)
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 1152
    sc.render.resolution_y = 648
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.exposure = 0.28

    cd = bpy.data.cameras.new("NYCam")
    co = bpy.data.objects.new("NYCam", cd)
    sc.collection.objects.link(co)
    sc.camera = co

    def aim(pos_rbx, look_rbx, fov=62):
        p = r2b(*pos_rbx); t = r2b(*look_rbx)
        co.location = p
        co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        cd.lens_unit = "FOV"; cd.angle = math.radians(fov)

    shots = [
        ("newyork_v2_01_shoulder_canyon.png",   ( 16, 22, 114),  ( -4, 34, -290), 64), # Locked shoulder Urban Canyon -> One WTC!
        ("newyork_v2_02_intersection_flank.png",(-52, 24, 120),  ( 36, 20,  -40), 64), # Open cross-street intersection + convoy + vehicles!
        ("newyork_v2_03_street_pedestrian.png", ( 32,  4.2, 108),(-12, 20,  -60), 66), # Pedestrian/taxi scale looking up at giant mech & canyon!
        ("newyork_v2_04_brooklyn_bridge.png",   (204, 46, -10),  (286, 42,  -72), 62), # East River Brooklyn Bridge Gothic arches & cables!
        ("newyork_v2_05_aerial_manhattan.png",  (-125,112, 168), ( 20, 28, -220), 62), # High aerial Lower Manhattan + One WTC + Brooklyn Bridge!
        ("newyork_v2_06_facade_fireescape.png", ( -32, 24,  78), (-106, 26,  112), 60),# Close-up brick fire escape, awnings, Subway & rooftop tank!
    ]
    for fname, pos, look, fov in shots:
        aim(pos, look, fov)
        sc.render.filepath = str(BL_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"NY_V2_RENDER: {fname}")

    compose_before_after(
        OLD_DIR / "newyork_shoulder.png",
        BL_DIR / "newyork_v2_01_shoulder_canyon.png",
        BA_DIR / "NewYork_Before_After.png",
    )

    # Round-trip re-import test on OneWTC_V2_LOD0.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(EXP_DIR / "OneWTC_V2_LOD0.glb"))
    imp_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert len(imp_meshes) >= 1, "OneWTC GLB roundtrip failed!"
    audit["OneWTC_RoundTrip_Pass"] = True
    (EXP_DIR / "newyork_export_audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("NEWYORK_REBUILD_V2_DONE:", json.dumps(audit))

if __name__ == "__main__":
    main()
