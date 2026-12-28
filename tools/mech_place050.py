"""Puts TS01's real meshes and textures into a local QA place, without uploading anything.

blender -b --factory-startup -P tools/mech_place050.py -- pack <folder>     from art/HeroMech_TS01_RC.blend, which is only read
python -X utf8 tools/mech_place050.py place <folder>                        after tools/build.py; writes build/TS01QA050.rbxlx

The place holds the data as text. When Play starts, the client builds the parts with EditableMesh and EditableImage and
then runs the game's own scripts unchanged but for one line: a mesh built this way has no MeshId, so the check for one
also accepts its content. Studio only, never publish this copy.
"""
import base64, json, struct, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAPS = {"ColorMap": ("color", 3), "NormalMap": ("normal", 3), "MetalnessMap": ("metalness", 1), "RoughnessMap": ("roughness", 1)}
SIDE = 1024  # the largest EditableImage


def pack(folder):
    import bpy
    import numpy as np
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "art" / "HeroMech_TS01_RC.blend"))
    blob, rows, total = bytearray(), [], 0
    for o in sorted((o for o in bpy.data.objects if o.type == "MESH" and "joint" in o), key=lambda o: o.name):
        me = o.data
        me.calc_loop_triangles()
        t = len(me.loop_triangles)
        co = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        co = (co - (co.min(0) + co.max(0)) / 2)[:, (0, 2, 1)] * np.array((-1, 1, 1), np.float32)
        loops, lv = np.empty(t * 3, np.int32), np.empty(len(me.loops), np.int32)
        me.loop_triangles.foreach_get("loops", loops)
        me.loops.foreach_get("vertex_index", lv)
        ln = np.empty(len(me.loops) * 3, np.float32)
        me.corner_normals.foreach_get("vector", ln)
        ln = ln.reshape(-1, 3)[:, (0, 2, 1)] * np.array((-1, 1, 1), np.float32)
        uv = np.zeros((len(me.loops), 2), np.float32)
        if me.uv_layers.active:
            flat = np.empty(len(me.loops) * 2, np.float32)
            me.uv_layers.active.uv.foreach_get("vector", flat)
            uv = flat.reshape(-1, 2) * (1, -1) + (0, 1)
        un, ni = np.unique(np.round(ln[loops], 3).astype(np.float32), axis=0, return_inverse=True)
        uu, ui = np.unique(np.round(uv[loops], 5).astype(np.float32), axis=0, return_inverse=True)
        rows.append([o.name, len(blob), len(co), len(un), len(uu), t])
        for a in (co.astype(np.float32), un, uu, lv[loops].astype(np.uint32), ni.astype(np.uint32), ui.astype(np.uint32)):
            blob += a.tobytes()
        total += t
    (folder / "mesh.bin").write_bytes(blob)
    (folder / "mesh.json").write_text(json.dumps(rows))
    for name, (kind, channels) in MAPS.items():
        im = bpy.data.images.load(str(ROOT / "art" / "textures" / f"ts01rc_{kind}.png"))
        im.scale(SIDE, SIDE)
        px = np.empty(SIDE * SIDE * 4, np.float32)
        im.pixels.foreach_get(px)
        px = (np.clip(px.reshape(SIDE, SIDE, 4)[::-1, :, :channels], 0, 1) * 255 + 0.5).astype(np.uint8)
        (folder / f"{name}.raw").write_bytes(px.tobytes())
    print("PLACE pack", len(rows), "parts", total, "triangles", len(blob), "bytes")


BUILD = r'''
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "QA copy, Studio only")
do
    local began = os.clock()
    local store = game:GetService("ReplicatedStorage"):WaitForChild("TS01Data")
    local assets, codec = game:GetService("AssetService"), game:GetService("EncodingService")
    local function read(name: string): buffer
        local folder = store:WaitForChild(name)
        local count = folder:GetAttribute("Count") :: number
        local text = table.create(count)
        for i = 1, count do
            text[i] = (folder:WaitForChild(tostring(i)) :: StringValue).Value
        end
        return codec:Base64Decode(buffer.fromstring(table.concat(text)))
    end
    local ok, problem = pcall(function()
        local maps: any = {}
        for _, m in { { "ColorMap", 3 }, { "NormalMap", 3 }, { "MetalnessMap", 1 }, { "RoughnessMap", 1 } } do
            local raw, n, side = read(m[1] :: string), m[2] :: number, SIDE
            local out = buffer.create(side * side * 4)
            for i = 0, side * side - 1 do
                local r = buffer.readu8(raw, i * n)
                local g = if n == 3 then buffer.readu8(raw, i * n + 1) else r
                local b = if n == 3 then buffer.readu8(raw, i * n + 2) else r
                buffer.writeu32(out, i * 4, 0xff000000 + b * 65536 + g * 256 + r)
            end
            local image = assets:CreateEditableImage({ Size = Vector2.new(side, side) })
            image:WritePixelsBuffer(Vector2.zero, Vector2.new(side, side), out)
            maps[m[1]] = Content.fromObject(image)
            task.wait()
        end
        local skin = assets:CreateSurfaceAppearanceAsync(maps)
        local raw, list = read("Mesh"), {}
        for _, row in require(script.Parent.HeroParts).parts do
            list[row[1]] = row
        end
        local model, count = Instance.new("Model"), 0
        model.Name = "HeroMech_TS01_RC"
        for _, r in game:GetService("HttpService"):JSONDecode((store:WaitForChild("Rows") :: StringValue).Value) do
            local mesh, at = assets:CreateEditableMesh(), r[2]
            local function f32(): number
                at += 4
                return buffer.readf32(raw, at - 4)
            end
            local v, n, u = table.create(r[3]), table.create(r[4]), table.create(r[5])
            for i = 1, r[3] do
                v[i] = mesh:AddVertex(Vector3.new(f32(), f32(), f32()))
            end
            for i = 1, r[4] do
                n[i] = mesh:AddNormal(Vector3.new(f32(), f32(), f32()))
            end
            for i = 1, r[5] do
                u[i] = mesh:AddUV(Vector2.new(f32(), f32()))
            end
            local many = r[6] * 3
            for i = 0, r[6] - 1 do
                local a = at + i * 12
                local function pick(from: { number }, base: number): (number, number, number)
                    return from[buffer.readu32(raw, base) + 1], from[buffer.readu32(raw, base + 4) + 1], from[buffer.readu32(raw, base + 8) + 1]
                end
                local face = mesh:AddTriangle(pick(v, a))
                mesh:SetFaceNormals(face, { pick(n, a + many * 4) })
                mesh:SetFaceUVs(face, { pick(u, a + many * 8) })
            end
            -- A mesh that can still grow is charged for the largest size there is. A fixed copy costs what it holds.
            local fixed = assets:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
            mesh:Destroy()
            local part, row = assets:CreateMeshPartAsync(Content.fromObject(fixed)), list[r[1]]
            part.Name, part.Anchored = r[1], true
            part.Size = Vector3.new(row[7], row[8], row[9])
            part.CFrame = CFrame.new(row[4], row[5], row[6])
            if row[3] == "Armor" then
                skin:Clone().Parent = part
            end
            part.Parent = model
            count += 1
            if count % 6 == 0 then
                task.wait()
            end
        end
        model.Parent = game:GetService("ReplicatedStorage")
        print("TS01_QA parts", count)
    end)
    print("TS01_QA built", ok, problem or "", string.format("%.1f s", os.clock() - began))
end
'''


def place(folder):
    import xml.etree.ElementTree as ET
    folder = Path(folder)
    tree = ET.parse(ROOT / "build" / "TitanSync.rbxlx")
    source = {i.find("Properties/*[@name='Name']").text: i.find("Properties/*[@name='Source']") for i in tree.iter("Item") if i.find("Properties/*[@name='Source']") is not None}

    def once(element, old, new):
        assert element.text.count(old) == 1, "patch point moved: " + old
        element.text = element.text.replace(old, new)

    once(source["HeroRig"], 'if (p.MeshId or "") == "" then', 'if (p.MeshId or "") == "" and p.MeshContent.SourceType ~= Enum.ContentSourceType.Object then')
    lines = source["Play"].text.split("\n", 1)
    assert lines[0].startswith("--!"), "Play no longer starts with its mode line"
    source["Play"].text = lines[0] + BUILD.replace("SIDE", str(SIDE)) + lines[1]
    source["Host"].text = 'assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "QA copy, Studio only")\n' + source["Host"].text
    storage = next(i for i in tree.iter("Item") if i.get("class") == "ReplicatedStorage")
    serial = iter(range(10 ** 6))

    def item(up, kind, name, value=None, count=None):
        it = ET.SubElement(up, "Item", {"class": kind, "referent": f"TS01_{next(serial)}"})
        p = ET.SubElement(it, "Properties")
        ET.SubElement(p, "string", name="Name").text = name
        if value is not None:
            ET.SubElement(p, "string", name="Value").text = value
        if count is not None:  # attribute table: one number
            raw = struct.pack("<I", 1) + struct.pack("<I", 5) + b"Count" + b"\x06" + struct.pack("<d", count)
            ET.SubElement(p, "BinaryString", name="AttributesSerialize").text = base64.b64encode(raw).decode()
        return it

    data = item(storage, "Folder", "TS01Data")
    item(data, "StringValue", "Rows", (folder / "mesh.json").read_text())
    for name in ["Mesh", *MAPS]:
        text = base64.b64encode((folder / ("mesh.bin" if name == "Mesh" else f"{name}.raw")).read_bytes()).decode()
        chunks = [text[i:i + 190000] for i in range(0, len(text), 190000)]
        up = item(data, "Folder", name, count=len(chunks))
        for i, c in enumerate(chunks):
            item(up, "StringValue", str(i + 1), c)
    out = ROOT / "build" / "TS01QA050.rbxlx"
    tree.write(out, encoding="utf-8")
    print("PLACE", out.name, f"{out.stat().st_size / 1e6:.1f} MB")


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
{"pack": pack, "place": place}[args[0]](args[1])
