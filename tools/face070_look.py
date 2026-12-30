"""Pictures of the pilot's face for tools/face070.py: the same colours and the same poses as src/client/PilotFace.luau, in the helmet of the game model when it is there."""
import bpy, json, math
import numpy as np
from mathutils import Matrix, Vector
TONES = {"A": ((.80, .58, .46), (.62, .26, .22), (.10, .070, .055), (.30, .42, .50), 1.0), "B": ((.62, .42, .30), (.52, .20, .17), (.030, .024, .024), (.24, .14, .07), .0)}  # skin, red, hair, iris, stubble


def paint(pic, tone):
    skin, red, hair, iris, beard = [np.array(x) for x in TONES[tone]]
    l, r, h, s = [pic[..., k:k + 1] for k in range(4)]
    yy, xx = np.mgrid[0:256, 0:256]
    c = skin * (l / .74) ** 1.15; c = c * (1 - r) + red * (l / .74) * r
    c = c * (1 - s * beard * .55) + hair * s * beard * .55
    c = c * (1 - h) + hair * h
    eye, plain = (xx >= 192) & (yy < 64), (xx >= 192) & (yy >= 64) & (h[..., 0] < .5)
    e = np.where(s > .75, iris * l * 1.7, np.array((1, .97, .94)) * l * (1 - r) + np.array((.8, .35, .3)) * r * l)
    c[eye] = e[eye]; c[plain] = np.repeat(l, 3, 2)[plain] * np.array((.55, .60, .70))
    return np.clip(c, 0, 1)


def look(out, P, T, N, U, W, G, GT, GN, pic, order, rest, root):
    scene = bpy.context.scene
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    M = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    def mat(name, color=None, image=None, rough=.5, metal=0, alpha=1, sss=0):
        m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rough, metal
        if image is not None:
            t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = image; m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
        else: b.inputs["Base Color"].default_value = (*color, 1)
        if alpha < 1: b.inputs["Transmission Weight"].default_value = 1 - alpha; b.inputs["IOR"].default_value = 1.05
        return m
    def thing(name, P, T, N, m, U=None):
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in P], [], T.tolist()); me.materials.append(m)
        if N is not None: me.normals_split_custom_set([tuple(n) for n in N[T].reshape(-1, 3)])
        if U is not None:
            l = me.uv_layers.new(); q = U[T].reshape(-1, 2).copy(); q[:, 1] = 1 - q[:, 1]; l.uv.foreach_set("vector", q.astype(np.float32).ravel())
        o = bpy.data.objects.new(name, me); o.matrix_world = M; scene.collection.objects.link(o); return o
    faces = {}
    for tone in TONES:
        im = bpy.data.images.new("skin" + tone, 256, 256); c = np.ones((256, 256, 4), np.float32); c[..., :3] = paint(pic, tone)
        im.pixels.foreach_set(c[::-1].ravel()); im.update(); faces[tone] = mat("face" + tone, image=im, rough=.48)
    f = thing("face", P, T, N, faces["A"], U)
    glass = thing("glass", G, GT, GN, mat("glass", (.55, .62, .70), rough=.02, alpha=.15))
    d = root / "assets_local/game/Pilot"
    if (d / "mech.json").exists():
        row = json.loads((d / "mech.json").read_text())["lods"][0]; raw = (d / "lod0.bin").read_bytes()
        shell = []
        for r in row:
            q = np.frombuffer(raw, "<f4", r["verts"] * 3, r["at"]).reshape(-1, 3)
            at = r["at"] + r["verts"] * 20 + r["normals"] * 3; at = (at + 3) // 4 * 4 + r["uvs"] * 8
            t = np.frombuffer(raw, "<u4", r["tris"] * 3, at).reshape(-1, 3).astype(int)
            if r["look"] != "Visor": shell.append((q, t))
        for q, t in shell:
            mid = q[t].mean(1)
            from pilot_field060 import Field, GLASS
            m = Field(False)(mid.astype(np.float32))[1]
            h = thing("helmet", q, t[(m != GLASS)], None, mat("shell", (.32, .36, .42), rough=.4, metal=.3)); h.data.shade_smooth()
    for e, at, c, z in ((14, (.5, -1.0, 2.2), (1, .80, .58), .5), (9, (-.9, -.7, 1.7), (.55, .75, 1), .5), (12, (.7, .6, 2.1), (.6, .75, 1), .4), (4, (0, -.8, 1.35), (1, .6, .35), .3)):
        l = bpy.data.lights.new("l", "AREA"); l.energy, l.size, l.color = e, z, c; q = bpy.data.objects.new("l", l); q.location = at
        q.rotation_euler = (Vector((0, 0, 1.72)) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); scene.collection.objects.link(q)
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); scene.collection.objects.link(co); scene.camera = co
    scene.render.engine = "CYCLES"; scene.cycles.samples = 40; scene.cycles.use_denoising = True; scene.render.resolution_x, scene.render.resolution_y = 560, 560
    scene.world = bpy.data.worlds.new("w"); scene.world.color = (.03, .035, .045); scene.view_settings.view_transform = "Standard"
    R = np.array([rest[b] for b in order]); rot = lambda x, y: np.array(Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X"))
    for name, tone, eye, pose, helm, lens in (("calm", "A", (.06, 1.725, -.42), {}, False, 70), ("blink", "B", (-.10, 1.735, -.42), {"lid": 1.0}, False, 70),
                                              ("shout", "B", (-.14, 1.70, -.42), {"jaw": .17, "brow": -.004, "eye": (0, .25)}, False, 60), ("helmet", "A", (.16, 1.76, -.70), {"eye": (0, -.2)}, True, 55), ("helmetB", "B", (-.22, 1.72, -.66), {"lid": .25}, True, 55)):
        X = {b: (np.eye(3), np.zeros(3)) for b in order}
        X["Jaw"] = (rot(-pose.get("jaw", 0), 0), np.zeros(3))
        for n in "RL": X["Lid" + n], X["Eye" + n], X["Brow" + n] = (rot(-pose.get("lid", 0) * .76, 0), np.zeros(3)), (rot(*pose.get("eye", (0, 0))), np.zeros(3)), (np.eye(3), np.array((0, pose.get("brow", 0), 0)))
        Y = np.zeros_like(P)
        for k, b in enumerate(order):
            w = ((W[:, 0] == k) * W[:, 2] + (W[:, 1] == k) * (1 - W[:, 2]))[:, None]; m, t = X[b]
            Y += w * ((P - R[k]) @ m.T + R[k] + t)
        f.data.vertices.foreach_set("co", Y.astype(np.float32).ravel()); f.data.update(); f.data.materials[0] = faces[tone]
        glass.hide_render = not helm
        for o in scene.objects:
            if o.name.startswith("helmet"): o.hide_render = not helm
        e, c = M @ Vector(eye), M @ Vector((0, 1.715, -.03)); co.location = e; co.rotation_euler = (c - e).to_track_quat("-Z", "Y").to_euler(); cam.lens = lens
        scene.render.filepath = str(out / name); bpy.ops.render.render(write_still=True)
