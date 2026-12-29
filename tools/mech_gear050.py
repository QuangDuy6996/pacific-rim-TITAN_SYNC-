"""Fire, plasma and missiles for the films of tools/mech_reel050.py. Everything is led by the recorded state of the machines, so a film shows what the game's code asks for."""
import json
import math
import random
import bpy
from mathutils import Matrix, Vector


def glow(name, color, power, alpha=1.0, fade=False):
    """A light-giving material; the object's own colour alpha dims it. fade: soft at the rim, for flames and smoke."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    out, mix, clear, light, info, mul = (t.nodes.new(k) for k in ("ShaderNodeOutputMaterial", "ShaderNodeMixShader", "ShaderNodeBsdfTransparent", "ShaderNodeEmission", "ShaderNodeObjectInfo", "ShaderNodeMath"))
    light.inputs[0].default_value, light.inputs[1].default_value = (*color, 1), power
    mul.operation, mul.inputs[1].default_value = "MULTIPLY", alpha
    t.links.new(info.outputs["Alpha"], mul.inputs[0])
    last = mul.outputs[0]
    if fade:
        rim, sharp, by = t.nodes.new("ShaderNodeLayerWeight"), t.nodes.new("ShaderNodeMath"), t.nodes.new("ShaderNodeMath")
        rim.inputs[0].default_value = 0.35
        sharp.operation, by.operation = "SUBTRACT", "MULTIPLY"
        sharp.inputs[0].default_value = 1
        t.links.new(rim.outputs["Facing"], sharp.inputs[1])
        soft = t.nodes.new("ShaderNodeMath")
        soft.operation, soft.inputs[1].default_value = "POWER", 2.2
        t.links.new(sharp.outputs[0], soft.inputs[0])
        t.links.new(soft.outputs[0], by.inputs[0])
        t.links.new(last, by.inputs[1])
        last = by.outputs[0]
    t.links.new(last, mix.inputs[0])
    t.links.new(clear.outputs[0], mix.inputs[1])
    t.links.new(light.outputs[0], mix.inputs[2])
    t.links.new(mix.outputs[0], out.inputs[0])
    m.surface_render_method = "BLENDED"
    return m


def spindle(rings, sides=12):
    """rings: (radius, height), first and last closed to a point when the radius is 0."""
    v, f = [], []
    for r, h in rings:
        v += [(r * math.cos(k * math.tau / sides), r * math.sin(k * math.tau / sides), h) for k in range(sides)]
    for i in range(len(rings) - 1):
        f += [(i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k) for k in range(sides)]
    return v, f


class Gear:
    def __init__(self, scene, root, model, frames, rate, moves, to, k):
        """moves(frame): joint -> its movement in the model's own units."""
        self.scene, self.k, self.to = scene, k, to
        spec = json.loads((root / "assets_local" / "game" / model / "mech.json").read_text())
        self.sockets = {j: [(to @ Vector(s[:3]), to @ Vector(s[3:6]), s[6]) for s in rows] for j, rows in spec.get("sockets", {}).items()}
        self.rnd = random.Random(3)
        self.dials = {}
        for o in bpy.data.collections[f"{model}_LOD0"].objects:
            for look in ("Thrust", "Tube", "Plasma"):
                for tag in ("_L", "_R"):
                    if look + tag in o.name:
                        m = o.data.materials[0].copy()
                        o.data.materials[0] = m
                        self.dials[look + tag] = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Emission Strength"]
        self.blades = [o for o in bpy.data.collections[f"{model}_LOD0"].objects if "@Sword" in o.name or "@Blade" in o.name]
        white, orange, red, blue, pale = glow("FlameCore", (1, 0.86, 0.62), 12, 0.9, True), glow("FlameMid", (1, 0.42, 0.08), 7, 0.75, True), glow("FlameOuter", (1, 0.16, 0.03), 3, 0.5, True), glow("Beam", (0.1, 0.55, 1), 9, 0.6, True), glow("BeamCore", (0.75, 0.93, 1), 22)
        self.smoke = glow("Smoke", (0.42, 0.43, 0.45), 0.8, 0.4, True)
        self.blue, self.pale = blue, pale
        self.fire, self.lamps = {}, {}
        for j, rows in self.sockets.items():
            if not j.startswith("Engine"):
                continue
            parts = []
            mean = sum((x[0] for x in rows), Vector()) / len(rows), sum((x[1] for x in rows), Vector()).normalized(), 1.0
            for tag, mat, wide, long, jets in (("core", white, 0.8, 3.4, rows), ("mid", orange, 1.9, 8.5, [mean]), ("outer", red, 2.7, 13, [mean])):
                V, F, full = [], [], []
                for at, d, r in jets:
                    turn = d.to_track_quat("Z", "Y").to_matrix()
                    v, f = spindle([(0.72 * r * wide, 0), (0.95 * r * wide, 0.12), (0.8 * r * wide, 0.4), (0.4 * r * wide, 0.75), (0.02, 1)])
                    F += [tuple(i + len(V) for i in q) for q in f]
                    V += [at + turn @ Vector((x, y, h * 0.2)) for x, y, h in v]
                    full += [at + turn @ Vector((x, y, h * long)) for x, y, h in v]
                o = self.mesh(f"{j}_{tag}", V, F, mat)
                o.shape_key_add(name="Basis")
                key = o.shape_key_add(name="Full")
                for p, q in zip(key.data, full):
                    p.co = q
                parts.append((o, key))
            self.fire[j] = parts
        for t in "LR":
            self.lamps[t] = self.lamp(f"Fire{t}", (1, 0.45, 0.12)), self.lamp(f"Blue{t}", (0.25, 0.65, 1))
            if f"Caster_{t}" in self.sockets:
                at, d, r = self.sockets[f"Caster_{t}"][0]
                turn = d.to_track_quat("Z", "Y").to_matrix()
                made = []
                for name, mat, rings in (("ball", blue, [(0.05, -1.3), (1.0, -0.8), (1.35, 0), (1.0, 0.8), (0.05, 1.3)]), ("heart", pale, [(0.05, -0.7), (0.55, -0.4), (0.7, 0), (0.55, 0.4), (0.05, 0.7)]), ("beam", blue, [(0.7, 0), (1.5, 6), (1.35, 60), (1.5, 420)]), ("line", pale, [(0.4, 0), (0.62, 6), (0.6, 60), (0.62, 420)])):
                    v, f = spindle(rings, 16)
                    o = self.mesh(f"Caster{t}_{name}", [turn @ Vector(p) for p in v], f, mat)
                    made.append(o)
                self.fire[f"Caster_{t}"] = made, at
        v, f = spindle([(0.02, -1), (0.6, -0.8), (1, -0.1), (0.9, 0.35), (0.5, 0.85), (0.02, 1)], 10)
        self.puffs = [self.mesh(f"Puff{i}", v, f, self.smoke) for i in range(220)]
        v, f = spindle([(0.02, 1.3), (0.2, 0.9), (0.24, 0.5), (0.24, -0.9), (0.02, -0.9)][::-1], 8)
        steel = bpy.data.materials.new("Round")
        steel.diffuse_color = (0.3, 0.3, 0.3, 1)
        self.rounds = [self.mesh(f"Round{i}", v, f, steel) for i in range(8)]
        v, f = spindle([(0.1, -0.9), (0.3, -1.3), (0.2, -2.6), (0.02, -4)][::-1], 8)
        self.tails = [self.mesh(f"Tail{i}", v, f, white) for i in range(8)]
        # everything that flies is known before the first picture, so any picture can be drawn on its own
        self.shots, self.clouds = [], []
        for n, f in enumerate(frames):
            self.scan(n / rate, f, moves(f))

    def mesh(self, name, v, f, mat):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(p) for p in v], [], f)
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.materials.append(mat)
        o = bpy.data.objects.new(name, me)
        o.visible_shadow = False
        o.hide_render = True
        self.scene.collection.objects.link(o)
        return o

    def lamp(self, name, color):
        o = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
        o.data.color, o.data.shadow_soft_size, o.data.use_shadow, o.data.energy = color, 0.6, False, 0
        self.scene.collection.objects.link(o)
        return o

    def update(self, t, f, deform):
        """t: seconds, f: the recorded frame, deform: joint -> its movement in the model's own units."""
        big = Matrix.Scale(self.k, 4)
        g = f["gear"]
        for o in self.blades:
            o.hide_render = max(g["blade"]) < 0.02
        flick = 0.85 + 0.3 * self.rnd.random()
        for t_ in "LR":
            a = g[t_]
            for look, v in (("Thrust", 0.04 + 2 * a["thrust"] + 2.5 * a["hot"]), ("Plasma", 0.02 + 10 * a["charge"]), ("Tube", 7 * g["tube"])):
                if f"{look}_{t_}" in self.dials:
                    self.dials[f"{look}_{t_}"].default_value = v
            fire, blue = self.lamps[t_]
            for j in (f"EngineA_{t_}", f"EngineB_{t_}"):
                if j in self.fire:
                    for (o, key), power in zip(self.fire[j], (1, 1, 1)):
                        o.hide_render = a["thrust"] < 0.02
                        o.matrix_world = big @ deform[j]
                        key.value = min(1, a["thrust"] ** 1.3 * flick)
                        o.color = (1, 1, 1, min(1, a["thrust"] * 3))
                    at, d, _ = self.sockets[j][0]
                    fire.location = (big @ deform[j]) @ (at + d * 5)
            fire.data.energy = 9000 * a["thrust"] * flick
            c = f"Caster_{t_}"
            if c in self.fire:
                (ball, heart, beam, line), at = self.fire[c]
                M = big @ deform[c] @ Matrix.Translation(at)
                for o, s in ((ball, 0.25 + 1.1 * a["charge"]), (heart, 0.2 + 1.1 * a["charge"])):
                    o.hide_render = a["charge"] < 0.03
                    o.matrix_world = M @ Matrix.Scale(s * flick, 4)
                    o.color = (1, 1, 1, min(1, a["charge"] * 1.5))
                for o, wide in ((beam, 1.5), (line, 1.3)):
                    o.hide_render = a["beam"] < 0.03
                    o.color = (1, 1, 1, min(1, a["beam"] * 1.2))
                    ax = self.sockets[c][0][1]
                    s = max(0.05, a["beam"]) * wide * flick
                    o.matrix_world = M @ (Matrix.Scale(s, 4) @ Matrix.Scale(1 / s, 4, ax))
                blue.location = M @ (self.sockets[c][0][1] * 2.5)
                blue.data.energy = 3500 * a["charge"] * flick + 16000 * a["beam"]
        for i, o in enumerate(self.rounds):
            shot = self.shots[i] if i < len(self.shots) else None
            gone = t - shot[0] if shot else 9
            o.hide_render = self.tails[i].hide_render = not 0 <= gone <= 1.6
            if 0 <= gone <= 1.6:
                p, d = self.path(shot, gone)
                o.matrix_world = Matrix.Translation(p) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Scale(0.55, 4)
                self.tails[i].matrix_world = o.matrix_world
                self.tails[i].color = (1, 1, 1, 1)
        alive = [c for c in self.clouds if 0 <= t - c[0] < c[4]][-220:]
        for i, o in enumerate(self.puffs):
            c = alive[i] if i < len(alive) else None
            u = (t - c[0]) / c[4] if c else -1
            o.hide_render = u < 0
            if u >= 0:
                o.location = c[1] + c[2] * (1 - math.exp(-2.2 * (t - c[0]))) / 2.2
                o.scale = [c[3] * (0.8 + 2.6 * u ** 0.6)] * 3
                o.color = (1, 1, 1, (1 - u) ** 1.4 * 0.8)

    def path(self, shot, gone):
        """Out of the tube, then over towards what stands in front."""
        ahead = Vector((shot[2].x + shot[3], shot[2].y, 0)).normalized()
        bend = min(1, gone * 1.6)
        d = (shot[2] * (1 - bend) + (ahead + Vector((0, 0, 0.05))) * bend).normalized()
        return shot[1] + shot[2] * (24 * gone) + ahead * (70 * gone * gone) + Vector((0, 0, 3 * math.sin(min(1, gone) * math.pi))), d

    def scan(self, t, f, deform):
        big, g = Matrix.Scale(self.k, 4), f["gear"]
        for e in f.get("events") or []:
            if e[0] == "mark" and e[4] == "MissileFire" and "Rack_L" in self.sockets:
                n = len(self.shots)
                j = "Rack_L" if n % 2 else "Rack_R"
                at, d, _ = self.sockets[j][(n // 2 * 3 + n % 2) % 4]
                M = big @ deform[j]
                self.shots.append((t, M @ at, (M.to_3x3() @ d).normalized(), self.rnd.uniform(-0.12, 0.12)))
                for q in range(48):
                    p, way = self.path(self.shots[-1], q / 30)
                    self.clouds.append((t + q / 30, p - way * 1.2, Vector((0, 0, 0.6)), 0.3, 0.7))
            if e[0] == "mark" and e[4] in ("Vent", "ThrustOut", "PlasmaEnd"):
                side = e[3]
                joints = ["Rack_L", "Rack_R"] if e[5] in ("Missiles", "ChestBarrage") else [f"Caster_{side}"] if "Plasma" in e[5] else [f"EngineA_{side}", f"EngineB_{side}"]
                for j in joints:
                    for k in range(5):
                        at, d, _ = self.rnd.choice(self.sockets[j])
                        M = big @ deform[j]
                        self.clouds.append((t + k * 0.07, M @ at, (M.to_3x3() @ d).normalized() * 6 + Vector((0, 0, 2)), 0.5, 1.1))
        for t_ in "LR":
            if g[t_]["thrust"] > 0.5:
                j = self.rnd.choice((f"EngineA_{t_}", f"EngineB_{t_}"))
                if j in self.sockets:
                    at, d, _ = self.rnd.choice(self.sockets[j])
                    M = big @ deform[j]
                    self.clouds.append((t, M @ (at + d * 11), (M.to_3x3() @ d).normalized() * 9, 0.5, 0.8))
