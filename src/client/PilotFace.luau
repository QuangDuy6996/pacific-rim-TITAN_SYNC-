--!strict
-- The face behind a pilot's visor and the clear glass before it. Mesh, bones and picture come from tools/face070.py; what the face does comes from PilotMoves (moves.face).
-- The mesh is made once and lent out; every pilot has a picture of their own, mixed from four masks, so no two have the same skin, hair and eyes.
local Assets, Codec = game:GetService("AssetService") :: any, game:GetService("EncodingService") :: any
local turn, Knit = require(script.Parent.MeshTurn) :: any, require(script.Parent.MeshKnit) :: any
local Data = require(script.Parent.PilotFaceMesh) :: any
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local P = {}
P.__index = P
-- skin, what is red in it, hair, eyes, how much of a beard
P.looks = {
    { V(0.80, 0.58, 0.46), V(0.62, 0.26, 0.22), V(0.10, 0.07, 0.055), V(0.30, 0.42, 0.50), 0 },
    { V(0.62, 0.42, 0.30), V(0.52, 0.20, 0.17), V(0.03, 0.024, 0.024), V(0.24, 0.14, 0.07), 0.9 },
    { V(0.84, 0.64, 0.53), V(0.68, 0.30, 0.27), V(0.34, 0.15, 0.06), V(0.24, 0.40, 0.26), 0 },
    { V(0.42, 0.27, 0.19), V(0.40, 0.15, 0.13), V(0.02, 0.018, 0.018), V(0.16, 0.09, 0.05), 0.7 },
} :: { any }
-- What shines before the pilot, as they stand: the window, the amber board, the cold one. Each leaves a mark on the glass where a mirror would show it to the lens.
local GLINT = { { V(0.25, 0.45, -1).Unit, V(0.026, 0.004, 0.0012), Color3.fromRGB(205, 226, 255) }, { V(-0.6, -0.12, -1).Unit, V(0.013, 0.006, 0.0012), Color3.fromRGB(255, 178, 92) }, { V(0.35, -0.42, -1).Unit, V(0.016, 0.005, 0.0012), Color3.fromRGB(110, 214, 240) } }
local GLASS = V(0.1065, 0.1085, 0.1285) -- half axes of the visor
-- to: from the glass to the lens, light: from the glass to the light, both in the frame of the head. Where the glass throws one into the other, or nil if that is not on the window.
function P.glint(to: Vector3, light: Vector3): (Vector3?, Vector3?)
    local half = to + light
    if half.Magnitude < 1e-3 then return nil end
    local n = half.Unit
    if n.Z > -0.45 or math.abs(n.X) > 0.72 or math.abs(n.Y) > 0.5 then return nil end -- the helmet covers the rest
    local g = GLASS * n
    return GLASS * g / g.Magnitude, n
end
local SHUT, WIDE = 0.76, 0.17 -- how far a lid and the jaw turn, in radians
local R = Data.rest

function P.mix(raw: buffer, look: any): buffer
    local size = Data.size
    local out = buffer.create(size * size * 4)
    local skin, blood, hair, iris, beard = look[1], look[2], look[3], look[4], look[5]
    local cloth, white = V(0.55, 0.60, 0.70), V(1, 0.97, 0.94)
    for i = 0, size * size - 1 do
        local at = i * 4
        local l, r, h, s = buffer.readu8(raw, at) / 255, buffer.readu8(raw, at + 1) / 255, buffer.readu8(raw, at + 2) / 255, buffer.readu8(raw, at + 3) / 255
        local c
        if i % size < size * 0.75 or h > 0.5 then
            c = skin * (l / 0.74) ^ 1.15
            c = c * (1 - r) + blood * (l / 0.74 * r)
            local k = s * beard * 0.55
            c = c * (1 - k) + hair * k
            c = c * (1 - h) + hair * h
        elseif i // size < size / 4 then
            c = if s > 0.75 then iris * (l * 1.7) else white * (l * (1 - r)) + V(0.8, 0.35, 0.3) * (r * l)
        else
            c = cloth * l
        end
        buffer.writeu8(out, at, math.clamp(math.round(c.X * 255), 0, 255))
        buffer.writeu8(out, at + 1, math.clamp(math.round(c.Y * 255), 0, 255))
        buffer.writeu8(out, at + 2, math.clamp(math.round(c.Z * 255), 0, 255))
        buffer.writeu8(out, at + 3, 255)
    end
    return out
end

local store: { [number]: any } = {} -- by scale: { users, face, glass }
local function lend(unit: number, stop: () -> boolean): any
    local e = store[unit]
    if e then
        e.users += 1
        return e
    end
    local face = turn(function() return Knit(Data.Face, Data.order, R, unit, 0.5, true) end, stop)
    if not face then return nil end
    local ok, glass = pcall(turn, function() return Knit(Data.Glass, { "Head" }, R, unit, 0.5, true) end, stop)
    if not ok or not glass then
        face.part:Destroy()
        face.keep:Destroy()
        if ok then return nil end
        error(glass, 0)
    end
    if store[unit] then -- somebody else made it meanwhile
        for _, x in { face, glass } do x.part:Destroy() x.keep:Destroy() end
    else
        store[unit] = { users = 0, face = face, glass = glass }
    end
    store[unit].users += 1
    return store[unit]
end
local function giveBack(unit: number)
    local e = store[unit]
    if not e then return end
    e.users -= 1
    if e.users > 0 then return end
    store[unit] = nil
    for _, x in { e.face, e.glass } do x.part:Destroy() x.keep:Destroy() end
end

-- look: 1..#looks. Dark glass stands there at once; the face comes a moment later, and if the engine has no room for it the glass stays dark.
function P.new(where: Instance, unit: number, look: number): any
    local ball = Instance.new("Part")
    ball.Name, ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = "DarkVisor", true, false, false, false, false
    ball.Size, ball.Color, ball.Material, ball.Reflectance = V(0.204, 0.208, 0.246) * unit, Color3.fromRGB(8, 9, 12), Enum.Material.Glass, 0.1
    local round = Instance.new("SpecialMesh")
    round.MeshType, round.Parent = Enum.MeshType.Sphere, ball
    ball.Parent = where
    local self: any = setmetatable({ unit = unit, ball = ball, gone = false, ready = false }, P)
    task.spawn(function()
        local ok, why = pcall(function()
            local e = lend(unit, function() return self.gone end)
            if not e then return end
            self.lent = true
            local size = Vector2.one * Data.size
            local image = Assets:CreateEditableImage({ Size = size })
            if not image then error("no room for a picture") end
            self.image = image
            image:WritePixelsBuffer(Vector2.zero, size, P.mix(Codec:DecompressBuffer(Codec:Base64Decode(buffer.fromstring(Data.Picture)), Enum.CompressionAlgorithm.Zstd), P.looks[(look - 1) % #P.looks + 1]))
            local face, glass = e.face.part:Clone(), e.glass.part:Clone()
            face.Name, face.TextureContent = "Face", (Content :: any).fromObject(image)
            glass.Name, glass.Material, glass.Color, glass.Transparency, glass.Reflectance, glass.DoubleSided = "Visor", Enum.Material.Glass, Color3.fromRGB(70, 88, 104), 0.72, 0.12, false
            self.face, self.glass, self.middle, self.front, self.bones = face, glass, e.face.middle, e.glass.middle, {}
            for _, n in Data.order do self.bones[n] = face:FindFirstChild(n) end
            self.marks = {}
            for i, g in GLINT do
                local p = Instance.new("Part")
                p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Glint", true, false, false, false, false
                p.Size, p.Color, p.Material, p.Transparency = g[2] * unit, g[3], Enum.Material.Neon, 1
                self.marks[i] = p
            end
            if self.gone then return end
            face.Parent, glass.Parent = where, where
            for _, p in self.marks do p.Parent = where end
            ball.Parent = nil
            self.ready = true
        end)
        if self.gone then self:drop() elseif not ok then warn(`TITAN pilot face: {why}`) end
    end)
    return self
end
-- head: the joint of the head in the world, no turn at rest. f: PilotMoves.face. stands: the pilot in the room, for what the glass mirrors
local HOME = V(0, 1.615, 0.008) - Data.head -- the joint, seen from the middle of the helmet
function P:show(head: CFrame, f: any, stands: CFrame)
    local at = head * F(-HOME * self.unit)
    if not self.ready then
        self.ball.CFrame = at * F(Data.visor * self.unit)
        return
    end
    self.face.CFrame, self.glass.CFrame = at * F(self.middle), at * F(self.front)
    local b = self.bones
    b.Jaw.Transform = A(-WIDE * f.jaw, 0, 0)
    for _, n in { "L", "R" } do
        b["Lid" .. n].Transform = A(-SHUT * f.lid, 0, 0)
        b["Eye" .. n].Transform = A(f.pitch, f.yaw, 0)
        b["Brow" .. n].Transform = F(0, 0.0034 * f.brow * self.unit, 0)
    end
    local middle = at * F(Data.visor * self.unit)
    local to = middle:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Unit
    for i, g in GLINT do
        local spot, n = P.glint(to, middle:VectorToObjectSpace(stands:VectorToWorldSpace(g[1])))
        local p = self.marks[i]
        p.Transparency = if spot then 0.35 else 1
        if spot then p.CFrame = middle * CFrame.lookAt(spot * self.unit, (spot + n :: Vector3) * self.unit) end
    end
end
function P:drop()
    if self.face then self.face:Destroy() end
    if self.glass then self.glass:Destroy() end
    for _, p in self.marks or {} do p:Destroy() end
    if self.image then self.image:Destroy() end
    self.face, self.glass, self.image, self.marks, self.ready = nil, nil, nil, nil, false
    if self.lent then
        self.lent = false
        giveBack(self.unit)
    end
end
function P:Destroy()
    self.gone = true
    self.ball:Destroy()
    self:drop()
end
return P
