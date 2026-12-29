"""Blender half of the pilot: field -> skin -> fewer triangles -> unwrapped.  blender -b --factory-startup -P tools/pilot_mesh060.py -- <grid.npz> <folder> [look]"""
import bpy, sys, time
import numpy as np
import openvdb
from pathlib import Path

a = sys.argv[sys.argv.index("--") + 1:]
out = Path(a[1])
t0 = time.time()
if len(a) > 2 and a[2] == "raw":
    got = np.load(a[0])
    h, N = float(got["h"]), 16
    g = openvdb.FloatGrid(4 * h)
    g.gridClass = openvdb.GridClass.LEVEL_SET
    for i, j, k in got["solid"]:
        for m in ((i, j, k), (-i - 1, j, k)):
            lo = tuple(int(x) * N for x in m)
            g.fill(lo, tuple(x + N - 1 for x in lo), -4 * h, False)
    for (i, j, k), d in zip(got["ids"], got["data"]):
        d = d.reshape(N, N, N)
        g.copyFromArray(np.ascontiguousarray(d), ijk=(int(i) * N, int(j) * N, int(k) * N))
        g.copyFromArray(np.ascontiguousarray(d[::-1]), ijk=(-int(i + 1) * N, int(j) * N, int(k) * N))
    P, Q = g.convertToQuads(isovalue=0)
    P = (P + np.array([.5, 0, 0])) * h
    print("PILOT quads", len(Q), "points", len(P), round(time.time() - t0, 1), "s", flush=True)
    np.savez(out / "raw.npz", P=P.astype(np.float32), Q=Q)
    raise SystemExit
import bmesh, math
m_ = np.load(a[0])
P, Q = m_["P"], m_["Q"]
import subprocess, sys as _s
exe = Path(bpy.app.binary_path).parent / f"{bpy.app.version[0]}.{bpy.app.version[1]}" / "python" / "bin" / "python.exe"
bake = Path(__file__).with_name("pilot_bake060.py")
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
scene = bpy.context.scene
def thing(name, P, T):
    me = bpy.data.meshes.new(name)
    co = np.stack([-P[:, 0], P[:, 2], P[:, 1]], 1).astype(np.float32)  # the game's axes -> Blender's: front is -y
    me.vertices.add(len(co)); me.vertices.foreach_set("co", co.ravel())
    n = T.shape[1]
    me.loops.add(T.size); me.loops.foreach_set("vertex_index", T.ravel().astype(np.int32))
    me.polygons.add(len(T)); me.polygons.foreach_set("loop_start", np.arange(0, T.size, n, dtype=np.int32))
    me.update(calc_edges=True); me.validate()
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    return o
def only(o):
    for x in scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
def fewer(o, name, target):
    c = o.copy(); c.data = o.data.copy(); c.name = c.data.name = name
    scene.collection.objects.link(c); only(c)
    tris = sum(len(p.vertices) - 2 for p in c.data.polygons)
    m = c.modifiers.new("d", "DECIMATE"); m.ratio = target / tris; m.use_collapse_triangulate = True
    if c.vertex_groups:
        m.vertex_group, m.vertex_group_factor, m.invert_vertex_group = "keep", 1.0, True
    bpy.ops.object.modifier_apply(modifier="d")
    return c
raw = thing("Raw", P, Q)
g_ = raw.vertex_groups.new(name="keep")  # the head and the hands are what a camera comes close to
high = (P[:, 1] > 1.50) | (np.abs(P[:, 0]) > .55)
g_.add(np.nonzero(high)[0].tolist(), .6, "REPLACE"); g_.add(np.nonzero(~high)[0].tolist(), .02, "REPLACE")
hero = fewer(raw, "Pilot_Hero", 64000)
bpy.data.objects.remove(raw)
BEST = "hero" in a  # the one for close pictures takes its time
game = fewer(hero, "Pilot_Gameplay", 18000)
def unwrap(o):
    only(o)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=.0, area_weight=.4, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    me = o.data
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].uv.foreach_get("vector", uv); uv = uv.reshape(-1, 2)
    lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", lv)
    co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    # islands by shared corner, so that a whole island grows or shrinks
    key = np.concatenate([lv[:, None], np.round(uv * 1e5).astype(np.int64)], 1)
    _, ids = np.unique(key, axis=0, return_inverse=True); ids = ids.ravel()
    root = np.arange(ids.max() + 1)
    tri = ids.reshape(-1, 3)
    while True:
        low = np.minimum.reduce([root[tri[:, k]] for k in range(3)])
        new = root.copy()
        for k in range(3): np.minimum.at(new, tri[:, k], low)
        new = new[new]
        if (new == root).all(): break
        root = new
    isl = root[ids]
    y = co[lv, 2]; x = np.abs(co[lv, 0])
    want = np.where(y > 1.57, 1.45, np.where(y > 1.0, np.where(x > .55, 1.1, 1.0), np.where(y < .12, .8, .85)))
    n = np.bincount(isl); mean = np.bincount(isl, want) / np.maximum(n, 1)
    c = np.stack([np.bincount(isl, uv[:, k]) / np.maximum(n, 1) for k in (0, 1)], 1)
    uv = c[isl] + (uv - c[isl]) * mean[isl][:, None]
    me.uv_layers[0].uv.foreach_set("vector", uv.astype(np.float32).ravel())
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=.0035, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    print("PILOT", o.name, "islands", len(np.unique(isl)), flush=True)
if BEST:
    unwrap(hero)
unwrap(game)
one = fewer(game, "Pilot_LOD1", 7000)
two = fewer(one, "Pilot_LOD2", 2200)
for name, o in ((("hero", hero),) if BEST else ()) + (("lod0", game), ("lod1", one), ("lod2", two)):
    me = o.data
    me.shade_smooth()
    n = len(me.polygons)
    co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    lv = np.empty(n * 3, np.int32); me.loops.foreach_get("vertex_index", lv)
    nor = np.empty(n * 9, np.float32); me.corner_normals.foreach_get("vector", nor); nor = nor.reshape(-1, 3)
    uv = np.empty(n * 6, np.float32); me.uv_layers[0].uv.foreach_get("vector", uv)
    tri = co[lv.reshape(-1, 3)]
    flat = np.repeat(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), 3, 0)
    lost = np.linalg.norm(nor, axis=1) < .5  # a corner without a normal takes that of its face
    nor[lost] = flat[lost] / (np.linalg.norm(flat[lost], axis=1, keepdims=True) + 1e-20)
    nor[np.linalg.norm(nor, axis=1) < .5] = (0, 0, 1)
    back = lambda q: np.stack([-q[:, 0], q[:, 2], q[:, 1]], 1)
    np.savez(out / f"{name}.npz", P=back(co), T=lv.reshape(-1, 3), N=back(nor), U=uv.reshape(-1, 2))
    print("PILOT", name, n, "triangles", len(co), "points", flush=True)
