--!strict
-- Builds one of the converted models on this client and lets a pose from HeavyLocomotion move it.
-- One skinned MeshPart per material, so a whole mech costs a handful of draws. Nothing is uploaded: mesh and pictures come
-- from data in the place (Studio copies only). A released game would put imported MeshParts with the same bones here instead.
local Assets, Codec, Http = game:GetService("AssetService"), game:GetService("EncodingService"), game:GetService("HttpService")
local V, F = Vector3.new, CFrame.new
local Body = {}
Body.__index = Body

local function read(folder: Instance): buffer
    local n = folder:GetAttribute("Count") :: number
    local text = table.create(n)
    for i = 1, n do
        text[i] = (folder:WaitForChild(tostring(i)) :: StringValue).Value
    end
    local packed = Codec:Base64Decode(buffer.fromstring(table.concat(text)))
    return Codec:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
end

function Body.spec(data: Instance): any
    return Http:JSONDecode((data:WaitForChild("Spec") :: StringValue).Value)
end

-- data: the model's folder. level: 0..2. Yields; gives up quietly when stop() turns true.
function Body.build(data: Instance, scale: number, level: number, stop: () -> boolean): any
    local spec = Body.spec(data)
    local self: any = setmetatable({ spec = spec, scale = scale, parts = {}, loose = {}, made = {}, skins = {}, lit = {}, lamps = {}, model = Instance.new("Model"), triangles = 0, bones = 0, level = level }, Body)
    self.model.Name = spec.name
    local clock, times = os.clock(), {}
    local function mark(what: string)
        times[what] = (times[what] or 0) + os.clock() - clock
        clock = os.clock()
    end
    local raw = read(data:WaitForChild(`lod{level}`))
    mark("read")
    for _, row in spec.lods[level + 1] do
        local at = row.at
        local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
        local points = table.create(row.verts)
        for i = 1, row.verts do
            local p = V(buffer.readf32(raw, at), buffer.readf32(raw, at + 4), buffer.readf32(raw, at + 8)) * scale
            points[i] = p
            low, high = low:Min(p), high:Max(p)
            at += 12
        end
        local middle = (low + high) / 2
        local mesh = Assets:CreateEditableMesh() -- charged for the largest size there is until the fixed copy replaces it
        if not mesh then
            error(`mesh budget reached at {row.look}`)
        end
        local index, weight = at, at + row.verts * 4
        at += row.verts * 8
        local ids: { [number]: number }, names = {}, {}
        local vs = table.create(row.verts)
        for i = 1, row.verts do
            local v = mesh:AddVertex(points[i] - middle)
            vs[i] = v
            local b, w = {}, {}
            for k = 0, 3 do
                local x = buffer.readu8(raw, weight + (i - 1) * 4 + k)
                if x > 0 then
                    local j = buffer.readu8(raw, index + (i - 1) * 4 + k)
                    if not ids[j] then
                        local name = spec.order[j + 1]
                        local r = spec.joints[name]
                        ids[j] = mesh:AddBone({ Name = name, Virtual = false, CFrame = F(V(r[1], r[2], r[3]) * scale - middle) })
                        table.insert(names, name)
                    end
                    table.insert(b, ids[j])
                    table.insert(w, x / 255)
                end
            end
            mesh:SetVertexBones(v, b)
            mesh:SetVertexBoneWeights(v, w)
        end
        mark("vertices")
        local ns = table.create(row.normals)
        for i = 1, row.normals do
            ns[i] = mesh:AddNormal(V(buffer.readi8(raw, at), buffer.readi8(raw, at + 1), buffer.readi8(raw, at + 2)).Unit)
            at += 3
        end
        at = math.ceil(at / 4) * 4
        local us = table.create(row.uvs)
        for i = 1, row.uvs do
            us[i] = mesh:AddUV(Vector2.new(buffer.readf32(raw, at), buffer.readf32(raw, at + 4)))
            at += 8
        end
        local many = row.tris * 12
        for i = 0, row.tris - 1 do
            local function pick(from: { number }, base: number): (number, number, number)
                return from[buffer.readu32(raw, base) + 1], from[buffer.readu32(raw, base + 4) + 1], from[buffer.readu32(raw, base + 8) + 1]
            end
            local face = mesh:AddTriangle(pick(vs, at + i * 12))
            mesh:SetFaceNormals(face, { pick(ns, at + many + i * 12) })
            mesh:SetFaceUVs(face, { pick(us, at + many * 2 + i * 12) })
            if i % 4000 == 3999 then
                task.wait()
                if stop() then mesh:Destroy() self:Destroy() return nil end
            end
        end
        mark("faces")
        local fixed = Assets:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
        mesh:Destroy()
        table.insert(self.made, fixed)
        local part = Assets:CreateMeshPartAsync(Content.fromObject(fixed))
        mark("engine")
        part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = row.look, true, false, false, false
        part.DoubleSided = true -- plates are thin shells: without it bent fingers and the chin show holes
        local look, apart = string.match(row.look, "^([^@~]+)@?(.*)$")
        local glow = spec.glow[look]
        if glow then
            part.Material, part.Color = Enum.Material.Neon, Color3.new(glow[1], glow[2], glow[3])
            table.insert(self.lamps, { part = part, color = part.Color, look = look })
        end
        local bones = {}
        for _, name in names do
            local r = spec.joints[name]
            local bone = Instance.new("Bone")
            bone.Name, bone.CFrame = name, F(V(r[1], r[2], r[3]) * scale - middle)
            bone.Parent = part
            table.insert(bones, { bone, name, bone.CFrame:Inverse() })
        end
        part.Parent = self.model
        local entry = { part = part, bones = bones, middle = middle }
        table.insert(self.parts, entry)
        if apart ~= "" and string.sub(apart, 1, 1) ~= "~" then
            part.Transparency = 1
            table.insert(self.loose, part)
        end
        self.triangles += row.tris
        self.bones += #bones
        task.wait()
        if stop() then self:Destroy() return nil end
    end
    for _, sheet in spec.sheets do
        local maps: any = {}
        for kind, slot in { color = "ColorMap", normal = "NormalMap", metal = "MetalnessMap", rough = "RoughnessMap", glow = "EmissiveMask" } do
            local folder = data:FindFirstChild(`{sheet}_{kind}`)
            if folder then
                local pixels = read(folder)
                local size = Vector2.one * math.sqrt(buffer.len(pixels) / 4)
                local image = Assets:CreateEditableImage({ Size = size })
                if not image then
                    error(`picture budget reached at {folder.Name}`)
                end
                image:WritePixelsBuffer(Vector2.zero, size, pixels)
                maps[slot] = Content.fromObject(image)
                table.insert(self.made, image)
                task.wait()
                if stop() then self:Destroy() return nil end
            end
        end
        local skin = Assets:CreateSurfaceAppearanceAsync(maps)
        if maps.EmissiveMask then
            skin.EmissiveStrength = 3
        end
        self.skins[tostring(sheet)] = skin
    end
    for _, e in self.parts do
        local look, lit = string.match(e.part.Name, "^([^@~]+)~?(.*)$")
        local skin = self.skins[look :: string]
        if skin then
            local mine = skin:Clone()
            mine.Parent = e.part
            if lit ~= "" then
                self.lit[lit :: string] = self.lit[lit :: string] or {}
                table.insert(self.lit[lit :: string], mine)
            end
        end
    end
    mark("pictures")
    local words = {}
    for k, v in times do
        table.insert(words, string.format("%s %.1f", k, v))
    end
    self.times = table.concat(words, ", ")
    return self
end

-- Lays a pose on every mesh. at: where the body stands, so that the engine culls by the right box.
function Body:show(pose: any, at: Vector3)
    for _, e in self.parts do
        local home = F(at + e.middle)
        e.part.CFrame = home
        local back = home:Inverse()
        for _, b in e.bones do
            local cf = pose[b[2]]
            if cf then
                b[1].Transform = b[3] * (back * cf)
            end
        end
    end
end
-- The pilot's eyes are behind the visor: the hull must not stand before the lens, the arms stay.
function Body:inside(on: boolean)
    if self.hidden ~= on then
        self.hidden = on
        for _, e in self.parts do
            e.part.LocalTransparencyModifier = if on then 1 else 0
        end
    end
end
function Body:weapon(out: number)
    for _, p in self.loose do
        p.Transparency = if out > 0.02 then 0 else 1
    end
end
-- 0 is dark, 1 is running. Reactor and visor are meshes of their own; the depth of the fan stays because only its own light grows.
function Body:light(reactor: number, visor: number, lamps: number)
    for _, s in self.lit.Turbine or {} do
        s.EmissiveStrength = 0.1 + reactor * reactor * 45 -- the engine multiplies by the paint, and blades are nearly black (0.08)
        local a, b = math.clamp(reactor / 0.55, 0, 1), math.clamp((reactor - 0.55) / 0.65, 0, 1) -- as MechMaintenance.heatColor
        s.EmissiveTint = Color3.new(0.55 + 0.45 * a, 0.03 + 0.27 * a + 0.5 * b, 0.01 + 0.05 * a + 0.5 * b)
    end
    for _, s in self.lit.Visor or {} do
        s.EmissiveStrength = 0.03 + visor * 4
    end
    for _, l in self.lamps do
        if string.sub(l.look, -2, -2) == "_" then
            continue -- a lamp of one arm: see glow
        end
        l.part.Material = if lamps > 0.05 then Enum.Material.Neon else Enum.Material.Glass
        l.part.Color = l.color:Lerp(Color3.new(0.05, 0.05, 0.06), 1 - math.clamp(lamps, 0, 1))
    end
end
-- Lamps that belong to one weapon: look is Thrust_L, Tube_R and so on. hot: 0..1 from its own colour towards white.
function Body:glow(look: string, level: number, hot: number)
    for _, l in self.lamps do
        if l.look == look then
            local on = level > 0.03
            local color = l.color:Lerp(Color3.new(1, 1, 1), math.clamp(hot, 0, 1) * 0.85):Lerp(Color3.new(0.05, 0.05, 0.06), 1 - math.clamp(level, 0, 1))
            l.part.Material = if on then Enum.Material.Neon else Enum.Material.Metal
            l.part.Color = color
        end
    end
end
function Body:Destroy()
    self.model:Destroy()
    for _, x in self.made do
        x:Destroy()
    end
    table.clear(self.made)
    table.clear(self.parts)
end
return Body
