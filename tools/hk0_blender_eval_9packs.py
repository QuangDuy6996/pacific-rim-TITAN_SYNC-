import json
import math
import os
import sys
import traceback
from pathlib import Path

import bpy
from mathutils import Vector

AUDIT_JSON = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\hk0_zip_audit.json")
OUT_JSON = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\hk0_blender_eval.json")
RAW_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\renders\raw_hk0")
BOARD_PNG = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\renders\HK0_9Packs_3Angles_AuditBoard.png")
STAGING_GLB = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\_HK080_STAGING\_converted_glb")


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 14
    scene.cycles.use_denoising = True
    scene.cycles.use_light_tree = False
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    if hasattr(scene.render, "compositor_device"):
        scene.render.compositor_device = "CPU"
    scene.render.resolution_x = 384
    scene.render.resolution_y = 240
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 0.25

    world = bpy.data.worlds.new("HK0_EvalWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.09, 0.14, 0.22, 1.0)
        bg.inputs[1].default_value = 0.9

    sun_data = bpy.data.lights.new("SunKey", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.95, 0.88)
    sun = bpy.data.objects.new("SunKey", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(52), math.radians(15), math.radians(38))

    fill_data = bpy.data.lights.new("SkyFill", type="SUN")
    fill_data.energy = 1.1
    fill_data.color = (0.65, 0.82, 1.0)
    fill = bpy.data.objects.new("SkyFill", fill_data)
    scene.collection.objects.link(fill)
    fill.rotation_euler = (math.radians(65), 0.0, math.radians(-140))

    cam_data = bpy.data.cameras.new("EvalCam")
    cam_data.lens = 30.0
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100000.0
    cam = bpy.data.objects.new("EvalCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return scene, cam


def build_tex_index(pkg_dir: Path) -> dict:
    idx = {}
    for p in pkg_dir.rglob("*"):
        if p.is_file() and p.suffix.lower() in {".png", ".jpg", ".jpeg", ".bmp", ".tga", ".tif", ".tiff"}:
            idx[p.name.lower()] = p
            idx[p.stem.lower()] = p
    return idx


def relink_textures(pkg_dir: Path) -> tuple:
    idx = build_tex_index(pkg_dir)
    linked = 0
    missing = 0
    packed = 0
    for img in bpy.data.images:
        if img.name in ("Render Result", "Viewer Node"):
            continue
        if img.packed_file is not None:
            packed += 1
            linked += 1
            continue
        fp = bpy.path.abspath(img.filepath) if img.filepath else ""
        if fp and os.path.isfile(fp):
            linked += 1
            continue
        bn = Path(img.filepath).name.lower() if img.filepath else img.name.lower()
        st = Path(bn).stem.lower()
        cand = idx.get(bn) or idx.get(st)
        if cand and cand.is_file():
            img.filepath = str(cand)
            try:
                img.reload()
                linked += 1
            except Exception:
                missing += 1
        else:
            missing += 1
    return linked, missing, packed


def ensure_readable_materials():
    # Add neutral concrete clay material for untextured CAD/OBJ meshes so they render clearly
    clay = bpy.data.materials.get("HK0_FallbackClay")
    if not clay:
        clay = bpy.data.materials.new("HK0_FallbackClay")
        clay.use_nodes = True
        bsdf = clay.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.48, 0.52, 0.58, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.72
    for obj in bpy.data.objects:
        if obj.type == "MESH" and len(obj.data.materials) == 0:
            obj.data.materials.append(clay)


def compute_bounds(objs):
    min_v = Vector((1e18, 1e18, 1e18))
    max_v = Vector((-1e18, -1e18, -1e18))
    valid = False
    for obj in objs:
        if obj.type != "MESH" or not obj.data or len(obj.data.vertices) == 0:
            continue
        for corner in obj.bound_box:
            w = obj.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, w.x)
            min_v.y = min(min_v.y, w.y)
            min_v.z = min(min_v.z, w.z)
            max_v.x = max(max_v.x, w.x)
            max_v.y = max(max_v.y, w.y)
            max_v.z = max(max_v.z, w.z)
            valid = True
    if not valid:
        return Vector((0, 0, 0)), Vector((1, 1, 1)), Vector((1, 1, 1))
    return min_v, max_v, (max_v - min_v)


def point_camera(cam, eye: Vector, target: Vector):
    cam.location = eye
    direction = target - eye
    if direction.length < 1e-4:
        direction = Vector((0, 1, 0))
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def import_mesh(mesh_path: Path):
    ext = mesh_path.suffix.lower()
    if ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(mesh_path), use_image_search=True)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=str(mesh_path))
    elif ext == ".dae":
        bpy.ops.wm.collada_import(filepath=str(mesh_path), import_units=True)
    elif ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=str(mesh_path))
    else:
        raise ValueError(f"Unsupported format: {ext}")


def main():
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    STAGING_GLB.mkdir(parents=True, exist_ok=True)
    audit = json.loads(AUDIT_JSON.read_text(encoding="utf-8"))
    results = []

    for pkg in audit["packages"]:
        slug = pkg["slug"]
        pkg_dir = Path(pkg["staging_dir"])
        entry = {
            "slug": slug,
            "zip_name": pkg["zip_name"],
            "license_status": pkg["license_status"],
            "import_ok": False,
            "import_error": None,
            "mesh_file": None,
            "mesh_objects": 0,
            "verts": 0,
            "tris": 0,
            "uv_meshes": 0,
            "materials": 0,
            "textures_linked": 0,
            "textures_missing": 0,
            "textures_packed": 0,
            "bbox_size": [0, 0, 0],
            "dae_to_glb_ok": None,
            "dae_to_glb_verify": None,
            "extra_fbx_variants": [],
            "renders": {},
        }

        if not pkg.get("meshes"):
            entry["import_error"] = "No mesh files found"
            results.append(entry)
            continue

        # Pick primary mesh (for Transformers, pick hongkong_merged.fbx first)
        meshes = pkg["meshes"]
        primary = meshes[0]
        for m in meshes:
            if "merged" in m["rel"].lower():
                primary = m
                break
        mesh_path = pkg_dir / primary["rel"]
        entry["mesh_file"] = primary["rel"]

        scene, cam = reset_scene()
        try:
            import_mesh(mesh_path)
            linked, missing, packed = relink_textures(pkg_dir)
            ensure_readable_materials()

            mesh_objs = [o for o in bpy.data.objects if o.type == "MESH"]
            verts = sum(len(o.data.vertices) for o in mesh_objs)
            tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in mesh_objs)
            uv_meshes = sum(1 for o in mesh_objs if len(o.data.uv_layers) > 0)

            min_v, max_v, size = compute_bounds(mesh_objs)
            center = (min_v + max_v) * 0.5
            diag = max(1.0, size.length)

            entry["import_ok"] = len(mesh_objs) > 0 and tris > 0
            entry["mesh_objects"] = len(mesh_objs)
            entry["verts"] = verts
            entry["tris"] = tris
            entry["uv_meshes"] = uv_meshes
            entry["materials"] = len(bpy.data.materials)
            entry["textures_linked"] = linked
            entry["textures_missing"] = missing
            entry["textures_packed"] = packed
            entry["bbox_size"] = [round(size.x, 2), round(size.y, 2), round(size.z, 2)]

            # Clip distance scaling for giant city maps
            cam.data.clip_start = max(0.05, diag * 0.0005)
            cam.data.clip_end = max(5000.0, diag * 12.0)

            # Test real DAE -> GLB conversion (outside Git!) preserving UVs & materials
            if mesh_path.suffix.lower() == ".dae" and entry["import_ok"]:
                glb_out = STAGING_GLB / f"{slug}_converted.glb"
                try:
                    bpy.ops.export_scene.gltf(
                        filepath=str(glb_out),
                        export_format="GLB",
                        export_texcoords=True,
                        export_normals=True,
                        export_materials="EXPORT",
                    )
                    # Re-import verify in clean temp state after rendering
                    entry["dae_to_glb_ok"] = glb_out.exists() and glb_out.stat().st_size > 1000
                    entry["dae_to_glb_verify"] = {
                        "glb_path": str(glb_out),
                        "bytes": glb_out.stat().st_size if glb_out.exists() else 0,
                        "source_uv_meshes": uv_meshes,
                        "source_materials": len(bpy.data.materials),
                    }
                except Exception as ge:
                    entry["dae_to_glb_ok"] = False
                    entry["dae_to_glb_verify"] = {"error": str(ge)}

            # Render 3 angles: Top, Eye-Level, Mech-Shoulder
            hx = max(size.x * 0.5, 2.0)
            hy = max(size.y * 0.5, 2.0)
            hz = max(size.z, 2.0)
            horiz_r = max(hx, hy)

            shots = {
                "top": (
                    Vector((center.x - horiz_r * 0.72, center.y - horiz_r * 0.85, min_v.z + hz * 1.15 + horiz_r * 0.65)),
                    Vector((center.x, center.y, min_v.z + hz * 0.25)),
                ),
                "eye": (
                    Vector((center.x - horiz_r * 0.22, min_v.y - horiz_r * 0.52, min_v.z + max(1.6, hz * 0.06))),
                    Vector((center.x, center.y, min_v.z + hz * 0.22)),
                ),
                "shoulder": (
                    Vector((center.x + horiz_r * 0.38, min_v.y - horiz_r * 0.45, min_v.z + max(hz * 0.22, min(22.0, hz * 0.45)))),
                    Vector((center.x - horiz_r * 0.08, center.y + horiz_r * 0.08, min_v.z + hz * 0.32)),
                ),
            }
            for sname, (eye, tgt) in shots.items():
                point_camera(cam, eye, tgt)
                out_png = RAW_DIR / f"{slug}_{sname}.png"
                scene.render.filepath = str(out_png)
                bpy.ops.render.render(write_still=True)
                entry["renders"][sname] = str(out_png)

            # Verify DAE->GLB roundtrip re-import
            if entry["dae_to_glb_ok"]:
                glb_out = Path(entry["dae_to_glb_verify"]["glb_path"])
                reset_scene()
                bpy.ops.import_scene.gltf(filepath=str(glb_out))
                rt_objs = [o for o in bpy.data.objects if o.type == "MESH"]
                rt_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in rt_objs)
                rt_uvs = sum(1 for o in rt_objs if len(o.data.uv_layers) > 0)
                rt_mats = len(bpy.data.materials)
                entry["dae_to_glb_verify"]["roundtrip_meshes"] = len(rt_objs)
                entry["dae_to_glb_verify"]["roundtrip_tris"] = rt_tris
                entry["dae_to_glb_verify"]["roundtrip_uv_meshes"] = rt_uvs
                entry["dae_to_glb_verify"]["roundtrip_materials"] = rt_mats
                entry["dae_to_glb_ok"] = (rt_tris > 0 and rt_uvs > 0)

            # For Transformers (10 FBX files), quickly inspect the 9 timeofday variants too
            if slug == "hk05_transformers_hk" and len(meshes) > 1:
                for m in meshes:
                    if m["rel"] == primary["rel"]:
                        continue
                    try:
                        reset_scene()
                        import_mesh(pkg_dir / m["rel"])
                        vo = [o for o in bpy.data.objects if o.type == "MESH"]
                        vt = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in vo)
                        entry["extra_fbx_variants"].append({
                            "rel": m["rel"],
                            "meshes": len(vo),
                            "tris": vt,
                            "lights": sum(1 for o in bpy.data.objects if o.type == "LIGHT"),
                        })
                    except Exception as ve:
                        entry["extra_fbx_variants"].append({"rel": m["rel"], "error": str(ve)})

            print(
                f"[HK0-BLENDER] {slug}: ok={entry['import_ok']} objs={entry['mesh_objects']} "
                f"tris={entry['tris']} uv={entry['uv_meshes']} tex={linked}/{linked+missing} "
                f"size={entry['bbox_size']} dae2glb={entry['dae_to_glb_ok']}"
            )
        except Exception as e:
            entry["import_ok"] = False
            entry["import_error"] = f"{e}\n{traceback.format_exc()[-400:]}"
            print(f"[HK0-BLENDER-FAIL] {slug}: {e}")

        results.append(entry)

    # Stitch 9x3 contact sheet using pure Blender Image API (zero PIL dependency!)
    tile_w, tile_h = 384, 240
    cols, rows = 3, len(results)
    pad = 8
    header_h = 0
    board_w = cols * tile_w + (cols + 1) * pad
    board_h = rows * tile_h + (rows + 1) * pad + header_h

    board_img = bpy.data.images.new("HK0_Board", width=board_w, height=board_h, alpha=False)
    # Dark slate background
    buf = [0.07, 0.09, 0.13, 1.0] * (board_w * board_h)

    col_keys = ["top", "eye", "shoulder"]
    for r_idx, entry in enumerate(results):
        # Row 0 at TOP of image (Blender y=0 is bottom!)
        row_from_bottom = (rows - 1) - r_idx
        y0 = pad + row_from_bottom * (tile_h + pad)
        for c_idx, ck in enumerate(col_keys):
            x0 = pad + c_idx * (tile_w + pad)
            rp = entry["renders"].get(ck)
            if rp and os.path.isfile(rp):
                img = bpy.data.images.load(rp, check_existing=False)
                px = list(img.pixels[:])
                iw, ih = img.size[0], img.size[1]
                if iw == tile_w and ih == tile_h:
                    for y in range(tile_h):
                        src_start = y * tile_w * 4
                        dst_start = ((y0 + y) * board_w + x0) * 4
                        buf[dst_start : dst_start + tile_w * 4] = px[src_start : src_start + tile_w * 4]
                bpy.data.images.remove(img)

    board_img.pixels[:] = buf
    board_img.filepath_raw = str(BOARD_PNG)
    board_img.file_format = "PNG"
    board_img.save()

    OUT_JSON.write_text(json.dumps({"board": str(BOARD_PNG), "packages": results}, indent=2), encoding="utf-8")
    print(f"HK0_BLENDER_EVAL_DONE: {OUT_JSON} & {BOARD_PNG}")


if __name__ == "__main__":
    main()
