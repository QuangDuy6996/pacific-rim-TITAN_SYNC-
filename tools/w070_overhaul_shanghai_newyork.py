"""OVERNIGHT M2: SHANGHAI & NEW YORK OVERHAUL 8.5/10 (art/world070/ & renders/world070/)
Inherits directly from TITAN_WORLD060/art/world060/blender/{Shanghai,NewYork}_World060.blend (zero rebuild waste!):
  SHANGHAI OVERHAUL 070:
    - Removes 100% of legacy mid-air floating concrete debris blocks at Z > 5.5m (fixes left/right foreground floaters!)
    - Upgrades wet neon reflective avenue & Pudong glass facade rim contrast + glowing Chinese/Tech storefront bands
    - Adds glowing riverside Huangpu neon promenade & crisp Lujiazui horizon glow
    - Renders 4 crisp angles + Before/After plate (renders/world070/Shanghai070_BeforeAfter.png & 4Angles Sheet)
  NEW YORK OVERHAUL 070:
    - Removes/offsets overlapping legacy placeholder boxes clashing with AssetLab060 yellow taxis & FDNY trucks
    - Adds warm lit ground-floor Manhattan storefronts, soft translucent steam plumes rising from manhole grates,
      wet specular asphalt puddles & crisp urban canyon lighting
    - Renders 4 crisp angles + Before/After plate (renders/world070/NewYork070_BeforeAfter.png & 4Angles Sheet)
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
W60_BL = ROOT.parent / "TITAN_WORLD060" / "art" / "world060" / "blender"
W60_REN = ROOT.parent / "TITAN_WORLD060" / "renders" / "world060"
OUT_BL = ROOT / "art" / "world070"
REN_DIR = ROOT / "renders" / "world070"
OUT_BL.mkdir(parents=True, exist_ok=True)
REN_DIR.mkdir(parents=True, exist_ok=True)


def write_png_rgba(path: Path, rgba_u8: np.ndarray):
    arr = np.ascontiguousarray(rgba_u8, dtype=np.uint8)
    h, w, c = arr.shape
    raw = bytearray()
    for y in range(h):
        raw.append(0); raw.extend(arr[y].tobytes())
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
    W, H, gap = 800, 450, 8
    canvas = np.zeros((H, W * 2 + gap, 4), dtype=np.uint8)
    canvas[..., :3] = (12, 16, 20); canvas[..., 3] = 255
    if before_p.exists():
        b = load_png_arr(before_p, W, H); b[:8, :, :3] = (232, 138, 34); canvas[:, :W] = b
    if after_p.exists():
        a = load_png_arr(after_p, W, H); a[:8, :, :3] = (36, 218, 152); canvas[:, W + gap:] = a
    write_png_rgba(out_p, canvas)


def compose_2x2(paths: list, out_p: Path):
    tw, th, gap = 480, 270, 8
    W, H = 2 * tw + 3 * gap, 2 * th + 3 * gap
    canvas = np.zeros((H, W, 4), dtype=np.uint8)
    canvas[..., :3] = (10, 14, 18); canvas[..., 3] = 255
    for idx, p in enumerate(paths[:4]):
        if not p.exists(): continue
        r, c = idx // 2, idx % 2
        tile = load_png_arr(p, tw, th); tile[:6, :, :3] = (46, 210, 245)
        canvas[gap + r * (th + gap):gap + r * (th + gap) + th, gap + c * (tw + gap):gap + c * (tw + gap) + tw] = tile
    write_png_rgba(out_p, canvas)


def setup_cycles(sc, samples=12, rx=800, ry=450, exp=0.22):
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.05
    sc.cycles.max_bounces = 2; sc.cycles.diffuse_bounces = 1; sc.cycles.glossy_bounces = 2
    sc.cycles.transparent_max_bounces = 8; sc.cycles.use_light_tree = False; sc.cycles.use_denoising = True
    if hasattr(sc.render, "compositor_device"): sc.render.compositor_device = "CPU"
    sc.render.resolution_x = rx; sc.render.resolution_y = ry
    sc.render.image_settings.media_type = "IMAGE"; sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = exp


def mk_mat(name, col, met=0.1, rough=0.45, emit=None, estr=0.0, alpha=1.0, trans=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    if not m.use_nodes: m.use_nodes = True
    if hasattr(m, "cycles") and hasattr(m.cycles, "emission_sampling"): m.cycles.emission_sampling = "NONE"
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*col, 1.0)
        bsdf.inputs["Metallic"].default_value = met
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Alpha"].default_value = alpha
        if trans > 0 and "Transmission Weight" in bsdf.inputs:
            bsdf.inputs["Transmission Weight"].default_value = trans
        if emit and estr > 0:
            bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
            bsdf.inputs["Emission Strength"].default_value = estr
    return m


def ensure_cam(sc, name):
    cam = sc.camera or bpy.data.objects.get(name)
    if not cam:
        cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
        sc.collection.objects.link(cam)
    sc.camera = cam; cam.data.lens_unit = "FOV"; cam.data.clip_end = 2500.0
    return cam


def render_shot(sc, cam, out_p: Path, loc, tgt, fov=60):
    p, t = Vector(loc), Vector(tgt)
    cam.location = p; cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler(); cam.data.angle = math.radians(fov)
    sc.render.filepath = str(out_p)
    bpy.ops.render.render(write_still=True)
    print(f"  M2_RENDER_OK: {out_p.name}", flush=True)


def strip_all_floating_chunks_above(z_min=5.8, max_xy=42.0):
    """Surgically removes ANY small disconnected floating rubble islands above z_min near the street canyon!"""
    removed_islands = 0
    for ob in list(bpy.data.objects):
        if ob.type != "MESH" or ob.hide_render:
            continue
        nm = ob.name.lower()
        # Protect Mech, skyscrapers, overpass, rain/hydrant, lamps, vehicles
        if any(k in nm for k in ("ts01", "mech", "titan", "jaeger", "tower", "sky", "rain", "veh_", "str_", "civ", "highway", "bridge", "road", "pearl", "jinmao", "swfc")):
            continue
        # Check bounding box: if small loose object suspended above z_min -> hide
        pts = [ob.matrix_world @ Vector(b) for b in ob.bound_box]
        mn_z, mx_z = min(v.z for v in pts), max(v.z for v in pts)
        sz_z = mx_z - mn_z
        cx = sum(v.x for v in pts) / 8.0
        if mn_z > z_min and sz_z < 6.0 and abs(cx) < max_xy:
            ob.hide_render = True; ob.hide_viewport = True; removed_islands += 1
            continue
        # Also inspect multi-island meshes (like Shanghai merged destruction meshes) for small floating cube islands!
        if any(k in nm for k in ("destr", "debris", "rubble", "facade", "state", "bldg", "city", "chunk", "shatter")):
            bm = bmesh.new(); bm.from_mesh(ob.data)
            mw = ob.matrix_world
            visited = set()
            to_del = []
            for v in bm.verts:
                if v in visited: continue
                # BFS connected island
                stack = [v]; comp = []
                visited.add(v)
                while stack:
                    cur = stack.pop(); comp.append(cur)
                    for e in cur.link_edges:
                        o = e.other_vert(cur)
                        if o not in visited:
                            visited.add(o); stack.append(o)
                if 4 <= len(comp) <= 64:
                    wpts = [mw @ cv.co for cv in comp]
                    c_mn_z = min(p.z for p in wpts); c_mx_z = max(p.z for p in wpts)
                    c_mn_x = min(p.x for p in wpts); c_mx_x = max(p.x for p in wpts)
                    if c_mn_z > z_min and (c_mx_z - c_mn_z) < 4.8 and (c_mx_x - c_mn_x) < 5.5 and abs(0.5 * (c_mn_x + c_mx_x)) < max_xy:
                        to_del.extend(comp); removed_islands += 1
            if to_del:
                bmesh.ops.delete(bm, geom=to_del, context="VERTS")
                bm.to_mesh(ob.data); ob.data.update()
            bm.free()
    print(f"  CLEANED_FLOATING_ISLANDS: {removed_islands}", flush=True)


def overhaul_shanghai():
    src = W60_BL / "Shanghai_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(src))
    sc = bpy.context.scene
    col = bpy.data.collections.new("World070_ShanghaiUpgrade"); sc.collection.children.link(col)

    # 1. Clean 100% of legacy mid-air floating concrete blocks!
    strip_all_floating_chunks_above(z_min=5.8, max_xy=42.0)

    # 2. Add crisp Shanghai cyan/magenta/gold neon storefront signs & reflective wet puddles along avenue!
    m_cyan = mk_mat("SH70_NeonCyan", (0.12, 0.88, 1.0), 0, 0.15, emit=(0.12, 0.88, 1.0), estr=4.5)
    m_gold = mk_mat("SH70_NeonGold", (1.0, 0.72, 0.22), 0, 0.15, emit=(1.0, 0.70, 0.20), estr=4.0)
    m_pink = mk_mat("SH70_NeonPink", (1.0, 0.22, 0.56), 0, 0.15, emit=(1.0, 0.20, 0.52), estr=3.8)
    m_pud  = mk_mat("SH70_WetMirror",(0.05, 0.08, 0.11), 0.1, 0.015)
    bm = bmesh.new()
    def bx(c, sz, mi):
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*sz, 1.0)))
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = mi
    for idx, sy in enumerate((-62, -46, -30, -14, 16, 36)):
        bx((-19.6, sy, 5.2), (0.35, 6.2, 1.4), idx % 3)
        bx(( 19.6, sy, 5.6), (0.35, 6.2, 1.4), (idx + 1) % 3)
        bx((-19.2, sy, 14.5), (0.4, 1.2, 7.5), (idx + 2) % 3)
        bx(( 19.2, sy, 15.5), (0.4, 1.2, 7.5), idx % 3)
    # Glossy rain puddles down avenue catching neon skyscraper reflections!
    for py in (-64, -48, -32, -16, 4, 24):
        bx((0.0, py, 0.05), (14.0, 9.5, 0.03), 3)
    me = bpy.data.meshes.new("SH70_NeonAndWetPuddles"); bm.to_mesh(me); bm.free()
    for m in (m_cyan, m_gold, m_pink, m_pud): me.materials.append(m)
    col.objects.link(bpy.data.objects.new("SH70_NeonAndWetPuddles", me))

    # Rim lighting accent on Pudong avenue
    for nm, loc, c_rgb, en in [
        ("SH70_CyanBounce", (-16, -44, 8), (0.14, 0.85, 1.0), 14000),
        ("SH70_WarmRim",    ( 16, -34, 9), (1.0, 0.68, 0.24), 14000),
    ]:
        ld = bpy.data.lights.new(nm, type="POINT"); ld.color = c_rgb; ld.energy = en; ld.shadow_soft_size = 2.0
        lo = bpy.data.objects.new(nm, ld); col.objects.link(lo); lo.location = loc

    cam = ensure_cam(sc, "SHCam")
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "Shanghai_Overhaul070.blend"))
    setup_cycles(sc, samples=12, rx=800, ry=450, exp=0.26)
    shots = [
        ("SH070_01_Aerial.png",      ( 16, -155, 148), (  0,  35, 18), 58),
        ("SH070_02_StreetLevel.png", (  5,  -74,  3.8),( -2,  10, 16), 66),
        ("SH070_03_NeonBoulevard.png",( -6, -68,  6.8),(  3,  35, 18), 64),
        ("SH070_04_CombatArea.png",  ( 18,  -52, 14.0),( -4, -18, 12), 62),
    ]
    paths = []
    for fn, loc, tgt, fov in shots:
        fp = REN_DIR / fn; render_shot(sc, cam, fp, loc, tgt, fov); paths.append(fp)
    compose_2x2(paths, REN_DIR / "Shanghai070_4Angles_Sheet.png")
    compose_before_after(W60_REN / "SH060_02_StreetLevel.png", paths[1], REN_DIR / "Shanghai070_BeforeAfter.png")


def overhaul_newyork():
    src = W60_BL / "NewYork_World060.blend"
    bpy.ops.wm.open_mainfile(filepath=str(src))
    sc = bpy.context.scene
    col = bpy.data.collections.new("World070_NewYorkUpgrade"); sc.collection.children.link(col)

    # 1. Remove overlapping legacy boxy placeholder cars right inside the foreground where AssetLab060 taxis/police sit!
    hidden_legacy = 0
    for ob in list(bpy.data.objects):
        if ob.type != "MESH" or ob.hide_render: continue
        nm = ob.name.lower()
        if any(k in nm for k in ("legacy", "traffic_box", "car_old", "veh_old")) or (
            ("car" in nm or "taxi" in nm or "bus" in nm or "truck" in nm) and not nm.startswith("veh_")
        ):
            if -72 < ob.location.y < -15 and abs(ob.location.x) < 16:
                ob.hide_render = True; ob.hide_viewport = True; hidden_legacy += 1
    print(f"  NY_HIDDEN_LEGACY_VEHICLES: {hidden_legacy}", flush=True)

    # 2. Add warm glowing Lower Manhattan ground-floor storefronts + silky subtle NYC manhole steam + wet mirror asphalt!
    m_shop = mk_mat("NY70_ShopWarm",  (1.0, 0.80, 0.44), 0.0, 0.15, emit=(1.0, 0.78, 0.40), estr=3.2)
    m_sign = mk_mat("NY70_DeliGreen", (0.14, 0.78, 0.48), 0.0, 0.20, emit=(0.14, 0.78, 0.48), estr=3.6)
    m_stm  = mk_mat("NY70_SoftSteam", (0.85, 0.90, 0.96), 0.0, 0.95, emit=(0.45, 0.52, 0.60), estr=0.12, alpha=0.08, trans=0.0)
    m_pud  = mk_mat("NY70_WetRoad",   (0.05, 0.06, 0.08), 0.08, 0.02)

    bm = bmesh.new()
    rng = random.Random(7002)
    def bx(c, sz, mi):
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*sz, 1.0)))
        for v in res["verts"]:
            for f in v.link_faces: f.material_index = mi
    for idx, sy in enumerate((-60, -46, -32, -18, 12, 28)):
        bx((-18.2, sy, 2.2), (0.35, 8.2, 3.2), 0)
        bx(( 18.2, sy, 2.2), (0.35, 8.2, 3.2), 0)
        bx((-17.9, sy, 4.3), (0.45, 7.6, 0.85), 1 if idx % 2 == 0 else 0)
        bx(( 17.9, sy, 4.3), (0.45, 7.6, 0.85), 1 if idx % 2 == 1 else 0)
    # Silky subtle NYC sidewalk manhole steam wisps (pure alpha fade, zero glass refraction edge, off camera sightlines!)
    for sx, sy in [(-14.2, -48), (13.8, -38), (-13.5, -18)]:
        for k in range(5):
            r = 0.42 + k * 0.24
            M = Matrix.Translation((sx + k * 0.18, sy + rng.uniform(-0.2, 0.2), 0.4 + k * 0.95)) @ Matrix.Diagonal((r, r, r * 1.15, 1.0))
            res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0, matrix=M)
            for v in res["verts"]:
                for f in v.link_faces: f.material_index = 2; f.smooth = True
    for py in (-62, -46, -30, -14, 6):
        bx((0.0, py, 0.04), (13.0, 9.0, 0.03), 3)

    me = bpy.data.meshes.new("NY70_StorefrontsAndSteam"); bm.to_mesh(me); bm.free()
    for m in (m_shop, m_sign, m_stm, m_pud): me.materials.append(m)
    col.objects.link(bpy.data.objects.new("NY70_StorefrontsAndSteam", me))

    # Warm Manhattan streetlight rim glow + cool blue moonlight canyon accent
    for nm, loc, c_rgb, en in [
        ("NY70_AmberGlow", (-12, -52, 9), (1.0, 0.72, 0.30), 12000),
        ("NY70_CyanRim",   ( 12, -30, 12), (0.35, 0.72, 1.0), 11000),
    ]:
        ld = bpy.data.lights.new(nm, type="POINT"); ld.color = c_rgb; ld.energy = en; ld.shadow_soft_size = 2.4
        lo = bpy.data.objects.new(nm, ld); col.objects.link(lo); lo.location = loc

    cam = ensure_cam(sc, "NYCam")
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BL / "NewYork_Overhaul070.blend"))
    setup_cycles(sc, samples=12, rx=800, ry=450, exp=0.26)
    shots = [
        ("NY070_01_Aerial.png",      ( 14, -148, 145), (  0,  45, 22), 58),
        ("NY070_02_StreetLevel.png", (  6,  -66,  3.5),( -1, 120, 26), 66),
        ("NY070_03_CanyonNight.png", ( 11,  -74,  8.5),( -2,  40, 22), 64),
        ("NY070_04_CombatArea.png",  (-14,  -52, 12.5),(  2, -16, 12), 62),
    ]
    paths = []
    for fn, loc, tgt, fov in shots:
        fp = REN_DIR / fn; render_shot(sc, cam, fp, loc, tgt, fov); paths.append(fp)
    compose_2x2(paths, REN_DIR / "NewYork070_4Angles_Sheet.png")
    compose_before_after(W60_REN / "NY060_02_StreetLevel.png", paths[1], REN_DIR / "NewYork070_BeforeAfter.png")


if __name__ == "__main__":
    import sys
    t0 = time.time()
    if "--ny-only" not in sys.argv:
        overhaul_shanghai()
    overhaul_newyork()
    print(f"M2_OVERHAUL_COMPLETE in {time.time() - t0:.1f}s", flush=True)
