"""Machine parts the source model does not have, built from plain shapes in the model's own units and paints. Called by tools/mech_game050.py.

Gipsy: a rack with four launch tubes behind each chest plate, and a hot nozzle in every exhaust can of the elbow engines.
Returns {object name: joint}.
"""
import math
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

SOCKETS = {}  # joint: [[x, y, z, dx, dy, dz, radius], ...] in the game's axes: where fire, shots and steam come out


def socket(joint, at, along, r):
    SOCKETS.setdefault(joint, []).append([round(v, 3) for v in (-at[0], at[2], at[1], -along[0], along[2], along[1], r)])


def frame(at, along, up=Vector((0, 0, 1))):
    z = along.normalized()
    x = up.cross(z)
    x = x.normalized() if x.length > 1e-4 else Vector((1, 0, 0))
    return Matrix.Translation(at) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()


def lathe(bm, at, along, rings, sides=14, mat=0, close=True):
    """rings: (radius, height along the axis). Faces look outward when the heights grow and the radius is the outer skin."""
    M = frame(at, along)
    rows = [[bm.verts.new(M @ Vector((r * math.cos(k * math.tau / sides), r * math.sin(k * math.tau / sides), h))) for k in range(sides)] for r, h in rings]
    for a, b in zip(rows, rows[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k])).material_index = mat
    if close:
        bm.faces.new(rows[-1]).material_index = mat
        bm.faces.new(rows[0][::-1]).material_index = mat


def block(bm, M, size, mat=0, bevel=0.08):
    n = len(bm.verts)
    got = bmesh.ops.create_cube(bm, size=1, matrix=M @ Matrix.Diagonal((*size, 1)))
    faces = {f for v in got["verts"] for f in v.link_faces}
    for f in faces:
        f.material_index = mat
    edges = {e for f in faces for e in f.edges}
    bmesh.ops.bevel(bm, geom=list(edges), offset=bevel, segments=1, affect="EDGES", material=mat)
    return n


def finish(bm, name, mats):
    me = bpy.data.meshes.new(name)
    layer = bm.loops.layers.uv.new("UV")
    for f in bm.faces:  # flat projection along the main axis of each face: the paints are plain metal
        n = f.normal
        i = max(range(3), key=lambda k: abs(n[k]))
        for l in f.loops:
            p = [v for k, v in enumerate(l.vert.co) if k != i]
            l[layer].uv = (0.5 + (p[0] % 7 - 3.5) * 0.1, 0.5 + (p[1] % 7 - 3.5) * 0.1)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def shells(o, dg):
    e = o.evaluated_get(dg)
    me = e.to_mesh()
    p = list(range(len(me.vertices)))

    def root(a):
        while p[a] != a:
            p[a] = p[p[a]]
            a = p[a]
        return a
    for ed in me.edges:
        a, b = root(ed.vertices[0]), root(ed.vertices[1])
        if a != b:
            p[a] = b
    out = {}
    for v in me.vertices:
        out.setdefault(root(v.index), []).append(o.matrix_world @ v.co)
    e.to_mesh_clear()
    return list(out.values())


def gipsy(dg):
    M = bpy.data.materials
    thrust = M.new("Thrust")
    tube = M.new("Tube")  # the mouth of a launch tube: a small lamp ring that shows the state
    made = {}
    for side, tag in ((1, "L"), (-1, "R")):
        flip = lambda v: Vector((v[0] * side, v[1], v[2]))
        # ---- launch rack. The opening behind the chest plate runs from low inside to high outside.
        run, look = flip((5.5, -1.5, 2.2)).normalized(), flip((0.16, -0.95, 0.27)).normalized()
        up = run.cross(look) * -side
        up = up if up.z > 0 else -up
        bm = bmesh.new()
        first = flip((3.7, -1.9, 65.35)) + up * 0.1
        for k in range(4):
            at = first + run * (1.42 * k)
            lathe(bm, at - look * 2.6, look, [(0.56, 0), (0.6, 0.1), (0.6, 2.35), (0.66, 2.4), (0.66, 2.75), (0.6, 2.8), (0.47, 2.8), (0.45, 1.3)], 14, 0, False)
            lathe(bm, at - look * 2.6, look, [(0.44, 0.6), (0.44, 1.7), (0.3, 2.15), (0.08, 2.4)], 12, 2)  # the round inside
            lathe(bm, at + look * 0.12, look, [(0.6, 0.075), (0.5, 0.09)], 14, 3, False)
            socket(f"Rack_{tag}", at + look * 0.3, look, 0.5)
        mid = first + run * (1.42 * 1.5)
        turn = Matrix((run, up, run.cross(up))).transposed().to_4x4()
        for back, thick in ((1.9, 0.35), (0.75, 0.22)):  # two frames that hold the tubes
            block(bm, Matrix.Translation(mid - look * back - up * 0.62) @ turn, (5.7, 0.2, thick), 1, 0.05)
            block(bm, Matrix.Translation(mid - look * back + up * 0.62) @ turn, (5.7, 0.2, thick), 1, 0.05)
        for k in (-1, 1):  # slide rails
            lathe(bm, mid + run * (k * 2.95) - look * 4.4, look, [(0.13, 0), (0.13, 3.6)], 8, 1)
        made[finish(bm, f"Kit_Rack.{tag}", [M["Metal1"], M["Metal"], M["Red"], tube]).name] = f"Rack_{tag}"
        # ---- a nozzle in the end of every exhaust can
        for name, joint, axis in ((f"Engine{tag.lower()}", "EngineA", (0, 2.7, 8.8)), (f"Engine{tag.lower()}.001", "EngineB", (0, 3.1, 10.7))):
            bm = bmesh.new()
            axis = Vector(axis).normalized()
            for s in shells(bpy.data.objects[name], dg):
                P = np.array([v[:] for v in s])
                size = P.max(0) - P.min(0)
                if not (80 <= len(s) <= 112 and P[:, 2].min() > 50) or size.max() > 2.4:
                    continue
                c = P.mean(0)
                _, _, axes = np.linalg.svd(P - c, full_matrices=False)
                n = max((Vector(v) for v in axes), key=lambda v: abs(v.dot(axis)))
                n = n if n.dot(axis) > 0 else -n
                h = float(((P - c) @ np.array(n)).max())
                rim = np.linalg.norm((P - c) - np.outer((P - c) @ np.array(n), np.array(n)), axis=1).max()
                r = float(rim) * 0.62
                top = Vector(c) + n * h
                socket(f"{joint}_{tag}", top, n, r)
                lathe(bm, top, n, [(r * 1.25, -0.25), (r * 1.3, 0.12), (r * 1.05, 0.16), (r * 0.8, -0.1)], 12, 0, False)
                lathe(bm, top, n, [(r * 0.9, -0.09), (r * 0.45, -0.02)], 12, 1)
            made[finish(bm, f"Kit_{joint}.{tag}", [M["Metal"], thrust]).name] = f"{joint}_{tag}"
        barrel = np.array([v[:] for s in shells(bpy.data.objects[f"Plasma barrel.{tag}"], dg) for v in s])
        rig = bpy.data.objects["Gipsy_Danger_rig"]
        a, b = (rig.matrix_world @ rig.pose.bones[f"DEF-{n}.{tag}"].head for n in ("forearm", "hand"))
        d = (b - a).normalized()
        far = barrel @ np.array(d)
        tip = barrel[far > far.max() - 0.3]
        socket(f"Caster_{tag}", tip.mean(0), d, float(np.linalg.norm(tip - tip.mean(0), axis=1).mean()))
    return made
