--!strict
-- What comes out of the weapons: flames at the elbow, the charge in the palm, the beam, missiles, steam, the trail of a blade.
-- All of it follows the engine's numbers (loco.gear) and the points measured on the model (spec.sockets). One set belongs to one body and is reused.
local G = {}
G.__index = G
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local SMOKE, FIRE, SPARK = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local FAR = F(0, -200, 0)

local function part(up: Instance, name: string, size: Vector3, color: Color3?, shape: Enum.PartType?): BasePart
    local p = Instance.new("Part")
    p.Name, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame = name, size, true, false, false, false, false, FAR
    p.Material, p.Transparency = Enum.Material.Neon, if color then 0 else 1
    if color then p.Color = color end
    if shape then p.Shape = shape end
    p.Parent = up
    return p
end
local function points(list: { { number } }): NumberSequence
    local k = {}
    for _, p in list do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2])) end
    return NumberSequence.new(k)
end
local function jet(up: Instance, texture: string, a: Color3, b: Color3, size: NumberSequence, clear: NumberSequence, life: number, speed: number, spread: number, light: number): ParticleEmitter
    local e = Instance.new("ParticleEmitter")
    e.Texture, e.Color, e.Size, e.Transparency = texture, ColorSequence.new(a, b), size, clear
    e.Lifetime, e.Speed, e.SpreadAngle, e.LightEmission, e.EmissionDirection = NumberRange.new(life * 0.7, life), NumberRange.new(speed * 0.8, speed), Vector2.new(spread, spread), light, Enum.NormalId.Front
    e.Rotation, e.RotSpeed, e.Enabled, e.Drag, e.LockedToPart = NumberRange.new(0, 360), NumberRange.new(-120, 120), false, 1, false
    e.Parent = up
    return e
end

local function yaw(a: number, side: number): Vector3 -- ahead of the body, a little aside
    return V(-math.sin(a + side), 0, -math.cos(a + side))
end

-- less: reduced effects.
function G.new(parent: Instance, loco: any, less: boolean?): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "MechGear", parent
    local self: any = setmetatable({ folder = folder, loco = loco, less = less == true, jets = {}, palm = {}, rounds = {}, at = 0, steam = {}, cut = {}, clock = 0, shots = 0, target = nil }, G)
    local s = loco.scale
    self.sockets = {}
    for joint, rows in loco.spec.sockets or {} do
        local mine = {}
        for _, r in rows do
            local p, d = V(r[1], r[2], r[3]) * s - loco.rest[joint], V(r[4], r[5], r[6]).Unit
            table.insert(mine, { F(p, p + d), r[7] * s })
        end
        self.sockets[joint] = mine
        if string.sub(joint, 1, 6) == "Engine" then
            local mid = V(0, 0, 0)
            local dir = V(0, 0, 0)
            for _, m in mine do mid += m[1].Position / #mine dir += m[1].LookVector / #mine end
            local p = part(folder, joint, V(1.6, 1.6, 0.2))
            local lamp = Instance.new("PointLight")
            lamp.Color, lamp.Range, lamp.Brightness, lamp.Parent = C3(255, 140, 50), 26, 0, p
            table.insert(self.jets, { joint = joint, side = string.sub(joint, -1), off = F(mid, mid + dir), part = p, lamp = lamp,
                core = jet(p, FIRE, C3(255, 246, 225), C3(255, 190, 90), points({ { 0, 0.9 }, { 0.5, 0.75 }, { 1, 0.15 } }), points({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }), 0.14, 46, 5, 1),
                fire = jet(p, FIRE, C3(255, 160, 50), C3(220, 50, 12), points({ { 0, 1.1 }, { 0.4, 1.9 }, { 1, 0.6 } }), points({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }), 0.26, 40, 9, 0.9),
                smoke = jet(p, SMOKE, C3(150, 146, 142), C3(90, 90, 94), points({ { 0, 1.4 }, { 1, 5 } }), points({ { 0, 1 }, { 0.2, 0.78 }, { 1, 1 } }), 1.1, 20, 14, 0),
            })
        elseif string.sub(joint, 1, 6) == "Caster" then
            local ball = part(folder, joint, V(1, 1, 1), C3(70, 170, 255), Enum.PartType.Ball)
            local heart = part(folder, joint .. "Heart", V(1, 1, 1), C3(215, 240, 255), Enum.PartType.Ball)
            local beam = part(folder, joint .. "Beam", V(1, 1, 1), C3(60, 160, 255), Enum.PartType.Cylinder)
            local line = part(folder, joint .. "Line", V(1, 1, 1), C3(225, 245, 255), Enum.PartType.Cylinder)
            local lamp = Instance.new("PointLight")
            lamp.Color, lamp.Range, lamp.Brightness, lamp.Parent = C3(80, 170, 255), 34, 0, ball
            self.palm[string.sub(joint, -1)] = { joint = joint, ball = ball, heart = heart, beam = beam, line = line, lamp = lamp, wide = mine[1][2], off = mine[1][1] }
        end
    end
    for i = 1, 8 do
        local p = part(folder, "Round" .. i, V(0.32, 0.32, 1.5), C3(120, 122, 126))
        p.Material = Enum.Material.Metal
        local a, b = Instance.new("Attachment"), Instance.new("Attachment")
        a.Position, b.Position, a.Parent, b.Parent = V(0.22, 0, 0.7), V(-0.22, 0, 0.7), p, p
        local t = Instance.new("Trail")
        t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.FaceCamera, t.Enabled = a, b, 0.4, 0.5, true, false
        t.Color, t.Transparency, t.WidthScale = ColorSequence.new(C3(255, 210, 150), C3(130, 130, 134)), points({ { 0, 0.15 }, { 1, 1 } }), points({ { 0, 1 }, { 1, 3.5 } })
        t.Parent = p
        self.rounds[i] = { part = p, trail = t, t = 9 }
    end
    for i = 1, 6 do
        local p = part(folder, "Steam" .. i, V(0.6, 0.6, 0.2))
        self.steam[i] = { part = p, puff = jet(p, SMOKE, C3(225, 228, 232), C3(180, 184, 190), points({ { 0, 0.5 }, { 1, 3.4 } }), points({ { 0, 0.5 }, { 1, 1 } }), 0.9, 16, 16, 0.1), spark = jet(p, SPARK, C3(255, 210, 130), C3(255, 120, 40), points({ { 0, 0.5 }, { 1, 0 } }), points({ { 0, 0 }, { 1, 0.6 } }), 0.45, 30, 45, 1),
            fluid = jet(p, SMOKE, C3(60, 42, 26), C3(40, 28, 18), points({ { 0, 0.3 }, { 1, 0.7 } }), points({ { 0, 0.25 }, { 1, 1 } }), 0.8, 7, 24, 0) }
        self.steam[i].fluid.Acceleration, self.steam[i].spark.Acceleration = V(0, -40, 0), V(0, -50, 0)
    end
    for _, k in { "L", "R" } do
        local hilt, tip = "Sword_" .. k, "Sword8_" .. k
        if not loco.rest[tip] then hilt, tip = "Forearm_" .. k, "Blade_" .. k end
        if loco.rest[tip] then
            local p = part(folder, "Cut" .. k, V(0.2, 0.2, 0.2))
            local a, b = Instance.new("Attachment"), Instance.new("Attachment")
            a.Parent, b.Parent = p, p
            local t = Instance.new("Trail")
            t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.Enabled = a, b, 0.16, 0.6, false
            t.Color, t.Transparency = ColorSequence.new(C3(225, 238, 255)), points({ { 0, 0.72 }, { 1, 1 } })
            t.Parent = p
            self.cut[k] = { part = p, a = a, b = b, trail = t, hilt = hilt, tip = tip, on = 0 }
        end
    end
    return self
end
function G:where(joint: string, i: number): (CFrame, boolean)
    local cf, rows = self.loco.pose[joint], self.sockets[joint]
    if not cf then return FAR, false end
    if rows then return cf * rows[(i - 1) % #rows + 1][1], true end
    return cf, true
end
function G:puff(cf: CFrame, kind: string, many: number)
    self.at = self.at % #self.steam + 1
    local s = self.steam[self.at]
    s.part.CFrame = cf
    s[kind]:Emit(math.max(1, math.floor(many * (if self.less then 0.4 else 1))))
end
-- One mark of the engine. Returns the place it belongs to, for the sound.
function G:mark(e: any): Vector3
    local k = "_" .. (e.side or "R")
    local name = e.name
    local pose = self.loco.pose
    local at = (pose["Hand" .. k] or pose.Torso).Position
    if name == "MissileFire" then
        self.shots += 1
        local n = self.shots
        local cf, ok = self:where(if n % 2 == 0 then "Rack_L" else "Rack_R", n // 2 * 3 + n % 2 + 1)
        if ok then
            local r = self.rounds[(n - 1) % #self.rounds + 1]
            r.t, r.from, r.dir, r.side = 0, cf.Position, cf.LookVector, math.random() * 0.24 - 0.12
            r.part.CFrame = cf
            r.trail:Clear()
            r.trail.Enabled = true
            self:puff(cf, "puff", 8)
            at = cf.Position
        end
    elseif name == "Vent" or name == "ThrustOut" or name == "PlasmaEnd" or name == "Overheat" then
        local move = tostring(e.move)
        local list = if move == "Missiles" or move == "ChestBarrage" then { "Rack_L", "Rack_R" } elseif string.find(move, "Plasma") then { "Caster" .. k } else { "EngineA" .. k, "EngineB" .. k }
        for i, j in list do
            local cf, ok = self:where(j, i * 3)
            if ok and self.sockets[j] then
                self:puff(cf, "puff", 14)
                at = cf.Position
            else
                self:puff(F(at, at + V(0, 1, 0)), "puff", 10)
            end
        end
    elseif name == "Jam" or name == "Deflect" or name == "BladeLock" then
        local j = pose["Forearm" .. k]
        if j then self:puff(F(at, at + V(0, 1, 0)), "spark", if name == "BladeLock" then 5 else 22) end
    elseif name == "CannonFire" then
        local cf = pose["Barrel" .. k] or pose["Shoulder" .. k]
        if cf then
            self:puff(F(cf.Position, cf.Position - cf.UpVector), "spark", 26)
            self:puff(cf, "puff", 18)
            at = cf.Position
        end
    elseif name == "BladeSwing" and self.cut[e.side] then
        self.cut[e.side].on = 0.32
    elseif name == "PanelUnlock" or name == "PanelLock" or name == "PistonFire" or name == "Servo" then
        at = (pose["Forearm" .. k] or pose.Torso).Position
    elseif name == "ChestLamps" or name == "RackLock" then
        at = pose.Torso.Position
    end
    return at
end
-- What a broken part throws out: { joint, kind, strength } from MechDamage.
function G:hurt(list: { any })
    for _, s in list do
        local cf = self.loco.pose[s.joint]
        if cf then
            local kind = if s.kind == "Spark" then "spark" elseif s.kind == "Fluid" then "fluid" else "puff"
            local way = V(math.random() - 0.5, 0.6, math.random() - 0.5)
            if s.off then
                cf *= s.off
                way = cf.LookVector + way * 0.5 -- out of the wound
            end
            self:puff(F(cf.Position, cf.Position + way), kind, 4 + 12 * s.strength)
        end
    end
end
-- A shoulder without its arm: cut lines whip out sparks and oil for a while, in fits.
function G:torn(name: string, seconds: number)
    self.open = { joint = if string.sub(name, -1) == "L" then "Shoulder_L" else "Shoulder_R", side = if string.sub(name, -1) == "L" then -1 else 1, t = seconds, next = 0 }
end
function G:step(dt: number)
    self.clock += dt
    local w = self.open
    if w and w.t > 0 then
        w.t -= dt
        w.next -= dt
        local cf = self.loco.pose[w.joint] or self.loco.pose.Torso
        if w.next <= 0 and cf then
            w.next = 0.05 + 0.4 * math.random() * (1.4 - math.min(1, w.t / 5))
            local at = cf.Position
            local out = cf:VectorToWorldSpace(V(w.side, -0.1 + 0.5 * math.random(), 0.6 * math.random() - 0.3))
            self:puff(F(at + out * 1.2, at + out * 3), if math.random() < 0.6 then "spark" else "fluid", 8 + 14 * math.min(1, w.t / 5))
            if math.random() < 0.3 then self:puff(F(at + out, at + out + V(0, 2, 0)), "puff", 5) end
        end
    end
    local pose, gear = self.loco.pose, self.loco.gear
    local flick = 0.86 + 0.28 * math.random()
    local many = if self.less then 0.4 else 1
    for _, j in self.jets do
        local a = gear[j.side].thrust
        local on = a > 0.03 and dt > 0
        local cf = pose[j.joint]
        if cf then j.part.CFrame = cf * j.off end
        j.core.Enabled, j.fire.Enabled, j.smoke.Enabled = on, on and a > 0.15, on and a > 0.6 and not self.less
        if on then
            j.core.Rate, j.fire.Rate, j.smoke.Rate = 90 * many, 130 * a * many, 16
            j.core.Speed, j.fire.Speed = NumberRange.new(8 + 40 * a), NumberRange.new(6 + 38 * a)
        end
        j.lamp.Brightness = a * 6 * flick
    end
    for k, p in self.palm do
        local g, cf = gear[k], pose[p.joint]
        local charge, beam = g.charge, g.beam
        if cf and charge > 0.03 then
            local at = cf * p.off
            local r = p.wide * 2 * (0.4 + 1.5 * charge) * flick
            p.ball.Size, p.ball.CFrame, p.ball.Transparency = V(r, r, r) * 1.35, F(at.Position), 0.62
            p.heart.Size, p.heart.CFrame = V(r, r, r) * 0.7, F(at.Position)
        elseif p.ball.CFrame.Y > -100 then
            p.ball.CFrame, p.heart.CFrame = FAR, FAR
        end
        if cf and beam > 0.03 then
            local at = cf * p.off
            local goal = self.target or (at.Position + at.LookVector * 75)
            local way = goal - at.Position
            if way.Unit:Dot(at.LookVector) < 0.8 then way = at.LookVector * way.Magnitude end -- a beam leaves its own barrel, always
            local w = p.wide * 2 * beam * flick
            local mid = F(at.Position + way / 2, at.Position + way) * CFrame.Angles(0, math.pi / 2, 0)
            p.beam.Size, p.beam.CFrame, p.beam.Transparency = V(way.Magnitude, w * 2.1, w * 2.1), mid, 0.6
            p.line.Size, p.line.CFrame = V(way.Magnitude, w * 0.8, w * 0.8), mid
        elseif p.beam.CFrame.Y > -100 then
            p.beam.CFrame, p.line.CFrame = FAR, FAR
        end
        p.lamp.Brightness = (charge * 2 + beam * 8) * flick
    end
    for _, r in self.rounds do
        if r.t < 1.6 then
            r.t += dt
            if r.t >= 1.6 then
                r.trail.Enabled, r.part.CFrame = false, FAR
            else
                local t = r.t
                local ahead = if self.target then self.target - r.from else yaw(self.loco.yaw, r.side)
                ahead = V(ahead.X, ahead.Y * (if self.target then 1 else 0), ahead.Z).Unit
                local p = r.from + r.dir * 24 * t + ahead * 70 * t * t + V(0, 3 * math.sin(math.min(1, t) * math.pi), 0)
                local old = r.part.Position
                if self.target and (p - r.from):Dot(ahead) > (self.target - r.from):Dot(ahead) then
                    self:puff(F(self.target, r.from), "spark", 12)
                    self:puff(F(self.target, r.from), "puff", 8)
                    r.t, r.trail.Enabled, r.part.CFrame = 9, false, FAR
                elseif (p - old).Magnitude > 0.01 then
                    r.part.CFrame = F(p, p + (p - old))
                end
            end
        end
    end
    for _, c in self.cut do
        local a, b = pose[c.hilt], pose[c.tip]
        if a and b then
            c.part.CFrame = F(b.Position)
            c.a.WorldPosition, c.b.WorldPosition = a.Position:Lerp(b.Position, 0.35), b.Position
        end
        c.on = math.max(0, c.on - dt)
        c.trail.Enabled = c.on > 0 and not self.less
    end
end
-- Lamps on the model itself: Thrust, Plasma and Tube of each arm. body: MechBody.
function G:lamps(body: any)
    local g = self.loco.gear
    for _, k in { "L", "R" } do
        local a = g[k]
        body:glow("Thrust_" .. k, math.clamp(0.06 + a.thrust + a.hot * 0.9, 0, 1), a.thrust)
        body:glow("Plasma_" .. k, math.clamp(0.05 + a.charge + a.beam, 0, 1), a.beam)
        body:glow("Tube_" .. k, g.tube, 0)
    end
end
function G:Destroy()
    self.folder:Destroy()
    table.clear(self.jets)
    table.clear(self.palm)
    table.clear(self.rounds)
end
return G
