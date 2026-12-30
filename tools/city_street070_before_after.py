"""PILOT_LIFT_CITY — MỐC C4: IDENTICAL-CAMERA BEFORE/AFTER & 4-STEP PLAYTEST SEQUENCE RENDERS
Renders BOTH Shanghai and New York directly from the exact CityArenaContract070 coordinates (1u = 1m):
  - Before (Hollow Center World050/060) vs After (PILOT_LIFT_CITY In-Street Arena) from IDENTICAL camera pose!
  - 4-Step Playtest Sequence per city:
      1. Drop Point (0, 47) — close flanking facades (X=+-40), cars/taxis/bus & streetlamps at Mech's boots, open sky!
      2. 2-Intersection Chase (Shanghai under 38u Overpass / New York past Pocket Park & Staggered Intersections)
      3. Wall-Pin Rear Camera View (blocking facade faded to translucent glass so Boss remains 100% visible + Floor-3 breach!)
      4. Post-Collapse Rubble on Central Ave + Titan Flanking via West/East Loop!
  - Saves editable .blend scenes to art/city_street070/{Shanghai,NewYork}_CityArena070.blend
  - Outputs:
      renders/city_street070/Shanghai_CityArena_BeforeAfter.png
      renders/city_street070/Shanghai_CityArena_4Steps.png
      renders/city_street070/NewYork_CityArena_BeforeAfter.png
      renders/city_street070/NewYork_CityArena_4Steps.png
"""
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
OUT_BL = ROOT / "art" / "city_street070"
REN_DIR = ROOT / "renders" / "city_street070"
OUT_BL.mkdir(parents=True, exist_ok=True)
REN_DIR.mkdir(parents=True, exist_ok=True)

# Coordinate mapping: Roblox (x, y, z) -> Blender (x, -z, y) so North (-Z in Roblox) = +Y in Blender!
def rb2bl(x, y, z):
    return (float(x), float(-z), float(y))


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


def compose_before_after(before_p: Path, after_p: Path, out_p: Path):
    W, H, gap = 720, 405, 8
    canvas = np.zeros((H, W * 2 + gap, 4), dtype=np.uint8)
    canvas[..., :3] = (12, 16, 22); canvas[..., 3] = 255
    b = load_png_arr(before_p, W, H); b[:8, :, :3] = (232, 128, 36); canvas[:, :W] = b
    a = load_png_arr(after_p, W, H); a[:8, :, :3] = (40, 224, 152); canvas[:, W + gap:] = a
    write_png_rgba(out_p, canvas)


def compose_2x2(paths: list, out_p: Path):
    tw, th, gap = 480, 270, 8
    W, H = 2 * tw + 3 * gap, 2 * th + 3 * gap
    canvas = np.zeros((H, W, 4), dtype=np.uint8)
    canvas[..., :3] = (10, 14, 20); canvas[..., 3] = 255
    for idx, p in enumerate(paths[:4]):
        r, c = idx // 2, idx % 2
        tile = load_png_arr(p, tw, th)
        tile[:6, :, :3] = (46, 210, 245)
        canvas[gap + r * (th + gap):gap + r * (th + gap) + th, gap + c * (tw + gap):gap + c * (tw + gap) + tw] = tile
    write_png_rgba(out_p, canvas)


def setup_cycles(sc, samples=10, rx=720, ry=405, exp=0.35):
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2; sc.cycles.diffuse_bounces = 1; sc.cycles.glossy_bounces = 2
    sc.cycles.transparent_max_bounces = 8; sc.cycles.use_light_tree = False; sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"): sc.render.compositor_device = "CPU"
    sc.render.resolution_x = rx; sc.render.resolution_y = ry
    sc.render.image_settings.media_type = "IMAGE"; sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = exp


def mk_mat(name, col, met=0.1, rough=0.45, emit=None, estr=0.0, alpha=1.0, coat=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    if not m.use_nodes: m.use_nodes = True
    if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"): m.cycles.emission_sampling = "NONE"
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*col, 1.0)
        bsdf.inputs["Metallic"].default_value = met
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Alpha"].default_value = alpha
        if coat > 0 and "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
            bsdf.inputs["Coat Roughness"].default_value = 0.05
        if emit and estr > 0:
            bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
            bsdf.inputs["Emission Strength"].default_value = estr
    return m


def add_box(bm, sx, sy, sz, loc_bl, rot=(0, 0, 0), mat_idx=0):
    m = Matrix.Translation(loc_bl) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    vset = set(ret["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx


def create_mech_proxy(col, name, rx, rz, yaw_deg, mats):
    """Articulated 27u Titan silhouette (Gipsy/Striker scale: W=16u, H=27u) for exact visual scale proof."""
    bm = bmesh.new()
    # Legs, pelvis, armored torso, shoulders, arms, visor head, glowing chest reactor
    for s in (-1, 1):
        add_box(bm, 3.6, 5.4, 2.2, (s * 3.4, 0.4, 1.1), mat_idx=0)    # feet
        add_box(bm, 3.2, 3.6, 10.2, (s * 3.5, 0.0, 7.2), mat_idx=0)   # legs
        add_box(bm, 4.8, 5.2, 4.8, (s * 7.0, 0.0, 21.8), mat_idx=0)   # heavy pauldrons (W ~ 18.8u)
        add_box(bm, 3.2, 3.4, 10.5, (s * 7.6, -0.4, 14.5), mat_idx=1) # arms
    add_box(bm, 9.6, 5.4, 3.2, (0, 0, 13.5), mat_idx=1)               # pelvis
    add_box(bm, 11.4, 6.4, 8.8, (0, 0, 19.6), mat_idx=0)              # chest
    add_box(bm, 3.2, 0.8, 3.2, (0, 3.3, 19.6), mat_idx=2)             # chest reactor glow
    add_box(bm, 3.8, 3.8, 3.4, (0, 0.4, 25.4), mat_idx=0)             # head
    add_box(bm, 2.8, 0.6, 1.0, (0, 2.3, 25.5), mat_idx=2)             # glowing visor
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    ob.location = rb2bl(rx, 0, rz)
    ob.rotation_euler = (0, 0, math.radians(yaw_deg))
    col.objects.link(ob)
    return ob


def create_boss_proxy(col, name, rx, rz, yaw_deg, mats):
    """Bulky 34u Boss silhouette (Leviathan 1.38x Otachi ground body: W=32u, H=34u) with bioluminescent dorsal spines."""
    bm = bmesh.new()
    add_box(bm, 24.0, 26.0, 18.0, (0, 0, 17.5), mat_idx=0)            # massive torso
    add_box(bm, 12.0, 14.0, 11.0, (0, 17.0, 24.0), mat_idx=0)         # jaw/head
    add_box(bm, 8.0, 2.0, 4.0, (0, 23.5, 22.5), mat_idx=1)            # glowing bioluminescent maw
    for s in (-1, 1):
        add_box(bm, 7.5, 9.0, 19.0, (s * 14.0, 6.0, 11.0), (0.2, 0, 0), mat_idx=0)  # forelimbs (span 34u!)
        add_box(bm, 6.5, 8.5, 16.0, (s * 11.0, -9.0, 8.5), mat_idx=0)               # hind legs
    # Tail + glowing dorsal spines
    for k in range(4):
        add_box(bm, 8.0 - k * 1.4, 9.5, 7.0 - k * 1.1, (0, -16 - k * 8.5, 12 - k * 2.0), mat_idx=0)
        add_box(bm, 2.2, 3.2, 5.2, (0, 10 - k * 7.5, 28.5 - k * 1.8), mat_idx=1)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    ob.location = rb2bl(rx, 0, rz)
    ob.rotation_euler = (0, 0, math.radians(yaw_deg))
    col.objects.link(ob)
    return ob


def build_building_obj(col, spec, mats, seed):
    """Detailed commercial tower with setbacks, storefront glow, neon blade signs, windows, fire escapes (NY)."""
    cx, cz, sx, sy, sz = spec["cx"], spec["cz"], spec["sx"], spec["sy"], spec["sz"]
    face = spec["face"]
    bm = bmesh.new()
    rng = random.Random(seed)
    # Main tower mass (slot 0 = wall, 1 = setback/trim, 2 = glass/warm win, 3 = neon/accent, 4 = dark steel)
    add_box(bm, sx, sz, sy, (0, 0, sy * 0.5), mat_idx=0)
    add_box(bm, sx * 0.76, sz * 0.76, 11.0, (0, 0, sy + 5.5), mat_idx=1)
    add_box(bm, sx + 3.0, sz + 3.0, 0.5, (0, 0, 0.25), mat_idx=1)  # raised sidewalk curb
    # Glowing ground-floor retail storefronts + marquee
    fx = face * (sx * 0.5 + 0.3)
    add_box(bm, 0.5, sz * 0.86, 4.2, (fx, 0, 2.4), mat_idx=2)
    add_box(bm, 1.4, sz * 0.86, 0.9, (fx + face * 0.5, 0, 5.1), mat_idx=3)
    # Vertical neon signs (Shanghai) or iron fire escapes (NY brick)
    if spec.get("neon"):
        add_box(bm, 0.7, 1.8, 18.0, (fx + face * 0.6, sz * 0.24, 24.0), mat_idx=3)
        add_box(bm, 0.7, 1.6, 14.0, (fx + face * 0.6, -sz * 0.24, 42.0), mat_idx=3)
    if spec.get("fire_escape"):
        for fl in range(1, 6):
            add_box(bm, 1.8, 7.2, 0.35, (fx + face * 0.9, -sz * 0.14, 7.5 + fl * 7.8), mat_idx=4)
    # Varied lit windows on street face + south/north faces
    for fl in range(2, int(sy // 5.2)):
        wy = fl * 5.2
        for k in range(-3, 4):
            if rng.random() < 0.62:
                add_box(bm, 0.35, 3.2, 2.1, (fx, k * (sz / 8.0), wy), mat_idx=2)
            if rng.random() < 0.52:
                add_box(bm, 3.2, 0.35, 2.1, (k * (sx / 8.0), -sz * 0.5 - 0.2, wy), mat_idx=2)
    me = bpy.data.meshes.new(spec["id"]); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new(spec["id"], me)
    ob.location = rb2bl(cx, 0, cz)
    col.objects.link(ob)
    return ob


def build_rubble_pile(col, name, rx, rz, mats):
    bm = bmesh.new()
    rng = random.Random(909)
    for _ in range(22):
        ox, oy = rng.uniform(-16, 16), rng.uniform(-14, 14)
        sx, sy, sz = rng.uniform(2.5, 7.5), rng.uniform(2.5, 7.0), rng.uniform(1.6, 5.2)
        add_box(bm, sx, sy, sz, (ox, oy, sz * 0.45), (rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 3.1)), 0)
    for _ in range(6):
        add_box(bm, 0.5, 9.0, 0.5, (rng.uniform(-12, 12), rng.uniform(-10, 10), 4.2), (0.35, rng.uniform(-0.4, 0.4), rng.uniform(0, 3.1)), 1)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    ob.location = rb2bl(rx, 0, rz)
    col.objects.link(ob)
    return ob


def render_cam(sc, cam, out_p: Path, loc_rb, tgt_rb, fov=62):
    p = Vector(rb2bl(*loc_rb))
    t = Vector(rb2bl(*tgt_rb))
    cam.location = p
    cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    sc.render.filepath = str(out_p)
    bpy.ops.render.render(write_still=True)
    print(f"  RENDER_OK: {out_p.name}", flush=True)


def build_and_render_city(city: str):
    print(f"\n=== BUILDING & RENDERING {city.upper()} CITY ARENA 070 ===")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    setup_cycles(sc, samples=10, rx=720, ry=405, exp=0.45 if city == "Shanghai" else 0.40)

    # Night rain (Shanghai) or Dramatic Dusk Evacuation (New York) sky
    w = bpy.data.worlds.new(f"{city}_World")
    sc.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    if city == "Shanghai":
        bg.inputs["Color"].default_value = (0.045, 0.085, 0.145, 1.0)
        bg.inputs["Strength"].default_value = 0.72
    else:
        bg.inputs["Color"].default_value = (0.14, 0.11, 0.13, 1.0)
        bg.inputs["Strength"].default_value = 0.95

    sun = bpy.data.objects.new("CitySun", bpy.data.lights.new("CitySun", "SUN"))
    sun.data.energy = 1.6 if city == "Shanghai" else 2.6
    sun.data.color = (0.65, 0.82, 1.0) if city == "Shanghai" else (1.0, 0.78, 0.56)
    sun.rotation_euler = Euler((math.radians(52), math.radians(12), math.radians(-35)), "XYZ")
    sc.collection.objects.link(sun)

    # Street fill lamps lighting the canyon road & Titan silhouette cleanly
    for idx, (lx, ly, lz, rgb, en) in enumerate([
        (0, 34, 47, (0.55, 0.88, 1.0) if city == "Shanghai" else (1.0, 0.80, 0.52), 16000),
        (0, 32, -32, (1.0, 0.74, 0.36), 14000),
        (-96, 30, -18, (0.45, 0.84, 1.0), 12000),
        (0, 42, -110, (0.45, 0.78, 1.0), 18000),
    ]):
        lt = bpy.data.objects.new(f"StreetArea_{idx}", bpy.data.lights.new(f"StreetArea_{idx}", "AREA"))
        lt.data.energy = en; lt.data.size = 18.0; lt.data.color = rgb
        lt.location = rb2bl(lx, ly, lz)
        lt.rotation_euler = (Vector(rb2bl(lx, 0, lz - 8)) - lt.location).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lt)

    # Materials
    m_asphalt = mk_mat("C70_Asphalt", (0.045, 0.052, 0.064), met=0.1, rough=0.14, coat=0.75)
    m_water   = mk_mat("C70_River",   (0.02, 0.08, 0.13), met=0.1, rough=0.05, coat=0.9)
    m_lineY   = mk_mat("C70_LineY",   (0.95, 0.75, 0.18), emit=(0.95, 0.72, 0.16), estr=1.6)
    m_lineW   = mk_mat("C70_LineW",   (0.85, 0.88, 0.92), rough=0.4)
    m_glass   = mk_mat("C70_GlassTower", (0.10, 0.18, 0.26), met=0.35, rough=0.18, coat=0.5)
    m_brick   = mk_mat("C70_NYCBrick",   (0.36, 0.17, 0.12), met=0.02, rough=0.78)
    m_stone   = mk_mat("C70_Limestone",  (0.34, 0.33, 0.31), met=0.05, rough=0.68)
    m_trim    = mk_mat("C70_Trim",       (0.16, 0.19, 0.24), met=0.4, rough=0.45)
    m_winWarm = mk_mat("C70_WinWarm",    (1.0, 0.84, 0.50), emit=(1.0, 0.80, 0.42), estr=3.2)
    m_neonC   = mk_mat("C70_NeonCyan",   (0.15, 0.90, 1.0), emit=(0.15, 0.88, 1.0), estr=6.0)
    m_neonP   = mk_mat("C70_NeonPink",   (1.0, 0.22, 0.58), emit=(1.0, 0.20, 0.55), estr=5.5)
    m_neonA   = mk_mat("C70_NeonAmber",  (1.0, 0.70, 0.22), emit=(1.0, 0.66, 0.18), estr=5.0)
    m_steel   = mk_mat("C70_DarkSteel",  (0.12, 0.14, 0.17), met=0.78, rough=0.40)
    m_mechA   = mk_mat("C70_MechArmor",  (0.18, 0.32, 0.44), met=0.82, rough=0.28)
    m_mechD   = mk_mat("C70_MechJoint",  (0.12, 0.14, 0.18), met=0.85, rough=0.42)
    m_mechG   = mk_mat("C70_MechCore",   (0.35, 0.92, 1.0), emit=(0.35, 0.92, 1.0), estr=9.0)
    m_bossA   = mk_mat("C70_BossHide",   (0.14, 0.12, 0.16), met=0.15, rough=0.35, coat=0.45)
    m_bossG   = mk_mat("C70_BossGlow",   (0.18, 0.95, 0.88), emit=(0.18, 0.95, 0.88), estr=7.5)
    m_carY    = mk_mat("C70_TaxiYellow", (0.94, 0.72, 0.10), met=0.3, rough=0.22, coat=0.6)
    m_carT    = mk_mat("C70_SHTaxi",     (0.12, 0.64, 0.58), met=0.3, rough=0.22, coat=0.6)
    m_carB    = mk_mat("C70_BusBlue",    (0.14, 0.36, 0.68), met=0.25, rough=0.28)
    m_fade    = mk_mat("C70_FadedFacade",(0.35, 0.78, 0.95), met=0.1, rough=0.2, emit=(0.18, 0.62, 0.85), estr=0.6, alpha=0.18)
    m_breach  = mk_mat("C70_BreachFire", (1.0, 0.45, 0.12), emit=(1.0, 0.42, 0.10), estr=7.5)
    m_grass   = mk_mat("C70_ParkGrass",  (0.14, 0.34, 0.16), met=0.0, rough=0.82)
    m_rubble  = mk_mat("C70_Rubble",     (0.32, 0.33, 0.35), met=0.0, rough=0.88)

    # Base ground + river + iconic distant skyline (present in BOTH Before and After!)
    col_base = bpy.data.collections.new("00_BaseAndSkyline"); sc.collection.children.link(col_base)
    bm_g = bmesh.new()
    add_box(bm_g, 1400, 1200, 2.0, rb2bl(0, -3.2, -160), mat_idx=1)  # river/ocean
    add_box(bm_g, 310, 320, 1.0, rb2bl(0, -0.5, 0), mat_idx=0)       # main city pad
    # Center lane stripes & crosswalks
    add_box(bm_g, 0.6, 250, 0.08, rb2bl(-1.1, 0.06, -10), mat_idx=2)
    add_box(bm_g, 0.6, 250, 0.08, rb2bl( 1.1, 0.06, -10), mat_idx=2)
    for zcw in (56, 6, -38, -96):
        for xcw in range(-28, 30, 8):
            add_box(bm_g, 3.6, 5.0, 0.08, rb2bl(xcw, 0.06, zcw), mat_idx=3)
    me_g = bpy.data.meshes.new("CityGround"); bm_g.to_mesh(me_g); bm_g.free()
    for m in (m_asphalt, m_water, m_lineY, m_lineW): me_g.materials.append(m)
    col_base.objects.link(bpy.data.objects.new("CityGround", me_g))

    # Distant skyline (Shanghai Lujiazui OR One WTC + Lower Manhattan)
    bm_s = bmesh.new()
    if city == "Shanghai":
        # Oriental Pearl (-136, -402), Jin Mao (-26, -430), SWFC (+42, -414), Shanghai Tower (+128, -418)
        add_box(bm_s, 10, 10, 165, rb2bl(-136, 82, -402), mat_idx=0)
        add_box(bm_s, 28, 28, 28, rb2bl(-136, 58, -402), mat_idx=2)
        add_box(bm_s, 20, 20, 20, rb2bl(-136, 114, -402), mat_idx=2)
        add_box(bm_s, 32, 32, 150, rb2bl(-26, 75, -430), mat_idx=0)
        add_box(bm_s, 38, 32, 172, rb2bl(42, 86, -414), mat_idx=0)
        add_box(bm_s, 42, 42, 204, rb2bl(128, 102, -418), (0, 0, 0.35), mat_idx=0)
        for bx in range(-280, 300, 46):
            add_box(bm_s, 32, 30, 90 + (abs(bx) % 60), rb2bl(bx, 48, -435), mat_idx=0)
            add_box(bm_s, 24, 2, 1.8, rb2bl(bx, 8, -380), mat_idx=1)
    else:
        # One WTC (-18, -360) + Midtown/Lower Manhattan towers
        add_box(bm_s, 40, 40, 162, rb2bl(-18, 81, -360), mat_idx=0)
        add_box(bm_s, 3, 3, 42, rb2bl(-18, 182, -360), mat_idx=1)
        for bx in range(-180, 200, 44):
            add_box(bm_s, 34, 34, 96 + (abs(bx) % 52), rb2bl(bx, 50, -372), mat_idx=0)
            add_box(bm_s, 22, 2, 1.8, rb2bl(bx, 18, -352), mat_idx=1)
    me_s = bpy.data.meshes.new("Skyline"); bm_s.to_mesh(me_s); bm_s.free()
    for m in (m_glass, m_neonC, m_neonP): me_s.materials.append(m)
    col_base.objects.link(bpy.data.objects.new("Skyline", me_s))

    # Mech (27u) + Boss (34u) actors
    col_act = bpy.data.collections.new("01_Actors"); sc.collection.children.link(col_act)
    mech = create_mech_proxy(col_act, "Titan_27u", 0, 47, 0, (m_mechA, m_mechD, m_mechG))
    boss = create_boss_proxy(col_act, "Boss_34u", 0, -28, 180, (m_bossA, m_bossG))

    # Collection for NEW In-Street Arena (hidden during "BEFORE" render to prove exact Before vs After!)
    col_new = bpy.data.collections.new("02_NewInStreetArena"); sc.collection.children.link(col_new)
    building_objs = {}
    if city == "Shanghai":
        specs = [
            {"id": "SH_Blk_CanyonSW", "cx": -58, "cz":  28, "sx": 36, "sy": 68, "sz": 36, "face":  1, "wall": m_glass, "neon": m_neonC},
            {"id": "SH_Blk_CanyonSE", "cx":  58, "cz":  28, "sx": 36, "sy": 76, "sz": 36, "face": -1, "wall": m_glass, "neon": m_neonA},
            {"id": "SH_Blk_NorthW",   "cx": -58, "cz": -82, "sx": 36, "sy": 84, "sz": 34, "face":  1, "wall": m_stone, "neon": m_neonP},
            {"id": "SH_Blk_NorthE",   "cx":  58, "cz": -82, "sx": 36, "sy": 92, "sz": 34, "face": -1, "wall": m_glass, "neon": m_neonC},
            {"id": "SH_Blk_OuterSW",  "cx": -132,"cz":  26, "sx": 30, "sy": 60, "sz": 52, "face":  1, "wall": m_stone, "neon": m_neonA},
            {"id": "SH_Blk_OuterNW",  "cx": -132,"cz": -78, "sx": 30, "sy": 68, "sz": 44, "face":  1, "wall": m_stone, "neon": m_neonC},
            {"id": "SH_Blk_OuterSE",  "cx":  132,"cz":  26, "sx": 30, "sy": 72, "sz": 52, "face": -1, "wall": m_glass, "neon": m_neonP},
            {"id": "SH_Blk_OuterNE",  "cx":  132,"cz": -78, "sx": 30, "sy": 80, "sz": 44, "face": -1, "wall": m_glass, "neon": m_neonA},
        ]
        for idx, sp in enumerate(specs):
            building_objs[sp["id"]] = build_building_obj(col_new, sp, (sp["wall"], m_trim, m_winWarm, sp["neon"], m_steel), 100 + idx)
        # Shanghai Elevated Overpass (Z=-14, deckY=39.5, clearHeight=38u)
        bm_ov = bmesh.new()
        add_box(bm_ov, 248, 12, 3.0, rb2bl(0, 39.5, -14), mat_idx=0)
        add_box(bm_ov, 244, 0.7, 0.7, rb2bl(0, 38.0, -20.2), mat_idx=1)
        add_box(bm_ov, 244, 0.7, 0.7, rb2bl(0, 38.0,  -7.8), mat_idx=1)
        for px in (-115, -42, 42, 115):
            add_box(bm_ov, 3.6, 5.2, 38.0, rb2bl(px, 19.0, -14), mat_idx=0)
        me_ov = bpy.data.meshes.new("SH_Overpass"); bm_ov.to_mesh(me_ov); bm_ov.free()
        for m in (m_trim, m_neonC): me_ov.materials.append(m)
        col_new.objects.link(bpy.data.objects.new("SH_Overpass", me_ov))
    else:
        specs = [
            {"id": "NY_Blk_EastDrop",  "cx":  58, "cz":  31, "sx": 36, "sy": 80, "sz": 34, "face": -1, "wall": m_glass, "neon": m_neonA},
            {"id": "NY_Blk_WestDrop",  "cx": -58, "cz":  42, "sx": 36, "sy": 64, "sz": 18, "face":  1, "wall": m_brick, "neon": m_neonA, "fire_escape": True},
            {"id": "NY_Blk_WestStag",  "cx": -58, "cz": -24, "sx": 36, "sy": 88, "sz": 36, "face":  1, "wall": m_stone, "neon": m_neonA},
            {"id": "NY_Blk_EastNorth", "cx":  58, "cz": -82, "sx": 36, "sy": 96, "sz": 32, "face": -1, "wall": m_glass, "neon": m_neonC},
            {"id": "NY_Blk_WestNorth", "cx": -58, "cz": -82, "sx": 36, "sy": 76, "sz": 32, "face":  1, "wall": m_brick, "neon": m_neonA, "fire_escape": True},
            {"id": "NY_Blk_SouthW",    "cx": -62, "cz": 136, "sx": 44, "sy": 72, "sz": 32, "face":  1, "wall": m_brick, "neon": m_neonA, "fire_escape": True},
            {"id": "NY_Blk_SouthE",    "cx":  62, "cz": 136, "sx": 44, "sy": 84, "sz": 32, "face": -1, "wall": m_stone, "neon": m_neonA},
            {"id": "NY_Blk_LoopW1",    "cx": -134,"cz":  18, "sx": 30, "sy": 76, "sz": 54, "face":  1, "wall": m_brick, "neon": m_neonA},
            {"id": "NY_Blk_LoopW2",    "cx": -134,"cz": -72, "sx": 30, "sy": 88, "sz": 46, "face":  1, "wall": m_stone, "neon": m_neonA},
            {"id": "NY_Blk_LoopE1",    "cx":  134,"cz":  20, "sx": 30, "sy": 92, "sz": 54, "face": -1, "wall": m_glass, "neon": m_neonC},
            {"id": "NY_Blk_LoopE2",    "cx":  134,"cz": -72, "sx": 30, "sy": 100,"sz": 46, "face": -1, "wall": m_glass, "neon": m_neonA},
        ]
        for idx, sp in enumerate(specs):
            building_objs[sp["id"]] = build_building_obj(col_new, sp, (sp["wall"], m_trim, m_winWarm, sp["neon"], m_steel), 200 + idx)
        # Manhattan Pocket Park (-60, +14) with glowing fountain & lush trees
        bm_pk = bmesh.new()
        add_box(bm_pk, 36, 30, 0.35, rb2bl(-60, 0.18, 14), mat_idx=0)
        add_box(bm_pk, 6.2, 6.2, 1.4, rb2bl(-70, 0.7, 6), mat_idx=1)
        add_box(bm_pk, 4.6, 4.6, 0.5, rb2bl(-70, 1.4, 6), mat_idx=2)
        for tx, tz in ((-73, 24), (-47, 25), (-73, 3), (-47, 4)):
            add_box(bm_pk, 1.2, 1.2, 4.5, rb2bl(tx, 2.2, tz), mat_idx=1)
            add_box(bm_pk, 5.4, 5.4, 5.2, rb2bl(tx, 6.8, tz), mat_idx=0)
        me_pk = bpy.data.meshes.new("NY_PocketPark"); bm_pk.to_mesh(me_pk); bm_pk.free()
        for m in (m_grass, m_stone, m_neonC): me_pk.materials.append(m)
        col_new.objects.link(bpy.data.objects.new("NY_PocketPark", me_pk))

    # Drop-Zone Cars, Taxis, Bus & Glowing Streetlamps right at Mech's boots!
    bm_pr = bmesh.new()
    car_mat = 0 if city == "NewYork" else 1
    for cx, cz, ln, ht, mat_i in [
        (-29, 45, 5.0, 1.6, car_mat), (29, 47, 5.0, 1.6, car_mat),
        (-30, 34, 10.6, 3.1, 2),      (30, 36, 5.0, 1.6, car_mat),
        (-29, -18, 5.0, 1.6, car_mat),(29, -22, 5.0, 1.6, 2),
    ]:
        add_box(bm_pr, 2.5, ln, ht, rb2bl(cx, ht * 0.5 + 0.1, cz), mat_idx=mat_i)
        add_box(bm_pr, 2.0, 0.35, 0.4, rb2bl(cx, ht * 0.55, cz - ln * 0.5), mat_idx=3)
    for lx, lz in ((-35, 48), (35, 48), (-35, 30), (35, 30), (-35, -18), (35, -18), (-35, -60), (35, -60)):
        dir_in = 1 if lx < 0 else -1
        add_box(bm_pr, 0.5, 0.5, 9.0, rb2bl(lx, 4.5, lz), mat_idx=4)
        add_box(bm_pr, 2.8, 0.4, 0.4, rb2bl(lx + dir_in * 1.3, 8.9, lz), mat_idx=4)
        add_box(bm_pr, 1.3, 0.7, 0.45, rb2bl(lx + dir_in * 2.3, 8.6, lz), mat_idx=3)
    me_pr = bpy.data.meshes.new("DropZoneStreetProps"); bm_pr.to_mesh(me_pr); bm_pr.free()
    for m in (m_carY, m_carT, m_carB, m_winWarm, m_steel): me_pr.materials.append(m)
    col_new.objects.link(bpy.data.objects.new("DropZoneStreetProps", me_pr))

    # Optional breach glow + rubble pile (hidden until Steps 3 & 4!)
    col_fx = bpy.data.collections.new("03_PlaytestFX"); sc.collection.children.link(col_fx)
    breach_x = -40 if city == "Shanghai" else 40
    breach_z = 28 if city == "Shanghai" else 31
    bm_br = bmesh.new()
    add_box(bm_br, 2.8, 9.5, 7.5, rb2bl(breach_x, 12.0, breach_z), mat_idx=0)
    me_br = bpy.data.meshes.new("Floor3BreachFX"); bm_br.to_mesh(me_br); bm_br.free()
    me_br.materials.append(m_breach)
    breach_obj = bpy.data.objects.new("Floor3BreachFX", me_br)
    breach_obj.hide_render = True
    col_fx.objects.link(breach_obj)

    rubble_obj = build_rubble_pile(col_fx, "CollapsedRubble", -58 if city == "Shanghai" else 58, breach_z, (m_rubble, m_steel))
    rubble_obj.hide_render = True

    cam = bpy.data.objects.new("CityCam", bpy.data.cameras.new("CityCam"))
    sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens_unit = "FOV"; cam.data.clip_end = 2500.0

    # Save editable Blender master file (with NEW In-Street Arena visible!)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / f"{city}_CityArena070.blend"))

    # === 1. BEFORE (OLD HOLLOW CENTER) vs AFTER (NEW IN-STREET ARENA) FROM IDENTICAL CAMERA! ===
    same_cam_loc = (10, 19, 86)
    same_cam_tgt = (0, 15, -18)
    for ob in col_new.objects: ob.hide_render = True
    p_before = REN_DIR / f"{city}_Before_Hollow.png"
    render_cam(sc, cam, p_before, same_cam_loc, same_cam_tgt, fov=64)

    for ob in col_new.objects: ob.hide_render = False
    p_after = REN_DIR / f"{city}_Step1_DropInStreet.png"
    render_cam(sc, cam, p_after, same_cam_loc, same_cam_tgt, fov=64)
    compose_before_after(p_before, p_after, REN_DIR / f"{city}_CityArena_BeforeAfter.png")

    # === 2. STEP 2: CHASE ACROSS 2 INTERSECTIONS (Overpass in SH / Pocket Park & Staggered Ave in NY) ===
    mech.location = rb2bl(0, 0, -42 if city == "Shanghai" else -18)
    boss.location = rb2bl(0, 0, -108)
    p_step2 = REN_DIR / f"{city}_Step2_Chase2Intersections.png"
    render_cam(sc, cam, p_step2, (12, 22, 8 if city == "Shanghai" else 22), (0, 18, -95), fov=64)

    # === 3. STEP 3: WALL-PIN REAR CAMERA WITH CLIENT OCCLUDER FADE + FLOOR-3 BREACH ===
    target_id = "SH_Blk_CanyonSW" if city == "Shanghai" else "NY_Blk_EastDrop"
    t_obj = building_objs[target_id]
    orig_mats = list(t_obj.data.materials)
    t_obj.data.materials.clear()
    for _ in orig_mats: t_obj.data.materials.append(m_fade)  # Client LocalTransparencyModifier=0.80 preview!
    breach_obj.hide_render = False
    if city == "Shanghai":
        mech.location = rb2bl(-30, 0, 28); boss.location = rb2bl(10, 0, 20)
        cam_wp, tgt_wp = (-74, 24, 46), (8, 16, 20)
    else:
        mech.location = rb2bl(30, 0, 31); boss.location = rb2bl(-10, 0, 22)
        cam_wp, tgt_wp = (76, 24, 48), (-8, 16, 22)
    p_step3 = REN_DIR / f"{city}_Step3_WallPinFadeAndSlam.png"
    render_cam(sc, cam, p_step3, cam_wp, tgt_wp, fov=64)

    # === 4. STEP 4: POST-COLLAPSE RUBBLE + TITAN FLANKING VIA WEST/EAST LOOP ===
    t_obj.hide_render = True
    breach_obj.hide_render = True
    rubble_obj.hide_render = False
    mech.location = rb2bl(-96 if city == "Shanghai" else -98, 0, -14)
    boss.location = rb2bl(0, 0, -108)
    p_step4 = REN_DIR / f"{city}_Step4_CollapseLoopDetour.png"
    render_cam(sc, cam, p_step4, (-96 if city == "Shanghai" else -98, 28, 38), (-54, 12, -55), fov=66)

    compose_2x2([p_after, p_step2, p_step3, p_step4], REN_DIR / f"{city}_CityArena_4Steps.png")


if __name__ == "__main__":
    t0 = time.time()
    build_and_render_city("Shanghai")
    build_and_render_city("NewYork")
    print(f"CITY_STREET070_RENDERS_COMPLETE in {time.time() - t0:.1f}s", flush=True)
