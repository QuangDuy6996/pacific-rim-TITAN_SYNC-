--!strict
-- One person in a drive suit. The model of tools/pilot_field060.py where the place holds it (ReplicatedStorage.MechData.Pilot), else a figure of plain parts on the same joints.
-- Poses come from PilotMoves, in metres; unit is how many studs a metre has here.
local Rep = game:GetService("ReplicatedStorage")
local Body = require(script.Parent.MechBody) :: any
local Moves = require(script.Parent.PilotMoves) :: any
local Face = require(script.Parent.PilotFace) :: any
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local R = Moves.rest
local P = {}
P.__index = P
-- The colour under the scratches, one for each machine's crew.
P.paint = { Slate = C3(94, 108, 126), Bone = C3(196, 190, 176), Rust = C3(150, 62, 40), Olive = C3(92, 100, 66) } :: { [string]: Color3 }
P.crew = { Gipsy = "Slate", Striker = "Bone", Atlas = "Rust", Hunter = "Olive" } :: { [string]: string }

P.faces = { Gipsy = 0, Striker = 2, Atlas = 1, Hunter = 3 } :: { [string]: number } -- PilotFace.looks: the left pilot has the next one, the right one the one after

local function data(): Instance?
    local all = Rep:FindFirstChild("MechData")
    return if all then all:FindFirstChild("Pilot") else nil
end
P.data = data

-- The engine's room for meshes is short once a foe is there, so the small pilot of the cockpit view is made early and stays.
-- Studio copies only: with imported parts there is nothing to keep.
P.fight = { unit = 1, level = 1, small = true } :: any
local kept: any = nil
function P.keep()
    if kept or not data() then return end
    kept = P.new(Instance.new("Folder"), P.fight)
end
-- In the bay there is no foe, and the pilots who are joined there in close-up need the room.
function P.let()
    if kept then
        kept:Destroy()
        kept = nil
    end
end

local LIMBS = { { "Arm", "Fore", 0.115 }, { "Fore", "Hand", 0.092 }, { "Leg", "Shin", 0.16 }, { "Shin", "Foot", 0.125 } }
-- where: a folder; opt: { unit, paint, level, small, shadow, look }
function P.new(where: Instance, opt: any): any
    local self: any = setmetatable({ unit = opt.unit, bits = {}, joints = {}, ready = false, gone = false, folder = where, moves = Moves.new() }, P)
    local from = data()
    if not from then
        self:plain(opt)
        return self
    end
    task.spawn(function()
        local ok, body
        local level, small = opt.level or 0, opt.small
        while level <= 2 do
            ok, body = pcall(Body.build, from, opt.unit, level, function() return self.gone end, nil, small)
            if ok or self.gone then break end
            warn(`TITAN pilot level {level}: {body}`)
            if not small and string.find(tostring(body), "picture") then small = true else level += 1 end
        end
        if self.gone then
            if ok and body then body:Destroy() end
        elseif ok and body then
            for _, e in body.parts do
                e.part.Color, e.part.CastShadow = opt.paint or P.paint.Slate, opt.shadow == true
            end
            body.model.Parent = where
            self.body, self.ready = body, true
            if level == 0 and body.spec and body.spec.open then self.face = Face.new(where, opt.unit, opt.look or 1) end -- this helmet has no glass of its own: tools/pilot_visor070.py
        else
            self:plain(opt)
        end
    end)
    return self
end
function P:plain(opt: any)
    local u = self.unit
    local paint = opt.paint or P.paint.Slate
    local cloth, dark = C3(38, 41, 48), C3(22, 24, 28)
    local function bit(joint: string, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?)
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Size, p.Color, p.Material = size * u, color, mat
        if shape then p.Shape = shape end
        p.Parent = self.folder
        table.insert(self.bits, { p = p, j = joint, off = F(off.Position * u) * off.Rotation })
    end
    local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder
    local function at(j: string, x: number, y: number, z: number): CFrame
        return F(V(x, y, z) - R[j])
    end
    bit("Hip", V(0.34, 0.2, 0.22), at("Hip", 0, 0.95, 0), cloth, M.Fabric)
    bit("Spine", V(0.3, 0.2, 0.2), at("Spine", 0, 1.14, 0), cloth, M.Fabric)
    bit("Chest", V(0.4, 0.3, 0.25), at("Chest", 0, 1.33, 0), cloth, M.Fabric)
    bit("Chest", V(0.35, 0.2, 0.08), at("Chest", 0, 1.36, -0.13) * A(0.12, 0, 0), paint, M.SmoothPlastic)
    bit("Chest", V(0.06, 0.06, 0.03), at("Chest", 0, 1.3, -0.175), C3(120, 215, 255), M.Neon)
    bit("Chest", V(0.28, 0.4, 0.1), at("Chest", 0, 1.32, 0.16), dark, M.Metal)
    bit("Head", V(0.29, 0.29, 0.29), at("Head", 0, 1.72, 0), paint, M.SmoothPlastic, BALL)
    bit("Head", V(0.25, 0.22, 0.25), at("Head", 0, 1.71, -0.045), C3(8, 9, 12), M.Glass, BALL)
    bit("Neck", V(0.12, 0.16, 0.16), at("Neck", 0, 1.56, 0.01) * A(0, 0, math.pi / 2), cloth, M.Rubber, TUBE)
    for _, n in { "L", "R" } do
        for _, l in LIMBS do
            local a, b = R[l[1] .. n], R[l[2] .. n]
            local len = (b - a).Magnitude
            bit(l[1] .. n, V(len, l[3], l[3]), CFrame.lookAt((b - a) / 2, b - a) * A(0, math.pi / 2, 0), cloth, M.Fabric, TUBE)
            bit(l[1] .. n, V(l[3] * 1.12, l[3] * 0.7, len * 0.62), CFrame.lookAt((b - a) / 2, b - a) * F(0, l[3] * 0.24, 0), paint, M.SmoothPlastic)
        end
        bit("Arm" .. n, V(0.19, 0.19, 0.19), F(), paint, M.SmoothPlastic, BALL)
        bit("Hand" .. n, V(0.08, 0.1, 0.09), F((R["Middle1" .. n] - R["Hand" .. n]) * 0.6), dark, M.Rubber)
        bit("Foot" .. n, V(0.11, 0.1, 0.27), F(0, -0.05, -0.06), dark, M.Rubber)
    end
    self.ready = true
end
-- at: where the soles stand, in the world.
function P:show(at: CFrame, pose: { [string]: CFrame })
    local u, joints = self.unit, self.joints
    for j, cf in pose do
        joints[j] = at * (F(cf.Position * u) * cf.Rotation)
    end
    if self.body then
        self.body:show(joints, joints.Chest.Position)
        if self.face then self.face:show(joints.Head, self.moves.face, at) end
    elseif #self.bits > 0 then
        local parts, frames = table.create(#self.bits), table.create(#self.bits)
        for i, b in self.bits do
            parts[i], frames[i] = b.p, joints[b.j] * b.off
        end
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
end
function P:Destroy()
    self.gone = true
    if self.body then self.body:Destroy() self.body = nil end
    if self.face then self.face:Destroy() self.face = nil end
    for _, b in self.bits do b.p:Destroy() end
    table.clear(self.bits)
end
return P
