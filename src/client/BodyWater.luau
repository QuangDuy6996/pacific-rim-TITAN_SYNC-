--!strict
-- Water round a body: what a leg pushes ahead of itself and leaves behind, what a fall throws up, and what runs down the plates afterwards. It looks at the pose alone:
-- whatever goes through the surface, a foot, a fist, a tail or the whole chest, does so with its own speed, and the water answers with that much.
-- Every part and emitter is made once and used again. Nothing here changes the fight.
local Sheet, Land = require(script.Parent.WaterSheet) :: any, require(script.Parent.WorldTerrain) :: any
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local B = {}
B.__index = B
local SMOKE, RING = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/explosion01_shockwave_main.dds"
local FOAM, SPRAY = C3(168, 188, 192), C3(142, 170, 178) -- grey: the sun and the glow of the picture make it white
local AWAY = F(0, -260, 0)
local FALL = -34 -- studs a second squared: at this size water comes down slowly

-- Where the water stands on a body and where it goes from there: name, joint, the joint it runs towards, who gets it next, share a second. From the shoulders to the
-- finger tips: what is on top is dry first, the hands and the gaps of the hips drip last.
B.flow = {
    { "Head", "Head", nil, { "Chest" }, 1.6 },
    { "ShoulderL", "UpperArm_L", "Forearm_L", { "ArmL", "Chest" }, 1.3 }, { "ShoulderR", "UpperArm_R", "Forearm_R", { "ArmR", "Chest" }, 1.3 },
    { "Chest", "Torso", "Pelvis", { "Hips" }, 0.95 },
    { "ArmL", "Forearm_L", "Hand_L", { "HandL" }, 0.8 }, { "ArmR", "Forearm_R", "Hand_R", { "HandR" }, 0.8 },
    { "Hips", "Pelvis", nil, { "LegL", "LegR" }, 0.62 },
    { "HandL", "Hand_L", "Middle2_L", {}, 0.5 }, { "HandR", "Hand_R", "Middle2_R", {}, 0.5 },
    { "LegL", "Shin_L", "Foot_L", {}, 0.55 }, { "LegR", "Shin_R", "Foot_R", {}, 0.55 },
    { "Tail", "Tail3", "Tail4", {}, 0.5 },
} :: { any }
-- What can stand in the water: joints from the top down, how thick against the height, how far the end reaches past the last joint.
local LIMBS = {
    { "Thigh_L", "Shin_L", "Foot_L", thick = 0.052 }, { "Thigh_R", "Shin_R", "Foot_R", thick = 0.052 },
    { "UpperArm_L", "Forearm_L", "Hand_L", thick = 0.036 }, { "UpperArm_R", "Forearm_R", "Hand_R", thick = 0.036 },
} :: { any }
local MASS = { { "Torso", 1.5 }, { "Pelvis", 1.1 }, { "Head", 0.6 }, { "Tail4", 0.6 } } :: { any }

local function seq(list: { number }): NumberSequence
    local k = {}
    for i = 1, #list, 2 do table.insert(k, NumberSequenceKeypoint.new(list[i], list[i + 1])) end
    return NumberSequence.new(k)
end
local function block(parent: Instance, name: string, size: Vector3): Part
    local p = Instance.new("Part")
    p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame = name, size, 1, true, false, false, false, false, AWAY
    p.Parent = parent
    return p
end
local function emitter(parent: Instance, name: string, o: any): ParticleEmitter
    local e = Instance.new("ParticleEmitter")
    e.Name, e.Enabled, e.Rate = name, o.rate ~= nil, 0
    e.Texture, e.Color, e.LightEmission, e.LightInfluence = o.texture or SMOKE, ColorSequence.new(o.color or FOAM), o.light or 0, 1
    e.Size, e.Transparency = seq(o.size), seq(o.clear)
    e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(o.life[1], o.life[2]), NumberRange.new(o.speed[1], o.speed[2]), Vector2.new(o.spread or 0, o.spread2 or o.spread or 0)
    e.Acceleration, e.Drag = V(0, o.fall or 0, 0), o.drag or 0
    e.Rotation = NumberRange.new(0, if o.turn == false then 0 else 360)
    if o.flat then e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular end
    if o.along then e.Orientation = Enum.ParticleOrientation.VelocityParallel end
    if o.squash then e.Squash = seq(o.squash) end
    if o.face then e.EmissionDirection = o.face end
    e.Parent = parent
    return e
end
local function wake(parent: Part, life: number, clear: number): any
    local a, b, t = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
    a.Parent, b.Parent = parent, parent
    t.Attachment0, t.Attachment1, t.FaceCamera, t.LightInfluence, t.LightEmission, t.Enabled = a, b, false, 1, 0, false
    t.Texture, t.TextureMode, t.TextureLength = SMOKE, Enum.TextureMode.Wrap, 5
    t.Lifetime, t.MinLength, t.Color = life, 0.15, ColorSequence.new(FOAM)
    t.WidthScale, t.Transparency = seq({ 0, 0.8, 0.25, 1.4, 1, 2.7 }), seq({ 0, clear, 0.4, clear + 0.2, 1, 1 })
    t.Parent = parent
    return { a = a, b = b, t = t, on = false }
end

function B.new(parent: Instance, less: boolean?): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "BodyWater", parent
    local self: any = setmetatable({ folder = folder, less = less == true, spouts = {}, at = 0, kits = {}, bodies = {}, events = {}, clock = 0, made = 0, sheet = Sheet.new(folder), count = 0 }, B)
    self.swell = function(x: number, z: number): number return self.sheet:height(x, z) end
    for i = 1, 8 do
        local p = block(folder, "Spout" .. i, V(2.4, 0.2, 2.4))
        self.spouts[i] = {
            p = p,
            drops = emitter(p, "Drops", { color = SPRAY, size = { 0, 0.3, 0.3, 0.26, 1, 0.08 }, clear = { 0, 0.3, 0.7, 0.5, 1, 1 }, life = { 0.7, 1.4 }, speed = { 13, 27 }, spread = 34, fall = FALL, squash = { 0, 1.6, 1, 0.4 }, along = true, light = 0 }),
            crown = emitter(p, "Crown", { color = FOAM, size = { 0, 0.5, 0.4, 1.2, 1, 1.9 }, clear = { 0, 0.45, 0.45, 0.72, 1, 1 }, life = { 0.6, 1.1 }, speed = { 12, 22 }, spread = 26, fall = FALL, squash = { 0, 0.8, 1, 0 } }),
            column = emitter(p, "Column", { color = FOAM, size = { 0, 1.4, 0.4, 3.4, 1, 5 }, clear = { 0, 0.4, 0.5, 0.68, 1, 1 }, life = { 1, 1.7 }, speed = { 24, 46 }, spread = 17, fall = FALL, squash = { 0, 1, 1, 0 } }),
            mist = emitter(p, "Mist", { color = SPRAY, size = { 0, 2, 1, 7 }, clear = { 0, 0.88, 0.3, 0.92, 1, 1 }, life = { 1.2, 2.4 }, speed = { 3, 9 }, spread = 70, fall = 1, drag = 1.5 }),
            foam = emitter(p, "Foam", { color = FOAM, size = { 0, 2, 0.3, 4.5, 1, 7 }, clear = { 0, 0.35, 0.5, 0.65, 1, 1 }, life = { 2.4, 4.4 }, speed = { 0.02, 0.05 }, flat = true }),
            small = emitter(p, "Small", { texture = RING, color = FOAM, size = { 0, 2, 1, 9 }, clear = { 0, 0.55, 0.5, 0.8, 1, 1 }, life = { 1.5, 1.8 }, speed = { 0.02, 0.02 }, flat = true }),
            middle = emitter(p, "Middle", { texture = RING, color = FOAM, size = { 0, 4, 0.4, 15, 1, 24 }, clear = { 0, 0.35, 0.5, 0.72, 1, 1 }, life = { 1.9, 2.3 }, speed = { 0.02, 0.02 }, flat = true }),
            large = emitter(p, "Large", { texture = RING, color = FOAM, size = { 0, 8, 0.4, 38, 1, 62 }, clear = { 0, 0.2, 0.5, 0.65, 1, 1 }, life = { 2.6, 3.1 }, speed = { 0.02, 0.02 }, flat = true }),
        }
    end
    return self
end
-- Everything one body needs; made for the first bodies and handed on.
function B:kit(): any
    for _, k in self.kits do
        if not k.used then k.used = true return k end
    end
    if #self.kits >= 3 then return nil end
    self.made += 1
    local n = self.made
    local kit: any = { used = true, limbs = {}, drips = {}, wakes = {} }
    for i = 1, 4 do
        local p = block(self.folder, `Bow{n}_{i}`, V(1.6, 0.3, 0.3))
        kit.limbs[i] = {
            p = p, wake = wake(block(self.folder, `Leg{n}_{i}`, V(0.2, 0.2, 0.2)), 1.7, 0.42),
            bow = emitter(p, "Bow", { rate = 0, color = FOAM, size = { 0, 0.35, 0.35, 0.95, 1, 1.5 }, clear = { 0, 0.45, 0.5, 0.7, 1, 1 }, life = { 0.45, 0.8 }, speed = { 5, 11 }, spread = 24, spread2 = 72, fall = FALL * 0.7, face = Enum.NormalId.Front }),
        }
    end
    for i = 1, 2 do kit.wakes[i] = wake(block(self.folder, `Wake{n}_{i}`, V(0.2, 0.2, 0.2)), 2.9, 0.55) end
    for i, f in B.flow do
        local p = block(self.folder, `Drip{n}_{f[1]}`, V(1, 1, 1))
        kit.drips[i] = { p = p, e = emitter(p, "Run", { rate = 0, color = SPRAY, size = { 0, 0.46, 0.6, 0.34, 1, 0.12 }, clear = { 0, 0.1, 0.8, 0.35, 1, 1 }, life = { 0.55, 1 }, speed = { 0, 1.5 }, spread = 12, fall = FALL, squash = { 0, 1.2, 1, 2.4 }, turn = false, light = 0, face = Enum.NormalId.Bottom }), rate = 0 }
    end
    local p = block(self.folder, `Bubbles{n}`, V(5, 0.2, 5))
    kit.bubbles = { p = p, rate = 0, e = emitter(p, "Bubbles", { rate = 0, color = FOAM, size = { 0, 0.2, 0.5, 0.9, 1, 1.5 }, clear = { 0, 0.4, 0.6, 0.55, 1, 1 }, life = { 0.8, 1.7 }, speed = { 0.02, 0.4 }, flat = true }) }
    self.kits[#self.kits + 1] = kit
    return kit
end
local function rate(d: any, want: number)
    want = math.floor(want + 0.5)
    if d.rate ~= want then
        d.rate = want
        d.e.Rate = want
    end
end
local function trail(w: any, on: boolean, a: Vector3?, b: Vector3?)
    if a and b then w.a.WorldPosition, w.b.WorldPosition = a, b end
    if w.on ~= on then
        w.on = on
        w.t.Enabled = on
    end
end
local function rest(kit: any)
    for _, l in kit.limbs do
        trail(l.wake, false)
        rate({ rate = -1, e = l.bow }, 0)
        l.rate = 0
    end
    for _, w in kit.wakes do trail(w, false) end
    for _, d in kit.drips do rate(d, 0) end
    rate(kit.bubbles, 0)
end

-- Something goes into the water or comes out of it. force: 0.2 a hand, 0.6 a step, 1 a running step, 2 and more a whole body.
function B:splash(at: Vector3, force: number, size: number?)
    self.at = self.at % #self.spouts + 1
    local s = self.spouts[self.at]
    local k = if self.less then 0.35 else 1
    s.p.CFrame = F(at + V(0, 0.1, 0))
    local big = force * (size or 1)
    if big > 0.5 then self.sheet:drop(at.X, at.Z, math.min(3.4, 0.9 * big), 4 + 1.6 * math.min(3, big)) end
    if big > 0.16 then
        s.drops:Emit(math.ceil(math.min(70, 26 * big) * k))
        s.crown:Emit(math.ceil(math.min(40, 14 * big) * k))
    end
    if big > 0.95 then
        s.mist:Emit(math.ceil(math.min(16, 5 * big) * k))
        s.foam:Emit(math.ceil(math.min(14, 4 * big) * k))
    end
    if big > 1.5 then
        s.column:Emit(math.ceil(math.min(80, 24 * big) * k))
        s.large:Emit(1)
    elseif big > 0.5 then
        s.middle:Emit(1)
    else
        s.small:Emit(1)
    end
end
-- A wave runs out over the water; far: how wide it ends.
function B:ring(at: Vector3, far: number)
    self.at = self.at % #self.spouts + 1
    local s = self.spouts[self.at]
    s.p.CFrame = F(at + V(0, 0.1, 0))
    s[if far > 34 then "large" elseif far > 14 then "middle" else "small"]:Emit(1)
end
local function tell(self: any, kind: string, at: Vector3, force: number, speed: Vector3, who: any)
    if #self.events < 12 then
        self.count += 1 -- each one once: whoever listens can tell them apart
        table.insert(self.events, { id = self.count, t = self.clock, kind = kind, at = at, force = force, speed = speed, who = who, depth = self.depth or 0 })
    end
end
-- Water comes over a body from outside: a wave, the spray of a blow, a jump out of the sea.
function B:soak(loco: any, amount: number)
    local b = self.bodies[loco]
    if not b then return end
    for i in B.flow do b.wet[i] = math.min(1, b.wet[i] + amount) end
end

-- One body, one frame. sea: height of the water here, or nil on dry land.
function B:body(b: any, a: any, dt: number, sea: number?)
    local kit, loco, pose = b.kit, a.loco, a.loco.pose
    local tall = a.tall or 27
    local big = tall / 27
    local less = if self.less then 0.4 else 1
    local level = sea or -1e4
    local root = (pose.Pelvis or pose.Torso).Position
    local moved = if b.root then (root - b.root) / dt else V(0, 0, 0)
    if moved.Magnitude > 220 then -- put somewhere else, not moved there
        table.clear(b.last)
        moved = V(0, 0, 0)
    end
    b.root = root
    b.go = b.go:Lerp(V(moved.X, 0, moved.Z), 1 - math.exp(-5 * dt))
    local standing, mean = 0, V(0, 0, 0)
    self.depth = if sea then sea - (if loco.floor then loco.floor.x else 0) else 0
    -- ---- limbs that stand in the water
    for i, l in LIMBS do
        local one, two, three = pose[l[1]], pose[l[2]], pose[l[3]]
        local unit = kit.limbs[i]
        if not (one and two and three) then continue end
        local hand = i > 2
        local drop = loco.rest[l[3]]
        local tip = if hand then three.Position + (three.Position - two.Position).Unit * tall * 0.07 else (three * F(0, -math.max(0.1, if drop then drop.Y else 0.5), 0)).Position
        local before = b.last[i]
        local speed = if before then (tip - before) / dt else V(0, 0, 0)
        b.last[i] = tip
        local thick = l.thick * tall
        local was = b.inside[i]
        local inside = if was then tip.Y < level + 0.12 * big else tip.Y < level - 0.12 * big
        if before and inside ~= (was or false) then
            local at = V(tip.X, level, tip.Z)
            if inside then
                local hit = math.clamp((-speed.Y + 0.35 * V(speed.X, 0, speed.Z).Magnitude) / 20, 0.12, 1.4) * (if hand then 0.8 else 1)
                self:splash(at, hit, big)
                tell(self, "WaterEntry", at, hit * big, speed, a)
            else
                self:ring(at, 9)
                b.wet[if i == 1 then 10 elseif i == 2 then 11 elseif i == 3 then 8 else 9] = 1
                tell(self, "WaterExit", at, 0.3 * big, speed, a)
            end
        end
        b.inside[i] = inside
        -- where the surface cuts it
        local cut = nil
        if inside and one.Position.Y > level then
            local up, down = one.Position, two.Position
            if down.Y > level then up, down = down, three.Position end
            if down.Y > level then up, down = down, tip end
            cut = up:Lerp(down, math.clamp((up.Y - level) / math.max(0.01, up.Y - down.Y), 0, 1))
        end
        if cut then
            standing += 1
            mean += cut
            local old = b.cut[i]
            local v = if old then (cut - old) / dt else V(0, 0, 0)
            b.cut[i] = cut
            v = V(v.X, 0, v.Z)
            b.push[i] = b.push[i]:Lerp(if v.Magnitude > 120 then V(0, 0, 0) else v, 1 - math.exp(-14 * dt))
            local p = b.push[i]
            local fast = p.Magnitude
            self.sheet:drive(cut.X, cut.Z, p.X, p.Z, thick, dt)
            local way = if fast > 0.5 then p / fast else V(0, 0, -1)
            local side = V(-way.Z, 0, way.X)
            local on = fast > 1.6
            if on then
                unit.p.CFrame = CFrame.lookAt(cut + way * thick + V(0, 0.15, 0), cut + way * (thick + 1) + V(0, 0.45, 0))
                b.foam = (b.foam or 0) + fast * dt
                if b.foam > 5 / less then
                    b.foam = 0
                    self.at = self.at % #self.spouts + 1
                    local s = self.spouts[self.at]
                    s.p.CFrame = F(cut - way * thick + V(0, 0.08, 0))
                    s.foam:Emit(1)
                end
            end
            local want = if on then math.floor(math.clamp((fast - 1.6) / 12, 0.05, 1) * 60 * less) else 0
            if unit.rate ~= want then
                unit.rate = want
                unit.bow.Rate = want
            end
            trail(unit.wake, on, cut - side * thick + V(0, 0.07, 0), cut + side * thick + V(0, 0.07, 0))
        else
            b.cut[i], b.push[i] = nil, V(0, 0, 0)
            if (unit.rate or 0) ~= 0 then
                unit.rate = 0
                unit.bow.Rate = 0
            end
            trail(unit.wake, false)
        end
    end
    -- ---- the trunk: in deep water the legs stay under for the whole step, and it is the hips or the chest that push the sea
    do
        local up, low = pose.Head, pose.Torso
        if up and low and low.Position.Y > level then up, low = low, pose.Pelvis end
        if up and low and low.Position.Y > level then up, low = low, pose.Shin_L end
        local cut = if up and low and up.Position.Y > level and low.Position.Y <= level then low.Position:Lerp(up.Position, (level - low.Position.Y) / math.max(0.01, up.Position.Y - low.Position.Y)) else nil
        if cut and self.depth > 0.3 * tall then
            local old = b.trunk
            local v = if old then (cut - old) / dt else V(0, 0, 0)
            b.haul = (b.haul or V(0, 0, 0)):Lerp(if v.Magnitude > 120 then V(0, 0, 0) else V(v.X, 0, v.Z), 1 - math.exp(-9 * dt))
            self.sheet:drive(cut.X, cut.Z, b.haul.X, b.haul.Z, 0.13 * tall, dt)
            if standing == 0 then standing, mean = 1, cut end
            for i = 1, 2 do -- a foot set down on the bottom is felt on top
                local foot = pose[LIMBS[i][3]]
                if not foot then continue end
                local y, was = foot.Position.Y, (b.sole or {})[i]
                local fall = if was then (y - was) / dt else 0
                b.sole, b.fell = b.sole or {}, b.fell or {}
                b.sole[i] = y
                if fall < -5 * big then
                    b.fell[i] = fall
                elseif b.fell[i] and fall > -1 then
                    local on = V(foot.Position.X, level, foot.Position.Z)
                    self.sheet:drop(on.X, on.Z, math.min(1.1, -b.fell[i] * 0.05), 5 * big)
                    tell(self, "StepBelow", on, math.min(1, -b.fell[i] / 20) * big, b.go, a)
                    b.fell[i] = nil
                end
            end
        end
        b.trunk = cut
    end
    -- ---- the whole body: chest, hips, head and tail through the surface
    local sunk = 0
    for i, m in MASS do
        local cf = pose[m[1]]
        if cf then
            local p = cf.Position
            local k = 10 + i
            local before = b.last[k]
            local speed = if before then (p - before) / dt else V(0, 0, 0)
            b.last[k] = p
            local r = 0.05 * tall
            local was = b.inside[k] or false
            local inside = if was then p.Y - r < level + 0.3 * big else p.Y - r < level - 0.3 * big
            if before and inside ~= was then
                local at = V(p.X, level, p.Z)
                local hit = m[2] * math.clamp(math.abs(speed.Y) / 16, 0.3, 1.8)
                if not inside then hit *= 0.55 end
                self:splash(at, hit, big)
                tell(self, if inside then "WaterEntry" else "WaterExit", at, hit * big * 1.4, speed, a)
                if inside then self:soak(loco, 0.3 * hit) end
            end
            b.inside[k] = inside
            if inside and i <= 2 then sunk += 1 end
        end
    end
    -- ---- the wake of the body, the ripples of one that stands
    local pace = b.go.Magnitude
    local going = standing > 0 and pace > 3.2
    if standing > 0 then
        mean = mean / standing
        local way = if pace > 0.5 then b.go / pace else V(0, 0, -1)
        local side = V(-way.Z, 0, way.X)
        for i, w in kit.wakes do
            local s = if i == 1 then -1 else 1
            local at = V(mean.X, level + 0.06, mean.Z) - way * 1.8 * big + side * (s * 2.9 * big)
            trail(w, going, at - side * (0.55 * big), at + side * (0.55 * big))
        end
        b.calm = (b.calm or 0) + dt
        if not going and b.calm > 1.9 / less then
            b.calm = 0
            b.turn = (b.turn or 0) % 4 + 1
            local c = b.cut[b.turn] or b.cut[1] or b.cut[2]
            if c then self:ring(V(c.X, level, c.Z), 9) end
        end
    else
        for _, w in kit.wakes do trail(w, false) end
    end
    if sunk > 0 then kit.bubbles.p.CFrame = F(root.X, level + 0.1, root.Z) end
    b.air = if sunk > 0 then math.max(0.12, (b.air or 1) - dt / 5) else math.min(1, (b.air or 1) + dt / 3)
    rate(kit.bubbles, if sunk > 0 then sunk * 16 * b.air * less else 0)
    -- ---- what stands on the plates runs down
    local wet = b.wet
    for i, f in B.flow do
        local cf = pose[f[2]]
        local d = kit.drips[i]
        if not cf then continue end
        local to = f[3] and pose[f[3]]
        local p = cf.Position
        local low = if to then p:Lerp(to.Position, 0.7) else p - V(0, 0.05 * tall, 0)
        if low.Y < level then
            wet[i] = math.min(1, wet[i] + dt * 5)
            rate(d, 0)
            continue
        end
        local w = wet[i]
        if w <= 0.004 then
            wet[i] = 0
            rate(d, 0)
            continue
        end
        local out = w * f[5] * (if w > 0.18 then 1 else 0.4) -- the last of it drop by drop
        wet[i] = math.max(0, w - out * dt)
        for _, name in f[4] do
            local n = b.index[name]
            wet[n] = math.min(1, wet[n] + out * dt * 0.55 / #f[4])
        end
        local wide = (if f[1] == "Chest" or f[1] == "Hips" then 0.15 elseif f[1] == "Tail" then 0.12 else 0.07) * tall
        d.p.Size = if d.wide ~= wide then V(wide, tall * 0.02, wide * 0.7) else d.p.Size
        d.wide = wide
        d.p.CFrame = F(low)
        rate(d, math.max(2, out * (if f[1] == "Chest" then 190 else 120)) * less)
    end
end

-- bodies: MechActor.live. level(x, z, match): how high the water stands there, or nil.
function B:step(dt: number, bodies: { any }, level: (number, number, any) -> number?)
    self.clock += dt
    if #self.events > 0 then table.clear(self.events) end
    if dt <= 0 then return end
    self.round = (self.round or 0) + 1
    local x, z, wet, high = 0, 0, 0, 0
    for _, a in bodies do
        local loco = a.loco
        local pose = loco and a.ready and loco.pose
        if not pose or not pose.Torso then continue end
        local at = pose.Torso.Position
        local sea = level(at.X, at.Z, a.match)
        local b = self.bodies[loco]
        if not b then
            if not sea then continue end -- dry, and never was in the water
            local kit = self:kit()
            if not kit then continue end
            b = { kit = kit, last = {}, inside = {}, cut = {}, push = {}, wet = {}, index = {}, go = V(0, 0, 0) }
            for i = 1, #LIMBS do b.push[i] = V(0, 0, 0) end
            for i, f in B.flow do b.wet[i], b.index[f[1]] = 0, i end
            self.bodies[loco] = b
        end
        b.round = self.round
        self:body(b, a, dt, sea)
        if sea then x, z, wet, high = x + at.X, z + at.Z, wet + 1, sea end
    end
    if wet > 0 then self.sheet:centre(x / wet, z / wet, high) end
    self.sheet:step(dt)
    if Land.swell ~= self.swell then Land.swell = self.swell end
    for loco, b in self.bodies do
        if b.round ~= self.round then
            rest(b.kit)
            b.kit.used = false
            self.bodies[loco] = nil
        end
    end
end
-- How wet a body is, 0..1, for the paint.
function B:wetness(loco: any): number
    local b = self.bodies[loco]
    if not b then return 0 end
    local sum = 0
    for _, w in b.wet do sum += w end
    return sum / #b.wet
end
function B:Destroy()
    self.folder:Destroy()
    if Land.swell == self.swell then Land.swell = nil end
end
return B
