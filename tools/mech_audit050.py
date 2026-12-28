"""Counts what one working copy holds. blender -b -Y --factory-startup -P tools/mech_audit050.py -- <name> [out.json]"""
import bpy, json, sys
from collections import Counter, defaultdict
from pathlib import Path
import numpy as np

a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.open_mainfile(filepath=str(Path(__file__).resolve().parents[1] / "assets_local" / "work" / f"{a[0]}.blend"), use_scripts=False)
scene = bpy.context.scene
for o in bpy.data.objects:
    if o.type == "ARMATURE" and o.animation_data:
        o.animation_data.action = None
        for b in o.pose.bones:
            b.matrix_basis.identity()
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
shown, hold, mats, mods, rows, skin = [], Counter(), defaultdict(lambda: [0, 0, 9, -9, 9, -9]), Counter(), [], 0
low, high = np.full(3, 1e9), np.full(3, -1e9)
for o in scene.objects:
    if o.type != "MESH" or o.name.startswith("WGT"):
        continue
    if o.hide_render or not o.visible_get():
        rows.append([o.name, "hidden", len(o.data.polygons)])
        continue
    shown.append(o)
    for m in o.modifiers:
        mods[m.type] += 1
    e = o.evaluated_get(dg)
    me = e.to_mesh()
    me.calc_loop_triangles()
    n = len(me.loop_triangles)
    if n:
        co = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("co", co)
        w = np.array(o.matrix_world)
        co = co.reshape(-1, 3) @ w[:3, :3].T + w[:3, 3]
        low, high = np.minimum(low, co.min(0)), np.maximum(high, co.max(0))
        uv = None
        if me.uv_layers.active:
            uv = np.empty(len(me.loops) * 2, np.float32)
            me.uv_layers.active.uv.foreach_get("vector", uv)
            uv = uv.reshape(-1, 2)
        idx, loops = np.empty(n, np.int32), np.empty(n * 3, np.int32)
        me.loop_triangles.foreach_get("material_index", idx)
        me.loop_triangles.foreach_get("loops", loops)
        for i in np.unique(idx):
            name = o.material_slots[i].material.name if i < len(o.material_slots) and o.material_slots[i].material else "none"
            r = mats[name]
            r[0] += int((idx == i).sum()); r[1] += 1
            if uv is not None:
                u = uv[loops.reshape(-1, 3)[idx == i].ravel()]
                r[2:] = [min(r[2], float(u[:, 0].min())), max(r[3], float(u[:, 0].max())), min(r[4], float(u[:, 1].min())), max(r[5], float(u[:, 1].max()))]
    arm = any(m.type == "ARMATURE" for m in o.modifiers)
    skin += n if arm else 0
    p = o
    while p and p.parent_type != "BONE" and p.parent and p.parent.type != "ARMATURE":
        p = p.parent
    bone = p.parent_bone if p and p.parent_type == "BONE" else ""
    if arm:
        used = Counter()
        names = {g.index: g.name for g in o.vertex_groups}
        for v in o.data.vertices:
            for g in v.groups:
                if g.weight > 0.01:
                    used[names.get(g.group, "?")] += g.weight
        for k, v in used.items():
            hold[k] += v
        bone = "SKIN " + " ".join(k for k, _ in used.most_common(4)) + (f" +{len(used) - 4}" if len(used) > 4 else "")
    c = (np.array(o.bound_box).mean(0) @ np.array(o.matrix_world)[:3, :3].T + np.array(o.matrix_world)[:3, 3]) if n else np.zeros(3)
    rows.append([o.name, bone, n, [round(float(x), 1) for x in c]])
    e.to_mesh_clear()
rigs = {o.name: {"bones": len(o.data.bones), "deform": sum(b.use_deform for b in o.data.bones)} for o in bpy.data.objects if o.type == "ARMATURE"}
out = {
    "name": a[0], "meshes": len(shown), "triangles": sum(r[2] for r in rows if r[1] != "hidden"), "skinned": skin, "rigs": rigs, "low": low.round(2).tolist(), "high": high.round(2).tolist(),
    "modifiers": dict(mods), "materials": {k: [v[0], v[1]] + [round(x, 2) for x in v[2:]] for k, v in mats.items()},
    "images": {i.name: list(i.size) for i in bpy.data.images if i.type == "IMAGE"}, "keys": sum(1 for o in shown if o.data.shape_keys),
    "drivers": sum(len(d.animation_data.drivers) for d in bpy.data.objects if d.animation_data),
    "actions": len(bpy.data.actions), "objects": rows, "skin_bones": {k: round(v) for k, v in hold.most_common()},
    "bones": {o.name: {b.name: [round(x, 2) for x in (o.matrix_world @ b.head_local)] + [b.parent.name if b.parent else ""] for b in o.data.bones if b.use_deform or b.name.startswith("ORG")} for o in bpy.data.objects if o.type == "ARMATURE"},
}
Path(a[1]).write_text(json.dumps(out))
print("AUDIT", {k: v for k, v in out.items() if k not in ("objects", "bones", "skin_bones")})
