"""Do loose armour plates cut through the body? Triangle against triangle, on the real mesh, in the pose of a recorded bay clip.
blender -b --factory-startup -P tools/mech_panels050.py -- <clip.json> map <Joint> [frame] [-1: backward]  cuts for each shift forward/up
blender -b --factory-startup -P tools/mech_panels050.py -- <clip.json> run [every]           cuts of each plate along the clip"""
import bpy, json, sys
import numpy as np
from pathlib import Path
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parent.parent
a = sys.argv[sys.argv.index("--") + 1:]
run = json.loads(Path(a[0]).read_text())
K, order = run["scale"], run["joints"]
bpy.ops.wm.open_mainfile(filepath=str(ROOT / "assets_local/game" / run["model"] / f"{run['model']}_game.blend"))
arm = bpy.data.objects[f"{run['model']}_Joints"]
game = lambda v: np.stack((-v[..., 0], v[..., 2], v[..., 1]), -1) * K
rest = game(np.array([arm.data.bones[j].head_local for j in order]))
V, W, T = [], [], []
n = 0
for o in bpy.data.collections[f"{run['model']}_LOD1"].objects:
    if "@" in o.name:
        continue
    me = o.data
    me.calc_loop_triangles()
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    w = np.zeros((len(me.vertices), len(order)), np.float32)
    at = {g.index: order.index(g.name) for g in o.vertex_groups if g.name in order}
    for v in me.vertices:
        for g in v.groups:
            if g.group in at:
                w[v.index, at[g.group]] = g.weight
    t = np.empty(len(me.loop_triangles) * 3, np.int64)
    me.loop_triangles.foreach_get("vertices", t)
    V.append(game(co.reshape(-1, 3))); W.append(w); T.append(t.reshape(-1, 3) + n)
    n += len(me.vertices)
V, W, T = np.concatenate(V), np.concatenate(W), np.concatenate(T)
W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
owner = W.argmax(1)[T[:, 0]]
PANELS = [j for j in order if j.startswith(("ChestArmor", "ChestCollar", "ChestBack", "Plate_", "PanelA", "PanelB", "PanelC", "Chest_"))]
loose = np.isin(owner, [order.index(j) for j in PANELS])


def pose(f, shift=None):
    out = np.zeros_like(V)
    for i, c in enumerate(f["j"]):
        k = W[:, i] > 0
        if k.any():
            p = np.array(c[:3]) + (shift[1] if shift and shift[0] == i else 0)
            out[k] += W[k, i:i + 1] * ((V[k] - rest[i]) @ np.array(c[3:]).reshape(3, 3).T + p)
    return out


def tree(v, tris):
    return BVHTree.FromPolygons(v.tolist(), tris.tolist(), all_triangles=True)


F = run["frames"]
if a[1] == "map":
    j = order.index(a[2])
    f = F[int(a[3]) if len(a) > 3 else -1]
    body, way = tree(pose(f), T[(owner != j) & ~loose]), float(a[4]) if len(a) > 4 else 1
    ups = [0, 0.1, 0.25, 0.5, 1, 2, 3, 4, 5, 6, 8, 10]
    print("CUT forward\\up " + " ".join(f"{u:5}" for u in ups))
    for go in (0, 0.1, 0.25, 0.5, 1, 1.5, 2, 3, 4, 5, 6, 8):
        print(f"CUT {go:10} " + " ".join(f"{len(tree(pose(f, (j, np.array([0, u, -go * way]))), T[owner == j]).overlap(body)):5}" for u in ups), flush=True)
elif a[1] == "turn":  # each panel turned about each axis of the game: which way is free
    from mathutils import Matrix, Vector
    f = F[-1]
    v = pose(f)
    for name in a[2:]:
        i = order.index(name)
        m = owner == i
        body = tree(v, T[~m & ~loose])
        c = f["j"][i]
        R, at = np.array(c[3:]).reshape(3, 3), np.array(c[:3])
        row = []
        for ax in "XYZ":
            for g in (-1.2, -0.6, 0.6, 1.2):
                w2 = (v - at) @ R @ np.array(Matrix.Rotation(g, 3, ax)).T @ R.T + at
                row.append(f"{ax}{g:+.1f} {len(tree(w2, T[m]).overlap(body))}")
        mid = (v[T[m]].reshape(-1, 3).mean(0) - at) @ R
        print("CUT", name, "at rest", len(tree(v, T[m]).overlap(body)), "middle from hinge", mid.round(2), " ".join(row), flush=True)
else:
    every = int(a[2]) if len(a) > 2 else 15
    base, worse = {}, 0
    for n in [len(F) - 1, 0] + list(range(every, len(F), every)):  # fitted is the first or the last frame, whichever holds the plate
        v = pose(F[n])
        row = []
        for j in PANELS:
            i = order.index(j)
            m = owner == i
            if m.any():
                c = len(tree(v, T[m]).overlap(tree(v, T[~m])))
                base[j] = max(base.get(j, 0), c if n in (0, len(F) - 1) else 0)
                row.append(f"{j} {c}/{base[j]}" + ("!" if c > base[j] * 1.25 + 12 else ""))
        bad = [r for r in row if r.endswith("!")] if n not in (0, len(F) - 1) else []
        worse += len(bad)
        if bad:
            print(f"CUT {n / run['rate']:.2f} s: " + ", ".join(bad), flush=True)
    print("CUT", run["script"], "fitted", base, "| moments that cut more than when fitted:", worse)
