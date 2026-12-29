"""Number work for tools/pilot060.py, outside Blender so that it can use several cores.
  python tools/pilot_bake060.py grid <out.npz> [voxel in mm]      the distance field near the skin, in blocks
  python tools/pilot_bake060.py skin <mesh.npz> <out.npz>         material, bone and weights of every vertex
  python tools/pilot_bake060.py maps <mesh.npz> <out.npz> <side>  the pictures, read out of the field at every pixel
"""
import sys, os
import numpy as np
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pilot_field060 import *

N = 16
F, ROUGH = Field(), Field(False)


def block(a):
    (i, j, k), h = a
    q = np.stack(np.meshgrid(*[np.arange(N) + n * N for n in (i, j, k)], indexing="ij"), -1).reshape(-1, 3)
    d = ROUGH((q + v(.5, 0, 0)).astype(np.float32) * h)[0]
    return np.clip(d, -4 * h, 4 * h).astype(np.float32)


def spread(run, jobs, many=6, chunk=8):
    with ProcessPoolExecutor(many) as pool:
        return list(pool.map(run, jobs, chunksize=chunk))


def grid(out, mm=2.5):
    h, side = mm / 1000, N * mm / 1000
    lo, hi = np.floor(v(0, -.02, -.24) / side).astype(int), np.ceil(v(.80, 1.92, .24) / side).astype(int)
    ids = np.stack(np.meshgrid(*[np.arange(a, b) for a, b in zip(lo, hi)], indexing="ij"), -1).reshape(-1, 3)
    d = np.concatenate(spread(centre, np.array_split((ids + .5) * side, 48), chunk=1))
    near = np.abs(d) < side * .87 + .012
    got = spread(block, [(tuple(x), h) for x in ids[near]])
    np.savez(out, ids=ids[near], data=np.stack(got), solid=ids[(~near) & (d < 0)], h=h)
    print("GRID", near.sum(), "blocks,", len(ids), "looked at", flush=True)


def onto(P):  # exactly onto the shape: the edges of the plates come out straight
    P = P.astype(np.float32)
    for _ in range(2):
        P = P - ROUGH.grad(P, .0010) * np.clip(ROUGH(P)[0], -.002, .002)[:, None] * .9
    return P


def snap(src, out):
    m = np.load(src)
    P, Q = m["P"], m["Q"]
    half = np.nonzero(P[:, 0] >= -1e-6)[0]
    H = P[half]
    order = np.lexsort((H[:, 2], np.floor(H[:, 0] / .07), np.floor(H[:, 1] / .07)))
    got = np.concatenate(spread(onto, np.array_split(H[order], max(6, len(H) // 4500)), chunk=1))
    P = P.copy(); P[half[order]] = got
    key = lambda q: np.round(q * 2e4).astype(np.int64) @ np.array([1, 200003, 40000600009])
    left = np.nonzero(m["P"][:, 0] < -1e-6)[0]  # the left half is the mirror of the right one
    k = key(m["P"][half]); o = np.argsort(k)
    want = key(m["P"][left] * v(-1, 1, 1)); i = np.clip(np.searchsorted(k[o], want), 0, len(o) - 1)
    ok = k[o][i] == want
    P[left[ok]] = P[half[o[i[ok]]]] * v(-1, 1, 1)
    np.savez(out, P=P.astype(np.float32), Q=Q)
    print("SNAP", len(half), "points, mirrored", ok.sum(), "of", len(left), flush=True)


def centre(P):
    return ROUGH(P.astype(np.float32), near=.08)[0]


# ---- weights: hard pieces ride on one bone, cloth is shared by the two that meet there
SEG = [("Hip", "Spine", v(0, 1.055, .0), v(0, 1, 0), .06), ("Spine", "Chest", v(0, 1.215, 0), v(0, 1, 0), .06), ("Chest", "Neck", v(0, 1.522, .02), v(0, 1, -.15), .035), ("Neck", "Head", v(0, 1.600, .0), v(0, 1, -.2), .03),
       ("Chest", "Clav", v(.105, 1.46, 0), v(1, .1, 0), .07), ("Clav", "Arm", ARM + AD * -.002, v(.90, -.43, 0), .06), ("Arm", "Fore", ELBOW, unit(AD + FD), .040), ("Fore", "Hand", WRIST, FD, .022),
       ("Hip", "Leg", LEG + v(-.005, -.015, 0), unit(v(.45, -.9, 0)), .075), ("Leg", "Shin", KNEE, unit(LD + SD), .050), ("Shin", "Foot", ANKLE + v(0, .012, 0), v(0, -1, -.15), .035), ("Foot", "Toe", JOINTS["ToeR"] + v(0, 0, -.004), v(0, 0, -1), .022)]


def weigh(P):
    """cloth: walk down from the hip; at every joint a share of what has come so far goes on to the next bone"""
    n = len(P)
    sign, Q = P[:, 0] < 0, P.copy()
    Q[:, 0] = np.abs(Q[:, 0])
    w = {"Hip": np.ones(n)}
    arm = np.clip((Q[:, 0] - (.200 + np.clip(1.40 - Q[:, 1], 0, 1) * .35)) / .03, 0, 1) * (Q[:, 1] < 1.44)  # it hangs beside the hip but does not belong to it
    for a, b, at, way, wide in SEG:
        if a not in w:
            continue
        u = np.clip(((Q - at) @ unit(way)) / wide + .5, 0, 1)
        u = u * u * (3 - 2 * u)
        if b in ("Spine", "Chest"):
            u = np.maximum(u, arm)
        if b == "Clav":
            u = np.maximum(u * np.clip((Q[:, 1] - 1.36) / .08, 0, 1), arm)
        if b == "Neck":
            u = u * (Q[:, 0] < .10)
        if b == "Arm":  # not the flank below the arm pit
            u = u * np.clip((Q @ v(.768, .64, 0) - (ARM @ v(.768, .64, 0)) + .115) / .05, 0, 1)
            u = np.maximum(u, arm)
        if b == "Leg":
            u = u * np.clip((.985 - Q[:, 1]) / .07, 0, 1)
        w[b] = w[a] * u
        w[a] = w[a] * (1 - u)
    hand = w["Hand"].copy()
    near = hand > .5
    if near.any():
        H = Q[near]
        best = np.full(len(H), 1e9)
        who = np.zeros(len(H), int)
        for i, (f, (a, b, c, e, r)) in enumerate(FINGERS.items()):
            d = np.minimum(np.minimum(capsule(H, a + unit(b - a) * .004, b, r, r), capsule(H, b, c, r, r)), capsule(H, c, e, r, r))
            who, best = np.where(d < best, i, who), np.minimum(best, d)
        for i, (f, (a, b, c, e, r)) in enumerate(FINGERS.items()):
            u1 = np.clip(((H - a) @ unit(b - a)) / .016 + .45, 0, 1) * (who == i)
            u2 = np.clip(((H - b) @ unit(c - a)) / .012 + .5, 0, 1)
            one, two = np.zeros(n), np.zeros(n)
            one[near], two[near] = u1 * (1 - u2), u1 * u2
            w[f + "1"], w[f + "2"] = hand * one, hand * two
            w["Hand"] = w["Hand"] - hand * (one + two)
    names, W = F.bones, np.zeros((n, len(F.bones)), np.float32)
    for b, x in w.items():
        if b in names:
            W[:, names.index(b)] += x
        else:
            W[:, names.index(b + "R")] += np.where(sign, 0, x)
            W[:, names.index(b + "L")] += np.where(sign, x, 0)
    return W


def skinned(P):
    d, mat, bone = F(P)
    W = weigh(P)
    hard = bone >= 0
    W[hard] = 0
    W[np.nonzero(hard)[0], bone[hard]] = 1
    hose = np.nonzero(bone == -2)[0]
    if len(hose):
        Q = P[hose].copy(); Q[:, 0] = np.abs(Q[:, 0])
        _, u = F.tubes(Q)
        u = np.clip((u - .22) / .56, 0, 1); u = u * u * (3 - 2 * u)
        W[hose] = 0
        W[hose, F.bones.index("Head")], W[hose, F.bones.index("Chest")] = 1 - u, u
    top = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, top, 1)
    w[w < .02] = 0
    return mat, top.astype(np.uint8), w / w.sum(1, keepdims=True)


def looks(P):
    return ROUGH.grad(P, .003)


def skin(src, out):
    m = dict(np.load(src))
    P = m["P"].astype(np.float32)
    order = np.lexsort((P[:, 2], np.floor(P[:, 0] / .08), np.floor(P[:, 1] / .08)))
    got = spread(skinned, np.array_split(P[order], max(6, len(P) // 4000)), chunk=1)
    back = np.empty(len(P), int); back[order] = np.arange(len(P))
    # the way the true surface looks at every point: with these the pictures have little to correct on wide plates
    g = np.concatenate(spread(looks, np.array_split(P[order], max(6, len(P) // 4000)), chunk=1))[back]
    tri = P[m["T"]]
    flat = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    if (flat * g[m["T"][:, 0]]).sum() < 0:  # the faces look inwards: round the other way, with everything that belongs to their corners
        m["T"] = m["T"][:, ::-1].copy()
        for k, n in (("N", 3), ("U", 2)):
            m[k] = m[k].reshape(-1, 3, n)[:, ::-1].reshape(-1, n).copy()
        tri, flat = P[m["T"]], -flat
    N = g[m["T"].ravel()]
    flat = np.repeat(flat / (np.linalg.norm(flat, axis=1, keepdims=True) + 1e-20), 3, 0)
    edge = np.nonzero((N * flat).sum(1) < .86)[0]  # the rim of a plate: every side of it looks its own way
    inside = (tri * .80 + tri.mean(1, keepdims=True) * .20).reshape(-1, 3)[edge]
    if len(edge):
        N[edge] = np.concatenate(spread(looks, np.array_split(inside, max(6, len(edge) // 4000)), chunk=1))
    off = (N * flat).sum(1) < .5
    N[off] = np.where(np.linalg.norm(flat[off], axis=1, keepdims=True) > .5, flat[off], m["N"][off])
    m["N"] = N.astype(np.float32)
    np.savez(src, **m)
    np.savez(out, mat=np.concatenate([g[0] for g in got])[back], I=np.concatenate([g[1] for g in got])[back], W=np.concatenate([g[2] for g in got])[back].astype(np.float32), bones=F.bones)


if __name__ == "__main__":
    what = sys.argv[1]
    if what == "grid":
        grid(sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 2.5)
    elif what == "snap":
        snap(sys.argv[2], sys.argv[3])
    elif what == "skin":
        skin(sys.argv[2], sys.argv[3])
    else:
        import pilot_maps060
        pilot_maps060.maps(sys.argv[2], sys.argv[3], int(sys.argv[4]))
