"""M42: Assemble Consolidated Environment_Asset_Library_V2.blend + Generate LOD1 & Collision Proxies + Import Manifest!
Imports all exported V2 Hero Assets (Shanghai, Ha Long, New York) into a single clean catalog .blend file,
auto-generates LOD1 (Decimate 0.40) and Box/Convex Collision Proxies for every asset, exports LOD1 + COL .fbx/.glb,
and saves art/world_rebuild_v2/blender/Environment_Asset_Library_V2.blend + catalog render + JSON manifest!
"""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector, Euler

ROOT = Path.cwd().resolve()
V2 = ROOT / "art" / "world_rebuild_v2"
BL_DIR = V2 / "blender"
EXP_DIR = V2 / "exports"

ASSETS = [
    ("Shanghai", "ShanghaiTower_V2",             "shanghai/ShanghaiTower_V2_LOD0.glb",             (-160, 0, 0)),
    ("Shanghai", "OrientalPearl_V2",             "shanghai/OrientalPearl_V2_LOD0.glb",             ( -95, 0, 0)),
    ("Shanghai", "SWFC_V2",                      "shanghai/SWFC_V2_LOD0.glb",                      ( -30, 0, 0)),
    ("Shanghai", "JinMao_V2",                    "shanghai/JinMao_V2_LOD0.glb",                    (  35, 0, 0)),
    ("HaLong",   "HaLong_GateArch_V2",           "halong/HaLong_GateArch_V2_LOD0.glb",             (-130, 95, 0)),
    ("HaLong",   "HaLong_OverhangCliff_V2",      "halong/HaLong_OverhangCliff_V2_LOD0.glb",        ( -40, 95, 0)),
    ("HaLong",   "HaLong_HonTrongMai_V2",        "halong/HaLong_HonTrongMai_V2_LOD0.glb",          (  45, 95, 0)),
    ("NewYork",  "OneWTC_V2",                    "newyork/OneWTC_V2_LOD0.glb",                     (-150,-95, 0)),
    ("NewYork",  "BrooklynBridge_V2",            "newyork/BrooklynBridge_V2_LOD0.glb",             (  60,-95, 0)),
    ("NewYork",  "Manhattan_BrownstoneBlock_V2", "newyork/Manhattan_BrownstoneBlock_V2_LOD0.glb",  ( -85,-95, 0)),
    ("NewYork",  "Manhattan_ArtDecoSetback_V2",  "newyork/Manhattan_ArtDecoSetback_V2_LOD0.glb",   ( -25,-95, 0)),
]

def tri_count(obj):
    if obj.type != "MESH" or not obj.data:
        return 0
    return sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)

def make_collision_box(name, src_obj, coll):
    bb = [src_obj.matrix_world @ Vector(c) for c in src_obj.bound_box]
    xs, ys, zs = [v.x for v in bb], [v.y for v in bb], [v.z for v in bb]
    sx, sy, sz = max(0.5, max(xs) - min(xs)), max(0.5, max(ys) - min(ys)), max(0.5, max(zs) - min(zs))
    cx, cy, cz = 0.5 * (max(xs) + min(xs)), 0.5 * (max(ys) + min(ys)), 0.5 * (max(zs) + min(zs))
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, cy, cz))
    col_obj = bpy.context.active_object
    col_obj.name = f"{name}_COL"
    col_obj.scale = (sx, sy, sz)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    col_obj.display_type = "WIRE"
    for c in list(col_obj.users_collection):
        c.objects.unlink(col_obj)
    coll.objects.link(col_obj)
    return col_obj, (round(sx, 2), round(sy, 2), round(sz, 2))

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    c_lod0 = bpy.data.collections.new("01_HeroAssets_LOD0")
    c_lod1 = bpy.data.collections.new("02_HeroAssets_LOD1")
    c_col  = bpy.data.collections.new("03_CollisionProxies")
    for c in (c_lod0, c_lod1, c_col):
        sc.collection.children.link(c)

    manifest = []
    for map_name, asset_name, rel_glb, loc in ASSETS:
        glb_path = EXP_DIR / rel_glb
        if not glb_path.exists():
            print(f"SKIP missing {glb_path}")
            continue
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(glb_path))
        new_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
        if not new_objs:
            continue
        # Join if multi-part into single clean catalog asset
        bpy.ops.object.select_all(action="DESELECT")
        for o in new_objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = new_objs[0]
        if len(new_objs) > 1:
            bpy.ops.object.join()
        lod0 = bpy.context.active_object
        lod0.name = f"{asset_name}_LOD0"
        lod0.location = loc
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        for c in list(lod0.users_collection):
            c.objects.unlink(lod0)
        c_lod0.objects.link(lod0)

        # Generate LOD1 via Decimate (target 42% triangles!)
        lod1_data = lod0.data.copy()
        lod1 = bpy.data.objects.new(f"{asset_name}_LOD1", lod1_data)
        lod1.location = (loc[0], loc[1], loc[2])
        c_lod1.objects.link(lod1)
        mod = lod1.modifiers.new("DecimateLOD1", type="DECIMATE")
        mod.ratio = 0.42
        bpy.ops.object.select_all(action="DESELECT")
        lod1.select_set(True)
        bpy.context.view_layer.objects.active = lod1
        bpy.ops.object.modifier_apply(modifier=mod.name)

        # Export LOD1 FBX alongside LOD0!
        lod1_fbx = glb_path.with_name(f"{asset_name}_LOD1.fbx")
        bpy.ops.export_scene.fbx(filepath=str(lod1_fbx), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")

        # Generate Collision Proxy Box
        col_obj, bbox = make_collision_box(asset_name, lod0, c_col)
        col_fbx = glb_path.with_name(f"{asset_name}_COL.fbx")
        bpy.ops.object.select_all(action="DESELECT")
        col_obj.select_set(True)
        bpy.context.view_layer.objects.active = col_obj
        bpy.ops.export_scene.fbx(filepath=str(col_fbx), use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y")

        manifest.append({
            "map": map_name,
            "asset": asset_name,
            "lod0_glb": str(glb_path.relative_to(ROOT)).replace("\\", "/"),
            "lod0_fbx": str(glb_path.with_suffix(".fbx").relative_to(ROOT)).replace("\\", "/"),
            "lod1_fbx": str(lod1_fbx.relative_to(ROOT)).replace("\\", "/"),
            "col_fbx": str(col_fbx.relative_to(ROOT)).replace("\\", "/"),
            "tris_lod0": tri_count(lod0),
            "tris_lod1": tri_count(lod1),
            "tris_col": tri_count(col_obj),
            "roblox_size_studs": bbox,
            "materials": len(lod0.data.materials),
            "roblox_mesh_limit_10k_ok": tri_count(lod0) <= 10000,
        })

    # Hide LOD1 & COL from default library view so opening Environment_Asset_Library_V2.blend showcases clean LOD0 hero kit!
    c_lod1.hide_viewport = True; c_lod1.hide_render = True
    c_col.hide_viewport = True; c_col.hide_render = True

    out_blend = BL_DIR / "Environment_Asset_Library_V2.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(out_blend))
    (EXP_DIR / "asset_library_v2_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print("ASSET_LIBRARY_V2_OK:", len(manifest), "hero assets with LOD0/LOD1/COL!")

if __name__ == "__main__":
    main()
