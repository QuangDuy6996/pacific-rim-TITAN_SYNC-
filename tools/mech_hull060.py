"""The outside of each body, joint by joint: a few points that no other point of the mesh lies beyond. With them a machine can lie on the ground without a guess.

python tools/mech_hull060.py [model ...]        reads assets_local/game/<model>/{mech.json,lod0.bin}, writes "hull" into mech.json and into tests/mech050_specs.json
hull: { joint: [[x, y, z], ...] } in the model's units, seen from the joint itself.
"""
import json, sys
from pathlib import Path
import numpy as np
root = Path(__file__).resolve().parents[1]
names = sys.argv[1:] or ["Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi"]
# which joint of the hull a joint of the mesh belongs to: plates and fingers go with what carries them
def home(j, have):
    base, side = (j[:-2], j[-2:]) if j[-2:] in ("_L", "_R") else (j, "")
    rules = [("Index", "Hand"), ("Middle", "Hand"), ("Ring", "Hand"), ("Pinky", "Hand"), ("Thumb", "Hand"), ("Palm", "Hand"), ("HandCore", "Hand"), ("Panel", "Forearm"), ("Engine", "Forearm"), ("Caster", "Forearm"), ("Toe", "Foot"),
             ("Plate", "Shoulder"), ("Chest", "Torso"), ("Turbine", "Torso"), ("Cannon", "Torso"), ("Piston", "Torso"), ("Neck", "Torso"), ("Jaw", "Head"), ("Spine", "Waist")]
    if base.startswith(("Sword", "Blade", "Barrel", "Rack", "Wing", "Tail")):
        return j if base.startswith("Tail") else None
    for a, b in rules:
        if base.startswith(a):
            for k in (b + side, b):
                if k in have: return k
            return None
    return j
d = []
for x in (-1, 0, 1):
    for y in (-1, 0, 1):
        for z in (-1, 0, 1):
            if (x, y, z) != (0, 0, 0): d.append((x, y, z))
d = np.array(d, np.float64); d /= np.linalg.norm(d, axis=1)[:, None]
file = root / "tests/mech050_specs.json"
tests = json.loads(file.read_text(encoding="utf8"))
for name in names:
    folder = root / "assets_local/game" / name
    spec = json.loads((folder / "mech.json").read_text(encoding="utf8"))
    raw = (folder / "lod0.bin").read_bytes()
    points, owner = [], []
    for row in spec["lods"][0]:
        n, at = row["verts"], row["at"]
        p = np.frombuffer(raw, np.float32, n * 3, at).reshape(-1, 3); at += n * 12
        j = np.frombuffer(raw, np.uint8, n * 4, at).reshape(-1, 4); at += n * 4
        w = np.frombuffer(raw, np.uint8, n * 4, at).reshape(-1, 4)
        points.append(p); owner.append(j[np.arange(n), w.argmax(1)])
    points, owner = np.concatenate(points), np.concatenate(owner)
    have, sets = set(spec["joints"]), {}
    for i, j in enumerate(spec["order"]):
        h = home(j, have)
        if h: sets.setdefault(h, []).append(points[owner == i])
    hull = {}
    for h, lists in sorted(sets.items()):
        p = np.concatenate(lists)
        if len(p) < 12: continue
        r = np.array(spec["joints"][h])
        q = p - r
        # single stray points (antennas, bolts) do not carry a body: the half per mille outermost are left out
        pick = []
        for v in d:
            s = q @ v
            k = np.argsort(s)[-max(1, len(s) // 2000)]
            pick.append(k)
        hull[h] = [[round(float(c), 2) for c in q[k]] for k in sorted(set(pick))]
    spec["hull"] = hull
    (folder / "mech.json").write_text(json.dumps(spec, separators=(",", ":")), encoding="utf8")
    tests[name]["hull"] = hull
    lo, hi = points.min(0), points.max(0)
    print(name, len(points), "points,", len(hull), "joints,", sum(map(len, hull.values())), "hull points; torso z", min(x[2] for x in hull["Torso"]), max(x[2] for x in hull["Torso"]), "box", lo.round(1), hi.round(1))
file.write_text(json.dumps(tests, separators=(",", ":")), encoding="utf8")
