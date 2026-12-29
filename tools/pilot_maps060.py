"""The pilot's pictures. Every pixel finds its place on the skin, steps onto the exact shape and asks it: which stuff, which way, how worn, how deep in a corner.
Paint is left open (alpha 0), so one set of pictures serves every colour: the part's own colour shows through, wear and dirt lie over it."""
import numpy as np
from pilot_field060 import *

F = Field()
#           sRGB colour            metal rough
STUFF = {CLOTH: ((.115, .125, .15), 0, .82), RIB: ((.105, .11, .125), 0, .62), PLATE: ((.80, .81, .82), 0, .40), DARK: ((.20, .215, .24), .25, .46), METAL: ((.52, .53, .55), 1, .36), STRAP: ((.235, .20, .15), 0, .85),
         GLASS: ((.035, .045, .075), .85, .06), GLOW: ((.35, .90, 1.0), 0, .3), ACCENT: ((.90, .38, .07), 0, .42), SOLE: ((.07, .07, .075), 0, .8), LAMP: ((1.0, .95, .82), 0, .2)}


def noise(P, size, seed):
    """smooth value noise in space"""
    q = P / size + seed * 17.31
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for c in range(8):
        o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
        n = i + o
        h = (n[:, 0] * 73856093 ^ n[:, 1] * 19349663 ^ n[:, 2] * 83492791 ^ seed * 2654435761) & 0xFFFFFFFF
        h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
        w = np.where(o, f, 1 - f).prod(1)
        out = out + w * ((h ^ (h >> 16)) & 0xFFFF) / 65535
    return out


def pixel(a):
    p, n, t, sgn = a
    p = p.astype(np.float32)
    q = p.copy()
    assert np.isfinite(p).all() and np.isfinite(n).all() and np.isfinite(t).all(), (np.isfinite(p).all(), np.isfinite(n).all(), np.isfinite(t).all())
    for k in range(2):
        g = F.grad(q, .0012)
        d = F(q)[0]
        q = q - g * np.clip(d, -.006, .006)[:, None]
    lost = np.linalg.norm(q - p, axis=1) > .011
    q[lost] = p[lost]
    d, mat, bone = F(q)
    g = F.grad(q, .0014) + F.grad(q, .0024); g /= np.linalg.norm(g, axis=1, keepdims=True) + 1e-9
    lost |= np.linalg.norm(g, axis=1) < .5
    g[lost] = n[lost]
    # deep corners
    ao = np.zeros(len(q))
    for h, w in ((.006, .9), (.018, .8), (.045, .6), (.10, .4)):
        ao += w * np.clip(1 - F(q + g * h, near=.12)[0] / h, 0, 1)
    ao = np.clip(1 - ao / 2.1, 0, 1)
    # edges: beside a corner that sticks out the surface falls away on both sides
    u = np.cross(g, np.where(np.abs(g[:, 1:2]) < .9, v(0, 1, 0), v(1, 0, 0))); u /= np.linalg.norm(u, axis=1, keepdims=True)
    w = np.cross(g, u)
    edge = sum(F(q + o * .0032)[0] for o in (u, -u, w, -w)) / 4 / .0032
    n1, n2, n3 = noise(q, .035, 1), noise(q, .007, 2), noise(q, .16, 3)
    col, metal, rough = np.zeros((len(q), 3)), np.zeros(len(q)), np.zeros(len(q))
    kinds = [mat] + [F(q + (u * x + w * y) * .0006)[1] for x, y in ((-1, -.5), (.5, -1), (1, .5), (-.5, 1))]  # five looks at each pixel: clean borders
    for m, (c, a_, b_) in STUFF.items():
        k = sum((x == m) for x in kinds) / 5
        col += k[:, None] * np.array(c); metal += k * a_; rough += k * b_
    open_ = sum((x == PLATE) for x in kinds) / 5
    solid = np.zeros((len(q), 3))
    for m, (c, _, _) in STUFF.items():
        if m != PLATE:
            solid += (sum((x == m) for x in kinds) / 5)[:, None] * np.array(c)
    X = q.copy(); X[:, 0] = np.abs(X[:, 0])
    bump = np.zeros((len(q), 3))
    # the weave of the suit: small six-sided cells along each limb, a seam down the side
    c = np.nonzero(mat == CLOTH)[0]
    if len(c):
        L = (TORSO, UPPER, FORE, THIGH, SHIN)
        def cells(Y):
            got = [l(Y) for l in L]
            D = np.stack([l.body(g_) for l, g_ in zip(L, got)])
            i = first if first is not None else D.argmin(0)
            s = np.choose(i, [g_[1] * l.r for l, g_ in zip(L, got)]); t_ = np.choose(i, [g_[2] for g_ in got])
            a_ = .0092
            y = t_ / (a_ * .866); row = np.floor(y); x = s / a_ + .5 * (row % 2)
            fx, fy = x - np.floor(x) - .5, y - row - .5
            r = np.maximum(np.abs(fx) * .866 + np.abs(fy) * .5, np.abs(fy) * .93)
            return i, np.clip((.47 - r) / .12, 0, 1), s, t_, i
        first = None
        first, h0, s, t_, i = cells(X[c])
        e = .0009
        grad = np.stack([(cells(X[c] + e * k)[1] - h0) / e for k in np.eye(3, dtype=np.float32)], 1) * .00042
        grad[:, 0] *= np.where(q[c, 0] < 0, -1, 1)
        bump[c] = grad
        col[c] *= (.80 + .28 * h0)[:, None]
    c = mat == STRAP
    col[c] *= (.86 + .2 * (np.sin((X[c, 1] + X[c, 0] * .4) * 2 * np.pi / .006) > 0))[:, None]
    col *= (.93 + .14 * n1)[:, None]
    rough = np.clip(rough + (n1 - .5) * .16 * (mat != GLASS) + (n2 - .5) * .08 * (mat != GLASS), .04, 1)
    alpha = np.ones(len(q))
    hard = np.isin(mat, (PLATE, DARK, ACCENT))
    wear = np.clip((edge - .20) * 2.6 + (n2 - .60) * 1.5 + (n3 - .55) * .7, 0, 1) * hard
    scratch = np.clip((noise(q @ np.array([[1, .3, 0], [0, .12, .9], [.2, .05, .2]], np.float32).T, .010, 5) - .80) * 9, 0, 1) * hard * np.clip((n3 - .45) * 4, 0, 1) * .6
    dirt = np.clip((1 - ao) * 1.05 + (n1 - .62) * .35 + np.clip(.30 - q[:, 1], 0, .3) * 1.2 * n1, 0, .92)
    dirt = np.where((mat == GLASS) | (mat == GLOW) | (mat == LAMP), 0, dirt)
    paint = mat == PLATE
    grime = v(.09, .08, .072)
    wear = np.maximum(wear, scratch)
    # paint: only what lies over it is written down
    over = np.clip(np.maximum(wear * .85, dirt * .78), 0, 1)
    rest = 1 - open_
    alpha = np.where(paint | (open_ > 0) & hard, over * open_ + rest, 1.0)
    lay = grime * (1 - wear[:, None]) + v(.50, .50, .51) * wear[:, None]
    k = paint
    col[k] = ((lay * (over * open_)[:, None] + solid) / np.maximum(over * open_ + rest, 1e-3)[:, None])[k]
    alpha[~paint] = 1
    o = ~paint
    col[o] = col[o] * (1 - dirt[o, None] * .75) + grime * .5 * dirt[o, None] * .75
    k = o & hard
    col[k] = col[k] * (1 - wear[k, None] * .75) + v(.46, .46, .48) * wear[k, None] * .75
    metal = np.where(hard, np.maximum(metal, wear * .85), metal)
    rough = np.where(hard, rough * (1 - wear * .25) + dirt * .22, rough + dirt * .12 * (mat != GLASS))
    glow = sum(np.isin(x, (GLOW, LAMP)) for x in kinds) / 5
    N = g - bump * (~lost)[:, None]
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    B = np.cross(n, t) * sgn[:, None]
    tn = np.stack([(N * t).sum(1), (N * B).sum(1), np.maximum((N * n).sum(1), .08)], 1)
    tn /= np.linalg.norm(tn, axis=1, keepdims=True)
    return np.concatenate([col, alpha[:, None], tn * .5 + .5, metal[:, None], rough[:, None], glow[:, None], mat[:, None]], 1).astype(np.float32)


def tangents(P, T, N, U):
    a, b, c = (P[T[:, k]] for k in range(3))
    ua, ub, uc = (U.reshape(-1, 3, 2)[:, k] for k in range(3))
    e1, e2, d1, d2 = b - a, c - a, ub - ua, uc - ua
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    s = np.where(np.abs(det) < 1e-14, 1, det)
    t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / s[:, None]
    bi = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / s[:, None]
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-12
    key = np.concatenate([T.reshape(-1, 1), np.round(U * 65536).astype(np.int64)], 1)  # corners that share point and place in the picture share a direction
    _, i = np.unique(key, axis=0, return_inverse=True); i = i.ravel()
    t3 = np.repeat(t, 3, 0)
    area = np.repeat(np.linalg.norm(np.cross(e1, e2), axis=1), 3)
    tot = np.stack([np.bincount(i, t3[:, k] * area) for k in range(3)], 1)[i]
    tot -= N * (tot * N).sum(1, keepdims=True)
    tot /= np.linalg.norm(tot, axis=1, keepdims=True) + 1e-12
    n = np.cross(e1, e2)
    hand = np.where((np.cross(n, t) * bi).sum(1) < 0, -1.0, 1.0)
    return tot, np.repeat(hand, 3)


def maps(src, out, side):
    from pilot_bake060 import spread
    m = np.load(src)
    P, T, N, U = m["P"].astype(np.float64), m["T"], m["N"].astype(np.float64), m["U"].astype(np.float64)
    tan, hand = tangents(P, T, N, U)
    uv = U.reshape(-1, 3, 2) * side - .5
    own = np.full(side * side, -1, np.int32); bary = np.zeros((side * side, 3), np.float32)
    for grow in (1.2, 0):  # first a rim round each triangle, then the triangle itself over it
        for f, t in enumerate(uv):
            lo, hi = np.maximum(np.ceil(t.min(0) - grow), 0).astype(int), np.minimum(np.floor(t.max(0) + grow), side - 1).astype(int)
            if (hi < lo).any():
                continue
            x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            x, y = x.ravel(), y.ravel()
            (ax, ay), (bx, by), (cx, cy) = t
            det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            if abs(det) < 1e-9:
                continue
            w0 = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / det
            w1 = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / det
            w = np.stack([w0, w1, 1 - w0 - w1], 1)
            tall = abs(det) / np.array([np.hypot(bx - cx, by - cy), np.hypot(cx - ax, cy - ay), np.hypot(ax - bx, ay - by)])
            ok = (w * tall >= -grow - 1e-6).all(1)
            at = y[ok] * side + x[ok]
            if grow:
                free = own[at] < 0
                at, w = at[free], w[ok][free]
            else:
                w = w[ok]
            own[at], bary[at] = f, w
    at = np.nonzero(own >= 0)[0]
    f, w = own[at], bary[at][:, :, None]
    w = np.clip(w, 0, 1); w /= w.sum(1, keepdims=True)
    mix = lambda q: (q.reshape(-1, 3, 3)[f] * w).sum(1)
    p, n, t = mix(P[T].reshape(-1, 3)), mix(N), mix(tan)
    long = np.linalg.norm(n, axis=1, keepdims=True)
    n = np.where(long > .05, n / np.maximum(long, 1e-9), N.reshape(-1, 3, 3)[f][:, 0])
    t -= n * (t * n).sum(1, keepdims=True); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-12
    s = hand.reshape(-1, 3)[f][:, 0]
    order = np.lexsort((p[:, 2], np.floor(p[:, 0] / .07), np.floor(p[:, 1] / .07)))
    cut = np.array_split(order, max(6, len(at) // 4500))
    got = np.concatenate(spread(pixel, [(p[c], n[c], t[c], s[c]) for c in cut], chunk=1))
    img = np.zeros((side * side, 11), np.float32); img[:, 4:7] = (.5, .5, 1); img[:, 8] = .6; img[:, 3] = 1
    full = np.zeros(side * side, bool); full[at] = True
    img[at[order]] = got
    img, full = img.reshape(side, side, -1), full.reshape(side, side)
    for _ in range(6):  # bleed over the seams
        for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            r, fr = np.roll(img, d, ax), np.roll(full, d, ax)
            k = fr & ~full
            img[k] = r[k]; full = full | k
    np.savez(out, img=img)
    print("MAPS", side, "pixels", len(at), "of", side * side, "stuff", np.bincount(got[:, 10].astype(int)).tolist(), flush=True)
