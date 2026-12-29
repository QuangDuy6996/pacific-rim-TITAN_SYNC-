--!strict
-- One person of the hangar: a mesh with fifteen bones, made on this client from WorkerMesh (own work, see tools/worker060.py) and copied for everybody of the same trade.
-- Where the engine has no room for it, the same bones move a figure of parts.
local Data = require(script.Parent.WorkerMesh) :: any
local turn = require(script.Parent.MeshTurn) :: any
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local M = Enum.Material
local B = {}
B.__index = B
B.scale = 0.56 -- studs for a metre; the machine is 27 studs tall
B.order = Data.order
B.rest = Data.rest
-- what each trade wears: shape, then colours of suit, vest, band, helmet, gloves, the extra piece; how tall
local BAND = C3(226, 230, 214)
B.trades = {
    Lead = { "Crew", C3(52, 60, 74), C3(206, 96, 22), BAND, C3(232, 234, 236), C3(40, 36, 32), C3(190, 60, 40), 1.03 },
    Welder = { "Welder", C3(46, 58, 82), C3(96, 64, 38), BAND, C3(28, 30, 33), C3(108, 72, 40), C3(40, 40, 42), 1.0 },
    Hydraulic = { "Crew", C3(66, 62, 54), C3(208, 88, 24), BAND, C3(222, 172, 32), C3(38, 36, 34), C3(190, 50, 36), 0.99 },
    Reactor = { "Suit", C3(214, 218, 218), C3(214, 218, 218), C3(224, 104, 28), C3(222, 226, 226), C3(48, 84, 92), C3(212, 150, 26), 1.0 },
    Electric = { "Crew", C3(38, 46, 62), C3(206, 188, 40), BAND, C3(44, 96, 176), C3(150, 70, 34), C3(34, 36, 40), 0.96 },
    Crane = { "Crew", C3(58, 62, 66), C3(188, 196, 44), BAND, C3(222, 172, 32), C3(40, 38, 34), C3(44, 46, 50), 1.02 },
    Safety = { "Crew", C3(44, 48, 56), C3(188, 198, 44), BAND, C3(190, 42, 34), C3(52, 48, 44), C3(236, 236, 232), 1.04 },
    Loader = { "Crew", C3(74, 78, 84), C3(196, 86, 28), BAND, C3(214, 120, 30), C3(60, 48, 36), C3(40, 42, 46), 1.01 },
    Weapons = { "Crew", C3(60, 48, 44), C3(96, 100, 104), C3(214, 60, 40), C3(120, 34, 28), C3(36, 34, 34), C3(210, 170, 40), 0.98 },
    Rescue = { "Crew", C3(150, 34, 30), C3(222, 226, 224), C3(206, 44, 36), C3(236, 238, 238), C3(48, 100, 150), C3(206, 44, 36), 1.0 },
} :: { [string]: any }
local SKIN = { C3(196, 150, 122), C3(164, 116, 88), C3(118, 82, 62), C3(210, 168, 140) }

local names = {} :: { string }
for name in B.trades do table.insert(names, name) end
table.sort(names)
-- The engine lends little room for meshes made here, and the machine and its pilots need it more: three shapes with two levels for everybody, the trades differ
-- by a strip of colours (one small picture each) and by their height, which is set on the copy.
local store: { [string]: any } = {} -- look and level -> { part, middle }
local function knit(look: string, level: number)
    local Assets = game:GetService("AssetService") :: any
    local raw = game:GetService("EncodingService"):Base64Decode(buffer.fromstring(Data[look .. level]))
    local scale = B.scale
    local verts, normals, tris = buffer.readu16(raw, 0), buffer.readu16(raw, 2), buffer.readu16(raw, 4)
    local mesh = Assets:CreateEditableMesh()
    if not mesh then error("no room for a mesh") end
    local points, at = table.create(verts), 6
    local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
    for i = 1, verts do
        local p = V(buffer.readi16(raw, at), buffer.readi16(raw, at + 2), buffer.readi16(raw, at + 4)) * (scale * 2 / 16384)
        points[i], at = p, at + 6
        low, high = low:Min(p), high:Max(p)
    end
    local middle = (low + high) / 2
    local bones, vs = {}, table.create(verts)
    for i, name in B.order do bones[i] = mesh:AddBone({ Name = name, Virtual = false, CFrame = F(B.rest[name] * scale - middle) }) end
    for i = 1, verts do
        local v = mesh:AddVertex(points[i] - middle)
        local a, b, share = buffer.readu8(raw, at), buffer.readu8(raw, at + 1), buffer.readu8(raw, at + 2) / 255
        at += 3
        vs[i] = v
        if share > 0.99 then
            mesh:SetVertexBones(v, { bones[a + 1] })
            mesh:SetVertexBoneWeights(v, { 1 })
        else
            mesh:SetVertexBones(v, { bones[a + 1], bones[b + 1] })
            mesh:SetVertexBoneWeights(v, { share, 1 - share })
        end
    end
    local ns = table.create(normals)
    for i = 1, normals do
        ns[i] = mesh:AddNormal(V(buffer.readi8(raw, at), buffer.readi8(raw, at + 1), buffer.readi8(raw, at + 2)).Unit)
        at += 3
    end
    local colours = {}
    for i = 1, 11 do colours[i] = mesh:AddUV(Vector2.new((i - 0.5) / 16, 0.5)) end
    for i = 0, tris - 1 do
        local function pick(from: { number }, base: number): (number, number, number)
            return from[buffer.readu16(raw, base) + 1], from[buffer.readu16(raw, base + 2) + 1], from[buffer.readu16(raw, base + 4) + 1]
        end
        local face = mesh:AddTriangle(pick(vs, at + i * 6))
        mesh:SetFaceNormals(face, { pick(ns, at + tris * 6 + i * 6) })
        local c = colours[buffer.readu8(raw, at + tris * 12 + i) + 1]
        mesh:SetFaceUVs(face, { c, c, c })
    end
    local fixed = Assets:CreateEditableMeshAsync((Content :: any).fromObject(mesh), { FixedSize = true })
    mesh:Destroy()
    local part = Assets:CreateMeshPartAsync((Content :: any).fromObject(fixed)) :: MeshPart
    part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = look, true, false, false, false, level == 0
    part.Material, part.Color, part.DoubleSided = M.SmoothPlastic, Color3.new(1, 1, 1), true
    for _, name in B.order do
        local bone = Instance.new("Bone")
        bone.Name, bone.CFrame, bone.Parent = name, F(B.rest[name] * scale - middle), part
    end
    store[look .. level] = { part = part, middle = middle, keep = fixed }
end
local strips: { [string]: any } = {}
local function strip(trade: string)
    local Assets = game:GetService("AssetService") :: any
    local look = B.trades[trade]
    local skin = SKIN[(table.find(names, trade) :: number) % #SKIN + 1]
    local pixels = buffer.create(16 * 4 * 4)
    for i, c in { look[2], look[3], look[4], look[5], skin, look[6], C3(38, 33, 29), C3(74, 50, 30), C3(16, 20, 26), C3(38, 30, 24), look[7] } do
        for y = 0, 3 do
            for x = (i - 1), if i == 11 then 15 else i - 1 do
                local at = (y * 16 + x) * 4
                buffer.writeu8(pixels, at, math.round(c.R * 255))
                buffer.writeu8(pixels, at + 1, math.round(c.G * 255))
                buffer.writeu8(pixels, at + 2, math.round(c.B * 255))
                buffer.writeu8(pixels, at + 3, 255)
            end
        end
    end
    local image = Assets:CreateEditableImage({ Size = Vector2.new(16, 4) })
    if not image then error("no room for a picture") end
    image:WritePixelsBuffer(Vector2.zero, Vector2.new(16, 4), pixels)
    strips[trade] = image
end
-- Makes the meshes of these trades, one after the other, a few milliseconds each. ready turns true at the end; what did not fit stays a figure of parts.
B.finest = 1 -- 0 would make the detailed shapes too; at the size they are seen the plain ones do
B.ready, B.failed = false, nil :: string?
local begun, age = false, 0
function B.prepare(list: { string })
    if begun then return end
    begun = true
    if not pcall(function() return (game:GetService("AssetService") :: any).CreateEditableMesh end) then -- a test without an engine: figures of parts
        B.ready, B.failed = true, "no engine"
        return
    end
    local mine = age
    task.spawn(function()
        local clock = os.clock()
        local looks, seen = {}, {}
        for _, trade in list do
            local look = B.trades[trade][1]
            if not seen[look] then
                seen[look] = true
                table.insert(looks, look)
            end
        end
        for try = 1, 6 do -- somebody else may have the room just now, a foe that is being taken down for example
            local why = nil
            local function made(ok: boolean, what: any)
                if not ok then why = tostring(what) end
            end
            for level = 1, B.finest, -1 do -- those far away first: they are the most
                for _, look in looks do
                    if why == nil and age == mine and not store[look .. level] then
                        made(pcall(turn, function() return knit(look, level) end))
                        task.wait()
                    end
                end
            end
            for _, trade in list do
                if why == nil and age == mine and not strips[trade] then made(pcall(strip, trade)) end
            end
            if age ~= mine then return end
            B.ready, B.failed = true, why
            if not why then break end
            if try == 1 then warn(`TITAN hangar crew: {why}`) end
            task.wait(3)
            if age ~= mine then return end
        end
        if not B.failed then print(string.format("TITAN hangar crew: %d trades, %d shapes in %.1f s", #list, #looks * (2 - B.finest), os.clock() - clock)) end
    end)
end
-- The bay is closed: a foe and the pilots need the room. Every body has to :forget() first.
function B.release()
    age += 1
    begun, B.ready = false, false
    for _, e in store do
        e.part:Destroy()
        e.keep:Destroy()
    end
    for _, image in strips do image:Destroy() end
    table.clear(store)
    table.clear(strips)
end

-- A figure of parts with the same bones: name, size, middle seen from its bone at rest, colour number of the trade
local BITS = {
    { "Hip", V(0.33, 0.24, 0.24), V(0, -0.02, 0), 2 }, { "Chest", V(0.42, 0.44, 0.27), V(0, 0.16, 0), 3 }, { "Head", V(0.19, 0.25, 0.22), V(0, 0.14, -0.01), 0 }, { "Head", V(0.3, 0.16, 0.34), V(0, 0.27, 0), 5 },
}
local LIMBS = { { "Arm", "Fore", 0.12, 2 }, { "Fore", "Hand", 0.11, 2 }, { "Leg", "Shin", 0.17, 2 }, { "Shin", "Foot", 0.15, 2 } }
local function figure(trade: string, parent: Instance): any
    local look = B.trades[trade]
    local bits = {}
    local function bit(bone: string, size: Vector3, off: CFrame, color: Color3)
        local p = Instance.new("Part")
        p.Size, p.Color, p.Material, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame, p.Parent = size * B.scale, color, M.SmoothPlastic, true, false, false, false, false, F(0, -500, 0), parent
        table.insert(bits, { p, bone, off })
    end
    for _, b in BITS do bit(b[1] :: any, b[2] :: any, F((b[3] :: any) * B.scale), if b[4] == 0 then SKIN[1] else look[b[4] :: any]) end
    for _, l in LIMBS :: { any } do
        for _, s in { "L", "R" } do
            local d = B.rest[l[2] .. s] - B.rest[l[1] .. s]
            bit(l[1] .. s, V(l[3], l[3], d.Magnitude + 0.04), CFrame.lookAt(d * 0.5 * B.scale, d * B.scale + V(0, 0, 1e-4)), look[l[4]])
        end
    end
    return bits
end

function B.new(trade: string, parent: Instance): any
    return setmetatable({ trade = trade, parent = parent, scale = B.scale * B.trades[trade][8], shown = nil, made = {} }, B)
end
-- near: 0 close to the lens, 1 far. Returns false as long as nothing can be shown.
function B:level(near: number): boolean
    local look = B.trades[self.trade][1]
    local from = strips[self.trade] and (store[look .. near] or store[look .. 1] or store[look .. 0])
    if not from then
        if not B.ready then return false end
        if not self.bits then self.bits = figure(self.trade, self.parent) end
        return true
    end
    local mine = self.made[from]
    if not mine then
        local part = from.part:Clone()
        part.TextureContent = (Content :: any).fromObject(strips[self.trade])
        local bones = {}
        for _, name in B.order do
            local r = B.rest[name] * B.scale
            table.insert(bones, { part:FindFirstChild(name), name, F(-r) })
        end
        mine = { part = part, bones = bones, middle = from.middle }
        self.made[from] = mine
    end
    if self.bits then -- the real one has come
        for _, b in self.bits do b[1]:Destroy() end
        self.bits = nil
    end
    if self.shown ~= mine then
        if self.shown then self.shown.part.Parent = nil end
        self.shown = mine
        mine.part.Parent = self.parent
    end
    return true
end
function B:hide()
    if self.shown then
        self.shown.part.Parent = nil
        self.shown = nil
    end
    for _, b in self.bits or {} do b[1].CFrame = F(0, -500, 0) end
end
function B:forget()
    self:hide()
    for _, mine in self.made do mine.part:Destroy() end
    table.clear(self.made)
end
-- base: where the feet stand, in the world. pose: joint -> CFrame seen from there, in studs, no turn at rest. parts, frames: for the caller's BulkMoveTo.
function B:show(base: CFrame, pose: { [string]: CFrame }, parts: { BasePart }, frames: { CFrame })
    local e = self.shown
    if e then
        table.insert(parts, e.part)
        table.insert(frames, base * F(e.middle))
        for _, b in e.bones do b[1].Transform = b[3] * pose[b[2]] end
    elseif self.bits then
        for _, b in self.bits do
            table.insert(parts, b[1])
            table.insert(frames, base * pose[b[2]] * b[3])
        end
    end
end
return B
