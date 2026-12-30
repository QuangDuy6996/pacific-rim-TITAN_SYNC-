"""The rigs that carry the boots of a pilot, and the pit they stand in. Own work, no foreign model in it.
Every joint has its own bone with the pivot in the middle of the pin; the measures of the linkage go out with the mesh, so the solver
(src/client/FootRig.luau) turns the links about the very points they were built round.
blender -b --factory-startup --python-exit-code 1 -P tools/footrig060.py [-- poses.json out_folder]     (poses.json: tools/footrig060.luau)
Metres; x right, y up, z back. Built at the right foot; the left one uses the same mesh, because the engine's room for meshes is short."""
import bpy, bmesh, sys, math, base64, struct, json
import numpy as np
from mathutils import Matrix, Vector
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DARK, EDGE, CAST, RUBBER, CHROME, YELLOW, BRASS, STEEL, FLOOR, WALL, RUST = range(11)
V = Vector

# ---- the linkage, in the frame of the seat. J: the ankle at home (its z is 0 here, the seat moves the whole rig to where that foot stands)
J = V((.165, .098, 0))
turn = Matrix.Identity(4)
def boot(x, y, z): return J + turn @ V((x, y, z))  # a point fixed to the boot, from its ankle
X0 = J.x + .052                                   # the plane of the links, outside the middle of the boot
H = V((X0, -.240, -.02))                          # the hub under the boot, top end of the fork
A_ = V((X0, -.860, .06))                          # the pin in the pedestal
L1, L2 = .46, .42                                 # track link, fork
TOE = boot(0, -.063, -.137)
Q = V((J.x - .062, -.075, -.075))                 # where the piston takes the hub
A2 = V((J.x - .078, -1.000, -.40))                # its foot
CRANK, CON, SLOT = .115, .20, -.955               # crank below the pin, connecting rod, height of the slide
HEELPIN, TOEPIN = boot(0, -.112, .088), boot(0, -.108, -.268)
BARREL, ROD = .56, .76
bones = {"Base": V((0, 0, 0)), "Track": A_, "Fork": A_ + V((0, .32, -.32)), "Hub": J, "Toe": TOE, "HeelClip": HEELPIN, "ToeClip": TOEPIN, "Barrel": A2, "Rod": Q,
         "Con": A_ + V((0, -.09, -.06)), "Slide": V((X0, SLOT, -.20))}
order = list(bones)


class Shape:
    def __init__(self, bones):
        self.names = bones
        self.P, self.N, self.T, self.C, self.W, self.n = [], [], [], [], [], 0
        self.row = 0

    def add(self, bm, bone, at=None, weigh=None, turned=True):
        """bm in the frame of the bone (or of the seat when at is None)"""
        base = bones.get(bone, V((0, 0, 0))) if at is None else V((0, 0, 0))
        if turned: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
        bm.normal_update()
        bm.verts.index_update()
        self.row = (self.row * 5 + 3) % 16
        for v in bm.verts:
            p = v.co + base
            self.P.append(tuple(p))
            self.W.append(weigh(p) if weigh else (self.names.index(bone), 0, 1.0))
        for f in bm.faces:
            tri, ns = [], []
            for l in f.loops:
                n = V((0, 0, 0))
                for g in l.vert.link_faces:
                    if g.normal.dot(f.normal) > .80:
                        n += g.normal * g.calc_area()
                n = n.normalized() if n.length > 1e-12 else f.normal
                tri.append(l.vert.index + self.n); ns.append(tuple(n))
            self.T.append(tri); self.N.append(ns); self.C.append(f.material_index | (self.row % 4) << 4)
        self.n += len(bm.verts)
        bm.free()

    def arrays(self):
        return np.array(self.P), np.array(self.T), np.array(self.N), np.array(self.C, np.uint8), self.W


def paint(bm, col, edge, worn=EDGE):
    for f in bm.faces: f.material_index = col
    if edge:
        bm.normal_update()
        sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .7]
        bmesh.ops.bevel(bm, geom=sharp, offset=edge, segments=1, affect="EDGES", material=worn, profile=.5, clamp_overlap=True)


def box(s, bone, size, at, col=DARK, edge=.006, rot=None, worn=EDGE, free=False):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    paint(bm, col, 0 if min(size) < .017 else min(edge, min(size) * .3), worn)
    bm.transform(Matrix.Translation(at) @ (rot or Matrix.Identity(4)))
    s.add(bm, bone, at=0 if free else None)


AXIS = {"x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X"), "z": Matrix.Identity(4)}
def cyl(s, bone, r, long, at, axis="x", col=DARK, edge=.004, seg=18, r2=None, worn=EDGE, stripes=None, face=None, free=False, rot=None):
    seg = min(seg, 6 if r < .013 else 8 if r < .025 else 12 if r < .05 else 16)
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=long)
    paint(bm, col, 0 if r < .030 else min(edge, r * .4, long * .4), worn)
    bm.normal_update()
    if stripes is not None:
        for f in bm.faces:
            c = f.calc_center_median()
            if abs(f.normal.z) < .3: f.material_index = stripes if int((math.atan2(c.y, c.x) + math.pi) / (2 * math.pi) * seg + (c.z > 0) * 0) % 4 < 2 else col
    if face is not None:  # a dished end: ring, then a deeper middle
        for f in [f for f in bm.faces if abs(f.normal.z) > .99 and len(f.verts) > 8]:
            bmesh.ops.inset_region(bm, faces=[f], thickness=r * .22, depth=-min(.006, long * .15)); f.material_index = face
    bm.transform(Matrix.Translation(at) @ (rot or AXIS[axis]))
    s.add(bm, bone, at=0 if free else None)


def slab(s, bone, outline, x0, x1, col=DARK, edge=.006, inset=None, worn=EDGE, inner=None, free=False):
    """outline (y, z) pushed along x"""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in outline]
    f = bm.faces.new(a)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(x1 - x0, 0, 0), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    paint(bm, col, edge, worn)
    if inset:
        bm.normal_update()
        for f in sorted([f for f in bm.faces if abs(f.normal.x) > .99], key=lambda f: -f.calc_area())[:2]:
            bmesh.ops.inset_region(bm, faces=[f], thickness=inset, depth=-.007); f.material_index = col if inner is None else inner
    s.add(bm, bone, at=0 if free else None)


def oval(a, b, ra, rb, n=5):
    """two circles and their tangents: a link with a round eye at each end; points are (y, z)"""
    d = math.atan2(b[1] - a[1], b[0] - a[0]); far = math.hypot(b[0] - a[0], b[1] - a[1]); lean = math.asin((ra - rb) / far)
    out = []
    for k in range(n + 1):
        t = d - math.pi / 2 + lean + (math.pi - 2 * lean) * k / n
        out.append((b[0] + rb * math.cos(t), b[1] + rb * math.sin(t)))
    for k in range(n + 1):
        t = d + math.pi / 2 - lean + (math.pi + 2 * lean) * k / n
        out.append((a[0] + ra * math.cos(t), a[1] + ra * math.sin(t)))
    return out


def bow(pts, wide):
    """a bent bar: the line through pts (y, z), as wide as told at each of them"""
    P = np.array(pts, float); t = np.linspace(0, len(P) - 1, 6)
    def smooth(c):
        i = np.clip(t.astype(int), 0, len(P) - 2); f = t - i; g = np.gradient(c)
        return (2 * f ** 3 - 3 * f ** 2 + 1) * c[i] + (f ** 3 - 2 * f ** 2 + f) * g[i] + (-2 * f ** 3 + 3 * f ** 2) * c[i + 1] + (f ** 3 - f ** 2) * g[i + 1]
    y, z = smooth(P[:, 0]), smooth(P[:, 1]); w = np.interp(t, range(len(P)), wide)
    d = np.stack([np.gradient(y), np.gradient(z)], 1); d /= np.linalg.norm(d, axis=1)[:, None]
    left = [(y[i] - d[i, 1] * w[i], z[i] + d[i, 0] * w[i]) for i in range(len(t))]
    right = [(y[i] + d[i, 1] * w[i], z[i] - d[i, 0] * w[i]) for i in range(len(t))]
    return left + right[::-1]


def hose(s, pts, r, share, col=RUBBER, seg=5, bone=None):
    """a soft line; share(u) -> (bone, bone, weight of the first)"""
    P = np.array(pts, float); n = 8; t = np.linspace(0, len(P) - 1, n)
    i = np.clip(t.astype(int), 0, len(P) - 2); f = (t - i)[:, None]; g = np.gradient(P, axis=0)
    C = (2 * f ** 3 - 3 * f ** 2 + 1) * P[i] + (f ** 3 - 2 * f ** 2 + f) * g[i] + (-2 * f ** 3 + 3 * f ** 2) * P[i + 1] + (f ** 3 - f ** 2) * g[i + 1]
    D = np.gradient(C, axis=0); D /= np.linalg.norm(D, axis=1)[:, None]
    bm = bmesh.new(); rings = []
    for k in range(n):
        x = np.cross(D[k], (1, 0, .01)); x /= np.linalg.norm(x); y = np.cross(D[k], x)
        rings.append([bm.verts.new(C[k] + r * (x * math.cos(a) + y * math.sin(a))) for a in np.arange(seg) / seg * 2 * math.pi])
    for a, b in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    for f in bm.faces: f.material_index = col
    u = {}
    for k, ring in enumerate(rings):
        for v in ring: u[tuple(round(c, 6) for c in v.co)] = k / (n - 1)
    s.add(bm, bone, at=0, weigh=(lambda p: share(u[tuple(round(c, 6) for c in p)])) if share else None)


# ---- one rig --------------------------------------------------------------------------------------------------------------------------------------
rig = Shape(order)
lit = []  # what glows: bone, middle (in the frame of the seat), size, kind
def bolt(bone, p, r=.012, long=.012, axis="x", col=CHROME): cyl(rig, bone, r, long, p, axis, col, .003, 8)

# boot side: a cup for the heel and a separate shoe for the ball of the foot, each on its own cast arm down to the hub
h = lambda x, y, z: turn @ V((x, y, z))   # in the frame of Hub: from the ankle
box(rig, "Hub", (.094, .020, .098), h(0, -.110, .020), CAST, .006, turn)
for k in (-1, 1): box(rig, "Hub", (.010, .034, .070), h(0 + k * .052, -.092, .028), CAST, .004, turn)
box(rig, "Hub", (.080, .026, .012), h(0, -.094, .077), CAST, .004, turn)
box(rig, "Hub", (.060, .004, .070), h(0, -.099, .016), RUBBER, 0, turn)
cyl(rig, "Hub", .020, .118, h(0, -.126, .030), "x", DARK, .004, 14, face=STEEL)
for k in (-1, 1):  # a fork on both sides of the ankle, its bearing on the ankle's own axis
    slab(rig, "Hub", oval((-.108, .034), (0, 0), .017, .021, 5), k * .074 - .006, k * .074 + .006, CAST, .004, inset=.007, inner=DARK)
    cyl(rig, "Hub", .017, .016, V((k * .078, 0, 0)), "x", CHROME, .003, 12)
hy, hz = H.y - J.y, H.z
x = X0 - J.x
for x0, x1, pts, wide in ((x - .040, x - .012, [(-.126, .030), (-.190, .076), (-.262, .058), (hy, hz)], [.021, .023, .026, .030]),
                          (x + .012, x + .040, [(-.063 - .035, -.137), (-.170, -.152), (-.258, -.106), (hy, hz)], [.019, .022, .026, .030])):
    slab(rig, "Hub", bow(pts, wide), x0, x1, CAST, .005, inset=.008, inner=DARK)
cyl(rig, "Hub", .058, .094, V((x, hy, hz)), "x", CAST, .007, 22, face=DARK)
cyl(rig, "Hub", .030, .108, V((x, hy, hz)), "x", DARK, .004, 14, face=CHROME)
for k in range(3):  # the lamps on the arms, as many as the load asks for
    y, z = [(-.170, -.150), (-.215, -.137), (-.260, -.102)][k]
    lit.append(("Hub", J + V((x + .042, y, z)), (.004, .020, .008), "load"))
# shaft across to the piston
q = Q - J
cyl(rig, "Hub", .014, .10, V((q.x + .040, q.y, q.z)), "x", CHROME, .003, 12)
slab(rig, "Hub", oval((q.y, q.z), (-.150, -.140), .026, .020), q.x + .070, q.x + .096, DARK, .005)
# the shoe
t = lambda x, y, z: turn @ (V((x, y, z)) - V((0, -.063, -.137)))
box(rig, "Toe", (.100, .018, .110), t(0, -.109, -.170), CAST, .006, turn)
box(rig, "Toe", (.070, .004, .080), t(0, -.099, -.170), RUBBER, 0, turn)
for k in (-1, 1):
    box(rig, "Toe", (.010, .030, .050), t(0 + k * .056, -.096, -.160), CAST, .004, turn)
    slab(rig, "Toe", oval((0, 0), (-.040, -.020), .013, .016, 5), k * .062 - .005, k * .062 + .005, DARK, .003)
    bolt("Toe", V((k * .069, 0, 0)), .008, .008)
cyl(rig, "Toe", .012, .128, V((0, -.045, -.004)), "x", CHROME, .002, 10)
# clips: over the cap, and round the heel
for k in (-1, 1):
    slab(rig, "ToeClip", bow([(0, 0), (.050, .004), (.092, .040), (.100, .078)], [.012, .010, .009, .010]), k * .066 - .006, k * .066 + .006, BRASS, .003)
    slab(rig, "HeelClip", bow([(0, 0), (.045, .010), (.085, .006), (.118, -.018)], [.012, .010, .009, .010]), k * .058 - .006, k * .058 + .006, BRASS, .003)
cyl(rig, "ToeClip", .013, .144, V((0, 0, 0)), "x", DARK, .003, 10); cyl(rig, "ToeClip", .011, .128, V((0, .098, .072)), "x", RUBBER, .003, 10)
cyl(rig, "HeelClip", .013, .128, V((0, 0, 0)), "x", DARK, .003, 10); cyl(rig, "HeelClip", .011, .112, V((0, .110, -.012)), "x", RUBBER, .003, 10)
lit.append(("HeelClip", HEELPIN + V((0, .030, .021)), (.030, .008, .006), "lock"))

# the fork: two cheeks and a spreader
for k in (-1, 1):
    slab(rig, "Fork", oval((0, 0), (L2, 0), .056, .044), k * .066 - .012, k * .066 + .012, DARK, .006, inset=.015)
    cyl(rig, "Fork", .036, .014, V((k * .083, 0, 0)), "x", STEEL, .004, 16, face=DARK)
    cyl(rig, "Fork", .028, .014, V((k * .083, L2, 0)), "x", STEEL, .004, 16, face=DARK)
    for y in (.13, .29): bolt("Fork", V((k * .080, y, 0)), .007, .008)
cyl(rig, "Fork", .022, .12, V((0, .15, 0)), "x", STEEL, .004, 14)
box(rig, "Fork", (.118, .050, .034), V((0, .245, 0)), DARK, .006)
cyl(rig, "Fork", .021, .150, V((0, 0, 0)), "x", CHROME, .003, 14); cyl(rig, "Fork", .018, .150, V((0, L2, 0)), "x", CHROME, .003, 14)

# the track link: a tall worn oval between the cheeks, with a second plate on the outside
slab(rig, "Track", oval((0, 0), (L1, 0), .070, .058), -.030, .030, CAST, .009, inset=.016, inner=DARK)
slab(rig, "Track", oval((.10, 0), (L1 - .10, 0), .026, .024), -.026, .026, CAST, .004)
for y in (.15, .23, .31): bolt("Track", V((.027, y, 0)), .008, .010); bolt("Track", V((-.027, y, 0)), .008, .010)
cyl(rig, "Track", .040, .072, V((0, L1, 0)), "x", STEEL, .005, 18, face=DARK)
cyl(rig, "Track", .046, .074, V((0, 0, 0)), "x", STEEL, .005, 18, face=DARK)
slab(rig, "Track", oval((0, 0), (-CRANK, 0), .040, .024), .030, .048, DARK, .004)                                     # the crank under the pin
cyl(rig, "Track", .011, .050, V((.052, -CRANK, 0)), "x", CHROME, .002, 10)

# pedestal, clevis, drum with its stripes
a = A_
box(rig, "Base", (.24, .12, .30), V((a.x, -1.14, a.z)), DARK, .010); box(rig, "Base", (.30, .05, .38), V((a.x, -1.185, a.z)), STEEL, .008)
for k in (-1, 1):
    slab(rig, "Base", [(-1.10, a.z - .11), (-1.10, a.z + .11), (a.y + .02, a.z + .062), (a.y + .058, a.z + .030), (a.y + .064, a.z), (a.y + .058, a.z - .030), (a.y + .02, a.z - .062)], a.x + k * .072 - .014, a.x + k * .072 + .014, DARK, .007)
    cyl(rig, "Base", .034, .016, V((a.x + k * .092, a.y, a.z)), "x", STEEL, .004, 16, face=DARK)
cyl(rig, "Base", .024, .21, a, "x", CHROME, .003, 14)
cyl(rig, "Base", .078, .060, V((a.x + .130, a.y, a.z)), "x", RUBBER, .005, 24, stripes=YELLOW, face=STEEL)
cyl(rig, "Base", .058, .030, V((a.x + .174, a.y, a.z)), "x", CAST, .005, 20, face=DARK)
# the slide of the connecting rod: a barrel lying in front of the pedestal
xs = a.x + .052
cyl(rig, "Base", .034, .30, V((xs, SLOT, a.z - .53)), "z", CAST, .006, 18, face=DARK); cyl(rig, "Base", .040, .030, V((xs, SLOT, a.z - .395)), "z", STEEL, .005, 18)
cyl(rig, "Base", .040, .030, V((xs, SLOT, a.z - .65)), "z", STEEL, .005, 18); box(rig, "Base", (.050, .20, .040), V((xs, SLOT - .11, a.z - .60)), DARK, .006); box(rig, "Base", (.050, .20, .040), V((xs, SLOT - .11, a.z - .43)), DARK, .006)
cyl(rig, "Slide", .017, .40, V((0, 0, -.18)), "z", CHROME, .002, 12); box(rig, "Slide", (.034, .040, .044), V((0, 0, 0)), DARK, .005); cyl(rig, "Slide", .010, .056, V((0, 0, 0)), "x", CHROME, .002, 10)
slab(rig, "Con", oval((0, 0), (CON, 0), .022, .020), .018, .032, STEEL, .004, inset=.007); slab(rig, "Con", oval((0, 0), (CON, 0), .022, .020), -.032, -.018, STEEL, .004, inset=.007)
# foot of the piston
b = A2
box(rig, "Base", (.10, .05, .13), V((b.x, -1.185, b.z)), DARK, .006)
for k in (-1, 1): slab(rig, "Base", [(-1.18, b.z - .050), (-1.18, b.z + .050), (b.y, b.z + .028), (b.y + .026, b.z), (b.y, b.z - .028)], b.x + k * .034 - .007, b.x + k * .034 + .007, DARK, .004)
cyl(rig, "Barrel", .026, .060, V((0, 0, 0)), "x", STEEL, .004, 14, face=DARK); cyl(rig, "Barrel", .010, .092, V((0, 0, 0)), "x", CHROME, .002, 10)
cyl(rig, "Barrel", .031, BARREL - .05, V((0, .025 + (BARREL - .05) / 2, 0)), "y", DARK, .005, 18)
for y, w, r, c in ((.050, .035, .036, STEEL), (.250, .018, .035, EDGE), (BARREL - .035, .050, .037, CAST)): cyl(rig, "Barrel", r, w, V((0, y, 0)), "y", c, .004, 18)
cyl(rig, "Barrel", .012, .30, V((.036, .24, 0)), "y", BRASS, .002, 10)
cyl(rig, "Rod", .0165, ROD, V((0, -ROD / 2 - .01, 0)), "y", CHROME, .002, 14); cyl(rig, "Rod", .024, .044, V((0, 0, 0)), "x", STEEL, .004, 14, face=DARK); cyl(rig, "Rod", .021, .030, V((0, -.034, 0)), "y", STEEL, .003, 14)
# soft lines from the pedestal to the hub
soft = lambda u: (order.index("Hub"), order.index("Base"), float(np.clip(u * u * (3 - 2 * u), 0, 1)))
hose(rig, [(a.x - .05, -1.08, a.z + .13), (a.x - .06, -.92, a.z + .30), (a.x - .05, -.56, a.z + .27), (a.x - .035, H.y - .06, H.z + .10), (a.x - .035, H.y - .01, H.z + .045)], .0125, soft)
hose(rig, [(a.x + .03, -1.08, a.z + .13), (a.x + .05, -.90, a.z + .34), (a.x + .05, -.52, a.z + .32), (a.x + .04, H.y - .05, H.z + .12), (a.x + .03, H.y + .005, H.z + .050)], .010, soft, RUST)
hose(rig, [(b.x, -1.10, b.z + .05), (b.x - .02, -1.12, b.z + .20), (b.x + .05, -1.10, b.z + .33)], .011, None, bone="Base")

# ---- the pit: one oblong hole for both seats, its wall, what stands at the bottom -------------------------------------------------------------------
pit = Shape(["Base"])
DEEP, LOW, HX, HZ, MID = -.24, -1.22, 1.64, .80, -.06
MANY = 36
def edge(i, grow=0.0):
    """the outline of the hole, anticlockwise seen from above; two straights and two half circles, even steps"""
    straight, r = 2 * (HX - HZ), HZ + grow
    s = (i % MANY) / MANY * (2 * straight + 2 * math.pi * HZ)
    if s < straight: return V((-straight / 2 + s, 0, r)), V((0, 0, 1))
    s -= straight
    if s < math.pi * HZ: a = math.pi / 2 - s / HZ; d = V((math.cos(a), 0, math.sin(a))); return V((straight / 2, 0, 0)) + d * r, d
    s -= math.pi * HZ
    if s < straight: return V((straight / 2 - s, 0, -r)), V((0, 0, -1))
    a = -math.pi / 2 - (s - straight) / HZ; d = V((math.cos(a), 0, math.sin(a))); return V((-straight / 2, 0, 0)) + d * r, d
O = V((0, 0, MID))
def loops(rows, cols):
    """rows: (grow or None for the outer circle, height)"""
    bm = bmesh.new(); all_ = []
    for grow, y in rows:
        ring = []
        for i in range(MANY):
            p, d = edge(i, grow or 0)
            if grow is None: p = V((p.x, 0, p.z + MID)).normalized() * 3.2 - O
            ring.append(bm.verts.new(O + V((p.x, y, p.z))))
        all_.append(ring)
    for k, (a, b) in enumerate(zip(all_, all_[1:])):
        for i in range(MANY):
            j = (i + 1) % MANY
            f = bm.faces.new((a[i], a[j], b[j], b[i])); c = cols[k]; f.material_index = c(i) if callable(c) else c
    return bm
bm = loops([(None, DEEP), (.10, DEEP), (.085, DEEP + .025), (.015, DEEP + .025), (0, DEEP + .012), (0, DEEP - .10), (.05, DEEP - .14), (.05, LOW), (-.79, LOW)],
           [FLOOR, EDGE, lambda i: YELLOW if i % 4 == 1 else RUBBER, EDGE, STEEL, DARK, WALL, FLOOR])
# outwards is into the room: turn the faces that look the other way
bm.normal_update()
centre = V((0, -.5, MID))
wrong = []
for f in bm.faces:
    c = f.calc_center_median(); n = f.normal
    if (n.y < -.2) or (abs(n.y) <= .2 and n.dot(V((-c.x, 0, MID - c.z))) < 0): wrong.append(f)
bmesh.ops.reverse_faces(bm, faces=wrong)
pit.add(bm, "Base", at=0, turned=False)
glow = []
for i in range(0, MANY, 2):  # panels, ribs, pipes, lit windows
    p, d = edge(i + 1, .05); at = O + p; rot = Matrix(((-d.z, 0, d.x, 0), (0, 1, 0, 0), (d.x, 0, d.z, 0), (0, 0, 0, 1)))
    face = Matrix.Translation(at) @ rot
    def put(x, y, z): return face @ V((x, y, -z))
    e0, _ = edge(i, .05); e1, _ = edge(i + 2, .05); wide = (e1 - e0).length
    box(pit, "Base", (.045, LOW * -1 + DEEP - .14, .06), O + e0 + V((0, (LOW + DEEP - .14) / 2, 0)) - d * .02, DARK, .008, rot, free=True)
    k = i // 2
    if k % 7 in (1, 4):
        box(pit, "Base", (wide - .09, .30, .035), put(0, -.62, .02), DARK, .010, rot, free=True)
        glow.append((put(0, -.62, .040), (wide - .16, .19, .010), d, "window"))
    elif k % 7 in (2, 6):
        for q in range(3): cyl(pit, "Base", .030, .70, put(-.07 + q * .07, -.80, .045), "y", (STEEL, BRASS, DARK)[q], 0, 9, free=True)
        box(pit, "Base", (wide - .05, .05, .10), put(0, -.60, .05), DARK, .006, rot, free=True)
    else:
        box(pit, "Base", (wide - .07, .36, .03), put(0, -.60, .015), STEEL, .010, rot, free=True); box(pit, "Base", (wide - .12, .16, .05), put(0, -.98, .02), DARK, .008, rot, free=True)
    if k % 3 == 0: glow.append((put(0, DEEP - .115, -.022), (wide * .8, .012, .008), d, "strip"))
# the middle between the seats, and rails on the bottom that carry the pedestals
box(pit, "Base", (.16, .62, .36), V((0, -.93, .16)), DARK, .012, free=True); cyl(pit, "Base", .11, .30, V((0, -.62, .16)), "y", DARK, .010, 20, face=DARK, free=True)
cyl(pit, "Base", .07, .14, V((0, -.42, .16)), "y", STEEL, .008, 20, face=DARK, free=True)
for q in (-1, 1): cyl(pit, "Base", .045, .56, V((q * .13, -.86, -.12)), "y", BRASS if q > 0 else STEEL, .008, 14, free=True); box(pit, "Base", (2.9, .035, .07), V((0, LOW + .017, MID + q * .30)), STEEL, .008, free=True)
glow.append((V((0, -.93, -.026)), (.09, .30, .008), V((0, 0, -1)), "window"))
for x in (-1.32, 1.32): glow.append((V((x, LOW + .03, -.05)), (.34, .02, .46), V((0, 1, 0)), "heat"))
for x in (-.42, .42): glow.append((V((x, LOW + .03, -.56)), (.26, .02, .12), V((0, 1, 0)), "heat"))


# ---- out ------------------------------------------------------------------------------------------------------------------------------------------
def pack(s):
    """u16 verts, u16 normals, u16 faces | i16 x3 places (1/16384 of 2 m) | u8 bone x2, u8 share | i8 x3 normals | faces: u16 x3 verts, u16 x3 normals, u8 colour + row"""
    P, T, N, C, W = s.arrays()
    q = np.round(N.reshape(-1, 3) * 126).astype(np.int8)
    uniq, idx = np.unique(q, axis=0, return_inverse=True); idx = idx.reshape(-1, 3)
    scale = 1 if s is rig else 2
    b = struct.pack("<HHH", len(P), len(uniq), len(T)) + np.round(P * 16384 / 2 / scale).astype("<i2").tobytes()
    b += np.array([(a, c, round(w * 255)) for a, c, w in W], np.uint8).tobytes() + uniq.tobytes() + T.astype("<u2").tobytes() + idx.astype("<u2").tobytes() + C.tobytes()
    print("FOOTRIG", "rig" if s is rig else "pit", len(T), "triangles", len(P), "points", len(uniq), "normals", len(b) * 4 // 3 // 1024, "KB")
    return base64.b64encode(b).decode()
vec = lambda p: "V(%s)" % ", ".join(f"{c:.4f}".rstrip("0").rstrip(".") if abs(c) > 5e-5 else "0" for c in p)
rest = ", ".join(f"{b} = {vec(p)}" for b, p in bones.items())
text = f"""--!strict
-- Made by tools/footrig060.py, do not edit. The rigs under a pilot's boots and the pit they stand in: places in metres, bones, one colour a face. Own work, no foreign model in it.
local V = Vector3.new
return {{
    order = {{ {", ".join(f'"{b}"' for b in order)} }},
    rest = {{ {rest} }} :: {{ [string]: Vector3 }}, -- of the right foot
    hub = {vec(H - J)}, pin = {vec(A_)}, track = {L1}, fork = {L2}, take = {vec(Q - J)}, foot = {vec(A2)}, crank = {CRANK}, con = {CON}, slot = {SLOT}, barrel = {BARREL}, rod = {ROD},
    toe = {vec(TOE - J)}, heelPin = {vec(HEELPIN - J)}, toePin = {vec(TOEPIN - TOE)},
    lit = {{ {", ".join(f'{{ "{b}", {vec(p - bones[b])}, {vec(z)}, "{k}" }}' for b, p, z, k in lit)} }} :: {{ any }},
    glow = {{ {", ".join(f'{{ {vec(p)}, {vec(z)}, {vec(d)}, "{k}" }}' for p, z, d, k in glow)} }} :: {{ any }},
    Rig = "{pack(rig)}",
    Pit = "{pack(pit)}", -- places in 1/16384 of 4 m
}}
"""
(ROOT / "src/client/FootRigMesh.luau").write_text(text, encoding="utf8", newline="\n")

# ---- pictures: the poses come from the game's own solver ----------------------------------------------------------------------------------------------
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if args:
    shots = json.loads(Path(args[0]).read_text()); out = Path(args[1]); out.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    G = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    col = [(.035, .038, .045), (.52, .51, .46), (.55, .56, .54), (.012, .012, .013), (.72, .73, .74), (.72, .42, .03), (.36, .22, .07), (.13, .14, .16), (.03, .032, .036), (.06, .07, .085), (.20, .09, .03)]
    metal = [.6, .8, .1, 0, 1, 0, .9, .7, .4, .4, .2]; rough = [.45, .4, .5, .7, .18, .5, .35, .42, .6, .6, .6]
    mats = []
    for k in range(11):
        m = bpy.data.materials.new("m"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*col[k], 1); b.inputs["Metallic"].default_value = metal[k]; b.inputs["Roughness"].default_value = rough[k]; mats.append(m)
    def thing(name, P, T, N, C):
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in P], [], T.tolist())
        for m in mats: me.materials.append(m)
        me.polygons.foreach_set("material_index", (C & 15).astype(np.int32)); me.normals_split_custom_set([tuple(n) for n in N.reshape(-1, 3)])
        o = bpy.data.objects.new(name, me); scene.collection.objects.link(o); return o
    def neon(p, size, d, kind):
        z = V(d).normalized(); x = (V((0, 1, 0)) if abs(z.y) < .9 else V((0, 0, 1))).cross(z).normalized(); y = z.cross(x)
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=size if kind != "heat" else (size[0], size[2], size[1]), verts=bm.verts)
        bm.transform(Matrix.Translation(p) @ Matrix((x, y, z)).transposed().to_4x4()); me = bpy.data.meshes.new("g"); bm.to_mesh(me); bm.free()
        m = bpy.data.materials.new("g"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; c = {"window": (1, .78, .42, 1), "strip": (.6, .8, 1, 1), "heat": (1, .35, .06, 1)}[kind]
        b.inputs["Emission Color"].default_value = c; b.inputs["Emission Strength"].default_value = {"window": 7, "strip": 6, "heat": 12}[kind]; me.materials.append(m)
        o = bpy.data.objects.new("g", me); o.matrix_world = G; scene.collection.objects.link(o)
    P, T, N, C, _ = pit.arrays(); thing("pit", P, T, N, C).matrix_world = G
    for p, z, d, k in glow: neon(p, z, d, k)
    P, T, N, C, W = rig.arrays(); W4 = np.zeros((len(P), len(order)))
    for i, (a, c, w) in enumerate(W): W4[i, a] += w; W4[i, c] += 1 - w
    R0 = np.array([bones[b] for b in order])
    import mathutils
    for e, at, c, z in ((60, (0, -.3, -1.15), (1, .42, .12), .5), (40, (.9, -.5, -1.1), (1, .5, .2), .4), (70, (-1.2, 2.2, 1.6), (.6, .75, 1), 1.2), (60, (1.6, -2.0, 1.4), (.75, .85, 1), .9)):
        l = bpy.data.lights.new("l", "AREA"); l.energy, l.size, l.color = e, z, c; q = bpy.data.objects.new("l", l); q.location = at
        q.rotation_euler = (V((0, 0, -.3)) - V(at)).to_track_quat("-Z", "Y").to_euler(); scene.collection.objects.link(q)
    boots = []
    for h_ in (1, -1):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(.085, .075, .27), verts=bm.verts); bmesh.ops.translate(bm, vec=(.006 * h_, -.058, -.080), verts=bm.verts)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.025, segments=3, affect="EDGES"); r = bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=.05, radius2=.06, depth=.30, matrix=Matrix.Translation((0, .13, 0)) @ AXIS["y"])
        me = bpy.data.meshes.new("boot"); bm.to_mesh(me); bm.free(); me.materials.append(mats[7]); o = bpy.data.objects.new("boot", me); scene.collection.objects.link(o); boots.append(o)
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); scene.collection.objects.link(co); scene.camera = co
    scene.render.engine = "CYCLES"; scene.cycles.samples = 32; scene.cycles.use_denoising = True; scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    scene.world = bpy.data.worlds.new("w"); scene.world.color = (.02, .025, .035); scene.view_settings.exposure = .6
    rigs = {}
    for n in "RL":
        rigs[n] = thing("rig" + n, P, T, N, C)
        rigs[n].matrix_world = G @ Matrix.Translation((shots["x"], 0, 0))
    for shot in shots["shots"]:
        for n, o in rigs.items():
            Y = np.zeros_like(P)
            for k, b in enumerate(order):
                m = np.array(shot[n][b]); M = m[3:].reshape(3, 3); Y += W4[:, k:k + 1] * ((P - R0[k]) @ M.T + m[:3])
            o.data.vertices.foreach_set("co", Y.ravel()); o.data.update()
        for o, n in zip(boots, "RL"):
            m = shot["Foot" + n]; o.matrix_world = G @ Matrix.Translation((shots["x"], 0, 0)) @ Matrix(((*m[3:6], m[0]), (*m[6:9], m[1]), (*m[9:12], m[2]), (0, 0, 0, 1)))
        eye, look, cam.lens = G @ V(shot["eye"]), G @ V(shot["look"]), shot.get("lens", 30)
        co.location = eye; co.rotation_euler = (look - eye).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(out / shot["name"]); bpy.ops.render.render(write_still=True)
