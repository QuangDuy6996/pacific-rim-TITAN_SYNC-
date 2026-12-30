--!strict
-- What blows leave on a creature: cracked plates first, then wounds where the blow met the hide. A wound rides on the joint it belongs to.
-- The skin points (spec.skin: joint, point, outward normal, flat radius) come from tools/mech_cut060.py. One pool, nothing is made during a fight.
-- Fluid is stylised, cyan and green. The attribute "Fluid" of the local player sets how much of it is shown: 1 all, 0 none.
local W = {}
W.__index = W
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local FAR = F(0, -300, 0)
local SMOKE, SPARK = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local GLOW, DARK = C3(64, 236, 220), C3(14, 26, 28)
local KIND = { Fist = "Crush", Grip = "Crush", Blade = "Cut", Gun = "Burn", Rail = "Burn", Wall = "Crush" } :: { [string]: string }

local function piece(up: Instance, color: Color3, mat: Enum.Material, ball: boolean?): BasePart
    local p = Instance.new("Part")
    if ball then p.Shape = Enum.PartType.Ball end
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Color, p.Material, p.Size, p.CFrame, p.Parent = color, mat, V(0.2, 0.2, 0.2), FAR, up
    return p
end
local function spray(up: Instance, rate: number): ParticleEmitter
    local e = Instance.new("ParticleEmitter")
    e.Texture, e.LightEmission, e.Enabled, e.Rate, e.Drag = SMOKE, 0.55, false, rate, 0.4
    e.Color = ColorSequence.new(C3(110, 255, 226), C3(18, 116, 96))
    e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.62), NumberSequenceKeypoint.new(1, 0.2) })
    e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })
    e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration, e.EmissionDirection = NumberRange.new(0.5, 0.95), NumberRange.new(9, 17), Vector2.new(16, 16), V(0, -46, 0), Enum.NormalId.Front
    e.Parent = up
    return e
end

function W.new(parent: Instance, loco: any, many: number): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "KaijuWounds", parent
    local self: any = setmetatable({ folder = folder, loco = loco, pool = {}, at = 0, skin = {}, taken = {}, stumps = {}, clock = 0, less = false }, W)
    for i, r in loco.spec.skin or {} do
        if loco.rest[r[1]] then
            local at, out = V(r[2], r[3], r[4]) * loco.scale - loco.rest[r[1]], V(r[5], r[6], r[7]).Unit
            self.skin[i] = { joint = r[1], off = CFrame.lookAt(at, at + out, if math.abs(out.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0)), free = r[8] * loco.scale }
        end
    end
    for i = 1, many do
        local set: any = { bits = {}, on = false }
        for k = 1, 7 do set.bits[k] = { p = piece(folder, DARK, Enum.Material.Slate), off = F() } end
        set.jet = spray(set.bits[1].p, 26)
        local hot = Instance.new("ParticleEmitter")
        hot.Texture, hot.Color, hot.LightEmission, hot.Enabled, hot.Rate = SMOKE, ColorSequence.new(C3(70, 74, 76), C3(24, 26, 28)), 0, false, 7
        hot.Size, hot.Transparency = NumberSequence.new(0.8, 2.6), NumberSequence.new(0.55, 1)
        hot.Lifetime, hot.Speed, hot.Acceleration, hot.EmissionDirection, hot.Parent = NumberRange.new(0.9, 1.6), NumberRange.new(1, 3), V(0, 5, 0), Enum.NormalId.Front, set.bits[1].p
        set.smoke = hot
        self.pool[i] = set
    end
    for i = 1, 3 do -- torn limbs
        local p = piece(folder, DARK, Enum.Material.Slate)
        p.Transparency = 1
        self.stumps[i] = { p = p, jet = spray(p, 0), t = 99, name = "" }
    end
    local chips = Instance.new("ParticleEmitter") -- broken plates
    local holder = piece(folder, DARK, Enum.Material.Slate)
    holder.Transparency = 1
    chips.Texture, chips.Color, chips.Enabled, chips.Rate = SPARK, ColorSequence.new(C3(150, 160, 146), C3(60, 70, 66)), false, 0
    chips.Size, chips.Transparency = NumberSequence.new(0.9, 0.35), NumberSequence.new(0, 0.6)
    chips.Lifetime, chips.Speed, chips.SpreadAngle, chips.Acceleration, chips.EmissionDirection, chips.Parent = NumberRange.new(0.6, 1.1), NumberRange.new(16, 34), Vector2.new(55, 55), V(0, -70, 0), Enum.NormalId.Front, holder
    self.chips, self.chip = holder, chips
    local sore = piece(folder, DARK, Enum.Material.Slate) -- the part that gives way after a great blow (e.tender): it shines and bleeds
    sore.Transparency = 1
    local lamp = Instance.new("PointLight")
    lamp.Color, lamp.Range, lamp.Shadows, lamp.Brightness, lamp.Parent = GLOW, 20, false, 0, sore
    self.sore = { p = sore, lamp = lamp, jet = spray(sore, 40), joint = nil }
    return self
end

-- The free skin point nearest to where the blow landed, on the side it came from.
local function nearest(self: any, pose: any, at: Vector3, way: Vector3): number?
    local best, score = nil, math.huge
    for i, s in self.skin do
        local cf = pose[s.joint]
        if cf then
            local w = cf * s.off
            local d = (w.Position - at).Magnitude + (if w.LookVector:Dot(way) > -0.1 then 9 else 0) + (self.taken[i] or 0) * 3.5
            if d < score then best, score = i, d end
        end
    end
    return best
end
-- b: a contact as read from e.blow. at: the point in the world. way: where the blow pushed (unit).
function W:hit(b: any, pose: any, at: Vector3, way: Vector3)
    local i = nearest(self, pose, at, way)
    if not i then return end
    local s = self.skin[i]
    local place = pose[s.joint] * s.off
    if b.armor ~= "BARE" then
        self.chips.CFrame = place
        self.chip:Emit(math.floor((if b.armor == "BROKEN" then 26 else 7) * (if self.less then 0.4 else 1)))
    end
    if b.armor == "WHOLE" and b.class == "LIGHT" then return end
    self.taken[i] = (self.taken[i] or 0) + 1
    self.at = self.at % #self.pool + 1
    local set = self.pool[self.at]
    local kind = if b.armor == "WHOLE" then "Crack" else KIND[b.weapon] or "Crush"
    local power = math.clamp(b.force / 46, 0.6, 1.6) * (if b.armor == "BROKEN" then 1.25 else 1)
    local r = math.clamp(s.free * 0.8, 0.9, 2.6) * power
    local rnd = Random.new(self.at * 31 + i)
    set.on, set.t, set.joint, set.kind = true, 0, s.joint, kind
    -- a cut runs along the blade: the way it travelled, laid onto the hide
    local along = place:VectorToObjectSpace(way)
    local turn = if kind == "Cut" then A(0, 0, math.atan2(along.Y, along.X) + rnd:NextNumber(-0.2, 0.2)) else A(0, 0, rnd:NextNumber(0, 6.28))
    for k, bit in set.bits do
        local p, size, off, color, mat = bit.p, V(0, 0, 0), F(), DARK, Enum.Material.Slate
        if kind == "Crack" then
            if k <= 4 then
                local a = k * 1.7 + rnd:NextNumber(-0.4, 0.4)
                size, off = V(0.8 + 0.3 * rnd:NextNumber(), 0.06, 0.1), A(0, 0, a) * F(0.36, 0, 0)
            end
        elseif kind == "Cut" then
            if k == 1 then size, color, mat = V(2.3, 0.1, 0.16), GLOW, Enum.Material.Neon
            elseif k <= 3 then size, off = V(2.5, 0.2, 0.14), F(0, if k == 2 then 0.17 else -0.17, 0) * A(if k == 2 then 0.35 else -0.35, 0, if k == 2 then -0.05 else 0.05)
            elseif k == 4 then size, off = V(0.9, 0.14, 0.12), F(-1.3, 0.05, 0) * A(0, 0, 0.12)
            elseif k == 5 then size, off = V(0.9, 0.12, 0.12), F(1.3, 0.04, 0) * A(0, 0, -0.1) end
        elseif kind == "Burn" then
            color, mat = C3(16, 13, 12), Enum.Material.CrackedLava
            if k <= 4 then
                size, off = V(1.1 + 0.4 * rnd:NextNumber(), 0.7 + 0.3 * rnd:NextNumber(), 0.12), A(0, 0, k * 1.57) * F(0.45, 0, 0) * A(0, 0, rnd:NextNumber(-0.5, 0.5))
                mat = Enum.Material.Slate
            elseif k <= 6 then
                size, off, color, mat = V(0.8, 0.09, 0.16), A(0, 0, k * 2.2) * F(0.25, 0, 0), C3(255, 120, 40), Enum.Material.Neon
            end
        else -- Crush: the hide is dented and burst open in a star
            if k == 1 then size, color, mat = V(0.66, 0.42, 0.16), GLOW, Enum.Material.Neon
            else
                local a = (k - 1) * 1.047 + rnd:NextNumber(-0.25, 0.25)
                size, off = V(0.8 + 0.4 * rnd:NextNumber(), 0.26, 0.14), A(0, 0, a) * F(0.62, 0, 0) * A(0, -0.3, 0)
            end
        end
        bit.used = size.X > 0
        if bit.used then
            p.Size, p.Color, p.Material = V(math.max(0.05, size.X * r), math.max(0.05, size.Y * r), math.max(0.08, size.Z * r)), color, mat
            bit.off, bit.hot = s.off * turn * F(off.Position * r) * off.Rotation, kind == "Burn" and k >= 5
        else
            p.CFrame = FAR
        end
    end
    set.flow = if kind == "Cut" then 1 elseif kind == "Crush" and b.armor == "BARE" then 0.55 elseif b.armor == "BROKEN" then 0.35 else 0
end
-- cf, out: where the stump is and which way it looks (LimbDrop:stump)
function W:tear(name: string)
    for _, s in self.stumps do
        if s.t > 30 then
            s.t, s.name = 0, name
            return
        end
    end
end
function W:step(pose: any, dt: number, drop: any)
    self.clock += dt
    local share = game:GetService("Players").LocalPlayer:GetAttribute("Fluid")
    local much = (if type(share) == "number" then math.clamp(share, 0, 1) else 1) * (if self.less then 0.45 else 1)
    local parts, frames = {}, {}
    for _, set in self.pool do
        if not set.on then continue end
        set.t += dt
        local cf = pose[set.joint]
        for _, b in set.bits do
            if b.used and cf then
                table.insert(parts, b.p)
                table.insert(frames, cf * b.off)
                if b.hot then b.p.Color = C3(255, 120, 40):Lerp(C3(40, 14, 10), math.clamp(set.t / 7, 0, 1)) end
            end
        end
        local flow = set.flow * math.exp(-set.t * 0.35) * much
        set.jet.Enabled = flow > 0.05
        set.jet.Rate = 34 * flow * (0.65 + 0.35 * math.sin(set.t * 7)) -- it comes in beats
        set.smoke.Enabled = set.kind == "Burn" and set.t < 6
    end
    for _, s in self.stumps do
        if s.t < 30 then
            s.t += dt
            local cf, out = drop:stump(s.name, pose)
            if cf and out and drop:has(s.name) then
                s.p.CFrame = CFrame.lookAt(cf.Position, cf.Position + out + V(0, 0.15, 0))
                local flow = (if s.t < 2.5 then 1 else math.exp(-(s.t - 2.5) * 0.16) * 0.4) * much
                s.jet.Enabled = flow > 0.04
                s.jet.Rate = 90 * flow * (0.6 + 0.4 * math.sin(s.t * 8))
            else
                s.t, s.jet.Enabled = 99, false
            end
        end
    end
    local sore = self.sore
    local at = sore.joint and pose[sore.joint]
    sore.jet.Enabled = at ~= nil and much > 0.04
    sore.lamp.Brightness = if at then 3 + 3 * math.abs(math.sin(self.clock * 5)) else 0
    if at then sore.p.CFrame = at end
    if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end
function W:reset()
    table.clear(self.taken)
    for _, set in self.pool do
        if set.on then
            set.on, set.jet.Enabled, set.smoke.Enabled = false, false, false
            for _, b in set.bits do b.p.CFrame = FAR end
        end
    end
    for _, s in self.stumps do s.t, s.jet.Enabled = 99, false end
end
function W:Destroy()
    self.folder:Destroy()
end
return W
