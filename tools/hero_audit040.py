"""Measures a hero mech file without changing it.

blender -b --factory-startup -P tools/hero_audit040.py -- <file.blend|.glb|.fbx> [out.json]

Units are metres in Blender (the mech faces -Y, Z up). Every number comes from the evaluated mesh, not from bone
heads. A foot is "planted" while its lowest corner is within 6 cm of the ground. Slip follows the very corners that
touch the ground in two frames in a row, so rolling from heel to toe does not count as sliding.
"""
import bpy, json, math, sys
from pathlib import Path
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
src = Path(args[0]).resolve()
out = Path(args[1]) if len(args) > 1 else None
kind = src.suffix.lower()
if kind == ".blend":
    bpy.ops.wm.open_mainfile(filepath=str(src))
else:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if kind == ".glb":
        bpy.ops.import_scene.gltf(filepath=str(src))
    else:
        bpy.ops.import_scene.fbx(filepath=str(src))
scene = bpy.context.scene
report = {"file": src.name, "blender": bpy.app.version_string}


def fcurves(action):
    found = []
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                found.extend(bag.fcurves)
    return found


rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
meshes = sorted((o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("TS01_")), key=lambda o: o.name)
report["objects"] = {k: sum(o.type == k for o in bpy.data.objects) for k in {o.type for o in bpy.data.objects}}
report["empties"] = sorted(o.name for o in bpy.data.objects if o.type == "EMPTY")
report["other_meshes"] = sorted(o.name for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("TS01_"))

# 1. Meshes -----------------------------------------------------------------------------------------------------------
parts, totals = {}, dict(triangles=0, open_edges=0, thin_faces=0, inward_shells=0, loose=0, no_uv=0, multi_material=0,
                         bad_scale=0, off_pivot=0, not_on_bone=0, needs_split=0)
if rig:
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
for o in meshes:
    m = o.data
    m.calc_loop_triangles()
    co = np.empty(len(m.vertices) * 3)
    m.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    # Weld by position: importers split vertices at hard edges, which would read as open edges.
    key = {}
    weld = [key.setdefault(tuple(np.round(c, 4)), len(key)) for c in co]
    edges, parent = {}, list(range(len(key)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for p in m.polygons:
        ring = [weld[v] for v in p.vertices]
        for a, b in zip(ring, ring[1:] + ring[:1]):
            if a != b:
                edges[(min(a, b), max(a, b))] = edges.get((min(a, b), max(a, b)), 0) + 1
                parent[root(a)] = root(b)
    volume, thin = {}, 0
    for t in m.loop_triangles:
        a, b, c = (Vector(co[i]) for i in t.vertices)
        shell = root(weld[t.vertices[0]])
        volume[shell] = volume.get(shell, 0) + a.dot(b.cross(c)) / 6
        thin += (b - a).cross(c - a).length / 2 < 1e-7
    used = {weld[v] for p in m.polygons for v in p.vertices}
    bone = o.parent_bone if o.parent_type == "BONE" else ""
    if not bone and rig and o.vertex_groups and any(mod.type == "ARMATURE" for mod in o.modifiers):
        bone = "skin:" + ",".join(g.name for g in o.vertex_groups)[:40]
    gap = None
    if rig and bone in rig.data.bones:
        gap = (o.matrix_world.translation - rig.matrix_world @ rig.data.bones[bone].head_local).length
    slots = [s.material.name for s in o.material_slots if s.material]
    faces = [0] * max(1, len(slots))
    for p in m.polygons:
        faces[min(p.material_index, len(faces) - 1)] += 1
    size = [round(v, 3) for v in o.dimensions]
    row = {
        "bone": bone, "triangles": len(m.loop_triangles), "size_m": size, "materials": [n for n, c in zip(slots, faces) if c],
        "open_edges": sum(c == 1 for c in edges.values()), "thin_faces": int(thin), "shells": len(volume),
        "inward_shells": sum(v < 0 for v in volume.values()), "loose": len(key) - len(used), "uv": len(m.uv_layers),
        "scale_ok": all(abs(s - 1) < 1e-3 for s in o.matrix_world.to_scale()), "pivot_gap_m": None if gap is None else round(gap, 4),
    }
    parts[o.name] = row
    totals["triangles"] += row["triangles"]
    for k, v in (("open_edges", row["open_edges"]), ("thin_faces", row["thin_faces"]), ("inward_shells", row["inward_shells"]),
                 ("loose", row["loose"]), ("no_uv", not row["uv"]), ("multi_material", len(row["materials"]) > 1),
                 ("bad_scale", not row["scale_ok"]), ("off_pivot", gap is None or gap > 0.005), ("not_on_bone", not bone)):
        totals[k] += int(v)
    totals["needs_split"] += len(row["materials"])
report["mesh_totals"] = dict(parts=len(meshes), **totals)
report["parts"] = parts

# 2. Materials and textures -------------------------------------------------------------------------------------------
mats = {}
for mat in {s.material for o in meshes for s in o.material_slots if s.material}:
    images, links = [], {}
    for n in (mat.node_tree.nodes if mat.node_tree else []):
        if n.type == "TEX_IMAGE" and n.image:
            images.append(n.image.name)
        if n.type == "BSDF_PRINCIPLED":
            links = {i.name: (i.is_linked if i.is_linked else (list(np.round(i.default_value[:], 3)) if hasattr(i.default_value, "__len__")
                     else round(i.default_value, 3))) for i in n.inputs if i.name in ("Base Color", "Metallic", "Roughness", "Normal", "Emission Strength", "Alpha", "Transmission Weight")}
    mats[mat.name] = {"images": sorted(set(images)), "inputs": links}
report["materials"] = mats
tex = {}
for im in bpy.data.images:
    if im.type != "IMAGE" or not im.size[0]:
        tex[im.name] = {"missing": True, "path": im.filepath}
        continue
    px = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    row = {"size": list(im.size), "space": im.colorspace_settings.name, "packed": bool(im.packed_file), "path": im.filepath,
           "mean": [round(float(v), 3) for v in px[:, :3].mean(0)], "spread": [round(float(v), 3) for v in px[:, :3].std(0)]}
    if "normal" in im.name:
        n = px[:, :3] * 2 - 1
        length = np.linalg.norm(n, axis=1)
        row["normal_length"] = [round(float(length.min()), 3), round(float(length.max()), 3)]
        row["points_out"] = round(float((n[:, 2] > 0).mean()), 4)
    tex[im.name] = row
report["textures"] = tex

# 3. Actions ----------------------------------------------------------------------------------------------------------
if rig:
    rig.data.pose_position = "POSE"
    pose = rig.pose.bones
    local = {}
    for o in meshes:
        co = np.empty(len(o.data.vertices) * 3)
        o.data.vertices.foreach_get("co", co)
        o.data.calc_loop_triangles()
        local[o.name] = (np.c_[co.reshape(-1, 3), np.ones(len(o.data.vertices))], [tuple(t.vertices) for t in o.data.loop_triangles])
    skinned = any(mod.type == "ARMATURE" for o in meshes for mod in o.modifiers)

    def world(o):
        if skinned:
            e = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
            co = np.empty(len(e.data.vertices) * 3)
            e.data.vertices.foreach_get("co", co)
            return np.c_[co.reshape(-1, 3), np.ones(len(co) // 3)] @ np.array(e.matrix_world).T[:, :3]
        return local[o.name][0] @ np.array(o.matrix_world).T[:, :3]

    by = {o.name: o for o in meshes}

    def one(name):
        return next((o for n, o in by.items() if n == name), None)

    feet = {s: [o for n, o in by.items() if n in (f"TS01_Foot_{s}", f"TS01_Toe_{s}")] for s in "LR"}
    # Pairs that never share a joint, so any overlap is one part cutting through another.
    pairs = [("Thigh_L", "Thigh_R"), ("Shin_L", "Shin_R"), ("Foot_L", "Foot_R"), ("Toe_L", "Toe_R"), ("Foot_L", "Shin_R"), ("Foot_R", "Shin_L"),
             ("Shin_L", "Thigh_R"), ("Shin_R", "Thigh_L")]
    for s in "LR":
        pairs += [(f"Forearm_{s}", p) for p in ("Torso", "Spine", "Pelvis", "Thigh_L", "Thigh_R", "Shoulder_" + s)]
        pairs += [(f"Hand_{s}", p) for p in ("Torso", "Spine", "Pelvis", "Thigh_L", "Thigh_R", "Shin_" + s, "Head")]
        pairs += [(f"UpperArm_{s}", p) for p in ("Torso", "Spine")]
        pairs += [(f"Shin_{s}", "Pelvis"), (f"Thigh_{s}", "Spine")]
    pairs = [(f"TS01_{a}", f"TS01_{b}") for a, b in pairs if one(f"TS01_{a}") and one(f"TS01_{b}")]

    def pitch(name):
        b = pose.get(name)
        v = (rig.matrix_world @ b.tail) - (rig.matrix_world @ b.head)
        return math.degrees(math.atan2(-v.y, -v.z))

    acts = {}
    rig.animation_data_create()
    for tr in rig.animation_data.nla_tracks:
        tr.mute = True
    for act in sorted(bpy.data.actions, key=lambda a: a.name):
        curves = fcurves(act)
        if not curves:
            continue
        rig.animation_data.action = act
        if act.slots and rig.animation_data.action_slot is None:
            rig.animation_data.action_slot = act.slots[0]
        first, last = (int(round(v)) for v in act.frame_range)
        rows, clip = [], {}
        for f in range(first, last + 1):
            scene.frame_set(f)
            row = {"f": f, "pelvis": rig.matrix_world @ pose["Pelvis"].head}
            for s in "LR":
                co = np.concatenate([world(o) for o in feet[s]]) if feet[s] else np.zeros((1, 3))
                row["low" + s] = float(co[:, 2].min())
                row["sole" + s] = co
                row["ankle" + s] = rig.matrix_world @ pose[f"Foot_{s}"].head
                row["leg" + s], row["arm" + s] = pitch(f"Thigh_{s}"), pitch(f"UpperArm_{s}")
                for p in ("KneePis", "AnklePis", "ElbowPis"):
                    part, t = one(f"TS01_{p}_{s}"), pose.get(f"{p}Tgt_{s}")
                    if part and t:
                        co, base = world(part), rig.matrix_world @ pose[f"{p}_{s}"].head
                        far = np.linalg.norm(co - np.array(base), axis=1)
                        end = Vector(co[far > far.max() - 0.02].mean(0))
                        aim = rig.matrix_world @ t.head
                        row[p + s] = ((end - aim).length, (aim - base).length)
                for p in ("Knee", "Ankle", "Elbow"):  # sleeve and rod, both rigid
                    sleeve, rod = one(f"TS01_{p}Sleeve_{s}"), one(f"TS01_{p}Rod_{s}")
                    if sleeve and rod:
                        up, low = (np.array(rig.matrix_world @ pose[f"{p}{k}_{s}"].head) for k in ("Sleeve", "Rod"))
                        long = np.linalg.norm(low - up)
                        chain = [o for o in (sleeve, one(f"TS01_{p}Mid_{s}"), rod) if o]
                        along = [(world(o) - up) @ (low - up) / long for o in chain]
                        axes = [(rig.matrix_world @ pose[f"{p}{k}_{s}"].matrix).to_3x3().col[1].normalized() for k in ("Sleeve", "Rod")]
                        tilt = math.degrees(math.acos(min(1, abs(axes[0].dot(axes[1])))))
                        # joined by, sticking out at the top by, length, tilt between the two
                        row["Pair" + p + s] = (float(min(a.max() - b.min() for a, b in zip(along, along[1:]))),
                                               float(along[0].min() - min(a.min() for a in along[1:])), float(long), tilt)
            if (f - first) % 3 == 0:
                trees = {}
                for a, b in pairs:
                    for n in (a, b):
                        if n not in trees:
                            trees[n] = BVHTree.FromPolygons([Vector(c) for c in world(by[n])], local[n][1])
                    n = len(trees[a].overlap(trees[b]))
                    if n:
                        clip.setdefault(f"{a[5:]} x {b[5:]}", []).append(f)
            rows.append(row)
        r = {"frames": [first, last], "curves": len(curves), "interpolation": sorted({k.interpolation for c in curves for k in c.keyframe_points}),
             "scaled_bones": sorted({c.data_path.split('"')[1] for c in curves if c.data_path.endswith("scale") and
                                     any(abs(k.co.y - 1) > 1e-3 for k in c.keyframe_points)})}
        z = [q["pelvis"].z for q in rows]
        r["pelvis_height_m"] = [round(min(z), 3), round(max(z), 3)]
        r["pelvis_forward_m"] = [round(min(-q["pelvis"].y for q in rows), 3), round(max(-q["pelvis"].y for q in rows), 3)]
        for s in "LR":
            low = [q["low" + s] for q in rows]
            r[f"sole_{s}_m"] = {"lowest": round(min(low), 3), "highest": round(max(low), 3), "at_lowest_frame": rows[int(np.argmin(low))]["f"]}
        r["both_feet_off_ground_frames"] = sum(min(q["lowL"], q["lowR"]) > 0.06 for q in rows)
        r["under_ground_frames"] = sum(min(q["lowL"], q["lowR"]) < -0.02 for q in rows)
        # In place clips leave the forward speed open: use the one that suits the planted feet best, then see what is left.
        steps = []
        for a, b in zip(rows, rows[1:]):
            for s in "LR":
                p, q = a["sole" + s], b["sole" + s]
                touch = (p[:, 2] < min(0.06, a["low" + s] + 0.03)) & (q[:, 2] < min(0.06, b["low" + s] + 0.03))
                if touch.any():
                    steps.append((a["f"], s, (q[touch] - p[touch]).mean(0)[:2]))
        if steps:
            d = np.array([v for _, _, v in steps])
            walking = "Walk" in act.name
            way = float(np.hypot(*(np.array(rows[-1]["pelvis"][:2]) - np.array(rows[0]["pelvis"][:2]))))
            in_place = walking and way < 2  # otherwise the clip itself carries the mech forward
            speed = float(np.median(d[:, 1])) if in_place else 0.0
            left = np.hypot(d[:, 0], d[:, 1] - speed)
            fps = scene.render.fps
            r["planted"] = {"frame_pairs": len(steps), "ground_speed_m_s": round(speed * fps, 2), "slip_m_total": round(float(left.sum()), 3),
                            "slip_share": round(float(left.sum() / (max(1e-6, abs(speed) * len(left)) if in_place else way)), 3) if walking else None,
                            "slip_worst_m_per_frame": round(float(left.max()), 3)}
        a, b = rows[0], rows[-1]
        r["loop_gap_m"] = round(max((a[k] - b[k]).length for k in ("pelvis", "ankleL", "ankleR")), 4)
        for s, o in (("L", "R"), ("R", "L")):
            arm, leg = np.array([q["arm" + s] for q in rows]), np.array([q["leg" + s] for q in rows])
            if arm.std() > 0.5 and leg.std() > 0.5:
                r[f"arm_vs_own_leg_{s}"] = round(float(np.corrcoef(arm, leg)[0, 1]), 2)
        r["arm_swing_deg"] = {s: [round(min(q["arm" + s] for q in rows), 1), round(max(q["arm" + s] for q in rows), 1)] for s in "LR"}
        pis = {}
        for k in [k for k in rows[0] if "Pis" in k]:
            span = [q[k][1] for q in rows]
            pis[k] = {"end_gap_m": round(max(q[k][0] for q in rows), 4), "length_m": [round(min(span), 3), round(max(span), 3)]}
        for k in [k for k in rows[0] if k.startswith("Pair")]:
            pis[k[4:]] = {"joined_at_least_m": round(min(q[k][0] for q in rows), 3), "sticks_out_at_most_m": round(max(q[k][1] for q in rows), 3),
                          "length_m": [round(min(q[k][2] for q in rows), 3), round(max(q[k][2] for q in rows), 3)], "tilt_deg": round(max(q[k][3] for q in rows), 2)}
        r["pistons"] = pis
        r["parts_through_each_other"] = {k: len(v) for k, v in sorted(clip.items(), key=lambda i: -len(i[1]))}
        r["frames_tested_for_overlap"] = len(range(first, last + 1, 3))
        acts[act.name] = r
    report["actions"] = acts

print("AUDIT " + json.dumps({k: report[k] for k in ("file", "objects", "empties", "mesh_totals")}))
for n, a in report.get("actions", {}).items():
    print("AUDIT", n, json.dumps({k: v for k, v in a.items() if k != "pistons"}))
    p = a["pistons"]
    if p and "tilt_deg" in next(iter(p.values())):
        print("AUDIT   pistons joined by", min(v["joined_at_least_m"] for v in p.values()), "stick out", max(v["sticks_out_at_most_m"] for v in p.values()),
              "tilt", max(v["tilt_deg"] for v in p.values()))
    elif p:
        print("AUDIT   piston gap", max(v["end_gap_m"] for v in p.values()), "change of length", max(round(v["length_m"][1] / v["length_m"][0], 2) for v in p.values()))
if out:
    out.write_text(json.dumps(report, indent=1, ensure_ascii=False), encoding="utf-8")
