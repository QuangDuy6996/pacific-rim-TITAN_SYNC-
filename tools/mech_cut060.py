"""Prepares the places where a limb of a foe can come off: no skin that stretches like gum, and a closed wound on both sides.

python tools/mech_cut060.py [model ...]     Leatherback and Otachi when none is named; any Python with numpy

Reads assets_local/game/<model>/{mech.json,lod<n>.bin}; the untouched files are kept below assets_local/game/<model>/whole/ and are read again every time.
Nothing here may enter Git: the models belong to someone else.

 * Every triangle near a cut goes to one side, the points on the edge are doubled. While the limb is on, nobody can see a difference.
 * A point that hangs on joints of both sides gets twins of the foreign joints. A twin follows its joint while the limb is on and its own side afterwards:
   mech.json "twins": { twin: [joint, cut, "go" | "stay"] }, "cuts": { cut: { "go": [joints], "root": first joint that leaves, "stay": joint that keeps the stump, "at": [x,y,z], "radius": r } }
 * The two wounds lie inside the closed body until the limb leaves: torn flesh ("Flesh") in folds, a thin ring that glows between them ("Wound") and the end of the bone ("Bone").
"""
import json, re, shutil, sys
from collections import defaultdict
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "assets_local" / "game"
HAND = [f"{n}{i}" for n in ("Index", "Middle", "Ring", "Thumb") for i in (1, 2, 3)]
ARMS = {f"Arm{s}": dict(stay=f"UpperArm_{s}", root=f"Forearm_{s}", go=[f"{j}_{s}" for j in ["Forearm", "Hand", "WingA", "WingB", "WingC"] + HAND]) for s in "LR"}
CUTS = {"Leatherback": ARMS, "Otachi": {**{k: dict(v, hide=True) for k, v in ARMS.items()}, "Tail": dict(stay="Tail2", root="Tail3", go=["Tail3", "Tail4"])}}


def load(row, raw):
    at, n = row["at"], row["verts"]
    get = lambda kind, count, size: (np.frombuffer(raw, kind, count, at), at + count * size)
    p, at = get("<f4", n * 3, 4)
    ids, at = get("u1", n * 4, 1)
    w, at = get("u1", n * 4, 1)
    un, at = get("i1", row["normals"] * 3, 1)
    at += -at % 4
    uu, at = get("<f4", row["uvs"] * 2, 4)
    t, at = get("<u4", row["tris"] * 9, 4)
    t = t.reshape(3, -1, 3)
    return dict(look=row["look"], p=p.reshape(-1, 3).copy(), ids=ids.reshape(-1, 4).copy(), w=w.reshape(-1, 4).copy(), un=un.reshape(-1, 3).copy(), uu=uu.reshape(-1, 2).copy(), v=t[0].copy(), n=t[1].copy(), u=t[2].copy())


def store(m, blob):
    row = dict(look=m["look"], tris=len(m["v"]), verts=len(m["p"]), normals=len(m["un"]), uvs=len(m["uu"]), at=len(blob))
    blob += m["p"].astype("<f4").tobytes() + m["ids"].astype("u1").tobytes() + m["w"].astype("u1").tobytes() + m["un"].astype("i1").tobytes()
    blob += b"\0" * (-len(blob) % 4) + m["uu"].astype("<f4").tobytes()
    for k in "vnu":
        blob += m[k].astype("<u4").tobytes()
    return row


def loops(edges):
    """Directed edges (a, b) to closed rings, longest first."""
    out = defaultdict(list)
    for a, b in edges:
        out[a].append(b)
    rings = []
    while out:
        a = next(iter(out))
        ring, seen = [a], {a}
        while out.get(ring[-1]):
            b = out[ring[-1]].pop()
            if not out[ring[-1]]:
                del out[ring[-1]]
            if b in seen:
                k = ring.index(b)
                rings.append(ring[k:])
                for x in ring[k + 1:]:
                    seen.discard(x)
                ring = ring[:k + 1]
            else:
                ring.append(b)
                seen.add(b)
        out.pop(ring[-1], None)
        if ring[-1] in out and not out[ring[-1]]:
            del out[ring[-1]]
    return sorted((r for r in rings if len(r) >= 5), key=len, reverse=True)


def close(p):
    """The smallest skin over a closed outline in space: triangles in the order of the outline."""
    n = len(p)
    area = lambda i, j, k: np.linalg.norm(np.cross(p[j] - p[i], p[k] - p[i]))
    cost, best = np.zeros((n, n)), np.zeros((n, n), int)
    for gap in range(2, n):
        for i in range(n - gap):
            j = i + gap
            cost[i, j], best[i, j] = min((cost[i, k] + cost[k, j] + area(i, k, j), k) for k in range(i + 1, j))
    out, todo = [], [(0, n - 1)]
    while todo:
        i, j = todo.pop()
        if j - i > 1:
            k = int(best[i, j])
            out.append((i, k, j))
            todo += [(i, k), (k, j)]
    return out


def skin(home, d, many=90):
    """Open points spread over the whole hide, where a wound can sit: joint, point, outward normal, how far the hide stays flat."""
    raw = (home / "lod0.bin").read_bytes()
    P, J, T, n = [], [], [], 0
    for row in d["lods"][0]:
        m = load(row, raw)
        if m["look"] in ("Flesh", "Wound", "Bone"):
            continue
        P.append(m["p"]); J.append(m["ids"][np.arange(len(m["p"])), m["w"].argmax(1)]); T.append(m["v"].astype(int) + n)
        n += len(m["p"])
    P, J, T = np.concatenate(P).astype(float), np.concatenate(J), np.concatenate(T)
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    N = np.cross(B - A, C - A)
    area = np.linalg.norm(N, axis=1) / 2
    N /= np.maximum(area[:, None] * 2, 1e-9)
    mid = (A + B + C) / 3
    names = np.array([d["twins"][j][0] if j in d["twins"] else j for j in d["order"]])[J[T[:, 0]]]
    tall = P[:, 1].max()
    fine = np.array([not re.match(r"(Index|Middle|Ring|Thumb|Toe|Wing)", j) for j in names]) & (area > np.quantile(area, 0.3)) & (mid[:, 1] > 0.08 * tall)
    rng = np.random.default_rng(3)
    cand = rng.choice(np.flatnonzero(fine), 700, replace=False)
    good = []
    E1, E2 = B - A, C - A
    for i in cand:  # nothing of the body stands before it
        o, w = mid[i] + N[i] * 0.05, N[i]
        h = np.cross(w, E2)
        a_ = (E1 * h).sum(1)
        ok = np.abs(a_) > 1e-9
        f = np.where(ok, 1 / np.where(ok, a_, 1), 0)
        s_ = o - A
        u = f * (s_ * h).sum(1)
        q = np.cross(s_, E1)
        v = f * (q @ w)
        t = f * (E2 * q).sum(1)
        if not (ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0.02) & (t < 0.2 * tall)).any():
            good.append(i)
    chosen = [good[0]]
    far = np.linalg.norm(mid[good] - mid[good[0]], axis=1)
    while len(chosen) < min(many, len(good)):
        k = int(far.argmax())
        chosen.append(good[k])
        far = np.minimum(far, np.linalg.norm(mid[good] - mid[good[k]], axis=1))
    rows = []
    for i in chosen:
        near = np.linalg.norm(mid - mid[i], axis=1)
        same = near < 0.09 * tall
        off = np.abs((mid[same] - mid[i]) @ N[i])
        bad = near[same][off > 0.35 * near[same] + 0.3]
        way = (N[same] * area[same][:, None]).sum(0)  # the hide around it, not one crooked triangle
        way /= np.linalg.norm(way)
        rows.append([str(names[i]), *[round(float(x), 2) for x in (*mid[i], *way, float(np.clip(bad.min() if len(bad) else 0.08 * tall, 0.02 * tall, 0.08 * tall)))]])
    print("  skin", len(rows), "points of", len(good))
    return rows


def cut(name):
    home = ROOT / name
    whole = home / "whole"
    if not whole.exists():
        whole.mkdir()
        for f in [home / "mech.json", *home.glob("lod*.bin")]:
            shutil.copy2(f, whole / f.name)
    d = json.loads((whole / "mech.json").read_text(encoding="utf8"))
    now = json.loads((home / "mech.json").read_text(encoding="utf8"))
    if "hull" in now:  # measured after the untouched files were kept
        d["hull"] = now["hull"]
    order, twins, cuts = list(d["order"]), {}, {}
    number = {j: i for i, j in enumerate(order)}

    def twin(joint, which, side):
        key = f"{joint}{'>' if side == 'go' else '<'}{which}"
        if key not in number:
            number[key] = len(order)
            order.append(key)
            twins[key] = [joint, which, side]
        return number[key]

    rng = np.random.default_rng(7)
    for level, rows in enumerate(d["lods"]):
        raw = (whole / f"lod{level}.bin").read_bytes()
        parts = [load(r, raw) for r in rows]
        flesh, core, bone = [], [], []
        for which, c in CUTS[name].items():
            go = [j for j in c["go"] if j in d["order"]]
            inside = np.zeros(256, bool)
            inside[[number[j] for j in go]] = True
            for key, (joint, other, side) in twins.items():  # a twin of an earlier cut belongs where its joint belongs
                inside[number[key]] = joint in go
            table, edge = {}, {}
            for m in parts:
                g = np.where(inside[m["ids"]], m["w"], 0).sum(1) / np.maximum(1, m["w"].sum(1))
                off = g[m["v"]].mean(1) > 0.5
                used_go, used_stay = np.zeros(len(g), bool), np.zeros(len(g), bool)
                used_go[m["v"][off]] = True
                used_stay[m["v"][~off]] = True
                both = np.flatnonzero(used_go & used_stay)
                fresh = np.arange(len(g))
                fresh[both] = len(g) + np.arange(len(both))
                m["p"], m["ids"], m["w"] = (np.concatenate([m[k], m[k][both]]) for k in ("p", "ids", "w"))
                m["v"][off] = fresh[m["v"][off]]
                mine = np.concatenate([used_go & ~used_stay, np.ones(len(both), bool)])  # points of the side that leaves
                for points, want, side in ((np.flatnonzero(mine), False, "go"), (np.flatnonzero(~mine), True, "stay")):
                    ids, w = m["ids"][points], m["w"][points]
                    alien = (inside[ids] == want) & (w > 0)
                    for j in np.unique(ids[alien]):
                        ids[alien & (ids == j)] = twin(twins[order[j]][0] if order[j] in twins and twins[order[j]][1] == which else order[j], which, side) if "<" not in order[j] and ">" not in order[j] else j
                    m["ids"][points] = ids
                keys = [tuple(x) for x in np.round(m["p"], 2)]
                for face, side in zip(m["v"], off):
                    for a, b in ((0, 1), (1, 2), (2, 0)):
                        ka, kb = keys[face[a]], keys[face[b]]
                        if ka != kb:
                            table.setdefault((ka, kb), []).append(side)
                            edge[(ka, kb, side)] = (m, face[a], face[b])
            # an edge of a face that stays, whose other face leaves
            rim = [(a, b) for (a, b), sides in table.items() if False in sides and True in table.get((b, a), ())]
            rings = loops(rim)
            at, radius = [0, 0, 0], 0
            for ring in rings[:3]:
                pts = np.array(ring)
                mid = pts.mean(0)
                size = np.linalg.norm(pts - mid, axis=1).mean()
                if size < 0.8:
                    continue
                _, _, axes = np.linalg.svd(pts - mid)
                way = np.array(d["joints"][c["root"]]) - np.array(d["joints"][c["stay"]])
                normal = axes[2] * (1 if axes[2] @ way > 0 else -1)
                elbow = np.array(d["joints"][c["root"]])
                arm = pts[np.linalg.norm(pts - elbow, axis=1) < 6.5]
                thin = c.get("hide", False)  # an arm with the hide of a wing on it
                if thin:
                    mid = arm.mean(0)
                    normal = way / np.linalg.norm(way)
                    axes[0] = np.cross(normal, [0, 1, 0]); axes[0] /= np.linalg.norm(axes[0])
                    axes[1] = np.cross(axes[0], normal)
                    off = arm - mid
                    size = float(np.linalg.norm(off - np.outer(off @ normal, normal), axis=1).mean())
                if size > radius:
                    at, radius = mid.round(2).tolist(), float(round(size, 2))
                for side, sign, joint in ((False, 1, c["stay"]), (True, -1, c["root"])):
                    n = len(ring)
                    p, ids, w = [], [], []
                    for i, k in enumerate(ring):
                        e = edge[(k, ring[(i + 1) % n], side)] if (k, ring[(i + 1) % n], side) in edge else edge[(ring[(i + 1) % n], k, side)]
                        m, a, b = e
                        x = a if (k, ring[(i + 1) % n], side) in edge else b
                        p.append(m["p"][x])
                        ids.append(m["ids"][x])
                        w.append(m["w"][x])
                    rough = 1 + rng.uniform(-0.12, 0.12, n)
                    folds = ((0.9, 0.1, 0.09), (0.74, -0.1, 0.05), (0.6, 0.07, 0.07), (0.47, -0.16, 0.02), (0.41, -0.17, 0.02), (0.26, 0.0, 0.03), (0.24, 0.32, 0.05), (0.1, 0.42, 0.08))
                    ragged = [np.repeat(rng.uniform(-1, 1, n // 2 + 1), 2)[:n] for _ in folds]
                    for (share, out, jag), rag in zip(folds, ragged):
                        for i, k in enumerate(ring):
                            even = (np.array(k) - mid) / max(1e-6, np.linalg.norm(np.array(k) - mid)) * size  # towards the middle the outline becomes round
                            line = (np.array(k) - mid) * min(1, share + 0.1) + even * (1 - min(1, share + 0.1))
                            p.append(mid + line * share * (rough[i] if share > 0.3 else 1) + normal * sign * size * (out + jag * rag[i]))
                            ids.append([number[joint], 0, 0, 0])
                            w.append([255, 0, 0, 0])
                    if thin:  # the hide is closed flat, the torn flesh fills only the arm itself
                        many = 18
                        p, ids, w = p[:n], ids[:n], w[:n]
                        hide = close(np.array(p, float))
                        turns = np.arange(many) / many * 2 * np.pi
                        folds = ((1.0, -0.25, 0.0), (0.92, 0.12, 0.08), (0.78, 0.2, 0.12), (0.64, 0.0, 0.05), (0.54, 0.12, 0.05), (0.47, -0.05, 0.02), (0.41, -0.06, 0.02), (0.26, 0.1, 0.03), (0.24, 0.42, 0.05), (0.1, 0.52, 0.08))
                        for share, out, jag in folds:
                            rag = np.repeat(rng.uniform(-1, 1, many // 2 + 1), 2)[:many]
                            for t, r in zip(turns, rag):
                                p.append(mid + (np.cos(t) * axes[0] + np.sin(t) * axes[1]) * share * size * (1 + 0.06 * r * (share > 0.3)) + normal * sign * size * (out + jag * r))
                        last = len(folds) - 1
                        p.append(mid + normal * sign * size * 0.44)
                        ids += [[number[joint], 0, 0, 0]] * (len(folds) * many + 1)
                        w += [[255, 0, 0, 0]] * (len(folds) * many + 1)
                        at_ = lambda k, i: n + k * many + i % many
                        tris = [[], [], []]
                        for k in range(last):
                            for i in range(many):
                                tris[1 if k == 5 else 2 if k >= 7 else 0] += [(at_(k, i), at_(k + 1, i + 1), at_(k, i + 1)), (at_(k, i), at_(k + 1, i), at_(k + 1, i + 1))]
                        tris[2] += [(at_(last, i), len(p) - 1, at_(last, i + 1)) for i in range(many)]
                        p = np.array(p, float)
                        if np.cross(axes[0], axes[1]) @ (normal * sign) > 0:  # the circle runs left about axes[0] x axes[1], these triangles run right
                            tris = [[t[::-1] for t in part] for part in tris]
                        tris[0] += [t if side else t[::-1] for t in hide]  # the ring runs with the faces that stay
                        for list_, ts in zip((flesh, core, bone), tris):
                            list_.append((p, np.array(ids), np.array(w), np.array(ts)))
                        continue
                    last = len(folds)
                    p.append(mid + normal * sign * size * 0.34)
                    ids.append([number[joint], 0, 0, 0])
                    w.append([255, 0, 0, 0])
                    tris = [[], [], []]
                    for k in range(last):
                        for i in range(n):
                            a, b = k * n + i, k * n + (i + 1) % n
                            tris[1 if k == 4 else 2 if k >= 6 else 0] += [(a, b + n, b), (a, a + n, b + n)]
                    tris[2] += [(last * n + i, (last + 1) * n, last * n + (i + 1) % n) for i in range(n)]
                    p = np.array(p, float)
                    for list_, ts in zip((flesh, core, bone), tris):
                        ts = np.array(ts)
                        facing = np.cross(p[ts[:, 1]] - p[ts[:, 0]], p[ts[:, 2]] - p[ts[:, 0]]) @ (normal * sign)
                        if facing.sum() < 0:
                            ts = ts[:, ::-1]
                        list_.append((p, np.array(ids), np.array(w), ts))
            if level == 0:
                cuts[which] = dict(go=go, root=c["root"], stay=c["stay"], at=at, radius=radius)
            print(f"{name} lod{level} {which}: {len(rings)} rings, widest {len(rings[0]) if rings else 0} edges, radius {radius}")
        for look, lots in (("Flesh", flesh), ("Wound", core), ("Bone", bone)):
            if not lots:
                continue
            p, ids, w, v, base = [], [], [], [], 0
            for a, b, c_, t in lots:
                keep, back = np.unique(t, return_inverse=True)
                p.append(a[keep]); ids.append(b[keep]); w.append(c_[keep]); v.append(back.reshape(-1, 3) + base)
                base += len(keep)
            p, ids, w, v = np.concatenate(p), np.concatenate(ids), np.concatenate(w), np.concatenate(v)
            un = np.zeros((len(p), 3))
            face = np.cross(p[v[:, 1]] - p[v[:, 0]], p[v[:, 2]] - p[v[:, 0]])
            for k in range(3):
                np.add.at(un, v[:, k], face)
            un = np.round(un / np.maximum(1e-9, np.linalg.norm(un, axis=1))[:, None] * 127)
            parts.append(dict(look=look, p=p, ids=ids, w=w, un=un, uu=np.zeros((1, 2)), v=v, n=v, u=np.zeros_like(v)))
        blob = bytearray()
        d["lods"][level] = [store(m, blob) for m in parts]
        (home / f"lod{level}.bin").write_bytes(blob)
    assert len(order) < 256, "too many joints for one byte"
    d["order"], d["twins"], d["cuts"] = order, twins, cuts
    d["skin"] = skin(home, d)
    d["glow"]["Wound"] = [0.04, 0.42, 0.4]
    (home / "mech.json").write_text(json.dumps(d), encoding="utf8")
    file = ROOT.parents[1] / "tests/mech050_specs.json"  # joint names only, for the tests
    tests = json.loads(file.read_text(encoding="utf8"))
    tests[name]["cuts"], tests[name]["twins"] = cuts, twins
    file.write_text(json.dumps(tests, separators=(",", ":")), encoding="utf8", newline="\n")
    print(name, len(twins), "twins,", {k: (v["at"], v["radius"]) for k, v in cuts.items()})


for one in sys.argv[1:] or list(CUTS):
    cut(one)
