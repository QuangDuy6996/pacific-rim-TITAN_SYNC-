"""
tools/w091_rebake_uv_preview_and_audit_renders.py
Run via: blender --background --threads 4 --python tools/w091_rebake_uv_preview_and_audit_renders.py

Performs two Alpha 0.9.1 quality upgrades:
  1) Re-bakes ALL 5 grounded W090 local preview super-chunks (NY_Chunk_A/B, SH_Chunk_A, HK_Chunk_A, HL_Chunk_A)
     using REAL UV baseColorTexture pixel sampling (via bpy.data.images) instead of flat material hashes!
     Preserves exact p04/p06 ground snapping, -0.6u foundation skirts, <=2 EditableMesh slots/map & zero int16 overflow!
  2) Renders Same-Angle Geometry Audit Contact Sheets ([BLENDER RENDER — GEOMETRY AUDIT, NOT ROBLOX STUDIO PLAY])
     at BOTH Sidewalk-Level (Y=2.1u) AND Locked Over-Shoulder coordinates for ALL 4 Hero Corridors:
       - New York Times Square (real GLB districts + street corridor + ny_empire_state / ny_blvd)
       - Shanghai Bund Waterfront (real GLB districts + Bund balustrade + sh_crosswalk_signals)
       - Hong Kong Kowloon / TST (real CC0 HK hero GLBs + Nathan Rd signs & taxis)
       - Ha Long Karst Foot & Pier (real CC0 24 karsts + curved fishing boat & Cua Van floating pier)
"""

import hashlib
import json
import math
import os
import struct
import sys
from pathlib import Path

import bpy
import numpy as np

REPO = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090")
CITY_GLB_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\city_zips080\exports")
CODEX_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_CITY_LOCAL080")
HK_GLB_DIR = REPO / "art" / "hongkong080" / "exports"
HL_HERO_DIR = REPO / "art" / "halong_realism_g1" / "exports"
HL_KARST_DIR = REPO / "art" / "world080_overhaul" / "exports" / "halong24"

OUT_PREVIEW_DIR = REPO / "art" / "world090" / "local_preview"
OUT_RENDER_DIR = REPO / "art" / "world091" / "renders"
OUT_MANIFEST = REPO / "art" / "world090" / "WORLD090_PIPELINE_MANIFEST.json"
TMP_TEX = REPO / "art" / "world091" / "_tmp_tex"

GLB_INDEX = {}
for _d in (CITY_GLB_DIR, HK_GLB_DIR, HL_HERO_DIR, HL_KARST_DIR):
    if _d.exists():
        for _p in _d.rglob("*.glb"):
            GLB_INDEX[_p.name] = _p


def glb(name: str) -> Path:
    return GLB_INDEX.get(name, CITY_GLB_DIR / name)


def load_glb(path: Path):
    b = path.read_bytes()
    n = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20 : 20 + n]), memoryview(b)[28 + n :]


def raw_bv(j, b, k):
    v = j["bufferViews"][k]
    i = v.get("byteOffset", 0)
    return b[i : i + v["byteLength"]]


def arr_acc(j, b, k):
    a = j["accessors"][k]
    dt = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
    cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    return np.frombuffer(
        raw_bv(j, b, a["bufferView"]), dt, offset=a.get("byteOffset", 0), count=a["count"] * cols
    ).reshape(a["count"], cols)


def node_world_matrices(j):
    nodes = j.get("nodes", [])
    n_count = len(nodes)
    local_mats = []
    parent_of = [-1] * n_count
    for idx, n in enumerate(nodes):
        for ch in n.get("children", []):
            if 0 <= ch < n_count:
                parent_of[ch] = idx
        if "matrix" in n:
            m = np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
        else:
            t = np.array(n.get("translation", [0, 0, 0]), dtype=np.float64)
            s = np.array(n.get("scale", [1, 1, 1]), dtype=np.float64)
            qx, qy, qz, qw = n.get("rotation", [0, 0, 0, 1])
            R = np.array([
                [1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy - qz * qw),     2 * (qx * qz + qy * qw),     0],
                [2 * (qx * qy + qz * qw),     1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz - qx * qw),     0],
                [2 * (qx * qz - qy * qw),     2 * (qy * qz + qx * qw),     1 - 2 * (qx * qx + qy * qy), 0],
                [0,                           0,                           0,                           1],
            ], dtype=np.float64)
            S = np.diag([s[0], s[1], s[2], 1.0])
            T = np.eye(4, dtype=np.float64)
            T[:3, 3] = t
            m = T @ R @ S
        local_mats.append(m)
    world = [None] * n_count

    def get_w(i):
        if world[i] is not None:
            return world[i]
        p = parent_of[i]
        world[i] = local_mats[i] if p < 0 else (get_w(p) @ local_mats[i])
        return world[i]

    return [get_w(i) for i in range(n_count)]


TEX_CACHE = {}


def sample_texture_pixels(j, b, tex_idx: int):
    tex = j["textures"][tex_idx]
    im = j["images"][tex["source"]]
    buf = bytes(raw_bv(j, b, im["bufferView"]))
    h = hashlib.sha256(buf).hexdigest()
    if h in TEX_CACHE:
        return TEX_CACHE[h]
    # Reuse Codex's downscaled .small image if huge (>15MB) for speed!
    sm = CODEX_DIR / (h + ".small")
    use_bytes = sm.read_bytes() if sm.exists() else buf
    ext = ".jpg" if "jpeg" in im.get("mimeType", "") else ".png"
    TMP_TEX.mkdir(parents=True, exist_ok=True)
    tmp_file = TMP_TEX / f"{h[:12]}{ext}"
    tmp_file.write_bytes(use_bytes)
    img = bpy.data.images.load(str(tmp_file), check_existing=False)
    img.scale(256, 256)
    pix = np.empty(256 * 256 * 4, dtype=np.float32)
    img.pixels.foreach_get(pix)
    bpy.data.images.remove(img)
    arr256 = np.power(np.clip(pix.reshape(256, 256, 4)[:, :, :3], 0.02, 1.0), 0.45)
    TEX_CACHE[h] = arr256
    return arr256


def extract_mesh_with_real_uv_color(path: Path):
    """Samples REAL UV baseColorTexture pixels into vertex RGB for crisp Roblox EditableMesh Local Preview!"""
    j, b = load_glb(path)
    wmats = node_world_matrices(j)
    verts, cols, faces = [], [], []
    off = 0
    uv_sampled_count = 0

    for ni, n in enumerate(j.get("nodes", [])):
        if "mesh" not in n:
            continue
        W = wmats[ni]
        for p in j["meshes"][n["mesh"]]["primitives"]:
            pos_local = arr_acc(j, b, p["attributes"]["POSITION"]).astype(np.float64)
            ones = np.ones((len(pos_local), 1), dtype=np.float64)
            pos_w = (np.hstack([pos_local, ones]) @ W.T)[:, :3].astype(np.float32)

            mat = j["materials"][p["material"]].get("pbrMetallicRoughness", {}) if "material" in p else {}
            bcf = np.array(mat.get("baseColorFactor", [0.68, 0.72, 0.76, 1.0])[:3], dtype=np.float32)
            rgb = np.tile(np.power(np.clip(bcf, 0.04, 1.0), 0.45), (len(pos_w), 1))

            if "baseColorTexture" in mat:
                tinfo = mat["baseColorTexture"]
                uv_attr = "TEXCOORD_" + str(tinfo.get("texCoord", 0))
                if uv_attr in p["attributes"]:
                    try:
                        tex_arr = sample_texture_pixels(j, b, tinfo["index"])
                        uv = arr_acc(j, b, p["attributes"][uv_attr]).astype(np.float32)
                        ux = np.floor(uv[:, 0] * 256.0).astype(np.int64) % 256
                        uy = np.floor(uv[:, 1] * 256.0).astype(np.int64) % 256
                        # Blender image pixels have row 0 at bottom (glTF UV v=0 is top -> 255-uy)
                        rgb *= tex_arr[255 - uy, ux]
                        uv_sampled_count += 1
                    except Exception:
                        pass

            if "COLOR_0" in p["attributes"]:
                c0 = arr_acc(j, b, p["attributes"]["COLOR_0"])[:, :3].astype(np.float32)
                denom = 65535.0 if c0.max() > 255 else (255.0 if c0.max() > 1.5 else 1.0)
                rgb *= np.power(np.clip(c0 / denom, 0.04, 1.0), 0.45)

            rgb = np.clip(rgb * 235.0, 14.0, 250.0).astype(np.float32)
            f = (arr_acc(j, b, p["indices"]).astype(np.int64).reshape(-1, 3) + off) if "indices" in p else (np.arange(len(pos_w), dtype=np.int64).reshape(-1, 3) + off)
            verts.append(pos_w); cols.append(rgb); faces.append(f)
            off += len(pos_w)

    if not verts:
        return np.zeros((0, 3), np.float32), np.zeros((0, 3), np.float32), np.zeros((0, 3), np.int64), 0
    return np.concatenate(verts, axis=0), np.concatenate(cols, axis=0), np.concatenate(faces, axis=0), uv_sampled_count


def ground_and_place(xyz, faces, cols, target_x, target_y, target_z, yaw_deg, scale, ground_pct=4.0, keep_bridge_arch=False):
    vmin = xyz.min(axis=0); vmax = xyz.max(axis=0)
    cx = (vmin[0] + vmax[0]) * 0.5; cz = (vmin[2] + vmax[2]) * 0.5
    y_min_raw = float(vmin[1])
    y_ground = float(np.percentile(xyz[:, 1], ground_pct)) if not keep_bridge_arch else y_min_raw
    if (y_ground - y_min_raw) < 1.5:
        y_ground = y_min_raw
    out = xyz.copy()
    out[:, 0] -= cx; out[:, 2] -= cz; out[:, 1] -= y_ground
    out[:, 1] = np.maximum(out[:, 1], -0.6)
    out *= float(scale)
    if abs(yaw_deg) > 1e-4:
        rad = math.radians(yaw_deg)
        c, s = math.cos(rad), math.sin(rad)
        out[:, 0], out[:, 2] = out[:, 0] * c + out[:, 2] * s, -out[:, 0] * s + out[:, 2] * c
    out[:, 0] += float(target_x); out[:, 1] += float(target_y); out[:, 2] += float(target_z)
    return out, faces, cols


def cluster_decimate(xyz, cols, faces, max_tris: int):
    if len(faces) <= max_tris:
        used, inv = np.unique(faces.ravel(), return_inverse=True)
        return xyz[used], cols[used], inv.reshape(-1, 3)
    span = np.ptp(xyz, axis=0).max()
    step = max(0.05, float(span) / 512.0)
    tri = faces; ii = None
    while True:
        key_xyz = np.round((xyz - xyz.min(axis=0)) / step).astype(np.int64)
        key = (key_xyz[:, 0] << 42) | (key_xyz[:, 1] << 21) | key_xyz[:, 2]
        _, ii = np.unique(key, return_inverse=True)
        tri = ii[faces]
        a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
        tri = tri[(a != b) & (b != c) & (c != a)]
        if len(tri) > 0:
            st = np.sort(tri, axis=1)
            _, u_idx = np.unique(st, axis=0, return_index=True)
            tri = tri[u_idx]
        if len(tri) <= max_tris or step > span:
            break
        step *= 1.26
    cnt = np.bincount(ii).astype(np.float64); cnt[cnt == 0] = 1.0
    v_new = np.column_stack([np.bincount(ii, weights=xyz[:, k]) / cnt for k in range(3)]).astype(np.float32)
    c_new = np.column_stack([np.bincount(ii, weights=cols[:, k]) / cnt for k in range(3)]).astype(np.float32)
    used, inv = np.unique(tri.ravel(), return_inverse=True)
    return v_new[used], c_new[used], inv.reshape(-1, 3)


def write_w090_chunk_bin(dst: Path, xyz: np.ndarray, cols: np.ndarray, faces: np.ndarray):
    vmin = xyz.min(axis=0).astype(np.float32)
    vmax = xyz.max(axis=0).astype(np.float32)
    span = np.maximum(vmax - vmin, np.array([1e-3, 1e-3, 1e-3], dtype=np.float32))
    scale = (span / 65535.0).astype(np.float32)
    q = np.clip(np.round((xyz - vmin) / scale), 0, 65535).astype("<u2")
    rgb4 = np.clip(np.floor(cols / 16.0), 0, 15).astype("<u2")
    cpack = (rgb4[:, 0] << 8) | (rgb4[:, 1] << 4) | rgb4[:, 2]
    vrec = np.column_stack([q, cpack]).astype("<u2")
    trec = faces.astype("<u2")
    header = struct.pack("<4sIIffffff", b"W090", int(len(xyz)), int(len(faces)),
                         float(vmin[0]), float(vmin[1]), float(vmin[2]), float(scale[0]), float(scale[1]), float(scale[2]))
    dst.write_bytes(header + vrec.tobytes() + trec.tobytes())
    return len(xyz), len(faces), dst.stat().st_size, vmin, vmax


def rebake_chunk(chunk_id: str, items_spec: list, cap: int):
    all_v, all_c, all_f = [], [], []
    off = 0; total_uv = 0
    for spec in items_spec:
        sp = Path(spec["glb"])
        if not sp.exists():
            continue
        xyz, cols, faces, uvc = extract_mesh_with_real_uv_color(sp)
        total_uv += uvc
        xyz_d, cols_d, faces_d = cluster_decimate(xyz, cols, faces, spec["tri_cap"])
        xyz_w, faces_w, cols_w = ground_and_place(
            xyz_d, faces_d, cols_d, spec["x"], spec["y"], spec["z"], spec["yaw"], spec["scale"],
            ground_pct=spec.get("ground_pct", 4.0), keep_bridge_arch=spec.get("keep_bridge_arch", False)
        )
        all_v.append(xyz_w); all_c.append(cols_w); all_f.append(faces_w + off)
        off += len(xyz_w)
    V = np.concatenate(all_v, axis=0); C = np.concatenate(all_c, axis=0); F = np.concatenate(all_f, axis=0)
    if len(F) > cap:
        V, C, F = cluster_decimate(V, C, F, cap)
    nv, nt, nb, vmin, vmax = write_w090_chunk_bin(OUT_PREVIEW_DIR / f"{chunk_id}.w090bin", V, C, F)
    print(f"[W091-UV-BAKE] {chunk_id:12s}: verts={nv:5d} tris={nt:5d} bytes={nb:7d} uvPrims={total_uv:3d} y=[{vmin[1]:.2f}..{vmax[1]:.2f}]", flush=True)
    return V, C, F


# ============================================================================
# PART 2: BLENDER CYCLES CPU GEOMETRY AUDIT RENDERS (SAME CAMERA SIDEWALK + SHOULDER!)
# Explicitly tagged [BLENDER RENDER — GEOMETRY AUDIT, NOT ROBLOX STUDIO PLAY]!
# ============================================================================
def roblox_to_blender(x, y, z):
    # Roblox (X right, Y up, Z forward/south) -> Blender (X right, Y forward/north=-Z, Z up=Y)
    return (float(x), float(-z), float(y))


def add_mesh_object(name: str, V_rb: np.ndarray, C_rb: np.ndarray, F_rb: np.ndarray):
    # Convert Roblox (x,y,z) -> Blender (x, -z, y)
    verts_bl = np.column_stack([V_rb[:, 0], -V_rb[:, 2], V_rb[:, 1]]).tolist()
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts_bl, [], F_rb.tolist())
    mesh.update()
    # Attach vertex colors for real UV-sampled visual fidelity (linearized gently so night shots read clearly!)
    ca = mesh.color_attributes.new(name="Col", type="FLOAT_COLOR", domain="POINT")
    rgba = np.ones((len(V_rb), 4), dtype=np.float32)
    rgba[:, :3] = np.power(np.clip(C_rb / 255.0, 0.04, 1.0), 1.35)
    ca.data.foreach_set("color", rgba.ravel())

    mat = bpy.data.materials.new(name + "_Mat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.52
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def add_bl_box(name: str, rx, ry, rz, sx, sy, sz, col_rgb, rough=0.45, emit=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=roblox_to_blender(rx, ry, rz))
    o = bpy.context.active_object
    o.name = name
    o.scale = (sx, sz, sy)
    mat = bpy.data.materials.new(name + "_M")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    c = (col_rgb[0] / 255.0, col_rgb[1] / 255.0, col_rgb[2] / 255.0, 1.0)
    bsdf.inputs["Base Color"].default_value = c
    bsdf.inputs["Roughness"].default_value = rough
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = c
        bsdf.inputs["Emission Strength"].default_value = emit
    o.data.materials.append(mat)
    return o


def render_corridor_audit(map_id: str, meshes_list: list, sidewalk_cam, shoulder_cam, ground_y: float, is_water: bool, corridor_props_fn):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 10
    scene.cycles.use_denoising = True
    scene.cycles.use_light_tree = False
    scene.render.compositor_device = "CPU"
    scene.render.resolution_x = 768
    scene.render.resolution_y = 432
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if map_id == "HaLong":
        bg.inputs[0].default_value = (0.34, 0.50, 0.54, 1.0); bg.inputs[1].default_value = 0.95
    elif map_id == "Shanghai":
        bg.inputs[0].default_value = (0.12, 0.20, 0.30, 1.0); bg.inputs[1].default_value = 0.85
    elif map_id == "HongKong":
        bg.inputs[0].default_value = (0.11, 0.20, 0.26, 1.0); bg.inputs[1].default_value = 0.82
    else:
        bg.inputs[0].default_value = (0.15, 0.17, 0.24, 1.0); bg.inputs[1].default_value = 0.86

    sun_d = bpy.data.lights.new("Sun", type="SUN")
    sun_d.energy = 2.8 if map_id == "HaLong" else 1.8
    sun_o = bpy.data.objects.new("Sun", sun_d)
    sun_o.rotation_euler = (math.radians(48), 0, math.radians(-35))
    bpy.context.collection.objects.link(sun_o)

    if is_water:
        add_bl_box("Water", 0, ground_y - 0.5, 0, 1400, 1.0, 1400, (18, 128, 128), rough=0.14)
    else:
        add_bl_box("Asphalt", 0, -0.5, 0, 1200, 1.0, 1200, (30, 36, 46), rough=0.24)

    for idx, (V, C, F) in enumerate(meshes_list):
        add_mesh_object(f"{map_id}_RealChunk_{idx}", V, C, F)

    corridor_props_fn()

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = 24.0
    cam_o = bpy.data.objects.new("Cam", cam_d)
    bpy.context.collection.objects.link(cam_o)
    scene.camera = cam_o

    def aim_and_render(shot_name: str, eye_rb, tgt_rb):
        ex, ey, ez = roblox_to_blender(*eye_rb)
        tx, ty, tz = roblox_to_blender(*tgt_rb)
        cam_o.location = (ex, ey, ez)
        from mathutils import Vector
        direction = Vector((tx - ex, ty - ey, tz - ez))
        cam_o.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        out_p = OUT_RENDER_DIR / f"W091_AFTER_{map_id}_{shot_name}.png"
        scene.render.filepath = str(out_p)
        bpy.ops.render.render(write_still=True)
        return out_p

    p1 = aim_and_render("Sidewalk2u", sidewalk_cam[0], sidewalk_cam[1])
    p2 = aim_and_render("ShoulderLocked", shoulder_cam[0], shoulder_cam[1])
    print(f"[W091-AFTER-RENDER] {map_id}: {p1.name}, {p2.name}", flush=True)
    return p1, p2


def add_bl_car(prefix, cx, gy, cz, body_col, roof_col, is_bus=False):
    if is_bus:
        add_bl_box(prefix + "_Low", cx, gy + 1.5, cz, 3.8, 2.2, 14.4, body_col, 0.25)
        add_bl_box(prefix + "_Up", cx, gy + 3.8, cz, 3.6, 2.4, 14.0, roof_col, 0.25)
        add_bl_box(prefix + "_Win", cx, gy + 3.9, cz, 3.7, 1.1, 12.6, (35, 58, 78), 0.12)
        add_bl_box(prefix + "_LED", cx, gy + 4.8, cz - 7.1, 2.4, 0.45, 0.2, (255, 188, 56), 0.2, 2.4)
    else:
        add_bl_box(prefix + "_Body", cx, gy + 0.85, cz, 2.8, 0.9, 6.8, body_col, 0.22)
        add_bl_box(prefix + "_Cab", cx, gy + 1.7, cz + 0.15, 2.4, 0.85, 3.5, roof_col, 0.20)
        add_bl_box(prefix + "_Glass", cx, gy + 1.7, cz + 0.15, 2.5, 0.65, 2.9, (38, 62, 84), 0.10)
        add_bl_box(prefix + "_HL", cx, gy + 0.95, cz - 3.45, 2.1, 0.28, 0.15, (255, 240, 200), 0.1, 2.8)


def add_bl_lamp(prefix, cx, gy, cz, arm_dir, col_glow=(255, 224, 160)):
    add_bl_box(prefix + "_Base", cx, gy + 0.5, cz, 1.1, 1.2, 1.1, (38, 44, 52), 0.4)
    add_bl_box(prefix + "_Pole", cx, gy + 6.3, cz, 0.42, 11.4, 0.42, (46, 54, 64), 0.35)
    add_bl_box(prefix + "_Arm", cx + arm_dir * 2.4, gy + 11.7, cz, 4.8, 0.28, 0.28, (46, 54, 64), 0.35)
    add_bl_box(prefix + "_Bulb", cx + arm_dir * 4.5, gy + 11.3, cz, 1.1, 0.2, 0.55, col_glow, 0.1, 3.5)


def build_ny_corridor_bl():
    add_bl_box("SW_W", -41.5, -0.125, -14, 11, 0.95, 110, (92, 99, 110), 0.72)
    add_bl_box("SW_E",  41.5, -0.125, -14, 11, 0.95, 110, (90, 97, 108), 0.72)
    for cz in (-56, -12, 32):
        for sx in range(-30, 31, 6):
            add_bl_box(f"Z_{cz}_{sx}", sx, 0.08, cz, 3.0, 0.08, 5.2, (238, 242, 248), 0.5)
    for st in range(1, 7):
        add_bl_box(f"TKTS_{st}", -41.0, 0.35 + st * 0.55, -40 + st * 0.55, 7.0, 0.55, 11.0 - st * 1.1, (220, 36, 52), 0.3, 2.2)
    for i, (x, y, z, h, d, col) in enumerate([
        (-46.5, 20, -44, 11.5, 16, (46, 226, 255)), (-46.2, 34, -22, 15, 13, (255, 75, 130)),
        (46.5, 22, -46, 13.5, 15, (66, 245, 155)), (46.2, 18, 12, 10.5, 17.5, (92, 141, 255)),
    ]):
        add_bl_box(f"LED_{i}", x, y, z, 1.2, h, d, col, 0.2, 3.0)
    add_bl_lamp("L_W1", -35.5, 0.35, -14, 1); add_bl_lamp("L_E1", 35.5, 0.35, -52, -1)
    add_bl_car("Cab1", 14, 0.05, -10, (245, 192, 40), (245, 192, 40))
    add_bl_car("Cab2", -16, 0.05, -34, (240, 184, 34), (240, 184, 34))
    add_bl_car("Bus1", 24, 0.05, 18, (230, 236, 244), (30, 98, 184), True)
    add_bl_box("HeroPlinth", 56, 7.0, -22, 29.4, 14.0, 29.4, (108, 86, 72), 0.55)
    add_bl_box("HeroTower", 56, 54, -22, 28, 82, 28, (76, 86, 102), 0.42)
    add_bl_box("HeroTower_F8", 56, 45, -22, 28.6, 5.8, 28.6, (95, 175, 225), 0.14, 1.2)
    add_bl_box("Titan27u_Proxy", -14, 13.5, 18, 9, 27, 6, (76, 104, 134), 0.35)


def build_sh_corridor_bl():
    add_bl_box("BundDeck", 0, -0.1, -105, 116, 2.2, 14, (112, 106, 96), 0.65)
    add_bl_box("BundCoping", 0, 1.25, -111.5, 116, 0.55, 1.4, (156, 144, 126), 0.6)
    add_bl_box("HuangpuRiver", 0, -3.5, -210, 800, 1.0, 190, (14, 58, 86), 0.10)
    add_bl_box("Pier", 0, -0.4, -121, 24, 1.4, 18, (72, 78, 86), 0.6)
    for bx in range(-54, 55, 9):
        add_bl_box(f"BP_{bx}", bx, 2.05, -111.5, 1.1, 2.1, 1.1, (144, 132, 112), 0.65)
        if bx < 54:
            add_bl_box(f"BR_{bx}", bx + 4.5, 2.65, -111.5, 7.9, 0.24, 0.22, (32, 38, 46), 0.35)
    add_bl_box("SH_SW_W", -40, -0.05, -62, 10, 1.0, 74, (92, 98, 108), 0.65)
    add_bl_box("SH_SW_E",  40, -0.05, -62, 10, 1.0, 74, (90, 96, 106), 0.65)
    for sx in range(-28, 29, 6):
        add_bl_box(f"SZ_{sx}", sx, 0.08, -92, 2.9, 0.08, 5.0, (238, 244, 250), 0.5)
    add_bl_lamp("SH_L1", 34.5, 0.45, -72, -1); add_bl_lamp("SH_L2", -34.5, 0.45, -90, 1)
    add_bl_car("SH_Taxi1", 12, 0.05, -64, (31, 156, 148), (232, 240, 244))
    add_bl_car("SH_Bus1", 22, 0.05, -44, (201, 48, 56), (242, 213, 144), True)
    add_bl_box("SH_BundTower", -58, 46, -68, 28, 92, 30, (158, 132, 98), 0.45)
    add_bl_box("SH_BundTower_F8", -58, 45, -68, 28.6, 5.8, 30.6, (255, 188, 82), 0.25, 1.1)
    add_bl_box("Titan27u_Proxy", -14, 13.5, -42, 9, 27, 6, (76, 104, 134), 0.35)


def build_hk_corridor_bl():
    add_bl_box("VicHarbour", 0, -0.8, -170, 600, 1.0, 160, (16, 48, 66), 0.12)
    add_bl_box("TST_Prom", 0, -0.25, -79, 110, 1.4, 10, (74, 82, 92), 0.55)
    add_bl_box("Clocktower", -46, 8.6, -72, 10, 18, 10, (143, 62, 50), 0.65)
    add_bl_box("HK_SW_W", -40, -0.125, -26, 10, 0.95, 96, (78, 86, 96), 0.55)
    add_bl_box("HK_SW_E",  40, -0.125, -26, 10, 0.95, 96, (76, 84, 94), 0.55)
    for i, (x, y, z, w, h, col) in enumerate([
        (-33.5, 14.5, -42, 8.4, 2.8, (255, 54, 92)), (-32, 19, -18, 10.2, 3.4, (46, 232, 166)),
        (33, 16, -34, 9, 3.1, (255, 190, 56)), (34, 21.5, 4, 7.6, 2.5, (66, 212, 255)),
    ]):
        add_bl_box(f"HKS_{i}", x, y, z, w, h, 0.55, col, 0.2, 3.2)
    add_bl_lamp("HK_L1", -34.5, 0.35, -26, 1); add_bl_lamp("HK_L2", 34.5, 0.35, -48, -1)
    add_bl_car("HK_Taxi1", 12, 0.05, -22, (201, 36, 46), (210, 216, 222))
    add_bl_car("HK_Bus1", -22, 0.05, 8, (204, 34, 44), (230, 200, 138), True)
    add_bl_box("HK_Tower", 58, 46, -24, 28, 92, 28, (64, 74, 86), 0.42)
    add_bl_box("HK_Tower_F8", 58, 45, -24, 28.6, 5.8, 28.6, (255, 61, 110), 0.20, 1.2)
    add_bl_box("Titan27u_Proxy", -14, 13.5, -56, 9, 27, 6, (76, 104, 134), 0.35)


def build_hl_corridor_bl():
    # Clean Cua Van floating timber pier & blue floats framing the REAL CC0 sculpted HL_Karst_01 (-112,-52) with ZERO boxy overlap!
    add_bl_box("FloatPier", -36, 13.35, -24, 12, 0.65, 58, (125, 92, 60), 0.70)
    for pz in range(-50, 3, 13):
        add_bl_box(f"BF_L_{pz}", -41.2, 12.95, pz, 1.6, 1.1, 2.2, (28, 110, 184), 0.35)
        add_bl_box(f"BF_R_{pz}", -30.8, 12.95, pz, 1.6, 1.1, 2.2, (28, 110, 184), 0.35)
        add_bl_box(f"MP_{pz}", -30.6, 14.2, pz, 0.7, 3.2, 0.7, (76, 55, 36), 0.75)
    add_bl_lamp("HL_Beacon", -32, 13.65, -24, 1, (92, 238, 255))
    add_bl_box("HL_Station", -68, 25, 16, 16, 24, 16, (82, 101, 110), 0.55)
    add_bl_box("Titan27u_Wading", 0, 22.0, 18, 9, 27, 6, (76, 104, 134), 0.35)


def stitch_4x2_board(image_paths: list, dst: Path):
    W, H = 768, 432
    board = np.zeros((H * 4, W * 2, 4), dtype=np.float32)
    for idx, p in enumerate(image_paths):
        row = idx // 2
        col = idx % 2
        img = bpy.data.images.load(str(p), check_existing=False)
        px = np.empty(W * H * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        arr = px.reshape(H, W, 4)
        y0 = (3 - row) * H
        board[y0 : y0 + H, col * W : (col + 1) * W, :] = arr
    out_img = bpy.data.images.new("W091_Board", width=W * 2, height=H * 4, alpha=True)
    out_img.pixels.foreach_set(board.ravel())
    out_img.filepath_raw = str(dst)
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)
    print(f"[W091-BOARD] Saved {dst} ({W*2}x{H*4})", flush=True)


def main():
    OUT_PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    OUT_RENDER_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Re-bake all 5 W090 preview chunks with ZERO corridor overlap + REAL UV texture sampling!
    ny_a = rebake_chunk("NY_Chunk_A", [
        {"id": "ny_times_square", "glb": glb("ny_times_square_LOD2.glb"), "x":   0, "y": 0, "z": -274, "yaw":  0, "scale": 1.0, "tri_cap": 3800},
        {"id": "ny_blvd",         "glb": glb("ny_blvd_LOD2.glb"),         "x": 122, "y": 0, "z":  148, "yaw":  0, "scale": 1.0, "tri_cap": 3600},
        {"id": "ny_backstreet",   "glb": glb("ny_backstreet_LOD2.glb"),   "x": -76, "y": 0, "z":  -18, "yaw": 90, "scale": 1.0, "tri_cap": 3400},
        {"id": "ny_buildings",    "glb": glb("ny_buildings_LOD2.glb"),    "x": 112, "y": 0, "z":  -60, "yaw":  0, "scale": 1.0, "tri_cap": 2400, "ground_pct": 6.0},
    ], 14500)
    ny_b = rebake_chunk("NY_Chunk_B", [
        {"id": "ny_empire_state",     "glb": glb("ny_empire_state_LOD2.glb"),     "x":  225, "y": 0, "z": -230, "yaw":  0, "scale": 1.0, "tri_cap": 4200},
        {"id": "ny_manhattan_bridge", "glb": glb("ny_manhattan_bridge_LOD2.glb"), "x":  280, "y": 0, "z":  240, "yaw": 15, "scale": 1.0, "tri_cap": 4000, "keep_bridge_arch": True},
        {"id": "ny_city_base",        "glb": glb("ny_city_base_LOD2.glb"),        "x": -250, "y": 0, "z":  -40, "yaw":  0, "scale": 1.0, "tri_cap": 4800},
    ], 14500)
    sh_a = rebake_chunk("SH_Chunk_A", [
        {"id": "sh_apartments",        "glb": glb("sh_apartments_LOD2.glb"),        "x": -168,  "y": 0, "z":  -40, "yaw":   0, "scale": 1.0,  "tri_cap": 3400},
        {"id": "sh_holy_trinity",      "glb": glb("sh_holy_trinity_LOD2.glb"),      "x": -128,  "y": 0, "z":   72, "yaw":   0, "scale": 1.0,  "tri_cap": 2800},
        {"id": "sh_decimated",         "glb": glb("sh_decimated_LOD2.glb"),         "x":  126,  "y": 0, "z":  -24, "yaw":  15, "scale": 1.0,  "tri_cap": 3200, "ground_pct": 6.0},
        {"id": "sh_sandboxie",         "glb": glb("sh_sandboxie_LOD2.glb"),         "x":   40,  "y": 0, "z": -365, "yaw": -25, "scale": 0.26, "tri_cap": 3200},
        {"id": "sh_fire_signals",      "glb": glb("sh_fire_signals_LOD2.glb"),      "x": -38.5, "y": 0, "z":  -56, "yaw":   0, "scale": 0.85, "tri_cap": 1400, "keep_bridge_arch": True},
        {"id": "sh_crosswalk_signals", "glb": glb("sh_crosswalk_signals_LOD2.glb"), "x":  38.5, "y": 0, "z":  -92, "yaw": 180, "scale": 0.85, "tri_cap": 1400, "keep_bridge_arch": True},
    ], 16500)
    hk_a = rebake_chunk("HK_Chunk_A", [
        {"id": "HK_StarFerry_DoubleDeck",        "glb": HK_GLB_DIR / "HK_StarFerry_DoubleDeck_LOD0.glb",        "x": -22, "y": -0.35, "z": -108, "yaw": 0, "scale": 1.0, "tri_cap": 600},
        {"id": "HK_CentralPier7_Pavilion",       "glb": HK_GLB_DIR / "HK_CentralPier7_Pavilion_LOD0.glb",       "x": -54, "y": 0.0,   "z":  -71, "yaw": 0, "scale": 1.0, "tri_cap": 600},
        {"id": "HK_GlassFootbridge_38u",         "glb": HK_GLB_DIR / "HK_GlassFootbridge_38u_LOD0.glb",         "x": 0,   "y": 39.2,  "z":    8, "yaw": 0, "scale": 1.0, "tri_cap": 500, "keep_bridge_arch": True},
        {"id": "HK_ShopfrontPodium_SignCluster", "glb": HK_GLB_DIR / "HK_ShopfrontPodium_SignCluster_LOD0.glb", "x": -58, "y": 0.0,   "z":  -20, "yaw": 0, "scale": 1.0, "tri_cap": 600},
        {"id": "HK_MonsterCourtyard_Block",      "glb": HK_GLB_DIR / "HK_MonsterCourtyard_Block_LOD0.glb",      "x": 126, "y": 0.0,   "z":   12, "yaw": 0, "scale": 1.0, "tri_cap": 1100},
        {"id": "HK_DoubleDeckerBus_Red",         "glb": HK_GLB_DIR / "HK_DoubleDeckerBus_Red_LOD0.glb",         "x": -18, "y": 0.1,   "z":  -18, "yaw": 0, "scale": 1.0, "tri_cap": 500},
        {"id": "HK_UrbanTaxi_RedSilver",         "glb": HK_GLB_DIR / "HK_UrbanTaxi_RedSilver_LOD0.glb",         "x": 10,  "y": 0.1,   "z":   14, "yaw": 0, "scale": 1.0, "tri_cap": 400},
        {"id": "HK_FacetTower_Landmark",         "glb": HK_GLB_DIR / "HK_FacetTower_Landmark_LOD0.glb",         "x": 58,  "y": 0.0,   "z":  -20, "yaw": 0, "scale": 1.0, "tri_cap": 500},
    ], 8000)
    hl_items = [
        {"id": "HL_FishingBoat_Curved",    "glb": HL_HERO_DIR / "HL_FishingBoat_Curved_LOD0.glb",    "x": -22, "y": 12.6, "z": -18, "yaw": 18,  "scale": 1.0, "tri_cap": 400},
        {"id": "HL_NavBuoy_Weathered",     "glb": HL_HERO_DIR / "HL_NavBuoy_Weathered_LOD0.glb",     "x":  24, "y": 12.0, "z": -32, "yaw": 0,   "scale": 1.0, "tri_cap": 500},
        {"id": "HL_HarborPylon_Weathered", "glb": HL_HERO_DIR / "HL_HarborPylon_Weathered_LOD0.glb", "x": -62, "y": 0.0,  "z": -55, "yaw": 0,   "scale": 1.0, "tri_cap": 500},
        {"id": "HL_CuaVan_HouseCluster",   "glb": HL_HERO_DIR / "HL_CuaVan_HouseCluster_LOD0.glb",   "x":  86, "y": 12.7, "z":  18, "yaw": -25, "scale": 1.0, "tri_cap": 300},
        {"id": "HL_WoodenSampan",          "glb": HL_HERO_DIR / "HL_WoodenSampan_LOD0.glb",          "x":  72, "y": 12.7, "z":  24, "yaw": 40,  "scale": 1.0, "tri_cap": 200},
    ]
    karst_glbs = sorted(HL_KARST_DIR.glob("*_LOD2.glb"))[:8]
    karst_pos = [(-112, -52), (114, -48), (-128, 66), (126, 62), (-165, -135), (168, -140), (54, -155), (-65, -172)]
    for kglb, (kx, kz) in zip(karst_glbs, karst_pos):
        hl_items.append({"id": kglb.stem.replace("_LOD2", ""), "glb": kglb, "x": kx, "y": 0.0, "z": kz, "yaw": (kx * 3) % 360, "scale": 1.0, "tri_cap": 1100})
    hl_a = rebake_chunk("HL_Chunk_A", hl_items, 14000)

    # 2. Render AFTER Sidewalk (Y=2.1u) + Unobstructed Locked Over-Shoulder audit shots (matching World091QaCameraRig 1:1!)
    shots = []
    shots.extend(render_corridor_audit("NewYork",  [ny_a, ny_b], ((-28, 2.1, -2), (32, 7.0, -34)),    ((-28, 24.5, 42), (8, 16.0, -58)),   0.0,   False, build_ny_corridor_bl))
    shots.extend(render_corridor_audit("Shanghai", [sh_a],       ((-26, 2.1, -84), (28, 6.0, -108)),  ((-28, 24.5, -18), (6, 15.0, -128)), 0.0,   False, build_sh_corridor_bl))
    shots.extend(render_corridor_audit("HongKong", [hk_a],       ((-26, 2.1, -48), (30, 6.5, -18)),   ((-26, 24.0, -78), (10, 15.5, 16)),  0.0,   False, build_hk_corridor_bl))
    shots.extend(render_corridor_audit("HaLong",   [hl_a],       ((-8, 15.1, 4), (-98, 22.0, -50)),   ((16, 36.0, 44), (-62, 24.0, -44)),  13.02, True,  build_hl_corridor_bl))

    stitch_4x2_board(shots, OUT_RENDER_DIR / "W091_AFTER_4Corridors_AuditBoard.png")

    if TMP_TEX.exists():
        for f in TMP_TEX.glob("*"):
            try: f.unlink()
            except Exception: pass
        try: TMP_TEX.rmdir()
        except Exception: pass
    print("W091_AFTER_UV_BAKE_AND_AUDIT_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
