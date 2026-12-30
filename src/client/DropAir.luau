--!strict
-- The helicopters of the way out of the bay, of the drop and of the rescue: six heavy lifters, the front hooks have two, each with a winch, a taut cable, turning rotors and a lamp that follows the machine.
-- It is the environment side of reports/DEPLOYMENT_CONTRACT050.md: Deployment owns the clock and says what happens, this module only answers.
-- It is also used without Deployment: come() lets the crews fly to a machine that cannot walk any more (Finale), or over the open roof of the bay (HangarLive).
local Air: any = {}
Air.__index = Air
Air.sea = nil :: (() -> number?)? -- as in MechFx
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local FAR = V(0, -500, 0)
local LONG = 30 -- studs from the hook to the winch
-- where each crew flies, seen from its hook: outwards, up and along the machine
local SEAT = { { 8, 0, -7 }, { 8, 3, -6 }, { 8, 1, 8 }, { 8, 4, 9 }, { 19, 7, -12 }, { 19, 10, -11 }, { 19, 8, 13 }, { 19, 11, 14 } }

local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end

function Air.new(less: boolean?): any
    local self: any = setmetatable({ less = less == true, crews = {}, cables = {}, bits = {}, clock = 0, state = "carry", since = 0, live = false }, Air)
    self.many = if less then 4 else 6
    self.rope, self.slack = LONG, 0 -- how far the winch hangs over the hook; 1: hooked on, but nothing hangs there yet
    return self
end

local HULL, DARK, STRIPE, GLASS = C3(126, 136, 134), C3(58, 62, 65), C3(214, 162, 52), C3(18, 26, 34)
local M, S = Enum.Material, Enum.PartType
-- size, place, colour, material, shape. The nose looks to -Z; about ten studs long: next to a machine of 27 that is the size of a real one.
local BODY = {
    { V(5.6, 2.2, 2.2), F(0, 0, 0.1) * A(0, math.pi / 2, 0), HULL, M.Metal, S.Cylinder }, { V(2.2, 2.2, 2.2), F(0, 0, -2.7), HULL, M.Metal, S.Ball },
    { V(1.9, 1.5, 5), F(0, -0.5, 0.2), HULL }, { V(1.7, 0.75, 1.5), F(0, 0.42, -2.95) * A(0.45, 0, 0), GLASS, M.Glass }, { V(2.05, 0.5, 0.9), F(0, 0.15, -2.6), GLASS, M.Glass },
    { V(0.75, 0.8, 2.7), F(-1.35, -0.7, 0.4), HULL }, { V(0.75, 0.8, 2.7), F(1.35, -0.7, 0.4), HULL },
    { V(2.7, 0.95, 0.95), F(-0.85, 1.25, -0.2) * A(0, math.pi / 2, 0), DARK, M.Metal, S.Cylinder }, { V(2.7, 0.95, 0.95), F(0.85, 1.25, -0.2) * A(0, math.pi / 2, 0), DARK, M.Metal, S.Cylinder },
    { V(1, 0.7, 2.6), F(0, 1.2, 0.1), HULL }, { V(1.35, 1.3, 2.4), F(0, 0.35, 3.7) * A(0.1, 0, 0), HULL }, { V(0.75, 0.85, 2.8), F(0, 0.75, 6) * A(0.13, 0, 0), HULL },
    { V(0.28, 2.3, 1.1), F(0, 1.9, 7.5) * A(-0.5, 0, 0), HULL }, { V(2.6, 0.12, 0.8), F(0, 2.7, 7.9), HULL }, { V(2.28, 0.3, 0.4), F(0, -0.1, 1.9), STRIPE }, { V(0.8, 0.86, 0.35), F(0, 0.72, 5.7), STRIPE },
    { V(0.5, 0.9, 0.5), F(0, 1.85, 0), DARK }, { V(0.8, 0.5, 0.9), F(0, -1.35, 0.1), DARK },
    { V(0.18, 0.18, 0.18), F(-1.75, -0.5, 0), C3(255, 40, 40), M.Neon }, { V(0.18, 0.18, 0.18), F(1.75, -0.5, 0), C3(60, 255, 120), M.Neon },
    { V(0.5, 0.16, 0.5), F(0, -1.25, -2.4), C3(235, 244, 255), M.Neon },
} :: { any }

function Air:build()
    local folder = Instance.new("Folder")
    folder.Name = "DropAir"
    self.folder = folder
    local function part(size: Vector3, color: Color3, mat: any?, shape: any?): BasePart
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Size, p.Color, p.Material, p.CFrame = size, color, mat or M.Metal, F(FAR)
        if shape then p.Shape = shape end
        p.Parent = folder
        return p
    end
    for i = 1, self.many do
        local h: any = { hook = (i - 1) % 4 + 1, row = math.ceil(i / 4), parts = {}, at = FAR, vel = V(0, 0, 0), yaw = 0, bank = 0, nod = 0, spin = i * 1.7 }
        for _, b in BODY do table.insert(h.parts, { part(b[1], b[3], b[4], b[5]), b[2] }) end
        h.blades = {}
        for k = 1, 3 do table.insert(h.blades, { part(V(0.42, 0.07, 10.6), DARK, M.SmoothPlastic), F(0, 2.35, 0), (k - 1) * math.pi / 3, false }) end
        for k = 1, 2 do table.insert(h.blades, { part(V(0.05, 0.2, 2.5), DARK, M.SmoothPlastic), F(0.35, 2.6, 8), (k - 1) * math.pi / 2, true }) end
        local disc = part(V(0.05, 10.8, 10.8), C3(150, 160, 170), M.SmoothPlastic, S.Cylinder) -- what the eye keeps of the blades
        disc.Transparency = 0.88
        table.insert(h.parts, { disc, F(0, 2.4, 0) * A(0, 0, math.pi / 2) })
        local strobe = part(V(0.2, 0.2, 0.2), C3(255, 255, 255), M.Neon)
        table.insert(h.parts, { strobe, F(0, 3.15, 8) })
        h.strobe = strobe
        if i <= (if self.less then 2 else 4) then
            local lens = part(V(0.6, 0.6, 0.12), C3(240, 247, 255), M.Neon)
            local l = Instance.new("SpotLight")
            l.Face, l.Color, l.Range, l.Angle, l.Brightness, l.Shadows, l.Parent = Enum.NormalId.Front, C3(214, 230, 255), 60, 30, 5, false, lens
            h.lens = lens
            local glow = Instance.new("PointLight") -- formation lights: the crews must see each other, and the pilot them
            glow.Color, glow.Range, glow.Brightness, glow.Shadows, glow.Parent = C3(255, 206, 160), 13, 1.1, false, h.parts[17][1]
        end
        self.crews[i] = h
        self.cables[i] = { part = part(V(0.17, 0.17, 1), C3(24, 25, 27)), hook = part(V(0.34, 1, 0.34), DARK), eye = part(V(0.22, 0.8, 0.8), C3(150, 154, 158), M.Metal, S.Cylinder), latch = part(V(0.62, 0.26, 0.3), STRIPE), tip = FAR, old = FAR, held = false, long = LONG }
    end
    local function jet(texture: string, a: number, b: number, life: number, speed: number, spread: number, fall: number, clear: number, color: Color3): (BasePart, ParticleEmitter)
        local p = part(V(1, 1, 1), DARK)
        p.Transparency = 1
        local e = Instance.new("ParticleEmitter")
        e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Enabled, e.EmissionDirection = texture, ColorSequence.new(color), 0.05, 1, false, Enum.NormalId.Top
        e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, clear), NumberSequenceKeypoint.new(1, 1) })
        e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration, e.Drag = NumberRange.new(life * 0.6, life), NumberRange.new(speed * 0.5, speed), Vector2.new(spread, spread), V(0, fall, 0), 1.6
        e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-30, 30)
        e.Parent = p
        return p, e
    end
    self.wash, self.washJet = jet("rbxasset://textures/particles/smoke_main.dds", 3, 11, 2.4, 26, 88, 1, 0.72, C3(170, 172, 172))
    self.burst, self.burstJet = jet("rbxasset://textures/particles/smoke_main.dds", 4, 17, 3.2, 34, 80, -3, 0.45, C3(150, 146, 138))
    self.spray, self.sprayJet = jet("rbxasset://textures/particles/smoke_main.dds", 1.6, 7, 1.7, 62, 26, -58, 0.52, C3(168, 192, 196))
    for i = 1, if self.less then 8 else 18 do -- pieces of the road
        local s = 0.5 + (i * 7 % 5) * 0.32
        self.bits[i] = { part = part(V(s * 1.6, s * 0.7, s * 1.2), C3(96 + i % 3 * 9, 95 + i % 3 * 8, 92 + i % 3 * 7), M.Concrete), at = FAR, vel = V(0, 0, 0), turn = 0, on = false }
    end
    folder.Parent = workspace
    self.live = true
end

-- ---- the contract ------------------------------------------------------------------------------------------------------------------------------------
function Air:Initialize(context: any)
    if not self.folder then self:build() end
    self.context = context
end
function Air:Start() self.state, self.since = "carry", 0 end
function Air:Reset() self.state, self.since, self.clock, self.set = "carry", 0, 0, false end
function Air:Skip() self:clear() end
function Air:clear()
    if self.folder then self.folder.Parent = nil end
    self.live = false
end
function Air:Destroy()
    self.live = false
    if self.folder then
        self.folder:Destroy()
        self.folder = nil
    end
end
function Air:HandleEvent(name: string, data: any)
    if name == "Release" then
        self.state, self.since = "loose", 0
        for i, c in self.cables do
            c.held, c.old = false, c.tip + V(0, -0.02, 0)
            self.crews[i].vel += V(0, 7, 0) -- lighter by a machine
        end
    elseif name == (if Air.sea and Air.sea() then "WaterEntry" else "GroundContact") then
        self:land(data.at, data.strength or 1)
    elseif name == "Activation" then
        self.state, self.since = "leave", 0
    elseif name == "GameplayStart" then
        self.state, self.since = "leave", math.max(self.since, 2)
    end
end
-- Somebody who joins in the middle: the crews are where they would be by now.
function Air:late(sec: number)
    self.since += math.max(0, sec)
end
-- The hooks are in and the weight is on them: from now on the crews and the machine are one.
function Air:carry()
    if self.state ~= "carry" then self.state, self.since = "carry", 0 end
end
function Air:land(at: Vector3, power: number)
    if not self.live then return end
    local sea = Air.sea and Air.sea()
    self.burst.CFrame = F(at + V(0, 0.5, 0))
    if sea then -- a column of water first, a white skirt around it, and what falls back
        self.spray.CFrame, self.burst.CFrame = F(at.X, sea, at.Z), F(at.X, sea + 0.4, at.Z)
        self.burstJet.Color, self.burstJet.Acceleration = ColorSequence.new(C3(158, 184, 188)), V(0, -34, 0)
        self.sprayJet:Emit(math.floor((if self.less then 60 else 160) * power))
        self.burstJet:Emit(math.floor((if self.less then 8 else 16) * power))
    else
        self.burstJet:Emit(math.floor((if self.less then 26 else 60) * power))
        for i, b in self.bits do
            local a = i * 2.399
            local out = V(math.cos(a), 0, math.sin(a))
            b.on, b.at, b.vel, b.turn = true, at + out * (4 + i % 4) + V(0, 0.4, 0), out * (10 + i % 5 * 4) * power + V(0, 15 + i * 5 % 13, 0) * power, i
        end
    end
end

-- ---- flying ------------------------------------------------------------------------------------------------------------------------------------------
-- lift: four frames of the hooks on the machine, front left, front right, back left, back right
function Air:fly(dt: number, lift: { CFrame }, ground: number, forward: Vector3)
    if not self.live or dt <= 0 or not lift[1] then return end
    self.clock += dt
    self.since += dt
    local t = self.clock
    local side = forward:Cross(V(0, 1, 0))
    local middle = V(0, 0, 0)
    for k = 1, 4 do middle += lift[k].Position / 4 end
    local parts, frames = {}, {}
    local function put(p: any, cf: CFrame)
        table.insert(parts, p)
        table.insert(frames, cf)
    end
    for i, h in self.crews do
        local seat = SEAT[(h.row - 1) * 4 + h.hook] or SEAT[i]
        local k = if h.hook % 2 == 1 then -1 else 1
        local hook = lift[h.hook].Position
        local sway = V(math.sin(t * 0.7 + i * 1.9) * 0.6, math.sin(t * 0.9 + i) * 0.45, math.cos(t * 0.6 + i * 1.3) * 0.6)
        local home = V(middle.X, hook.Y, middle.Z) + side * k * seat[1] - forward * seat[3] + V(0, self.rope - 5 + seat[2], 0) + sway
        local want, quick = home, 1.6
        if self.state == "loose" then
            want, quick = V(h.at.X, math.max(h.at.Y, (self.top or home.Y) + 7), h.at.Z) + sway * 0.4 + side * k * 0.6, 0.7
        elseif self.state == "leave" then
            local far = smooth(self.since / 7)
            want, quick = V(h.at.X, self.top or home.Y, h.at.Z) + side * k * (20 + 60 * far) - forward * (18 + 40 * far) + V(0, 16 + 34 * far, 0), 0.32
        elseif self.state == "come" then
            local near = smooth(self.since / self.long)
            want, quick = home + (side * k * 95 - forward * 120 + V(0, 46, 0)) * (1 - near), 1.3
        end
        if not self.set then
            h.at, h.vel = want, V(0, 0, 0)
        end
        local acc = (want - h.at) * (quick * quick * 4) - h.vel * (quick * 3.6)
        if self.state == "carry" then
            -- tied to the machine: flies with it, no lag that would tear the cables
            local v = if self.set then (want - h.at) / dt else V(0, 0, 0)
            acc = (v - h.vel) / dt
            h.at, h.vel = want, v
            acc = V(math.clamp(acc.X, -14, 14), 0, math.clamp(acc.Z, -14, 14))
        else
            h.vel += acc * dt
            h.at += h.vel * dt
        end
        local ease = 1 - math.exp(-2.4 * dt)
        local go = V(h.vel.X, 0, h.vel.Z)
        local ahead = if self.state == "leave" and go.Magnitude > 6 then math.atan2(-go.X, -go.Z) else math.atan2(-forward.X, -forward.Z) - k * 0.12
        local turn = (ahead - h.yaw + math.pi) % (2 * math.pi) - math.pi
        h.yaw = if self.set then h.yaw + turn * (1 - math.exp(-1.1 * dt)) else ahead
        local look = A(0, h.yaw, 0)
        local rel = look:VectorToObjectSpace(go)
        h.nod += (math.clamp(rel.Z * 0.008 + look:VectorToObjectSpace(acc).Z * 0.012, -0.34, 0.3) - h.nod) * ease
        h.bank += (math.clamp(-rel.X * 0.007 - turn * 0.35, -0.42, 0.42) - h.bank) * ease
        local cf = F(h.at) * look * A(h.nod, 0, h.bank)
        for _, p in h.parts do put(p[1], cf * p[2]) end
        h.spin += dt * 23
        for _, b in h.blades do put(b[1], cf * b[2] * (if b[4] then A(h.spin * 1.7 + b[3], 0, 0) else A(0, h.spin + b[3], 0))) end
        h.strobe.Transparency = if (t + i * 0.37) % 1.3 < 0.09 then 0 else 1
        if h.lens then put(h.lens, CFrame.lookAt(cf * V(0, -1.45, -2.4), middle + V(0, -3 - i, 0) + sway * 1.5)) end

        -- the cable: a straight line while it carries, a whip once the hook is open, then the winch takes it in
        local c = self.cables[i]
        local winch = cf * V(0, -1.6, 0.1)
        if self.state == "carry" then
            c.tip, c.old, c.held = hook, hook, true
        elseif self.state == "come" then
            local down = smooth((self.since - self.low[1]) / (self.low[2] - self.low[1]))
            c.tip, c.held = winch:Lerp(hook, down), down >= 1
            c.old = c.tip
        else
            local move = (c.tip - c.old) * (1 - 0.5 * dt)
            c.old = c.tip
            c.tip += move + V(0, -42 * dt * dt, 0)
            c.long = math.max(3, (if c.long > 0 then c.long else LONG) - dt * 9)
            local d = c.tip - winch
            if d.Magnitude > c.long then c.tip = winch + d.Unit * c.long end
        end
        if c.held then c.long = (c.tip - winch).Magnitude end
        local d = c.tip - winch
        local size = math.max(0.2, math.floor(d.Magnitude * 4 + 0.5) / 4)
        if math.abs((c.size or 0) - size) > 0.2 then
            c.size = size
            c.part.Size = V(0.17, 0.17, size)
        end
        local hum = if c.held then V(math.sin(t * 61 + i), 0, math.cos(t * 53 + i)) * (0.03 + 0.05 * self.slack) + V(math.sin(t * 2.1 + i), 0, math.cos(t * 1.7 + i * 2)) * 0.5 * self.slack else V(0, 0, 0)
        put(c.part, CFrame.lookAt((winch + c.tip) / 2 + hum, c.tip + V(1e-3, 0, 0)))
        local at = CFrame.lookAt(c.tip, winch + V(1e-3, 0, 0)) * A(math.pi / 2, 0, 0) -- the block, the ring in the lug of the machine, the latch over it
        put(c.hook, at * F(0, -0.75, 0))
        put(c.eye, at)
        put(c.latch, at * F(0, -0.32, 0))
    end
    if self.state == "carry" then self.top = self.crews[1].at.Y end
    self.set = true
    for _, b in self.bits do
        if b.on then
            b.vel += V(0, -46 * dt, 0)
            b.at += b.vel * dt
            b.turn += dt * 5
            if b.at.Y < ground + 0.25 then
                b.at = V(b.at.X, ground + 0.25, b.at.Z)
                b.vel = V(b.vel.X * 0.45, if b.vel.Y < -8 then -b.vel.Y * 0.28 else 0, b.vel.Z * 0.45)
            end
            put(b.part, F(b.at) * (if b.vel.Magnitude > 1 then A(b.turn, b.turn * 0.7, 0) else A(0, b.turn, 0)))
        end
    end
    workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    -- the wind of sixteen turbines on the ground below
    local low = 1 - math.clamp((middle.Y - ground - 24) / 26, 0, 1)
    self.wash.CFrame = F(middle.X, ground + 0.6, middle.Z)
    local windy = low > 0.15 and (self.state ~= "leave" or self.since < 2)
    self.washJet.Rate = (if self.less then 8 else 22) * low
    if self.washJet.Enabled ~= windy then self.washJet.Enabled = windy end
end
function Air:Update(dt: number, context: any)
    local r = context.robots[1]
    if r then self:fly(dt, r.lift, context.waterY, r.root.LookVector) end
end
-- The crews arrive within `long` seconds, their hooks reach the machine at the end. low: when the cables start to come down and when they are there.
function Air:come(long: number, rope: number?, low: { number }?)
    if not self.folder then self:build() end
    self.state, self.since, self.long, self.set, self.rope, self.low = "come", 0, long, false, rope or LONG, low or { long * 0.86, long * 1.16 }
    self.folder.Parent, self.live = workspace, true
end
return Air
