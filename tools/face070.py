"""The face behind a pilot's visor: a distance field, a mesh with bones for eyes, lids, brows and jaw, one small picture, and the clear visor. Own work, no foreign model in it.
blender -b --factory-startup --python-exit-code 1 -P tools/face070.py [-- out_folder]        out_folder: pictures to look at
Metres, axes and places of the pilot at rest (tools/pilot_field060.py): +x the pilot's right, +y up, -z the front. Writes src/client/PilotFaceMesh.luau.
The picture holds three masks instead of colours, so that every pilot can have another skin, another hair and other eyes: how light, how red, how much hair."""
import bpy, sys, math, base64, struct
import numpy as np
import openvdb
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pilot_field060 import smin, smax, ellipsoid, capsule, polygon, deg, v, HEAD, VISOR, OPEN

EYE, BALL = v(.0315, 1.7205, -.0700), .0125
SIZE = 256                                   # the picture: the face from the front on the left, an eye and plain fields on the right
LOW, HIGH, WIDE = 1.600, 1.856, .096         # what of the head it covers: 1 mm a pixel, x from -WIDE to WIDE
ORDER = ["Head", "Jaw", "EyeR", "EyeL", "LidR", "LidL", "BrowR", "BrowL"]
REST = {"Head": v(0, 1.615, .008), "Jaw": v(0, 1.690, .012), "EyeR": EYE, "EyeL": EYE * v(-1, 1, 1), "LidR": EYE, "LidL": EYE * v(-1, 1, 1), "BrowR": v(.030, 1.742, -.080), "BrowL": v(-.030, 1.742, -.080)}


def slit(x, y):  # below 0 between the lids; the outer corner lies a little higher
    u = (x - EYE[0]) / .0142
    up, low = .0050 * np.clip(1 - np.abs(u) ** 2.2, 0, 1), .0042 * np.clip(1 - np.abs(u) ** 2.4, 0, 1)
    h = y - EYE[1] - .0012 * u
    return np.maximum(np.maximum(h - up, -h - low), (np.abs(u) - 1) * .012)


def face(P):
    x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]
    Q = np.stack([x, y, z], 1)
    d = ellipsoid(Q, v(0, 1.752, .014), v(.0735, .090, .094))
    d = smin(d, ellipsoid(Q, v(0, 1.700, -.026), v(.060, .080, .062)), .030)
    d = smin(d, capsule(Q, v(.050, 1.672, -.002), v(.016, 1.632, -.060), .014, .013), .034)       # the jaw
    d = smin(d, ellipsoid(Q, v(0, 1.6275, -.0720), v(.0175, .0125, .0140)), .018)                  # chin
    d = smin(d, ellipsoid(Q, v(.0420, 1.6985, -.0610), v(.0200, .0120, .0160)), .020)              # cheekbone
    d = smin(d, ellipsoid(Q, v(.0220, 1.6700, -.0690), v(.0200, .0180, .0150)), .020)              # beside the mouth
    d = smin(d, capsule(Q, v(.010, 1.7395, -.0850), v(.043, 1.7410, -.0690), .0060, .0050), .016)  # brow
    d = smax(d, -ellipsoid(Q, v(.0310, 1.7215, -.0960), v(.0185, .0125, .0150)), .012)             # the hollow of the eye
    d = smin(d, capsule(Q, v(0, 1.7330, -.0830), v(0, 1.7000, -.1010), .0062, .0075), .014)        # nose
    d = smin(d, ellipsoid(Q, v(0, 1.6930, -.1040), v(.0092, .0080, .0095)), .008)
    d = smin(d, ellipsoid(Q, v(.0098, 1.6905, -.0945), v(.0068, .0062, .0085)), .005)
    d = smax(d, -ellipsoid(Q, v(.0062, 1.6858, -.0985), v(.0032, .0030, .0052)), .002)             # nostril
    d = smax(d, -capsule(Q, v(0, 1.6810, -.0985), v(0, 1.6740, -.0975), .0022, .0026), .004)       # below the nose
    bow = .0014 * np.exp(-((x - .006) / .004) ** 2)
    d = smin(d, capsule(Q, v(0, 1.6675, -.0880), v(.0215, 1.6625, -.0765), .0046, .0016), .004) - bow * np.exp(-((y - 1.6690) / .003) ** 2) * (z < -.06)
    d = smin(d, capsule(Q, v(0, 1.6572, -.0870), v(.0185, 1.6605, -.0765), .0052, .0018), .004)
    line = 1.6622 - .0012 * np.clip(1 - x / .012, 0, 1) + .0020 * np.clip((x - .016) / .010, 0, 1)
    d = d + .0016 * np.exp(-((y - line) / .0016) ** 2) * np.clip((.0245 - x) / .004, 0, 1) * (z < -.06)
    d = np.where(z < -.055, np.maximum(d, np.minimum(np.minimum(.0008 - np.abs(y - line), .0205 - x), d + .010)), d)  # the lips are two: the gap goes through
    # lids: a skin over the ball, open where the eye looks out
    c = np.linalg.norm(Q - EYE, axis=1)
    lid = smax(c - BALL - .0021, z - EYE[2] - .001, .002)
    d = smin(d, lid, .004)
    s = slit(x, y)
    d = np.where(z < EYE[2] - .002, np.maximum(d, np.minimum(-s, c - BALL + .0010 + 0 * s)), d)
    d = np.where((z < EYE[2] - .002) & (s < 0), np.maximum(d, BALL - .0006 - c), d)
    fold = np.exp(-((y - EYE[1] - .0100 + .16 * np.abs(x - EYE[0])) / .0011) ** 2) * (np.abs(x - EYE[0]) < .014) * (z < -.06)
    return d + .0009 * fold


def hoodedge(x, y):  # a cloth cap leaves the face free: below 0 is face
    return np.sqrt((x / .0610) ** 2 + (np.where(y > 1.700, (y - 1.700) / .0690, (y - 1.700) / .0880)) ** 2) - 1


def hood(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    d = smin(ellipsoid(P, v(0, 1.750, .014), v(.0790, .0960, .0990)), ellipsoid(P, v(0, 1.690, -.018), v(.0700, .0880, .0660)), .03)
    o = hoodedge(x, y) * .06
    cut = np.maximum(-o - 0, z + .012)
    d = smax(d, -np.where(z < -.004, o, 1.0) - .000, .003) if False else np.where(z < -.004, smax(d, -o, .004), d)
    seam = np.minimum(np.abs(x), np.abs(o - .011) + (z > -.004) * 1.0)
    return d + .0010 * np.exp(-(seam / .0009) ** 2)


def visor(P):
    d = ellipsoid(P, VISOR, v(.106, .108, .128))
    d = smax(d, np.abs(P[:, 0]) * .40 - (P[:, 2] - VISOR[2]) * .90 - .1100, .02)
    d = smax(d, (P[:, 1] - 1.735) * .42 - (P[:, 2] - VISOR[2]) * .90 - .1085, .012)
    a = np.arctan2(P[:, 0], -(P[:, 2] - .01))
    return smax(d, polygon(a * .122, P[:, 1], [(deg(x) * .122, y) for x, y in OPEN]) - .009, .003)


def mesh(field, lo, hi, h, name, target, keep=None):
    n = 16
    a, b = np.floor(np.array(lo) / (n * h)).astype(int), np.ceil(np.array(hi) / (n * h)).astype(int)
    g = openvdb.FloatGrid(4 * h); g.gridClass = openvdb.GridClass.LEVEL_SET
    cell = np.stack(np.meshgrid(*[np.arange(n)] * 3, indexing="ij"), -1).reshape(-1, 3)
    for i in range(a[0], b[0]):
        for j in range(a[1], b[1]):
            for k in range(a[2], b[2]):
                o = np.array([i, j, k]) * n
                mid = field(((o + n / 2)[None] * h).astype(np.float32))[0]
                if mid > n * h * 1.2: continue
                if mid < -n * h * 1.2:
                    g.fill(tuple(int(q) for q in o), tuple(int(q) + n - 1 for q in o), -4 * h, False); continue
                d = np.clip(field(((o + cell) * h).astype(np.float32)), -4 * h, 4 * h).astype(np.float32).reshape(n, n, n)
                g.copyFromArray(np.ascontiguousarray(d), ijk=tuple(int(q) for q in o))
    P, Q = g.convertToQuads(isovalue=0)
    P = P * h
    # onto the shape
    e = np.array([(1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)], np.float32)
    for _ in range(2):
        g_ = sum(field((P + q * .0004).astype(np.float32))[:, None] * q for q in e); g_ /= np.linalg.norm(g_, axis=1, keepdims=True) + 1e-9
        P = P - g_ * np.clip(field(P.astype(np.float32)), -.001, .001)[:, None] * .8
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(P)); me.vertices.foreach_set("co", P.astype(np.float32).ravel())
    me.loops.add(Q.size); me.loops.foreach_set("vertex_index", Q.ravel().astype(np.int32))
    me.polygons.add(len(Q)); me.polygons.foreach_set("loop_start", np.arange(0, Q.size, 4, dtype=np.int32))
    me.update(calc_edges=True); me.validate()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    for q in bpy.context.scene.objects: q.select_set(q == o)
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = target / (2 * len(Q)); m.use_collapse_triangulate = True
    if keep is not None:
        w = o.vertex_groups.new(name="keep"); k = np.clip(keep(P), 0, 1)
        for s in np.unique(np.round(k, 1)):
            w.add(np.nonzero(np.round(k, 1) == s)[0].tolist(), float(s), "REPLACE")
        m.vertex_group, m.vertex_group_factor, m.invert_vertex_group = "keep", 1.0, True
    bpy.ops.object.modifier_apply(modifier="d")
    me.shade_smooth()
    co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    T = np.empty(len(me.polygons) * 3, np.int32); me.loops.foreach_get("vertex_index", T); T = T.reshape(-1, 3)
    # the normals of the field, not of the few triangles
    N = sum(field((co + q * .0006).astype(np.float32))[:, None] * q for q in e); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    A, B, C = co[T[:, 0]], co[T[:, 1]], co[T[:, 2]]
    turn = np.einsum("ij,ij->i", np.cross(B - A, C - A), N[T].sum(1)) < 0
    T[turn] = T[turn][:, ::-1]
    bpy.data.objects.remove(o)
    print("FACE", name, len(T), "triangles", len(co), "points", flush=True)
    return co, T, N


P_, T_, N_, U_, W_ = [], [], [], [], []


def add(P, T, N, U, W):
    T_.append(T + sum(len(p) for p in P_)); P_.append(P); N_.append(N); U_.append(U); W_.append(W)


def front(P):
    return np.stack([(P[:, 0] + WIDE) / .256, (HIGH - P[:, 1]) / .256], 1)


def one(n, a, b=0, s=1.0):
    w = np.zeros((n, 3), np.float32); w[:] = (a, b, s)
    return w


soft = lambda q: np.clip(q, 0, 1) ** 2 * (3 - 2 * np.clip(q, 0, 1))
PLAIN = {"hood": (.80, .56), "rim": (.80, .69), "hair": (.80, .82), "inside": (.80, .94), "teeth": (.80, .32)}

near = lambda P: np.maximum.reduce([np.exp(-(np.hypot(np.abs(P[:, 0]) - EYE[0], P[:, 1] - EYE[1]) / .016) ** 4) * (P[:, 2] < -.05), .8 * np.exp(-(np.hypot(P[:, 0] / 1.6, P[:, 1] - 1.6625) / .014) ** 4) * (P[:, 2] < -.05),
                                    .7 * np.exp(-(np.hypot(P[:, 0], P[:, 1] - 1.695) / .016) ** 4) * (P[:, 2] < -.05), np.full(len(P), .15)])
P, T, N = mesh(face, (-.085, 1.590, -.120), (.085, 1.850, .115), .0010, "Face", 9000, near)
seen = (hoodedge(P[:, 0], P[:, 1]) < .16) & (P[:, 2] < .0)   # what the cap hides need not be there
T = T[seen[T].all(1)]
used = np.unique(T); back = np.full(len(P), -1); back[used] = np.arange(len(used)); P, N, T = P[used], N[used], back[T]
W = one(len(P), 0)
right = P[:, 0] > 0
x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]
c = np.linalg.norm(np.stack([x, y, z], 1) - EYE, axis=1)
seam = 1.6622 - .0012 * np.clip(1 - x / .012, 0, 1) + .0020 * np.clip((x - .016) / .010, 0, 1)
corner = .5 * soft((x - .009) / .0115)  # the lips turn round their corners
jaw = np.where(x < .0205, np.where(y < seam, 1 - corner, corner * soft(1 - (y - seam) / .010)), soft((seam - y) / .016 + .5)) * soft((-z + .030) / .04)
brow = soft(1 - np.abs(y - 1.7435) / .013) * soft((-z - .045) / .02) * soft(1.35 - np.abs(x - .028) / .022)
for k, (bone, w) in enumerate(((1, jaw), (None, brow * .9))):
    i = w > .02
    b = np.full(len(P), bone) if bone else np.where(right, 6, 7)
    W[i] = np.stack([b[i], np.zeros(i.sum()), w[i]], 1)
add(P, T, N, front(P), W)
for s, rows in ((1, ((1.6700, -.0740), (1.6590, -.0755))), (-1, ((1.6625, -.0735), (1.6530, -.0725)))):  # teeth: a band along the jaw, above and below
    Q, M = [], []
    for y_, z_ in rows:
        for k in range(9):
            a = -1 + k / 4; Q.append(v(.0170 * a, y_, z_ + .012 * a * a)); M.append(v(a * .7, 0, -1) / math.hypot(a * .7, 1))
    F_ = np.array([t for k in range(8) for t in ((k, k + 1, k + 10), (k, k + 10, k + 9))])
    turn = np.einsum("ij,ij->i", np.cross(np.array(Q)[F_[:, 1]] - np.array(Q)[F_[:, 0]], np.array(Q)[F_[:, 2]] - np.array(Q)[F_[:, 0]]), np.array(M)[F_].sum(1)) < 0
    F_[turn] = F_[turn][:, ::-1]
    add(np.array(Q, np.float32), F_, np.array(M, np.float32), np.tile(np.array(PLAIN["teeth"], np.float32), (18, 1)), one(18, 0 if s > 0 else 1))
Q = np.array([(x_, y_, -.066 + 14 * x_ * x_) for y_ in (1.684, 1.612) for x_ in np.linspace(-.026, .026, 7)], np.float32)
F_ = np.array([t for k in range(6) for t in ((k, k + 8, k + 1), (k, k + 7, k + 8))])
if np.cross(Q[F_[0, 1]] - Q[F_[0, 0]], Q[F_[0, 2]] - Q[F_[0, 0]])[2] > 0: F_ = F_[:, ::-1]
add(Q, F_, np.tile(v(0, 0, -1), (14, 1)), np.tile(np.array(PLAIN["inside"], np.float32), (14, 1)), one(14, 0))

for s in (1, -1):  # the balls: rings round the axis of sight, the pupil in the middle of their own field of the picture
    rows, many = [0, .10, .21, .34, .46, .52, .70, .95, 1.25, 1.6], 20
    Q, M, U = [], [], []
    for a in rows:
        for k in range(many):
            q = k / many * 2 * math.pi
            n = v(math.sin(a) * math.cos(q), math.sin(a) * math.sin(q), -math.cos(a))
            bulge = .0009 * max(0, 1 - (a / .52) ** 2)
            Q.append(EYE * v(s, 1, 1) + n * (BALL + bulge)); M.append(n); U.append((.875 + .118 * a / 1.6 * math.cos(q), .125 + .118 * a / 1.6 * math.sin(q)))
    F_ = [(i * many + k, i * many + (k + 1) % many, (i + 1) * many + (k + 1) % many) for i in range(len(rows) - 1) for k in range(many)] + [(i * many + k, (i + 1) * many + (k + 1) % many, (i + 1) * many + k) for i in range(len(rows) - 1) for k in range(many)]
    Q, M, F_ = np.array(Q, np.float32), np.array(M, np.float32), np.array(F_)
    A, B, C = Q[F_[:, 0]], Q[F_[:, 1]], Q[F_[:, 2]]
    area = np.linalg.norm(np.cross(B - A, C - A), axis=1); F_ = F_[area > 1e-12]
    turn = np.einsum("ij,ij->i", np.cross(Q[F_[:, 1]] - Q[F_[:, 0]], Q[F_[:, 2]] - Q[F_[:, 0]]), M[F_].sum(1)) < 0
    F_[turn] = F_[turn][:, ::-1]
    add(Q, F_, M, np.array(U, np.float32), one(len(Q), 2 if s > 0 else 3))


for s in (1, -1):
    Q, M, U = [], [], []
    for i in range(9):
        a = math.radians(27 + 74 * i / 8)
        for k in range(13):
            b = math.radians(-78 + 13 * k)
            n = v(math.sin(b), math.cos(b) * math.sin(a), -math.cos(b) * math.cos(a))
            Q.append(EYE * v(s, 1, 1) + n * (BALL + (.0013 if i else .0011))); M.append(n)
            U.append(PLAIN["hair"] if i == 0 else tuple(front(v(s * (EYE[0] - .004 + .010 * math.sin(b)), 1.7300 + .0006 * i, 0)[None])[0]))
    Q, M = np.array(Q, np.float32), np.array(M, np.float32)
    F_ = np.array([t for i in range(8) for k in range(12) for t in ((i * 13 + k, i * 13 + k + 1, i * 13 + k + 14), (i * 13 + k, i * 13 + k + 14, i * 13 + k + 13))])
    turn = np.einsum("ij,ij->i", np.cross(Q[F_[:, 1]] - Q[F_[:, 0]], Q[F_[:, 2]] - Q[F_[:, 0]]), M[F_].sum(1)) < 0
    F_[turn] = F_[turn][:, ::-1]
    add(Q, F_, M, np.array(U, np.float32), one(len(Q), 4 if s > 0 else 5))


def ribbon(points, wide, out, U, W, thick=.0008):
    """a flat strand with a ridge: three rows of points along its way, narrow at the end"""
    pts = np.array(points, np.float32); n = len(pts)
    way = np.gradient(pts, axis=0); way /= np.linalg.norm(way, axis=1, keepdims=True)
    o = np.array(out, np.float32); o = o - way * np.einsum("ij,ij->i", o, way)[:, None]; o /= np.linalg.norm(o, axis=1, keepdims=True)
    side = np.cross(way, o); w = np.array(wide)[:, None]
    Q = np.concatenate([pts - side * w, pts + o * thick, pts + side * w])
    M = np.concatenate([o - side * .7, o, o + side * .7]); M /= np.linalg.norm(M, axis=1, keepdims=True)
    F_ = []
    for r in (0, 1):
        for i in range(n - 1):
            a, b, c, d = r * n + i, r * n + i + 1, (r + 1) * n + i, (r + 1) * n + i + 1
            F_ += [(a, b, d), (a, d, c)]
    F_ = np.array(F_)
    turn = np.einsum("ij,ij->i", np.cross(Q[F_[:, 1]] - Q[F_[:, 0]], Q[F_[:, 2]] - Q[F_[:, 0]]), M[F_].sum(1)) < 0
    F_[turn] = F_[turn][:, ::-1]
    add(Q, F_, M, np.tile(np.array(U, np.float32), (len(Q), 1)), np.tile(np.array(W, np.float32), (len(Q), 1)))


def onface(x, y, off):  # the point of the skin before x, y
    z = np.full(1, -.125, np.float32)
    for _ in range(40): z = z + np.maximum(face(np.stack([np.full(1, x), np.full(1, y), z], 1).astype(np.float32)), 0) * .9
    return v(x, y, float(z[0]) - off)


for s in (1, -1):  # lashes on the edge of the upper lid
    U = np.linspace(-.96, .98, 11)
    line = [EYE * v(s, 1, 1) + v(s * u * .0140, .0050 * (1 - abs(u) ** 2.2) + .0012 * u + .0004, -math.sqrt(max(1e-6, (BALL + .0030) ** 2 - (u * .0140) ** 2 - (.005 * (1 - abs(u) ** 2.2)) ** 2))) for u in U]
    ribbon(line, .0011 * np.sin(np.linspace(.35, 2.9, 11)), [(0, .5, -1)] * 11, PLAIN["hair"], (0, 0, 1))
rng = np.random.default_rng(7)
for k in range(17):  # hair that has come out from under the cap
    a = -.030 + .062 * k / 16 + rng.uniform(-.002, .002)
    long, bend = rng.uniform(.016, .027) * (1.15 - 6 * abs(a - .006)), rng.uniform(.10, .55) + a * 9
    pts = []
    for i in range(6):
        u = i / 5
        pts.append(onface(a + long * bend * u * u + .004 * u, 1.7715 - 3.2 * a * a - long * u, .0024 + .0030 * math.sin(u * 2.6) + .0004 * (k % 3)))
    ribbon(pts, np.array([1, 1.05, .95, .75, .45, .06]) * rng.uniform(.0019, .0028), [(0, .25, -1)] * 6, PLAIN["hair"], (0, 0, 1))

P, T, N = mesh(hood, (-.09, 1.590, -.110), (.09, 1.860, .125), .0016, "Hood", 2600)
o = hoodedge(P[:, 0], P[:, 1])
rim = (o > -.10) & (o < .17) & (P[:, 2] < -.004)
keep = ~((o < -.04) & (P[:, 2] < -.010)) & (P[:, 2] < .075)  # what the helmet hides
T = T[keep[T].any(1)]
used = np.unique(T); back = np.full(len(P), -1); back[used] = np.arange(len(used)); T = back[T]; P, N, rim = P[used], N[used], rim[used]
add(P, T, N, np.where(rim[:, None], np.array(PLAIN["rim"]), np.array(PLAIN["hood"])).astype(np.float32), one(len(P), 0))
# the padding of the helmet behind it, seen from inside
n, m = 24, 12
Q, M = [], []
for i in range(m + 1):
    for k in range(n):
        a, b = .62 + (math.pi - .62) * i / m, k / n * 2 * math.pi  # round the axis to the front, open there
        d = v(math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), -math.cos(a))
        Q.append(HEAD + v(0, 0, .002) + d * v(.100, .120, .126)); M.append(-d)
F_ = np.array([t for i in range(m) for k in range(n) for t in ((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n), (i * n + k, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))])
Q, M = np.array(Q, np.float32), np.array(M, np.float32)
F_ = F_[np.linalg.norm(np.cross(Q[F_[:, 1]] - Q[F_[:, 0]], Q[F_[:, 2]] - Q[F_[:, 0]]), axis=1) > 1e-9]
turn = np.einsum("ij,ij->i", np.cross(Q[F_[:, 1]] - Q[F_[:, 0]], Q[F_[:, 2]] - Q[F_[:, 0]]), M[F_].sum(1)) < 0
F_[turn] = F_[turn][:, ::-1]
add(Q, F_, M, np.tile(np.array(PLAIN["inside"], np.float32), (len(Q), 1)), one(len(Q), 0))

# ---- the picture: r how light, g how red (lips, cheeks, the inside of a lid), b hair --------------------------------------------------------------
yy, xx = np.mgrid[0:SIZE, 0:SIZE]
X, Y = (xx + .5) * .001 - WIDE, HIGH - (yy + .5) * .001
ax = np.abs(X)
fine = rng.normal(0, 1, (SIZE, SIZE))
blur = lambda q, k: np.real(np.fft.ifft2(np.fft.fft2(q) * np.exp(-(np.fft.fftfreq(SIZE)[:, None] ** 2 + np.fft.fftfreq(SIZE)[None] ** 2) * k * k * 20)))
norm = lambda q: q / (q.std() + 1e-9)
light = .74 + .018 * norm(blur(fine, 1.0)) + .020 * norm(blur(rng.normal(0, 1, (SIZE, SIZE)), 6))
red = .16 + .03 * norm(blur(rng.normal(0, 1, (SIZE, SIZE)), 4))
hair = np.zeros((SIZE, SIZE))
g = lambda cx, cy, rx, ry, p=2: np.exp(-(((ax - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2) ** (p / 2))
light += -.20 * g(EYE[0], 1.7255, .019, .009) - .10 * g(EYE[0] - .004, 1.7095, .014, .005) - .12 * g(.013, 1.722, .006, .010) + .06 * g(0, 1.712, .004, .022) + .05 * g(.040, 1.7035, .014, .008) \
    + .05 * g(0, 1.762, .030, .016) - .08 * g(.0105, 1.6875, .006, .005) - .08 * g(0, 1.6500, .016, .0035) - .06 * g(.026, 1.6625, .004, .006) - .10 * np.clip((ax - .046) / .02, 0, 1) - .06 * np.clip((1.64 - Y) / .03, 0, 1)
red += .30 * g(.036, 1.697, .016, .012) + .22 * g(0, 1.694, .012, .009) + .10 * g(0, 1.628, .012, .010)
lipline = 1.6622 - .0012 * np.clip(1 - ax / .012, 0, 1) + .0020 * np.clip((ax - .016) / .010, 0, 1)
top = 1.6712 - .0010 * np.exp(-(ax / .0025) ** 2) - .0078 * np.clip(ax / .0240, 0, 1) ** 1.6
low = 1.6512 + .0100 * np.clip(ax / .0230, 0, 1) ** 2.0
lip = np.clip((np.minimum(top - Y, Y - low)) / .0016 + .5, 0, 1) * (ax < .0245)
red = red * (1 - lip) + lip * (.78 + .05 * norm(blur(fine, 1.2)))
light = light * (1 - lip) + lip * (.60 + .10 * g(0, 1.6555, .010, .0025))
light -= .42 * np.exp(-((Y - lipline) / .0011) ** 2) * (ax < .0235)
light -= .45 * g(.0062, 1.6865, .0030, .0020, 3)
s = np.where(ax < .07, slit(ax, Y), 1.0)
light -= .34 * np.exp(-((s - .0004) / .0011) ** 2)                                                          # the edge of the lids
red += .25 * np.exp(-((s - .0014) / .0016) ** 2) + .4 * np.exp(-(np.hypot(ax - .0176, Y - 1.7195) / .0022) ** 2)
light -= .16 * np.exp(-((Y - EYE[1] - .0104 + .16 * np.abs(ax - EYE[0])) / .0012) ** 2) * (np.abs(ax - EYE[0]) < .014)  # the fold above
u = (ax - .0125) / .0330
arch = 1.7400 + .0048 * np.clip(u, 0, 1) ** .8 - .0095 * np.clip(u - .62, 0, 1) ** 1.3
thick = .0036 * np.clip(1.05 - .80 * np.clip(u, 0, 1), 0, 1) * np.clip(.35 + 5 * u, .2, 1)
strand = .5 + .5 * np.sin((Y * 1.0 + (ax - .012) * -1.1) * 2600 + 2.5 * norm(blur(fine, 2.0)))
hair += np.clip((thick - np.abs(Y - arch)) / .0014 + .35, 0, 1) * (u > -.10) * (u < 1.03) * (.62 + .38 * strand)
beard = np.clip((1.676 - Y) / .018, 0, 1) * (1 - lip) * np.clip((ax - .010) / .02 + (Y < 1.650) * 1.0, .0, 1) + .55 * g(0, 1.6765, .017, .0045, 3)
stubble = np.clip(beard, 0, 1) * np.clip(.30 + .20 * norm(blur(fine, .7)), 0, 1)
eye = np.hypot(X * 1000 + 96 - .875 * 256 + .5, yy + .5 - .125 * 256) / (.118 * 256) * 1.6                    # the ball: the angle from the line of sight
field = xx >= 192
turnq = np.arctan2(yy + .5 - 32, xx + .5 - 224)
e_light = np.where(eye < .46, .55 + .16 * np.sin(turnq * 23 + 2 * np.sin(turnq * 5)) * (eye > .2) - .55 * np.exp(-((eye - .45) / .05) ** 2) + .15 * np.clip((yy - 30) / 12, 0, 1), .93 - .30 * np.clip((eye - .8) / .6, 0, 1))
e_light = np.where(eye < .20, .02, e_light)
pic = np.zeros((SIZE, SIZE, 4))
pic[..., 0], pic[..., 1], pic[..., 2], pic[..., 3] = light, red, hair, stubble
box = field & (yy < 64)
pic[box, 0], pic[box, 1], pic[box, 2], pic[box, 3] = e_light[box], np.where(eye < .46, 0, .06 + .20 * np.clip((eye - .75) / .5, 0, 1))[box], 0, np.where(eye < .47, 1, .5)[box]     # the last one tells iris from white
for k, (name, (cu, cv)) in enumerate(PLAIN.items()):
    r = field & (np.abs(yy - cv * 256) < 16)
    pic[r] = {"hood": (.30, 0, 0, 0), "rim": (.52, 0, 0, 0), "hair": (.5, 0, 1, 0), "inside": (.06, 0, 0, 0), "teeth": (.82, 0, 0, 0)}[name]
pic = np.clip(pic * 255 + .5, 0, 255).astype(np.uint8)
pic[..., :3] &= 0xFC  # two bits less: half the size, nobody sees it
pic[..., 3] &= 0xF0

# ---- out: src/client/MeshKnit.luau reads it, with a place in the picture for every point instead of a colour for every face ------------------------------
P, T, N, U, W = np.concatenate(P_), np.concatenate(T_), np.concatenate(N_), np.concatenate(U_), np.concatenate(W_)


def pack(P, T, N, U, W, span):
    q = np.round(N * 126).astype(np.int8); uniq, idx = np.unique(q, axis=0, return_inverse=True); idx = idx.ravel()[T]
    b = struct.pack("<HHH", len(P), len(uniq), len(T)) + np.round(P * 16384 / span).astype("<i2").tobytes()
    b += np.stack([W[:, 0], W[:, 1], np.round(W[:, 2] * 255)], 1).astype(np.uint8).tobytes() + uniq.tobytes() + T.astype("<u2").tobytes() + idx.astype("<u2").tobytes()
    b += np.round(np.clip(U, 0, 1) * 65535).astype("<u2").tobytes()
    print("FACE out", len(T), "triangles", len(P), "points", len(uniq), "normals", len(b) * 4 // 3 // 1024, "KB", flush=True)
    return base64.b64encode(b).decode()


P0 = P - HEAD  # small numbers: the steps are finer
G, GT, GN = mesh(visor, (-.125, 1.60, -.170), (.125, 1.83, .06), .0020, "Visor", 1500)
keep = (G[:, 2] < .012) & (np.einsum("ij,ij->i", GN, G - VISOR) > 0)
GT = GT[keep[GT].all(1)]; used = np.unique(GT); back = np.full(len(G), -1); back[used] = np.arange(len(used)); G, GN, GT = G[used], GN[used], back[GT]
import subprocess, tempfile
tmp = Path(tempfile.mkdtemp()) / "pic.bin"; tmp.write_bytes(pic.tobytes())
small = subprocess.run(["node", "-e", "const z=require('zlib');process.stdout.write(z.zstdCompressSync(require('fs').readFileSync(process.argv[1]),{params:{[z.constants.ZSTD_c_compressionLevel]:19}}).toString('base64'))", str(tmp)], capture_output=True, text=True, check=True).stdout
vec = lambda p: "V(%s)" % ", ".join(f"{c:.4f}".rstrip("0").rstrip(".") if abs(c) > 5e-5 else "0" for c in p)
(ROOT / "src/client/PilotFaceMesh.luau").write_text(f"""--!strict
-- Made by tools/face070.py, do not edit. The face behind the visor of a pilot, its bones, its picture of four masks and the clear glass. Own work, no foreign model in it.
local V = Vector3.new
return {{
    order = {{ {", ".join(f'"{b}"' for b in ORDER)} }},
    rest = {{ {", ".join(f"{b} = {vec(p - HEAD)}" for b, p in REST.items())} }} :: {{ [string]: Vector3 }}, -- from the middle of the helmet
    head = {vec(HEAD)}, visor = {vec(VISOR - HEAD)}, size = {SIZE},
    Face = "{pack(P0, T, N, U, W, .5)}", -- places in 1/16384 of half a metre
    Glass = "{pack(G - HEAD, GT, GN, front(G), one(len(G), 0), .5)}",
    Picture = "{small}", -- zstd, four masks a pixel: how light, how red, hair, stubble (in the eye: iris)
}}
""", encoding="utf8", newline="\n")
print("FACE picture", len(small) // 1024, "KB", flush=True)

# ---- pictures to look at ------------------------------------------------------------------------------------------------------------------------------
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if args:
    out = Path(args[0]); out.mkdir(parents=True, exist_ok=True)
    from face070_look import look
    look(out, P, T, N, U, W, G, GT, GN, pic / 255., ORDER, REST, ROOT)
