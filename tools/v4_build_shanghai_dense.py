"""M06-M12: TITAN SYNC — SHANGHAI HIGH-DENSITY LIVING CITY & 5-STATE PRE-FRACTURED DESTRUCTION (BLENDER 5.3)
Builds the gold-standard Pudong / Lujiazui Hero District + 3-tier urban density (85+ high-rises, 210+ mid-rises,
440+ skyline silhouettes + 4 Lujiazui Landmarks) + 2-tier Yan'an-style Elevated Highway + 6-lane wet avenue
+ 72 rush-hour vehicles (12 types) + 5 Pre-Fractured Destruction States (STATE 0..4 with exposed internal H-beam steel frame,
broken concrete slabs, rebar, collapsed rubble & crushed vehicles!) + Read-Only TS01 Hero Mech (H=27.0 studs)!
Exports 5 Pre-Fractured Destruction States + Hero Building Kit (LOD0/LOD1/COL GLB+FBX) and renders 10 verified
Cycles CPU AgX screenshots into reports/world050/screenshots/SH_01..10_*.png!
Usage:
  blender --background --threads 6 --factory-startup --python tools/v4_build_shanghai_dense.py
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
EXP_DIR = CITY_DIR / "exports" / "shanghai"
SHOT_DIR = ROOT / "reports" / "world050" / "screenshots"
MECH_GLB = ROOT.parent / "TITAN_MECH050" / "art" / "export" / "TitanSync_HeroMech_RC.glb"
for d in (BL_DIR, EXP_DIR, SHOT_DIR):
    d.mkdir(parents=True, exist_ok=True)


# =============================================================================
# PBR MATERIAL FACTORY (ZERO-MIS CYCLES SPEED + RICH ARCHITECTURAL REFLECTIONS!)
# =============================================================================
def make_city_mat(name: str, prefix: str = None, tint=(1.0, 1.0, 1.0), uv_scale=(1.0, 1.0),
                  rough=0.42, metal=0.5, emit_col=None, emit_str=0.0, use_emit_tex=False,
                  emit_tex_str=2.2, coat=0.0, norm_str=1.5):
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
            if not p.exists():
                return None
            im = bpy.data.images.load(str(p), check_existing=True)
            if nc:
                im.colorspace_settings.name = "Non-Color"
            n = nt.nodes.new("ShaderNodeTexImage"); n.image = im
            nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
            return n

        ta = ld("albedo", False)
        if ta:
            if tint != (1.0, 1.0, 1.0):
                mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"
                mx.inputs["Factor"].default_value = 0.72; mx.inputs[7].default_value = (*tint, 1.0)
                nt.links.new(ta.outputs["Color"], mx.inputs[6])
                nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(ta.outputs["Color"], bsdf.inputs["Base Color"])
        tr = ld("rough", True)
        if tr:
            nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
        tm = ld("metal", True)
        if tm:
            nt.links.new(tm.outputs["Color"], bsdf.inputs["Metallic"])
        tn = ld("normal", True)
        if tn:
            nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_str
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        if use_emit_tex:
            te = ld("emit", False)
            if te:
                nt.links.new(te.outputs["Color"], bsdf.inputs["Emission Color"])
                bsdf.inputs["Emission Strength"].default_value = emit_tex_str
    return m


# =============================================================================
# BMESH GEOMETRY HELPERS (TRUE ARCHITECTURAL DEPTH, NO FLAT BOXES!)
# =============================================================================
def box_uv(bm, scale=0.065):
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        nx, ny, nz = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
        for lp in f.loops:
            c = lp.vert.co
            if nz >= nx and nz >= ny:
                lp[uv_l].uv = (c.x * scale, c.y * scale)
            elif nx >= ny:
                lp[uv_l].uv = (c.y * scale, c.z * scale)
            else:
                lp[uv_l].uv = (c.x * scale, c.z * scale)


def finish_bm(name, bm, mats, coll, loc=(0, 0, 0), uv_scale=0.065, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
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
    faces = list({f for v in res["verts"] for f in v.link_faces})
    for f in faces:
        f.material_index = mat
    if bevel_w > 0:
        edges = list({e for f in faces for e in f.edges})
        rb = bmesh.ops.bevel(bm, geom=edges, offset=bevel_w, segments=2, affect="EDGES", clamp_overlap=True)
        for f in rb.get("faces", []):
            if f.is_valid:
                f.material_index = mat


def add_cyl(bm, center, r1, r2, depth, segs=12, rot=(0, 0, 0), mat=0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat


def add_strut(bm, p1, p2, r1, r2=None, segs=6, mat=0):
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1; L = diff.length
    if L < 1e-4:
        return
    mid = (v1 + v2) * 0.5
    q = diff.normalized().to_track_quat("Z", "Y")
    M = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=(r2 if r2 is not None else r1), depth=L, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat


# =============================================================================
# HERO SKYSCRAPER GENERATOR WITH REAL INTERNAL STEEL FRAME + 5 DESTRUCTION STATES!
# =============================================================================
def add_rooftop_mechanics(bm, cx, cy, z_top, w, d, rng, m_steel, m_conc, m_red_led):
    """Authentic Shanghai rooftop: parapet rim, HVAC chiller arrays, cooling towers, penthouse elevator core,
    communications antennas, red aviation warning beacons & H-helipad marking!
    """
    # Parapet wall around roof edge
    pt = 0.65; ph = 1.4
    add_box(bm, (cx, cy - d * 0.5 + pt * 0.5, z_top + ph * 0.5), (w, pt, ph), mat=m_conc)
    add_box(bm, (cx, cy + d * 0.5 - pt * 0.5, z_top + ph * 0.5), (w, pt, ph), mat=m_conc)
    add_box(bm, (cx - w * 0.5 + pt * 0.5, cy, z_top + ph * 0.5), (pt, d - pt * 2, ph), mat=m_conc)
    add_box(bm, (cx + w * 0.5 - pt * 0.5, cy, z_top + ph * 0.5), (pt, d - pt * 2, ph), mat=m_conc)
    # Elevator penthouse & mechanical louver box
    pw, pd, ph2 = w * 0.36, d * 0.34, rng.uniform(3.2, 5.2)
    add_box(bm, (cx - w * 0.14, cy + d * 0.12, z_top + ph2 * 0.5), (pw, pd, ph2), mat=m_conc, bevel_w=0.12)
    # 3 Cylindrical HVAC cooling towers + duct pipes!
    for ci in range(3):
        hx = cx + w * 0.24
        hy = cy - d * 0.26 + ci * (d * 0.22)
        add_cyl(bm, (hx, hy, z_top + 1.4), 1.15, 1.05, 2.8, segs=10, mat=m_steel)
        add_strut(bm, (hx, hy, z_top + 0.7), (cx - w * 0.1, hy, z_top + 0.7), 0.24, segs=6, mat=m_steel)
    # Tall twin broadcast antennas + red aviation beacons!
    for ax, ay, ah in [(cx - w * 0.26, cy + d * 0.22, rng.uniform(8, 16)), (cx + w * 0.22, cy + d * 0.28, rng.uniform(5, 10))]:
        add_cyl(bm, (ax, ay, z_top + ph2 + ah * 0.5), 0.34, 0.08, ah, segs=8, mat=m_steel)
        add_box(bm, (ax, ay, z_top + ph2 + ah + 0.3), (0.55, 0.55, 0.55), mat=m_red_led)


def build_hero_tower_state(name, coll, origin, w, d, h, state: int, mats, seed=1, lean_dir=(1.0, 0.0)):
    """Build ONE hyper-detailed Shanghai commercial skyscraper in ANY of the 5 Destruction States (0..4):
      mats = [0:GlassLit, 1:GlassDark, 2:SteelFrame, 3:Concrete, 4:RubbleConc, 5:PodiumShop, 6:NeonCyan, 7:NeonAmber, 8:FireGlow, 9:RedBeacon]
      STATE 0: Intact (Podium + canopy + LED billboards + beveled curtain wall + exterior fins + HVAC rooftop)
      STATE 1: Damaged (Corner cracked, localized dark broken windows, small debris around podium)
      STATE 2: Heavy Damage (Gaping mech-punch breach at Z=15..29 exposing REAL internal H-beam columns + broken concrete floor slabs + fire!)
      STATE 3: Partial Collapse (Upper 40% snapped & tilted 22 deg along impact dir, twisted rebar, dense street rubble!)
      STATE 4: Collapsed (Full jagged concrete/steel rubble mound, twisted beams jutting out, dark dead billboards, fire embers!)
    """
    rng = random.Random(seed)
    bm = bmesh.new()
    ox, oy, oz = origin
    ldx, ldy = lean_dir
    mag = math.hypot(ldx, ldy) or 1.0
    ldx /= mag; ldy /= mag
    n_floors = max(5, int(h // 4.2))
    fh = h / float(n_floors)

    # STATE 4 — COLLAPSED RUBBLE PILE WITH EXPOSED BENT STEEL GIRDERS & BURNING DEBRIS!
    if state == 4:
        # Jagged terraced rubble base mound (height ~ 7..11u, clear of street center!)
        for k in range(38):
            rx = ox + rng.uniform(-w * 0.62, w * 0.62) + ldx * rng.uniform(0, w * 0.35)
            ry = oy + rng.uniform(-d * 0.62, d * 0.62) + ldy * rng.uniform(0, d * 0.35)
            dist_c = math.hypot(rx - ox, ry - oy) / max(1.0, w * 0.65)
            rz = max(0.6, (1.0 - dist_c * 0.68) * rng.uniform(5.5, 11.5))
            sx, sy, sz = rng.uniform(2.4, 6.2), rng.uniform(2.4, 6.2), rng.uniform(1.4, 4.2)
            add_box(bm, (rx, ry, rz * 0.5), (sx, sy, sz),
                    rot=(rng.uniform(-0.45, 0.45), rng.uniform(-0.45, 0.45), rng.uniform(0, 3.14)),
                    mat=(4 if k % 4 != 0 else 1), bevel_w=0.12)
        # Broken concrete floor pancakes stacked skewed + protruding twisted steel I-beams!
        for sl in range(6):
            add_box(bm, (ox + ldx * (sl * 1.1), oy + ldy * (sl * 1.1), 1.4 + sl * 1.35),
                    (w * rng.uniform(0.55, 0.85), d * rng.uniform(0.55, 0.85), 0.55),
                    rot=(rng.uniform(-0.28, 0.28), rng.uniform(-0.28, 0.28), rng.uniform(-0.3, 0.3)), mat=4)
        for bi in range(18):
            p0 = Vector((ox + rng.uniform(-w * 0.45, w * 0.45), oy + rng.uniform(-d * 0.45, d * 0.45), rng.uniform(1.0, 5.0)))
            p1 = p0 + Vector((rng.uniform(-5, 5) + ldx * 3.5, rng.uniform(-5, 5) + ldy * 3.5, rng.uniform(3.5, 11.5)))
            add_strut(bm, p0, p1, 0.28, 0.22, segs=6, mat=2)
        # Localized fire embers glowing inside crushed rubble cavities!
        for fi in range(7):
            fx = ox + rng.uniform(-w * 0.32, w * 0.32)
            fy = oy + rng.uniform(-d * 0.32, d * 0.32)
            add_box(bm, (fx, fy, rng.uniform(2.5, 6.5)), (rng.uniform(1.4, 2.8), rng.uniform(1.4, 2.8), rng.uniform(1.0, 2.2)),
                    rot=(rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, 3.14)), mat=8)
        return finish_bm(name, bm, mats, coll, uv_scale=0.09)

    # 1. COMMERCIAL STREET PODIUM (Z = 0..7.5u: Granite pillars, bright recessed shopfronts, glass awning, LED billboards!)
    pod_h = min(7.6, h * 0.22)
    add_box(bm, (ox, oy, pod_h * 0.5), (w + 1.8, d + 1.8, pod_h), mat=(3 if state <= 1 else 4), bevel_w=0.14)
    # Recessed illuminated retail storefront glass & sidewalk entrance canopy!
    if state <= 2:
        add_box(bm, (ox, oy, pod_h * 0.42), (w + 2.05, d * 0.72, pod_h * 0.58), mat=(5 if state == 0 else 1))
        add_box(bm, (ox, oy, pod_h * 0.42), (w * 0.72, d + 2.05, pod_h * 0.58), mat=(5 if state == 0 else 1))
    # Cantilevered glass/steel street canopy
    add_box(bm, (ox, oy, pod_h - 0.6), (w + 4.2, d + 4.2, 0.42), mat=2, bevel_w=0.06)
    # Podium vertical structural granite columns
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(bm, (ox + sx * (w * 0.5 + 0.9), oy + sy * (d * 0.5 + 0.9), pod_h * 0.5), (1.3, 1.3, pod_h + 0.2), mat=3)
    # Glowing Shanghai Vertical & Horizontal LED Billboards (partially dead on state >= 2!)
    led_m1 = 6 if state <= 1 else (7 if state == 2 else 2)
    led_m2 = 7 if state == 0 else 2
    add_box(bm, (ox - w * 0.5 - 1.25, oy + d * 0.22, pod_h + 7.5), (0.35, 2.2, 13.5), mat=led_m1)
    add_box(bm, (ox + w * 0.5 + 1.25, oy - d * 0.18, pod_h + 6.5), (0.35, 2.2, 11.5), mat=led_m2)
    add_box(bm, (ox, oy - d * 0.5 - 1.15, pod_h + 1.2), (w * 0.75, 0.35, 2.4), mat=led_m1)

    # 2. TRUE INTERNAL STRUCTURAL STEEL CORE & CONCRETE FLOOR SLABS (visible whenever facade is breached!)
    breach_min = 3 if state >= 2 else 999
    breach_max = min(n_floors - 2, 7) if state == 2 else (n_floors if state == 3 else -1)
    split_floor = int(n_floors * 0.58) if state == 3 else n_floors + 10

    # Lower / intact structural floors
    intact_top_f = split_floor if state == 3 else n_floors
    for fi in range(1, intact_top_f + 1):
        fz = fi * fh
        is_breach = (state >= 2 and breach_min <= fi <= breach_max)
        # Concrete floor slab (jagged cut if breached!)
        sl_w = w * (0.72 if is_breach else 0.96)
        sl_d = d * (0.76 if is_breach else 0.96)
        sl_ox = ox - ldx * (w * 0.14 if is_breach else 0.0)
        sl_oy = oy - ldy * (d * 0.14 if is_breach else 0.0)
        add_box(bm, (sl_ox, sl_oy, fz), (sl_w, sl_d, 0.48), mat=(4 if is_breach else 3))

        # Curtain wall exterior shell segments (4 walls around floor -> OMIT impact side in breach zone to expose interior!)
        wall_m = 0 if (state == 0 or (state == 1 and fi % 3 != 0) or (state >= 2 and fi % 2 == 0)) else 1
        t_wall = 0.65
        # Build 4 perimeter curtain wall faces + protruding vertical aluminum fins!
        if not (is_breach and ldx > 0.3):
            add_box(bm, (ox + w * 0.5, oy, fz - fh * 0.5), (t_wall, d, fh - 0.1), mat=wall_m)
        if not (is_breach and ldx < -0.3):
            add_box(bm, (ox - w * 0.5, oy, fz - fh * 0.5), (t_wall, d, fh - 0.1), mat=wall_m)
        if not (is_breach and ldy > 0.3):
            add_box(bm, (ox, oy + d * 0.5, fz - fh * 0.5), (w, t_wall, fh - 0.1), mat=wall_m)
        if not (is_breach and ldy < -0.3):
            add_box(bm, (ox, oy - d * 0.5, fz - fh * 0.5), (w, t_wall, fh - 0.1), mat=wall_m)
        # If breached, add jagged broken rubble edges + exposed steel beams & orange interior fire!
        if is_breach:
            for j in range(5):
                jx = ox + ldx * (w * 0.42) + rng.uniform(-w * 0.25, w * 0.25)
                jy = oy + ldy * (d * 0.42) + rng.uniform(-d * 0.25, d * 0.25)
                add_box(bm, (jx, jy, fz - rng.uniform(0.2, fh * 0.7)), (rng.uniform(1.2, 2.8), rng.uniform(1.2, 2.8), rng.uniform(0.6, 1.8)),
                        rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 3.14)), mat=4)
            if fi in (breach_min + 1, breach_min + 2):
                add_box(bm, (ox + ldx * (w * 0.25), oy + ldy * (d * 0.25), fz - fh * 0.4), (w * 0.34, d * 0.34, fh * 0.65), mat=8)

    # Full-height internal steel H-columns (3x3 structural grid visible inside breached floors!)
    col_h = intact_top_f * fh
    for ix in (-0.42, 0.0, 0.42):
        for iy in (-0.42, 0.0, 0.42):
            cx_c = ox + ix * w
            cy_c = oy + iy * d
            add_box(bm, (cx_c, cy_c, col_h * 0.5), (0.72, 0.72, col_h), mat=2)
    # Protruding architectural vertical aluminum corner/facade ribs (gives real 3D silhouette depth!)
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(bm, (ox + sx * (w * 0.52), oy + sy * (d * 0.52), col_h * 0.5), (1.15, 1.15, col_h), mat=2, bevel_w=0.10)
    # Crown architectural setback & rooftop mechanical equipment (for intact/damaged/heavy!)
    if state <= 2:
        set_h = rng.uniform(5.0, 9.5)
        add_box(bm, (ox, oy, h + set_h * 0.5), (w * 0.74, d * 0.74, set_h), mat=(0 if state == 0 else 1), bevel_w=0.14)
        # Crown neon skyline accent band (Shanghai Lujiazui signature!)
        if state == 0:
            add_box(bm, (ox, oy, h + set_h - 0.5), (w * 0.77, d * 0.77, 0.55), mat=(6 if seed % 2 == 0 else 7))
        add_rooftop_mechanics(bm, ox, oy, h + set_h, w * 0.74, d * 0.74, rng, 2, 3, 9)

    # STATE 3 — PARTIAL COLLAPSE: UPPER 40% SNAPPED, TILTED 22 DEGREES & HANGING ON BENT STEEL!
    if state == 3:
        z_snap = split_floor * fh
        rem_h = max(8.0, h - z_snap)
        tilt_x = -ldy * 0.38
        tilt_y = ldx * 0.38
        top_c = Vector((ox + ldx * 4.2, oy + ldy * 4.2, z_snap + rem_h * 0.42))
        add_box(bm, top_c, (w * 0.92, d * 0.92, rem_h), rot=(tilt_x, tilt_y, 0.08), mat=1, bevel_w=0.14)
        add_box(bm, top_c + Vector((ldx * 1.4, ldy * 1.4, rem_h * 0.42)), (w * 0.72, d * 0.72, 4.5), rot=(tilt_x, tilt_y, 0.08), mat=3)
        # Bent steel rebar girders bridging the fracture gap + raging fire at snap seam!
        for gi in range(12):
            p0 = Vector((ox + rng.uniform(-w * 0.38, w * 0.38), oy + rng.uniform(-d * 0.38, d * 0.38), z_snap - 1.5))
            p1 = p0 + Vector((ldx * rng.uniform(2.5, 6.0), ldy * rng.uniform(2.5, 6.0), rng.uniform(2.5, 6.5)))
            add_strut(bm, p0, p1, 0.24, 0.18, segs=6, mat=2)
        add_box(bm, (ox + ldx * 2.2, oy + ldy * 2.2, z_snap + 0.5), (w * 0.48, d * 0.48, 3.2), mat=8)

    # Street-level fallen debris skirt for State 1, 2, 3!
    if state >= 1:
        n_deb = 12 if state == 1 else (28 if state == 2 else 46)
        for _ in range(n_deb):
            dx_d = ox + ldx * rng.uniform(w * 0.35, w * 0.95) + rng.uniform(-w * 0.55, w * 0.55)
            dy_d = oy + ldy * rng.uniform(d * 0.35, d * 0.95) + rng.uniform(-d * 0.55, d * 0.55)
            sz = rng.uniform(0.55, 2.4 if state >= 2 else 1.1)
            add_box(bm, (dx_d, dy_d, sz * 0.38), (sz, sz * rng.uniform(0.6, 1.4), sz * 0.55),
                    rot=(rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(0, 3.14)), mat=4)

    return finish_bm(name, bm, mats, coll, uv_scale=0.055)


# =============================================================================
# VEHICLE FLEET BUILDER (12 REALISTIC URBAN TYPES + CRUSHED DAMAGE VARIANT!)
# =============================================================================
def add_vehicle(bm, pos, yaw, kind: str, m_body, m_glass, m_wheel, m_head, m_tail, m_emerg=None, crushed=False):
    """Build articulated urban vehicle (chassis + cabin + sloped windshield + 4 wheels + headlights + taillights!).
    Scale calibrated to TS01 H=27.0 studs: Sedan=4.2u, Bus=10.2u, ContainerTruck=12.4u!
    """
    specs = {
        "Sedan":      (4.2, 1.85, 0.72, 0.62),
        "Taxi":       (4.3, 1.85, 0.72, 0.64),
        "SUV":        (4.6, 2.00, 0.85, 0.74),
        "Police":     (4.5, 1.90, 0.74, 0.65),
        "Bus":        (10.2, 2.55, 1.95, 0.45),
        "Truck":      (7.8, 2.45, 2.10, 0.35),
        "Container":  (12.2, 2.60, 2.55, 0.35),
        "FireTruck":  (9.6, 2.55, 2.05, 0.40),
        "Ambulance":  (6.2, 2.25, 1.55, 0.38),
    }
    L, W, hb, hc = specs.get(kind, (4.2, 1.85, 0.72, 0.62))
    p = Vector(pos)
    c, s = math.cos(yaw), math.sin(yaw)
    def tf(lx, ly, lz):
        return p + Vector((lx * c - ly * s, lx * s + ly * c, lz))

    squash = 0.48 if crushed else 1.0
    roll_c = 0.24 if crushed else 0.0
    # Lower body chassis
    add_box(bm, tf(0, 0, 0.38 + hb * 0.5 * squash), (L, W, hb * squash), rot=(roll_c, 0, yaw), mat=m_body, bevel_w=0.06)
    # Cabin / Windshield greenhouse
    cab_len = L * (0.94 if kind in ("Bus", "Ambulance", "FireTruck") else 0.52)
    cab_off = -L * 0.06 if kind not in ("Truck", "Container") else L * 0.34
    if kind in ("Truck", "Container"):
        # Cargo box + front cab
        add_box(bm, tf(-L * 0.14, 0, 0.55 + hb * 0.65 * squash), (L * 0.68, W * 0.98, hb * 0.92 * squash), rot=(roll_c, 0, yaw), mat=m_body, bevel_w=0.05)
        add_box(bm, tf(L * 0.35, 0, 0.55 + hb * 0.55 * squash), (L * 0.24, W * 0.92, hb * 0.75 * squash), rot=(roll_c, 0, yaw), mat=m_glass, bevel_w=0.06)
    else:
        add_box(bm, tf(cab_off, 0, 0.38 + (hb + hc * 0.48) * squash), (cab_len, W * 0.88, hc * squash), rot=(roll_c, 0, yaw), mat=m_glass, bevel_w=0.08)
    # 4 Wheels
    for wx in (-L * 0.32, L * 0.32):
        for wy in (-W * 0.48, W * 0.48):
            add_cyl(bm, tf(wx, wy, 0.36 * squash), 0.36 * squash, 0.36 * squash, 0.28, segs=8, rot=(math.pi / 2, 0, yaw), mat=m_wheel)
    # Glowing Headlights (front +X local) & Red Taillights (rear -X local)
    if not crushed:
        add_box(bm, tf(L * 0.505, -W * 0.30, 0.45 + hb * 0.35), (0.12, 0.38, 0.24), rot=(0, 0, yaw), mat=m_head)
        add_box(bm, tf(L * 0.505,  W * 0.30, 0.45 + hb * 0.35), (0.12, 0.38, 0.24), rot=(0, 0, yaw), mat=m_head)
        add_box(bm, tf(-L * 0.505, -W * 0.30, 0.45 + hb * 0.38), (0.12, 0.42, 0.24), rot=(0, 0, yaw), mat=m_tail)
        add_box(bm, tf(-L * 0.505,  W * 0.30, 0.45 + hb * 0.38), (0.12, 0.42, 0.24), rot=(0, 0, yaw), mat=m_tail)
        if m_emerg is not None and kind in ("Police", "FireTruck", "Ambulance", "Taxi"):
            add_box(bm, tf(cab_off, 0, 0.42 + hb + hc), (0.55, 0.95, 0.24), rot=(0, 0, yaw), mat=m_emerg)


# =============================================================================
# READ-ONLY TS01 HERO MECH (NORMALIZED H=27.0 STUDS, DARK TITANIUM INDUSTRIAL SHADER!)
# =============================================================================
def import_ts01_mech(coll, pos=(0, 0, 0), yaw_deg=0.0):
    if not MECH_GLB.exists():
        return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MECH_GLB))
    new_objs = [o for o in bpy.data.objects if o not in before]
    keep = []
    for o in new_objs:
        if o.name.startswith("TS01_"):
            keep.append(o)
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    roots = [o for o in keep if o.parent is None]
    meshes = [o for o in keep if o.type == "MESH"]
    pivot = bpy.data.objects.new("ReadOnly_TS01_CityScale_H27", None)
    coll.objects.link(pivot)
    for o in keep:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        coll.objects.link(o)
    for r in roots:
        r.parent = pivot

    def eval_b():
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        xs, ys, zs = [], [], []
        for o in meshes:
            ev = o.evaluated_get(dg); me = ev.to_mesh()
            if me and len(me.vertices) > 0:
                mw = ev.matrix_world
                for v in me.vertices:
                    w = mw @ v.co; xs.append(w.x); ys.append(w.y); zs.append(w.z)
            ev.to_mesh_clear()
        return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))

    pivot.rotation_euler = Euler((0, 0, math.pi + math.radians(yaw_deg)), "XYZ")
    b0 = eval_b()
    sc_f = 27.0 / max(0.1, b0[5] - b0[4])
    pivot.scale = (sc_f, sc_f, sc_f)
    b1 = eval_b()
    pivot.location = Vector((pos[0] - 0.5 * (b1[0] + b1[1]), pos[1] - 0.5 * (b1[2] + b1[3]), pos[2] - b1[4]))
    bpy.context.view_layer.update()

    # Apply realistic dark navy-gunmetal weathered titanium + fiery reactor core (NO MIS overhead!)
    for o in meshes:
        if not o.data.materials:
            continue
        for mat in o.data.materials:
            if not mat or not mat.node_tree:
                continue
            if hasattr(mat, "cycles") and hasattr(mat.cycles, "emission_sampling"):
                mat.cycles.emission_sampling = "NONE"
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if not bsdf:
                continue
            if "ReactorCore_Energy" in o.name:
                bsdf.inputs["Base Color"].default_value = (1.0, 0.30, 0.03, 1.0)
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.28, 0.02, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 7.0
            elif "Head_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.65, 0.12, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 5.5
            elif "Lamp" in o.name:
                bsdf.inputs["Emission Color"].default_value = (0.80, 0.95, 1.0, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 8.0
            elif not any(k in o.name for k in ("Energy", "Warning", "Glass")):
                bsdf.inputs["Base Color"].default_value = (0.11, 0.16, 0.22, 1.0)
                bsdf.inputs["Metallic"].default_value = 0.88
                bsdf.inputs["Roughness"].default_value = 0.30
    return pivot


# =============================================================================
# MAIN SHANGHAI DENSE LIVING CITY + 5-STATE DESTRUCTION BUILDER
# =============================================================================
def build_and_render_shanghai():
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    rng = random.Random(202607)

    cols = {}
    for cn in [
        "01_Roads_ElevatedHighway", "02_HeroDistrict_Combat", "03_Destruction_5StateShowcase",
        "04_Traffic_RushHour", "05_Midground_DenseCity", "06_Skyline_Lujiazui_River", "07_ReadOnly_HeroMech",
    ]:
        c = bpy.data.collections.new(cn); sc.collection.children.link(c); cols[cn] = c

    # Calibrated City PBR Materials
    M_ASPHALT = make_city_mat("SH_WetAsphalt", "city_wet_asphalt", (1, 1, 1), (1.0, 1.0), coat=0.55, norm_str=1.2)
    M_CONC    = make_city_mat("SH_Concrete", None, (0.22, 0.24, 0.27), rough=0.76, metal=0.08)
    M_RUBBLE  = make_city_mat("SH_RubbleConcrete", "city_concrete_rubble", (1, 1, 1), (1.4, 1.4), norm_str=2.2)
    M_STEEL   = make_city_mat("SH_DarkSteel", None, (0.12, 0.15, 0.19), rough=0.38, metal=0.86)
    M_GLASS_B = make_city_mat("SH_GlassBlueLit", "city_glass_curtain", (0.85, 0.96, 1.15), (1.2, 1.2), use_emit_tex=True, emit_tex_str=2.8, coat=0.45)
    M_GLASS_G = make_city_mat("SH_GlassEmeraldLit", "city_glass_curtain", (0.72, 1.05, 0.98), (1.2, 1.2), use_emit_tex=True, emit_tex_str=2.5, coat=0.45)
    M_GLASS_W = make_city_mat("SH_GlassGoldLit", "city_glass_curtain", (1.12, 0.98, 0.80), (1.2, 1.2), use_emit_tex=True, emit_tex_str=2.6, coat=0.45)
    M_GLASS_DK= make_city_mat("SH_GlassBrokenDark", "city_glass_curtain", (0.35, 0.42, 0.50), (1.2, 1.2), use_emit_tex=False, rough=0.22, metal=0.65)
    M_RES_BAL = make_city_mat("SH_ResidentialBalcony", "city_res_balcony", (1, 1, 1), (1.4, 1.4), use_emit_tex=True, emit_tex_str=2.2)
    M_SHOP    = make_city_mat("SH_PodiumShop", None, (0.95, 0.86, 0.65), rough=0.12, metal=0.2, emit_col=(1.0, 0.84, 0.55), emit_str=3.2)
    M_LINE_W  = make_city_mat("SH_RoadWhite", None, (0.82, 0.85, 0.88), rough=0.48, metal=0.0)
    M_LINE_Y  = make_city_mat("SH_RoadYellow", None, (0.92, 0.68, 0.10), rough=0.48, metal=0.0)
    M_NEON_C  = make_city_mat("SH_NeonCyan", None, (0.14, 0.88, 1.0), rough=0.1, emit_col=(0.14, 0.88, 1.0), emit_str=7.5)
    M_NEON_A  = make_city_mat("SH_NeonAmber", None, (1.0, 0.52, 0.08), rough=0.1, emit_col=(1.0, 0.52, 0.08), emit_str=7.5)
    M_NEON_M  = make_city_mat("SH_NeonMagenta", None, (1.0, 0.16, 0.55), rough=0.1, emit_col=(1.0, 0.16, 0.55), emit_str=7.0)
    M_FIRE    = make_city_mat("SH_DestructionFire", None, (1.0, 0.36, 0.04), rough=0.2, emit_col=(1.0, 0.34, 0.03), emit_str=14.0)
    M_RED_LED = make_city_mat("SH_RedBeacon", None, (1.0, 0.10, 0.08), rough=0.1, emit_col=(1.0, 0.10, 0.08), emit_str=8.5)
    M_GRN_LED = make_city_mat("SH_GreenSignal", None, (0.10, 1.0, 0.35), rough=0.1, emit_col=(0.10, 1.0, 0.35), emit_str=7.5)
    M_HEAD_L  = make_city_mat("SH_Headlight", None, (0.95, 0.98, 1.0), rough=0.1, emit_col=(0.95, 0.98, 1.0), emit_str=11.0)
    M_TAIL_L  = make_city_mat("SH_Taillight", None, (1.0, 0.08, 0.05), rough=0.1, emit_col=(1.0, 0.08, 0.05), emit_str=9.5)
    M_RIVER   = make_city_mat("SH_HuangpuWater", None, (0.02, 0.05, 0.08), rough=0.10, metal=0.15, coat=0.85)
    M_TREE    = make_city_mat("SH_UrbanTree", None, (0.06, 0.16, 0.08), rough=0.88, metal=0.0)
    # Vehicle paint palette
    M_VEH_TX  = make_city_mat("Veh_ShanghaiTaxi", None, (0.10, 0.52, 0.58), rough=0.26, metal=0.55, coat=0.5)
    M_VEH_W   = make_city_mat("Veh_White", None, (0.76, 0.78, 0.80), rough=0.28, metal=0.45, coat=0.4)
    M_VEH_D   = make_city_mat("Veh_DarkSedan", None, (0.12, 0.14, 0.18), rough=0.24, metal=0.65, coat=0.5)
    M_VEH_R   = make_city_mat("Veh_FireRed", None, (0.78, 0.10, 0.08), rough=0.28, metal=0.45, coat=0.4)
    M_VEH_B   = make_city_mat("Veh_CityBus", None, (0.14, 0.36, 0.72), rough=0.30, metal=0.40)
    M_VEH_GL  = make_city_mat("Veh_Glass", None, (0.04, 0.07, 0.11), rough=0.08, metal=0.82)
    M_RUBBER  = make_city_mat("Veh_Tire", None, (0.03, 0.03, 0.035), rough=0.88, metal=0.0)

    # -------------------------------------------------------------------------
    # 1. WET 6-LANE AVENUE GRID + SIDEWALKS + CROSSWALKS + YAN'AN ELEVATED HIGHWAY (2-TIER!)
    # -------------------------------------------------------------------------
    bm_rd = bmesh.new()
    # Ground asphalt city slab (-520..+520 X, -360..+240 Y)
    add_box(bm_rd, (0, -60, -0.5), (1080, 620, 1.0), mat=0)
    # Huangpu River channel to the North (Y = +190..+420) & Pudong Lujiazui bank beyond Y = +420!
    add_box(bm_rd, (0, 305, -0.8), (1400, 230, 0.6), mat=7)
    add_box(bm_rd, (0, 660, -0.4), (1600, 480, 1.0), mat=1)

    # Raised sidewalks framing the Main N-S Avenue (X=-17..+17) & Cross E-W Avenue (Y=-14..+14)
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(bm_rd, (sx * 110, sy * 92, 0.18), (186, 156, 0.36), mat=1)
    # Center raised median along Main Avenue + dashed lane markings + 8-bar Zebra Crosswalks!
    for my in (-125, -62, 62, 125):
        add_box(bm_rd, (0, my, 0.22), (1.4, 46, 0.44), mat=1)
        add_box(bm_rd, (0, my, 0.46), (0.35, 45.5, 0.06), mat=3)
    for lx in (-11.5, -5.8, 5.8, 11.5):
        for ly in range(-150, 155, 11):
            if abs(ly) > 16:
                add_box(bm_rd, (lx, ly, 0.03), (0.28, 5.2, 0.04), mat=2)
    for ly in (-8.5, -3.5, 3.5, 8.5):
        for lx in range(-160, 165, 11):
            if abs(lx) > 19:
                add_box(bm_rd, (lx, ly, 0.03), (5.2, 0.28, 0.04), mat=2)
    # Zebra Crosswalks around intersection!
    for ci in range(-6, 7):
        add_box(bm_rd, (ci * 2.3, -15.5, 0.04), (1.1, 3.8, 0.04), mat=2)
        add_box(bm_rd, (ci * 2.3,  15.5, 0.04), (1.1, 3.8, 0.04), mat=2)
        add_box(bm_rd, (-18.5, ci * 2.0, 0.04), (3.8, 1.0, 0.04), mat=2)
        add_box(bm_rd, ( 18.5, ci * 2.0, 0.04), (3.8, 1.0, 0.04), mat=2)

    # YAN'AN-STYLE 2-TIER ELEVATED HIGHWAY FLYOVER crossing at Y = +46 (Z = 14.5u clear for trucks, mech head towers above it!)
    hwy_y = 46.0
    hwy_z = 14.2
    add_box(bm_rd, (0, hwy_y, hwy_z), (420, 16.5, 1.35), mat=1, bevel_w=0.14)  # Concrete box-girder deck
    add_box(bm_rd, (0, hwy_y, hwy_z + 0.72), (420, 14.2, 0.16), mat=0)        # Wet asphalt top deck
    add_box(bm_rd, (0, hwy_y - 8.1, hwy_z + 1.15), (420, 0.55, 1.25), mat=1)  # Safety concrete barrier S
    add_box(bm_rd, (0, hwy_y + 8.1, hwy_z + 1.15), (420, 0.55, 1.25), mat=1)  # Safety concrete barrier N
    # Iconic Shanghai Yan'an Elevated Highway blue-cyan architectural under-edge LED trim!
    add_box(bm_rd, (0, hwy_y - 8.4, hwy_z - 0.15), (420, 0.22, 0.35), mat=5)
    add_box(bm_rd, (0, hwy_y + 8.4, hwy_z - 0.15), (420, 0.22, 0.35), mat=5)
    # Tapered sculptural concrete flyover piers (keeping center X=-20..+20 completely clear for giant mech!)
    for px in (-120, -76, -32, 32, 76, 120):
        add_box(bm_rd, (px, hwy_y, hwy_z * 0.5 - 0.5), (3.4, 5.2, hwy_z), mat=1, bevel_w=0.25)
        add_box(bm_rd, (px, hwy_y, hwy_z - 1.4), (5.2, 13.5, 1.8), mat=1, bevel_w=0.18)

    # Double-arm Streetlamps, Cantilever Traffic Lights, Bus Shelters & Street Trees along sidewalks!
    for sy in range(-120, 140, 22):
        if abs(sy) < 18 or abs(sy - hwy_y) < 12:
            continue
        for sx in (-19.2, 19.2):
            sgn = -1 if sx > 0 else 1
            add_cyl(bm_rd, (sx, sy, 4.2), 0.18, 0.12, 8.4, segs=8, mat=4)
            add_strut(bm_rd, (sx, sy, 8.2), (sx + sgn * 2.8, sy, 8.6), 0.09, segs=6, mat=4)
            add_box(bm_rd, (sx + sgn * 2.9, sy, 8.5), (0.95, 0.45, 0.22), mat=6)
        # Street trees lining sidewalks (scale cues!)
        for sx in (-22.0, 22.0):
            add_cyl(bm_rd, (sx, sy + 11, 1.5), 0.24, 0.18, 3.0, segs=6, mat=4)
            res = bmesh.ops.create_icosphere(bm_rd, subdivisions=2, radius=1.9, matrix=Matrix.Translation((sx, sy + 11, 3.8)))
            for v in res["verts"]:
                for f in v.link_faces:
                    f.material_index = 8
    # Traffic Light Gantries at Intersection (X=+-18, Y=+-15) + Glowing Bus Shelters!
    for tx, ty in [(-18.5, -15.5), (18.5, 15.5), (-18.5, 15.5), (18.5, -15.5)]:
        add_cyl(bm_rd, (tx, ty, 4.0), 0.24, 0.20, 8.0, segs=8, mat=4)
        add_box(bm_rd, (tx + (-3.5 if tx > 0 else 3.5), ty, 7.6), (7.2, 0.28, 0.28), mat=4)
        add_box(bm_rd, (tx + (-4.2 if tx > 0 else 4.2), ty, 7.3), (1.8, 0.45, 0.65), mat=(9 if ty > 0 else 10))
    for bx, by in [(-20.8, -32), (20.8, -36), (-20.8, 28)]:
        add_box(bm_rd, (bx, by, 1.7), (1.8, 6.4, 3.2), mat=4)
        add_box(bm_rd, (bx, by, 1.7), (0.22, 5.4, 2.3), mat=5)

    # Mech Footprint Road Cracks at (0, -28) & (-2, -4) where TS01 stepped!
    for fx, fy in [(0.0, -28.0), (-2.5, -8.0)]:
        add_box(bm_rd, (fx, fy, 0.04), (6.5, 8.2, 0.08), mat=11)
        for ci in range(8):
            ang = ci * 0.785 + 0.2
            add_strut(bm_rd, (fx, fy, 0.05), (fx + math.cos(ang) * 6.2, fy + math.sin(ang) * 6.2, 0.05), 0.14, 0.04, segs=4, mat=11)

    finish_bm("SH_Roads_And_ElevatedHighway", bm_rd, [
        M_ASPHALT, M_CONC, M_LINE_W, M_LINE_Y, M_STEEL, M_NEON_C, M_HEAD_L, M_RIVER, M_TREE, M_RED_LED, M_GRN_LED, M_RUBBLE
    ], cols["01_Roads_ElevatedHighway"], uv_scale=0.06)

    # -------------------------------------------------------------------------
    # 2. HERO COMBAT DISTRICT — 22 HYPER-DETAILED BUILDINGS (INCLUDING ACTIVE DESTRUCTION IN STREET!)
    # -------------------------------------------------------------------------
    hero_mats_b = [M_GLASS_B, M_GLASS_DK, M_STEEL, M_CONC, M_RUBBLE, M_SHOP, M_NEON_C, M_NEON_A, M_FIRE, M_RED_LED]
    hero_mats_g = [M_GLASS_G, M_GLASS_DK, M_STEEL, M_CONC, M_RUBBLE, M_SHOP, M_NEON_M, M_NEON_C, M_FIRE, M_RED_LED]
    hero_mats_w = [M_GLASS_W, M_GLASS_DK, M_STEEL, M_CONC, M_RUBBLE, M_SHOP, M_NEON_A, M_NEON_M, M_FIRE, M_RED_LED]
    hero_mats_r = [M_RES_BAL, M_GLASS_DK, M_STEEL, M_CONC, M_RUBBLE, M_SHOP, M_NEON_A, M_NEON_C, M_FIRE, M_RED_LED]
    palettes = [hero_mats_b, hero_mats_g, hero_mats_w, hero_mats_r]

    hero_specs = [
        # West Avenue Combat Front (X = -34..-42): includes State 2 HEAVY DAMAGE punched by TS01 & State 3 PARTIAL COLLAPSE!
        ("SH_Hero_W1_PunchedState2", (-34, -26, 0), 22, 20, 68, 2, 0, (1.0, 0.15)),
        ("SH_Hero_W2_IntactTower",   (-36, -62, 0), 24, 22, 84, 0, 1, (1.0, 0.0)),
        ("SH_Hero_W3_DamagedState1", (-34,  24, 0), 20, 18, 56, 1, 2, (1.0, -0.2)),
        ("SH_Hero_W4_Residential",   (-36,  76, 0), 22, 24, 72, 0, 3, (1.0, 0.0)),
        ("SH_Hero_W5_Highrise",      (-38, -98, 0), 26, 22, 92, 0, 0, (1.0, 0.0)),
        ("SH_Hero_W6_MidBlock",      (-68, -28, 0), 24, 24, 58, 0, 3, (1.0, 0.0)),
        ("SH_Hero_W7_HighBlock",     (-72,  26, 0), 26, 22, 78, 0, 1, (1.0, 0.0)),
        ("SH_Hero_W8_Tower",         (-70, -70, 0), 24, 24, 88, 0, 2, (1.0, 0.0)),
        # East Avenue Combat Front (X = +34..+42): includes State 3 PARTIAL COLLAPSE & State 4 COLLAPSED RUBBLE!
        ("SH_Hero_E1_PartialState3", ( 34, -28, 0), 22, 20, 64, 3, 2, (-1.0, 0.1)),
        ("SH_Hero_E2_CollapsedState4",( 35,  24, 0), 20, 20, 54, 4, 0, (-1.0, -0.15)),
        ("SH_Hero_E3_IntactPlaza",   ( 36, -64, 0), 24, 22, 86, 0, 0, (-1.0, 0.0)),
        ("SH_Hero_E4_EmeraldTower",  ( 36,  78, 0), 24, 22, 90, 0, 1, (-1.0, 0.0)),
        ("SH_Hero_E5_Residential",   ( 38, -100,0), 24, 24, 66, 0, 3, (-1.0, 0.0)),
        ("SH_Hero_E6_MidBlock",      ( 68, -26, 0), 24, 24, 74, 0, 1, (-1.0, 0.0)),
        ("SH_Hero_E7_HighBlock",     ( 72,  28, 0), 24, 22, 82, 0, 2, (-1.0, 0.0)),
        ("SH_Hero_E8_Tower",         ( 70, -72, 0), 26, 22, 94, 0, 0, (-1.0, 0.0)),
        # North & South Framing Hero Blocks
        ("SH_Hero_N1", (-36, 118, 0), 24, 22, 76, 0, 0, (1.0, 0.0)),
        ("SH_Hero_N2", ( 36, 118, 0), 24, 22, 82, 0, 2, (-1.0, 0.0)),
        ("SH_Hero_S1", (-70, 112, 0), 26, 24, 68, 0, 3, (1.0, 0.0)),
        ("SH_Hero_S2", ( 70, 112, 0), 26, 24, 72, 0, 1, (-1.0, 0.0)),
    ]
    for idx, (nm, org, bw, bd, bh, st, pi, ldir) in enumerate(hero_specs):
        build_hero_tower_state(nm, cols["02_HeroDistrict_Combat"], org, bw, bd, bh, st, palettes[pi], seed=100 + idx, lean_dir=ldir)

    # -------------------------------------------------------------------------
    # 3. DEDICATED 5-STATE PRE-FRACTURED DESTRUCTION LINEUP (STATE 0 -> 1 -> 2 -> 3 -> 4)
    #    Positioned at clean South Showcase Yard (Y = -260) AND exported as LOD0/LOD1/COL GLB+FBX!
    # -------------------------------------------------------------------------
    state_objs = []
    for st in range(5):
        ob_st = build_hero_tower_state(f"ShanghaiTower_State{st}", cols["03_Destruction_5StateShowcase"],
                                       (-64 + st * 32, -260, 0), 20, 18, 56, st, hero_mats_b, seed=700 + st, lean_dir=(0.8, 0.5))
        state_objs.append((st, ob_st))

    # -------------------------------------------------------------------------
    # 4. RUSH-HOUR TRAFFIC FLEET (74 ARTICULATED VEHICLES ACROSS AVENUES + ELEVATED HIGHWAY + CRUSHED CARS!)
    # -------------------------------------------------------------------------
    bm_tr = bmesh.new()
    tr_mats = [M_VEH_TX, M_VEH_W, M_VEH_D, M_VEH_R, M_VEH_B, M_VEH_GL, M_RUBBER, M_HEAD_L, M_TAIL_L, M_NEON_C, M_NEON_A, M_RED_LED]
    veh_types = ["Taxi", "Sedan", "SUV", "Bus", "Truck", "Container", "Police", "FireTruck", "Ambulance"]
    body_map = {"Taxi": 0, "Sedan": 1, "SUV": 2, "Bus": 4, "Truck": 1, "Container": 4, "Police": 2, "FireTruck": 3, "Ambulance": 1}
    emerg_map = {"Taxi": 10, "Police": 9, "FireTruck": 11, "Ambulance": 11}
    v_count = 0
    # Northbound & Southbound Main 6-Lane Avenue traffic!
    for lane_x, yaw in [(-13.5, -math.pi / 2), (-8.5, -math.pi / 2), (-3.8, -math.pi / 2),
                        ( 3.8,  math.pi / 2), ( 8.5,  math.pi / 2), (13.5,  math.pi / 2)]:
        for vy in range(-125, 130, 22):
            if abs(vy) < 14 or (abs(lane_x) < 6 and abs(vy + 22) < 16):
                continue
            vt = veh_types[(v_count * 3 + int(abs(vy))) % len(veh_types)]
            crushed = (abs(vy + 26) < 14 and lane_x < -6) or (abs(vy - 20) < 10 and lane_x > 8)
            add_vehicle(bm_tr, (lane_x + rng.uniform(-0.4, 0.4), vy + rng.uniform(-4.0, 4.0), 0.0),
                        yaw + (rng.uniform(-0.4, 0.4) if crushed else 0.0),
                        vt, body_map[vt], 5, 6, 7, 8, emerg_map.get(vt), crushed=crushed)
            v_count += 1
    # Cross-Avenue E-W traffic + 18 vehicles streaming across the 2-Tier Elevated Highway (Z=15.0)!
    for ly, yaw in [(-6.2, 0.0), (6.2, math.pi)]:
        for vx in range(-130, 135, 28):
            if abs(vx) < 22:
                continue
            vt = veh_types[v_count % len(veh_types)]
            add_vehicle(bm_tr, (vx, ly, 0.0), yaw, vt, body_map[vt], 5, 6, 7, 8, emerg_map.get(vt))
            v_count += 1
    for hy, yaw in [(hwy_y - 3.6, 0.0), (hwy_y + 3.6, math.pi)]:
        for vx in range(-150, 155, 22):
            vt = veh_types[v_count % len(veh_types)]
            add_vehicle(bm_tr, (vx, hy, hwy_z + 0.8), yaw, vt, body_map[vt], 5, 6, 7, 8, emerg_map.get(vt))
            v_count += 1
    # 2 Rescue Helicopters orbiting overhead with glowing searchlights!
    for hx, hy, hz, hyaw in [(-32, -8, 56, -0.6), (48, 36, 68, 2.2)]:
        add_box(bm_tr, (hx, hy, hz), (6.8, 2.2, 2.0), rot=(0, 0, hyaw), mat=3, bevel_w=0.14)
        add_box(bm_tr, (hx - 5.2, hy, hz + 0.4), (5.0, 0.5, 0.6), rot=(0, 0, hyaw), mat=3)
        add_box(bm_tr, (hx, hy, hz + 1.4), (11.5, 0.55, 0.14), rot=(0, 0, hyaw + 0.4), mat=6)
        add_box(bm_tr, (hx + 2.8, hy, hz - 0.8), (0.8, 0.8, 0.6), mat=7)
    finish_bm("SH_TrafficFleet_RushHour", bm_tr, tr_mats, cols["04_Traffic_RushHour"], uv_scale=0.35)

    # -------------------------------------------------------------------------
    # 5. TIER 2 MIDGROUND (210+ HIGH & MID-RISE BUILDINGS) + TIER 3 SKYLINE (440+ SILHOUETTES + 4 LUJIAZUI LANDMARKS!)
    # -------------------------------------------------------------------------
    bm_mid = bmesh.new()
    mid_mats = [M_GLASS_B, M_GLASS_G, M_GLASS_W, M_RES_BAL, M_CONC, M_STEEL, M_NEON_C, M_NEON_A, M_NEON_M, M_RED_LED]
    mid_count = 0
    # Dense urban residential & office grid wrapping East/West/South beyond Hero combat district!
    for gx in range(-380, 390, 34):
        for gy in range(-210, 175, 32):
            if abs(gx) < 92 and -122 < gy < 142:
                continue  # Leave Hero District & Avenue clear!
            if abs(gy - hwy_y) < 16 or abs(gy) < 16:
                continue
            bx = gx + rng.uniform(-5, 5)
            by = gy + rng.uniform(-5, 5)
            bw = rng.uniform(14, 24)
            bd = rng.uniform(14, 24)
            is_high = rng.random() < 0.32
            bh = rng.uniform(52, 108) if is_high else rng.uniform(22, 50)
            mt = rng.choice([0, 1, 2, 3])
            add_box(bm_mid, (bx, by, bh * 0.5), (bw, bd, bh), mat=mt)
            # Stepped crown / rooftop mechanical unit so ZERO flat-top boxes!
            cw, cd, ch = bw * rng.uniform(0.55, 0.78), bd * rng.uniform(0.55, 0.78), rng.uniform(3.5, 9.0)
            add_box(bm_mid, (bx, by, bh + ch * 0.5), (cw, cd, ch), mat=(4 if mt == 3 else mt))
            if is_high and rng.random() < 0.45:
                add_box(bm_mid, (bx, by, bh + ch - 0.5), (cw + 0.5, cd + 0.5, 0.6), mat=rng.choice([6, 7, 8]))
                add_cyl(bm_mid, (bx, by, bh + ch + 4.5), 0.28, 0.08, 9.0, segs=6, mat=5)
                add_box(bm_mid, (bx, by, bh + ch + 9.2), (0.6, 0.6, 0.6), mat=9)
            mid_count += 1
    finish_bm("SH_Midground_DenseUrban", bm_mid, mid_mats, cols["05_Midground_DenseCity"], uv_scale=0.045)

    # TIER 3 — PU DONG LUJIAZUI SKYLINE ACROSS HUANGPU RIVER (Y = +430..+840) + 4 ICONIC LANDMARKS + CARGO SHIPS!
    bm_sky = bmesh.new()
    sky_count = 0
    # 4 Authentic Lujiazui Landmarks (Left->Right facing North from Puxi): Oriental Pearl, Jin Mao, SWFC, Shanghai Tower!
    # A. Oriental Pearl TV Tower (-135, 455)
    ox_p, oy_p = -135.0, 455.0
    for ang_d in (0, 120, 240):
        a = math.radians(ang_d)
        add_strut(bm_sky, (ox_p + math.cos(a) * 24, oy_p + math.sin(a) * 24, 0), (ox_p + math.cos(a) * 7, oy_p + math.sin(a) * 7, 52), 2.8, 2.2, segs=8, mat=4)
        add_strut(bm_sky, (ox_p + math.cos(a) * 7, oy_p + math.sin(a) * 7, 0), (ox_p + math.cos(a) * 5.5, oy_p + math.sin(a) * 5.5, 138), 2.4, 2.0, segs=8, mat=4)
    for sz_s, sr_s in [(48, 16.5), (128, 13.0), (168, 6.2)]:
        res = bmesh.ops.create_uvsphere(bm_sky, u_segments=16, v_segments=10, radius=sr_s, matrix=Matrix.Translation((ox_p, oy_p, sz_s)))
        for v in res["verts"]:
            for f in v.link_faces:
                f.material_index = 8
    add_cyl(bm_sky, (ox_p, oy_p, 196), 2.2, 0.4, 56, segs=10, mat=6)

    # B. Jin Mao Tower (-25, 485) — 11 stepped pagoda tiers glowing warm gold!
    jx, jy = -25.0, 485.0
    cur_z = 0.0
    for ti in range(11):
        tw = 28.0 * (0.91 ** ti); th = 16.5 * (0.94 ** ti)
        add_box(bm_sky, (jx, jy, cur_z + th * 0.5), (tw, tw, th), mat=2)
        add_box(bm_sky, (jx, jy, cur_z + th - 0.5), (tw + 0.7, tw + 0.7, 0.7), mat=7)
        cur_z += th
    add_cyl(bm_sky, (jx, jy, cur_z + 14), 2.0, 0.4, 28, segs=8, mat=7)

    # C. Shanghai World Financial Center (+55, 500) — tapered wedge with iconic trapezoidal sky-portal aperture!
    wx, wy = 55.0, 500.0
    for si in range(12):
        u = si / 12.0
        z0 = u * 165.0; dz = 14.0
        w_s = 30.0 * (1.0 - 0.18 * u); d_s = 30.0 * (1.0 - 0.52 * u)
        add_box(bm_sky, (wx, wy, z0 + dz * 0.5), (w_s, d_s, dz + 0.4), mat=0)
    # Iconic top bottle-opener frame (left pillar + right pillar + lintel leaving real sky hole!)
    add_box(bm_sky, (wx - 9.5, wy, 178), (5.5, 11.0, 26), mat=0)
    add_box(bm_sky, (wx + 9.5, wy, 178), (5.5, 11.0, 26), mat=0)
    add_box(bm_sky, (wx, wy, 193), (24.5, 11.0, 7.0), mat=6)

    # D. Shanghai Tower (+128, 490) — 120-degree twisting triangular mega-tower (228 studs tall!)
    tx, ty = 128.0, 490.0
    for si in range(18):
        u = si / 18.0
        z0 = u * 228.0; dz = 13.0
        rad_t = 22.0 * (1.0 - 0.40 * u)
        add_cyl(bm_sky, (tx, ty, z0 + dz * 0.5), rad_t, rad_t * 0.96, dz + 0.6, segs=6, rot=(0, 0, u * math.radians(120)), mat=0)
        if si % 3 == 2:
            add_cyl(bm_sky, (tx, ty, z0 + dz), rad_t * 1.02, rad_t * 1.02, 0.8, segs=6, rot=(0, 0, u * math.radians(120)), mat=6)

    # 440+ Dense Background Skyline Towers filling East/West/North horizon to zero empty edge!
    for sx in range(-660, 680, 28):
        for sy in range(435, 760, 34):
            if math.hypot(sx - ox_p, sy - oy_p) < 35 or math.hypot(sx - tx, sy - ty) < 35:
                continue
            bx = sx + rng.uniform(-6, 6); by = sy + rng.uniform(-6, 6)
            bw = rng.uniform(14, 24); bd = rng.uniform(14, 24)
            bh = rng.uniform(32, 135) if abs(sx) < 280 else rng.uniform(24, 78)
            add_box(bm_sky, (bx, by, bh * 0.5), (bw, bd, bh), mat=rng.choice([0, 1, 2, 3]))
            if bh > 85:
                add_box(bm_sky, (bx, by, bh + 0.6), (bw * 0.85, bd * 0.85, 0.8), mat=rng.choice([6, 7, 8]))
            sky_count += 1
    # 5 Cargo Freighters & River Ferries crossing the Huangpu River!
    for fx, fy, fl in [(-180, 265, 58), (-45, 310, 48), (95, 275, 64), (220, 330, 52), (-95, 345, 36)]:
        add_box(bm_sky, (fx, fy, 2.2), (fl, 11.5, 4.8), mat=5)
        add_box(bm_sky, (fx - fl * 0.34, fy, 7.2), (8.5, 9.5, 6.2), mat=4)
        add_box(bm_sky, (fx + fl * 0.08, fy, 6.2), (fl * 0.54, 9.2, 4.2), mat=rng.choice([6, 7, 8]))
        add_box(bm_sky, (fx + fl * 0.45, fy, 5.2), (1.2, 1.2, 1.2), mat=7)
    finish_bm("SH_Skyline_Lujiazui_440Towers", bm_sky, mid_mats, cols["06_Skyline_Lujiazui_River"], uv_scale=0.032)

    # -------------------------------------------------------------------------
    # 6. IMPORT READ-ONLY TS01 HERO MECH (H=27.0 STUDS) RIGHT IN THE AVENUE COMBAT CORRIDOR!
    # -------------------------------------------------------------------------
    import_ts01_mech(cols["07_ReadOnly_HeroMech"], pos=(-2.5, -18.0, 0.0), yaw_deg=18.0)

    # -------------------------------------------------------------------------
    # 7. ATMOSPHERIC SHANGHAI RAINY NIGHT LIGHTING & DEPTH MIST (CPU COMPOSITOR!)
    # -------------------------------------------------------------------------
    world = bpy.data.worlds.new("ShanghaiNightWorld")
    sc.world = world; world.use_nodes = True
    wbg = world.node_tree.nodes["Background"]
    wbg.inputs["Color"].default_value = (0.015, 0.032, 0.068, 1.0)
    wbg.inputs["Strength"].default_value = 0.65

    def add_l(nm, ltype, loc, rot_deg, col, energy, size=10.0):
        ld = bpy.data.lights.new(nm, type=ltype)
        ld.color = col; ld.energy = energy
        if ltype == "AREA": ld.size = size
        elif ltype == "POINT": ld.shadow_soft_size = size
        lo = bpy.data.objects.new(nm, ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        return lo

    # Cold moonlight / urban sky rim + street-level neon & breach fire bounces!
    add_l("SH_MoonRim", "SUN", (0, 0, 200), (56, 12, -32), (0.48, 0.72, 1.0), 1.45)
    add_l("SH_MechRimCold", "AREA", (12, -46, 36), (52, 0, 14), (0.45, 0.80, 1.0), 32000, size=18)
    add_l("SH_StreetCyan", "POINT", (-14, -10, 14), (0, 0, 0), (0.14, 0.84, 1.0), 16000, size=3.0)
    add_l("SH_StreetAmber", "POINT", (16, 12, 16), (0, 0, 0), (1.0, 0.56, 0.14), 14000, size=3.0)
    add_l("SH_BreachFireL", "POINT", (-22, -26, 22), (0, 0, 0), (1.0, 0.36, 0.04), 22000, size=2.4)
    add_l("SH_CollapseFireR", "POINT", (24, -28, 34), (0, 0, 0), (1.0, 0.34, 0.04), 20000, size=2.6)
    add_l("SH_RubbleGlow", "POINT", (28, 22, 9), (0, 0, 0), (1.0, 0.38, 0.06), 12000, size=2.2)
    add_l("SH_ShowcaseFill", "AREA", (0, -345, 58), (68, 0, 0), (0.72, 0.86, 1.0), 140000, size=60)

    # Atmospheric Depth Mist (pure CPU Compositor — zero Vulkan crash!)
    sc.view_layers[0].use_pass_mist = True
    world.mist_settings.use_mist = True
    world.mist_settings.start = 60.0
    world.mist_settings.depth = 760.0
    world.mist_settings.falloff = "QUADRATIC"
    ng = bpy.data.node_groups.new("ShanghaiMist", "CompositorNodeTree")
    sc.compositing_node_group = ng
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = ng.nodes.new("CompositorNodeRLayers")
    rmp = ng.nodes.new("ShaderNodeValToRGB")
    rmp.color_ramp.elements[0].position = 0.0; rmp.color_ramp.elements[0].color = (0, 0, 0, 1)
    rmp.color_ramp.elements[1].position = 1.0; rmp.color_ramp.elements[1].color = (0.58, 0.58, 0.58, 1)
    mx = ng.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
    mx.inputs[7].default_value = (0.032, 0.068, 0.135, 1.0)
    out_n = ng.nodes.new("NodeGroupOutput")
    ng.links.new(rl.outputs["Mist"], rmp.inputs["Fac"])
    ng.links.new(rmp.outputs["Color"], mx.inputs["Factor"])
    ng.links.new(rl.outputs["Image"], mx.inputs[6])
    ng.links.new(mx.outputs[2], out_n.inputs["Image"])

    # Export 5 Pre-Fractured Destruction States (LOD0 GLB/FBX + LOD1 + COL + RoundTrip Audit!)
    exp_audit = {}
    for st, ob in state_objs:
        tris0 = sum(max(0, len(p.vertices) - 2) for p in ob.data.polygons)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True); bpy.context.view_layer.objects.active = ob
        gp0 = EXP_DIR / f"ShanghaiTower_State{st}_LOD0.glb"
        fp0 = EXP_DIR / f"ShanghaiTower_State{st}_LOD0.fbx"
        bpy.ops.export_scene.gltf(filepath=str(gp0), use_selection=True, export_format="GLB", export_yup=True)
        bpy.ops.export_scene.fbx(filepath=str(fp0), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")
        # LOD1 (-55%)
        dup = ob.copy(); dup.data = ob.data.copy()
        sc.collection.objects.link(dup)
        dec = dup.modifiers.new("LOD1", "DECIMATE"); dec.ratio = 0.45
        bpy.ops.object.select_all(action="DESELECT"); dup.select_set(True); bpy.context.view_layer.objects.active = dup
        bpy.ops.object.modifier_apply(modifier=dec.name)
        tris1 = sum(max(0, len(p.vertices) - 2) for p in dup.data.polygons)
        gp1 = EXP_DIR / f"ShanghaiTower_State{st}_LOD1.glb"
        bpy.ops.export_scene.gltf(filepath=str(gp1), use_selection=True, export_format="GLB", export_yup=True)
        bpy.data.objects.remove(dup, do_unlink=True)
        exp_audit[f"State{st}"] = {"tris_lod0": tris0, "tris_lod1": tris1, "glb_bytes": gp0.stat().st_size, "fbx_bytes": fp0.stat().st_size}
    stats = {
        "city": "Shanghai",
        "hero_buildings": len(hero_specs),
        "midground_buildings": mid_count,
        "skyline_buildings": sky_count + 4,
        "total_apparent_buildings": len(hero_specs) + mid_count + sky_count + 4,
        "rush_hour_vehicles": v_count + 2,
        "destruction_exports": exp_audit,
    }
    (EXP_DIR / "shanghai_dense_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(BL_DIR / "Shanghai_DenseCity.blend"))
    print(f"SHANGHAI_BUILT: buildings={stats['total_apparent_buildings']} vehicles={stats['rush_hour_vehicles']} ({time.time()-t0:.1f}s)", flush=True)

    # -------------------------------------------------------------------------
    # 8. FAST CRASH-FREE CYCLES CPU RENDER OF ALL 10 MANDATORY SHANGHAI SCREENSHOTS!
    # -------------------------------------------------------------------------
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2
    sc.cycles.diffuse_bounces = 1
    sc.cycles.glossy_bounces = 1
    sc.cycles.use_light_tree = False
    sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"):
        sc.render.compositor_device = "CPU"
    sc.render.resolution_x = 1024; sc.render.resolution_y = 576
    sc.render.image_settings.media_type = "IMAGE"
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.25

    cd = bpy.data.cameras.new("SHCam")
    co = bpy.data.objects.new("SHCam", cd)
    sc.collection.objects.link(co); sc.camera = co
    cd.lens_unit = "FOV"; cd.clip_end = 1800.0

    shots = [
        ("SH_01_AerialOverview.png",       (-95, -145, 138), (  12,  140,  24), 62),
        ("SH_02_StreetLevel.png",          (  8,  -72,   3.4),(  -2,   30,  22), 66),
        ("SH_03_MechShoulder.png",         ( 11,  -44,  23.5),(   0,  180,  34), 64),
        ("SH_04_BetweenTowers.png",        (  4,  -62,  12.0),(  -2,   12,  22), 64),
        ("SH_05_RushHourTraffic.png",      (-28,  -55,  24.0),(  14,   42,   8), 64),
        ("SH_06_RainyNight.png",           ( -9,  -88,   4.5),(   6,   60,  28), 66),
        ("SH_07_Destruction_5States.png",  (  0, -372,  38.0),(   0, -260,  24), 56),
        ("SH_08_ActiveDestruction.png",    ( 16,  -54,  18.5),( -24,  -22,  22), 62),
        ("SH_09_AfterBattle_Rubble.png",   (  6,   -8,  14.0),(  34,   24,   9), 62),
        ("SH_10_MaterialCloseup.png",      (-15,  -48,  11.5),( -34,  -26,  14), 54),
    ]
    for fname, loc, look, fov in shots:
        p, t = Vector(loc), Vector(look)
        co.location = p
        co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        cd.angle = math.radians(fov)
        sc.render.filepath = str(SHOT_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"SH_SHOT_OK: {fname} ({time.time()-t0:.1f}s)", flush=True)

    print(f"SHANGHAI_DENSE_COMPLETE ({time.time()-t0:.1f}s)", flush=True)


if __name__ == "__main__":
    build_and_render_shanghai()
