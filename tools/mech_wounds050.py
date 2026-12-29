"""Picks the places where damage shows on a converted model: open points of the outer skin, for each of the 24 parts, kept in mech.json as "wounds".

<blender python> tools/mech_wounds050.py Gipsy [Striker ...]     row: joint, point (3), outward normal (3), free radius; units of the model
"""
import json, sys
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parents[1] / "assets_local/game"
MANY = 5


def load(d, spec):
    raw = (d / "lod0.bin").read_bytes()
    P, J, T, G = [], [], [], []
    n = 0
    for row in spec["lods"][0]:
        at, v = row["at"], row["verts"]
        p = np.frombuffer(raw, "<f4", v * 3, at).reshape(-1, 3); at += v * 12
        idx = np.frombuffer(raw, "u1", v * 4, at).reshape(-1, 4); at += v * 4
        w = np.frombuffer(raw, "u1", v * 4, at).reshape(-1, 4); at += v * 4
        at += row["normals"] * 3
        at = (at + 3) // 4 * 4 + row["uvs"] * 8
        t = np.frombuffer(raw, "<u4", row["tris"] * 3, at).reshape(-1, 3)
        P.append(p); J.append(idx[np.arange(v), w.argmax(1)]); T.append(t + n)
        G += [row["look"]] * len(t); n += v
    return np.concatenate(P).astype(np.float64), np.concatenate(J), np.concatenate(T), np.array(G)


def blocked(o, d, A, E1, E2, near, far):
    """Does the ray from o along d meet a triangle between near and far?"""
    h = np.cross(d, E2); a = (E1 * h).sum(1)
    ok = np.abs(a) > 1e-9; f = np.where(ok, 1 / np.where(ok, a, 1), 0)
    s = o - A; u = f * (s * h).sum(1)
    q = np.cross(s, E1); v = f * (q @ d); t = f * (E2 * q).sum(1)
    return bool((ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > near) & (t < far)).any())


for name in sys.argv[1:]:
    d = ROOT / name
    spec = json.loads((d / "mech.json").read_text(encoding="utf-8"))
    P, J, T, G = load(d, spec)
    order, rest = spec["order"], {k: np.array(v[:3]) for k, v in spec["joints"].items()}
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    N = np.cross(B - A, C - A); area = np.linalg.norm(N, axis=1) / 2
    N /= np.maximum(area[:, None] * 2, 1e-12)
    mid = (A + B + C) / 3
    joint = np.array(order)[J[T[:, 0]]]
    solid = np.array([not ("Sword" in g or "Blade" in g or "_" in g) for g in G]) & (area > 0.02)
    tall = P[:, 1].max()
    torso = rest["Torso"]
    core = rest.get("Turbine", torso + np.array([0, 0, -6]))

    def of(*names):
        return np.isin(joint, names)
    x, y, z = mid.T
    chest = np.quantile(z[of("Torso", "ChestArmor", "ChestBack", "Chest_L", "Chest_R")], (0.05, 0.95))
    front, back = (N[:, 2] < -0.35) & (z < chest.mean()), (N[:, 2] > 0.35) & (z > chest.mean())
    ahead = N[:, 2] < -0.35
    where = {
        "Head": of("Head") & ~(G == "1~Visor"), "Visor": of("Head") & (N[:, 2] < -0.5) & (z < np.quantile(z[of("Head")], 0.3)), "Chest": of("Torso", "ChestArmor", "Chest_L", "Chest_R", "ChestCollar") & front, "Back": of("Torso", "ChestBack") & back,
        "Reactor": of("Torso", "ChestArmor", "Turbine", "Spine") & front & (np.hypot(x - core[0], y - core[1]) < 0.11 * tall), "CoolingSystem": of("Torso", "ChestBack", "Spine") & (back | (np.abs(N[:, 0]) > 0.6)),
        "Pelvis": of("Pelvis", "Waist"), "HydraulicSystem": of("Spine", "Waist", "Pelvis"),
    }
    for s, side in (("_L", "Left"), ("_R", "Right")):
        out = N[:, 0] * (-1 if s == "_L" else 1) > -0.3
        shin = rest["Shin" + s][1]
        where |= {
            side + "Shoulder": of("Shoulder" + s, "Plate" + s) & out, side + "Arm": of("UpperArm" + s) & out, side + "Forearm": of("Forearm" + s, "PanelA" + s, "PanelB" + s, "PanelC" + s) & out, side + "Hand": of("Hand" + s, "HandCore" + s, *[f"Palm{i}{s}" for i in range(1, 9)]),
            "Weapon" + side: of("Forearm" + s, "PanelC" + s, "Cannon" + s, "Barrel" + s) & (N[:, 0] * (-1 if s == "_L" else 1) > 0.5), side + "Leg": of("Thigh" + s) & (N[:, 2] < 0.5), side + "Knee": of("Shin" + s) & ahead & (y > shin - 0.1 * tall), side + "Foot": of("Foot" + s, "Toe" + s) & (N[:, 1] > 0.1),
        }
        if not (where[side + "Shoulder"] & solid).any(): where[side + "Shoulder"] = of("UpperArm" + s) & (y > rest["UpperArm" + s][1]) & out
    E1, E2 = B - A, C - A
    wounds, seen = {}, 0
    rng = np.random.default_rng(5)
    for part, mask in where.items():
        pick = np.flatnonzero(mask & solid)
        if not len(pick): print("  none for", part); continue
        cand = rng.choice(pick, min(len(pick), 150), p=area[pick] / area[pick].sum(), replace=False if len(pick) >= 150 else True)
        good = []
        for i in dict.fromkeys(cand.tolist()):
            seen += 1
            far = 0.3 * tall
            if not blocked(mid[i] + N[i] * 0.05, N[i], A, E1, E2, 0.02, far):
                good.append(i)
        if len(good) < 2: good = list(dict.fromkeys(cand.tolist()))[:4]
        chosen = [max(good, key=lambda i: area[i])]
        while len(chosen) < min(MANY, len(good)):
            chosen.append(max(good, key=lambda i: min(np.linalg.norm(mid[i] - mid[c]) for c in chosen)))
        rows = []
        for i in chosen: # how far the skin stays flat around it
            r = np.linalg.norm(mid - mid[i], axis=1); same = (joint == joint[i]) & (r < 0.06 * tall)
            off = np.abs((mid[same] - mid[i]) @ N[i]); rr = r[same]
            bad = rr[off > 0.35 * rr + 0.25]
            free = float(np.clip(bad.min() if len(bad) else 0.05 * tall, 0.012 * tall, 0.05 * tall))
            rows.append([str(joint[i]), *[round(float(v), 3) for v in (*mid[i], *N[i], free)]])
        wounds[part] = rows
    spec["wounds"] = wounds
    (d / "mech.json").write_text(json.dumps(spec, separators=(",", ":")), encoding="utf-8")
    print(name, len(wounds), "parts", sum(map(len, wounds.values())), "points", seen, "rays; Reactor", wounds.get("Reactor", [])[:1])
