"""The people of the hangar as low meshes with bones, made from scratch on the body of the pilot.
  blender -b --factory-startup -P tools/worker060.py -- [picture.png]
Every garment is a closed shape of its own, so its rim is a clean edge without any picture; reflecting bands are cut in with planes.
Writes src/client/WorkerMesh.luau: places, corner normals, bones and one colour number a face. The colours come from the trade at run time.
"""
import bpy, bmesh, sys, math, base64, struct
import numpy as np
import openvdb
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pilot_field060 import *

ROOT = Path(__file__).resolve().parents[1]
SUIT, VEST, BAND, HAT, SKIN, GLOVE, BOOT, BELT, PANE, HAIR, PATCH = range(11)
BONES = ["Hip", "Chest", "Head", "ArmL", "ForeL", "HandL", "LegL", "ShinL", "FootL", "ArmR", "ForeR", "HandR", "LegR", "ShinR", "FootR"]
UP = {"Hip": None, "Chest": "Hip", "Head": "Chest"}
AT = {b: JOINTS[b] for b in BONES}
AT["Chest"], AT["Head"] = v(0, 1.17, .005), v(0, 1.56, .012)
body = Field.__new__(Field)


def got(P):
    return {id(l): l(P) for l in (TORSO, UPPER, FORE, THIGH, SHIN)}


def cut(d, *out):
    for o in out:
        d = smax(d, o, .006)
    return d


def trousers(P):
    g = got(P)
    t = smin(TORSO.body(g[id(TORSO)]), ellipsoid(P, v(.074, .945, .052), v(.090, .098, .078)), .06)
    leg = smin(THIGH.body(g[id(THIGH)]) - .014, SHIN.body(g[id(SHIN)]) - .020 - .010 * np.clip((.24 - P[:, 1]) / .08, 0, 1), .03)
    leg = smin(leg, capsule(P, v(.118, .30, .004), v(.124, .15, .010), .058, .066), .03)  # wide where it falls on the boot
    d = smin(t - .008, leg, .035)
    d = smin(d, box(P, v(.196, .70, .01), v(.022, .085, .060), .015), .012)  # the pocket on the thigh
    return cut(d, P[:, 1] - 1.05, .125 - P[:, 1])


def sleeves(P, grow=.014):
    g = got(P)
    d = smin(UPPER.body(g[id(UPPER)]) - grow, FORE.body(g[id(FORE)]) - grow - .004, .03)
    d = smin(d, ellipsoid(P, ARM + v(.004, -.004, 0), v(.074, .074, .074)), .04)
    q = (P - WRIST) @ FD
    return cut(d, q + .012, .10 - P[:, 0])


def trunk(P, grow=.024, low=.90, high=1.545):
    g = got(P)
    d = smin(TORSO.body(g[id(TORSO)]), capsule(P, v(.045, 1.525, .028), v(.150, 1.480, .016), .046, .046), .045) - grow
    d = smin(d, box(P, v(0, .98, .01), v(.170, .09, .125), .08), .05)
    neck = np.sqrt(P[:, 0] ** 2 + (P[:, 2] + .012) ** 2) - .072 + (1.56 - P[:, 1]) * .55
    return cut(d, P[:, 1] - high, low - P[:, 1], P[:, 0] - .205, -neck)


def collar(P):
    q = np.sqrt(P[:, 0] ** 2 + (P[:, 2] - .012) ** 2)
    return smax(np.abs(q - .080 - (P[:, 1] - 1.53) * .10) - .009, np.abs(P[:, 1] - 1.545 - P[:, 2] * .25) - .028, .008)


def belt(P):
    g = got(P)
    d = smax(TORSO(P)[0] - .036, np.abs(P[:, 1] - 1.035) - .024, .008)
    d = np.minimum(d, box(P, v(.178, .985, .045), v(.034, .062, .050), .014))     # pouches: spanners, bolts
    d = np.minimum(d, box(P, v(.120, .985, .135), v(.046, .055, .030), .012))
    return np.minimum(d, box(P, v(0, 1.035, -.150), v(.032, .026, .010), .005))


def gloves(P):
    q = (P - WRIST) @ FD
    d = body.hand(P) - .004
    return np.minimum(d, smax(FORE(P)[0] - .021, np.abs(q + .012) - .030, .006))


def boots(P):
    d = body.boot(P) - .006
    d = smin(d, capsule(P, v(.125, .19, .020), v(.127, .08, .012), .052, .052), .03)
    d = smin(d, ellipsoid(P, v(.133, .052, -.120), v(.052, .056, .088)), .03)
    s = smax(box(P, v(.130, .014, -.055), v(.056, .018, .150), .014), 0 * P[:, 0] - 1, .001)
    return cut(np.minimum(d, s), .002 - P[:, 1], P[:, 1] - .215)


def face(P):
    d = ellipsoid(P, v(0, 1.735, .004), v(.079, .098, .100))
    d = smin(d, ellipsoid(P, v(0, 1.668, -.032), v(.056, .062, .066)), .045)
    d = smin(d, capsule(P, v(0, 1.71, -.098), v(0, 1.688, -.112), .010, .015), .020)       # nose
    d = smin(d, box(P, v(0, 1.738, -.082), v(.050, .010, .014), .008), .022)              # brow
    d = smin(d, capsule(P, v(0, 1.52, .022), v(0, 1.64, .008), .058, .054), .03)           # neck
    return smin(d, ellipsoid(P, v(.080, 1.700, .012), v(.012, .030, .020)), .010)          # ears


def glasses(P):
    d = smax(ellipsoid(P, v(0, 1.712, -.010), v(.086, .055, .108)), np.abs(P[:, 1] - 1.712) - .019, .006)
    return cut(d, P[:, 2] + .035)


def hat(P):
    c = v(0, 1.752, .010)
    d = ellipsoid(P, c, v(.118, .128, .142))
    ridge = np.clip((.026 - np.abs(P[:, 0])) / .010, 0, 1)
    d = smax(d - .007 * ridge, 1.752 - P[:, 1] - .10 * np.clip(P[:, 2], -.1, .1) * .3, .006)
    q = np.sqrt((P[:, 0] / .128) ** 2 + ((P[:, 2] + .012 + .022 * (P[:, 2] < 0)) / .178) ** 2) - 1
    rim = smax(q * .128, np.abs(P[:, 1] - 1.753 - .06 * np.clip(P[:, 2], -.2, 0)) - .0075, .005)
    return np.minimum(d, rim)


def muffs(P):
    d = ellipsoid(P, v(.100, 1.700, .014), v(.024, .042, .034))
    arc = np.sqrt(P[:, 0] ** 2 + (P[:, 1] - 1.752) ** 2)
    return d


def mask(P):  # the welder's: a bent plate before the face, turned down
    d = np.abs(ellipsoid(P, v(0, 1.690, .02), v(.112, .150, .168))) - .007
    q = polygon(P[:, 0], P[:, 1], [(-.105, 1.785), (.105, 1.785), (.100, 1.66), (.062, 1.575), (-.062, 1.575), (-.100, 1.66)])
    d = smax(smax(d, q, .008), P[:, 2] + .015, .006)
    return np.minimum(d, box(P, v(0, 1.722, -.150), v(.060, .036, .014), .006))


def window(P):
    return box(P, v(0, 1.722, -.162), v(.048, .025, .007), .003)


def cap(P):
    return cut(ellipsoid(P, v(0, 1.742, .012), v(.096, .110, .120)), 1.728 - P[:, 1] - P[:, 2] * .3)


def apron(P):
    g = got(P)
    d = smax(TORSO(P)[0] - .034, P[:, 2] + .02, .01)
    bow = .142 - P[:, 0] ** 2 * 1.6 + np.clip(1.0 - P[:, 1], 0, 1) * .05
    low = np.abs(P[:, 2] + bow) - .009
    d = np.where(P[:, 1] > .98, np.minimum(d, low + np.clip(P[:, 1] - 1.0, 0, 1)), low)
    w = polygon(P[:, 0], P[:, 1], [(-.085, 1.42), (.085, 1.42), (.135, 1.16), (.150, 1.0), (.165, .58), (-.165, .58), (-.150, 1.0), (-.135, 1.16)])
    return smax(d, w, .008)


def hood(P):
    d = ellipsoid(P, v(0, 1.715, .010), v(.118, .148, .138))
    d = smin(d, capsule(P, v(0, 1.50, .02), v(0, 1.62, .01), .112, .092), .05)
    return cut(d, 1.500 - P[:, 1])


def shield(P):
    d = ellipsoid(P, v(0, 1.712, -.012), v(.104, .092, .134))
    return cut(d, polygon(P[:, 0], P[:, 1], [(-.082, 1.772), (.082, 1.772), (.090, 1.70), (.060, 1.645), (-.060, 1.645), (-.090, 1.70)]), P[:, 2] + .04)


def pack(P):
    d = box(P, v(0, 1.30, .185), v(.110, .165, .050), .025)
    d = smin(d, capsule(P, v(.060, 1.16, .232), v(.060, 1.42, .232), .036, .036), .012)
    return smin(d, capsule(P, v(.045, 1.47, .175), v(.035, 1.60, .125), .016, .016), .01)


# what somebody wears: shape, colour, how many triangles near by, bone (None: cloth, shared between two)
LOOKS = {
    "Crew": [(trousers, SUIT, 330, None), (sleeves, SUIT, 300, None), (trunk, VEST, 330, None), (collar, VEST, 60, "Chest"), (belt, BELT, 150, "Hip"), (gloves, GLOVE, 200, None), (boots, BOOT, 170, None),
             (face, SKIN, 260, "Head"), (glasses, PANE, 44, "Head"), (hat, HAT, 190, "Head"), (muffs, PATCH, 56, "Head")],
    "Welder": [(trousers, SUIT, 330, None), (lambda P: sleeves(P, .018), VEST, 300, None), (trunk, SUIT, 330, None), (collar, SUIT, 60, "Chest"), (apron, VEST, 150, None), (belt, BELT, 110, "Hip"), (gloves, GLOVE, 200, None), (boots, BOOT, 170, None),
               (face, SKIN, 170, "Head"), (mask, HAT, 130, "Head"), (window, PANE, 12, "Head"), (cap, HAIR, 90, "Head")],
    "Suit": [(lambda P: trousers(P) - .006, VEST, 330, None), (lambda P: sleeves(P, .024), VEST, 300, None), (lambda P: trunk(P, .030, .92), VEST, 300, None), (belt, BELT, 90, "Hip"), (gloves, GLOVE, 200, None), (boots, BOOT, 170, None),
             (hood, HAT, 210, "Head"), (shield, PANE, 60, "Head"), (pack, PATCH, 170, "Chest")],
}
# bands: garment, axis, from, to, only where
STRIPES = {
    "Crew": {VEST: [("y", 1.105, 1.150), ("y", 1.270, 1.315), ("x", .078, .122, 1.315)], SUIT: [("leg", .36, .41), ("arm", .13, .17)]},
    "Welder": {SUIT: [("leg", .36, .41)]},
    "Suit": {VEST: [("y", 1.19, 1.235), ("leg", .33, .385), ("arm", .12, .165)]},
}


def surface(shape, h=.0055):
    lo, hi = np.floor(v(-.80, -.02, -.30) / h).astype(int), np.ceil(v(.80, 1.94, .32) / h).astype(int)
    half = [np.arange(0, hi[0] + 1), np.arange(lo[1], hi[1] + 1), np.arange(lo[2], hi[2] + 1)]
    coarse = [a[::6] for a in half]
    C = np.stack(np.meshgrid(*coarse, indexing="ij"), -1).reshape(-1, 3).astype(np.float32) * h
    near = np.abs(shape(C)) < h * 6 * 1.5 + .02
    full = np.full((len(half[0]), len(half[1]), len(half[2])), 4 * h, np.float32)
    inside = shape(C) < 0
    n = np.array(np.unravel_index(np.arange(len(C)), [len(c) for c in coarse])).T * 6
    grid = np.stack(np.meshgrid(*[np.arange(6)] * 3, indexing="ij"), -1).reshape(-1, 3)
    for i in np.nonzero(~near & inside)[0]:
        a = n[i]; full[a[0]:a[0] + 6, a[1]:a[1] + 6, a[2]:a[2] + 6] = -4 * h
    ids = (n[near][:, None, :] + grid[None]).reshape(-1, 3)
    ids = ids[(ids < np.array(full.shape)).all(1)]
    P = (ids + np.array([0, lo[1], lo[2]])).astype(np.float32) * h
    d = np.concatenate([shape(q) for q in np.array_split(P, max(1, len(P) // 60000))])
    full[ids[:, 0], ids[:, 1], ids[:, 2]] = np.clip(d, -4 * h, 4 * h)
    both = np.concatenate([full[:0:-1], full], 0)
    g = openvdb.FloatGrid(4 * h); g.gridClass = openvdb.GridClass.LEVEL_SET
    g.copyFromArray(np.ascontiguousarray(both), ijk=(-(full.shape[0] - 1), int(lo[1]), int(lo[2])))
    P, Q = g.convertToQuads(isovalue=0)
    return P * h, Q


sys.modules.setdefault("__main__", sys.modules[__name__])
SEG = [("Hip", "Chest", v(0, 1.13, 0), v(0, 1, 0), .16), ("Chest", "Arm", ARM + v(-.014, .006, 0), v(.90, -.43, 0), .075), ("Arm", "Fore", ELBOW, unit(AD + FD), .055), ("Fore", "Hand", WRIST, FD, .030),
       ("Hip", "Leg", LEG + v(-.005, -.005, 0), unit(v(.45, -.9, 0)), .10), ("Leg", "Shin", KNEE, unit(LD + SD), .070), ("Shin", "Foot", ANKLE + v(0, .04, 0), v(0, -1, -.15), .05)]


def weigh(P, shape):
    Q, sign = P.copy(), P[:, 0] < 0
    Q[:, 0] = np.abs(Q[:, 0])
    w = {"Hip": np.ones(len(P))}
    out = np.clip((Q[:, 0] - (.205 + np.clip(1.42 - Q[:, 1], 0, 1) * .36)) / .03, 0, 1) * (Q[:, 1] < 1.44)
    if shape in ("sleeve", "glove"): out = np.ones(len(P))
    if shape in ("trouser", "trunk"): out = out * 0
    for a, b, at, way, wide in SEG:
        u = np.clip(((Q - at) @ unit(way)) / wide + .5, 0, 1); u = u * u * (3 - 2 * u)
        if b == "Chest": u = np.maximum(u, out)
        if b == "Arm":
            u = np.maximum(u * (shape in ("sleeve", "glove")), out * u if shape == "sleeve" else out)
            if shape == "trunk": u = u * 0 + .30 * np.clip((Q[:, 0] - .15) / .05, 0, 1) * np.clip((Q[:, 1] - 1.36) / .06, 0, 1)
        if b == "Leg":
            u = u * np.clip((.985 - Q[:, 1]) / .09, 0, 1)
            if shape == "trunk": u = u * .5
        w[b] = w.get(a, np.zeros(len(P))) * u
        w[a] = w[a] * (1 - u) if a in w else 0
    W = np.zeros((len(P), len(BONES)), np.float32)
    for b, x in w.items():
        if b in BONES: W[:, BONES.index(b)] += x
        else:
            W[:, BONES.index(b + "R")] += np.where(sign, 0, x); W[:, BONES.index(b + "L")] += np.where(sign, x, 0)
    return W


def weights(P, shape, bone, mat):
    if bone:
        W = np.zeros((len(P), len(BONES)), np.float32); W[:, BONES.index(bone)] = 1
        if bone == "Head":  # the neck stays between the shoulders
            u = np.clip((P[:, 1] - 1.54) / .06, 0, 1); W[:, 2], W[:, 1] = u, 1 - u
        return W
    return weigh(P, {trousers: "trouser", boots: "trouser", gloves: "glove", trunk: "trunk", apron: "trunk"}.get(shape, "sleeve" if mat[1] == "sleeve" else mat[1]))


for o in list(bpy.data.objects): bpy.data.objects.remove(o)
scene = bpy.context.scene


def garment(shape, target, bands, mat):
    P, Q = surface(shape)
    me = bpy.data.meshes.new("g")
    me.from_pydata([(-p[0], p[2], p[1]) for p in P.tolist()], [], Q.tolist())
    o = bpy.data.objects.new("g", me); scene.collection.objects.link(o)
    for x in scene.objects: x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, target / (2 * len(me.polygons))); m.use_collapse_triangulate = True; m.use_symmetry, m.symmetry_axis = True, "X"
    bpy.ops.object.modifier_apply(modifier="d")
    bm = bmesh.new(); bm.from_mesh(me)
    game = lambda co: np.array([-co.x, co.z, co.y])
    lay = bm.faces.layers.int.new("mat")
    for f in bm.faces: f[lay] = mat
    for b in bands:
        kind, a, c = b[:3]
        planes = []
        if kind == "y": planes = [((0, 0, y), (0, 0, 1)) for y in (a, c)]
        if kind == "x": planes = [((s * x, 0, 0), (1, 0, 0)) for x in (a, c) for s in (-1, 1)]
        if kind == "leg": planes = [((0, 0, y), (0, 0, 1)) for y in (a, c)]
        if kind == "arm":
            for s in (1, -1):
                for t in (a, c):
                    p, d = (ELBOW + FD * t) * v(s, 1, 1), FD * v(s, 1, 1)
                    planes.append(((-p[0], p[2], p[1]), (-d[0], d[2], d[1])))
        for co, no in planes:
            side = [f for f in bm.faces if kind != "arm" or (co[0] < 0) == (f.calc_center_median().x < 0)]
            if kind in ("leg",): side = [f for f in side if f.calc_center_median().z < .8]
            if kind == "x": side = [f for f in side if f.calc_center_median().z > b[3] - .08]
            geom = list({e for f in side for e in f.edges}) + side + list({w for f in side for w in f.verts})
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, dist=.003)
    for f in bm.faces:
        q = game(f.calc_center_median())
        for b in bands:
            kind, a, c = b[:3]
            if kind == "y" and a < q[1] < c and mat == VEST: f[lay] = BAND
            if kind == "x" and a < abs(q[0]) < c and q[1] > b[3]: f[lay] = BAND
            if kind == "leg" and a < q[1] < c: f[lay] = BAND
            if kind == "arm":
                t = (q * v(np.sign(q[0]), 1, 1) - ELBOW) @ FD
                if a < t < c and abs(q[0]) > .2: f[lay] = BAND
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.dissolve_degenerate(bm, dist=.0015, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(58))
    n = len(me.polygons)
    P = np.array([game(x.co) for x in me.vertices], np.float32)
    T = np.array([p.vertices[:] for p in me.polygons], np.int32)
    N = np.array([game(me.corner_normals[i].vector) for p in me.polygons for i in p.loop_indices], np.float32)
    c = np.array([d.value for d in me.attributes["mat"].data], np.uint8)
    bpy.data.objects.remove(o)
    return P, T, N, c


FAR = {trousers: 210, trunk: 150, belt: 44, gloves: 72, boots: 96, face: 90, hat: 84, apron: 40, mask: 40, cap: 30, hood: 80, shield: 20, pack: 40, glasses: 12}


def person(look, share):
    parts = []
    for shape, mat, many, bone in LOOKS[look]:
        if share < .5 and shape in (collar, muffs, window):
            continue
        real = trousers if look == "Suit" and mat == VEST and bone is None and many == 330 else shape
        sleeve = many == 300 and bone is None and mat in (SUIT, VEST) and shape is not trunk and not (look == "Suit" and LOOKS[look].index((shape, mat, many, bone)) == 2)
        bands = STRIPES[look].get(mat, []) if share > .5 or mat == VEST else []
        low = any(shape is s for s in (trousers,)) or real is trousers
        if share < .5:
            bands = [b for b in bands if b[0] == "y"]
        bands = [b for b in bands if (b[0] == "arm") == bool(sleeve) and (b[0] == "leg") == bool(low)] if mat in (SUIT, VEST) else []
        P, T, N, c = garment(shape, many if share > .5 else 160 if sleeve else FAR.get(shape, 210 if low else 150), bands, mat)
        kind = "sleeve" if sleeve else "trouser" if low else "trunk"
        parts.append((P, T, N, c, weights(P, real, bone, (mat, kind))))
    base, out = 0, [[], [], [], [], []]
    for P, T, N, c, W in parts:
        out[0].append(P); out[1].append(T + base); out[2].append(N); out[3].append(c); out[4].append(W); base += len(P)
    return [np.concatenate(x) for x in out]


def pack_up(P, T, N, c, W):
    """u16 verts, u16 normals, u16 faces | i16 x3 places (1/16384 of 2 m) | u8 bone x2, u8 share | i8 x3 normals | faces: u16 x3 verts, u16 x3 normals, u8 colour"""
    q = np.round(N * 126).astype(np.int8)
    uniq, idx = np.unique(q, axis=0, return_inverse=True); idx = idx.reshape(-1, 3)
    top = np.argsort(-W, 1)[:, :2]; w = np.take_along_axis(W, top, 1); w = w / w.sum(1, keepdims=True)
    b = struct.pack("<HHH", len(P), len(uniq), len(T))
    b += np.round(P * 16384 / 2).astype("<i2").tobytes()
    b += np.concatenate([top.astype(np.uint8), np.round(w[:, :1] * 255).astype(np.uint8)], 1).tobytes()
    b += uniq.tobytes()
    b += T.astype("<u2").tobytes() + idx.astype("<u2").tobytes() + c.tobytes()
    return base64.b64encode(b).decode()


rows, made = [], {}
for look in LOOKS:
    for level, share in enumerate((1.0, .30)):
        m = person(look, share); made[look, level] = m
        text = pack_up(*m)
        print("WORKER", look, level, len(m[1]), "triangles", len(m[0]), "points", len(text) // 1024, "KB", flush=True)
        rows.append(f'    {look}{level} = "{text}",')
joints = ", ".join(f"{b} = V({', '.join(f'{x:.4f}' for x in AT[b])})" for b in BONES)
order = ", ".join(f'"{b}"' for b in BONES)
(ROOT / "src/client/WorkerMesh.luau").write_text(f"""--!strict
-- Made by tools/worker060.py, do not edit. The people of the hangar: places in metres, bones, one colour number a face. Own work, no foreign model in it.
local V = Vector3.new
return {{
    order = {{ {order} }},
    rest = {{ {joints} }} :: {{ [string]: Vector3 }},
{chr(10).join(rows)}
}}
""", encoding="utf8", newline="\n")

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if args:
    colours = {SUIT: (.10, .13, .20), VEST: (.75, .25, .04), BAND: (.75, .78, .72), HAT: (.75, .52, .06), SKIN: (.50, .31, .22), GLOVE: (.08, .07, .06), BOOT: (.05, .04, .035), BELT: (.12, .07, .035), PANE: (.02, .03, .04), HAIR: (.05, .04, .03), PATCH: (.5, .06, .04)}
    over = {"Crew": {}, "Welder": {VEST: (.22, .13, .07), HAT: (.04, .04, .045)}, "Suit": {VEST: (.72, .74, .74), HAT: (.72, .74, .74), BAND: (.75, .30, .04), PATCH: (.65, .45, .05)}}
    x = -2.0
    for (look, level), (P, T, N, c, W) in made.items():
        me = bpy.data.meshes.new(look); me.from_pydata([(-p[0], p[2], p[1]) for p in P.tolist()], [], T.tolist()); o = bpy.data.objects.new(look, me); scene.collection.objects.link(o)
        for k in range(11):
            m = bpy.data.materials.new("m"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
            b.inputs["Base Color"].default_value = (*over[look].get(k, colours[k]), 1); b.inputs["Roughness"].default_value = .12 if k == PANE else .35 if k == HAT else .7
            me.materials.append(m)
        me.polygons.foreach_set("material_index", c.astype(np.int32)); me.normals_split_custom_set([(-n[0], n[2], n[1]) for n in N.tolist()])
        o.location.x = x; o.rotation_euler.z = .45 if level == 0 else -.3; x += .8
    bpy.ops.mesh.primitive_plane_add(size=30); 
    for e, at, col in ((260, (-3, -4, 4), (1, .9, .8)), (150, (4, -2, 3), (.6, .75, 1)), (260, (0, 4, 4), (.8, .9, 1))):
        l = bpy.data.lights.new("l", "AREA"); l.energy, l.size, l.color = e, 2, col; q = bpy.data.objects.new("l", l); q.location = at
        q.rotation_euler = (np.array([0, 0, 1.0]) - np.array(at)).tolist() and __import__("mathutils").Vector((0 - at[0], 0 - at[1], 1 - at[2])).to_track_quat("-Z", "Y").to_euler(); scene.collection.objects.link(q)
    cam = bpy.data.cameras.new("c"); cam.lens = 55; co = bpy.data.objects.new("c", cam); co.location = (0, -7.6, 1.5); co.rotation_euler = (math.radians(86), 0, 0); scene.collection.objects.link(co); scene.camera = co
    scene.render.engine = "CYCLES"; scene.cycles.samples = 24; scene.cycles.use_denoising = True; scene.render.resolution_x, scene.render.resolution_y = 1800, 760; scene.render.filepath = args[0]
    scene.world = bpy.data.worlds.new("w"); scene.world.color = (.05, .06, .08)
    bpy.ops.render.render(write_still=True)
