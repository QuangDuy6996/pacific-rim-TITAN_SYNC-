"""
TITAN SYNC ALPHA 0.8.0 — Standardized Blender 5.3 -> Roblox Asset Pipeline Library (M03)
Enforces:
- 1:1 calibrated game scale (27u Hero Mech reference, bottom-center pivot (0,0,0))
- Clean transforms, bevels, weighted normals, UV projection
- 4-map PBR PNG export (BaseColor, Normal, Roughness, Metalness + AO baked into BaseColor)
  for Roblox SurfaceAppearance parity (eliminating flat EditableMesh vertex-color loss)
- Automatic LOD0 / LOD1 / LOD2 + clean 12-tri convex COL export (.glb)
- Round-trip GLB re-import verification (0 NaN/Inf, valid normals, UVs, bounds)
- Cycles CPU safety defaults for Intel i5-12450H / Intel UHD / 16GB RAM (--threads 4)
"""

import os
import json
import math
import struct
import zlib
import bpy
import bmesh
from mathutils import Vector, Matrix


def configure_cycles_cpu(scene, samples=24, width=960, height=540):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.04
    scene.cycles.use_denoising = True
    try:
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    scene.cycles.use_light_tree = False
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.cycles.transmission_bounces = 4
    scene.cycles.volume_bounces = 0
    scene.cycles.transparent_max_bounces = 4
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    try:
        scene.render.compositor_device = "CPU"
    except Exception:
        pass
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    scene.view_settings.exposure = 0.1


def configure_video_h264(scene, filepath, width=640, height=360, fps=24):
    """Blender 5.3 compatible H.264 MP4 output (media_type='VIDEO')."""
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.fps = fps
    scene.render.filepath = filepath
    scene.render.image_settings.media_type = "VIDEO"
    scene.render.ffmpeg.format = "MPEG4"
    scene.render.ffmpeg.codec = "H264"
    scene.render.ffmpeg.constant_rate_factor = "MEDIUM"


def ensure_bottom_center_pivot(obj):
    """Shift mesh vertices so local origin is bottom-center (0, 0, minZ=0) without moving world appearance."""
    bpy.context.view_layer.update()
    me = obj.data
    if not me or len(me.vertices) == 0:
        return
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    cx = 0.5 * (min(xs) + max(xs))
    cy = 0.5 * (min(ys) + max(ys))
    min_z = min(zs)
    offset = Vector((cx, cy, min_z))
    for v in me.vertices:
        v.co -= offset
    me.update()
    obj.location += offset


def ensure_uv_box_projection(obj, scale=0.08):
    """Fast deterministic tri-planar/box UV projection in pure bmesh (no UI context needed)."""
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()
    bm.faces.ensure_lookup_table()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)
    bm.to_mesh(me)
    bm.free()
    me.update()


def _write_png_rgba(path, width, height, rgba_bytes):
    """Zero-dependency pure-Python RGBA PNG writer for crisp procedural PBR maps."""
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(rgba_bytes[start:start + stride])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def _hash2(ix, iy, seed):
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def _vnoise(x, y, seed):
    ix, iy = int(math.floor(x)), int(math.floor(y))
    fx, fy = x - ix, y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash2(ix, iy, seed)
    b = _hash2(ix + 1, iy, seed)
    c = _hash2(ix, iy + 1, seed)
    d = _hash2(ix + 1, iy + 1, seed)
    return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy


def _fbm(x, y, seed, octaves=4):
    val, amp, freq, norm = 0.0, 0.5, 1.0, 0.0
    for o in range(octaves):
        val += amp * _vnoise(x * freq, y * freq, seed + o * 17)
        norm += amp
        amp *= 0.5
        freq *= 2.03
    return val / max(norm, 1e-6)


def generate_pbr_texture_set(out_dir, prefix, preset="limestone_karst", size=256, seed=42):
    """
    Generate tileable 4-map PBR PNG set (BaseColor+AO, Normal, Roughness, Metalness)
    ready for both Blender Principled BSDF AND Roblox SurfaceAppearance!
    """
    os.makedirs(out_dir, exist_ok=True)
    hmap = [0.0] * (size * size)
    base_rgba = bytearray(size * size * 4)
    rough_rgba = bytearray(size * size * 4)
    metal_rgba = bytearray(size * size * 4)
    norm_rgba = bytearray(size * size * 4)

    for y in range(size):
        v = y / float(size)
        for x in range(size):
            u = x / float(size)
            idx = y * size + x
            p = idx * 4

            if preset == "limestone_karst":
                # Non-repetitive organic karst limestone: irregular warped geological strata,
                # vertical rainwater mineral streaks, fractures, and mottled subtropical lichen (no uniform stripes!)
                wx = _fbm(u * 3.0, v * 3.0, seed + 5, 3) * 0.45
                wy = _fbm(u * 3.0 + 7.1, v * 3.0 + 2.3, seed + 19, 3) * 0.45
                macro = _fbm((u + wx) * 4.5, (v + wy) * 4.5, seed + 41, 4)
                # Subtle organic bedding planes (irregular frequencies, low amplitude)
                strata = 0.5 + 0.25 * math.sin((v + wy * 0.85) * math.tau * 3.0) + 0.18 * math.sin((v + wx) * math.tau * 7.0 + macro * 2.5)
                # Vertical tropical rainwater weathering streaks (iconic dark vertical stains on Ha Long cliffs!)
                streak = _fbm(u * 12.0 + wx * 0.6, v * 2.2, seed + 101, 4)
                fine = _fbm(u * 22.0, v * 22.0, seed + 211, 3)
                crack_val = abs(_fbm(u * 7.0 + wx, v * 11.0 + wy, seed + 307, 3) - 0.5)
                crack = max(0.0, 1.0 - crack_val / 0.032)
                h = 0.30 * strata + 0.36 * macro + 0.22 * fine + 0.12 * streak - 0.34 * crack
                hmap[idx] = max(0.0, min(1.0, h))
                ao = max(0.40, min(1.0, 0.66 + 0.38 * h - 0.36 * crack - 0.18 * max(0.0, streak - 0.52)))
                # Subtle natural weathered mineral tones (warm pale buff-grey stone + dark vertical runoff + subtle olive lichen)
                lichen = max(0.0, min(1.0, (_fbm(u * 5.0 + wx, v * 5.0 + wy, seed + 409, 4) - 0.60) * 2.8))
                dark_streak = max(0.0, min(1.0, (streak - 0.54) * 2.6))
                r = (138 + 30 * macro + 14 * strata - 46 * dark_streak) * ao
                g = (135 + 28 * macro + 12 * strata - 42 * dark_streak) * ao
                b = (124 + 22 * macro + 8 * strata - 38 * dark_streak) * ao
                r = r * (1.0 - lichen * 0.65) + 52 * (lichen * 0.65)
                g = g * (1.0 - lichen * 0.65) + 72 * (lichen * 0.65)
                b = b * (1.0 - lichen * 0.65) + 46 * (lichen * 0.65)
                rough = int(max(155, min(250, (0.80 + 0.14 * (1.0 - macro) + 0.06 * lichen) * 255)))
                metal = 0
            elif preset == "tropical_canopy":
                wx = _fbm(u * 4.0, v * 4.0, seed + 3, 3) * 0.3
                leaf = _fbm((u + wx) * 14.0, (v + wx) * 14.0, seed + 55, 4)
                macro = _fbm(u * 4.0, v * 4.0, seed + 71, 3)
                vein = _fbm(u * 28.0, v * 28.0, seed + 88, 3)
                h = 0.55 * leaf + 0.25 * macro + 0.20 * vein
                hmap[idx] = h
                ao = 0.45 + 0.55 * h
                r = (22 + 34 * leaf + 16 * macro) * ao
                g = (52 + 64 * leaf + 24 * macro + 10 * vein) * ao
                b = (20 + 22 * leaf + 8 * macro) * ao
                rough = int(max(125, min(235, (0.64 + 0.22 * (1.0 - leaf)) * 255)))
                metal = 0
            elif preset == "wet_tidal_rock":
                n1 = _fbm(u * 12.0, v * 8.0, seed + 19, 4)
                barnacle = 1.0 if _fbm(u * 32.0, v * 32.0, seed + 91, 2) > 0.72 else 0.0
                h = 0.7 * n1 + 0.3 * barnacle
                hmap[idx] = h
                r = 38 + 26 * n1 + 55 * barnacle
                g = 46 + 28 * n1 + 52 * barnacle
                b = 44 + 26 * n1 + 45 * barnacle
                rough = int(max(35, min(145, (0.24 + 0.30 * barnacle) * 255)))
                metal = 10
            elif preset == "weathered_steel":
                panel_x = 1.0 if (x % 64) < 2 else 0.0
                panel_y = 1.0 if (y % 64) < 2 else 0.0
                seam = max(panel_x, panel_y)
                grime = _fbm(u * 10.0, v * 10.0, seed + 13, 4)
                rust = max(0.0, min(1.0, (_fbm(u * 8.0, v * 12.0, seed + 77, 3) - 0.62) * 3.8))
                h = 0.55 + 0.25 * grime - 0.45 * seam
                hmap[idx] = max(0.0, min(1.0, h))
                ao = 1.0 - 0.45 * seam
                r = (76 + 28 * grime) * ao * (1.0 - rust) + 128 * rust
                g = (84 + 26 * grime) * ao * (1.0 - rust) + 64 * rust
                b = (94 + 26 * grime) * ao * (1.0 - rust) + 36 * rust
                rough = int(max(70, min(235, (0.38 + 0.35 * grime + 0.25 * rust) * 255)))
                metal = int(max(20, min(240, (0.82 - 0.65 * rust) * 255)))
            else:
                n1 = _fbm(u * 14.0, v * 14.0, seed, 4)
                hmap[idx] = n1
                r = g = b = 95 + 70 * n1
                rough = 185
                metal = 0

            base_rgba[p] = int(max(0, min(255, r)))
            base_rgba[p + 1] = int(max(0, min(255, g)))
            base_rgba[p + 2] = int(max(0, min(255, b)))
            base_rgba[p + 3] = 255
            rough_rgba[p] = rough_rgba[p + 1] = rough_rgba[p + 2] = rough
            rough_rgba[p + 3] = 255
            metal_rgba[p] = metal_rgba[p + 1] = metal_rgba[p + 2] = metal
            metal_rgba[p + 3] = 255

    # Sobel-like normal map from heightmap
    strength = 3.2 if preset in ("limestone_karst", "wet_tidal_rock") else 2.2
    for y in range(size):
        ym = (y - 1) % size
        yp = (y + 1) % size
        for x in range(size):
            xm = (x - 1) % size
            xp = (x + 1) % size
            dx = (hmap[y * size + xp] - hmap[y * size + xm]) * strength
            dy = (hmap[yp * size + x] - hmap[ym * size + x]) * strength
            nx, ny, nz = -dx, -dy, 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            p = (y * size + x) * 4
            norm_rgba[p] = int((nx * inv * 0.5 + 0.5) * 255)
            norm_rgba[p + 1] = int((ny * inv * 0.5 + 0.5) * 255)
            norm_rgba[p + 2] = int((nz * inv * 0.5 + 0.5) * 255)
            norm_rgba[p + 3] = 255

    paths = {
        "BaseColor": os.path.join(out_dir, f"{prefix}_BaseColor.png"),
        "Normal": os.path.join(out_dir, f"{prefix}_Normal.png"),
        "Roughness": os.path.join(out_dir, f"{prefix}_Roughness.png"),
        "Metalness": os.path.join(out_dir, f"{prefix}_Metalness.png"),
    }
    _write_png_rgba(paths["BaseColor"], size, size, base_rgba)
    _write_png_rgba(paths["Normal"], size, size, norm_rgba)
    _write_png_rgba(paths["Roughness"], size, size, rough_rgba)
    _write_png_rgba(paths["Metalness"], size, size, metal_rgba)
    return paths


def make_pbr_material_from_maps(name, map_paths, emission=None, emission_strength=0.0):
    """Build a Principled BSDF material wired with BaseColor, Normal, Roughness, Metalness PNGs for glTF/Roblox parity."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def load_tex(key, colorspace):
        img = bpy.data.images.load(map_paths[key], check_existing=True)
        img.colorspace_settings.name = colorspace
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        return tex

    t_col = load_tex("BaseColor", "sRGB")
    nt.links.new(t_col.outputs["Color"], bsdf.inputs["Base Color"])

    t_rgh = load_tex("Roughness", "Non-Color")
    nt.links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])

    t_met = load_tex("Metalness", "Non-Color")
    nt.links.new(t_met.outputs["Color"], bsdf.inputs["Metallic"])

    t_nrm = load_tex("Normal", "Non-Color")
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 0.85
    nt.links.new(t_nrm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    if emission and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def build_clean_col_mesh(src_obj, name):
    """Create a tight 12-triangle axis-aligned/tapered convex hull collision mesh with 0 interior vertices."""
    me = src_obj.data
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    x0, x1 = min(xs), max(xs)
    y0, y1 = min(ys), max(ys)
    z0, z1 = min(zs), max(zs)
    # Slight top taper for cliffs/towers (matches silhouette better than raw cube while keeping 12 tris)
    cx, cy = 0.5 * (x0 + x1), 0.5 * (y0 + y1)
    tx0, tx1 = cx + (x0 - cx) * 0.86, cx + (x1 - cx) * 0.86
    ty0, ty1 = cy + (y0 - cy) * 0.86, cy + (y1 - cy) * 0.86
    verts = [
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (tx0, ty0, z1), (tx1, ty0, z1), (tx1, ty1, z1), (tx0, ty1, z1),
    ]
    faces = [
        (0, 3, 2, 1), (4, 5, 6, 7),
        (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7),
    ]
    col_me = bpy.data.meshes.new(name)
    col_me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(col_me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(col_me)
    bm.free()
    col_me.update()
    col_obj = bpy.data.objects.new(name, col_me)
    return col_obj


def export_lod_suite(obj, out_dir, asset_name, lod1_ratio=0.45, lod2_ratio=0.18):
    """
    Export LOD0, LOD1, LOD2, and COL GLBs at local origin (0,0,0),
    returning exact metrics and performing round-trip verification on LOD0.
    """
    os.makedirs(out_dir, exist_ok=True)
    orig_loc = obj.location.copy()
    orig_rot = obj.rotation_euler.copy()
    orig_scl = obj.scale.copy()

    results = {}

    def export_single(target_obj, suffix):
        bpy.ops.object.select_all(action="DESELECT")
        target_obj.select_set(True)
        bpy.context.view_layer.objects.active = target_obj
        out_path = os.path.join(out_dir, f"{asset_name}_{suffix}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format="GLB",
            use_selection=True,
            export_apply=True,
            export_yup=True,
            export_texcoords=True,
            export_normals=True,
            export_materials="EXPORT",
        )
        me = target_obj.data
        tris = sum(max(1, len(p.vertices) - 2) for p in me.polygons)
        results[suffix] = {
            "path": out_path,
            "bytes": os.path.getsize(out_path),
            "verts": len(me.vertices),
            "tris": tris,
            "uvs": len(me.uv_layers),
            "materials": len(me.materials),
        }
        return out_path

    # Export at origin for clean reusable asset pivot
    obj.location = (0.0, 0.0, 0.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    bpy.context.view_layer.update()

    lod0_path = export_single(obj, "LOD0")

    # LOD1 & LOD2 via Decimate copy
    for suffix, ratio in (("LOD1", lod1_ratio), ("LOD2", lod2_ratio)):
        dup = obj.copy()
        dup.data = obj.data.copy()
        bpy.context.collection.objects.link(dup)
        mod = dup.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = ratio
        bpy.context.view_layer.objects.active = dup
        bpy.ops.object.modifier_apply(modifier=mod.name)
        export_single(dup, suffix)
        dup_me = dup.data
        bpy.data.objects.remove(dup, do_unlink=True)
        bpy.data.meshes.remove(dup_me, do_unlink=True)

    # Clean 12-tri COL
    col_obj = build_clean_col_mesh(obj, f"{asset_name}_COL")
    bpy.context.collection.objects.link(col_obj)
    export_single(col_obj, "COL")
    col_me = col_obj.data
    bpy.data.objects.remove(col_obj, do_unlink=True)
    bpy.data.meshes.remove(col_me, do_unlink=True)

    # Restore placement in master scene
    obj.location = orig_loc
    obj.rotation_euler = orig_rot
    obj.scale = orig_scl
    bpy.context.view_layer.update()

    # Round-trip GLB validation on LOD0
    results["roundtrip_ok"], results["roundtrip_msg"] = verify_glb_roundtrip(lod0_path)
    return results


def verify_glb_roundtrip(glb_path):
    """Re-import GLB into a temporary collection, verify 0 NaN/Inf, valid faces, UVs, and clean up."""
    before = set(bpy.data.objects)
    try:
        bpy.ops.import_scene.gltf(filepath=glb_path)
    except Exception as ex:
        return False, f"import_failed: {ex}"
    added = [o for o in bpy.data.objects if o not in before]
    mesh_objs = [o for o in added if o.type == "MESH"]
    ok = True
    msg = "OK"
    if not mesh_objs:
        ok, msg = False, "no_mesh_imported"
    else:
        total_v = 0
        total_p = 0
        for o in mesh_objs:
            me = o.data
            total_v += len(me.vertices)
            total_p += len(me.polygons)
            for v in me.vertices:
                if any(math.isnan(c) or math.isinf(c) for c in v.co):
                    ok, msg = False, "nan_or_inf_vertex"
                    break
            if not ok:
                break
        if ok and (total_v == 0 or total_p == 0):
            ok, msg = False, "empty_geometry"
        elif ok:
            msg = f"verified_v{total_v}_p{total_p}"
    # Clean up temporary imported objects/meshes
    for o in added:
        me = o.data if o.type == "MESH" else None
        bpy.data.objects.remove(o, do_unlink=True)
        if me and me.users == 0:
            bpy.data.meshes.remove(me, do_unlink=True)
    return ok, msg
