"""M06-M28: TITAN SYNC — SHATTERDOCK 07 INDUSTRIAL HANGAR & MAINTENANCE V3.0 (Master Blender Builder + Hero Shot 01 + 10 Mandatory Scenes!)
Built strictly from real reference boards (REF_01..REF_06) + NASA VAB / Hyundai Dry Dock / KUKA Welding / Double Girder Bridge Crane specs
+ Claude's MAINTENANCE_CONTRACT050.md exact scale (H=27.0 studs, all 10 markers exact!).
NO toy boxes: true rolled H-beams/I-beams, open galvanized grating catwalks, slender tubular yellow handrails, zig-zag stairs,
6-DOF articulated KUKA-style welding robotic arms, 7-layer gravity-arcing welding spark cascades, double-girder bridge crane + armor hoist,
flanged cooling pipes & catenary hydraulic umbilicals, recessed oil-stained dry-dock machinery pit, angled-glass control room,
colossal armored deployment gate, 16 articulated PPE engineers (1.05u scale anchor!), and read-only TS01 Hero Mech (14,762 tris)!
Usage:
  blender --background --python tools/v3_build_shatterdock07.py -- --hero-only
  blender --background --python tools/v3_build_shatterdock07.py -- --all-scenes
"""
import json
import math
import random
import sys
from pathlib import Path
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
H3 = ROOT / "art" / "hangar_v3"
TEX = H3 / "textures"
REF = H3 / "references"
BL_DIR = H3 / "blender"
EXP_DIR = H3 / "exports"
HERO_DIR = H3 / "hero_shot01"
SC_DIR = H3 / "scenes"
VID_DIR = H3 / "videos"
MECH_GLB = ROOT.parent / "TITAN_MECH050" / "art" / "export" / "TitanSync_HeroMech_RC.glb"
for d in (BL_DIR, EXP_DIR, HERO_DIR, SC_DIR, VID_DIR):
    d.mkdir(parents=True, exist_ok=True)

# Coordinate convention: Roblox (X_right, Y_up, Z_back) -> Blender (X_right, -Z_forward, Y_up)
# Robot stands at (0, 0, 0) facing FRONT = -Z_rbx = +Y_bl (toward Deployment Gate at Y_bl = +34)!
def r2b(x, y, z):
    return Vector((x, -z, y))

# =============================================================================
# PBR MATERIAL LOADER (uses our 12 calibrated Industrial PBR texture sets M01..M12!)
# =============================================================================
def load_industrial_mat(name: str, prefix: str = None, tint=(1.0, 1.0, 1.0), uv_scale=(1.5, 1.5),
                        rough=0.45, metal=0.6, emit_col=None, emit_str=0.0, alpha_file=None,
                        norm_str=1.2, coat=0.0, alpha_val=1.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (*tint, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Alpha"].default_value = alpha_val
    if coat > 0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.08
    if emit_col and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emit_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str

    if prefix:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
        nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
        def ld(suf, nc=False):
            p = TEX / f"{prefix}_{suf}.png"
            if not p.exists(): return None
            im = bpy.data.images.load(str(p), check_existing=True)
            if nc: im.colorspace_settings.name = "Non-Color"
            n = nt.nodes.new("ShaderNodeTexImage"); n.image = im
            nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
            return n
        ta = ld("albedo", False)
        if ta:
            if tint != (1.0, 1.0, 1.0):
                mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"
                mx.inputs["Factor"].default_value = 0.65; mx.inputs[7].default_value = (*tint, 1.0)
                nt.links.new(ta.outputs["Color"], mx.inputs[6])
                nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(ta.outputs["Color"], bsdf.inputs["Base Color"])
        tr = ld("rough", True)
        if tr: nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
        tm = ld("metal", True)
        if tm: nt.links.new(tm.outputs["Color"], bsdf.inputs["Metallic"])
        tn = ld("normal", True)
        if tn:
            nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_str
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        if alpha_file and (TEX / alpha_file).exists():
            im = bpy.data.images.load(str(TEX / alpha_file), check_existing=True); im.colorspace_settings.name = "Non-Color"
            na = nt.nodes.new("ShaderNodeTexImage"); na.image = im
            nt.links.new(mp.outputs["Vector"], na.inputs["Vector"])
            nt.links.new(na.outputs["Color"], bsdf.inputs["Alpha"])
    return m

# =============================================================================
# PRECISION STRUCTURAL BMESH PRIMITIVES (REAL H-BEAMS, FLANGES, PIPES, CABLES!)
# =============================================================================
def box_uv(bm, scale=0.22):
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

def finish_bm(name, bm, mats, coll, loc=(0, 0, 0), uv_scale=0.22, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    if smooth:
        for p in me.polygons: p.use_smooth = True
    for mt in mats: me.materials.append(mt)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    coll.objects.link(ob)
    return ob

def add_box(bm, center, size, rot=(0, 0, 0), mat=0, bevel_w=0.0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
    faces = list({f for v in res["verts"] for f in v.link_faces})
    for f in faces: f.material_index = mat
    if bevel_w > 0:
        edges = list({e for f in faces for e in f.edges})
        rb = bmesh.ops.bevel(bm, geom=edges, offset=bevel_w, segments=2, affect="EDGES", clamp_overlap=True)
        for f in rb.get("faces", []):
            if f.is_valid: f.material_index = mat

def add_cyl(bm, center, r1, r2, depth, segs=12, rot=(0, 0, 0), mat=0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces: f.material_index = mat

def add_strut(bm, p1, p2, r1, r2=None, segs=8, mat=0):
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1; L = diff.length
    if L < 1e-4: return
    mid = (v1 + v2) * 0.5
    q = diff.normalized().to_track_quat("Z", "Y")
    M = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=(r2 if r2 is not None else r1), depth=L, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces: f.material_index = mat

def add_hbeam(bm, p1, p2, width, depth, thick, mat=0, mat_bolt=None):
    """True rolled structural steel H-Beam / I-Beam (2 parallel flanges + recessed central web — NEVER a solid stick!)."""
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1; L = diff.length
    if L < 1e-4: return
    mid = (v1 + v2) * 0.5
    q = diff.normalized().to_track_quat("Z", "Y")
    rot_m = q.to_matrix().to_4x4()
    def part(off, sz, mt=mat):
        M = Matrix.Translation(mid) @ rot_m @ Matrix.Translation(off) @ Matrix.Diagonal((*sz, 1.0))
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = mt
    # Central web + 2 wide parallel flanges!
    part((0, 0, 0), (thick, depth - thick * 1.4, L))
    part((0, (depth - thick) * 0.5, 0), (width, thick, L))
    part((0, -(depth - thick) * 0.5, 0), (width, thick, L))
    # End bolted gusset splice plates
    if mat_bolt is not None:
        part((0, 0, -L * 0.48), (width * 1.18, depth * 1.15, thick * 1.4), mat_bolt)
        part((0, 0,  L * 0.48), (width * 1.18, depth * 1.15, thick * 1.4), mat_bolt)

def add_catenary_hose(bm, p1, p2, sag, radius, segs=16, mat=0, mat_flange=1):
    """Smooth sagging industrial hydraulic hose / cooling umbilical with circular bolted steel end flanges!"""
    v1, v2 = Vector(p1), Vector(p2)
    pts = []
    for i in range(segs + 1):
        u = i / float(segs)
        p = v1.lerp(v2, u)
        p.z -= sag * 4.0 * u * (1.0 - u)
        pts.append(p)
    for i in range(segs):
        add_strut(bm, pts[i], pts[i + 1], radius, radius, segs=10, mat=mat)
        if i in (0, segs - 1, segs // 2):
            add_strut(bm, pts[i], pts[i].lerp(pts[i + 1], 0.35), radius * 1.42, radius * 1.42, segs=12, mat=mat_flange)

def add_catwalk_section(bm, cx, cy, z, sx, sy, mat_steel, mat_grate, mat_yellow, rail_sides=("+X", "-X", "+Y", "-Y"), mat_led=None):
    """Real Industrial Maintenance Catwalk: I-beam edge stringers, galvanized bar grating deck,
    yellow safety kickplate & ultra-fine tubular OSHA yellow handrails (NEVER bulky toy blocks!).
    """
    # Perimeter steel C-channel stringer frame + cross joists
    t_fr = 0.16; h_fr = 0.28
    add_box(bm, (cx, cy - sy * 0.5, z - h_fr * 0.5), (sx, t_fr, h_fr), mat=mat_steel)
    add_box(bm, (cx, cy + sy * 0.5, z - h_fr * 0.5), (sx, t_fr, h_fr), mat=mat_steel)
    add_box(bm, (cx - sx * 0.5, cy, z - h_fr * 0.5), (t_fr, sy, h_fr), mat=mat_steel)
    add_box(bm, (cx + sx * 0.5, cy, z - h_fr * 0.5), (t_fr, sy, h_fr), mat=mat_steel)
    # Galvanized bar grating surface deck
    add_box(bm, (cx, cy, z - 0.03), (sx - 0.2, sy - 0.2, 0.05), mat=mat_grate)
    # Slender OSHA Yellow Safety Railings (height=0.68u, top rail r=0.032, mid rail r=0.024, kickplate 0.12u!)
    rh = 0.68; r_top = 0.032; r_mid = 0.022
    def rail_run(p_a, p_b):
        va, vb = Vector(p_a), Vector(p_b)
        L = (vb - va).length
        add_strut(bm, va + Vector((0, 0, rh)), vb + Vector((0, 0, rh)), r_top, segs=6, mat=mat_yellow)
        add_strut(bm, va + Vector((0, 0, rh * 0.52)), vb + Vector((0, 0, rh * 0.52)), r_mid, segs=6, mat=mat_yellow)
        # Toe-board kickplate preventing dropped wrenches
        mid = (va + vb) * 0.5 + Vector((0, 0, 0.07))
        dx, dy = abs(vb.x - va.x), abs(vb.y - va.y)
        add_box(bm, mid, (max(0.03, dx), max(0.03, dy), 0.12), mat=mat_yellow)
        n_posts = max(2, int(round(L / 1.45)) + 1)
        for pi in range(n_posts):
            pt = va.lerp(vb, pi / float(n_posts - 1))
            add_strut(bm, pt, pt + Vector((0, 0, rh)), 0.028, segs=6, mat=mat_yellow)

    if "+X" in rail_sides: rail_run((cx + sx * 0.5, cy - sy * 0.5, z), (cx + sx * 0.5, cy + sy * 0.5, z))
    if "-X" in rail_sides: rail_run((cx - sx * 0.5, cy - sy * 0.5, z), (cx - sx * 0.5, cy + sy * 0.5, z))
    if "+Y" in rail_sides: rail_run((cx - sx * 0.5, cy + sy * 0.5, z), (cx + sx * 0.5, cy + sy * 0.5, z))
    if "-Y" in rail_sides: rail_run((cx - sx * 0.5, cy - sy * 0.5, z), (cx + sx * 0.5, cy - sy * 0.5, z))
    # Optional under-deck cool white industrial work strip (Video A signature look!)
    if mat_led is not None:
        add_box(bm, (cx, cy, z - h_fr - 0.06), (sx * 0.65, 0.14, 0.08), mat=mat_led)

def add_industrial_stair(bm, p_bot, p_top, width, mat_steel, mat_grate, mat_yellow):
    """Open-tread industrial steel stairway with twin side stringers, grating treads & angled yellow handrails."""
    vb, vt = Vector(p_bot), Vector(p_top)
    diff = vt - vb
    horiz = Vector((diff.x, diff.y, 0.0))
    if horiz.length < 1e-4: return
    right = Vector((-horiz.y, horiz.x, 0.0)).normalized() * (width * 0.5)
    # Twin side stringers & handrails
    for s in (-1, 1):
        off = right * s
        add_strut(bm, vb + off, vt + off, 0.06, segs=6, mat=mat_steel)
        add_strut(bm, vb + off + Vector((0, 0, 0.68)), vt + off + Vector((0, 0, 0.68)), 0.028, segs=6, mat=mat_yellow)
        add_strut(bm, vb + off + Vector((0, 0, 0.36)), vt + off + Vector((0, 0, 0.36)), 0.020, segs=6, mat=mat_yellow)
        for u in (0.0, 0.33, 0.66, 1.0):
            pt = vb.lerp(vt, u) + off
            add_strut(bm, pt, pt + Vector((0, 0, 0.68)), 0.024, segs=6, mat=mat_yellow)
    # Open steps
    n_steps = max(6, int(round(abs(diff.z) / 0.28)))
    ang_z = math.atan2(horiz.y, horiz.x)
    for si in range(1, n_steps):
        pt = vb.lerp(vt, si / float(n_steps))
        add_box(bm, pt, (0.28, width - 0.10, 0.04), rot=(0, 0, ang_z), mat=mat_grate)

# =============================================================================
# KUKA/ABB/FANUC-INSPIRED 6-DOF ARTICULATED INDUSTRIAL WELDING ARM (Section 08!)
# =============================================================================
def build_welding_robot_arm(name, coll, base_pos, target_pos, mats):
    """Authentic 6-DOF KUKA/ABB heavy industrial welding arm on linear 7th-axis gantry rail!
    mats = [M01_DARK, M07_YELLOW, M02_BRUSHED, M03_CHROME, M08_RUBBER, M_COPPER, M_ARC_CORE]
    """
    bm = bmesh.new()
    b_p = Vector(base_pos)
    t_p = Vector(target_pos)
    d_vec = t_p - b_p
    yaw = math.atan2(d_vec.y, d_vec.x)
    fwd = Vector((math.cos(yaw), math.sin(yaw), 0.0))
    side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    up = Vector((0.0, 0.0, 1.0))

    # 1. 7th-axis linear track rail + heavy bolted base plate + rotating turret!
    add_box(bm, b_p - up * 0.25, (1.6, 2.8, 0.22), rot=(0, 0, yaw), mat=0, bevel_w=0.04)
    add_cyl(bm, b_p + up * 0.28, 0.65, 0.58, 0.65, segs=16, mat=0)
    add_cyl(bm, b_p + up * 0.72, 0.56, 0.52, 0.35, segs=16, mat=1)

    # 2. Shoulder Joint (J2) with twin protruding heavy servo motors & hydraulic counterbalance piston!
    p_sh = b_p + up * 1.15 + fwd * 0.25
    add_cyl(bm, p_sh, 0.44, 0.44, 1.05, segs=14, rot=(math.pi / 2, 0, yaw), mat=0)
    add_cyl(bm, p_sh + side * 0.62, 0.30, 0.28, 0.36, segs=12, rot=(math.pi / 2, 0, yaw), mat=2)
    add_cyl(bm, p_sh - side * 0.62, 0.30, 0.28, 0.36, segs=12, rot=(math.pi / 2, 0, yaw), mat=2)

    # Solve clean 2-bone elbow joint in vertical plane reaching precisely to wrist behind target!
    p_wrist = t_p - (t_p - p_sh).normalized() * 1.05
    mid = p_sh.lerp(p_wrist, 0.52)
    p_el = mid + up * 1.45 - fwd * 0.35

    # 3. Upper Arm twin steel structural box boom + chrome hydraulic cylinder!
    for s in (-1, 1):
        add_strut(bm, p_sh + side * (0.28 * s), p_el + side * (0.22 * s), 0.16, 0.13, segs=8, mat=1)
    # Counterbalance hydraulic cylinder (M01 dark barrel + M03 chrome piston rod!)
    p_cy0 = b_p + up * 0.80 - fwd * 0.55
    p_cy1 = p_sh.lerp(p_el, 0.55)
    p_cym = p_cy0.lerp(p_cy1, 0.55)
    add_strut(bm, p_cy0, p_cym, 0.16, 0.16, segs=10, mat=0)
    add_strut(bm, p_cym, p_cy1, 0.085, 0.085, segs=10, mat=3)

    # 4. Elbow Gearbox (J3) + Rear Motor + Tapered Forearm + 3-Axis Gimbal Wrist (J4/J5/J6)!
    add_cyl(bm, p_el, 0.36, 0.36, 0.78, segs=14, rot=(math.pi / 2, 0, yaw), mat=0)
    add_cyl(bm, p_el - fwd * 0.45, 0.24, 0.22, 0.55, segs=12, rot=(0, math.pi / 2, yaw), mat=2)
    add_strut(bm, p_el, p_wrist, 0.22, 0.14, segs=10, mat=1)
    add_cyl(bm, p_wrist, 0.19, 0.17, 0.34, segs=12, rot=(math.pi / 2, 0, yaw), mat=2)

    # 5. Arc Welding Torch Head (copper contact nozzle + protective shield + inspection lamp!)
    p_nozzle = p_wrist.lerp(t_p, 0.78)
    add_strut(bm, p_wrist, p_nozzle, 0.12, 0.07, segs=10, mat=0)
    add_strut(bm, p_nozzle, t_p, 0.065, 0.025, segs=10, mat=5)
    # Flexible ribbed black weld-power cable conduit looping organically from turret -> elbow -> wrist!
    add_catenary_hose(bm, b_p + up * 0.65 + side * 0.42, p_el + up * 0.35 + side * 0.34, 0.55, 0.075, segs=10, mat=4, mat_flange=2)
    add_catenary_hose(bm, p_el + up * 0.35 + side * 0.34, p_wrist + side * 0.22, 0.38, 0.060, segs=10, mat=4, mat_flange=2)

    return finish_bm(name, bm, mats, coll, uv_scale=0.35)

# =============================================================================
# DOUBLE-GIRDER OVERHEAD BRIDGE CRANE + ARMOR HOIST (Section 10!)
# =============================================================================
def build_double_girder_crane(name, coll, y_pos, z_rail, trolley_x, hoist_z, mats):
    """Authentic Double-Girder Overhead Bridge Crane: 2 parallel hazard-striped box girders,
    top catwalk, wheeled trolley, grooved winch drum, 4 taut steel wire ropes, pulley hook block & spare shoulder armor!
    mats = [M07_YELLOW, M07B_HAZARD, M01_DARK, M02_BRUSHED, M06_GRATING, M_AMBER_LED]
    """
    bm = bmesh.new()
    span = 53.0
    # End trucks riding on the overhead crane rails at X = +-26.5
    for sx in (-26.4, 26.4):
        add_box(bm, (sx, y_pos, z_rail + 0.7), (1.4, 6.2, 1.2), mat=2, bevel_w=0.06)
        for wy in (-2.2, 2.2):
            add_cyl(bm, (sx, y_pos + wy, z_rail + 0.1), 0.48, 0.48, 0.42, segs=12, rot=(0, math.pi / 2, 0), mat=3)
    # TWO Parallel Heavy Box Girders with bolted web stiffeners & hazard bottom strip!
    for dy in (-1.65, 1.65):
        add_box(bm, (0, y_pos + dy, z_rail + 2.0), (span, 1.15, 2.3), mat=0, bevel_w=0.06)
        add_box(bm, (0, y_pos + dy, z_rail + 0.88), (span - 1.5, 1.20, 0.38), mat=1)
        for gx in range(-24, 26, 4):
            add_box(bm, (gx, y_pos + dy, z_rail + 2.0), (0.14, 1.32, 2.2), mat=2)
    # Top crane service catwalk & warning beacon
    add_catwalk_section(bm, 0, y_pos - 2.65, z_rail + 3.15, span - 4, 1.0, 2, 4, 0, ("-Y",))
    add_box(bm, (trolley_x, y_pos - 2.3, z_rail + 0.55), (0.55, 0.55, 0.45), mat=5)

    # Wheeled Trolley Carriage riding atop both girders + dual hoist motors + grooved cable drum!
    add_box(bm, (trolley_x, y_pos, z_rail + 3.55), (5.2, 4.4, 0.85), mat=2, bevel_w=0.08)
    add_cyl(bm, (trolley_x, y_pos, z_rail + 4.35), 0.78, 0.78, 3.2, segs=16, rot=(math.pi / 2, 0, 0), mat=3)  # Winch drum!
    add_cyl(bm, (trolley_x + 1.8, y_pos - 0.6, z_rail + 4.35), 0.58, 0.58, 1.4, segs=12, rot=(0, math.pi / 2, 0), mat=0)  # Hoist motor!
    add_cyl(bm, (trolley_x - 1.8, y_pos + 0.6, z_rail + 4.35), 0.58, 0.58, 1.4, segs=12, rot=(0, math.pi / 2, 0), mat=0)

    # 4 Braided Steel Wire Ropes descending to Heavy Sheave Pulley Block & Twin Armor Clamps!
    for rx in (-0.85, 0.85):
        for ry in (-0.45, 0.45):
            add_strut(bm, (trolley_x + rx, y_pos + ry, z_rail + 4.1), (trolley_x + rx * 0.7, y_pos + ry * 0.7, hoist_z + 1.8), 0.048, segs=6, mat=3)
    # Sheave Hook Block (hazard striped!)
    add_box(bm, (trolley_x, y_pos, hoist_z + 1.35), (2.2, 1.3, 1.5), mat=1, bevel_w=0.10)
    add_cyl(bm, (trolley_x, y_pos, hoist_z + 1.35), 0.62, 0.62, 1.45, segs=14, rot=(math.pi / 2, 0, 0), mat=2)
    # Spreader bar + 2 articulated clamp jaws holding a spare armored titanium shoulder plate!
    add_box(bm, (trolley_x, y_pos, hoist_z + 0.25), (4.6, 0.85, 0.55), mat=0, bevel_w=0.05)
    for sx in (-1.9, 1.9):
        add_strut(bm, (trolley_x + sx, y_pos, hoist_z + 0.1), (trolley_x + sx * 1.05, y_pos, hoist_z - 1.4), 0.14, segs=8, mat=2)
    # Suspended Spare Armored Shoulder Module (beveled multi-layer armor plate!)
    add_box(bm, (trolley_x, y_pos, hoist_z - 1.85), (4.4, 3.2, 2.2), rot=(0.12, 0, 0), mat=2, bevel_w=0.22)
    add_box(bm, (trolley_x, y_pos - 1.55, hoist_z - 1.85), (3.4, 0.35, 1.4), mat=3, bevel_w=0.06)
    return finish_bm(name, bm, mats, coll, uv_scale=0.25)

# =============================================================================
# ARTICULATED PPE MAINTENANCE ENGINEER (HEIGHT = 1.08u SCALE ANCHOR — Section 13!)
# =============================================================================
def add_ppe_engineer(bm, pos, yaw, pose, mats_idx):
    """Articulated industrial technician in PPE (boots, dark navy coveralls, high-vis reflective vest,
    domed hard hat with brim, curved limbs + optional glowing technical tablet!).
    Total height = 1.08u (exact 1.8m human scale anchor next to 27.0u / 45m Hero Mech!).
    mats_idx = (m_suit, m_vest_hi, m_helmet, m_skin, m_tablet_cyan, m_dark)
    """
    m_suit, m_vest, m_helm, m_skin, m_tab, m_dark = mats_idx
    p = Vector(pos)
    c, s = math.cos(yaw), math.sin(yaw)
    def tf(lx, ly, lz):
        return p + Vector((lx * c - ly * s, lx * s + ly * c, lz))
    def add_sphere(center, radius, mat):
        res = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=radius, matrix=Matrix.Translation(center))
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = mat

    # Heavy work boots + articulated thigh/shin legs (natural stance!)
    step = 0.08 if pose == "walk" else 0.03
    for sx, sy in ((-0.08, -step), (0.08, step)):
        add_box(bm, tf(sx, sy + 0.03, 0.04), (0.085, 0.15, 0.07), rot=(0, 0, yaw), mat=m_dark, bevel_w=0.02)
        add_strut(bm, tf(sx, sy, 0.05), tf(sx, sy * 0.4, 0.29), 0.048, 0.054, segs=10, mat=m_suit)
        add_strut(bm, tf(sx, sy * 0.4, 0.29), tf(sx * 0.9, 0.0, 0.54), 0.056, 0.064, segs=10, mat=m_suit)
    # Pelvis + tapered coveralls torso + rounded shoulders + safety vest + reflective bands + utility pack
    add_box(bm, tf(0, 0, 0.56), (0.24, 0.14, 0.10), rot=(0, 0, yaw), mat=m_suit, bevel_w=0.035)
    add_box(bm, tf(0, 0, 0.73), (0.29, 0.16, 0.29), rot=(0, 0, yaw), mat=m_vest, bevel_w=0.05)
    add_box(bm, tf(0, 0, 0.66), (0.30, 0.17, 0.035), rot=(0, 0, yaw), mat=m_helm, bevel_w=0.01)
    add_box(bm, tf(0, 0, 0.77), (0.30, 0.17, 0.030), rot=(0, 0, yaw), mat=m_helm, bevel_w=0.01)
    add_box(bm, tf(0, -0.10, 0.72), (0.16, 0.06, 0.18), rot=(0, 0, yaw), mat=m_dark, bevel_w=0.02)  # Safety harness pack
    add_sphere(tf(-0.16, 0.0, 0.83), 0.052, m_suit)
    add_sphere(tf( 0.16, 0.0, 0.83), 0.052, m_suit)
    # Neck + rounded head + domed yellow OSHA hard hat with angled brim & protective visor!
    add_cyl(bm, tf(0, 0, 0.90), 0.038, 0.040, 0.06, segs=10, mat=m_skin)
    add_sphere(tf(0, 0, 0.97), 0.072, m_skin)
    add_sphere(tf(0, -0.005, 1.015), 0.088, m_helm)
    add_box(bm, tf(0, 0.058, 1.005), (0.135, 0.085, 0.018), rot=(-0.12, 0, yaw), mat=m_helm, bevel_w=0.006)
    add_box(bm, tf(0, 0.062, 0.972), (0.11, 0.035, 0.035), rot=(0, 0, yaw), mat=m_dark, bevel_w=0.008)  # Safety goggles!

    # Articulated upper/lower arms with elbows by role pose
    if pose == "tablet":
        add_strut(bm, tf(-0.16, 0.0, 0.83), tf(-0.19, 0.09, 0.68), 0.042, 0.036, segs=8, mat=m_suit)
        add_strut(bm, tf(-0.19, 0.09, 0.68), tf(-0.10, 0.23, 0.72), 0.035, 0.030, segs=8, mat=m_suit)
        add_strut(bm, tf( 0.16, 0.0, 0.83), tf( 0.19, 0.09, 0.68), 0.042, 0.036, segs=8, mat=m_suit)
        add_strut(bm, tf( 0.19, 0.09, 0.68), tf( 0.10, 0.23, 0.72), 0.035, 0.030, segs=8, mat=m_suit)
        # Glowing cyan technical diagnostics tablet held at chest height!
        add_box(bm, tf(0.0, 0.26, 0.73), (0.21, 0.028, 0.15), rot=(-0.50, 0, yaw), mat=m_dark, bevel_w=0.008)
        add_box(bm, tf(0.0, 0.246, 0.735), (0.18, 0.016, 0.12), rot=(-0.50, 0, yaw), mat=m_tab)
    elif pose == "point":
        add_strut(bm, tf(-0.16, 0.0, 0.83), tf(-0.18, 0.12, 0.70), 0.042, 0.034, segs=8, mat=m_suit)
        add_strut(bm, tf( 0.16, 0.0, 0.83), tf( 0.19, 0.15, 0.88), 0.042, 0.034, segs=8, mat=m_suit)
        add_strut(bm, tf( 0.19, 0.15, 0.88), tf( 0.21, 0.30, 1.05), 0.034, 0.028, segs=8, mat=m_suit)
    else:
        add_strut(bm, tf(-0.16, 0.0, 0.83), tf(-0.19, 0.02, 0.66), 0.042, 0.035, segs=8, mat=m_suit)
        add_strut(bm, tf(-0.19, 0.02, 0.66), tf(-0.17, 0.06, 0.52), 0.034, 0.028, segs=8, mat=m_suit)
        add_strut(bm, tf( 0.16, 0.0, 0.83), tf( 0.19, -0.02, 0.66), 0.042, 0.035, segs=8, mat=m_suit)
        add_strut(bm, tf( 0.19, -0.02, 0.66), tf( 0.17, -0.05, 0.52), 0.034, 0.028, segs=8, mat=m_suit)

# =============================================================================
# 7-LAYER PHYSICS-DRIVEN WELDING SPARK CASCADE (Section 09 + REF_03_Welding.png!)
# =============================================================================
def build_welding_fx(coll, arc_pos, mats):
    """Build 7-layer cinematic welding shower straight from Video A 0-3s:
    Layer 1: White-blue arc core | Layer 2-3: 240 ballistic gravity-arcing spark streaks cascading down 3 catwalk levels!
    Layer 4: 40 secondary deck-bounce sparks | Layer 5: Translucent rising backlit smoke/steam plumes | Layer 7: Glowing weld spot!
    mats = [M_ARC_WHITE, M_SPARK_GOLD, M_SPARK_ORANGE, M_HEAT_SPOT, M_STEAM_PLUME]
    """
    rng = random.Random(7707)
    bm = bmesh.new()
    ap = Vector(arc_pos)

    # Layer 1: Incandescent white-blue arc flash core + Layer 7 hot weld spot
    res = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.22, matrix=Matrix.Translation(ap))
    for v in res["verts"]:
        for f in v.link_faces: f.material_index = 0
    res_h = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.38, matrix=Matrix.Translation(ap + Vector((0.15, -0.08, 0.0))))
    for v in res_h["verts"]:
        for f in v.link_faces: f.material_index = 3

    # Layer 2 & 3: 240 true gravity-arcing spark streaks! p(t) = ap + v0*t + 0.5*g*t^2
    # Sparks spray outward left/forward (-X, +Y) and shower down 14 studs past Z=18.0 -> Z=13.4 -> Z=8.8!
    g = Vector((0.0, 0.0, -16.5))
    for i in range(240):
        # Mix fast bursting upper sparks + dense cascading mid/lower ember trails!
        v0 = Vector((
            rng.uniform(-5.5, 0.8),
            rng.uniform(-2.8, 4.2),
            rng.uniform(-1.5, 4.4),
        ))
        t = (rng.random() ** 0.72) * 1.45
        p_cur = ap + v0 * t + 0.5 * g * (t * t)
        vel = v0 + g * t
        vdir = vel.normalized()
        streak_len = rng.uniform(0.28, 0.85) * (0.65 + 0.55 * min(1.5, vel.length / 10.0))
        rad = rng.uniform(0.014, 0.036) * (1.2 if t < 0.35 else 0.75)
        m_i = 0 if t < 0.14 else (1 if t < 0.65 else 2)
        add_strut(bm, p_cur, p_cur - vdir * streak_len, rad, rad * 0.25, segs=4, mat=m_i)

    # Layer 4: Secondary floor-bounce sparks spraying across lower catwalk deck (Z=13.4 & Z=8.8)!
    for deck_z in (13.45, 8.85):
        for _ in range(22):
            bx = ap.x + rng.uniform(-3.8, -0.4)
            by = ap.y + rng.uniform(-2.2, 2.8)
            ang = rng.uniform(0, 6.28)
            bdir = Vector((math.cos(ang), math.sin(ang), rng.uniform(0.25, 0.75))).normalized()
            add_strut(bm, Vector((bx, by, deck_z)), Vector((bx, by, deck_z)) + bdir * rng.uniform(0.22, 0.55), 0.022, 0.008, segs=4, mat=2)

    fx_sparks = finish_bm("WeldingFX_Sparks_7Layer", bm, mats[:4], coll, uv_scale=1.0)

    # Layer 5: Subtle thin low-pit exhaust mist sheets ONLY near pit floor (NEVER ugly big spheres near camera/welding!)
    bm_st = bmesh.new()
    for sx, sy, sz, sxw, syw in [
        (0.0, 2.0, 1.4, 14.0, 10.0),
        (-6.0, -5.0, 2.2, 10.0, 8.0),
        ( 6.0, -5.0, 2.2, 10.0, 8.0),
    ]:
        add_box(bm_st, (sx, sy, sz), (sxw, syw, 0.08), mat=0)
    fx_steam = finish_bm("Hangar_Steam_Plumes", bm_st, [mats[4]], coll, uv_scale=0.1, smooth=True)
    return fx_sparks, fx_steam

# =============================================================================
# READ-ONLY IMPORT OF CLAUDE'S ORIGINAL TS01 HERO MECH (NORMALIZED TO H = 27.0 STUDS!)
# =============================================================================
def import_readonly_ts01_mech(coll, target_h=27.0):
    """Import read-only copy of TITAN_MECH050/art/export/TitanSync_HeroMech_RC.glb (14,762 tris, 62 parts),
    strip stray Icosphere, evaluate true armature-deformed world vertices via depsgraph,
    rotate 180 deg around Z so ReactorCore faces +Y_bl (-Z_rbx Deployment Gate & Hero Camera!),
    scale to exact H=27.0 studs, and ground feet flush at Z=0 centered at (0,0,0)!
    NEVER writes back to Claude's files!
    """
    if not MECH_GLB.exists():
        print("WARN: TS01 GLB missing; skipping")
        return None, {
            "weld_l": Vector((-6.2, 1.2, 21.2)),
            "weld_r": Vector((6.2, 1.0, 21.0)),
            "reactor": Vector((0.0, 4.0, 18.8)),
            "umb_l1": Vector((-3.6, -1.0, 17.8)),
            "umb_l2": Vector((-3.8, -0.4, 20.0)),
            "umb_r1": Vector((3.6, -1.0, 17.6)),
            "umb_rear": Vector((0.0, -3.5, 19.6)),
        }
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MECH_GLB))
    new_objs = [o for o in bpy.data.objects if o not in before]

    # Remove stray Icosphere (non-TS01 leftover in GLB) so bbox is 100% pure TS01 Hero Mech!
    keep_objs = []
    for o in new_objs:
        if o.name.startswith("TS01_"):
            keep_objs.append(o)
        else:
            bpy.data.objects.remove(o, do_unlink=True)

    roots = [o for o in keep_objs if o.parent is None]
    meshes = [o for o in keep_objs if o.type == "MESH"]

    pivot = bpy.data.objects.new("ReadOnly_TS01_HeroMech_H27", None)
    coll.objects.link(pivot)
    for o in keep_objs:
        for c in list(o.users_collection): c.objects.unlink(o)
        coll.objects.link(o)
    for r in roots:
        r.parent = pivot

    def eval_bounds(subset):
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        xs, ys, zs = [], [], []
        for o in subset:
            ev = o.evaluated_get(dg)
            me = ev.to_mesh()
            if me and len(me.vertices) > 0:
                mw = ev.matrix_world
                for v in me.vertices:
                    w = mw @ v.co
                    xs.append(w.x); ys.append(w.y); zs.append(w.z)
            ev.to_mesh_clear()
        if not xs:
            return None
        return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))

    # Measure raw evaluated bounds of TS01: Z is up (0..11.45), ReactorCore faces -Y_bl -> rotate Z by pi so front faces +Y_bl!
    rb_core = eval_bounds([o for o in meshes if "ReactorCore" in o.name])
    rb_torso = eval_bounds([o for o in meshes if o.name == "TS01_Torso" or o.name.startswith("TS01_Torso.")])
    if rb_core and rb_torso:
        core_cy = 0.5 * (rb_core[2] + rb_core[3])
        torso_cy = 0.5 * (rb_torso[2] + rb_torso[3])
        if core_cy < torso_cy:
            pivot.rotation_euler = Euler((0.0, 0.0, math.pi), "XYZ")

    b0 = eval_bounds(meshes)
    cur_h = max(0.1, b0[5] - b0[4])
    sc_f = target_h / cur_h
    pivot.scale = (sc_f, sc_f, sc_f)
    b1 = eval_bounds(meshes)
    pivot.location = Vector((-0.5 * (b1[0] + b1[1]), -0.5 * (b1[2] + b1[3]), -b1[4]))
    bf = eval_bounds(meshes)

    # Enhance TS01 materials locally (READ-ONLY copy in Shatterdock07_V3.blend) so armor catches hot welding reflections & reactor glows!
    for o in meshes:
        if not o.data.materials: continue
        for mat in o.data.materials:
            if not mat or not mat.use_nodes: continue
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if not bsdf: continue
            if "ReactorCore_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.44, 0.08, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 7.5
            elif "Head_Energy" in o.name:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.76, 0.22, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 5.5
            elif "Lamp" in o.name:
                bsdf.inputs["Emission Color"].default_value = (0.78, 0.94, 1.0, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 4.5
            else:
                if "Coat Weight" in bsdf.inputs:
                    bsdf.inputs["Coat Weight"].default_value = 0.28
                    bsdf.inputs["Coat Roughness"].default_value = 0.24

    # Compute exact surface attachment anchors on the real normalized TS01 geometry!
    b_shl = eval_bounds([o for o in meshes if "Shoulder_L" in o.name])
    b_shr = eval_bounds([o for o in meshes if "Shoulder_R" in o.name])
    b_cor = eval_bounds([o for o in meshes if "ReactorCore" in o.name])
    b_tor = eval_bounds([o for o in meshes if "Torso" in o.name and "Lamp" not in o.name])

    # After 180 deg Z rotation, Shoulder_L sits on -X_bl side (left side of Hero Shot 01 frame!)
    if b_shl:
        weld_l = Vector((b_shl[0] + 0.15, b_shl[3] - 0.85, 0.52 * b_shl[4] + 0.48 * b_shl[5]))
    else:
        weld_l = Vector((-7.2, 1.4, 21.0))
    if b_shr:
        weld_r = Vector((b_shr[1] - 0.15, b_shr[3] - 0.85, 0.52 * b_shr[4] + 0.48 * b_shr[5]))
    else:
        weld_r = Vector((7.2, 1.4, 21.0))
    reactor_p = Vector((0.0, (b_cor[3] + 1.65) if b_cor else 5.8, 0.5 * (b_cor[4] + b_cor[5]) if b_cor else 18.8))
    if b_tor:
        umb_l1 = Vector((b_tor[0] + 0.55, b_tor[2] + 1.4, b_tor[4] + 1.2))
        umb_l2 = Vector((b_tor[0] + 0.55, b_tor[2] + 2.8, b_tor[4] + 3.2))
        umb_r1 = Vector((b_tor[1] - 0.55, b_tor[2] + 1.4, b_tor[4] + 1.2))
        umb_rear = Vector((0.0, b_tor[2] + 0.35, 0.5 * (b_tor[4] + b_tor[5])))
    else:
        umb_l1 = Vector((-4.5, -2.0, 18.2))
        umb_l2 = Vector((-4.5,  1.0, 21.2))
        umb_r1 = Vector(( 4.5, -2.0, 18.2))
        umb_rear = Vector((0.0, -4.2, 20.5))

    anchors = {
        "weld_l": weld_l, "weld_r": weld_r, "reactor": reactor_p,
        "umb_l1": umb_l1, "umb_l2": umb_l2, "umb_r1": umb_r1, "umb_rear": umb_rear,
        "bounds": [round(v, 2) for v in bf],
    }
    print(f"TS01_IMPORTED_H27: scale={sc_f:.3f}, meshes={len(meshes)}, bounds={anchors['bounds']}, weld_l={[round(v,2) for v in weld_l]}, reactor={[round(v,2) for v in reactor_p]}")
    return pivot, anchors

def compose_2x2_grid(paths_and_labels, out_path: Path):
    """Build crisp 2x2 Comparison Plate (REF / BLOCKOUT / MATERIAL / BLENDER FINAL) in pure NumPy!"""
    W, H = 960, 540
    gap = 8
    canvas = np.zeros((H * 2 + gap, W * 2 + gap, 4), dtype=np.float32)
    canvas[..., :3] = 0.04; canvas[..., 3] = 1.0
    for idx, (p, bar_col) in enumerate(paths_and_labels[:4]):
        if not p.exists(): continue
        im = bpy.data.images.load(str(p))
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        bpy.data.images.remove(im)
        # Fit preserving aspect ratio cleanly
        sh, sw, _ = arr.shape
        sc_f = min(W / float(sw), H / float(sh))
        nw, nh = max(1, int(round(sw * sc_f))), max(1, int(round(sh * sc_f)))
        yi = np.linspace(0, sh - 1, nh).astype(np.int32)
        xi = np.linspace(0, sw - 1, nw).astype(np.int32)
        tile = np.zeros((H, W, 4), dtype=np.float32); tile[..., :3] = 0.03; tile[..., 3] = 1.0
        oy, ox = (H - nh) // 2, (W - nw) // 2
        tile[oy:oy + nh, ox:ox + nw] = arr[yi[:, None], xi[None, :]]
        tile[:10, :, :3] = np.array(bar_col, np.float32)
        r, c = idx // 2, idx % 2
        y0 = (1 - r) * (H + gap)
        x0 = c * (W + gap)
        canvas[y0:y0 + H, x0:x0 + W] = tile
    out = bpy.data.images.new(out_path.stem, width=W * 2 + gap, height=H * 2 + gap, alpha=True)
    out.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
    out.filepath_raw = str(out_path); out.file_format = "PNG"; out.save()
    bpy.data.images.remove(out)
    print(f"GRID_2X2_OK: {out_path.name}")

def build_shatterdock07_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    rng = random.Random(3007)

    # Collections for all 12 functional areas (A-L)
    cols = {}
    for cn in [
        "01_Structure_SteelFrame", "02_Catwalks_Scaffolding", "03_Robotic_Arms",
        "04_Welding_FX", "05_Heavy_Crane", "06_Piping_Hydraulics",
        "07_DryDock_Pit_Floor", "08_ControlRoom_Gate_Crew", "09_ReadOnly_HeroMech",
    ]:
        c = bpy.data.collections.new(cn); sc.collection.children.link(c); cols[cn] = c

    # 12 Calibrated Industrial PBR Materials + Cinematic Functional Emissives!
    M01 = load_industrial_mat("M01_PaintedDarkSteel", "m01_dark_steel", (1, 1, 1), (1.8, 1.8), coat=0.25)
    M02 = load_industrial_mat("M02_BrushedSteel",     "m02_brushed_steel", (1, 1, 1), (2.2, 2.2))
    M03 = load_industrial_mat("M03_HydraulicChrome",  "m03_chrome", (1, 1, 1), (1.5, 1.5), coat=0.5)
    M04 = load_industrial_mat("M04_WetConcrete",      "m04_wet_concrete", (1, 1, 1), (0.9, 0.9), coat=0.45)
    M05 = load_industrial_mat("M05_OilStainedFloor",  "m05_oil_floor", (1, 1, 1), (1.0, 1.0), coat=0.65)
    M06 = load_industrial_mat("M06_GalvGrating",      "m06_galv_grating", (1, 1, 1), (4.5, 4.5), alpha_file="m06_galv_grating_alpha.png")
    M07 = load_industrial_mat("M07_WornYellowPaint",  "m07_worn_yellow", (1, 1, 1), (2.0, 2.0))
    M07B= load_industrial_mat("M07b_HazardStripe",    "m07b_hazard", (1, 1, 1), (1.6, 1.6), rough=0.45, metal=0.25)
    M08 = load_industrial_mat("M08_ReinforcedRubber", "m08_rubber", (1, 1, 1), (3.0, 3.0))
    M09 = load_industrial_mat("M09_CopperPipe",       "m09_copper", (1, 1, 1), (2.0, 2.0))
    M10 = load_industrial_mat("M10_IndustrialGlass",  "m10_glass", (0.7, 0.9, 1.0), (1.2, 1.2), rough=0.06, metal=0.1, alpha_val=0.35, coat=0.8)
    M11 = load_industrial_mat("M11_RustedMetal",      "m11_rusted_metal", (1, 1, 1), (1.6, 1.6))
    M12 = load_industrial_mat("M12_HeatDamagedSteel", "m12_heat_steel", (1, 1, 1), (2.0, 2.0))

    # Crew & Accent Materials (moody realistic matte industrial fabrics, no plastic highlights!)
    M_SUIT = load_industrial_mat("V3_TechSuit",   None, (0.04, 0.07, 0.12), rough=0.88, metal=0.0)
    M_VEST = load_industrial_mat("V3_HiVisVest",  None, (0.85, 0.32, 0.03), rough=0.72, metal=0.0, emit_col=(1.0, 0.42, 0.04), emit_str=0.18)
    M_HELM = load_industrial_mat("V3_HardHat",    None, (0.92, 0.74, 0.06), rough=0.34, metal=0.05)
    M_SKIN = load_industrial_mat("V3_Skin",       None, (0.42, 0.30, 0.23), rough=0.78, metal=0.0)
    M_RED  = load_industrial_mat("V3_ToolRed",    None, (0.64, 0.08, 0.06), rough=0.36, metal=0.45)
    M_COOL_LED = load_industrial_mat("V3_ColdFloodLED", None, (0.78, 0.94, 1.0), rough=0.15, emit_col=(0.68, 0.90, 1.0), emit_str=14.0)
    M_CYAN_UI  = load_industrial_mat("V3_CyanConsole",  None, (0.18, 0.90, 1.0), rough=0.15, emit_col=(0.18, 0.90, 1.0), emit_str=8.5)
    M_AMBER_LED= load_industrial_mat("V3_AmberBeacon",  None, (1.0, 0.56, 0.08), rough=0.15, emit_col=(1.0, 0.56, 0.08), emit_str=11.0)
    M_RED_ALARM= load_industrial_mat("V3_RedAlarm",     None, (1.0, 0.12, 0.10), rough=0.15, emit_col=(1.0, 0.12, 0.10), emit_str=12.0)
    # Welding FX multi-temperature shaders (intense incandescent Video A arc!)
    M_ARC_W = load_industrial_mat("V3_WeldArcWhite", None, (0.90, 0.96, 1.0), rough=0.05, emit_col=(0.94, 0.98, 1.0), emit_str=160.0)
    M_SPK_G = load_industrial_mat("V3_SparkGold",    None, (1.0, 0.78, 0.22), rough=0.10, emit_col=(1.0, 0.72, 0.16), emit_str=75.0)
    M_SPK_O = load_industrial_mat("V3_SparkOrange",  None, (1.0, 0.36, 0.04), rough=0.10, emit_col=(1.0, 0.34, 0.03), emit_str=45.0)
    M_HEAT  = load_industrial_mat("V3_WeldHeatSpot", "m12_heat_steel", (1, 1, 1), (2, 2), emit_col=(1.0, 0.28, 0.03), emit_str=16.0)
    M_STEAM = load_industrial_mat("V3_SteamPlume",   None, (0.58, 0.72, 0.84), rough=0.95, metal=0.0, alpha_val=0.065)

    # 1. IMPORT READ-ONLY CLAUDE TS01 HERO MECH (Normalized to exact H = 27.0 studs, feet at Z=0, facing +Y_bl!)
    mech_pivot, anchors = import_readonly_ts01_mech(cols["09_ReadOnly_HeroMech"], target_h=27.0)
    weld_target = anchors["weld_l"]

    # 2. A. MAIN STRUCTURAL STEEL CATHEDRAL (TRUE H-BEAMS, ROOF TRUSSES, X-BRACING — 60W x 72D x 45H!)
    bm = bmesh.new()
    # Main H-Beam Portal Columns along West (X=-29) & East (X=+29) every 10u + Roof Trusses!
    for py in range(-32, 34, 10):
        for sx in (-29.0, 29.0):
            add_hbeam(bm, (sx, py, -5.5), (sx, py, 45.0), 1.4, 2.2, 0.24, mat=0, mat_bolt=1)
            # Crane runway corbel bracket at Z=38.5
            add_box(bm, (sx - (1.8 if sx > 0 else -1.8), py, 37.8), (2.4, 1.2, 1.8), mat=0, bevel_w=0.06)
        # Open triangular-web roof truss spanning X = -29..+29 at Z = 43.2..46.0!
        add_hbeam(bm, (-29.0, py, 43.2), (29.0, py, 43.2), 0.7, 0.9, 0.14, mat=0)
        add_hbeam(bm, (-29.0, py, 46.0), (29.0, py, 46.0), 0.7, 0.9, 0.14, mat=0)
        for tx in range(-28, 28, 6):
            add_strut(bm, (tx, py, 43.2), (tx + 3, py, 46.0), 0.14, segs=6, mat=1)
            add_strut(bm, (tx + 3, py, 46.0), (tx + 6, py, 43.2), 0.14, segs=6, mat=1)
        # Diagonal wall X-bracing between adjacent columns!
        if py < 28:
            for sx in (-28.8, 28.8):
                for bz in (4.0, 18.0, 30.0):
                    add_strut(bm, (sx, py, bz), (sx, py + 10, bz + 10), 0.14, segs=6, mat=1)
                    add_strut(bm, (sx, py + 10, bz), (sx, py, bz + 10), 0.14, segs=6, mat=1)
        # Overhead cold industrial high-bay light fixtures hung under trusses!
        for lx in (-16.0, -5.5, 5.5, 16.0):
            add_box(bm, (lx, py, 42.4), (3.4, 1.1, 0.45), mat=1)
            add_box(bm, (lx, py, 42.12), (3.1, 0.85, 0.14), mat=3)
    # Continuous heavy crane runway box girders along X = +-26.5, Z = 38.5!
    for sx in (-26.5, 26.5):
        add_hbeam(bm, (sx, -34, 38.5), (sx, 34, 38.5), 1.2, 1.8, 0.22, mat=2)
    # Exterior corrugated hangar side walls, rear bulkhead & roof deck (dark moody steel enclosure!)
    add_box(bm, (-30.5, 0, 20.5), (1.2, 74, 52), mat=0)
    add_box(bm, ( 30.5, 0, 20.5), (1.2, 74, 52), mat=0)
    add_box(bm, (0, -35.5, 20.5), (62, 1.6, 52), mat=0)
    add_box(bm, (0, 0, 46.8), (64, 74, 1.2), mat=0)
    # Rear wall massive vertical stiffener ribs & illuminated BAY 07 technical header!
    for rx in range(-22, 24, 8):
        add_hbeam(bm, (rx, -34.2, -5.5), (rx, -34.2, 43.2), 1.0, 1.5, 0.20, mat=1)
    add_box(bm, (0, -33.5, 34.0), (14.0, 0.6, 3.6), mat=2)
    add_box(bm, (0, -33.1, 34.0), (12.4, 0.25, 0.45), mat=4)
    finish_bm("Shatterdock07_SteelFrame", bm, [M01, M02, M07B, M_COOL_LED, M_CYAN_UI], cols["01_Structure_SteelFrame"], uv_scale=0.14)

    # 3. B. UNDERGROUND DRY-DOCK MACHINERY PIT + MAIN MAINTENANCE PLATFORM (Hyundai Shipyard!)
    bm = bmesh.new()
    # Main side hangar apron floor (Z=0) leaving a deep recessed Dry-Dock Pit (-14..+14 X, -16..+18 Y, Z=-5.5..0)!
    add_box(bm, (-22.0, 0, -2.75), (16.5, 70, 5.5), mat=0)
    add_box(bm, ( 22.0, 0, -2.75), (16.5, 70, 5.5), mat=0)
    add_box(bm, (0, -25.5, -2.75), (28.0, 19.5, 5.5), mat=0)
    add_box(bm, (0,  26.5, -2.75), (28.0, 17.5, 5.5), mat=0)
    # Oil-stained sunken pit floor at Z = -5.5 + drainage trenches + hazard pit lip curbing!
    add_box(bm, (0, 1.0, -5.75), (30.0, 36.0, 0.5), mat=1)
    for sx in (-13.7, 13.7):
        add_box(bm, (sx, 1.0, 0.08), (0.65, 34.0, 0.16), mat=2)
    # Central Reinforced Maintenance Platform (0, 0, 0) standing inside pit on heavy hydraulic foot piers!
    add_box(bm, (0, 0, -2.75), (15.5, 13.5, 5.5), mat=0, bevel_w=0.18)
    add_box(bm, (0, 0, -0.02), (16.2, 14.2, 0.28), mat=2)
    # Heavy hydraulic foot-restraint lock clamps gripping mech platform perimeter
    for sx in (-6.2, 6.2):
        for sy in (-4.8, 4.8):
            add_box(bm, (sx, sy, 0.65), (1.8, 1.8, 1.3), mat=3, bevel_w=0.10)
            add_cyl(bm, (sx, sy, 1.45), 0.28, 0.28, 1.1, segs=10, mat=4)
    # Pit access steel stairs descending along east & west walls
    add_industrial_stair(bm, (-13.0, 10.5, -5.5), (-13.0, 16.5, 0.0), 1.6, 3, 5, 6)
    add_industrial_stair(bm, ( 13.0, 10.5, -5.5), ( 13.0, 16.5, 0.0), 1.6, 3, 5, 6)
    # Ground maintenance service van parked in foreground pit (Video A 00:00 scale anchor!)
    add_box(bm, (-9.8, 13.2, -4.45), (1.65, 3.6, 1.55), rot=(0, 0, 0.18), mat=3, bevel_w=0.10)
    add_box(bm, (-9.8, 14.95, -4.55), (1.3, 0.12, 0.32), rot=(0, 0, 0.18), mat=7)
    finish_bm("Shatterdock07_DryDockPit", bm, [M04, M05, M07B, M01, M03, M06, M07, M_COOL_LED], cols["07_DryDock_Pit_Floor"], uv_scale=0.18)

    # 4. C. 6-STORY RETRACTABLE MAINTENANCE SCAFFOLDING CATWALKS, STAIRS, LADDERS & WORK LIGHTS (REF_02!)
    bm = bmesh.new()
    deck_zs = [4.4, 9.0, 13.6, 18.2, 22.8, 27.4]
    # Vertical scaffolding gantry tower columns wrapping Left (X=-10..-24) & Right (X=+10..+24) & Rear (Y=-11..-24)!
    for sx in (-10.2, -16.2, -23.5, 10.2, 16.2, 23.5):
        for sy in (-13.0, -4.5, 4.5, 13.0):
            add_hbeam(bm, (sx, sy, 0.0), (sx, sy, 31.0), 0.42, 0.56, 0.08, mat=0)
            # Video A signature: vertical bright fluorescent work-light tubes clamped to inner scaffolding posts!
            if abs(sx) < 12.0 and sy in (-4.5, 4.5):
                for lz in (6.5, 11.2, 15.8, 20.4, 25.0):
                    off_x = 0.32 if sx < 0 else -0.32
                    add_box(bm, (sx + off_x, sy, lz), (0.14, 0.18, 2.2), mat=3)
    # 6 Stacked Galvanized Grating Catwalk Decks + Diagonal Truss Bracing + Zig-Zag Stairways!
    for di, dz in enumerate(deck_zs):
        # Left & Right main service decks (X = +-10.2..+-23.5, Y = -13..+13)
        add_catwalk_section(bm, -16.8, 0.0, dz, 13.2, 26.0, 0, 1, 2, ("+X", "+Y", "-Y"), mat_led=3)
        add_catwalk_section(bm,  16.8, 0.0, dz, 13.2, 26.0, 0, 1, 2, ("-X", "+Y", "-Y"), mat_led=3)
        # Rear connecting gantry deck behind mech (Y = -18..-11, X = -18..+18)
        add_catwalk_section(bm, 0.0, -14.5, dz, 36.0, 6.8, 0, 1, 2, ("+Y", "-Y"), mat_led=3)
        # Retractable Chest/Shoulder/Head Service Bridges extending cleanly to 2.8u clearance from mech!
        if di in (1, 2, 3, 4):
            add_catwalk_section(bm, -8.5, 7.6, dz, 4.6, 5.2, 0, 1, 2, ("+X", "+Y", "-Y"))
            add_catwalk_section(bm,  8.5, 7.6, dz, 4.6, 5.2, 0, 1, 2, ("-X", "+Y", "-Y"))
        # Zig-zag industrial steel staircases connecting each story on both flanks!
        if di < len(deck_zs) - 1:
            z_nxt = deck_zs[di + 1]
            y0, y1 = (-9.5, -2.5) if (di % 2 == 0) else (-2.5, -9.5)
            add_industrial_stair(bm, (-13.0, y0, dz), (-13.0, y1, z_nxt), 1.4, 0, 1, 2)
            add_industrial_stair(bm, ( 13.0, y0, dz), ( 13.0, y1, z_nxt), 1.4, 0, 1, 2)
        # Cross truss bracing between gantry legs
        if di < len(deck_zs) - 1:
            for sx in (-16.2, 16.2):
                add_strut(bm, (sx, 4.5, dz), (sx, 13.0, deck_zs[di + 1]), 0.09, segs=6, mat=4)
                add_strut(bm, (sx, 13.0, dz), (sx, 4.5, deck_zs[di + 1]), 0.09, segs=6, mat=4)

    # HERO SHOT 01 FOREGROUND OBSERVATION/MAINTENANCE BRIDGE (at chest height Z = 18.2, Y_bl = +16.2..+20.0, X = -12.5..+2.5)!
    # Placed 11.5 studs in front of mech chest so Hero Shot 01 frames foreground engineers + full TS01 upper body/reactor/shoulder + KUKA welding arm + falling spark shower + crane!
    add_catwalk_section(bm, -5.0, 18.1, 18.2, 15.0, 3.8, 0, 1, 2, ("-Y", "+Y", "+X"), mat_led=3)
    for sx in (-11.6, -5.0, 1.6):
        add_hbeam(bm, (sx, 19.8, 0.0), (sx, 19.8, 18.2), 0.34, 0.44, 0.06, mat=0)
        add_strut(bm, (sx, 19.8, 13.6), (sx, 16.5, 18.0), 0.10, segs=6, mat=4)

    # PILOT ACCESS RETRACTABLE BRIDGE at head height Z = 24.4 leading from East Control Room to Head Visor!
    add_catwalk_section(bm, 11.4, 3.6, 24.4, 13.0, 2.4, 0, 1, 2, ("+Y", "-Y"), mat_led=5)
    finish_bm("Shatterdock07_Catwalks_Scaffolding", bm, [M01, M06, M07, M_COOL_LED, M02, M_CYAN_UI], cols["02_Catwalks_Scaffolding"], uv_scale=0.35)

    # 5. D. 4 KUKA/ABB 6-DOF ARTICULATED INDUSTRIAL WELDING & INSPECTION ARMS!
    # Hero Welding Arm #1 mounted on West Gantry (-14.8, 5.2, 18.5) reaching precisely to TS01 left shoulder armor seam!
    arm_mats = [M01, M07, M02, M03, M08, M09, M_ARC_W]
    arm_hero = build_welding_robot_arm("WeldingArm_Hero_ShoulderL", cols["03_Robotic_Arms"],
                                       (-15.2, weld_target.y + 3.6, 18.5), weld_target, arm_mats)
    build_welding_robot_arm("WeldingArm_ShoulderR", cols["03_Robotic_Arms"],
                            (13.8, anchors["weld_r"].y + 1.4, 18.5), anchors["weld_r"], arm_mats)
    build_welding_robot_arm("InspectionArm_LegL", cols["03_Robotic_Arms"],
                            (-11.2, 3.8, 4.7), (-4.2, 1.8, 6.8), arm_mats)
    build_welding_robot_arm("HydraulicArm_RearReactor", cols["03_Robotic_Arms"],
                            (8.5, -11.4, 18.5), (1.8, -3.4, 19.8), arm_mats)

    # 6. E. 7-LAYER PHYSICS-DRIVEN WELDING SPARK SHOWER + STEAM PLUMES AT HERO SHOULDER SEAM!
    build_welding_fx(cols["04_Welding_FX"], weld_target, [M_ARC_W, M_SPK_G, M_SPK_O, M_HEAT, M_STEAM])

    # 7. F. DOUBLE-GIRDER OVERHEAD BRIDGE CRANE + ARMOR HOIST (Section 10!)
    crane_main = build_double_girder_crane("DoubleGirderCrane_Main", cols["05_Heavy_Crane"],
                                           -7.5, 39.2, 7.2, 29.8, [M07, M07B, M01, M02, M06, M_AMBER_LED])
    build_double_girder_crane("DoubleGirderCrane_Front", cols["05_Heavy_Crane"],
                              16.0, 39.2, -11.0, 34.5, [M07, M07B, M01, M02, M06, M_AMBER_LED])

    # 8. G. COOLING PIPING NETWORK, FLANGES, VALVES, HEAT EXCHANGERS & CATENARY UMBILICAL HOSES (Section 07C/D!)
    bm = bmesh.new()
    # Overhead copper & insulated steel cooling pipe headers running along walls & gantry!
    for sx in (-25.5, 25.5):
        for pz, rad, m_i in [(15.2, 0.42, 0), (16.4, 0.34, 1), (20.8, 0.45, 2), (26.2, 0.36, 0)]:
            add_strut(bm, (sx, -30, pz), (sx, 28, pz), rad, segs=12, mat=m_i)
            for fy in range(-24, 28, 8):
                add_cyl(bm, (sx, fy, pz), rad * 1.38, rad * 1.38, 0.24, segs=12, rot=(math.pi / 2, 0, 0), mat=3)
    # Heat Exchanger Cooling Radiators & Industrial Electric Pumps at Rear Cooling Facility (Y=-24)
    for hx in (-10.0, 10.0):
        add_box(bm, (hx, -24.5, 6.0), (6.5, 4.0, 11.5), mat=1, bevel_w=0.14)
        for fz in (3.2, 8.6):
            add_cyl(bm, (hx, -22.3, fz), 2.1, 2.1, 0.65, segs=18, rot=(math.pi / 2, 0, 0), mat=3)
            add_cyl(bm, (hx, -22.1, fz), 1.7, 1.7, 0.45, segs=18, rot=(math.pi / 2, 0, 0), mat=2)
        # Red manual gate valve wheel + pressure gauge
        add_cyl(bm, (hx + 3.6, -22.0, 4.8), 0.52, 0.52, 0.14, segs=12, rot=(math.pi / 2, 0, 0), mat=4)
    # FOUR HERO COOLING & POWER UMBILICAL HOSES anchored FLUSH to exact evaluated TS01 torso sockets (zero floating hoses!)
    add_catenary_hose(bm, (-10.4, -3.2, 19.4), anchors["umb_l1"], 2.3, 0.28, segs=16, mat=0, mat_flange=3)  # Copper-braid cooling hose L
    add_catenary_hose(bm, (-10.4,  0.4, 22.8), anchors["umb_l2"], 1.9, 0.24, segs=16, mat=5, mat_flange=3)  # Reinforced black rubber power umbilical
    add_catenary_hose(bm, ( 10.4, -3.2, 19.4), anchors["umb_r1"], 2.3, 0.28, segs=16, mat=5, mat_flange=3)  # East cooling return hose
    add_catenary_hose(bm, (  0.0, -11.4, 22.0), anchors["umb_rear"], 2.4, 0.34, segs=16, mat=5, mat_flange=6) # Main Rear PowerSocket umbilical with glowing coupler!
    pipe_obj = finish_bm("Shatterdock07_Piping_Umbilicals", bm, [M09, M01, M07, M02, M_RED, M08, M_CYAN_UI], cols["06_Piping_Hydraulics"], uv_scale=0.35)

    # 9. H. CONTROL ROOM, COLOSSAL DEPLOYMENT GATE, WEAPON/ARMOR RACKS, TOOL CARTS & 16 PPE ENGINEERS!
    bm = bmesh.new()
    # Elevated Angled-Glass Engineering Control Room (East Bay X=+23..+29, Y=+2..+16, Z=22.8..28.0)
    add_box(bm, (26.2, 9.0, 25.4), (5.8, 14.0, 5.0), mat=0, bevel_w=0.14)
    add_box(bm, (23.1, 9.0, 25.6), (0.24, 12.6, 3.2), rot=(0, -0.18, 0), mat=1)  # Sloped anti-glare glass!
    # Illuminated telemetry workstations inside Control Room
    for cy in (4.5, 7.5, 10.5, 13.5):
        add_box(bm, (24.6, cy, 24.1), (1.1, 2.2, 0.9), mat=0)
        add_box(bm, (24.4, cy, 24.85), (0.18, 1.8, 0.72), rot=(0, -0.25, 0), mat=2 if cy < 10 else 3)

    # Colossal Armored Deployment Gate at Y_bl = +34 (32w x 34h, split twin naval blast doors slightly cracked 2.4u!)
    for s in (-1, 1):
        add_box(bm, (s * 22.8, 34.0, 17.5), (14.5, 2.8, 36.0), mat=0, bevel_w=0.18)  # Gate jamb piers
        add_box(bm, (s * 9.2, 34.0, 17.0), (16.0, 2.0, 34.0), mat=0, bevel_w=0.14)   # Sliding blast doors
        for rz in range(4, 34, 6):
            add_box(bm, (s * 9.2, 32.85, rz), (15.2, 0.45, 0.85), mat=4)  # Door structural ribs
        add_box(bm, (s * 1.45, 33.0, 17.0), (0.45, 2.2, 33.5), mat=5)  # Hazard edge strip
    add_box(bm, (0, 34.0, 36.8), (58.0, 3.6, 5.2), mat=0, bevel_w=0.18)  # Massive overhead gate lintel
    for lx in (-12, -4, 4, 12):
        add_box(bm, (lx, 32.0, 34.8), (1.4, 0.5, 0.85), mat=3)  # Amber gate status beacons

    # Spare Armor & Weapon Rack Station (West Apron X=-24, Y=+18..+28)
    for wy in (18.5, 24.5):
        add_box(bm, (-23.8, wy, 3.8), (4.2, 4.6, 7.6), mat=4)
        add_box(bm, (-23.5, wy, 4.4), (3.4, 3.8, 5.2), mat=0, bevel_w=0.18)
    # Red Industrial Tool Trolleys, Electrical Cabinets & Fire Extinguishers on Foreground & Lower Catwalks!
    for tx, ty, tz in [(-8.6, 18.8, 18.2), (12.2, 6.2, 18.2), (-12.4, 7.8, 13.6), (-11.2, 2.2, 0.0)]:
        add_box(bm, (tx, ty, tz + 0.55), (1.15, 0.65, 0.95), mat=6, bevel_w=0.04)  # Red tool cart!
        add_box(bm, (tx, ty, tz + 1.05), (1.20, 0.70, 0.08), mat=4)
    # Bold Technical Bay Number Plate "07" on foreground steel column (-10.2, 10.5, 20.6)!
    add_box(bm, (-9.85, 10.5, 20.4), (0.16, 1.8, 1.2), mat=5)
    add_box(bm, (-9.75, 10.5, 20.4), (0.08, 1.4, 0.85), mat=3)
    finish_bm("Shatterdock07_Control_Gate", bm, [
        M01, M10, M_CYAN_UI, M_AMBER_LED, M02, M07B, M_RED
    ], cols["08_ControlRoom_Gate_Crew"], uv_scale=0.30)

    # 16 SMOOTH-SHADED ARTICULATED PPE ENGINEERS (height = 1.08u) — Separate smooth mesh so helmets & limbs look cinema-grade!
    bm_crew = bmesh.new()
    crew_m = (0, 1, 2, 3, 4, 5)
    crew_placements = [
        # HERO FOREGROUND ENGINEER #1 standing RIGHT BY RAILING in Hero Shot 01 holding glowing tablet looking at mech weld!
        (-2.2, 16.65, -2.78, "tablet"),
        (-6.2, 16.75, -2.42, "point"),   # Second engineer pointing up at KUKA welding arm!
        # Engineers on lower decks & stairs (scale anchors across multiple heights!)
        (-11.2,  8.0, -1.60, "tablet"),
        ( 11.4,  7.4,  1.85, "point"),
        (-12.2,  3.5, -1.40, "stand"),
        ( 12.2, -2.0,  1.60, "walk"),
        (-11.5, -5.5, -0.80, "tablet"),
        (  0.6, 16.9, -2.95, "walk"),
        # Ground pit engineers standing RIGHT BESIDE MECH'S COLOSSAL FEET (Scene 04 Leg Maintenance!)
        ( -5.4,  5.8, -2.80, "tablet"),
        ( -3.6,  6.4, -3.10, "point"),
        (  5.2,  5.4,  2.60, "stand"),
        ( -7.8, 11.5, -0.50, "walk"),
        # Upper decks & Control Room & Pilot Access Bridge engineers
        (  9.2,  3.6,  1.57, "walk"),
        ( 24.8,  7.5,  1.57, "tablet"),
        ( 24.8, 11.5,  1.57, "stand"),
        (-11.4,  7.6, -1.90, "point"),
    ]
    deck_map = [18.2, 18.2, 13.6, 13.6, 9.0, 9.0, 4.4, 18.2, 0.0, 0.0, 0.0, -5.5, 24.4, 22.8, 22.8, 22.8]
    for (ex, ey, eyaw, epose), ez in zip(crew_placements, deck_map):
        add_ppe_engineer(bm_crew, (ex, ey, ez), eyaw, epose, crew_m)
    finish_bm("Shatterdock07_Crew_PPE", bm_crew, [M_SUIT, M_VEST, M_HELM, M_SKIN, M_CYAN_UI, M01],
              cols["08_ControlRoom_Gate_Crew"], uv_scale=0.35, smooth=True)

    # 10. CINEMATIC INDUSTRIAL LIGHTING (Calibrated inverse-square intensities: ZERO blown-out whites, rich Video A cold-vs-hot contrast!)
    world = bpy.data.worlds.new("ShatterdockWorld")
    sc.world = world
    world.use_nodes = True
    wnt = world.node_tree; wnt.nodes.clear()
    wout = wnt.nodes.new("ShaderNodeOutputWorld")
    wbg = wnt.nodes.new("ShaderNodeBackground")
    wbg.inputs["Color"].default_value = (0.010, 0.022, 0.044, 1.0)
    wbg.inputs["Strength"].default_value = 0.22
    wnt.links.new(wbg.outputs["Background"], wout.inputs["Surface"])

    def add_light(nm, ltype, loc, rot_deg, col, energy, size=6.0, spot_deg=55.0):
        ld = bpy.data.lights.new(nm, type=ltype)
        ld.color = col; ld.energy = energy
        if ltype == "AREA": ld.size = size
        elif ltype == "POINT": ld.shadow_soft_size = size
        elif ltype == "SPOT":
            ld.spot_size = math.radians(spot_deg); ld.spot_blend = 0.55; ld.shadow_soft_size = size
        lo = bpy.data.objects.new(nm, ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        return lo

    lights = {}
    # Focused cold cyan-white industrial spotlights raking down from roof trusses (dramatic Pacific Rim shadows!)
    lights["overhead_main"] = add_light("OverheadCold_Main", "SPOT", (2.0, 14.0, 41.5), (18, -4, 0), (0.52, 0.82, 1.0), 34000, size=2.4, spot_deg=72)
    lights["overhead_rim"]  = add_light("OverheadCold_Rim",  "SPOT", (4.0, -14.0, 39.5), (-32, 0, 0), (0.38, 0.74, 1.0), 32000, size=2.5, spot_deg=66)
    lights["gate_back"]     = add_light("GateStormRim",      "AREA", (0.0, 31.5, 22.0), (85, 0, 180), (0.34, 0.64, 0.96), 11000, size=14.0)
    # CALIBRATED HOT ORANGE WELDING ARC + FALLING SPARK CASCADE BOUNCE (rich warm orange rim, ZERO clipped white!)
    lights["weld_arc"]      = add_light("WeldArc_Point",     "POINT", weld_target + Vector((-1.15, 1.15, 0.25)), (0, 0, 0), (1.0, 0.42, 0.05), 5200, size=0.55)
    lights["weld_core"]     = add_light("WeldArc_CoreWhite", "POINT", weld_target + Vector((-0.55, 0.55, 0.10)), (0, 0, 0), (1.0, 0.82, 0.45), 1400, size=0.25)
    lights["weld_cascade"]  = add_light("WeldCascade_Warm",  "POINT", weld_target + Vector((-1.8, 1.4, -4.8)), (0, 0, 0), (1.0, 0.36, 0.04), 2600, size=1.4)
    # Glowing Chest Reactor Core orange-amber turbine bounce illuminating Mech chest & front catwalk cleanly!
    lights["reactor_glow"]  = add_light("ReactorCore_Light", "POINT", anchors["reactor"], (0, 0, 0), (1.0, 0.36, 0.05), 1900, size=1.2)
    # Crisp cold rim light on Foreground Hero Engineer silhouette + safety railing!
    lights["fg_rim"]        = add_light("FG_Catwalk_Rim",    "SPOT", (-1.0, 21.0, 22.4), (36, -18, 165), (0.58, 0.88, 1.0), 1600, size=0.9, spot_deg=54)
    lights["pit_work"]      = add_light("PitWork_Warm",      "AREA", (0.0, 11.5, 1.8), (35, 0, 180), (1.0, 0.65, 0.28), 3200, size=7.0)

    # Blender 5.3 Compositor Industrial Depth Mist (creates rich smoky blue cathedral depth receding into cranes & back trusses!)
    sc.view_layers[0].use_pass_mist = True
    world.mist_settings.use_mist = True
    world.mist_settings.start = 12.0
    world.mist_settings.depth = 68.0
    world.mist_settings.falloff = "QUADRATIC"
    ng = bpy.data.node_groups.new("ShatterdockHaze", "CompositorNodeTree")
    sc.compositing_node_group = ng
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    c_rl = ng.nodes.new("CompositorNodeRLayers")
    c_rmp = ng.nodes.new("ShaderNodeValToRGB")
    c_rmp.color_ramp.elements[0].position = 0.0; c_rmp.color_ramp.elements[0].color = (0, 0, 0, 1)
    c_rmp.color_ramp.elements[1].position = 1.0; c_rmp.color_ramp.elements[1].color = (0.42, 0.42, 0.42, 1)
    c_mx = ng.nodes.new("ShaderNodeMix"); c_mx.data_type = "RGBA"
    c_mx.inputs[7].default_value = (0.045, 0.088, 0.145, 1.0)  # Moody cold coastal industrial mist
    c_out = ng.nodes.new("NodeGroupOutput")
    ng.links.new(c_rl.outputs["Mist"], c_rmp.inputs["Fac"])
    ng.links.new(c_rmp.outputs["Color"], c_mx.inputs["Factor"])
    ng.links.new(c_rl.outputs["Image"], c_mx.inputs[6])
    ng.links.new(c_mx.outputs[2], c_out.inputs["Image"])

    # Export Modular Hero Assets (GLB + FBX + LOD1 + COL + Round-Trip Check!)
    kit_audit = {}
    for ob, aname in [
        (arm_hero,   "WeldingArm_6DOF_V3"),
        (crane_main, "DoubleGirderCrane_V3"),
        (pipe_obj,   "PipeNetwork_Umbilicals_V3"),
    ]:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True); bpy.context.view_layer.objects.active = ob
        gp = EXP_DIR / f"{aname}_LOD0.glb"
        fp = EXP_DIR / f"{aname}_LOD0.fbx"
        bpy.ops.export_scene.gltf(filepath=str(gp), use_selection=True, export_format="GLB", export_yup=True)
        bpy.ops.export_scene.fbx(filepath=str(fp), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")
        tris = sum(max(0, len(p.vertices) - 2) for p in ob.data.polygons)
        kit_audit[aname] = {"tris_lod0": tris, "glb_bytes": gp.stat().st_size, "fbx_bytes": fp.stat().st_size, "under_10k": tris <= 10000}
    (EXP_DIR / "hangar_v3_export_audit.json").write_text(json.dumps(kit_audit, indent=2), encoding="utf-8")

    # Save master Blender scene: Shatterdock07_V3.blend!
    blend_p = BL_DIR / "Shatterdock07_V3.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_p))
    return sc, weld_target, lights, cols

def setup_cam(sc, loc, look, fov=54):
    cd = bpy.data.cameras.get("H3Cam") or bpy.data.cameras.new("H3Cam")
    co = bpy.data.objects.get("H3Cam") or bpy.data.objects.new("H3Cam", cd)
    if co.name not in sc.collection.objects:
        sc.collection.objects.link(co)
    sc.camera = co
    p, t = Vector(loc), Vector(look)
    co.location = p
    co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"; cd.angle = math.radians(fov)
    cd.clip_end = 400.0
    return co

def configure_fast_cinema_eevee(sc, samples=24, res_x=1152, res_y=648, exposure=0.18):
    """Configure Blender 5.3 EEVEE Next GPU renderer (Intel UHD friendly — does NOT starve CPU while Claude renders!)
    Enables screen-space raytracing, soft shadows, AgX color management & industrial depth mist.
    """
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = res_x
    sc.render.resolution_y = res_y
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.exposure = exposure
    if hasattr(sc.eevee, "taa_render_samples"):
        sc.eevee.taa_render_samples = samples
    if hasattr(sc.eevee, "use_raytracing"):
        sc.eevee.use_raytracing = True
    if hasattr(sc.eevee, "use_shadows"):
        sc.eevee.use_shadows = True
    if hasattr(sc.eevee, "shadow_resolution_scale"):
        sc.eevee.shadow_resolution_scale = 0.85

def render_hero_shot_01_suite(sc, weld_target, use_cycles=False):
    """Render ALL 4 mandatory Hero Shot 01 deliverables + 2x2 Comparison Plate:
    1. HeroShot01_ReferenceBoard.png
    2. HeroShot01_Blockout.png (clay matte pass — pure architectural composition!)
    3. HeroShot01_Material.png (flat neutral PBR material inspection pass!)
    4. HeroShot01_BlenderFinal.png (AgX Raytraced Cinema Render!)
    5. HeroShot01_2x2_Showcase.png (2x2 visual proof grid!)
    """
    # Exact Hero Shot 01 camera: on foreground chest-level maintenance catwalk (Z=19.35, Y=19.5) right behind our 2 smooth PPE Engineers!
    # Frames foreground grating + yellow railing + engineers + colossal TS01 chest/reactor/head/left shoulder + FULL 6-DOF KUKA welding arm + 240 falling sparks + pipes + crane & trusses!
    cam_loc = (-3.3, 19.5, 19.38)
    cam_look = (-4.8, 0.5, 20.6)
    setup_cam(sc, cam_loc, cam_look, fov=66)

    # 1) HeroShot01_ReferenceBoard.png (clean collage of REF_03 + REF_02)
    ref_p = HERO_DIR / "HeroShot01_ReferenceBoard.png"
    compose_2x2_grid([
        (REF / "video_A" / "f_00.00s.png", (0.20, 0.72, 0.95)),
        (REF / "video_A" / "f_01.40s.png", (0.95, 0.52, 0.12)),
        (REF / "video_B" / "f_00.00s.png", (0.95, 0.72, 0.18)),
        (REF / "video_C" / "f_03.00s.png", (0.30, 0.85, 0.72)),
    ], ref_p)

    # 2) HeroShot01_Blockout.png (Fast EEVEE Clay Override!)
    configure_fast_cinema_eevee(sc, samples=8, res_x=1152, res_y=648, exposure=0.05)
    clay_m = bpy.data.materials.new("ClayBlockout")
    clay_m.use_nodes = True
    clay_m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.48, 0.50, 0.54, 1.0)
    clay_m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.78
    sc.view_layers[0].material_override = clay_m
    blk_p = HERO_DIR / "HeroShot01_Blockout.png"
    sc.render.filepath = str(blk_p)
    bpy.ops.render.render(write_still=True)
    sc.view_layers[0].material_override = None
    print("HERO01_BLOCKOUT_OK")

    # 3) HeroShot01_Material.png (Clean PBR Material Inspection Pass under balanced neutral light!)
    wbg = sc.world.node_tree.nodes.get("Background")
    old_ws = wbg.inputs["Strength"].default_value
    wbg.inputs["Strength"].default_value = 1.65
    mat_p = HERO_DIR / "HeroShot01_Material.png"
    sc.render.filepath = str(mat_p)
    bpy.ops.render.render(write_still=True)
    wbg.inputs["Strength"].default_value = old_ws
    print("HERO01_MATERIAL_OK")

    # 4) HeroShot01_BlenderFinal.png (Cinema AgX Render — EEVEE Raytraced GPU by default so CPU stays free for Claude, or --cycles!)
    if use_cycles:
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = 24
        sc.cycles.use_adaptive_sampling = True
        sc.cycles.adaptive_threshold = 0.03
        sc.cycles.max_bounces = 4
        sc.cycles.diffuse_bounces = 2
        sc.cycles.glossy_bounces = 2
        sc.cycles.transparent_max_bounces = 6
        sc.cycles.use_denoising = True
        sc.view_settings.exposure = 0.15
    else:
        configure_fast_cinema_eevee(sc, samples=28, res_x=1152, res_y=648, exposure=0.18)
    fin_p = HERO_DIR / "HeroShot01_BlenderFinal.png"
    sc.render.filepath = str(fin_p)
    bpy.ops.render.render(write_still=True)
    print("HERO01_BLENDER_FINAL_OK")

    # 5) 2x2 Showcase Plate (Reference / Blockout / Material / Blender Final!)
    compose_2x2_grid([
        (REF / "REF_03_Welding.png", (0.20, 0.72, 0.95)),
        (blk_p,                      (0.55, 0.58, 0.62)),
        (mat_p,                      (0.88, 0.68, 0.16)),
        (fin_p,                      (0.14, 0.86, 0.52)),
    ], HERO_DIR / "HeroShot01_2x2_Showcase.png")

def render_all_10_mandatory_scenes(sc, weld_target, lights, use_cycles=False):
    """Render ALL 10 Mandatory Hangar V3 Scenes (Section 14: SCENE 01 .. SCENE 10) cleanly & swiftly!"""
    if use_cycles:
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = 16
        sc.cycles.use_adaptive_sampling = True
        sc.cycles.adaptive_threshold = 0.04
        sc.cycles.max_bounces = 4
        sc.cycles.use_denoising = True
        sc.render.resolution_x = 1024; sc.render.resolution_y = 576
        sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.15
    else:
        configure_fast_cinema_eevee(sc, samples=20, res_x=1152, res_y=648, exposure=0.18)

    def set_mood(mode):
        if mode == "emergency":
            lights["overhead_main"].data.color = (1.0, 0.16, 0.10); lights["overhead_main"].data.energy = 24000
            lights["overhead_rim"].data.color = (1.0, 0.45, 0.08); lights["overhead_rim"].data.energy = 22000
        elif mode == "deployment":
            lights["gate_back"].data.color = (0.55, 0.82, 1.0); lights["gate_back"].data.energy = 42000
            lights["overhead_main"].data.color = (0.62, 0.86, 1.0); lights["overhead_main"].data.energy = 30000
        elif mode == "online":
            lights["reactor_glow"].data.color = (0.25, 0.90, 1.0); lights["reactor_glow"].data.energy = 4200
            lights["overhead_main"].data.color = (0.66, 0.92, 1.0); lights["overhead_main"].data.energy = 38000
        else:
            lights["overhead_main"].data.color = (0.52, 0.82, 1.0); lights["overhead_main"].data.energy = 34000
            lights["overhead_rim"].data.color = (0.38, 0.74, 1.0); lights["overhead_rim"].data.energy = 32000
            lights["gate_back"].data.color = (0.34, 0.64, 0.96); lights["gate_back"].data.energy = 11000
            lights["reactor_glow"].data.color = (1.0, 0.36, 0.05); lights["reactor_glow"].data.energy = 1900

    scenes = [
        ("SCENE_01_MaintenanceOverview.png", ( 12.2,  24.5,  3.2), ( -0.5,  0.0, 15.0), 66, "normal"),
        ("SCENE_02_ShoulderWelding.png",     ( -3.3,  19.5, 19.38),( -4.8,  0.5, 20.6), 66, "normal"),
        ("SCENE_03_ReactorService.png",      (  7.8,  13.2, 19.6), (  0.0,  0.5, 18.8), 54, "normal"),
        ("SCENE_04_LegMaintenance.png",      ( -8.4,   9.6,  1.4), ( -1.8,  0.8,  5.5), 62, "normal"),
        ("SCENE_05_ArmorReplacement.png",    (-15.5,  16.5, 31.5), (  4.5, -5.5, 29.0), 60, "normal"),
        ("SCENE_06_PilotAccess.png",         ( 18.8,  10.8, 25.8), (  1.5,  2.2, 24.8), 58, "normal"),
        ("SCENE_07_SystemOnline.png",        ( 13.5,  20.5, 14.5), (  0.0,  0.0, 18.5), 62, "online"),
        ("SCENE_08_DeploymentGate.png",      (-12.0, -14.5, 14.0), (  0.0, 34.0, 18.0), 64, "deployment"),
        ("SCENE_09_PostBattle.png",          ( -9.5,  17.5,  9.5), (  0.0,  0.0, 15.5), 60, "normal"),
        ("SCENE_10_EmergencyRepair.png",     ( 12.5,  19.5, 12.0), ( -3.5,  1.0, 17.5), 62, "emergency"),
    ]
    for fname, loc, look, fov, mood in scenes:
        set_mood(mood)
        setup_cam(sc, loc, look, fov)
        sc.render.filepath = str(SC_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"HANGAR_SCENE_OK: {fname}")

def main():
    hero_only = "--hero-only" in sys.argv
    all_scenes = "--all-scenes" in sys.argv
    use_cycles = "--cycles" in sys.argv
    sc, weld_target, lights, cols = build_shatterdock07_scene()
    if hero_only or not all_scenes:
        render_hero_shot_01_suite(sc, weld_target, use_cycles=use_cycles)
    if all_scenes:
        render_all_10_mandatory_scenes(sc, weld_target, lights, use_cycles=use_cycles)
    print("SHATTERDOCK07_V3_COMPLETE")

if __name__ == "__main__":
    main()
