"""Reads how the author's own controls move the plates of a mech's arms, so the game can move them the same way.

blender -b -Y assets_local/work/Gipsy.blend -P tools/mech_caster050.py -- <out.json> [picture folder]
Each part gets, for steps 0..1 of the plasma arm and of the sword: how its pivot moves and how it turns, seen from the part that carries it, in the game's axes.
"""
import bpy, json, math, sys
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index("--") + 1:]
rig = bpy.data.objects["Gipsy_Danger_rig"]
if rig.animation_data:
    rig.animation_data.action = None
for pb in rig.pose.bones:
    if pb.name not in ("weapons.L", "weapons.R"):
        pb.matrix_basis = Matrix()
AX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))).to_4x4()
PARTS = {f"DEF-hand_panel.{n:02d}.L": "DEF-hand.L" for n in range(1, 9)} | {f"DEF-arm_panel.{n}.L": "DEF-forearm.L" for n in (1, 2, 3)}
PARTS |= {k: "DEF-forearm.L" for k in ("DEF-plasma_barrel.L", "DEF-engine.1.L", "DEF-engine.2.L", "DEF-sword.L", "DEF-hand.L")} | {"DEF-hand_core.L": "DEF-hand.L"}
PARTS |= {f"DEF-{f}.{n:02d}.L": ("DEF-hand_core.L" if n == 1 else f"DEF-{f}.{n - 1:02d}.L") for f in ("f_index", "f_middle", "f_ring", "f_pinky", "thumb") for n in (1, 2, 3)}
w = rig.pose.bones["weapons.L"]


def at(y):
    w.location = (0, y, 0)
    bpy.context.view_layer.update()
    return {n: rig.matrix_world @ rig.pose.bones[n].matrix for n in set(PARTS) | set(PARTS.values())}


rest = at(0)
out = {}
for name, last, steps in (("caster", -10, 14), ("sword", 30, 14)):
    rows = {n: [] for n in PARTS}
    for i in range(steps + 1):
        now = at(last * i / steps)
        for n, up in PARTS.items():
            up_move = now[up] @ rest[up].inverted()
            D = up_move.inverted() @ now[n] @ rest[n].inverted()
            p = rest[n].translation
            move = AX @ ((D @ p) - p)
            R = AX @ D.to_quaternion().to_matrix().to_4x4() @ AX.inverted()
            q = R.to_quaternion()
            q = -q if q.w < 0 else q
            rows[n].append([round(v, 4) for v in (*move, q.x, q.y, q.z, q.w)])
    out[name] = {n: r for n, r in rows.items() if max(max(abs(x - y) for x, y in zip(v, r[0])) for v in r) > 0.004}
out["pivot"] = {n: [round(v, 3) for v in AX @ rest[n].translation] for n in PARTS}
json.dump(out, open(a[0], "w"))
for k in ("caster", "sword"):
    for n, r in out[k].items():
        e = r[-1]
        half = [round(sum(abs(v) for v in s[:3]) / (sum(abs(v) for v in e[:3]) + 1e-6), 2) for s in r[::2]]
        turn = [round(math.degrees(2 * math.acos(min(1, s[6])))) for s in r[::2]]
        print("PART", k, n, "move", e[:3], "turn", turn, "slide", half)
if len(a) > 1:
    sc = bpy.context.scene
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA"):
            o.hide_render = True
        if o.name.startswith("Plasma energy") or o.name.startswith("WGT"):
            o.hide_render = True
    cam = bpy.data.objects.new("see", bpy.data.cameras.new("see"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 60
    spot = Vector((16, 0, 46))
    cam.location = spot + Vector((30, -34, 8))
    cam.rotation_euler = (spot - cam.location).to_track_quat("-Z", "Y").to_euler()
    for e, r in ((4, (0.9, 0.5, 0.3)), (2, (1.1, -0.4, -1.2))):
        l = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        l.data.energy, l.rotation_euler = e, r
        sc.collection.objects.link(l)
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 6
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 640, 640, 100
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = "JPEG"
    for i, y in enumerate((0, -2.5, -5, -7.5, -10, 8, 15, 30)):
        w.location = (0, y, 0)
        sc.render.filepath = f"{a[1]}/arm_{i}.jpg"
        bpy.ops.render.render(write_still=True)
