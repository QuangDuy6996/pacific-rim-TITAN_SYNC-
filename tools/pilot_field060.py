"""The shape of the pilot as one distance field, in metres: +x the pilot's right, +y up, -z the front (as in the game).
A dark suit over an adult body, hard plates that follow it at a distance, a helmet with a deep visor, hands with five fingers.
Pure numpy: tools/pilot060.py meshes it and reads colour, normals and wear for the pictures straight out of it.
"""
import numpy as np

CLOTH, RIB, PLATE, DARK, METAL, STRAP, GLASS, GLOW, ACCENT, SOLE, LAMP = range(11)
v = lambda *a: np.array(a, np.float32)
unit = lambda a: a / np.linalg.norm(a)

ARM, LEG = v(.198, 1.462, .012), v(.095, .93, .0)
AD = unit(v(.64, -.768, .02))          # the arm hangs away from the body, half way to where it will be raised
FD = unit(v(.60, -.785, -.16))
ELBOW = ARM + AD * .29
WRIST = ELBOW + FD * .262
KNEE, ANKLE = v(.112, .505, -.012), v(.124, .098, .022)
JOINTS = {"Hip": v(0, .98, 0), "Spine": v(0, 1.10, .005), "Chest": v(0, 1.27, .01), "Neck": v(0, 1.525, .02), "Head": v(0, 1.615, .008)}
for s, n in ((1, "R"), (-1, "L")):
    m = v(s, 1, 1)
    JOINTS |= {f"Clav{n}": v(.03, 1.475, .0) * m, f"Arm{n}": ARM * m, f"Fore{n}": ELBOW * m, f"Hand{n}": WRIST * m,
               f"Leg{n}": LEG * m, f"Shin{n}": KNEE * m, f"Foot{n}": ANKLE * m, f"Toe{n}": v(.13, .035, -.115) * m}
PARENT = {"Hip": None, "Spine": "Hip", "Chest": "Spine", "Neck": "Chest", "Head": "Neck"}
for n in "LR":
    PARENT |= {f"Clav{n}": "Chest", f"Arm{n}": f"Clav{n}", f"Fore{n}": f"Arm{n}", f"Hand{n}": f"Fore{n}", f"Leg{n}": "Hip", f"Shin{n}": f"Leg{n}", f"Foot{n}": f"Shin{n}", f"Toe{n}": f"Foot{n}"}


def smin(a, b, k):
    h = np.clip(k - np.abs(a - b), 0, None) / k
    return np.minimum(a, b) - h * h * k * .25


def smax(a, b, k):
    return -smin(-a, -b, k)


def frame(d, back=v(0, 0, 1)):
    """rows: outward, along, back"""
    z = unit(back - d * np.dot(back, d))
    x = np.cross(d, z)
    if x[0] < 0:
        x = -x
    return np.stack([x, d, z])


class Loft:
    """A limb or a trunk: half widths along an axis. rows: t, half width, depth to the front, depth to the back, [shift outward, shift back]"""
    def __init__(self, at, axis, rows, n=2.2, back=v(0, 0, 1), ends=(0.03, 0.03), r=None):
        self.at, self.m, self.n, self.ends = at, frame(axis, back), n, ends
        a = np.array([list(x) + [0] * (6 - len(x)) for x in rows], np.float32)
        t = a[:, 0]
        self.t = np.linspace(t[0], t[-1], 160, dtype=np.float32)
        self.row = np.stack([self.smooth(t, a[:, k]) for k in range(1, 6)], 1)
        self.r = r or float(self.row[:, :3].mean())
        p = at + np.outer(self.t, axis) + np.outer(self.row[:, 3], self.m[0]) + np.outer(self.row[:, 4], self.m[2])
        w = self.row[:, :3].max(1)[:, None]
        self.low, self.high = (p - w).min(0) - .03, (p + w).max(0) + .03

    def smooth(self, t, y):  # monotone cubic through the rows
        h, d = np.diff(t), np.diff(y) / np.diff(t)
        m = np.concatenate([[d[0]], np.where(d[:-1] * d[1:] <= 0, 0, 2 / (1 / np.where(d[:-1] == 0, 1e-9, d[:-1]) + 1 / np.where(d[1:] == 0, 1e-9, d[1:]))), [d[-1]]])
        i = np.clip(np.searchsorted(t, self.t) - 1, 0, len(h) - 1)
        u = (self.t - t[i]) / h[i]
        return (y[i] * (1 + 2 * u) * (1 - u) ** 2 + m[i] * h[i] * u * (1 - u) ** 2 + y[i + 1] * u * u * (3 - 2 * u) - m[i + 1] * h[i] * u * u * (1 - u)).astype(np.float32)

    def __call__(self, P):
        q = (P - self.at) @ self.m.T
        t = q[:, 1]
        k = np.clip((t - self.t[0]) / (self.t[-1] - self.t[0]) * (len(self.t) - 1), 0, len(self.t) - 1.001)
        i = k.astype(np.int32)
        f = (k - i)[:, None]
        w = self.row[i] * (1 - f) + self.row[i + 1] * f
        x, z = q[:, 0] - w[:, 3], q[:, 2] - w[:, 4]
        a, b = w[:, 0], np.where(z < 0, w[:, 1], w[:, 2])
        rho = np.sqrt(x * x + z * z) + 1e-7
        e = (np.abs(x / a) ** self.n + np.abs(z / b) ** self.n) ** (1 / self.n) + 1e-7
        d = rho - rho / e
        # along a slanting side the true distance is shorter
        side = np.arctan2(x / a, -z / b)
        return d, side, t

    def body(self, got):
        d, _, t = got
        r = self.r * .6
        out = np.maximum(self.t[0] + self.ends[0] - t, t - self.t[-1] + self.ends[1])
        return smax(d, out, r)


def ellipsoid(P, c, r):
    q = (P - c) / r
    k0 = np.sqrt((q * q).sum(1)) + 1e-7
    k1 = np.sqrt(((q / r) ** 2).sum(1)) + 1e-7
    return k0 * (k0 - 1) / k1


def capsule(P, a, b, r1, r2):
    ab = b - a
    h = np.clip((P - a) @ ab / np.dot(ab, ab), 0, 1)
    return np.linalg.norm(P - a - h[:, None] * ab, axis=1) - (r1 + (r2 - r1) * h)


def box(P, c, half, r, m=None):
    q = P - c
    if m is not None:
        q = q @ m.T
    q = np.abs(q) - (half - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def tube(P, c, axis, r, half, k=.003):
    q = P - c
    h = q @ axis
    rad = np.linalg.norm(q - h[:, None] * axis, axis=1)
    return smax(rad - r, np.abs(h) - half, k), rad, h


def polygon(x, y, pts):
    """signed distance to a closed outline, negative inside"""
    pts = np.array(pts, np.float32)
    d, sign = np.full(len(x), 1e9, np.float32), np.ones(len(x), np.float32)
    for (ax, ay), (bx, by) in zip(pts, np.roll(pts, 1, 0)):
        ex, ey, wx, wy = bx - ax, by - ay, x - ax, y - ay
        h = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, (wx - ex * h) ** 2 + (wy - ey * h) ** 2)
        c1, c2, c3 = y >= ay, y < by, ex * wy > ey * wx
        sign = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -sign, sign)
    return sign * np.sqrt(d)


def line(x, y, pts):
    d = np.full(len(x), 1e9, np.float32)
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        ex, ey, wx, wy = bx - ax, by - ay, x - ax, y - ay
        h = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, (wx - ex * h) ** 2 + (wy - ey * h) ** 2)
    return np.sqrt(d)


deg = np.deg2rad
TORSO = Loft(v(0, 0, 0), v(0, 1, 0), [(.83, .135, .085, .105), (.88, .162, .098, .125), (.94, .172, .106, .128), (1.0, .163, .104, .108), (1.08, .141, .100, .090), (1.15, .142, .102, .088),
    (1.24, .156, .116, .102), (1.33, .172, .130, .118), (1.40, .178, .124, .122), (1.46, .165, .098, .112), (1.505, .12, .072, .09), (1.55, .072, .06, .072), (1.60, .062, .058, .062)], 2.25, ends=(.05, .0), r=.142)
UPPER = Loft(ARM, AD, [(-.06, .04, .045, .045), (-.02, .056, .060, .060), (.04, .058, .060, .060), (.12, .051, .055, .055), (.21, .045, .047, .046), (.29, .043, .044, .043), (.31, .043, .044, .043)], 2.1, ends=(.0, .0), r=.055)
FORE = Loft(ELBOW, FD, [(-.03, .042, .043, .043), (.02, .046, .046, .044), (.07, .047, .046, .044), (.14, .042, .040, .038), (.22, .032, .032, .030), (.262, .029, .031, .029), (.29, .028, .031, .029)], 2.1, ends=(.0, .0), r=.045)
LD, SD = unit(KNEE - LEG), unit(ANKLE - KNEE)
THIGH = Loft(LEG, LD, [(-.04, .080, .085, .10), (.05, .090, .092, .094), (.13, .087, .092, .084), (.23, .076, .080, .070), (.33, .062, .064, .060), (.42, .055, .055, .055), (.45, .055, .055, .055)], 2.15, ends=(.0, .0), r=.08)
SHIN = Loft(KNEE, SD, [(-.03, .054, .054, .052), (.04, .054, .050, .058), (.12, .057, .046, .068, 0, .002), (.20, .050, .043, .060), (.30, .039, .037, .043), (.37, .035, .035, .037), (.42, .036, .036, .038)], 2.15, ends=(.0, .0), r=.05)
HAND = frame(FD)       # rows: back of the hand (outward), along, back -> the thumb is at the front
KNUCKLE = WRIST + FD * .098
FINGERS = {}           # name: three points, radius
_out, _back = HAND[0], HAND[2]
for name, z, long, r, reach in (("Index", -.033, .074, .0106, .0), ("Middle", -.011, .082, .0108, .004), ("Ring", .011, .076, .0104, .001), ("Pinky", .032, .060, .0094, -.007)):
    a = KNUCKLE + _back * z + FD * reach
    d1 = unit(FD - _out * .16 + _back * z * 1.2)
    d2 = unit(FD - _out * .62 + _back * z * .6)
    d3 = unit(FD - _out * 1.1)
    b = a + d1 * long * .46
    c = b + d2 * long * .31
    FINGERS[name] = (a, b, c, c + d3 * long * .23, r)
_t0 = WRIST + FD * .028 - _back * .030 - _out * .006
_t1 = _t0 + unit(FD * .62 - _back * .70 - _out * .30) * .042
_t2 = _t1 + unit(FD * .85 - _back * .36 - _out * .36) * .032
FINGERS["Thumb"] = (_t0, _t1, _t2, _t2 + unit(FD - _back * .1 - _out * .5) * .024, .0122)
for s, n in ((1, "R"), (-1, "L")):
    for f, p in FINGERS.items():
        JOINTS[f"{f}1{n}"], JOINTS[f"{f}2{n}"] = p[0] * v(s, 1, 1), p[1] * v(s, 1, 1)
        PARENT[f"{f}1{n}"], PARENT[f"{f}2{n}"] = f"Hand{n}", f"{f}1{n}"

HEAD, VISOR = v(0, 1.718, .0), v(0, 1.712, -.026)
OPEN = [(-73, 1.744), (-60, 1.772), (-22, 1.783), (0, 1.774), (22, 1.783), (60, 1.772), (73, 1.744), (68, 1.708), (43, 1.672), (17, 1.651), (-17, 1.651), (-43, 1.672), (-68, 1.708)]


class Field:
    """Everything at once. __call__ gives distance, material and the bone a hard piece is fixed to (-1: cloth)."""
    def __init__(self, fine=True):
        self.fine = 1.0 if fine else 0.0  # without: only the large shapes, for the mesh; what is left out here the pictures bring back
        self.bones = list(JOINTS)
        self.plates = []
        self.build()

    # ---- hard pieces on a loft: outline in degrees round the limb (0 = front, + = outward) and metres along it
    def plate(self, loft, bone, pts, thick, mat=PLATE, gap=.004, k=.004, crown=None, grooves=(), bolts=(), paint=(), mirror=True):
        conv = lambda q: [(deg(a) * loft.r, t) for a, t in q]
        pts, grooves, paint = conv(pts), [conv(g) for g in grooves], [(conv(p), m) for p, m in paint]
        bolts = conv(bolts)

        def run(P, got):
            d, side, t = got[id(loft)]
            s = side * loft.r
            if mirror == "both":
                s = np.abs(s)
            reg = polygon(s, t, pts)
            top = thick
            if crown:
                top = top + crown(side, t)
            e = smax(d - gap - top, reg, k)
            for g in grooves:
                e = e + self.fine * .0032 * np.clip(1.25 - line(s, t, g) / .0030, 0, 1)
            for bs, bt in bolts:
                q = np.sqrt((s - bs) ** 2 + (t - bt) ** 2)
                e = e + self.fine * .0022 * np.clip(1.4 - np.abs(q - .0045) / .0018, 0, 1)
            m = np.full(len(P), mat, np.int8)
            for p, c in paint:
                m[polygon(s, t, p) < 0] = c
            return e, m
        self.plates.append((bone, run, loft.low - thick, loft.high + thick))

    def solid(self, bone, run, low, high):
        self.plates.append((bone, run, low, high))

    def ring(self, loft, bone, t0, t1, thick, mat, gap=.003, k=.003, waves=0):
        def run(P, got):
            d, side, t = got[id(loft)]
            top = thick
            if waves:
                top = thick * (.72 + .28 * self.fine * np.cos((t - t0) / (t1 - t0) * 2 * np.pi * waves))
            return smax(d - gap - top, np.maximum(t0 - t, t - t1), k), np.full(len(P), mat, np.int8)
        self.plates.append((bone, run, loft.low - .02, loft.high + .02))

    def build(self):
        P = self.plate
        # ---- trunk
        bulge = lambda c, w, h: (lambda side, t: h * np.exp(-((np.abs(side) - deg(c)) / deg(w)) ** 2))
        P(TORSO, "Chest", [(2.5, 1.232), (2.5, 1.418), (12, 1.468), (40, 1.482), (57, 1.448), (67, 1.375), (72, 1.300), (58, 1.246), (30, 1.206)], .013, crown=lambda s, t: .010 * np.exp(-((np.abs(s) - deg(27)) / deg(20)) ** 2 - ((t - 1.36) / .06) ** 2),
          grooves=[[(9, 1.225), (13, 1.31), (34, 1.345), (69, 1.335)], [(34, 1.345), (39, 1.475)]], bolts=[(17, 1.448), (52, 1.432), (60, 1.275)], paint=[([(44, 1.36), (49, 1.36), (52, 1.468), (47, 1.476)], ACCENT)], mirror="both")
        P(TORSO, "Chest", [(-9, 1.246), (-6, 1.44), (6, 1.44), (9, 1.246), (0, 1.196)], .024, DARK, k=.005, grooves=[[(-7, 1.28), (7, 1.28)], [(-6, 1.43), (6, 1.43)]])
        for i, (y0, y1, w) in enumerate(((1.150, 1.198, 25), (1.102, 1.146, 23), (1.054, 1.098, 21))):
            P(TORSO, "Spine", [(-w, y0 + .008), (-w * .92, y1), (-5, y1 - .008), (5, y1 - .008), (w * .92, y1), (w, y0 + .008), (6, y0 - .008), (-6, y0 - .008)], .010 - i * .001, DARK if i % 2 else PLATE, grooves=[[(-9, y0), (-9, y1)], [(9, y0), (9, y1)]])
            P(TORSO, "Spine", [(w + 5, y0 + .006), (w + 3, y1 - .002), (w + 30, y1 + .006), (w + 36, y0 + .012)], .0085 - i * .001, PLATE if i == 0 else DARK, mirror="both")
        P(TORSO, "Chest", [(104, 1.250), (99, 1.360), (112, 1.462), (140, 1.486), (163, 1.462), (163, 1.300), (140, 1.236)], .014, crown=bulge(135, 20, .006), grooves=[[(103, 1.35), (128, 1.372), (163, 1.372)], [(128, 1.372), (134, 1.236)]], bolts=[(150, 1.44), (118, 1.43)], mirror="both")
        P(TORSO, "Hip", [(-19, .955), (-23, 1.012), (23, 1.012), (19, .955), (9, .888), (-9, .888)], .013, k=.005, grooves=[[(-14, .965), (14, .965)]])
        P(TORSO, "Hip", [(150, .915), (142, 1.012), (180, 1.018), (180, .895)], .012, mirror="both", grooves=[[(150, .96), (180, .96)]])
        for s in (1,):  # the yoke between collar and breast
            P(TORSO, "Chest", [(10, 1.478), (13, 1.512), (44, 1.528), (68, 1.512), (60, 1.462), (40, 1.492)], .010, DARK, gap=.006, k=.004, mirror="both")
        P(THIGH, "Leg", [(150, .055), (138, .16), (150, .285), (180, .305), (216, .285), (226, .16), (212, .045), (180, .02)], .0095, DARK, k=.005, grooves=[[(142, .20), (180, .215), (222, .20)], [(180, .02), (180, .215)]], bolts=[(165, .27), (195, .27)])
        self.ring(TORSO, "Hip", 1.016, 1.052, .0125, STRAP, k=.004)
        for a in (0, 58, 122):  # what the harness holds on to
            for s in ((1,) if a == 0 else (1, -1)):
                c = v(np.sin(deg(a)) * .156 * s, 1.034, -np.cos(deg(a)) * .116 * (1 if a < 90 else 1.0))
                n = unit(v(np.sin(deg(a)) * s, 0, -np.cos(deg(a))))
                m = np.stack([np.cross(v(0, 1, 0), n), v(0, 1, 0), n])
                half = v(.030, .024, .016) if a == 0 else v(.021, .020, .014)

                def run(P, got, c=c, m=m, half=half, a=a):
                    q = (P - c) @ m.T
                    d = box(P, c, half, .004, m)
                    d = d + self.fine * .003 * np.clip(1.3 - np.abs(np.abs(q[:, 0]) - half[0] * .55) / .0026, 0, 1)
                    return d, np.where((np.abs(q[:, 0]) < half[0] * .32) & (np.abs(q[:, 1]) < half[1] * .3) & (a == 0), ACCENT, METAL).astype(np.int8)
                self.solid("Hip", run, c - .05, c + .05)
        for s in (1, -1):  # straps of the harness, over the shoulders
            P(TORSO, "Chest", [(s * 73, 1.055), (s * 70, 1.26), (s * 78, 1.40), (s * 90, 1.40), (s * 82, 1.26), (s * 85, 1.055)], .0065, STRAP, gap=.003, k=.002)

        def core(P, got):  # the light on the breast
            c = v(0, 1.345, -.163)
            d, rad, h = tube(P, c, v(0, 0, -1), .0265, .010)
            d = np.maximum(d, -(np.maximum(rad - .0185, -h + .002)))
            e, _, _ = tube(P, c + v(0, 0, .004), v(0, 0, -1), .0175, .007, .002)
            return np.minimum(d, e), np.where(e < d, GLOW, METAL).astype(np.int8)
        self.solid("Chest", core, v(-.05, 1.29, -.2), v(.05, 1.40, -.1))
        # ---- back: a spine of blocks, the socket the clamp takes, two tanks
        for i in range(9):
            y = 1.045 + i * .049
            bone = "Hip" if y < 1.06 else "Spine" if y < 1.22 else "Chest"
            z = .102 + .020 * np.sin((y - 1.05) / .45 * np.pi) + (.010 if y > 1.25 else 0)
            c, half = v(0, y, z + .006), v(.034 - .0012 * abs(i - 5), .0205, .026)

            def run(P, got, c=c, half=half):
                q = P - c
                d = box(P, c, half, .006)
                d = smax(d, np.abs(q[:, 0]) * .8 + q[:, 2] * .6 - .031, .003)
                d = d + self.fine * .003 * np.clip(1.3 - np.abs(np.abs(q[:, 0]) - .012) / .002, 0, 1)
                return d, np.where(np.abs(q[:, 0]) < .0105, METAL, DARK).astype(np.int8)
            self.solid(bone, run, c - .05, c + .05)

        def socket(P, got):
            c = v(0, 1.365, .152)
            d, rad, h = tube(P, c, v(0, 0, 1), .050, .022, .005)
            d = np.maximum(d, -np.maximum(np.abs(rad - .036) - .006, .010 - h))
            d = np.maximum(d, -np.maximum(rad - .018, -h + .004))
            a = np.arctan2(P[:, 0], P[:, 1] - c[1])
            lug = box(np.stack([rad * 1.0, (np.abs(((a + np.pi / 6) % (np.pi / 3)) - np.pi / 6)) * .05, h], 1), v(.050, 0, .004), v(.008, .008, .012), .002)
            d = np.minimum(d, lug)
            return d, np.where((rad < .0185), GLOW, METAL).astype(np.int8)
        self.solid("Chest", socket, v(-.08, 1.29, .10), v(.08, 1.44, .20))
        for s in (1, -1):
            a, b = v(s * .083, 1.215, .150), v(s * .070, 1.395, .158)

            def tank(P, got, a=a, b=b):
                d = capsule(P, a, b, .026, .026)
                t = (P - a) @ unit(b - a)
                d = d - .0035 * (np.abs(((t - .03) % .06) - .03) > .024) + self.fine * .003 * np.clip(1.3 - np.abs(np.abs(t - .09) - .06) / .002, 0, 1)
                return d, np.where(np.abs(t - .09) > .075, METAL, np.where(np.abs(t - .09) < .012, ACCENT, DARK)).astype(np.int8)
            self.solid("Chest", tank, np.minimum(a, b) - .05, np.maximum(a, b) + .05)
        # collar the helmet locks into
        def collar(P, got):
            t = (P[:, 1] - 1.548) + P[:, 2] * .30
            q = np.sqrt((P[:, 0] / 1.0) ** 2 + ((P[:, 2] - .008) / 1.02) ** 2)
            d = np.linalg.norm(np.stack([np.maximum(np.abs(q - .098) - .008, 0), np.maximum(np.abs(t) - .012, 0)], 1), axis=1) - .008
            a = np.arctan2(P[:, 0], -P[:, 2])
            d = d + self.fine * .003 * np.clip(1.3 - np.abs(((a + np.pi / 8) % (np.pi / 4)) - np.pi / 8) * .1 / .0030, 0, 1)
            return d, np.where(np.abs(t) < .0045, ACCENT, METAL).astype(np.int8)
        self.solid("Chest", collar, v(-.13, 1.48, -.14), v(.13, 1.62, .15))
        # ---- shoulder: a dome over a lame, both move with the arm
        C = ARM + v(.010, .012, 0)

        def pauldron(P, got):
            _, side, t = got[id(UPPER)]
            d = ellipsoid(P, C, v(.092, .094, .099))
            up = (P - C) @ unit(v(.55, .835, 0))
            e = smax(d, -up - .022 + .030 * np.abs(P[:, 2]) / .1, .005)
            e = smax(e, -(P[:, 0] - .148), .006)
            q = np.abs(P[:, 2])
            e = e + self.fine * .0034 * np.clip(1.25 - np.abs(q - .042 - (P[:, 0] - .2) * .12) / .0030, 0, 1)
            e = e - .004 * np.clip((.040 - q) / .003 + (P[:, 0] - .2) * 0, 0, 1)
            m = np.where((q < .036) & (P[:, 0] > .232) & (P[:, 0] < .246), ACCENT, PLATE)
            return e, m.astype(np.int8)
        self.solid("Arm", pauldron, C - .12, C + .12)
        P(UPPER, "Arm", [(18, .070), (12, .028), (168, .028), (162, .070), (120, .126), (90, .138), (60, .126)], .013, DARK, k=.004, grooves=[[(20, .082), (90, .108), (160, .082)]])
        self.ring(UPPER, "Arm", .176, .204, .005, STRAP, k=.002)
        E = ELBOW + UPPER.m[0] * .018 + v(0, 0, .024)

        def elbow(P, got):
            d = ellipsoid(P, E, v(.046, .056, .046))
            n = unit(UPPER.m[0] * .8 + v(0, 0, .75))
            h = (P - E) @ n
            e = smax(d, .004 - h, .004)
            rad = np.linalg.norm(P - E - h[:, None] * n, axis=1)
            e = e + self.fine * .003 * np.clip(1.25 - np.abs(rad - .024) / .002, 0, 1)
            return e, np.where(rad < .0235, METAL, PLATE).astype(np.int8)
        self.solid("Fore", elbow, E - .08, E + .08)
        # ---- forearm: a gauntlet in two shells, a console on the left one
        P(FORE, "Fore", [(-22, .050), (-30, .20), (6, .212), (90, .216), (174, .212), (210, .20), (202, .050), (150, .036), (90, .026), (30, .036)], .0125, k=.004, crown=lambda s, t: .006 * np.exp(-((s - deg(90)) / deg(34)) ** 2 - ((t - .10) / .07) ** 2),
          grooves=[[(34, .035), (42, .213)], [(146, .035), (138, .213)], [(42, .160), (138, .160)]], bolts=[(60, .195), (120, .195), (60, .05), (120, .05)], paint=[([(46, .168), (134, .168), (134, .176), (46, .176)], ACCENT)])
        P(FORE, "Fore", [(-62, .060), (-66, .185), (-38, .195), (-32, .055)], .008, DARK)
        self.ring(FORE, "Fore", .226, .250, .0125, METAL)
        self.ring(FORE, "Fore", .2345, .2405, .0145, GLOW, k=.001)
        # ---- hand
        W = WRIST + FD * .056 + _out * .019

        def back(P, got):
            q = (P - W) @ HAND.T
            r = polygon(q[:, 2], q[:, 1], [(-.040, .030), (-.036, -.022), (-.018, -.036), (.018, -.036), (.036, -.022), (.040, .024), (.012, .036), (-.022, .038)])
            d = smax(np.abs(q[:, 0] + (q[:, 2] / .045) ** 2 * .006) - .0062, r, .003)
            d = d + self.fine * .0025 * np.clip(1.25 - line(q[:, 2], q[:, 1], [(-.030, .012), (0, .020), (.030, .008)]) / .0026, 0, 1)
            return d, np.full(len(P), DARK, np.int8)
        self.solid("Hand", back, W - .07, W + .07)
        for f, (a, b, c, e, r) in FINGERS.items():
            for bone, p, q in ((f + "1", a, b), (f + "2", b, c)):
                mid, d_ = (p * .45 + q * .55), unit(q - p)
                o = unit(_out - d_ * np.dot(_out, d_)) if f != "Thumb" else unit(_out - _back * .7 - d_ * np.dot(_out - _back * .7, d_))
                m = np.stack([o, d_, np.cross(o, d_)])

                def run(P, got, c=mid + o * r * .72, m=m, half=v(.0052, np.linalg.norm(q - p) * .33, r * .82)):
                    q_ = (P - c) @ m.T
                    return smax(box(P, c, half, .0022, m), q_[:, 0] + (q_[:, 2] / half[2]) ** 2 * .0035 - .004, .002), np.full(len(P), DARK, np.int8)
                self.solid(bone, run, mid - .035, mid + .035)
        # ---- leg
        P(THIGH, "Leg", [(-34, .115), (-28, .300), (-8, .338), (18, .338), (60, .300), (98, .262), (106, .130), (70, .078), (22, .088)], .0145, k=.005, crown=lambda s, t: .006 * np.exp(-((s - deg(20)) / deg(30)) ** 2 - ((t - .18) / .09) ** 2),
          grooves=[[(-30, .235), (12, .262), (60, .22), (102, .20)], [(12, .262), (6, .335)], [(60, .22), (56, .082)]], bolts=[(30, .30), (84, .15), (-18, .13)], paint=[([(64, .225), (71, .222), (71, .085), (64, .085)], ACCENT)])
        P(TORSO, "Leg", [(64, .885), (56, .985), (98, 1.004), (132, .985), (126, .880), (94, .850)], .016, k=.005, gap=.016, grooves=[[(62, .93), (124, .93)]], bolts=[(94, .975)], mirror="both")
        self.ring(THIGH, "Leg", .345, .365, .005, STRAP, k=.002)
        K = KNEE + v(.004, .006, -.030)

        def knee(P, got):
            d = ellipsoid(P, K, v(.056, .074, .046))
            e = smax(d, P[:, 2] - K[2] - .004, .004)
            r = polygon(P[:, 0] - K[0], P[:, 1] - K[1], [(-.028, .040), (.028, .040), (.036, .0), (.018, -.046), (-.018, -.046), (-.036, 0)])
            e = e + self.fine * .0034 * np.clip(1.25 - np.abs(r) / .0030, 0, 1) - .004 * np.clip(-r / .003, 0, 1)
            return e, np.where(r < 0, METAL, PLATE).astype(np.int8)
        self.solid("Shin", knee, K - .10, K + .10)
        P(SHIN, "Shin", [(-66, .098), (-60, .30), (-34, .352), (0, .362), (34, .352), (60, .30), (66, .098), (30, .072), (0, .066), (-30, .072)], .0125, k=.004, crown=lambda s, t: .011 * np.exp(-(s / deg(13)) ** 2),
          grooves=[[(-62, .20), (-22, .225), (22, .225), (62, .20)], [(-22, .225), (-20, .356)], [(22, .225), (20, .356)]], bolts=[(-46, .13), (46, .13)], paint=[([(-60, .275), (60, .275), (59, .286), (-59, .286)], ACCENT)])
        P(SHIN, "Shin", [(112, .075), (106, .20), (130, .262), (180, .275), (180, .060)], .010, DARK, mirror="both", crown=lambda s, t: .004 * np.exp(-((np.abs(s) - np.pi) / deg(24)) ** 2), grooves=[[(110, .16), (180, .175)]])
        self.ring(SHIN, "Shin", .372, .396, .012, RIB, waves=2)
        # ---- boot: upper, toe cap, sole, and the lock on the outside
        T = v(.130, .0, 0)

        def outline(P, grow):
            x, z = P[:, 0] - T[0] - .10 * np.clip(-P[:, 2] - .02, 0, .2) * .25, P[:, 2]
            pts = [(-.032, .086), (.032, .086), (.042, .050), (.041, -.02), (.052, -.10), (.050, -.158), (.028, -.202), (-.012, -.208), (-.040, -.176), (-.046, -.11), (-.038, -.02), (-.041, .050)]
            return polygon(x, z, pts) - grow

        def sole(P, got):
            o = outline(P, .004)
            d = smax(o, np.abs(P[:, 1] - .016 - .012 * np.clip((-P[:, 2] - .13) / .08, 0, 1) ** 2) - .016, .004)
            groove = np.abs(((P[:, 2] + .3) % .022) - .011) < .0032
            return d + self.fine * .003 * groove * (P[:, 1] < .012) * (np.abs(P[:, 2] + .05) > .02), np.full(len(P), SOLE, np.int8)
        self.solid("Foot", sole, v(.06, -.01, -.23), v(.21, .07, .11))

        def cap(P, got):
            o = outline(P, .002)
            h = .040 + .056 * np.clip((P[:, 2] + .212) / .075, 0, 1) ** .6
            d = smax(smax(o, P[:, 1] - h, .022), P[:, 2] + .118 + np.abs(P[:, 0] - .135) * .35, .004)
            return smax(d, .02 - P[:, 1], .003), np.where(P[:, 2] > -.129 - np.abs(P[:, 0] - .135) * .35, ACCENT, PLATE).astype(np.int8)
        self.solid("Toe", cap, v(.06, 0, -.23), v(.21, .11, -.09))
        L = ANKLE + v(.050, -.020, .004)

        def lock(P, got):
            d, rad, h = tube(P, L, v(1, 0, 0), .026, .012, .003)
            d = np.maximum(d, -np.maximum(np.abs(rad - .015) - .003, .006 - h))
            q = box(P, v(.128, .058, .078), v(.030, .030, .018), .005)
            return np.minimum(d, q), np.full(len(P), METAL, np.int8)
        self.solid("Foot", lock, v(.08, .01, -.05), v(.21, .13, .11))
        # ---- helmet
        def shell(P):
            d = ellipsoid(P, HEAD, v(.113, .134, .143))
            d = smin(d, box(P, v(0, 1.640, -.052), v(.062, .042, .078), .030), .045)
            d = smin(d, ellipsoid(P, v(0, 1.655, .052), v(.084, .070, .078)), .05)
            x = np.abs(P[:, 0])
            for n, h in ((v(.80, -.28, -.53), .1130), (v(.86, .42, -.30), .1115), (v(.30, .78, -.55), .1330), (v(0, -.62, -.78), .1420)):  # flat cheeks, temples, brow and chin
                n = unit(n)
                d = smax(d, x * n[0] + (P[:, 1] - HEAD[1]) * n[1] + (P[:, 2] - HEAD[2]) * n[2] - h, .012)
            return d

        def opening(P):
            a = np.arctan2(P[:, 0], -(P[:, 2] - .01))
            return polygon(a * .122, P[:, 1], [(deg(x) * .122, y) for x, y in OPEN])

        def helmet(P, got):
            d, o = shell(P), opening(P)
            rim = .0045 * np.clip((.013 - o) / .003, 0, 1)
            y, z, x = P[:, 1], P[:, 2], np.abs(P[:, 0])
            e = d - rim
            crest = np.clip((.017 + .010 * np.clip((z + .1) / .2, 0, 1) - x) / .0025, 0, 1) * (y > 1.80)
            e = e - .0055 * crest
            a = np.arctan2(P[:, 0], -z)
            lines = [np.abs(x - .066 - (y - 1.80) * .2) + 9 * ((y < 1.795) | (z < -.062)), np.abs(y - 1.690 + (z - .02) * .18) + 9 * (z < .03), np.abs(z - .060 - (1.86 - y) * .16) + 9 * (y < 1.70)]
            for q in lines:
                e = e + self.fine * .0032 * np.clip(1.25 - q / .0030, 0, 1)
            jaw = (y < 1.625) & (z < -.05)
            for k in range(3):  # slits to breathe through
                q = np.maximum(np.abs(y - 1.612 + k * .0115) - .0024, x - .030 + k * .004)
                e = np.where((z < -.05) & (self.fine > 0), np.maximum(e, np.minimum(-q, d + .006)), e)
            e = np.maximum(e, np.minimum(-o, d + .020))  # the opening is deep
            m = np.where(o < .0125, DARK, PLATE)
            m = np.where(jaw & (x < .040), DARK, m)
            m = np.where((crest > .5), DARK, m)
            m = np.where((np.abs(x - .060) < .005) & (y > 1.80) & (z > -.05), ACCENT, m)
            return e, m.astype(np.int8)
        lo, hi = v(-.17, 1.54, -.19), v(.17, 1.90, .19)
        self.solid("Head", helmet, lo, hi)

        def visor(P, got):
            d = ellipsoid(P, VISOR, v(.106, .108, .128))
            d = smax(d, np.abs(P[:, 0]) * .40 - (P[:, 2] - VISOR[2]) * .90 - .1100, .02)
            d = smax(d, (P[:, 1] - 1.735) * .42 - (P[:, 2] - VISOR[2]) * .90 - .1085, .012)
            return smax(d, opening(P) - .010, .003), np.full(len(P), GLASS, np.int8)
        self.solid("Head", visor, lo, hi)

        def ears(P, got):
            c = v(.111, 1.702, .014)
            d, rad, h = tube(P, c, v(1, 0, 0), .034, .014, .005)
            d = np.maximum(d, -np.maximum(np.abs(rad - .0235) - .0028, .006 - h))
            d = np.minimum(d, box(P, v(.108, 1.760, -.028), v(.011, .010, .032), .004))
            d = np.minimum(d, capsule(P, v(.119, 1.715, .032), v(.118, 1.775, .060), .0046, .0034))
            m = np.where((np.abs(rad - .0235) < .0045) & (h > 0) & (h < .012), GLOW, METAL)
            m = np.where((P[:, 2] < -.0545) & (P[:, 1] > 1.75), LAMP, m)
            return d, m.astype(np.int8)
        self.solid("Head", ears, v(.08, 1.65, -.08), v(.16, 1.82, .08))
        self.hose = [v(.074, 1.622, -.072), v(.112, 1.600, -.030), v(.112, 1.555, .050), v(.085, 1.480, .118), v(.062, 1.418, .146)]

    def tubes(self, P):
        p = self.hose
        pts = [p[0]]
        for i in range(len(p) - 1):  # Catmull-Rom
            a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
            for u in (.25, .5, .75, 1):
                pts.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
        best, where, run = np.full(len(P), 1e9, np.float32), np.zeros(len(P), np.float32), 0
        for a, b in zip(pts[:-1], pts[1:]):
            ab = b - a
            long = np.linalg.norm(ab)
            h = np.clip((P - a) @ ab / (long * long), 0, 1)
            d = np.linalg.norm(P - a - h[:, None] * ab, axis=1)
            near = d < best
            best, where = np.where(near, d, best), np.where(near, run + h * long, where)
            run += long
        return best - .0108 - self.fine * .0016 * np.cos(where * 2 * np.pi / .0085), where / run

    def cloth(self, P, got):
        d = TORSO.body(got[id(TORSO)])
        d = smin(d, ellipsoid(P, v(.074, .945, .052), v(.090, .098, .078)), .06)          # seat
        d = smin(d, capsule(P, v(.045, 1.535, .028), v(.165, 1.475, .016), .046, .044), .045)  # trapezius
        d = smin(d, ellipsoid(P, ARM + v(.006, -.004, 0), v(.066, .070, .069)), .04)          # deltoid
        d = smin(d, THIGH.body(got[id(THIGH)]), .035)
        d = smin(d, UPPER.body(got[id(UPPER)]), .03)
        d = smin(d, capsule(P, LEG - v(0, .02, 0), v(.03, .90, .0), .075, .06), .04)
        arm = smin(UPPER.body(got[id(UPPER)]), FORE.body(got[id(FORE)]), .012)
        leg = smin(THIGH.body(got[id(THIGH)]), SHIN.body(got[id(SHIN)]), .014)
        return smin(smin(d, arm, .012), leg, .012)

    def hand(self, P):
        q = P - WRIST
        c = WRIST + FD * .052 - _back * .001
        d = smax(box(P, c, v(.0165, .050, .043), .015, HAND), -((P - WRIST) @ FD) - .012, .01)
        d = smin(d, capsule(P, WRIST - FD * .02, WRIST + FD * .03, .030, .027), .022)
        d = smin(d, capsule(P, FINGERS["Thumb"][0] - FD * .012 + _back * .012, FINGERS["Thumb"][1], .017, .0135), .016)
        for f, (a, b, e, g, r) in FINGERS.items():
            x = smin(smin(capsule(P, a - FD * .012, b, r * 1.12, r), capsule(P, b, e, r, r * .95), .004), capsule(P, e, g, r * .95, r * .86), .004)
            d = smin(d, x, .006)
        return d

    def boot(self, P):
        x = P[:, 0] - .130
        d = smin(ellipsoid(P, v(.128, .052, .020), v(.045, .060, .070)), ellipsoid(P, v(.133, .040, -.095), v(.047, .050, .100)), .05)
        d = smin(d, capsule(P, v(.125, .13, .022), v(.127, .06, .010), .043, .046), .03)
        return smax(d, .010 - P[:, 1], .006)

    def __call__(self, P, near=.03):
        P = P.astype(np.float32)
        sign = np.where(P[:, 0] < 0, -1, 1).astype(np.int8)
        real = P[:, 0]
        P = P.copy()
        P[:, 0] = np.abs(real)
        low, high = P.min(0) - near, P.max(0) + near
        hit = lambda a, b: bool((a < high).all() and (b > low).all())
        got = {id(l): l(P) for l in (TORSO, UPPER, FORE, THIGH, SHIN)}
        d = self.cloth(P, got)
        mat, bone = np.full(len(P), CLOTH, np.int8), np.full(len(P), -1, np.int16)
        # rubber folds where a body bends: flanks, elbow, knee, groin
        _, side, t = got[id(TORSO)]
        fold = np.clip((np.abs(side) - deg(26)) / .1, 0, 1) * np.clip((1.235 - t) / .01, 0, 1) * np.clip((t - 1.05) / .01, 0, 1) * (P[:, 0] < .17)
        arc = lambda q, c, w: np.clip((w - np.abs(q - c)) / .008, 0, 1)
        ft, tt = got[id(FORE)][2], got[id(THIGH)][2]
        limb = np.maximum(arc(ft, -.012, .034) * (np.abs(FORE(P)[0]) < .03), arc(tt, .418, .042) * (P[:, 1] < .62) * (P[:, 1] > .44))
        wave = lambda q, p: self.fine * .0021 * np.cos(q * 2 * np.pi / p)
        d = d - fold * wave(t, .0148) - np.where(limb > 0, limb * wave(np.where(P[:, 1] > .8, ft, tt), .0135), 0)
        mat[(fold > .5) | (limb > .5)] = RIB
        if hit(WRIST - .05, WRIST + .25):
            h = self.hand(P)
            c = (h < d)
            mat[c] = RIB
            d = smin(d, h, .008)
        if low[1] < .16:
            h = self.boot(P)
            mat[h < d] = RIB
            d = smin(d, h, .012)
        if hit(v(0, 1.36, -.12), v(.16, 1.66, .20)):
            h, u = self.tubes(P)
            c = h < d
            d, mat, bone = np.minimum(d, h), np.where(c, RIB, mat).astype(np.int8), np.where(c, -2, bone).astype(np.int16)
        names = self.bones
        for name, run, a, b in self.plates:
            if a[0] < 0:
                a, b = v(0, a[1], a[2]), v(max(b[0], -a[0]), b[1], b[2])
            if not hit(a, b):
                continue
            e, m = run(P, got)
            c = e < d
            if not c.any():
                continue
            d = np.minimum(d, e)
            mat[c] = m[c]
            if name in names:
                bone[c] = names.index(name)
            else:
                bone[c] = np.where(sign[c] > 0, names.index(name + "R"), names.index(name + "L"))
        return d, mat, bone

    def grad(self, P, h=.0008):
        e = np.array([(1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)], np.float32)
        g = sum(self(P + k * h)[0][:, None] * k for k in e)
        return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-12)
