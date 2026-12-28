"""M11: Generate 12 Real-World Industrial PBR Materials (M01..M12 + M07b Hazard Stripe + Grating Alpha)
for TITAN SYNC Shatterdock 07 Hangar V3.0 using Blender 5.3 + NumPy 2.3!
Outputs:
- art/hangar_v3/textures/m01..m12_{albedo,normal,rough,metal}.png (512x512 game-ready PBR!)
- art/hangar_v3/materials/MaterialLibrary_V3_3Lights.png (All 12 materials rendered under Neutral White, Hangar Cold, Night Maintenance!)
"""
import math
from pathlib import Path
import numpy as np
import bpy
from mathutils import Euler

ROOT = Path.cwd().resolve()
H3 = ROOT / "art" / "hangar_v3"
TEX = H3 / "textures"
MAT_OUT = H3 / "materials"
TEX.mkdir(parents=True, exist_ok=True)
MAT_OUT.mkdir(parents=True, exist_ok=True)
RES = 512

def save_png(name: str, rgba: np.ndarray, folder=TEX):
    h, w, _ = rgba.shape
    im = bpy.data.images.new(name, width=w, height=h, alpha=True)
    im.pixels.foreach_set(np.clip(rgba, 0.0, 1.0).astype(np.float32).ravel())
    im.filepath_raw = str(folder / f"{name}.png")
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)

def save_rgb(name, rgb):
    h, w, _ = rgb.shape
    a = np.ones((h, w, 4), dtype=np.float32); a[..., :3] = rgb
    save_png(name, a)

def save_gray(name, g):
    h, w = g.shape
    a = np.ones((h, w, 4), dtype=np.float32); a[..., 0] = g; a[..., 1] = g; a[..., 2] = g
    save_png(name, a)

def h2n(h: np.ndarray, strength: float = 5.0) -> np.ndarray:
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nx, ny, nz = -dx, -dy, np.ones_like(h)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    return np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=-1).astype(np.float32)

def fbm(h, w, seed, octs=5, bf=4):
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), dtype=np.float32)
    amp, norm = 0.5, 0.0
    yy = np.linspace(0, 1, h, endpoint=False, dtype=np.float32)
    xx = np.linspace(0, 1, w, endpoint=False, dtype=np.float32)
    for o in range(octs):
        f = bf * (2 ** o)
        g = rng.random((f, f), dtype=np.float32)
        gy, gx = yy * f, xx * f
        y0 = np.floor(gy).astype(np.int32) % f; y1 = (y0 + 1) % f
        x0 = np.floor(gx).astype(np.int32) % f; x1 = (x0 + 1) % f
        ty = gy - np.floor(gy); ty = ty * ty * (3 - 2 * ty)
        tx = gx - np.floor(gx); tx = tx * tx * (3 - 2 * tx)
        top = g[y0[:, None], x0[None, :]] * (1 - tx[None, :]) + g[y0[:, None], x1[None, :]] * tx[None, :]
        bot = g[y1[:, None], x0[None, :]] * (1 - tx[None, :]) + g[y1[:, None], x1[None, :]] * tx[None, :]
        out += (top * (1 - ty[:, None]) + bot * ty[:, None]) * amp
        norm += amp; amp *= 0.5
    return out / max(norm, 1e-6)

def gen_all_12_materials():
    H = W = RES
    y = np.arange(H)[:, None]; x = np.arange(W)[None, :]
    n1 = fbm(H, W, 11, 5, 6)
    n2 = fbm(H, W, 22, 5, 16)
    n3 = fbm(H, W, 33, 4, 8)
    # Brushed directional noise (stretched horizontally)
    n_br = fbm(H, W, 44, 4, 16)
    n_br = (n_br + np.roll(n_br, 4, 1) + np.roll(n_br, 8, 1) + np.roll(n_br, 12, 1)) * 0.25

    # M01 Painted Dark Steel (naval gunmetal panels + bolted seams + subtle worn edge highlights!)
    seam = (x % 128 < 2) | (y % 128 < 2)
    bx = (x % 128); by = (y % 128)
    bolt = (((bx - 12) ** 2 + (by - 12) ** 2) < 9) | (((bx - 116) ** 2 + (by - 12) ** 2) < 9) | (((bx - 12) ** 2 + (by - 116) ** 2) < 9) | (((bx - 116) ** 2 + (by - 116) ** 2) < 9)
    edge_wear = ((bx < 6) | (bx > 122) | (by < 6) | (by > 122)) & (n2 > 0.58)
    alb = np.stack([0.11 + 0.05 * n1, 0.14 + 0.06 * n1, 0.18 + 0.07 * n1], -1)
    alb = np.where(edge_wear[..., None], np.array([0.34, 0.37, 0.42], np.float32), alb)
    alb = np.where(seam[..., None], alb * 0.45, alb)
    hgt = np.where(bolt, 0.92, np.where(seam, 0.15, 0.56 + 0.08 * n2)).astype(np.float32)
    rgh = np.where(edge_wear, 0.22, np.clip(0.38 + 0.18 * n1, 0.18, 0.72)).astype(np.float32)
    mtl = np.where(edge_wear, 0.94, 0.78).astype(np.float32)
    save_rgb("m01_dark_steel_albedo", alb); save_rgb("m01_dark_steel_normal", h2n(hgt, 5.5)); save_gray("m01_dark_steel_rough", rgh); save_gray("m01_dark_steel_metal", mtl)

    # M02 Brushed Steel (machined alloy with anisotropic horizontal grain & wear scratches)
    v = 0.48 + 0.16 * n_br + 0.06 * n2
    save_rgb("m02_brushed_steel_albedo", np.stack([v * 0.96, v * 0.99, v * 1.04], -1))
    save_rgb("m02_brushed_steel_normal", h2n(0.5 + 0.24 * n_br, 3.8))
    save_gray("m02_brushed_steel_rough", np.clip(0.20 + 0.16 * n_br, 0.12, 0.45))
    save_gray("m02_brushed_steel_metal", np.full((H, W), 0.94, np.float32))

    # M03 Hydraulic Chrome (mirror piston rod with subtle oil wipe rings)
    ring = 0.5 + 0.5 * np.sin(y * 0.12 + n1 * 2.0)
    vc = 0.76 + 0.08 * n_br - 0.05 * (ring > 0.85)
    save_rgb("m03_chrome_albedo", np.stack([vc, vc, vc * 1.03], -1))
    save_rgb("m03_chrome_normal", h2n(0.5 + 0.04 * n_br, 2.0))
    save_gray("m03_chrome_rough", np.clip(0.06 + 0.09 * (ring > 0.85) + 0.04 * n2, 0.04, 0.24))
    save_gray("m03_chrome_metal", np.full((H, W), 0.98, np.float32))

    # M04 Wet Concrete (heavy dry-dock reinforced concrete walls & deck with tie holes & damp streaks)
    joint = (x % 128 < 2) | (y % 128 < 2)
    damp = np.clip((n3 - 0.50) * 2.8, 0.0, 1.0)
    v = 0.24 + 0.10 * n1 + 0.04 * n2 - 0.07 * damp
    v = np.where(joint, v * 0.48, v)
    save_rgb("m04_wet_concrete_albedo", np.stack([v * 0.97, v * 1.00, v * 1.04], -1))
    save_rgb("m04_wet_concrete_normal", h2n(np.where(joint, 0.18, 0.58 + 0.18 * n1 + 0.08 * n2), 5.0))
    save_gray("m04_wet_concrete_rough", np.clip(0.80 - 0.62 * damp + 0.10 * n2, 0.10, 0.94))
    save_gray("m04_wet_concrete_metal", np.full((H, W), 0.04, np.float32))

    # M05 Oil Stained Floor (dark maintenance deck with glossy iridescent black-amber oil slicks & grates)
    oil = np.clip((fbm(H, W, 55, 4, 5) - 0.52) * 3.5, 0.0, 1.0)
    drain = (y % 256 < 10) & ((x % 16) < 8)
    v = 0.16 + 0.07 * n1 - 0.08 * oil
    alb = np.stack([v + 0.03 * oil, v + 0.02 * oil, v * 1.04], -1)
    alb = np.where(drain[..., None], 0.05, alb)
    save_rgb("m05_oil_floor_albedo", alb)
    save_rgb("m05_oil_floor_normal", h2n(np.where(drain, 0.1, 0.55 + 0.14 * n2 - 0.12 * oil), 4.5))
    save_gray("m05_oil_floor_rough", np.clip(0.70 - 0.62 * oil + 0.12 * n2, 0.05, 0.90))
    save_gray("m05_oil_floor_metal", np.clip(0.12 + 0.22 * oil, 0.05, 0.45))

    # M06 Galvanized Steel Grating (open bar grating pattern + zinc crystal spangle for catwalks!)
    bar = ((x % 16) < 4) | ((y % 32) < 4)
    spangle = fbm(H, W, 66, 3, 28)
    vg = np.where(bar, 0.44 + 0.18 * spangle, 0.05)
    save_rgb("m06_galv_grating_albedo", np.stack([vg * 0.96, vg * 1.00, vg * 1.05], -1))
    save_rgb("m06_galv_grating_normal", h2n(np.where(bar, 0.88 + 0.08 * spangle, 0.05), 7.5))
    save_gray("m06_galv_grating_rough", np.where(bar, 0.30 + 0.16 * spangle, 0.95).astype(np.float32))
    save_gray("m06_galv_grating_metal", np.where(bar, 0.88, 0.10).astype(np.float32))
    save_gray("m06_galv_grating_alpha", np.where(bar, 1.0, 0.0).astype(np.float32))

    # M07 Worn Yellow Safety Paint (chipped OSHA yellow revealing bare dark steel beneath!)
    chip = (n2 > 0.68) | ((y % 128 < 6) & (n1 > 0.45))
    alb = np.where(chip[..., None], np.array([0.24, 0.26, 0.29], np.float32) * (0.7 + 0.5 * n1[..., None]),
                   np.array([0.86, 0.60, 0.08], np.float32) * (0.82 + 0.26 * n1[..., None]))
    save_rgb("m07_worn_yellow_albedo", alb)
    save_rgb("m07_worn_yellow_normal", h2n(np.where(chip, 0.32, 0.72 + 0.08 * n2), 5.0))
    save_gray("m07_worn_yellow_rough", np.where(chip, 0.28, 0.46 + 0.18 * n1).astype(np.float32))
    save_gray("m07_worn_yellow_metal", np.where(chip, 0.88, 0.16).astype(np.float32))

    # M07b Industrial Yellow/Black Hazard Stripes (worn diagonal chevrons!)
    stripe = (((x + y) // 48) % 2 == 0)
    alb_hz = np.where(stripe[..., None], np.array([0.88, 0.62, 0.08], np.float32), np.array([0.07, 0.08, 0.09], np.float32))
    alb_hz = np.where(chip[..., None], alb_hz * 0.65 + 0.12, alb_hz * (0.85 + 0.22 * n1[..., None]))
    save_rgb("m07b_hazard_albedo", alb_hz)

    # M08 Reinforced Ribbed Rubber (hydraulic hoses & heavy bumpers)
    rib = 0.5 + 0.5 * np.sin((x + y * 0.5) * 0.45)
    vr = 0.07 + 0.04 * rib + 0.02 * n2
    save_rgb("m08_rubber_albedo", np.stack([vr, vr, vr * 1.04], -1))
    save_rgb("m08_rubber_normal", h2n(0.45 + 0.35 * rib + 0.10 * n2, 5.5))
    save_gray("m08_rubber_rough", np.clip(0.66 + 0.18 * n1, 0.45, 0.88))
    save_gray("m08_rubber_metal", np.full((H, W), 0.05, np.float32))

    # M09 Copper Pipe (warm metallic copper with oxidized patina bands)
    pat = np.clip((n3 - 0.62) * 3.5, 0.0, 0.75)
    c_base = np.array([0.78, 0.42, 0.24], np.float32) * (0.85 + 0.25 * n_br[..., None])
    c_pat = np.array([0.22, 0.44, 0.36], np.float32)
    alb_cu = c_base * (1.0 - pat[..., None]) + c_pat * pat[..., None]
    save_rgb("m09_copper_albedo", alb_cu)
    save_rgb("m09_copper_normal", h2n(0.5 + 0.15 * n_br + 0.12 * pat, 3.5))
    save_gray("m09_copper_rough", np.clip(0.22 + 0.55 * pat + 0.08 * n2, 0.15, 0.85))
    save_gray("m09_copper_metal", np.clip(0.95 - 0.75 * pat, 0.15, 0.98))

    # M10 Industrial Glass (control room reinforced tinted glass with subtle edge condensation)
    vg = 0.12 + 0.06 * n3
    save_rgb("m10_glass_albedo", np.stack([vg * 0.7, vg * 1.05, vg * 1.25], -1))
    save_rgb("m10_glass_normal", h2n(0.5 + 0.04 * n3, 2.0))
    save_gray("m10_glass_rough", np.clip(0.05 + 0.14 * (n3 > 0.60), 0.04, 0.30))
    save_gray("m10_glass_metal", np.full((H, W), 0.15, np.float32))

    # M11 Rusted Metal (heavy coastal salt corrosion for lower dock pit & ocean-facing columns)
    rw = np.clip((n1 - 0.32) * 2.2, 0.0, 1.0)
    c_st = np.array([0.18, 0.20, 0.22], np.float32)
    c_ru = np.stack([0.42 + 0.16 * n2, 0.16 + 0.08 * n2, 0.07 + 0.04 * n2], -1)
    save_rgb("m11_rusted_metal_albedo", c_st * (1 - rw[..., None]) + c_ru * rw[..., None])
    save_rgb("m11_rusted_metal_normal", h2n(0.4 + 0.32 * rw + 0.15 * n2, 6.5))
    save_gray("m11_rusted_metal_rough", np.clip(0.45 + 0.44 * rw, 0.35, 0.95))
    save_gray("m11_rusted_metal_metal", np.clip(0.72 - 0.65 * rw, 0.05, 0.80))

    # M12 Heat Damaged Steel (iridescent blue/purple/amber thermal temper around weld zones!)
    dist = np.sqrt(((x - W * 0.5) / (W * 0.45)) ** 2 + ((y - H * 0.5) / (H * 0.45)) ** 2) + 0.18 * (n1 - 0.5)
    # Center scorched black -> violet-blue -> bronze-gold -> bare steel!
    r_c = np.where(dist < 0.25, 0.08, np.where(dist < 0.50, 0.26, np.where(dist < 0.72, 0.56, 0.34)))
    g_c = np.where(dist < 0.25, 0.07, np.where(dist < 0.50, 0.18, np.where(dist < 0.72, 0.38, 0.36)))
    b_c = np.where(dist < 0.25, 0.09, np.where(dist < 0.50, 0.46, np.where(dist < 0.72, 0.18, 0.40)))
    alb_ht = np.stack([r_c, g_c, b_c], -1).astype(np.float32) * (0.82 + 0.32 * n2[..., None])
    save_rgb("m12_heat_steel_albedo", alb_ht)
    save_rgb("m12_heat_steel_normal", h2n(0.5 + 0.22 * n2, 4.5))
    save_gray("m12_heat_steel_rough", np.clip(0.24 + 0.32 * (dist < 0.35) + 0.14 * n2, 0.16, 0.75))
    save_gray("m12_heat_steel_metal", np.clip(0.88 - 0.35 * (dist < 0.25), 0.45, 0.95))
    print("HANGAR_V3_PBR_12_OK: generated M01..M12 textures in art/hangar_v3/textures/")

def build_mat(prefix: str, name: str, alpha_file=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (2.0, 2.0, 1.0)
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
    if ta: nt.links.new(ta.outputs["Color"], bsdf.inputs["Base Color"])
    tr = ld("rough", True)
    if tr: nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
    tm = ld("metal", True)
    if tm: nt.links.new(tm.outputs["Color"], bsdf.inputs["Metallic"])
    tn = ld("normal", True)
    if tn:
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = 1.2
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if alpha_file and (TEX / alpha_file).exists():
        im = bpy.data.images.load(str(TEX / alpha_file), check_existing=True); im.colorspace_settings.name = "Non-Color"
        na = nt.nodes.new("ShaderNodeTexImage"); na.image = im
        nt.links.new(mp.outputs["Vector"], na.inputs["Vector"])
        nt.links.new(na.outputs["Color"], bsdf.inputs["Alpha"])
    return m

def render_3_lighting_sheet():
    """Render all 12 materials under 3 lighting conditions (Neutral White, Hangar Cold, Night Welding) in one crisp comparison strip!"""
    specs = [
        ("m01_dark_steel", "M01_PaintedDarkSteel", None),
        ("m02_brushed_steel", "M02_BrushedSteel", None),
        ("m03_chrome", "M03_HydraulicChrome", None),
        ("m04_wet_concrete", "M04_WetConcrete", None),
        ("m05_oil_floor", "M05_OilStainedFloor", None),
        ("m06_galv_grating", "M06_GalvanizedGrating", None),
        ("m07_worn_yellow", "M07_WornYellowPaint", None),
        ("m08_rubber", "M08_ReinforcedRubber", None),
        ("m09_copper", "M09_CopperPipe", None),
        ("m10_glass", "M10_IndustrialGlass", None),
        ("m11_rusted_metal", "M11_RustedMetal", None),
        ("m12_heat_steel", "M12_HeatDamagedSteel", None),
    ]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for idx, (pref, nm, af) in enumerate(specs):
        r, c = idx // 6, idx % 6
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=18, radius=0.82, location=((c - 2.5) * 2.1, 0.0, (0.5 - r) * 2.1))
        ob = bpy.context.active_object
        for p in ob.data.polygons: p.use_smooth = True
        ob.data.materials.append(build_mat(pref, nm, af))
    # Floor & backdrop
    bpy.ops.mesh.primitive_plane_add(size=28, location=(0, 2.2, 0), rotation=(math.pi / 2, 0, 0))
    bg_m = bpy.data.materials.new("BG"); bg_m.use_nodes = True
    bg_m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.04, 0.05, 0.06, 1.0)
    bpy.context.active_object.data.materials.append(bg_m)

    cd = bpy.data.cameras.new("MCam"); co = bpy.data.objects.new("MCam", cd)
    sc.collection.objects.link(co); sc.camera = co
    co.location = (0, -10.8, 0.0); co.rotation_euler = Euler((math.pi / 2, 0, 0), "XYZ")
    cd.lens = 42

    w = bpy.data.worlds.new("MW"); sc.world = w; w.use_nodes = True
    wbg = w.node_tree.nodes["Background"]

    ld1 = bpy.data.lights.new("Key", type="AREA"); ld1.size = 6.0
    l1 = bpy.data.objects.new("Key", ld1); sc.collection.objects.link(l1)
    l1.location = (-5.5, -6.5, 5.0); l1.rotation_euler = Euler((math.radians(55), 0, math.radians(-38)), "XYZ")

    ld2 = bpy.data.lights.new("Rim", type="AREA"); ld2.size = 5.0
    l2 = bpy.data.objects.new("Rim", ld2); sc.collection.objects.link(l2)
    l2.location = (6.0, -4.5, -2.5); l2.rotation_euler = Euler((math.radians(105), 0, math.radians(45)), "XYZ")

    sc.render.engine = "BLENDER_EEVEE"
    if hasattr(sc.eevee, "taa_render_samples"): sc.eevee.taa_render_samples = 16
    sc.render.resolution_x = 1200; sc.render.resolution_y = 440
    sc.view_settings.view_transform = "AgX"

    strips = []
    presets = [
        ("neutral", (0.28, 0.28, 0.28), 1.0, (1.0, 1.0, 1.0), 420, (0.9, 0.95, 1.0), 180),
        ("hangar",  (0.06, 0.11, 0.17), 1.0, (0.62, 0.86, 1.0), 580, (1.0, 0.56, 0.16), 280),
        ("night",   (0.02, 0.04, 0.08), 1.0, (0.35, 0.72, 1.0), 320, (1.0, 0.44, 0.08), 520),
    ]
    for pname, wc, ws, kcol, ke, rcol, re in presets:
        wbg.inputs["Color"].default_value = (*wc, 1.0); wbg.inputs["Strength"].default_value = ws
        ld1.color = kcol; ld1.energy = ke
        ld2.color = rcol; ld2.energy = re
        p_out = MAT_OUT / f"mat_v3_{pname}.png"
        sc.render.filepath = str(p_out)
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(str(p_out))
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        bpy.data.images.remove(im)
        strips.append(arr)

    # Stack top-to-bottom: Neutral White -> Hangar Cold -> Night Maintenance Welding
    sep = np.ones((6, 1200, 4), dtype=np.float32); sep[..., :3] = (0.22, 0.85, 1.0)
    combo = np.concatenate([strips[2], sep, strips[1], sep, strips[0]], axis=0)
    save_png("MaterialLibrary_V3_3Lights", combo, folder=MAT_OUT)
    print("MATERIAL_SHEET_3LIGHTS_OK: MaterialLibrary_V3_3Lights.png")

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    gen_all_12_materials()
    render_3_lighting_sheet()
