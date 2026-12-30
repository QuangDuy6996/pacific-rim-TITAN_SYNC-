--!strict
-- Builds one of the converted models on this client and lets a pose from HeavyLocomotion move it.
-- One skinned MeshPart per material, so a whole mech costs a handful of draws. Nothing is uploaded: mesh and pictures come
-- from data in the place (Studio copies only). A released game would put imported MeshParts with the same bones here instead.
local Assets, Codec, Http = game:GetService("AssetService"), game:GetService("EncodingService"), game:GetService("HttpService")
local turn = require(script.Parent.MeshTurn) :: any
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

-- What a model needs of the engine's small budget is made once and lent to every body of that kind; the last one to leave gives it back.
local store: { [string]: any } = {}
local function lend(self: any, key: string, make: () -> any, stop: () -> boolean): any
    while store[key] and not store[key].thing do
        task.wait()
        if stop() then return nil end
    end
    local e = store[key]
    if not e then
        e = { users = 0 }
        store[key] = e
        local ok, thing = pcall(make)
        if not ok or not thing then
            store[key] = nil
            if ok then return nil end
            error(thing, 0)
        end
        e.thing = thing
    end
    e.users += 1
    table.insert(self.made, key)
    return e.thing
end
local function giveBack(key: string)
    local e = store[key]
    if not e then return end
    e.users -= 1
    if e.users <= 0 then
        store[key] = nil
        for _, x in e.thing.own do x:Destroy() end
    end
end
-- Who has the room the engine has for meshes, for a report.
function Body.held(): string
    local by: { [string]: any } = {}
    for key, e in store do
        local kind = string.match(key, "^(.*):[^:]*$") or key
        by[kind] = by[kind] or { 0, 0 }
        by[kind][1] += if e.thing then #e.thing.own else 1
        by[kind][2] = math.max(by[kind][2], e.users)
    end
    local out = {}
    for k, v in by do table.insert(out, `{k} {v[1]} for {v[2]}`) end
    table.sort(out)
    return table.concat(out, ", ")
end
-- Where a joint rests. A twin (tools/mech_cut060.py) sits where its joint sits.
local function home(spec: any, name: string): any
    return spec.joints[name] or spec.joints[spec.twins[name][1]]
end
-- One piece of a model as the engine's own mesh. nil when nobody wants it any more.
local function knit(spec: any, row: any, raw: buffer, scale: number, stop: () -> boolean): any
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
                    local r = home(spec, name)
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
            if stop() then mesh:Destroy() return nil end
        end
    end
    local copied, fixed = pcall(function() return Assets:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true }) end)
    mesh:Destroy()
    if not copied then error(fixed, 0) end
    if not fixed then error(`mesh budget reached at {row.look}, {row.tris} triangles`) end
    return { own = { fixed }, fixed = fixed, names = names, middle = middle }
end
-- data: the model's folder. level: 0..2. Yields; gives up quietly when stop() turns true.
-- The pictures were made for a renderer that takes colour out of the lit parts; the engine does not, so the paint is held back here.
Body.paint = { Gipsy = Color3.new(0.92, 0.66, 0.6), Striker = Color3.new(0.86, 0.85, 0.84), Atlas = Color3.new(0.7, 0.66, 0.72), Hunter = Color3.new(0.6, 0.62, 0.66) } :: { [string]: Color3 }
local function assemble(self: any, data: Instance, scale: number, level: number, stop: () -> boolean, paint: Color3?, small: boolean?): any
    local spec = self.spec
    self.model.Name = spec.name
    local clock, times = os.clock(), {}
    local function mark(what: string)
        times[what] = (times[what] or 0) + os.clock() - clock
        clock = os.clock()
    end
    local raw: buffer? = nil
    local kind = `{data.Name}:{level}:{math.floor(scale * 1e5)}`
    for n, row in spec.lods[level + 1] do
        local cloth = lend(self, `{kind}:{n}`, function()
            raw = raw or read(data:WaitForChild(`lod{level}`))
            return turn(function() return knit(spec, row, raw :: buffer, scale, stop) end, stop)
        end, stop)
        if not cloth then self:Destroy() return nil end
        local names, middle = cloth.names, cloth.middle
        local part = Assets:CreateMeshPartAsync(Content.fromObject(cloth.fixed))
        mark("engine")
        part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = row.look, true, false, false, false
        part.DoubleSided = true -- plates are thin shells: without it bent fingers and the chin show holes
        local look, apart = string.match(row.look, "^([^@~]+)@?(.*)$")
        local glow = spec.glow[look]
        if glow then
            part.Material, part.Color = Enum.Material.Neon, Color3.new(glow[1], glow[2], glow[3])
            if look ~= "Wound" then table.insert(self.lamps, { part = part, color = part.Color, look = look }) end
        end
        if look == "Flesh" or look == "Wound" or look == "Bone" then -- lies inside the closed body until something is torn off
            if look == "Flesh" then part.Material, part.Color = Enum.Material.Slate, Color3.new(0.11, 0.2, 0.2) elseif look == "Bone" then part.Material, part.Color = Enum.Material.Sandstone, Color3.new(0.62, 0.64, 0.54) end
            part.Transparency, part.CastShadow = 1, false
            table.insert(self.raw, part)
        end
        local bones = {}
        for _, name in names do
            local r = home(spec, name)
            local bone = Instance.new("Bone")
            bone.Name, bone.CFrame = name, F(V(r[1], r[2], r[3]) * scale - middle)
            bone.Parent = part
            table.insert(bones, { bone, name, bone.CFrame:Inverse(), if spec.twins and spec.twins[name] then spec.twins[name][1] else name })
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
    -- The engine has one small budget for meshes AND pictures together (measured in Studio: an empty mesh takes the room of three pictures of 1024).
    -- A machine of three or four skins keeps the colours of its large skins sharp and wears the smaller relief, metal and roughness, or the foe finds no room at all.
    local many = 0
    for _ in spec.sheets do many += 1 end
    local area: { [string]: number }, whole = {}, 0
    for _, row in spec.lods[1] do
        local skin = string.match(row.look, "^[^@~]+") :: string
        area[skin] = (area[skin] or 0) + row.tris
        whole += row.tris
    end
    for _, sheet in spec.sheets do
        local cover = lend(self, `{data.Name}:{sheet}:{small}`, function()
            local maps: any, own: { any } = {}, {}
            for kind, slot in { color = "ColorMap", normal = "NormalMap", metal = "MetalnessMap", rough = "RoughnessMap", glow = "EmissiveMask" } do
                local folder = (if small or many > 2 and kind ~= "color" or many > 2 and (area[tostring(sheet)] or 0) < whole / 5 then data:FindFirstChild(`{sheet}_{kind}_s`) else nil) or data:FindFirstChild(`{sheet}_{kind}`)
                if folder then
                    local pixels = read(folder)
                    local size = Vector2.one * math.sqrt(buffer.len(pixels) / 4)
                    local image = Assets:CreateEditableImage({ Size = size })
                    if image then
                        image:WritePixelsBuffer(Vector2.zero, size, pixels)
                        maps[slot] = Content.fromObject(image)
                        table.insert(own, image)
                        task.wait()
                    end
                    if not image or stop() then
                        for _, x in own do x:Destroy() end
                        if not image then error(`picture budget reached at {folder.Name}`) end
                        return nil
                    end
                end
            end
            return { own = own, skin = Assets:CreateSurfaceAppearanceAsync(maps), glow = maps.EmissiveMask ~= nil }
        end, stop)
        if not cover then self:Destroy() return nil end
        local skin = cover.skin:Clone()
        if cover.glow then skin.EmissiveStrength = 1.3 end
        if paint or Body.paint[data.Name] then skin.Color = paint or Body.paint[data.Name] end
        self.skins[tostring(sheet)] = skin
        self.clean = skin.Color
    end
    self.coats = {}
    local shells: { any } = {}
    for _, e in self.parts do
        local look, lit = string.match(e.part.Name, "^([^@~]+)~?(.*)$")
        local skin = self.skins[look :: string]
        if skin then
            local mine = skin:Clone()
            mine.Parent = e.part
            table.insert(self.coats, mine)
            if lit == "Turbine" or lit == "Visor" then
                mine.EmissiveStrength = 0.1
                shells[#shells + 1] = { e, lit }
            end
        end
    end
    for _, s in shells do -- the same mesh once more, a hair larger, made of light
        local from, kind = s[1], s[2]
        local p = from.part:Clone()
        for _, c in p:GetChildren() do
            if c:IsA("SurfaceAppearance") then c:Destroy() end
        end
        p.Name, p.Material, p.Color, p.Transparency, p.CastShadow = "Glow_" .. kind, Enum.Material.Neon, Color3.new(1, 0.6, 0.12), 1, false
        p.Size = from.part.Size * 1.006
        p.Parent = self.model
        local bones = {}
        for _, b in from.bones do
            table.insert(bones, { p:FindFirstChild(b[2]), b[2], b[3], b[4] })
        end
        table.insert(self.parts, { part = p, bones = bones, middle = from.middle })
        self.lit[kind] = self.lit[kind] or {}
        table.insert(self.lit[kind], p)
    end
    mark("pictures")
    local words = {}
    for k, v in times do
        table.insert(words, string.format("%s %.1f", k, v))
    end
    self.times = table.concat(words, ", ")
    return self
end

-- small: the smaller pictures, for the machines of the others.
function Body.build(data: Instance, scale: number, level: number, stop: () -> boolean, paint: Color3?, small: boolean?): any
    local spec = Body.spec(data)
    local self: any = setmetatable({ spec = spec, scale = scale, parts = {}, loose = {}, made = {}, skins = {}, lit = {}, lamps = {}, raw = {}, model = Instance.new("Model"), triangles = 0, bones = 0, level = level }, Body)
    local ok, done = pcall(assemble, self, data, scale, level, stop, paint, small)
    if not ok then -- whatever was lent goes back, or the next try has even less room
        self:Destroy()
        error(done, 0)
    end
    return done
end

-- Lays a pose on every mesh. at: where the body stands, so that the engine culls by the right box.
function Body:show(pose: any, at: Vector3)
    for _, e in self.parts do
        local home = F(at + e.middle)
        e.part.CFrame = home
        local back = home:Inverse()
        for _, b in e.bones do
            local cf = pose[b[2]] or pose[b[4]]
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
-- k: 0 metal .. 1 not there. The bay looks through the armour.
function Body:ghost(k: number)
    if self.clear ~= k then
        self.clear = k
        for _, e in self.parts do
            e.part.LocalTransparencyModifier = k
        end
    end
end
function Body:wound(open: boolean)
    if self.open ~= open then
        self.open = open
        for _, p in self.raw do p.Transparency = if open then 0 else 1 end
    end
end
function Body:weapon(out: number)
    for _, p in self.loose do
        p.Transparency = if out > 0.02 then 0 else 1
    end
end
-- 0 is dark, 1 is running. Reactor and visor are meshes of their own; the depth of the fan stays because only its own light grows.
function Body:light(reactor: number, visor: number, lamps: number, blue: number?)
    -- Never the emission of the picture itself: changing it costs the engine 120 ms a time (measured). A shell of light over the same mesh costs nothing.
    if self.lit.Turbine then
        local a, b = math.clamp(reactor / 0.55, 0, 1), math.clamp((reactor - 0.55) / 0.65, 0, 1) -- as MechMaintenance.heatColor
        local heat = Color3.new(0.55 + 0.45 * a, 0.05 + 0.33 * a + 0.5 * b, 0.01 + 0.07 * a + 0.45 * b)
        if blue and blue > 0 then heat = heat:Lerp(Color3.new(0.32, 0.78, 1), blue) end -- a reactor that has just locked burns blue for a moment
        for _, p in self.lit.Turbine do
            p.Color, p.Transparency = heat, 1 - math.clamp(reactor ^ 1.4 * 0.62, 0, 0.85)
        end
    end
    for _, p in self.lit.Visor or {} do
        p.Transparency = 1 - math.clamp(visor * 0.42, 0, 0.6)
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
-- What the place left on the paint. dirt: { Dust, Water, Soot, Acid, Blood } 0..1, or nil for a washed machine; keep: how much of it is still there.
function Body:soil(dirt: { [string]: number }?, keep: number)
    local d = dirt or {}
    local wet, dust, soot = (d.Water or 0) * keep, (d.Dust or 0) * keep, (d.Soot or 0) * keep
    local c = self.clean or Color3.new(1, 1, 1)
    c = c:Lerp(Color3.new(0.66, 0.56, 0.44), dust * 0.42):Lerp(Color3.new(0.2, 0.18, 0.17), soot * 0.55)
    c = c:Lerp(Color3.new(0.5, 0.62, 0.3), (d.Acid or 0) * keep * 0.3):Lerp(Color3.new(0.26, 0.5, 0.62), (d.Blood or 0) * keep * 0.3)
    c = Color3.new(c.R * (1 - 0.3 * wet), c.G * (1 - 0.24 * wet), c.B * (1 - 0.18 * wet)) -- wet paint is darker and a little colder
    local was = self.soiled
    if was and math.abs(was.R - c.R) + math.abs(was.G - c.G) + math.abs(was.B - c.B) < 0.02 then return end
    self.soiled = c
    for _, coat in self.coats do coat.Color = c end
end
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
    for _, key in self.made do giveBack(key) end
    table.clear(self.made)
    table.clear(self.parts)
end
return Body
