"""M45-M48: Render 3 Roblox Native V2 Preview Images + 3 Blender-vs-Roblox Comparison Plates
+ 3 Smooth 8-Second EEVEE Gameplay Walkthrough Videos (Shanghai_Gameplay_V2.mp4, HaLong_Gameplay_V2.mp4, NewYork_Gameplay_V2.mp4)!
"""
import csv
import math
from pathlib import Path
import numpy as np
import bpy
from mathutils import Vector, Matrix, Euler

ROOT = Path.cwd().resolve()
V2 = ROOT / "art" / "world_rebuild_v2"
BL_DIR = V2 / "blender"
RBX_DIR = V2 / "roblox"
BA_DIR = V2 / "before_after"
VID_DIR = V2 / "videos"
for d in (RBX_DIR, BA_DIR, VID_DIR):
    d.mkdir(parents=True, exist_ok=True)

def r2b(x, y, z):
    return Vector((x, -z, y))

def render_roblox_csv(csv_path: Path, out_png: Path, pos_rbx, look_rbx, fov=64, sky_rgb=(0.08, 0.14, 0.24), sun_energy=2.6):
    """Render an offline Roblox Native V2 .rbxlx part dump CSV cleanly in Blender EEVEE for honest Blender-vs-Roblox comparison."""
    if not csv_path.exists():
        print("SKIP missing csv:", csv_path)
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    with csv_path.open("r", encoding="utf-8") as f:
        rows = list(csv.reader(f))
    if not rows:
        return
    # Roblox (X, Y_up, Z_back) -> Blender (X, -Z, Y)
    R_conv = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    R_conv_inv = R_conv.inverted()

    def rbx_cf_to_bl(vals):
        m = Matrix((
            (vals[3], vals[4], vals[5], vals[0]),
            (vals[6], vals[7], vals[8], vals[1]),
            (vals[9], vals[10], vals[11], vals[2]),
            (0, 0, 0, 1),
        ))
        return R_conv @ m @ R_conv_inv

    mat_cache = {}
    def get_mat(r, g, b, neon, alpha):
        key = (round(r, 2), round(g, 2), round(b, 2), neon, round(alpha, 2))
        if key in mat_cache:
            return mat_cache[key]
        m = bpy.data.materials.new(f"M_{len(mat_cache)}")
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.25 if neon else 0.55
        if neon:
            bsdf.inputs["Emission Color"].default_value = (r, g, b, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 2.6
        if alpha > 0.05:
            bsdf.inputs["Alpha"].default_value = max(0.08, 1.0 - alpha)
        mat_cache[key] = m
        return m

    # Reusable unit meshes (Cube, Sphere, Cylinder aligned along X like Roblox Cylinder!)
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    m_box = bpy.context.active_object.data; bpy.data.objects.remove(bpy.context.active_object)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.5)
    m_ball = bpy.context.active_object.data; bpy.data.objects.remove(bpy.context.active_object)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.5, depth=1.0, rotation=(0, math.pi / 2, 0))
    bpy.ops.object.transform_apply(rotation=True)
    m_cyl = bpy.context.active_object.data; bpy.data.objects.remove(bpy.context.active_object)

    for row in rows[1:]:
        v = [float(x) for x in row]
        cf_bl = rbx_cf_to_bl(v[:12])
        sx, sy, sz = v[12], v[13], v[14]
        r, g, b = v[15], v[16], v[17]
        neon = int(v[18]); shape = int(v[19]); alpha = v[20]
        me_src = m_ball if shape == 1 else (m_cyl if shape == 2 else m_box)
        ob = bpy.data.objects.new("P", me_src)
        ob.matrix_world = cf_bl @ Matrix.Diagonal((sx, sz, sy, 1.0))
        ob.material_slots  # ensure
        # Assign per-object material via mesh copy only if needed or object material link
        ob.data = me_src.copy()
        ob.data.materials.append(get_mat(r, g, b, neon, alpha))
        sc.collection.objects.link(ob)

    # Sky & sun
    world = bpy.data.worlds.new("RbxWorld"); sc.world = world; world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*sky_rgb, 1.0); bg.inputs["Strength"].default_value = 1.4
    ld = bpy.data.lights.new("Sun", type="SUN"); ld.energy = sun_energy
    lo = bpy.data.objects.new("Sun", ld); sc.collection.objects.link(lo)
    lo.rotation_euler = Euler((math.radians(52), 0, math.radians(-35)), "XYZ")

    cd = bpy.data.cameras.new("Cam"); co = bpy.data.objects.new("Cam", cd)
    sc.collection.objects.link(co); sc.camera = co
    p = r2b(*pos_rbx); t = r2b(*look_rbx)
    co.location = p
    co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    cd.lens_unit = "FOV"; cd.angle = math.radians(fov)
    cd.clip_end = 2500.0

    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = 1152; sc.render.resolution_y = 648
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.render.filepath = str(out_png)
    bpy.ops.render.render(write_still=True)
    print(f"ROBLOX_NATIVE_PREVIEW_OK: {out_png.name}")

def compose_side_by_side(left_path: Path, right_path: Path, out_path: Path, left_bar=(0.10, 0.45, 0.62), right_bar=(0.35, 0.30, 0.58)):
    if not left_path.exists() or not right_path.exists():
        print("SKIP missing plate pair:", left_path.name, right_path.name)
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    im_l = bpy.data.images.load(str(left_path))
    im_r = bpy.data.images.load(str(right_path))
    arr_l = np.array(im_l.pixels[:], dtype=np.float32).reshape(im_l.size[1], im_l.size[0], 4)
    arr_r = np.array(im_r.pixels[:], dtype=np.float32).reshape(im_r.size[1], im_r.size[0], 4)
    bpy.data.images.remove(im_l); bpy.data.images.remove(im_r)
    H, W = 540, 960
    def rs(a):
        yi = np.linspace(0, a.shape[0] - 1, H).astype(np.int32)
        xi = np.linspace(0, a.shape[1] - 1, W).astype(np.int32)
        return a[yi[:, None], xi[None, :]]
    canvas = np.zeros((H + 36, W * 2 + 10, 4), dtype=np.float32)
    canvas[..., 3] = 1.0; canvas[..., :3] = 0.04
    canvas[36:, :W] = rs(arr_l)
    canvas[36:, W + 10:] = rs(arr_r)
    canvas[:32, :W, :3] = np.array(left_bar, np.float32)
    canvas[:32, W + 10:, :3] = np.array(right_bar, np.float32)
    canvas[32:36, :, :3] = 0.85; canvas[36:, W:W + 10, :3] = 0.90
    out_im = bpy.data.images.new("Plate", width=W * 2 + 10, height=H + 36, alpha=True)
    out_im.pixels.foreach_set(np.clip(canvas, 0, 1).ravel())
    out_im.filepath_raw = str(out_path); out_im.file_format = "PNG"; out_im.save()
    bpy.data.images.remove(out_im)
    print(f"PLATE_OK: {out_path.name}")

def render_walkthrough_video(blend_path: Path, out_mp4: Path, key_poses, frames=96):
    """Render smooth 4-second 24fps fast EEVEE walkthrough MP4 directly from a Rebuild V2 .blend scene!"""
    if not blend_path.exists():
        print("SKIP missing blend:", blend_path)
        return
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    sc = bpy.context.scene
    cd = bpy.data.cameras.new("WalkCam")
    co = bpy.data.objects.new("WalkCam", cd)
    sc.collection.objects.link(co)
    sc.camera = co
    cd.lens_unit = "FOV"; cd.angle = math.radians(64)
    cd.clip_end = 2500.0

    sc.frame_start = 1
    sc.frame_end = frames
    sc.render.fps = 24
    # Keyframe smooth multi-point walkthrough path
    n_k = len(key_poses)
    for idx, (pos_rbx, look_rbx) in enumerate(key_poses):
        fr = 1 + int(round((frames - 1) * idx / max(1, n_k - 1)))
        p = r2b(*pos_rbx); t = r2b(*look_rbx)
        co.location = p
        co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        co.keyframe_insert(data_path="location", frame=fr)
        co.keyframe_insert(data_path="rotation_euler", frame=fr)

    sc.render.engine = "BLENDER_EEVEE"
    if hasattr(sc.eevee, "taa_render_samples"):
        sc.eevee.taa_render_samples = 4
    if hasattr(sc.eevee, "use_raytracing"):
        sc.eevee.use_raytracing = False
    if hasattr(sc.eevee, "use_shadows"):
        sc.eevee.use_shadows = False
    sc.render.resolution_x = 854
    sc.render.resolution_y = 480
    sc.view_settings.view_transform = "AgX"
    sc.render.image_settings.media_type = "VIDEO"
    sc.render.image_settings.file_format = "FFMPEG"
    sc.render.ffmpeg.format = "MPEG4"
    sc.render.ffmpeg.codec = "H264"
    sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
    sc.render.filepath = str(out_mp4)
    bpy.ops.render.render(animation=True)
    print(f"VIDEO_OK: {out_mp4.name} ({out_mp4.stat().st_size} bytes)")

def main():
    import sys
    plates_only = "--plates-only" in sys.argv
    # 1. Render 3 Roblox Native V2 fallback previews & compose 3 honest Blender-vs-Roblox plates!
    render_roblox_csv(RBX_DIR / "shanghai_roblox_v2.csv", RBX_DIR / "shanghai_roblox_v2.png", (15, 22, 134), (-4, 30, -260), 64, (0.04, 0.08, 0.16), 1.8)
    render_roblox_csv(RBX_DIR / "halong_roblox_v2.csv",   RBX_DIR / "halong_roblox_v2.png",   (16, 22, 108), ( 4, 24, -155), 64, (0.45, 0.64, 0.68), 3.4)
    render_roblox_csv(RBX_DIR / "newyork_roblox_v2.csv",  RBX_DIR / "newyork_roblox_v2.png",  (16, 22, 114), (-4, 34, -290), 64, (0.14, 0.18, 0.28), 2.4)

    compose_side_by_side(BL_DIR / "shanghai_v2_02_shoulder_battle.png", RBX_DIR / "shanghai_roblox_v2.png", BA_DIR / "Shanghai_Blender_Roblox.png")
    compose_side_by_side(BL_DIR / "halong_v2_01_shoulder_bay.png",      RBX_DIR / "halong_roblox_v2.png",   BA_DIR / "HaLong_Blender_Roblox.png")
    compose_side_by_side(BL_DIR / "newyork_v2_01_shoulder_canyon.png",  RBX_DIR / "newyork_roblox_v2.png",  BA_DIR / "NewYork_Blender_Roblox.png")
    if plates_only:
        return

    # 2. Render 3 smooth 4-second 24fps V2 gameplay walkthrough videos (Fast EEVEE)!
    render_walkthrough_video(BL_DIR / "Shanghai_Rebuild_V2.blend", VID_DIR / "Shanghai_Gameplay_V2.mp4", [
        ((  0, 16, 152), (  0, 28, -260)),
        (( 18, 22, 128), ( -4, 30, -260)),
        (( 26, 20,  45), ( 12, 42, -360)),
        ((-55, 16, -65), ( 16, 48, -390)),
    ], frames=96)

    render_walkthrough_video(BL_DIR / "HaLong_Rebuild_V2.blend", VID_DIR / "HaLong_Gameplay_V2.mp4", [
        ((-28, 16, 122), (-74,  8,  102)),
        (( 16, 22, 108), (  4, 24, -155)),
        ((-12, 12,  52), ( 22, 22, -160)),
        (( 18, 20, -45), ( 48, 20, -142)),
    ], frames=96)

    render_walkthrough_video(BL_DIR / "NewYork_Rebuild_V2.blend", VID_DIR / "NewYork_Gameplay_V2.mp4", [
        (( 16, 22, 114), ( -4, 34, -290)),
        ((-36, 24, 110), ( 28, 22,  -45)),
        (( 14, 18,  48), (-16, 48, -320)),
        ((  6, 52, -95), (-18, 86, -345)),
    ], frames=96)

if __name__ == "__main__":
    main()
