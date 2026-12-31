"""
TITAN SYNC ALPHA 0.8.0 — Z2 DEEP BLENDER 5.3 INSPECTOR FOR ALL 15 USER CITY ZIPS
MUST BE LAUNCHED WITH: blender --background --disable-autoexec --threads 4 --factory-startup --python tools/z080_inspect_all15_blender.py
Inspects EVERY model across all 15 extracted packs (16 model files total):
- Exact object count, mesh count, raw vertices, raw triangles, world bounds
- UV layers, UV bounds (detects UDIM tiles like u1_v1 / u2_v1)
- Packed vs external vs missing textures, material count, photogrammetry vs modular detection
- Renders a 320x240 inspection thumbnail of EVERY raw source model and stitches them into
  art/city_zips080/renders/Z2_All15_RawSource_InspectionBoard.png (4x4 grid)
- Writes reports/city_zips080_blender_inspect.json
"""

import os
import sys
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
AUDIT_JSON = ROOT / "reports" / "city_zips080_audit.json"
OUT_JSON = ROOT / "reports" / "city_zips080_blender_inspect.json"
REN_DIR = ROOT / "art" / "city_zips080" / "renders"
THUMB_DIR = REN_DIR / "raw_thumbnails"
THUMB_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_model(model_path: Path):
    ext = model_path.suffix.lower()
    if ext == ".blend":
        # Safe open (Blender launched with --disable-autoexec!)
        bpy.ops.wm.open_mainfile(filepath=str(model_path), load_ui=False)
    elif ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=str(model_path))
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(model_path))
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=str(model_path))
    else:
        raise ValueError(f"Unsupported extension: {ext}")


def bind_missing_textures_preview(pack_dir: Path, slug: str):
    """
    For inspection ONLY: if a model has 0 image nodes linked (e.g. OBJ missing MTL like holy-trinity),
    check if single exact UV texture exists alongside OBJ and inspect UV range without guessing across multiple unmatched textures!
    """
    info = {"auto_relinked_external": 0, "missing_mtl_tex_candidate": None}
    tex_by_name = {}
    for p in pack_dir.rglob("*"):
        if p.is_file() and p.suffix.lower() in (".png", ".jpg", ".jpeg", ".tga", ".webp"):
            tex_by_name[p.name.lower()] = str(p)

    # Relink broken relative/absolute image paths when exact filename matches inside same pack!
    for img in bpy.data.images:
        if img.packed_file is not None:
            continue
        if img.filepath:
            cur = Path(bpy.path.abspath(img.filepath))
            if not cur.exists():
                cand = tex_by_name.get(Path(img.filepath.replace("\\", "/")).name.lower())
                if cand:
                    img.filepath = cand
                    try:
                        img.reload()
                        info["auto_relinked_external"] += 1
                    except Exception:
                        pass

    # For holy-trinity / ny_manhattan missing MTL, record exact matching texture candidate if UV exists
    if slug == "sh_holy_trinity":
        cand = tex_by_name.get("project37_u1_v1.png")
        if cand:
            info["missing_mtl_tex_candidate"] = cand
    return info


def world_bounds_of_meshes(mesh_objs):
    lo = Vector((1e18, 1e18, 1e18))
    hi = Vector((-1e18, -1e18, -1e18))
    any_v = False
    for o in mesh_objs:
        mw = o.matrix_world
        for corner in o.bound_box:
            p = mw @ Vector(corner)
            lo.x = min(lo.x, p.x); lo.y = min(lo.y, p.y); lo.z = min(lo.z, p.z)
            hi.x = max(hi.x, p.x); hi.y = max(hi.y, p.y); hi.z = max(hi.z, p.z)
            any_v = True
    if not any_v:
        return Vector((0, 0, 0)), Vector((1, 1, 1))
    return lo, hi


def render_thumbnail(out_png: Path, lo: Vector, hi: Vector):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6
    scene.cycles.use_denoising = True
    scene.cycles.use_light_tree = False
    scene.cycles.max_bounces = 2
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    try:
        scene.render.compositor_device = "CPU"
    except Exception:
        pass
    scene.render.resolution_x = 320
    scene.render.resolution_y = 240
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    # Clean neutral daylight studio sky so textures & silhouettes read accurately!
    w = bpy.data.worlds.new("Z2_InspectWorld")
    scene.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.45, 0.55, 0.68, 1.0)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.85

    sun_d = bpy.data.lights.new("Z2_InspectSun", type="SUN")
    sun_d.energy = 2.6
    sun = bpy.data.objects.new("Z2_InspectSun", sun_d)
    sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(38))
    bpy.context.collection.objects.link(sun)

    center = (lo + hi) * 0.5
    size = hi - lo
    radius = max(0.5, size.length * 0.5)

    cam_d = bpy.data.cameras.new("Z2_InspectCam")
    cam_d.lens = 35.0
    cam_d.clip_start = max(0.05, radius * 0.002)
    cam_d.clip_end = max(1000.0, radius * 25.0)
    cam = bpy.data.objects.new("Z2_InspectCam", cam_d)
    bpy.context.collection.objects.link(cam)
    cam.location = center + Vector((radius * 1.45, -radius * 1.65, radius * 0.95))
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    scene.render.filepath = str(out_png)
    bpy.ops.render.render(write_still=True)


def stitch_grid(thumb_paths, out_png: Path, cols=4, rows=4):
    clear_scene()
    tw, th = 320, 240
    bw, bh = tw * cols, th * rows
    board = bpy.data.images.new("Z2_Board", width=bw, height=bh, alpha=False)
    buf = [0.08, 0.10, 0.14, 1.0] * (bw * bh)
    for idx, p in enumerate(thumb_paths[:cols * rows]):
        if not p or not Path(p).exists():
            continue
        img = bpy.data.images.load(str(p), check_existing=False)
        px = list(img.pixels)
        c = idx % cols
        r = (rows - 1) - (idx // cols)
        ox, oy = c * tw, r * th
        for y in range(th):
            s0 = y * tw * 4
            d0 = ((oy + y) * bw + ox) * 4
            buf[d0:d0 + tw * 4] = px[s0:s0 + tw * 4]
        bpy.data.images.remove(img)
    board.pixels = buf
    board.filepath_raw = str(out_png)
    board.file_format = "PNG"
    board.save()
    bpy.data.images.remove(board)


def main():
    audit = json.loads(AUDIT_JSON.read_text(encoding="utf-8"))
    results = []
    thumbs = []

    for pack in audit["packs"]:
        slug = pack["slug"]
        pack_dir = ROOT / "staging_city_zips080" / slug
        for mi, m in enumerate(pack["models"]):
            mpath = ROOT / m["path"]
            tag = f"{slug}" if len(pack["models"]) == 1 else f"{slug}__{mpath.stem}_{mpath.suffix.lstrip('.')}"
            entry = {
                "slug": slug,
                "tag": tag,
                "city": pack["city"],
                "model_path": m["path"],
                "ext": m["ext"],
                "bytes": m["bytes"],
                "load_ok": False,
                "error": None,
                "object_count": 0,
                "mesh_count": 0,
                "verts": 0,
                "tris": 0,
                "bounds_size": [0, 0, 0],
                "bounds_min": [0, 0, 0],
                "bounds_max": [0, 0, 0],
                "uv_meshes": 0,
                "uv_max_u": 0.0,
                "uv_max_v": 0.0,
                "material_count": 0,
                "images_total": 0,
                "images_packed": 0,
                "images_external_ok": 0,
                "images_missing": 0,
                "sample_object_names": [],
                "is_photogrammetry_like": False,
                "thumbnail": None,
            }
            try:
                clear_scene()
                import_model(mpath)
                relink_info = bind_missing_textures_preview(pack_dir, slug)
                entry["relink_info"] = relink_info

                objs = list(bpy.data.objects)
                mesh_objs = [o for o in objs if o.type == "MESH" and o.data and len(o.data.vertices) > 0]
                entry["object_count"] = len(objs)
                entry["mesh_count"] = len(mesh_objs)
                entry["sample_object_names"] = [o.name for o in mesh_objs[:12]]

                tot_v, tot_t, uv_m = 0, 0, 0
                max_u, max_v = 0.0, 0.0
                for o in mesh_objs:
                    me = o.data
                    tot_v += len(me.vertices)
                    tot_t += sum(max(1, len(p.vertices) - 2) for p in me.polygons)
                    if len(me.uv_layers) > 0:
                        uv_m += 1
                        uv_data = me.uv_layers.active.data
                        step = max(1, len(uv_data) // 600)
                        for ui in range(0, len(uv_data), step):
                            uv = uv_data[ui].uv
                            if uv.x > max_u: max_u = float(uv.x)
                            if uv.y > max_v: max_v = float(uv.y)

                lo, hi = world_bounds_of_meshes(mesh_objs)
                sz = hi - lo
                entry["verts"] = tot_v
                entry["tris"] = tot_t
                entry["bounds_size"] = [round(sz.x, 2), round(sz.y, 2), round(sz.z, 2)]
                entry["bounds_min"] = [round(lo.x, 2), round(lo.y, 2), round(lo.z, 2)]
                entry["bounds_max"] = [round(hi.x, 2), round(hi.y, 2), round(hi.z, 2)]
                entry["uv_meshes"] = uv_m
                entry["uv_max_u"] = round(max_u, 2)
                entry["uv_max_v"] = round(max_v, 2)
                entry["material_count"] = len(bpy.data.materials)

                packed, ext_ok, missing = 0, 0, 0
                for img in bpy.data.images:
                    if img.name in ("Render Result", "Viewer Node"):
                        continue
                    if img.packed_file is not None:
                        packed += 1
                    elif img.filepath and Path(bpy.path.abspath(img.filepath)).exists():
                        ext_ok += 1
                    else:
                        missing += 1
                entry["images_total"] = packed + ext_ok + missing
                entry["images_packed"] = packed
                entry["images_external_ok"] = ext_ok
                entry["images_missing"] = missing
                entry["is_photogrammetry_like"] = (len(mesh_objs) <= 3 and tot_t > 60000)
                entry["load_ok"] = True

                thumb_path = THUMB_DIR / f"{len(thumbs)+1:02d}_{tag}.png"
                render_thumbnail(thumb_path, lo, hi)
                entry["thumbnail"] = str(thumb_path.relative_to(ROOT)).replace("\\", "/")
                thumbs.append(thumb_path)
            except Exception as ex:
                entry["error"] = str(ex)
                thumbs.append(None)

            results.append(entry)
            print(
                f"[Z2] {tag:34s} | ok={entry['load_ok']} | meshes={entry['mesh_count']:4d} | "
                f"tris={entry['tris']:9d} | size={entry['bounds_size']} | "
                f"UV={entry['uv_meshes']}/{entry['mesh_count']} (maxU={entry['uv_max_u']}) | "
                f"img(pk={entry['images_packed']},ext={entry['images_external_ok']},miss={entry['images_missing']})"
            )

    board_path = REN_DIR / "Z2_All15_RawSource_InspectionBoard.png"
    stitch_grid(thumbs, board_path, cols=4, rows=4)
    OUT_JSON.write_text(json.dumps({"models_inspected": len(results), "board": str(board_path.relative_to(ROOT)).replace("\\", "/"), "models": results}, indent=2), encoding="utf-8")
    print(f"Z2_INSPECT_DONE: {len(results)} models inspected -> {OUT_JSON} & {board_path}")


if __name__ == "__main__":
    main()
