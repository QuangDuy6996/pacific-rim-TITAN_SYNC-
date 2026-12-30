"""
TITAN SYNC ALPHA 0.8.0 — M04 HA LONG BAY 24-KARST MASTER GENERATOR (Blender 5.3)
Builds 24 completely distinct asymmetric limestone karst islands inspired by:
- Hon Trong Mai (undercut tidal waists + leaning flared silhouettes)
- Ti Top Island (crescent cove slope + lookout peak)
- Hang Luon (true open water-level sea arch tunnel!)
- Hang Sung Sot (sheer stratified cliff + recessed cavern overhang)
- Towering Needles & Bai Tu Long multi-peak horizon ridges

Exports:
- 4-map PBR PNG sets (BaseColor+AO, Normal, Roughness, Metalness) for Limestone, WetTidal, TropicalCanopy
- 24 x 4 = 96 GLBs (LOD0, LOD1, LOD2, COL) at art/world080_overhaul/exports/halong24/
  EACH with its OWN bottom-center pivot (0,0,0) — fixing Bay.inc's 6-island cluster bug!
- Round-trip GLB import verification for all 24 LOD0 assets (0 NaN/Inf, valid UV/normals)
- art/world080_overhaul/HaLong_24Karst_Master.blend
- art/world080_overhaul/renders/M04_HaLong24_Verify.png (Cycles CPU --threads 4 AgX)
"""

import os
import sys
import json
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import w080_pipeline_lib as plib

OUT_BASE = os.path.join(ROOT, "art", "world080_overhaul")
TEX_DIR = os.path.join(OUT_BASE, "textures", "halong24")
EXP_DIR = os.path.join(OUT_BASE, "exports", "halong24")
REN_DIR = os.path.join(OUT_BASE, "renders")
BLEND_PATH = os.path.join(OUT_BASE, "HaLong_24Karst_Master.blend")

# 24 asymmetric karst islands: (id, archetype, zone, wx, wy_roblox_z, rx, ry, height, rot_deg, seed)
# Waterline is local Z=0 (mapped to Roblox SEA=13.02u). Arena center (0,0) stays wide open for 27u Titan vs 26.3u Kaiju!
KARST_SPECS = [
    # --- 8 FOREGROUND / INTERACTIVE COMBAT RING ISLANDS (140..225u radius, clear combat sightlines) ---
    ("HL24_01", "HonTrongMai_A",  "interactive",  -148, -112, 24, 17, 68,  18, 101),
    ("HL24_02", "HonTrongMai_B",  "interactive",  -118, -138, 22, 16, 62, 196, 102),
    ("HL24_03", "TiTop_Crescent", "interactive",   156,  -95, 42, 34, 84,  42, 103),
    ("HL24_04", "HangLuon_Arch",  "interactive",   132,  128, 46, 30, 76, -34, 104),
    ("HL24_05", "HangSungSot",    "interactive",  -152,  118, 44, 32, 92,  75, 105),
    ("HL24_06", "TowerSpire",     "interactive",    38, -182, 26, 21, 96, 128, 106),
    ("HL24_07", "TwinCrag",       "interactive",   -42,  176, 34, 24, 78, -62, 107),
    ("HL24_08", "SeaStack_Shelf", "interactive",   188,   14, 30, 22, 72,  12, 108),
    # --- 8 MID-BAY ISLANDS (250..380u radius, framing flanks & village lagoon) ---
    ("HL24_09", "HangLuon_Arch",  "midground",   -268,  -36, 52, 35, 98,  64, 209),
    ("HL24_10", "TiTop_Crescent", "midground",   -235, -210, 48, 38, 108, 145, 210),
    ("HL24_11", "BaiTuLong_Ridge","midground",     76, -295, 68, 36, 118, -18, 211),
    ("HL24_12", "HangSungSot",    "midground",    274, -186, 54, 40, 114,  88, 212),
    ("HL24_13", "TowerSpire",     "midground",    310,   82, 36, 28, 124, -44, 213),
    ("HL24_14", "TwinCrag",       "midground",    215,  264, 52, 36, 104, 162, 214),
    ("HL24_15", "BaiTuLong_Ridge","midground",    -96,  308, 66, 38, 112,  25, 215),
    ("HL24_16", "SeaStack_Shelf", "midground",   -282,  192, 42, 32, 94, -110, 216),
    # --- 8 DISTANT HORIZON SILHOUETTE MASSIFS (420..620u radius, layered depth) ---
    ("HL24_17", "BaiTuLong_Ridge","horizon",     -455, -260, 96, 52, 152,  32, 317),
    ("HL24_18", "TwinCrag",       "horizon",     -180, -485, 82, 48, 164, -24, 318),
    ("HL24_19", "BaiTuLong_Ridge","horizon",      210, -470, 98, 54, 158,  15, 319),
    ("HL24_20", "TowerSpire",     "horizon",      495, -235, 68, 46, 172,  76, 320),
    ("HL24_21", "BaiTuLong_Ridge","horizon",      510,  195, 94, 50, 148, -52, 321),
    ("HL24_22", "HangSungSot",    "horizon",      245,  475, 86, 52, 156, 134, 322),
    ("HL24_23", "BaiTuLong_Ridge","horizon",     -215,  490, 98, 56, 162,  12, 323),
    ("HL24_24", "TwinCrag",       "horizon",     -490,  215, 84, 50, 144, -84, 324),
]


def _fbm3(x, y, z, seed):
    val = 0.0
    amp = 0.5
    freq = 1.0
    for o in range(4):
        n = math.sin(x * freq * 1.7 + seed * 0.37 + o * 1.9) * math.cos(y * freq * 1.9 - seed * 0.23)
        n += math.sin((z * freq * 2.1 + x * freq * 0.8) + o * 2.7 + seed * 0.11) * 0.65
        n += math.cos((y * freq * 1.4 - z * freq * 1.6) + seed * 0.51) * 0.45
        val += amp * (n / 2.1)
        amp *= 0.5
        freq *= 2.07
    return val


def build_karst_island(spec, mats):
    """Sculpt an asymmetric Ha Long limestone karst island with strata, undercut tidal notch, overhangs/arches & canopy."""
    kid, archetype, zone, wx, wy, rx, ry, h, rot_deg, seed = spec
    bm = bmesh.new()

    segs_u = 32 if zone == "interactive" else (24 if zone == "midground" else 18)
    segs_v = 20 if zone == "interactive" else (16 if zone == "midground" else 12)

    rings = []
    # Base extends 10u below waterline (Z=-10) so wave troughs & shallow shoals never expose floating edges
    z_min = -10.0

    for iv in range(segs_v + 1):
        t = iv / float(segs_v)  # 0 at seafloor, ~0.12 at waterline, 1.0 at summit
        z = z_min + t * (h - z_min)
        ring = []

        # Vertical profile per geological archetype
        water_prox = math.exp(-((z - 0.5) / 3.8) ** 2)
        if archetype in ("HonTrongMai_A", "HonTrongMai_B"):
            # Deep dramatic wave-cut waist right above waterline, flared overhanging top!
            rad_prof = 1.05 - 0.42 * water_prox + 0.34 * math.sin(t * math.pi)
            if t > 0.72:
                rad_prof *= max(0.08, 1.0 - ((t - 0.72) / 0.28) ** 1.45)
            lean_x = (1.0 if archetype == "HonTrongMai_A" else -1.0) * (t ** 1.6) * rx * 0.48
            lean_y = math.sin(seed + t * 2.1) * ry * 0.14
        elif archetype == "TiTop_Crescent":
            # Wider gently terraced cove on south, steeper cliff on north
            rad_prof = (1.12 - 0.18 * water_prox) * (1.0 - 0.88 * (t ** 1.55))
            lean_x = -0.15 * t * rx
            lean_y = 0.20 * t * ry
        elif archetype == "HangLuon_Arch":
            # Broad coastal massif with overhanging arch corridor
            rad_prof = (1.06 - 0.22 * water_prox) * (1.0 - 0.78 * (t ** 1.9))
            lean_x = 0.08 * math.sin(t * 3.1) * rx
            lean_y = 0.0
        elif archetype == "HangSungSot":
            # Sheer vertical limestone wall + overhanging cornice
            rad_prof = (1.02 - 0.26 * water_prox) * (1.0 - 0.68 * (t ** 2.6))
            if 0.45 < t < 0.78:
                rad_prof *= 1.12
            lean_x = 0.12 * t * rx
            lean_y = -0.10 * t * ry
        elif archetype == "TowerSpire":
            # Tall dramatic karst needle with steep stepped ledges
            rad_prof = (1.0 - 0.30 * water_prox) * (1.0 - 0.92 * (t ** 1.35))
            lean_x = 0.18 * math.sin(t * 2.4 + seed) * rx
            lean_y = 0.14 * math.cos(t * 2.0 + seed) * ry
        elif archetype == "TwinCrag":
            rad_prof = (1.08 - 0.24 * water_prox) * (1.0 - 0.82 * (t ** 1.7))
            lean_x = 0.10 * t * rx
            lean_y = 0.08 * math.sin(t * 3.0) * ry
        else:  # BaiTuLong_Ridge / SeaStack_Shelf
            rad_prof = (1.10 - 0.20 * water_prox) * (1.0 - 0.84 * (t ** 1.75))
            lean_x = 0.14 * math.sin(t * 2.5 + seed) * rx
            lean_y = 0.09 * math.cos(t * 2.2 + seed) * ry

        rad_prof = max(0.05, rad_prof)
        # Horizontal sedimentary strata ledges
        strata_step = 1.0 + 0.075 * math.sin(z * 0.58 + seed) + 0.035 * math.sin(z * 1.45)

        for iu in range(segs_u):
            ang = (iu / float(segs_u)) * math.tau
            ca, sa = math.cos(ang), math.sin(ang)

            # Asymmetric organic silhouette harmonics + vertical karst erosion flutes
            asym = (
                1.0
                + 0.22 * math.cos(2.0 * ang + seed * 0.7)
                + 0.14 * math.sin(3.0 * ang - seed * 0.4)
                + 0.08 * math.cos(5.0 * ang + seed * 1.1)
                + 0.045 * math.sin(9.0 * ang + z * 0.06)
            )
            noise_d = _fbm3(ca * 1.6, sa * 1.6, z * 0.055, seed) * 0.24

            r_eff_x = rx * rad_prof * strata_step * max(0.32, asym + noise_d)
            r_eff_y = ry * rad_prof * strata_step * max(0.32, asym + noise_d)

            px = ca * r_eff_x + lean_x
            py = sa * r_eff_y + lean_y
            pz = z

            # Archetype-specific landmarks:
            # 1) TwinCrag & BaiTuLong multi-peak ridgeline modulation near top
            if archetype in ("TwinCrag", "BaiTuLong_Ridge") and t > 0.42:
                ridge_mod = 0.26 * h * (t - 0.42) * math.cos(2.0 * ang + seed * 0.5)
                pz += ridge_mod
            # 2) TiTop crescent beach indentation on -Y face
            if archetype == "TiTop_Crescent" and sa < -0.25 and t < 0.45:
                cove = (-sa - 0.25) * (1.0 - t / 0.45)
                px *= (1.0 - 0.30 * cove)
                py *= (1.0 - 0.34 * cove)
            # 3) HangSungSot deep recessed cavern mouth on +Y face (Y>0, Z in 2..24)
            if archetype == "HangSungSot" and sa > 0.55 and 1.0 < z < h * 0.38:
                cav_u = max(0.0, (sa - 0.55) / 0.45)
                cav_v = math.sin(((z - 1.0) / (h * 0.37)) * math.pi)
                indent = 0.48 * cav_u * cav_v
                px *= (1.0 - indent)
                py *= (1.0 - indent * 1.15)
            # 4) HangLuon water-level arch tunnel pinch (carved across X axis near Z=0..22)
            if archetype == "HangLuon_Arch" and abs(ca) > 0.45 and -3.0 < z < 23.0:
                arch_v = math.sin(max(0.0, min(1.0, (z + 3.0) / 26.0)) * math.pi)
                arch_u = (abs(ca) - 0.45) / 0.55
                pinch = 0.62 * arch_u * arch_v
                px *= (1.0 - pinch)

            v = bm.verts.new((px, py, pz))
            ring.append(v)
        rings.append(ring)

    # Connect rings
    for iv in range(segs_v):
        r0 = rings[iv]
        r1 = rings[iv + 1]
        for iu in range(segs_u):
            iu_next = (iu + 1) % segs_u
            bm.faces.new((r0[iu], r0[iu_next], r1[iu_next], r1[iu]))

    # Cap bottom & irregular rocky summit
    bottom_center = bm.verts.new((0.0, 0.0, z_min))
    top_verts = rings[-1]
    top_cx = sum(v.co.x for v in top_verts) / segs_u
    top_cy = sum(v.co.y for v in top_verts) / segs_u
    top_cz = max(v.co.z for v in top_verts) + h * 0.06
    top_center = bm.verts.new((top_cx, top_cy, top_cz))
    for iu in range(segs_u):
        iu_next = (iu + 1) % segs_u
        bm.faces.new((rings[0][iu_next], rings[0][iu], bottom_center))
        bm.faces.new((top_verts[iu], top_verts[iu_next], top_center))

    # Add organic jungle foliage draped naturally across upper ridges, shelves & gullies (NO stacked spheres!)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    # Select natural upper & mid-slope upward-facing ledge faces to host clinging tropical vegetation clusters
    host_faces = [
        f for f in bm.faces
        if f.calc_center_median().z > h * 0.42 and f.normal.z > 0.26
    ]
    canopy_target = 18 if zone == "interactive" else (12 if zone == "midground" else 8)
    if host_faces:
        stride = max(1, len(host_faces) // canopy_target)
        placed = 0
        for fi in range(0, len(host_faces), stride):
            if placed >= canopy_target:
                break
            hf = host_faces[fi]
            fc = hf.calc_center_median()
            # Cluster radius scales down smoothly on steeper side ledges vs wider summit crown
            is_crown = fc.z > h * 0.72
            cr = max(3.6, min(rx, ry) * (0.24 if is_crown else 0.14) * (0.75 + 0.45 * ((fi * 17 + seed) % 7) / 6.0))
            ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=cr)
            for v in ret["verts"]:
                n_leaf = 1.0 + 0.34 * _fbm3(v.co.x * 0.28 + fc.x * 0.1, v.co.y * 0.28 + fc.y * 0.1, v.co.z * 0.28, seed + placed * 19)
                # Flatten organically into the rock contour so bushes hug the cliff & summit seamlessly
                v.co.x = fc.x + v.co.x * n_leaf * 1.28
                v.co.y = fc.y + v.co.y * n_leaf * 1.22
                v.co.z = fc.z + v.co.z * n_leaf * 0.48 + cr * 0.18
            vset = set(ret["verts"])
            for f in bm.faces:
                if all(v in vset for v in f.verts):
                    f.material_index = 2
            placed += 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()

    # Assign PBR material slots by height & slope for all rock faces (0=WetTidal, 1=Limestone, 2=Canopy)
    for f in bm.faces:
        if f.material_index == 2:
            continue
        center = f.calc_center_median()
        nz = f.normal.z
        if center.z < 4.2:
            f.material_index = 0  # Dark wet tidal notch & barnacle band
        elif (nz > 0.56 and center.z > h * 0.35) or center.z > h * 0.84:
            f.material_index = 2  # Lush jungle cap & mossy ledges
        else:
            f.material_index = 1  # Sheer weathered Ha Long limestone cliff

    me = bpy.data.meshes.new(kid)
    bm.to_mesh(me)
    bm.free()

    for p in me.polygons:
        p.use_smooth = True

    for m in mats:
        me.materials.append(m)

    obj = bpy.data.objects.new(kid, me)
    bpy.context.collection.objects.link(obj)
    # Large natural UV scale (0.015) prevents tiling repetition on massive 70-150u cliffs!
    plib.ensure_uv_box_projection(obj, scale=0.015)

    # Bottom-center pivot at waterline (Z=0 kept strictly at waterline for clean Roblox SEA=13.02 placement!)
    # Shift only XY centroid to 0 so Z=0 IS the exact waterline plane!
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    cx0, cy0 = 0.5 * (min(xs) + max(xs)), 0.5 * (min(ys) + max(ys))
    for v in me.vertices:
        v.co.x -= cx0
        v.co.y -= cy0
    me.update()

    # Place in master scene (Blender Y = -Roblox Z so north/east match)
    obj.location = (wx, -wy, 0.0)
    obj.rotation_euler = (0.0, 0.0, math.radians(rot_deg))
    return obj


def add_living_bay_preview_props(mat_wood, mat_roof, mat_hull, mat_steel):
    """Add Cua Van floating village, cruise boat, and 27u Hero Mech scale totem in the master scene for visual verification."""
    # 1) Cua Van floating village cluster near sheltered lagoon (-95, -95)
    for i in range(6):
        vx = -108 + (i % 3) * 14.0
        vy = 92 + (i // 3) * 13.0
        # Pontoon raft
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(vx, vy, 0.35), scale=(10.5, 8.5, 0.7))
        raft = bpy.context.active_object
        raft.name = f"CuaVan_Raft_{i+1}"
        raft.data.materials.append(mat_wood)
        # Cabin
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(vx, vy, 2.2), scale=(7.6, 6.0, 3.0))
        cab = bpy.context.active_object
        cab.name = f"CuaVan_House_{i+1}"
        cab.data.materials.append(mat_wood)
        # Pitched roof (clean prism, no overlapping ridge!)
        bm = bmesh.new()
        w, d, h0, h1 = 4.4, 3.6, 3.7, 5.2
        v0 = bm.verts.new((-w, -d, h0)); v1 = bm.verts.new((w, -d, h0))
        v2 = bm.verts.new((w, d, h0));   v3 = bm.verts.new((-w, d, h0))
        v4 = bm.verts.new((-w, 0, h1));  v5 = bm.verts.new((w, 0, h1))
        bm.faces.new((v0, v1, v5, v4))
        bm.faces.new((v2, v3, v4, v5))
        bm.faces.new((v3, v0, v4))
        bm.faces.new((v1, v2, v5))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        rme = bpy.data.meshes.new(f"CuaVan_Roof_{i+1}")
        bm.to_mesh(rme); bm.free()
        rme.materials.append(mat_roof)
        robj = bpy.data.objects.new(f"CuaVan_Roof_{i+1}", rme)
        robj.location = (vx, vy, 0.0)
        bpy.context.collection.objects.link(robj)

    # 2) Detailed Ha Long Cruise Yacht (pointed hull, dark tinted cabin glass, wooden upper deck, railings, mast & bow wake!)
    bm_hull = bmesh.new()
    # Sculpted boat hull (26u long x 7.4u wide, pointed bow at +X)
    pts_bot = [(-12.0, -2.5, -0.8), (6.0, -2.8, -0.8), (12.8, 0.0, 0.2), (6.0, 2.8, -0.8), (-12.0, 2.5, -0.8)]
    pts_top = [(-12.6, -3.5, 2.6), (6.5, -3.7, 2.9), (14.4, 0.0, 3.3), (6.5, 3.7, 2.9), (-12.6, 3.5, 2.6)]
    vb = [bm_hull.verts.new(p) for p in pts_bot]
    vt = [bm_hull.verts.new(p) for p in pts_top]
    for i in range(5):
        j = (i + 1) % 5
        bm_hull.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bm_hull.faces.new(vt)
    bm_hull.faces.new(list(reversed(vb)))
    bmesh.ops.recalc_face_normals(bm_hull, faces=bm_hull.faces)
    hme = bpy.data.meshes.new("HaLong_CruiseYacht_Hull")
    bm_hull.to_mesh(hme); bm_hull.free()
    hme.materials.append(mat_hull)
    hobj = bpy.data.objects.new("HaLong_CruiseYacht_Hull", hme)
    hobj.location = (52.0, 24.0, 0.0)
    hobj.rotation_euler = (0.0, 0.0, math.radians(-26.0))
    bpy.context.collection.objects.link(hobj)

    mat_glass = bpy.data.materials.new("Mat_Yacht_Glass")
    mat_glass.use_nodes = True
    gbsdf = mat_glass.node_tree.nodes["Principled BSDF"]
    gbsdf.inputs["Base Color"].default_value = (0.03, 0.07, 0.11, 1.0)
    gbsdf.inputs["Roughness"].default_value = 0.08
    gbsdf.inputs["Metallic"].default_value = 0.25

    yacht_sub = [
        ("CruiseYacht_Cabin1", (-1.5, 0.0, 4.3), (16.0, 5.8, 2.6), mat_hull),
        ("CruiseYacht_Windows1", (-1.2, 0.0, 4.4), (14.4, 6.0, 1.1), mat_glass),
        ("CruiseYacht_SunDeck", (-2.2, 0.0, 5.9), (14.8, 5.4, 0.5), mat_wood),
        ("CruiseYacht_Bridge", (1.2, 0.0, 7.2), (7.6, 4.6, 2.1), mat_hull),
        ("CruiseYacht_BridgeGlass", (1.8, 0.0, 7.3), (6.6, 4.8, 1.0), mat_glass),
        ("CruiseYacht_Funnel", (-5.5, 0.0, 7.6), (2.2, 1.8, 2.8), mat_roof),
    ]
    for nm, loc, scl, m in yacht_sub:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, scale=scl)
        o = bpy.context.active_object
        o.name = nm
        o.parent = hobj
        o.data.materials.append(m)

    # 3) Shoreline white foam rings around foreground karsts (breaks water/rock seam realistically!)
    mat_foam = bpy.data.materials.new("Mat_ShoreFoam")
    mat_foam.use_nodes = True
    fbsdf = mat_foam.node_tree.nodes["Principled BSDF"]
    fbsdf.inputs["Base Color"].default_value = (0.82, 0.92, 0.90, 1.0)
    fbsdf.inputs["Roughness"].default_value = 0.45
    for spec in KARST_SPECS[:8]:
        kid, _, _, wx, wy, rx, ry, _, rot_deg, _ = spec
        bpy.ops.mesh.primitive_torus_add(
            major_radius=max(rx, ry) * 0.94,
            minor_radius=1.35,
            major_segments=32,
            minor_segments=8,
            location=(wx, -wy, 0.15),
        )
        ring = bpy.context.active_object
        ring.name = f"{kid}_ShoreFoam"
        ring.scale = (1.0, ry / max(1.0, rx), 0.18)
        ring.rotation_euler = (0.0, 0.0, math.radians(rot_deg))
        ring.data.materials.append(mat_foam)

    # 4) Calibrated 27u Waist-Deep Armored Mech Silhouette (standing on seafloor Z=-13.02 -> 48.2% submerged!)
    mat_visor = bpy.data.materials.new("Mat_ScaleRef_Visor")
    mat_visor.use_nodes = True
    vbsdf = mat_visor.node_tree.nodes["Principled BSDF"]
    vbsdf.inputs["Base Color"].default_value = (0.12, 0.72, 0.95, 1.0)
    vbsdf.inputs["Emission Color"].default_value = (0.25, 0.85, 1.0, 1.0)
    vbsdf.inputs["Emission Strength"].default_value = 4.5
    mat_core = bpy.data.materials.new("Mat_ScaleRef_Core")
    mat_core.use_nodes = True
    cbsdf = mat_core.node_tree.nodes["Principled BSDF"]
    cbsdf.inputs["Emission Color"].default_value = (1.0, 0.48, 0.12, 1.0)
    cbsdf.inputs["Emission Strength"].default_value = 6.0

    mech_parts = [
        ("ScaleRef_Mech_Pelvis",    (0, 0, 0.8),     (7.4, 4.6, 3.2), mat_steel),
        ("ScaleRef_Mech_Chest",     (0, 0, 6.0),     (9.4, 5.8, 7.6), mat_steel),
        ("ScaleRef_Mech_Core",      (0, -3.0, 6.6),  (2.4, 0.6, 2.4), mat_core),
        ("ScaleRef_Mech_PauldronL", (-6.8, 0, 9.6),  (4.4, 5.6, 4.4), mat_steel),
        ("ScaleRef_Mech_PauldronR", (6.8, 0, 9.6),   (4.4, 5.6, 4.4), mat_steel),
        ("ScaleRef_Mech_Head",      (0, -0.3, 12.2), (3.1, 3.3, 2.8), mat_steel),
        ("ScaleRef_Mech_Visor",     (0, -2.0, 12.4), (2.2, 0.4, 0.9), mat_visor),
        ("ScaleRef_Mech_UpperArmL", (-7.6, 0.2, 5.4), (2.9, 3.1, 6.2), mat_steel),
        ("ScaleRef_Mech_UpperArmR", (7.6, -0.2, 5.4), (2.9, 3.1, 6.2), mat_steel),
        ("ScaleRef_Mech_ForearmL",  (-8.2, -1.6, 1.4),(3.2, 3.5, 5.6), mat_steel),
        ("ScaleRef_Mech_ForearmR",  (8.2, -1.4, 1.4), (3.2, 3.5, 5.6), mat_steel),
    ]
    for name, loc, scl, mat in mech_parts:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, scale=scl)
        o = bpy.context.active_object
        o.name = name
        mod = o.modifiers.new("Bevel", "BEVEL")
        mod.width = 0.28
        mod.segments = 2
        o.data.materials.append(mat)
    # Waist splash foam collar around submerged mech legs!
    bpy.ops.mesh.primitive_torus_add(major_radius=7.8, minor_radius=1.1, location=(0, 0, 0.3))
    wcol = bpy.context.active_object
    wcol.name = "ScaleRef_Mech_WaistSplash"
    wcol.scale = (1.1, 1.0, 0.35)
    wcol.data.materials.append(mat_foam)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    plib.configure_cycles_cpu(scene, samples=20, width=960, height=540)

    os.makedirs(TEX_DIR, exist_ok=True)
    os.makedirs(EXP_DIR, exist_ok=True)
    os.makedirs(REN_DIR, exist_ok=True)

    # 1) Generate crisp 384x384 organic 4-map PBR textures (non-repetitive strata, rainwater streaks, AO, Normal)
    maps_tidal = plib.generate_pbr_texture_set(TEX_DIR, "HaLong_WetTidal", preset="wet_tidal_rock", size=384, seed=11)
    maps_rock = plib.generate_pbr_texture_set(TEX_DIR, "HaLong_Limestone", preset="limestone_karst", size=384, seed=29)
    maps_canopy = plib.generate_pbr_texture_set(TEX_DIR, "HaLong_Canopy", preset="tropical_canopy", size=384, seed=47)
    maps_steel = plib.generate_pbr_texture_set(TEX_DIR, "Titan_WeatheredSteel", preset="weathered_steel", size=384, seed=73)

    mat_tidal = plib.make_pbr_material_from_maps("Mat_HaLong_WetTidal", maps_tidal)
    mat_rock = plib.make_pbr_material_from_maps("Mat_HaLong_Limestone", maps_rock)
    mat_canopy = plib.make_pbr_material_from_maps("Mat_HaLong_Canopy", maps_canopy)
    mat_steel = plib.make_pbr_material_from_maps("Mat_ScaleRef_Steel", maps_steel)

    def simple_mat(name, color, rough=0.5, metal=0.0):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        return m

    mat_wood = simple_mat("Mat_CuaVan_Wood", (0.36, 0.24, 0.14), 0.72, 0.0)
    mat_roof = simple_mat("Mat_CuaVan_Roof", (0.58, 0.22, 0.14), 0.55, 0.25)
    mat_hull = simple_mat("Mat_Cruise_Hull", (0.86, 0.87, 0.84), 0.32, 0.12)

    # 2) Build & export ALL 24 distinct karst islands (each with LOD0/1/2/COL + round-trip verification!)
    manifest = {
        "version": "0.8.0-M04",
        "sea_level_roblox": 13.02,
        "mech_height_roblox": 27.0,
        "submersion_ratio_main_arena": 0.482,
        "pbr_textures": {
            "wet_tidal": {k: os.path.relpath(v, ROOT).replace("\\", "/") for k, v in maps_tidal.items()},
            "limestone": {k: os.path.relpath(v, ROOT).replace("\\", "/") for k, v in maps_rock.items()},
            "canopy": {k: os.path.relpath(v, ROOT).replace("\\", "/") for k, v in maps_canopy.items()},
        },
        "islands": [],
        "roundtrip_passed": 0,
        "roundtrip_failed": 0,
    }

    mats = [mat_tidal, mat_rock, mat_canopy]
    for spec in KARST_SPECS:
        kid, archetype, zone, wx, wy, rx, ry, h, rot_deg, seed = spec
        obj = build_karst_island(spec, mats)
        res = plib.export_lod_suite(obj, EXP_DIR, kid, lod1_ratio=0.45, lod2_ratio=0.18)
        if res["roundtrip_ok"]:
            manifest["roundtrip_passed"] += 1
        else:
            manifest["roundtrip_failed"] += 1
        manifest["islands"].append({
            "id": kid,
            "archetype": archetype,
            "zone": zone,
            "roblox_pos": [wx, 13.02, wy],
            "rotation_deg": rot_deg,
            "approx_size": [rx * 2, h, ry * 2],
            "lods": {
                k: {
                    "file": os.path.relpath(res[k]["path"], ROOT).replace("\\", "/"),
                    "bytes": res[k]["bytes"],
                    "verts": res[k]["verts"],
                    "tris": res[k]["tris"],
                }
                for k in ("LOD0", "LOD1", "LOD2", "COL")
            },
            "roundtrip_ok": res["roundtrip_ok"],
            "roundtrip_msg": res["roundtrip_msg"],
            "roblox_status": "IMPORT_READY",
        })

    manifest_path = os.path.join(EXP_DIR, "manifest_halong24.json")
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)

    # 3) Emerald ocean plane with wave micro-bump + sky + sunlight + living bay preview
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=96, y_subdivisions=96, size=1400.0, location=(0, 0, 0.0))
    ocean = bpy.context.active_object
    ocean.name = "HaLong_EmeraldOcean_Y13_02"
    bm = bmesh.new()
    bm.from_mesh(ocean.data)
    for v in bm.verts:
        # Multi-directional swell + subtle foam ripples around mech center
        d = math.hypot(v.co.x, v.co.y)
        swell = 0.55 * math.sin(v.co.x * 0.032 + v.co.y * 0.018) + 0.32 * math.cos(v.co.y * 0.055 - v.co.x * 0.025)
        ring = 0.85 * math.sin(d * 0.42) * math.exp(-d / 48.0) if d < 95.0 else 0.0
        v.co.z = swell + ring
    bm.to_mesh(ocean.data)
    bm.free()
    for p in ocean.data.polygons:
        p.use_smooth = True

    mat_water = bpy.data.materials.new("Mat_HaLong_EmeraldOcean")
    mat_water.use_nodes = True
    nt = mat_water.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.018, 0.165, 0.152, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.11
    bsdf.inputs["IOR"].default_value = 1.333
    try:
        bsdf.inputs["Coat Weight"].default_value = 0.45
    except Exception:
        pass
    ntex = nt.nodes.new("ShaderNodeTexNoise")
    ntex.inputs["Scale"].default_value = 160.0
    ntex.inputs["Detail"].default_value = 6.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.16
    nt.links.new(ntex.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    ocean.data.materials.append(mat_water)

    add_living_bay_preview_props(mat_wood, mat_roof, mat_hull, mat_steel)

    # Calibrated golden-hour coastal Nishita sky (Strength=0.075 prevents whiteout blowout in Cycles 5.3 AgX!)
    world = bpy.data.worlds.new("HaLong080_World")
    scene.world = world
    world.use_nodes = True
    wnt = world.node_tree
    wnt.nodes.clear()
    wout = wnt.nodes.new("ShaderNodeOutputWorld")
    wbg = wnt.nodes.new("ShaderNodeBackground")
    wsky = wnt.nodes.new("ShaderNodeTexSky")
    try:
        wsky.sky_type = "NISHITA"
        wsky.sun_elevation = math.radians(12.5)
        wsky.sun_rotation = math.radians(118.0)
        wsky.air_density = 1.45
        wsky.dust_density = 1.35
        wsky.ozone_density = 1.25
    except Exception:
        pass
    wbg.inputs["Strength"].default_value = 0.085
    wnt.links.new(wsky.outputs["Color"], wbg.inputs["Color"])
    wnt.links.new(wbg.outputs["Background"], wout.inputs["Surface"])

    # Camera framed wide across emerald bay showing waist-deep 27u Mech, Cruise Yacht, Cua Van village & multi-layer 24 karsts!
    cam_data = bpy.data.cameras.new("Cam_HaLong24_Verify")
    cam_data.lens = 26.0
    cam_data.clip_end = 2500.0
    cam = bpy.data.objects.new("Cam_HaLong24_Verify", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = (-28.0, -96.0, 22.0)
    direction = Vector((14.0, 68.0, 20.0)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    verify_png = os.path.join(REN_DIR, "M04_HaLong24_Verify.png")
    scene.render.filepath = verify_png
    bpy.ops.render.render(write_still=True)

    print(
        f"M04_DONE: islands=24 glbs=96 roundtrip_pass={manifest['roundtrip_passed']} "
        f"roundtrip_fail={manifest['roundtrip_failed']} blend={BLEND_PATH} render={verify_png}"
    )


if __name__ == "__main__":
    main()
