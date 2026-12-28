"""M21-M31: TITAN SYNC — HA LONG BAY REBUILD V2 (Natural Sculpted Limestone Karst + Sunrise Mist + Game-Ready Exports)
Eliminates ALL rectangular box islands and flat green foliage slabs!
Features:
- 12 Sculpted Hero Karst Islands + 20 Sculpted Secondary/Far Karst Islands (32 unique organic meshes):
  asymmetric multi-lobe silhouettes, marine undercut wave-cut base notches (24%-38% pinch at waterline),
  steep vertical fluted dissolution cliffs, jagged multi-peak ridges, natural sea caves & arches!
- Sculpted Hon Trong Mai (Rooster & Hen Rocks) on narrow wave-eroded pedestals with tilted beaks.
- True 3D clustered tropical vegetation placed strictly by slope normal (normal.z > 0.36) & altitude.
- Height-blended karst PBR shader (wet dark intertidal zone -> stratified limestone -> mossy ledges).
- Multi-scale wave-normal emerald bay water with depth gradient, shoreline foam & Leviathan V-wake.
- Cua Van-style floating fishing village (pontoon barrel rafts, pitched tin roofs, catwalks, warm lights),
  wooden traditional Ha Long junk boats with curved ribbed russet sails, fishing sampans, channel buoys,
  floating dock, human scale figures, and dark mech proxy standing in shallow water.
- Atmospheric sunrise mist pass (Compositor depth-fog + subtle golden glare) separating Near/Mid/Far layers!
Outputs:
- art/world_rebuild_v2/blender/HaLong_Rebuild_V2.blend + 6 Cycles renders (1152x648)
- art/world_rebuild_v2/exports/halong/*.glb + *.fbx + round-trip audit JSON
- art/world_rebuild_v2/before_after/HaLong_Before_After.png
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
EXP_DIR = V2 / "exports" / "halong"
BA_DIR = V2 / "before_after"
OLD_DIR = ROOT.parent / "World050_4ee7339"
for d in (BL_DIR, EXP_DIR, BA_DIR):
    d.mkdir(parents=True, exist_ok=True)

def r2b(x, y, z):
    """Roblox (X, Y_up, Z_south) -> Blender (X, -Z_north, Y_up)."""
    return Vector((x, -z, y))

def make_karst_rock_material():
    """Height- & slope-blended Ha Long Karst Limestone PBR Shader:
    - Z < 5.5u: dark wet intertidal wave-notch limestone with low roughness & algal tint
    - Z >= 5.5u: stratified weathered grey-warm limestone using v2_karst_limestone PBR maps
    - Upward slopes (Normal.Z > 0.55 & Z > 8u): organic mossy limestone blend
    """
    m = bpy.data.materials.new("V2_HaLong_Karst_Master")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0, 1.0, 1.0)
    nt.links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])

    def load_img(fname, non_color=False):
        img = bpy.data.images.load(str(TEX_DIR / fname), check_existing=True)
        if non_color:
            img.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        nt.links.new(mapping.outputs["Vector"], n.inputs["Vector"])
        return n

    t_alb = load_img("v2_karst_limestone_albedo.png", False)
    t_nrm = load_img("v2_karst_limestone_normal.png", True)
    t_rgh = load_img("v2_karst_limestone_rough.png", True)

    # Procedural macro variation so no two cliffs look identical
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep_pos = nt.nodes.new("ShaderNodeSeparateXYZ")
    sep_nrm = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geom.outputs["Position"], sep_pos.inputs["Vector"])
    nt.links.new(geom.outputs["Normal"], sep_nrm.inputs["Vector"])

    macro_noise = nt.nodes.new("ShaderNodeTexNoise")
    macro_noise.inputs["Scale"].default_value = 0.035
    macro_noise.inputs["Detail"].default_value = 6.0
    nt.links.new(geom.outputs["Position"], macro_noise.inputs["Vector"])

    # 1) Intertidal wet base factor: Z in [0..6.5] -> 1 at waterline, 0 above 6.5
    wet_map = nt.nodes.new("ShaderNodeMapRange")
    wet_map.clamp = True
    wet_map.inputs["From Min"].default_value = 0.8
    wet_map.inputs["From Max"].default_value = 7.2
    wet_map.inputs["To Min"].default_value = 1.0
    wet_map.inputs["To Max"].default_value = 0.0
    nt.links.new(sep_pos.outputs["Z"], wet_map.inputs["Value"])

    # 2) Upward moss & jungle-crown factor: Normal.Z > 0.35 OR upper limestone shoulders
    moss_map = nt.nodes.new("ShaderNodeMapRange")
    moss_map.clamp = True
    moss_map.inputs["From Min"].default_value = 0.32
    moss_map.inputs["From Max"].default_value = 0.70
    moss_map.inputs["To Min"].default_value = 0.0
    moss_map.inputs["To Max"].default_value = 0.90
    nt.links.new(sep_nrm.outputs["Z"], moss_map.inputs["Value"])

    # Modulate limestone albedo with macro stone warmth/coolness
    macro_ramp = nt.nodes.new("ShaderNodeValToRGB")
    macro_ramp.color_ramp.elements[0].position = 0.25
    macro_ramp.color_ramp.elements[0].color = (0.62, 0.66, 0.64, 1.0)
    macro_ramp.color_ramp.elements[1].position = 0.78
    macro_ramp.color_ramp.elements[1].color = (1.15, 1.10, 0.98, 1.0)
    nt.links.new(macro_noise.outputs["Fac"], macro_ramp.inputs["Fac"])

    mix_macro = nt.nodes.new("ShaderNodeMix")
    mix_macro.data_type = "RGBA"
    mix_macro.blend_type = "MULTIPLY"
    mix_macro.inputs["Factor"].default_value = 0.65
    nt.links.new(t_alb.outputs["Color"], mix_macro.inputs[6])
    nt.links.new(macro_ramp.outputs["Color"], mix_macro.inputs[7])

    # Blend moss on upward faces
    mix_moss = nt.nodes.new("ShaderNodeMix")
    mix_moss.data_type = "RGBA"
    mix_moss.inputs[7].default_value = (0.065, 0.145, 0.068, 1.0)
    nt.links.new(moss_map.outputs["Result"], mix_moss.inputs["Factor"])
    nt.links.new(mix_macro.outputs[2], mix_moss.inputs[6])

    # Darken & tint wet intertidal wave-cut zone
    mix_wet = nt.nodes.new("ShaderNodeMix")
    mix_wet.data_type = "RGBA"
    mix_wet.inputs[7].default_value = (0.045, 0.068, 0.062, 1.0)
    nt.links.new(wet_map.outputs["Result"], mix_wet.inputs["Factor"])
    nt.links.new(mix_moss.outputs[2], mix_wet.inputs[6])
    nt.links.new(mix_wet.outputs[2], bsdf.inputs["Base Color"])

    # Roughness: wet intertidal zone = 0.24 glossy wet rock, dry cliff = texture roughness
    mix_rgh = nt.nodes.new("ShaderNodeMix")
    mix_rgh.data_type = "FLOAT"
    mix_rgh.inputs[3].default_value = 0.24
    nt.links.new(wet_map.outputs["Result"], mix_rgh.inputs["Factor"])
    nt.links.new(t_rgh.outputs["Color"], mix_rgh.inputs[2])
    nt.links.new(mix_rgh.outputs[0], bsdf.inputs["Roughness"])

    # Normal: combine limestone texture normal + subtle macro procedural rock bump!
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 1.25
    nt.links.new(t_nrm.outputs["Color"], nmap.inputs["Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    bump.inputs["Distance"].default_value = 0.8
    nt.links.new(macro_noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(nmap.outputs["Normal"], bump.inputs["Normal"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m

def make_emerald_ocean_material():
    """Ha Long Bay Multi-Scale Emerald Water Shader:
    - Depth color shift from turquoise-jade shallow lagoon -> deep emerald channel -> misty teal far horizon
    - Dual-scale wave normal maps for wind ripples & gentle bay swell
    """
    m = bpy.data.materials.new("V2_HaLong_EmeraldOcean")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Roughness"].default_value = 0.065
    bsdf.inputs["IOR"].default_value = 1.333
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.62
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = 0.35
        bsdf.inputs["Coat Roughness"].default_value = 0.04

    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geom.outputs["Position"], sep.inputs["Vector"])

    # Shallow turquoise near south dock/village (Y_bl < -40) -> deep emerald in mid bay -> dark jade far north
    depth_map = nt.nodes.new("ShaderNodeMapRange")
    depth_map.clamp = True
    depth_map.inputs["From Min"].default_value = -145.0
    depth_map.inputs["From Max"].default_value = 260.0
    depth_map.inputs["To Min"].default_value = 0.0
    depth_map.inputs["To Max"].default_value = 1.0
    nt.links.new(sep.outputs["Y"], depth_map.inputs["Value"])

    # Add subtle organic current variation to emerald tint
    cur_n = nt.nodes.new("ShaderNodeTexNoise")
    cur_n.inputs["Scale"].default_value = 0.008
    cur_n.inputs["Detail"].default_value = 4.0
    nt.links.new(geom.outputs["Position"], cur_n.inputs["Vector"])

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.024, 0.205, 0.175, 1.0)  # Shallow luminous jade-emerald
    e1 = ramp.color_ramp.elements.new(0.45)
    e1.color = (0.014, 0.135, 0.125, 1.0)  # Classic Ha Long emerald green
    ramp.color_ramp.elements[2].position = 1.0
    ramp.color_ramp.elements[2].color = (0.010, 0.088, 0.105, 1.0)  # Deep bay jade-teal
    nt.links.new(depth_map.outputs["Result"], ramp.inputs["Fac"])

    mix_col = nt.nodes.new("ShaderNodeMix")
    mix_col.data_type = "RGBA"
    mix_col.blend_type = "MULTIPLY"
    mix_col.inputs["Factor"].default_value = 0.25
    mix_col.inputs[7].default_value = (0.75, 1.05, 0.96, 1.0)
    nt.links.new(ramp.outputs["Color"], mix_col.inputs[6])
    nt.links.new(mix_col.outputs[2], bsdf.inputs["Base Color"])

    # Dual-scale rotated wave normal maps
    tc = nt.nodes.new("ShaderNodeTexCoord")
    map1 = nt.nodes.new("ShaderNodeMapping")
    map1.inputs["Scale"].default_value = (34.0, 34.0, 1.0)
    nt.links.new(tc.outputs["UV"], map1.inputs["Vector"])

    map2 = nt.nodes.new("ShaderNodeMapping")
    map2.inputs["Scale"].default_value = (92.0, 92.0, 1.0)
    map2.inputs["Rotation"].default_value = (0.0, 0.0, 0.72)
    nt.links.new(tc.outputs["UV"], map2.inputs["Vector"])

    img_n = bpy.data.images.load(str(TEX_DIR / "v2_ocean_normal.png"), check_existing=True)
    img_n.colorspace_settings.name = "Non-Color"
    t1 = nt.nodes.new("ShaderNodeTexImage"); t1.image = img_n
    t2 = nt.nodes.new("ShaderNodeTexImage"); t2.image = img_n
    nt.links.new(map1.outputs["Vector"], t1.inputs["Vector"])
    nt.links.new(map2.outputs["Vector"], t2.inputs["Vector"])

    mix_n = nt.nodes.new("ShaderNodeMix")
    mix_n.data_type = "RGBA"
    mix_n.inputs["Factor"].default_value = 0.42
    nt.links.new(t1.outputs["Color"], mix_n.inputs[6])
    nt.links.new(t2.outputs["Color"], mix_n.inputs[7])

    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 0.38
    nt.links.new(mix_n.outputs[2], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m

def make_simple_pbr(name, col, rough=0.55, metal=0.0, emit_col=None, emit_str=0.0, prefix=None, uv_scale=(1, 1), norm_str=0.9):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit_col and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emit_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if prefix:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
        nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
        for suf, inp, nc in [("_albedo.png", "Base Color", False), ("_rough.png", "Roughness", True), ("_metal.png", "Metallic", True)]:
            p = TEX_DIR / f"{prefix}{suf}"
            if p.exists():
                im = bpy.data.images.load(str(p), check_existing=True)
                if nc: im.colorspace_settings.name = "Non-Color"
                tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = im
                nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
                if inp == "Base Color" and col != (1.0, 1.0, 1.0):
                    mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"
                    mx.inputs["Factor"].default_value = 0.65; mx.inputs[7].default_value = (*col, 1.0)
                    nt.links.new(tn.outputs["Color"], mx.inputs[6])
                    nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])
                else:
                    nt.links.new(tn.outputs["Color"], bsdf.inputs[inp])
        pn = TEX_DIR / f"{prefix}_normal.png"
        if pn.exists():
            im = bpy.data.images.load(str(pn), check_existing=True); im.colorspace_settings.name = "Non-Color"
            tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = im
            nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
            nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_str
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m

def make_foliage_material(name, base_col):
    """Natural varied tropical foliage canopy material with subtle subsurface sheen and macro leaf noise."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    geom = nt.nodes.new("ShaderNodeNewGeometry")
    n1 = nt.nodes.new("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = 0.55
    n1.inputs["Detail"].default_value = 8.0
    nt.links.new(geom.outputs["Position"], n1.inputs["Vector"])

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = (base_col[0] * 0.52, base_col[1] * 0.58, base_col[2] * 0.55, 1.0)
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[1].color = (min(1.0, base_col[0] * 1.38), min(1.0, base_col[1] * 1.28), min(1.0, base_col[2] * 1.15), 1.0)
    nt.links.new(n1.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.78
    if "Subsurface Weight" in bsdf.inputs:
        bsdf.inputs["Subsurface Weight"].default_value = 0.14

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.55
    bump.inputs["Distance"].default_value = 0.35
    nt.links.new(n1.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m

def box_uv(bm, scale=0.04):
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

def finish_mesh(name, bm, mats, coll, loc=(0, 0, 0), uv_scale=0.04, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    for m in mats:
        me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    obj.location = loc
    coll.objects.link(obj)
    return obj

def add_box(bm, center, size, rot=(0, 0, 0), mat=0, bevel_w=0.0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
    verts = res["verts"]
    faces = list({f for v in verts for f in v.link_faces})
    for f in faces:
        f.material_index = mat
    if bevel_w > 0:
        edges = list({e for f in faces for e in f.edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel_w, segments=2, affect="EDGES", clamp_overlap=True)

def add_cyl(bm, center, r1, r2, depth, segs=12, rot=(0, 0, 0), mat=0):
    M = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=M)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat

def add_foliage_puff(bm, cx, cy, cz, rx, ry, rz, mat_idx, rng, subdiv=2):
    """Lush rounded tropical tree crown cluster (full organic canopy — NEVER a flat pancake!)."""
    res = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    p1, p2, p3 = rng.uniform(0, 6.28), rng.uniform(0, 6.28), rng.uniform(0, 6.28)
    for v in res["verts"]:
        p = v.co
        # Full lush tree crown dome (slightly rounded base, lofty leafy crown!)
        z_s = p.z * (1.05 if p.z > 0 else 0.72)
        crag = 1.0 + 0.22 * math.sin(p.x * 4.2 + p1) * math.cos(p.y * 4.0 + p2) + 0.16 * math.sin(p.z * 5.0 + p3)
        v.co = Vector((cx + p.x * rx * crag, cy + p.y * ry * crag, cz + z_s * rz * crag))
        for f in v.link_faces:
            f.material_index = mat_idx

# =============================================================================
# SCULPTED ORGANIC KARST ISLAND GENERATOR (AUTHENTIC HA LONG MOGOTES & RIDGES — ZERO CONES/BOXES!)
# =============================================================================
def build_sculpted_karst_island(
    name, coll, pos_bl, rx, ry, height, shape_kind, seed,
    rock_mat, foliage_mats, foam_mat, detail="hero"
):
    """Generate authentic UNESCO Ha Long Bay limestone karst mogotes, domed towers, serrated ridges & sea arches:
    - Broad steep vertical cliffs with marine undercut wave-cut notch at waterline (24%-36% pinch)
    - Natural rounded/domed/jagged saddle crests (NEVER pointy witch-hat cones or rectangular boxes!)
    - Lush continuous 3D tropical jungle canopy blanketing the entire upper crown & rocky terraces!
    """
    rng = random.Random(seed)
    n_ang = 36 if detail == "hero" else 22
    n_z = 22 if detail == "hero" else 14

    a2, p2 = rng.uniform(0.10, 0.22), rng.uniform(0, 6.28)
    a3, p3 = rng.uniform(0.08, 0.18), rng.uniform(0, 6.28)
    a5, p5 = rng.uniform(0.04, 0.10), rng.uniform(0, 6.28)
    a7, p7 = rng.uniform(0.02, 0.06), rng.uniform(0, 6.28)
    lean_x = rng.uniform(-0.10, 0.10) * rx
    lean_y = rng.uniform(-0.10, 0.10) * ry
    peak_phase1 = rng.uniform(0, 6.28)
    peak_phase2 = rng.uniform(0, 6.28)
    notch_depth = rng.uniform(0.24, 0.36)

    crown_anchors = []  # Collect true upper-crown & ledge anchors for dense lush jungle blanket!

    def build_lobe(bm_rock, off_x, off_y, lrx, lry, lh, lseed):
        lrng = random.Random(lseed)
        lp2, lp3, lp5 = lrng.uniform(0, 6.28), lrng.uniform(0, 6.28), lrng.uniform(0, 6.28)
        rings = []
        for iz in range(n_z + 1):
            t = iz / float(n_z)
            # Smooth dome-top vertical spacing near summit (organic rounded Ha Long mogote cap!)
            z_norm = math.sin(t * math.pi * 0.5) * 0.35 + t * 0.65
            z_base = -3.5 + z_norm * (lh + 3.5)

            notch = 1.0 - notch_depth * math.exp(-((z_base - 1.8) / 3.2) ** 2)
            overhang = 1.0 + 0.13 * math.exp(-((z_base - 12.0) / 8.5) ** 2)

            # Authentic Ha Long Karst Profile: stays broad & cliff-sided up to t=0.72, then curves smoothly
            # into a rounded dome/mogote crown (NO sharp witch-hat cone point!)
            if t < 0.72:
                taper = 1.0 - 0.16 * (t / 0.72) ** 1.4
            else:
                u = (t - 0.72) / 0.28
                # Quarter-ellipse dome cap (broad vegetated crown like real Ha Long islands!)
                dome = math.sqrt(max(0.04, 1.0 - (u * 0.94) ** 2))
                taper = 0.84 * dome
            if shape_kind == "spire":
                taper *= (1.0 - 0.26 * (t ** 1.3))

            strata_ledge = 1.0 + 0.048 * math.sin(z_base * 0.52 + lp2) + 0.025 * math.sin(z_base * 1.25 + lp3)
            ring = []
            for ia in range(n_ang):
                ang = 2.0 * math.pi * ia / n_ang
                lobe = (
                    1.0
                    + a2 * math.cos(2 * ang + lp2)
                    + a3 * math.cos(3 * ang + lp3)
                    + a5 * math.cos(5 * ang + lp5)
                    + a7 * math.cos(7 * ang + p7)
                )
                flute = 1.0 + 0.065 * math.sin(8 * ang + z_base * 0.06 + lp2) + 0.035 * math.cos(12 * ang - z_base * 0.09 + lp3)
                rad_scale = max(0.08, notch * overhang * taper * strata_ledge * lobe * flute)

                # Gentle uneven saddle/crag summit undulation (NOT tall sharp spike!)
                crest_undul = (
                    0.09 * math.sin(2 * ang + peak_phase1)
                    + 0.06 * math.cos(3 * ang + peak_phase2)
                ) * (t ** 1.6) * lh

                vx = off_x + math.cos(ang) * lrx * rad_scale + lean_x * t
                vy = off_y + math.sin(ang) * lry * rad_scale + lean_y * t
                vz = z_base + crest_undul
                ring.append(bm_rock.verts.new((vx, vy, vz)))
            rings.append(ring)

        for iz in range(n_z):
            r0, r1 = rings[iz], rings[iz + 1]
            for ia in range(n_ang):
                ib = (ia + 1) % n_ang
                f = bm_rock.faces.new((r0[ia], r0[ib], r1[ib], r1[ia]))
                f.material_index = 0
        # Rounded vegetated dome cap at top (only +1.5u gentle dome bump — NEVER a sharp cone tip!)
        top_c = sum((v.co for v in rings[-1]), Vector()) / n_ang
        top_c.z += min(3.5, lh * 0.028)
        v_top = bm_rock.verts.new(top_c)
        for ia in range(n_ang):
            ib = (ia + 1) % n_ang
            f = bm_rock.faces.new((rings[-1][ia], rings[-1][ib], v_top))
            f.material_index = 0

        # Record lush crown & upper-shoulder foliage anchors across the entire top cap of this lobe!
        crown_anchors.append((top_c, max(lrx, lry) * 0.42))
        for ring_idx in (int(n_z * 0.72), int(n_z * 0.84), int(n_z * 0.94)):
            step = 2 if detail == "hero" else 3
            for ia in range(0, n_ang, step):
                pt = rings[ring_idx][ia].co.copy()
                crown_anchors.append((pt, max(lrx, lry) * (0.28 if ring_idx < n_z * 0.9 else 0.34)))

    bm_rock = bmesh.new()
    if shape_kind == "arch":
        build_lobe(bm_rock, -rx * 0.56, 0.0, rx * 0.46, ry * 0.85, height * 0.88, seed + 1)
        build_lobe(bm_rock, rx * 0.54, ry * 0.08, rx * 0.44, ry * 0.80, height * 0.82, seed + 2)
        n_span = 14
        arch_rings = []
        for ispan in range(n_span + 1):
            u = ispan / float(n_span)
            x_cur = (-0.56 + 1.10 * u) * rx
            arch_z_bot = 15.0 + 13.0 * math.sin(u * math.pi)
            arch_z_top = height * (0.76 + 0.18 * math.sin(u * math.pi) + 0.05 * math.sin(u * 7.0))
            cz = 0.5 * (arch_z_bot + arch_z_top)
            hz = max(4.5, 0.5 * (arch_z_top - arch_z_bot))
            hy = ry * (0.60 + 0.14 * math.sin(u * math.pi))
            r_verts = []
            for k in range(16):
                th = 2.0 * math.pi * k / 16
                cr = 1.0 + 0.12 * math.sin(3 * th + u * 6.0) + 0.07 * math.cos(5 * th - u * 4.0)
                r_verts.append(bm_rock.verts.new((x_cur, math.cos(th) * hy * cr, cz + math.sin(th) * hz * cr)))
            arch_rings.append(r_verts)
            crown_anchors.append((Vector((x_cur, 0.0, arch_z_top - 1.5)), rx * 0.24))
        for i in range(n_span):
            for k in range(16):
                kn = (k + 1) % 16
                f = bm_rock.faces.new((arch_rings[i][k], arch_rings[i + 1][k], arch_rings[i + 1][kn], arch_rings[i][kn]))
                f.material_index = 0
    elif shape_kind == "twin":
        build_lobe(bm_rock, -rx * 0.36, -ry * 0.08, rx * 0.64, ry * 0.84, height, seed + 11)
        build_lobe(bm_rock, rx * 0.42, ry * 0.14, rx * 0.54, ry * 0.76, height * 0.76, seed + 22)
    elif shape_kind == "ridge":
        build_lobe(bm_rock, -rx * 0.50, -ry * 0.10, rx * 0.52, ry * 0.80, height * 0.86, seed + 31)
        build_lobe(bm_rock, 0.0, ry * 0.06, rx * 0.56, ry * 0.90, height, seed + 32)
        build_lobe(bm_rock, rx * 0.52, -ry * 0.06, rx * 0.48, ry * 0.76, height * 0.74, seed + 33)
    elif shape_kind == "cleft":
        build_lobe(bm_rock, -rx * 0.44, 0.0, rx * 0.48, ry * 0.86, height, seed + 41)
        build_lobe(bm_rock, rx * 0.44, ry * 0.06, rx * 0.44, ry * 0.80, height * 0.84, seed + 42)
    else:
        build_lobe(bm_rock, 0.0, 0.0, rx, ry, height, seed + 51)
        build_lobe(bm_rock, rx * 0.46, -ry * 0.24, rx * 0.46, ry * 0.52, height * 0.54, seed + 52)

    bmesh.ops.recalc_face_normals(bm_rock, faces=bm_rock.faces)

    # LUSH CONTINUOUS TROPICAL JUNGLE CANOPY BLANKETING THE CROWN + NATURAL LEDGE SHRUB CLUSTERS!
    bm_veg = bmesh.new()
    # 1) Dense overlapping jungle forest across the entire rounded summit & upper shoulders
    for pt, base_r in crown_anchors:
        rad = max(3.6, min(11.5, base_r * rng.uniform(0.72, 1.15)))
        add_foliage_puff(
            bm_veg,
            pt.x + rng.uniform(-rad * 0.25, rad * 0.25),
            pt.y + rng.uniform(-rad * 0.25, rad * 0.25),
            pt.z + rad * 0.22,
            rad * rng.uniform(0.95, 1.30),
            rad * rng.uniform(0.95, 1.30),
            rad * rng.uniform(0.78, 1.12),
            rng.randint(0, len(foliage_mats) - 1),
            rng,
            subdiv=2 if detail == "hero" else 1,
        )
    # 2) Organic crevice bushes clinging ONLY to gentle sloping mid-cliff ledges (normal.z > 0.52, never vertical walls!)
    bm_rock.faces.ensure_lookup_table()
    ledge_cands = [f.calc_center_median() for f in bm_rock.faces if f.normal.z > 0.52 and 14.0 < f.calc_center_median().z < height * 0.72]
    rng.shuffle(ledge_cands)
    placed_l = []
    for c in ledge_cands:
        if len(placed_l) >= (18 if detail == "hero" else 8):
            break
        if any((c - p).length < 6.5 for p in placed_l):
            continue
        placed_l.append(c)
        rad = rng.uniform(3.4, 5.8)
        add_foliage_puff(bm_veg, c.x, c.y, c.z + rad * 0.3, rad * 1.1, rad * 1.1, rad * 0.85, rng.randint(0, len(foliage_mats) - 1), rng, subdiv=2 if detail == "hero" else 1)

    # Organic shoreline wave-foam ribbon hugging the base waterline
    bm_foam = bmesh.new()
    if detail == "hero":
        foam_verts_in, foam_verts_out = [], []
        for ia in range(32):
            ang = 2.0 * math.pi * ia / 32
            lobe = 1.0 + a2 * math.cos(2 * ang + p2) + a3 * math.cos(3 * ang + p3) + 0.08 * math.sin(7 * ang)
            r_in = (1.0 - notch_depth * 0.72) * lobe
            r_out = r_in + rng.uniform(0.11, 0.20)
            foam_verts_in.append(bm_foam.verts.new((math.cos(ang) * rx * r_in, math.sin(ang) * ry * r_in, 0.14)))
            foam_verts_out.append(bm_foam.verts.new((math.cos(ang) * rx * r_out, math.sin(ang) * ry * r_out, 0.12)))
        for ia in range(32):
            ib = (ia + 1) % 32
            f = bm_foam.faces.new((foam_verts_in[ia], foam_verts_out[ia], foam_verts_out[ib], foam_verts_in[ib]))
            f.material_index = 0

    obj_rock = finish_mesh(name, bm_rock, [rock_mat], coll, loc=pos_bl, uv_scale=0.028, smooth=True)
    if len(bm_veg.verts) > 0:
        finish_mesh(f"{name}_Foliage", bm_veg, foliage_mats, coll, loc=pos_bl, uv_scale=0.1, smooth=True)
    else:
        bm_veg.free()
    if len(bm_foam.verts) > 0:
        finish_mesh(f"{name}_Foam", bm_foam, [foam_mat], coll, loc=pos_bl, uv_scale=0.1, smooth=True)
    else:
        bm_foam.free()
    return obj_rock

def build_hon_trong_mai(coll, pos_bl, rock_mat, foliage_mats, foam_mat):
    """M25: Sculpted Landmark Hon Trong Mai (Rooster & Hen Rocks) — iconic leaning limestone couple
    standing on dramatically wave-undercut narrow pedestals facing each other across a thin sea cleft!
    """
    rng = random.Random(2026)
    bm = bmesh.new()

    def sculpt_bird(sign_x, h_tot, body_rx, body_ry, beak_reach, seed_off):
        n_a, n_z = 32, 24
        rings = []
        for iz in range(n_z + 1):
            t = iz / float(n_z)
            z = -2.5 + t * (h_tot + 2.5)
            # Iconic Hon Trong Mai: two DISTINCT separated leaning limestone birds with CLEAR OPEN SKY GAP between beaks!
            if z < 8.5:
                rad = 0.26 + 0.08 * ((z + 2.5) / 11.0) ** 2
                cx_off = sign_x * 16.5
            elif z < h_tot * 0.72:
                u = (z - 8.5) / (h_tot * 0.72 - 8.5)
                rad = 0.34 + 0.62 * math.sin(u * math.pi * 0.72)
                cx_off = sign_x * (16.5 - 4.2 * u)
            else:
                u = (z - h_tot * 0.72) / (h_tot * 0.28)
                rad = max(0.10, 0.84 * (1.0 - u ** 1.35))
                cx_off = sign_x * (12.3 - beak_reach * u)
            ring = []
            for ia in range(n_a):
                ang = 2.0 * math.pi * ia / n_a
                beak_pull = (1.0 + 0.38 * max(0.0, -sign_x * math.cos(ang))) if t > 0.68 else 1.0
                crag = 1.0 + 0.08 * math.sin(3 * ang + z * 0.28 + seed_off) + 0.05 * math.cos(5 * ang - z * 0.45)
                strata = 1.0 + 0.05 * math.sin(z * 0.65 + math.cos(ang) * 2.2)
                vx = cx_off + math.cos(ang) * body_rx * rad * beak_pull * crag * strata
                vy = math.sin(ang) * body_ry * rad * crag * strata
                ring.append(bm.verts.new((vx, vy, z)))
            rings.append(ring)
        for iz in range(n_z):
            for ia in range(n_a):
                ib = (ia + 1) % n_a
                f = bm.faces.new((rings[iz][ia], rings[iz][ib], rings[iz + 1][ib], rings[iz + 1][ia]))
                f.material_index = 0
        tc = sum((v.co for v in rings[-1]), Vector()) / n_a
        tc.z += 1.2
        vt = bm.verts.new(tc)
        for ia in range(n_a):
            ib = (ia + 1) % n_a
            f = bm.faces.new((rings[-1][ia], rings[-1][ib], vt))
            f.material_index = 0

    # Left: Hon Trong (Rooster) | Right: Hon Mai (Hen) — clear sunlit vertical gap between their beaks!
    sculpt_bird(-1.0, 35.0, 10.2, 8.2, 5.0, 1.2)
    sculpt_bird(1.0, 31.5, 9.5, 7.6, 4.6, 4.1)

    obj = finish_mesh("Hero_HonTrongMai_V2", bm, [rock_mat], coll, loc=pos_bl, uv_scale=0.035, smooth=True)
    # Lush bonsai jungle tufts on crests
    bm_v = bmesh.new()
    for cx, cy, cz, r in [(-14.2, 1.0, 33.8, 3.6), (-11.0, -0.8, 34.8, 2.8), (13.8, -1.0, 30.4, 3.2), (10.8, 1.2, 31.2, 2.5)]:
        add_foliage_puff(bm_v, cx, cy, cz, r * 1.15, r, r * 0.92, rng.randint(0, len(foliage_mats) - 1), rng, subdiv=2)
    finish_mesh("HonTrongMai_Foliage", bm_v, foliage_mats, coll, loc=pos_bl, uv_scale=0.1, smooth=True)

    # Shoreline foam around the twin pedestals
    bm_f = bmesh.new()
    for sx in (-16.5, 16.5):
        v_in, v_out = [], []
        for k in range(20):
            a = 2 * math.pi * k / 20
            v_in.append(bm_f.verts.new((sx + math.cos(a) * 3.8, math.sin(a) * 3.2, 0.14)))
            v_out.append(bm_f.verts.new((sx + math.cos(a) * 5.8, math.sin(a) * 4.8, 0.11)))
        for k in range(20):
            kn = (k + 1) % 20
            bm_f.faces.new((v_in[k], v_out[k], v_out[kn], v_in[kn])).material_index = 0
    finish_mesh("HonTrongMai_Foam", bm_f, [foam_mat], coll, loc=pos_bl, uv_scale=0.1, smooth=True)
    return obj

def build_junk_boat(name, coll, pos_bl, yaw, mats, scale=1.0):
    """Authentic Ha Long Bay Wooden Junk Tour Boat with curved hull, lit cabin & ribbed russet sails!
    mats = [M_WOOD_DARK, M_WOOD_LIGHT, M_WHITE, M_SAIL_RUSSET, M_WARM_LED, M_FOAM]
    """
    bm = bmesh.new()
    S = scale
    # Sculpted curved boat hull (6 stations from stern to pointed upturned bow!)
    stations = [
        (-7.5, 1.6, 0.2, 2.4),
        (-4.5, 2.6, -0.4, 2.2),
        (0.0,  2.9, -0.5, 2.1),
        (4.5,  2.4, -0.3, 2.3),
        (7.8,  1.2, 0.1, 2.8),
        (9.6,  0.15, 0.8, 3.3),
    ]
    rings = []
    for y_st, hw, zb, zt in stations:
        pts = [
            (0.0, y_st * S, zb * S),
            (hw * 0.72 * S, y_st * S, (zb + 0.45 * (zt - zb)) * S),
            (hw * S, y_st * S, zt * S),
            (-hw * S, y_st * S, zt * S),
            (-hw * 0.72 * S, y_st * S, (zb + 0.45 * (zt - zb)) * S),
        ]
        rings.append([bm.verts.new(p) for p in pts])
    for i in range(len(rings) - 1):
        for k in range(5):
            kn = (k + 1) % 5
            f = bm.faces.new((rings[i][k], rings[i][kn], rings[i + 1][kn], rings[i + 1][k]))
            f.material_index = 0
    # Cap stern & bow cleanly so hull is solid watertight wood (NO hollow opening!)
    bm.faces.new(rings[0]).material_index = 0
    bm.faces.new(list(reversed(rings[-1]))).material_index = 0
    # Deck & Cabin superstructure with warm lit windows
    add_box(bm, (0, 0.2 * S, 2.1 * S), (4.8 * S, 13.0 * S, 0.35 * S), mat=1)
    add_box(bm, (0, -1.2 * S, 3.4 * S), (3.8 * S, 7.6 * S, 2.2 * S), mat=2, bevel_w=0.08 * S)
    add_box(bm, (0, -1.2 * S, 4.65 * S), (4.2 * S, 8.2 * S, 0.28 * S), mat=0)
    # Warm cabin windows
    for wy in (-3.2, -1.2, 0.8):
        add_box(bm, (1.92 * S, wy * S, 3.55 * S), (0.12 * S, 1.2 * S, 0.9 * S), mat=4)
        add_box(bm, (-1.92 * S, wy * S, 3.55 * S), (0.12 * S, 1.2 * S, 0.9 * S), mat=4)
    # 2 Wooden Masts + Iconic Ribbed Russet-Brown Ha Long Junk Sails (slightly billowed!)
    for my, mh, sw, sh in [(2.6, 13.5, 6.2, 8.4), (-4.2, 10.5, 4.6, 6.2)]:
        add_cyl(bm, (0, my * S, (2.2 + mh * 0.5) * S), 0.20 * S, 0.12 * S, mh * S, segs=8, mat=0)
        # Billowing curved ribbed sail panel
        sail_rows, sail_cols = 6, 5
        s_grid = []
        for ir in range(sail_rows + 1):
            v = ir / float(sail_rows)
            w_row = sw * (1.0 - 0.22 * v)
            z_cur = (4.8 + v * sh) * S
            row = []
            for ic in range(sail_cols + 1):
                u = ic / float(sail_cols)
                y_cur = (my + (u - 0.18) * w_row) * S
                # Wind billow sideways + gentle yaw angle
                billow = (math.sin(u * math.pi) * math.sin(v * math.pi) * 0.85 + (u - 0.18) * 1.4) * S
                row.append(bm.verts.new((billow, y_cur, z_cur)))
            s_grid.append(row)
        for ir in range(sail_rows):
            for ic in range(sail_cols):
                f = bm.faces.new((s_grid[ir][ic], s_grid[ir][ic + 1], s_grid[ir + 1][ic + 1], s_grid[ir + 1][ic]))
                f.material_index = 3
        # Horizontal bamboo sail battens
        for ir in range(1, sail_rows):
            v = ir / float(sail_rows)
            z_cur = (4.8 + v * sh) * S
            add_box(bm, (0.55 * S, (my + 0.3 * sw * (1 - 0.2 * v)) * S, z_cur), (0.14 * S, sw * (1 - 0.2 * v) * S, 0.14 * S), rot=(0, 0, -0.22), mat=0)

    obj = finish_mesh(name, bm, mats, coll, loc=pos_bl, uv_scale=0.12, smooth=False)
    obj.rotation_euler = Euler((0, 0, yaw), "XYZ")
    return obj

def build_floating_village(coll, mats):
    """M26: Authentic Cua Van Floating Fishing Village (7 stilt/pontoon houses on blue drum floats,
    pitched corrugated colored roofs, timber walkways, warm windows, moored fishing sampans & crates).
    mats = [M_WOOD_DARK, M_WOOD_LIGHT, M_WALL_CREAM, M_ROOF_BLUE, M_ROOF_RED, M_ROOF_TEAL, M_WARM_LED, M_STEEL]
    """
    bm = bmesh.new()
    houses = [
        (-74, -124, 11, 8, 3, 0.10),
        (-90, -118, 10, 7.5, 4, -0.08),
        (-78, -106, 12, 8.5, 5, 0.05),
        (-96, -100, 9.5, 7, 3, -0.12),
        (-66, -94, 10, 7.5, 4, 0.14),
        (-86, -86, 10.5, 8, 5, -0.05),
        (64, -118, 13, 9, 3, -0.15),  # East Floating Marine Monitoring Station
    ]
    for hx, hy, hw, hd, roof_m, yaw in houses:
        # Timber raft deck + blue floating barrel drums underneath!
        add_box(bm, (hx, hy, 0.55), (hw + 4.2, hd + 4.2, 0.55), rot=(0, 0, yaw), mat=0)
        for bx in (-hw * 0.48, 0, hw * 0.48):
            for by in (-hd * 0.48, hd * 0.48):
                add_cyl(bm, (hx + bx, hy + by, 0.15), 0.55, 0.55, 1.3, segs=8, rot=(math.pi / 2, 0, yaw), mat=3)
        # House body + warm lit windows + doorway
        add_box(bm, (hx, hy, 2.6), (hw, hd, 3.6), rot=(0, 0, yaw), mat=2, bevel_w=0.06)
        add_box(bm, (hx, hy - hd * 0.51, 2.5), (2.2, 0.25, 1.6), rot=(0, 0, yaw), mat=6)
        add_box(bm, (hx + hw * 0.51, hy, 2.5), (0.25, 2.2, 1.6), rot=(0, 0, yaw), mat=6)
        # Pitched gabled corrugated roof (two sloped panels — NOT a flat box!)
        add_box(bm, (hx, hy - hd * 0.27, 4.95), (hw + 1.8, hd * 0.62, 0.26), rot=(0.28, 0, yaw), mat=roof_m)
        add_box(bm, (hx, hy + hd * 0.27, 4.95), (hw + 1.8, hd * 0.62, 0.26), rot=(-0.28, 0, yaw), mat=roof_m)
        # Porch posts & crates
        for px in (-hw * 0.45, hw * 0.45):
            add_cyl(bm, (hx + px, hy + hd * 0.56, 2.4), 0.14, 0.14, 3.8, segs=6, mat=0)
    # Linking timber floating walkways between village rafts
    add_box(bm, (-82, -112, 0.45), (3.4, 36.0, 0.42), rot=(0, 0, 0.18), mat=1)
    add_box(bm, (-84, -95, 0.45), (28.0, 3.0, 0.42), rot=(0, 0, -0.10), mat=1)
    # 5 small wooden fishing sampans moored around village for human-scale anchor
    for sx, sy, syaw in [(-62, -110, 0.4), (-70, -84, -0.6), (-102, -110, 0.2), (55, -112, -0.3), (-55, -124, 0.9)]:
        add_box(bm, (sx, sy, 0.55), (1.8, 6.4, 0.75), rot=(0, 0, syaw), mat=0, bevel_w=0.18)
        add_box(bm, (sx, sy, 0.95), (1.5, 2.2, 0.18), rot=(0, 0, syaw), mat=1)
    return finish_mesh("HaLong_FloatingVillage_V2", bm, mats, coll, uv_scale=0.12)

def build_detailed_mech_proxy(coll, pos_bl, yaw, mats):
    """Dark beveled TITAN SYNC Hero Mech proxy standing knee-deep in Ha Long emerald shallows!"""
    bm = bmesh.new()
    # Submerged/half-submerged armored legs + waist + reactor chest + shoulder pauldrons + forearms + head
    for s in (-1, 1):
        add_box(bm, (s * 4.4, 0.0, 2.0), (4.6, 7.6, 3.6), mat=0, bevel_w=0.25)
        add_box(bm, (s * 4.4, -0.3, 8.2), (4.0, 4.6, 9.8), mat=0, bevel_w=0.22)
        add_cyl(bm, (s * 4.4, -2.0, 8.2), 0.55, 0.55, 7.8, segs=8, mat=1)
        add_box(bm, (s * 4.2, 0.0, 15.8), (4.3, 5.0, 6.8), mat=0, bevel_w=0.22)
        add_box(bm, (s * 10.6, 0.0, 27.6), (5.6, 7.6, 6.2), rot=(0, s * 0.16, 0), mat=0, bevel_w=0.35)
        add_box(bm, (s * 11.4, -3.5, 28.0), (1.8, 0.6, 1.0), mat=3)
        add_box(bm, (s * 11.2, 0.4, 21.8), (3.5, 3.8, 7.2), mat=1, bevel_w=0.2)
        add_box(bm, (s * 11.2, 1.8, 15.2), (3.8, 5.2, 7.8), rot=(-0.22, 0, 0), mat=0, bevel_w=0.25)
    add_box(bm, (0, 0, 19.6), (11.2, 6.6, 3.8), mat=1, bevel_w=0.25)
    add_box(bm, (0, 0.2, 26.2), (14.4, 9.4, 10.4), mat=0, bevel_w=0.45)
    add_box(bm, (0, -4.6, 26.6), (9.2, 2.4, 8.6), mat=1, bevel_w=0.3)
    for s in (-1, 1):
        add_box(bm, (s * 3.0, -5.85, 29.8), (1.2, 0.35, 3.4), mat=2)
    add_cyl(bm, (0, 5.0, 26.8), 2.8, 2.8, 1.2, segs=18, rot=(math.pi / 2, 0, 0), mat=2)
    add_box(bm, (0, 0.4, 33.4), (5.2, 5.6, 4.4), mat=0, bevel_w=0.35)
    add_box(bm, (0, 3.25, 33.8), (4.0, 0.4, 1.2), mat=2)
    obj = finish_mesh("Mech_ScaleProxy_HaLong", bm, mats, coll, loc=pos_bl, uv_scale=0.1, smooth=False)
    obj.rotation_euler = Euler((0, 0, yaw), "XYZ")
    return obj

def compose_before_after(before_path: Path, after_path: Path, out_path: Path):
    """Side-by-side Before (World050 4ee7339) vs After (Rebuild V2) plate in pure NumPy."""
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
        yi = (np.linspace(0, arr.shape[0] - 1, th)).astype(np.int32)
        xi = (np.linspace(0, arr.shape[1] - 1, tw)).astype(np.int32)
        return arr[yi[:, None], xi[None, :]]

    b_r = resize_nn(arr_b, H, W)
    a_r = resize_nn(arr_a, H, W)
    gap = 10
    canvas = np.zeros((H + 40, W * 2 + gap, 4), dtype=np.float32)
    canvas[..., 3] = 1.0
    canvas[..., :3] = 0.04
    canvas[40:, :W] = b_r
    canvas[40:, W + gap:] = a_r
    # Top banner accents: Amber/Red for BEFORE [3/10], Emerald-Cyan for AFTER [V2]
    canvas[:36, :W, :3] = np.array([0.52, 0.14, 0.12], np.float32)
    canvas[:36, W + gap:, :3] = np.array([0.07, 0.42, 0.36], np.float32)
    canvas[36:40, :, :3] = 0.85
    canvas[40:, W:W + gap, :3] = 0.90

    out_img = bpy.data.images.new("BA_HaLong", width=W * 2 + gap, height=H + 40, alpha=True)
    out_img.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
    out_img.filepath_raw = str(out_path)
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    rng = random.Random(202605)

    c_env = bpy.data.collections.new("01_Water_And_Dock")
    c_karst = bpy.data.collections.new("02_Sculpted_Karst_Islands")
    c_vil = bpy.data.collections.new("03_Village_Boats_Scale")
    for c in (c_env, c_karst, c_vil):
        sc.collection.children.link(c)

    # Materials
    M_KARST = make_karst_rock_material()
    M_OCEAN = make_emerald_ocean_material()
    M_LEAF1 = make_foliage_material("V2_HL_JungleDark", (0.045, 0.135, 0.052))
    M_LEAF2 = make_foliage_material("V2_HL_TropicalOlive", (0.085, 0.175, 0.062))
    M_LEAF3 = make_foliage_material("V2_HL_MistyPine", (0.062, 0.148, 0.082))
    M_FOAM = make_simple_pbr("V2_HL_Foam", (0.88, 0.97, 0.96), rough=0.35, emit_col=(0.75, 0.92, 0.90), emit_str=0.35)
    M_WAKE_CYAN = make_simple_pbr("V2_HL_WakeCyan", (0.35, 0.92, 0.95), rough=0.25, emit_col=(0.30, 0.88, 0.95), emit_str=1.2)
    M_WOOD_D = make_simple_pbr("V2_HL_WoodDark", (0.24, 0.14, 0.07), rough=0.78)
    M_WOOD_L = make_simple_pbr("V2_HL_WoodDeck", (0.42, 0.28, 0.15), rough=0.72)
    M_WALL = make_simple_pbr("V2_HL_WallCream", (0.78, 0.75, 0.68), rough=0.80)
    M_R_BLUE = make_simple_pbr("V2_HL_RoofBlue", (0.12, 0.34, 0.52), rough=0.48, metal=0.45)
    M_R_RED = make_simple_pbr("V2_HL_RoofRed", (0.58, 0.18, 0.13), rough=0.52, metal=0.40)
    M_R_TEAL = make_simple_pbr("V2_HL_RoofTeal", (0.12, 0.42, 0.36), rough=0.50, metal=0.42)
    M_SAIL = make_simple_pbr("V2_HL_JunkSail", (0.48, 0.20, 0.09), rough=0.86)
    M_WHITE = make_simple_pbr("V2_HL_White", (0.86, 0.88, 0.89), rough=0.45)
    M_STEEL = make_simple_pbr("V2_HL_DockSteel", (0.16, 0.22, 0.28), rough=0.42, metal=0.76, prefix="v2_industrial_steel", uv_scale=(2, 2))
    M_DARK = make_simple_pbr("V2_HL_MechDark", (0.10, 0.13, 0.17), rough=0.34, metal=0.84)
    M_GUNM = make_simple_pbr("V2_HL_MechGun", (0.22, 0.26, 0.31), rough=0.40, metal=0.78)
    M_WARM_LED = make_simple_pbr("V2_HL_WarmLamp", (1.0, 0.82, 0.48), rough=0.2, emit_col=(1.0, 0.78, 0.40), emit_str=4.5)
    M_CYAN_LED = make_simple_pbr("V2_HL_CyanBeacon", (0.25, 0.90, 1.0), rough=0.2, emit_col=(0.25, 0.90, 1.0), emit_str=5.5)
    M_AMBER_LED = make_simple_pbr("V2_HL_Amber", (1.0, 0.65, 0.18), rough=0.2, emit_col=(1.0, 0.65, 0.18), emit_str=4.0)
    M_RED_B = make_simple_pbr("V2_HL_BuoyRed", (0.85, 0.16, 0.14), rough=0.35, metal=0.3)
    M_GRN_B = make_simple_pbr("V2_HL_BuoyGrn", (0.12, 0.72, 0.34), rough=0.35, metal=0.3)
    M_KAIJU = make_simple_pbr("V2_HL_KaijuScale", (0.09, 0.14, 0.18), rough=0.45)
    M_KAIJU_GLOW = make_simple_pbr("V2_HL_KaijuGlow", (1.0, 0.25, 0.52), rough=0.2, emit_col=(1.0, 0.22, 0.50), emit_str=6.0)
    FOLIAGE_MATS = [M_LEAF1, M_LEAF2, M_LEAF3]

    # 1. EMERALD BAY OCEAN SURFACE
    bm = bmesh.new()
    res = bmesh.ops.create_grid(bm, x_segments=64, y_segments=64, size=1400.0, matrix=Matrix.Translation((0, 160, 0.0)))
    for v in res["verts"]:
        # Gentle organic bay swell geometry
        v.co.z = 0.18 * math.sin(v.co.x * 0.045 + v.co.y * 0.025) + 0.12 * math.cos(v.co.x * 0.02 - v.co.y * 0.06)
    finish_mesh("HaLong_EmeraldOcean_V2", bm, [M_OCEAN], c_env, uv_scale=0.0005, smooth=True)

    # 2. 12 SCULPTED HERO KARST ISLANDS (Foreground + Midground Gate & Bay Arena!)
    # Note: pos_bl = (X_rbx, -Z_rbx, 0). Gate keeps channel |X| < 70 wide open for gameplay!
    hero_karsts = [
        ("Hero_Karst01_GateArchW",     (-114,  48, 0), 34, 28,  78, "arch",  101),
        ("Hero_Karst02_GateOverhangE", ( 116,  52, 0), 32, 26,  86, "single",102),
        ("Hero_Karst03_CleftSouthW",   (-122, -56, 0), 28, 26,  62, "cleft", 103),
        ("Hero_Karst04_TwinSouthE",    ( 124, -60, 0), 30, 26,  68, "twin",  104),
        ("Hero_Karst05_RidgeMidW",     (-172,  82, 0), 46, 32,  94, "ridge", 105),
        ("Hero_Karst06_SpireMidE",     ( 168,  74, 0), 28, 24,  82, "spire", 106),
        ("Hero_Karst07_LongWallNW",    (-218, 168, 0), 62, 36, 108, "ridge", 107),
        ("Hero_Karst08_CleftWallNE",   ( 220, 178, 0), 58, 34, 114, "cleft", 108),
        ("Hero_Karst09_SpireWestBay",  ( -86, 218, 0), 26, 22,  92, "spire", 109),
        ("Hero_Karst10_TwinEastBay",   ( 142, 245, 0), 40, 30,  98, "twin",  110),
        ("Hero_Karst11_SentinelSW",    (-185, -18, 0), 36, 28,  74, "ridge", 111),
        ("Hero_Karst12_SentinelSE",    ( 186, -12, 0), 34, 28,  80, "twin",  112),
    ]
    hero_objs = []
    for kname, kpos, krx, kry, kh, kshape, kseed in hero_karsts:
        o = build_sculpted_karst_island(kname, c_karst, kpos, krx, kry, kh, kshape, kseed, M_KARST, FOLIAGE_MATS, M_FOAM, detail="hero")
        hero_objs.append(o)

    # 3. 20 SCULPTED SECONDARY & HORIZON ARCHIPELAGO ISLANDS (Atmospheric Depth Layers!)
    secondary_karsts = [
        (-280,  40, 42, 32,  88, "ridge", 201), ( 285,  35, 38, 30,  94, "twin",  202),
        (-310, 145, 52, 36, 116, "ridge", 203), ( 315, 160, 48, 34, 104, "cleft", 204),
        (-168, 280, 46, 34, 118, "ridge", 205), ( -32, 308, 28, 24, 106, "spire", 206),
        (  84, 315, 42, 30, 112, "twin",  207), ( 238, 305, 54, 38, 122, "ridge", 208),
        (-268, 325, 58, 38, 126, "ridge", 209), ( 345, 280, 46, 32, 108, "arch",  210),
        (-380, 260, 56, 36, 115, "ridge", 211), ( 395, 225, 50, 34, 102, "twin",  212),
        (-112, 395, 48, 34, 134, "twin",  213), (  18, 415, 38, 30, 128, "spire", 214),
        ( 162, 410, 56, 38, 138, "ridge", 215), (-240, 435, 62, 40, 142, "ridge", 216),
        ( 290, 425, 58, 38, 132, "cleft", 217), (-365, 410, 64, 42, 128, "ridge", 218),
        ( -55, 505, 52, 36, 148, "ridge", 219), ( 115, 515, 58, 38, 152, "twin",  220),
    ]
    for idx, (kx, ky, krx, kry, kh, kshape, kseed) in enumerate(secondary_karsts):
        build_sculpted_karst_island(
            f"Secondary_Karst_{idx+1:02d}", c_karst, (kx, ky, 0), krx, kry, kh, kshape, kseed,
            M_KARST, FOLIAGE_MATS, M_FOAM, detail="mid",
        )

    # 4. HERO SCULPTED HON TRONG MAI (Rooster & Hen Rocks — positioned cleanly in sightline at X=+48, Y=+140!)
    htm_obj = build_hon_trong_mai(c_karst, (48, 140, 0), M_KARST, FOLIAGE_MATS, M_FOAM)

    # 5. FLOATING TITAN SYNC DOCK (Y=-146), CUA VAN FLOATING VILLAGE, JUNK BOATS, BUOYS & LEVIATHAN WAKE!
    bm = bmesh.new()
    # Floating Dock Platform
    add_box(bm, (0, -146, 0.8), (86, 38, 2.4), mat=0, bevel_w=0.2)
    add_box(bm, (0, -146, 2.15), (74, 30, 0.35), mat=1)
    for s in (-1, 1):
        add_box(bm, (s * 44, -146, 1.1), (8.5, 42, 3.0), mat=2, bevel_w=0.2)
        add_box(bm, (s * 38, -134, 12.0), (4.0, 4.0, 22.0), mat=0, bevel_w=0.15)
        add_box(bm, (s * 38, -134, 23.6), (4.8, 4.8, 2.6), mat=3)
    # Channel Buoys (Red port |X|=-70, Green starboard |X|=+70)
    for s, bm_col in [(-1, 2), (1, 4)]:
        for by in (-108, -56, -4, 48, 100):
            add_cyl(bm, (s * 70, by, 1.1), 1.6, 1.4, 2.2, segs=12, mat=bm_col)
            add_cyl(bm, (s * 70, by, 3.0), 0.7, 0.5, 1.8, segs=10, mat=5)
            add_cyl(bm, (s * 70, by, 4.3), 0.75, 0.75, 1.0, segs=10, mat=3 if s > 0 else 6)
    # 4 Armored Stone/Steel Mooring Pylons at gameplay coords (±62, ±55)
    for sx in (-62, 62):
        for sy in (-55, 55):
            add_cyl(bm, (sx, sy, 4.2), 4.2, 3.6, 8.8, segs=10, mat=0)
            add_cyl(bm, (sx, sy, 8.2), 4.0, 4.0, 1.0, segs=10, mat=6)
    # Human scale crew on floating dock
    for hi in range(16):
        add_cyl(bm, (rng.uniform(-32, 32), rng.uniform(-158, -134), 3.05), 0.24, 0.22, 1.45, segs=8, mat=6 if hi % 4 == 0 else 5)
    finish_mesh("HaLong_Dock_Buoys_Pylons_V2", bm, [M_STEEL, M_WOOD_L, M_RED_B, M_CYAN_LED, M_GRN_B, M_WHITE, M_AMBER_LED], c_env, uv_scale=0.06)

    # Cua Van Floating Fishing Village
    build_floating_village(c_vil, [M_WOOD_D, M_WOOD_L, M_WALL, M_R_BLUE, M_R_RED, M_R_TEAL, M_WARM_LED, M_STEEL])

    # 5 Traditional Wooden Ha Long Junk Boats with Ribbed Russet Sails (massive scale contrast beside mech!)
    junk_mats = [M_WOOD_D, M_WOOD_L, M_WHITE, M_SAIL, M_WARM_LED, M_FOAM]
    for ji, (jx, jy, jyaw, jsc) in enumerate([
        (-28, -42,  0.34, 1.00),
        ( 46, -54, -0.42, 0.95),
        (-52,  16,  0.18, 1.05),
        ( 56,  38, -0.25, 0.92),
        (-16,  86,  0.55, 0.88),
    ]):
        build_junk_boat(f"HaLong_JunkBoat_{ji+1:02d}", c_vil, (jx, jy, 0.0), jyaw, junk_mats, scale=jsc)

    # Organic Sculpted Leviathan Sea-Wake Foam Plumes & Subtle Menacing Dorsal Fin Ridge (NO boxy planks!)
    bm = bmesh.new()
    for s in (-1, 1):
        for seg in range(11):
            t = seg / 10.0
            wx = s * (3.2 + t * 28.0) + rng.uniform(-1.0, 1.0)
            wy = 104.0 - t * 44.0 + rng.uniform(-1.0, 1.0)
            r_fm = (2.6 + t * 2.2) * rng.uniform(0.75, 1.25)
            res_f = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
            for v in res_f["verts"]:
                p = v.co
                v.co = Vector((wx + p.x * r_fm * 1.3, wy + p.y * r_fm * 2.1, max(-0.2, p.z * (0.55 + (1 - t) * 0.75))))
                for f in v.link_faces:
                    f.material_index = 0 if (seg % 3 != 2) else 1
    # Organic curved Leviathan armored sea-serpent spine barely breaching the foaming emerald wave!
    for seg in range(5):
        sy = 108.0 + seg * 7.2
        sr = 5.4 - abs(seg - 1.5) * 1.1
        res_k = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
        for v in res_k["verts"]:
            p = v.co
            v.co = Vector((p.x * sr * 0.95, sy + p.y * sr * 1.4, -0.8 + p.z * sr * 0.85))
            for f in v.link_faces:
                f.material_index = 2
        # Swept bioluminescent dorsal fin spine
        add_cyl(bm, (0, sy - 0.5, sr * 0.75 + 2.2), 1.4, 0.15, 5.2 - seg * 0.55, segs=8, rot=(-0.42, 0, 0), mat=3)
    finish_mesh("HaLong_Leviathan_WakeReveal_V2", bm, [M_FOAM, M_WAKE_CYAN, M_KAIJU, M_KAIJU_GLOW], c_vil, uv_scale=0.1, smooth=True)

    # Dark Hero Mech Scale Proxy standing knee-deep in emerald water + ankle splash foam ring!
    build_detailed_mech_proxy(c_vil, (-12, -70, -1.6), 0.12, [M_DARK, M_GUNM, M_CYAN_LED, M_AMBER_LED])
    bm_mf = bmesh.new()
    for sx in (-16.2, -7.8):
        add_cyl(bm_mf, (sx, -70, 0.18), 4.8, 4.2, 0.24, segs=16, mat=0)
    finish_mesh("Mech_Water_FoamRing", bm_mf, [M_FOAM], c_vil, uv_scale=0.1, smooth=True)

    # 6. EXPORT HERO KARST ASSETS (GLB + FBX) + IMPORT ROUND-TRIP CHECK!
    audit = {}
    for hero_obj, fname in [
        (hero_objs[0], "HaLong_GateArch_V2"),
        (hero_objs[1], "HaLong_OverhangCliff_V2"),
        (htm_obj,      "HaLong_HonTrongMai_V2"),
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

    # 7. GOLDEN SUNRISE SKY + DIRECTIONAL SUNRAYS + COMPOSITOR DEPTH MIST (M29!)
    world = bpy.data.worlds.new("HaLongSunriseWorld")
    sc.world = world
    world.use_nodes = True
    wnt = world.node_tree
    wnt.nodes.clear()
    wout = wnt.nodes.new("ShaderNodeOutputWorld")
    wbg = wnt.nodes.new("ShaderNodeBackground")

    # Warm golden-peach morning sunrise sky (warm sun glow low on horizon -> soft luminous morning cyan-blue zenith!)
    wcoord = wnt.nodes.new("ShaderNodeTexCoord")
    wsep = wnt.nodes.new("ShaderNodeSeparateXYZ")
    wramp = wnt.nodes.new("ShaderNodeValToRGB")
    wramp.color_ramp.elements[0].position = 0.0
    wramp.color_ramp.elements[0].color = (1.00, 0.72, 0.42, 1.0)  # Golden sunrise glow at horizon
    e_mid = wramp.color_ramp.elements.new(0.16)
    e_mid.color = (0.78, 0.85, 0.86, 1.0)  # Luminous warm sea mist horizon
    wramp.color_ramp.elements[2].position = 0.50
    wramp.color_ramp.elements[2].color = (0.20, 0.46, 0.72, 1.0)  # Morning tropical azure sky
    wnt.links.new(wcoord.outputs["Generated"], wsep.inputs["Vector"])
    wnt.links.new(wsep.outputs["Z"], wramp.inputs["Fac"])
    wnt.links.new(wramp.outputs["Color"], wbg.inputs["Color"])
    wbg.inputs["Strength"].default_value = 1.55
    wnt.links.new(wbg.outputs["Background"], wout.inputs["Surface"])

    # Low-angle golden sunrise sun painting warm morning light across lush green karst crowns & emerald cliffs!
    sd = bpy.data.lights.new("SunriseKey", type="SUN")
    sd.color = (1.0, 0.78, 0.50)
    sd.energy = 5.4
    sd.angle = math.radians(1.6)
    so = bpy.data.objects.new("SunriseKey", sd)
    sc.collection.objects.link(so)
    so.rotation_euler = Euler((math.radians(72), 0, math.radians(-32)), "XYZ")

    # Soft cool aqua bounce fill from bay water onto shaded cliff undersides
    fd = bpy.data.lights.new("BayAquaFill", type="AREA")
    fd.color = (0.45, 0.88, 0.82)
    fd.energy = 110000
    fd.size = 180
    fo = bpy.data.objects.new("BayAquaFill", fd)
    sc.collection.objects.link(fo)
    fo.location = (0, -20, 65)
    fo.rotation_euler = Euler((math.radians(30), 0, 0), "XYZ")

    # Enable Mist Pass + Blender 5.3 Compositor Sunrise Depth Mist (balanced 0.58 max so foreground pops & far layers dream-fade!)
    sc.view_layers[0].use_pass_mist = True
    world.mist_settings.use_mist = True
    world.mist_settings.start = 105.0
    world.mist_settings.depth = 560.0
    world.mist_settings.falloff = "QUADRATIC"

    ng = bpy.data.node_groups.new("HaLongSunriseMist", "CompositorNodeTree")
    sc.compositing_node_group = ng
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    n_rl = ng.nodes.new("CompositorNodeRLayers")
    n_mist_ramp = ng.nodes.new("ShaderNodeValToRGB")
    n_mist_ramp.color_ramp.elements[0].position = 0.0
    n_mist_ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    n_mist_ramp.color_ramp.elements[1].position = 1.0
    n_mist_ramp.color_ramp.elements[1].color = (0.60, 0.60, 0.60, 1.0)
    n_mix = ng.nodes.new("ShaderNodeMix")
    n_mix.data_type = "RGBA"
    n_mix.inputs[7].default_value = (0.76, 0.84, 0.80, 1.0)  # Warm luminous sunrise aqua-pearl mist
    n_comp = ng.nodes.new("NodeGroupOutput")
    ng.links.new(n_rl.outputs["Mist"], n_mist_ramp.inputs["Fac"])
    ng.links.new(n_mist_ramp.outputs["Color"], n_mix.inputs["Factor"])
    ng.links.new(n_rl.outputs["Image"], n_mix.inputs[6])
    ng.links.new(n_mix.outputs[2], n_comp.inputs["Image"])

    # Save master source blend: HaLong_Rebuild_V2.blend!
    blend_p = BL_DIR / "HaLong_Rebuild_V2.blend"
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
    sc.view_settings.exposure = 0.15

    cd = bpy.data.cameras.new("HLCam")
    co = bpy.data.objects.new("HLCam", cd)
    sc.collection.objects.link(co)
    sc.camera = co

    def aim(pos_rbx, look_rbx, fov=62):
        p = r2b(*pos_rbx); t = r2b(*look_rbx)
        co.location = p
        co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        cd.lens_unit = "FOV"; cd.angle = math.radians(fov)

    shots = [
        ("halong_v2_01_shoulder_bay.png",     ( 16, 22, 108),  (  4, 24, -155), 64), # Locked shoulder view (Before/After!)
        ("halong_v2_02_water_level.png",      (-22,  5,  72),  ( 18, 22, -160), 62), # Low water-level undercut & wake view!
        ("halong_v2_03_hon_trong_mai.png",    ( 12, 14, -76),  ( 48, 17, -142), 56), # Close-up Hon Trong Mai + boats!
        ("halong_v2_04_floating_village.png", (-32, 16, 118),  (-82,  7,  104), 60), # Unobstructed Cua Van Floating Village!
        ("halong_v2_05_aerial_drone.png",     (-120, 96, 152), ( 12, 18, -140), 62), # Iconic Ha Long Drone Aerial!
        ("halong_v2_06_mech_foot_scale.png",  (  8,  4.5, 88), (-12, 20,   62), 66), # Human/boat scale vs giant mech!
    ]
    for fname, pos, look, fov in shots:
        aim(pos, look, fov)
        sc.render.filepath = str(BL_DIR / fname)
        bpy.ops.render.render(write_still=True)
        print(f"HL_V2_RENDER: {fname}")

    compose_before_after(
        OLD_DIR / "halong_shoulder.png",
        BL_DIR / "halong_v2_01_shoulder_bay.png",
        BA_DIR / "HaLong_Before_After.png",
    )

    # Round-trip re-import test on Hero_HonTrongMai_V2_LOD0.glb
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(EXP_DIR / "HaLong_HonTrongMai_V2_LOD0.glb"))
    imp_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert len(imp_meshes) >= 1, "HonTrongMai GLB roundtrip failed!"
    audit["HonTrongMai_RoundTrip_Pass"] = True
    (EXP_DIR / "halong_export_audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("HALONG_REBUILD_V2_DONE:", json.dumps(audit))

if __name__ == "__main__":
    main()
