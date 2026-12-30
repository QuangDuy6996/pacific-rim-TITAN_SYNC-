--!strict
-- Dust, spray, sparks and sound that belong to a body. Everything is taken from a fixed pool, so a long fight makes nothing new.
local Fx = {}
Fx.__index = Fx
Fx.sea = nil :: (() -> number?)? -- tells how high the water stands on this map, nil on dry land
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function emitter(up: Instance, texture: string, color: Color3, size: { number }, life: number, speed: NumberRange, spread: number, fall: number, light: number): ParticleEmitter
    local e = Instance.new("ParticleEmitter")
    e.Texture, e.Color, e.Enabled, e.LightEmission = texture, ColorSequence.new(color), false, light
    e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size[1]), NumberSequenceKeypoint.new(1, size[2]) })
    e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
    e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration, e.Drag = NumberRange.new(life * 0.6, life), speed, Vector2.new(spread, spread), V(0, fall, 0), 2
    e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-30, 30)
    e.Parent = up
    return e
end

function Fx.new(parent: Instance, less: boolean?): any
    local self: any = setmetatable({ spots = {}, rings = {}, at = 0, ring = 0, less = less }, Fx)
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "MechFx", parent
    self.folder = folder
    for i = 1, 6 do
        local p = Instance.new("Part")
        p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CFrame = V(3, 0.2, 3), 1, true, false, false, false, F(0, -90, 0)
        p.Parent = folder
        local sound = Instance.new("Sound")
        sound.SoundId, sound.RollOffMaxDistance, sound.Volume = "rbxasset://sounds/impact_explosion_03.mp3", 400, 0.5
        sound.Parent = p
        self.spots[i] = {
            part = p, sound = sound,
            dust = emitter(p, SMOKE, C3(150, 146, 138), { 2.2, 8 }, 1.3, NumberRange.new(5, 14), 80, 2, 0),
            spray = emitter(p, SMOKE, C3(215, 235, 240), { 1.4, 5 }, 1.0, NumberRange.new(16, 30), 38, -50, 0.2),
            spark = emitter(p, SPARK, C3(255, 190, 90), { 0.7, 0.1 }, 0.5, NumberRange.new(24, 46), 60, -60, 1),
        }
    end
    for i = 1, 10 do
        local r = Instance.new("Part")
        r.Shape, r.Material, r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch, r.Transparency, r.CFrame = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, true, false, false, false, 1, F(0, -90, 0)
        r.Color, r.CastShadow = C3(225, 240, 245), false
        r.Parent = folder
        self.rings[i] = { part = r, t = 9, long = 1, far = 1, at = V(0, 0, 0) }
    end
    return self
end

-- The height of the water over this point, or nil when it is dry.
local function wetAt(p: Vector3): number?
    local sea = Fx.sea and Fx.sea()
    return if sea and p.Y < sea then sea else nil
end

-- How much of a body meets the ground.
local FALLS = { MechFall = 1, KaijuFall = 1.25, HeadDown = 0.45, WallHit = 0.8, Scrape = 0.3, WaterEntry = 1.2, WaterRise = 0.6 } :: { [string]: number }
-- Shows what happened and returns how hard the ground shook.
function Fx:events(list: { any }, actor: any, quiet: boolean?): number
    local shake = 0
    for _, e in list do
        if e.kind == "step" or e.kind == "skid" then
            self.at = self.at % #self.spots + 1
            local s = self.spots[self.at]
            local wet = wetAt(e.at)
            local y = wet or e.at.Y
            s.part.CFrame = F(e.at.X, y + 0.2, e.at.Z)
            local many = if self.less then 0.4 else 1
            if wet and self.water then -- BodyWater has seen the foot go in
            elseif wet then
                s.spray:Emit(math.floor(26 * e.force * many))
                for k = 0, 1 do
                    self.ring = self.ring % #self.rings + 1
                    local r = self.rings[self.ring]
                    r.t, r.long, r.far, r.at = -k * 0.22, 1.6, 26 * e.force, V(e.at.X, y + 0.05, e.at.Z)
                end
            else
                s.dust:Emit(math.floor((if e.kind == "skid" then 34 else 16) * e.force * many))
                if e.kind == "skid" then s.spark:Emit(math.floor(10 * e.force * many)) end
            end
            s.sound.PlaybackSpeed = (if wet then 0.85 elseif e.kind == "skid" then 0.36 else 0.5) + math.random() * 0.1 - 0.06 * e.force
            s.sound.Volume = 0.22 + 0.3 * e.force
            if not quiet then s.sound:Play() end
            shake = math.max(shake, e.force)
        elseif e.kind == "mark" and FALLS[e.name] then -- a whole body, or its head, comes down
            local pose, big = actor.loco.pose, FALLS[e.name] * (actor.size or 1)
            local cf = pose[if e.name == "HeadDown" then "Head" else "Torso"]
            local foot = actor.loco.floor.x
            local sea = Fx.sea and Fx.sea()
            local wet = if e.name == "WaterEntry" or e.name == "WaterRise" then math.max(sea or foot, foot) elseif sea and foot < sea then sea else nil
            local y = wet or foot
            for k = 1, if big > 0.7 and not self.less then 3 else 1 do -- along the length of the body
                self.at = self.at % #self.spots + 1
                local s = self.spots[self.at]
                local p = if k == 2 and pose.Pelvis then pose.Pelvis.Position elseif k == 3 and pose.Head then pose.Head.Position else cf.Position
                s.part.CFrame = F(p.X, y + 0.2, p.Z)
                if wet and self.water then
                    if k == 1 then self.water:splash(V(p.X, wet, p.Z), 1.6 * big) end
                else
                    s[if wet then "spray" else "dust"]:Emit(math.floor((if wet then 60 else 34) * big * (if self.less then 0.4 else 1)))
                end
                if e.name == "Scrape" or e.name == "WallHit" then s.spark:Emit(if self.less then 6 else 18) end
            end
            if e.name ~= "Scrape" then self:wave(V(cf.X, y + 0.1, cf.Z), 38 * big) end
            shake = math.max(shake, 2.6 * big)
        elseif e.kind == "mark" and (e.name == "GroundSlam" or e.name == "KneePlant" or e.name == "HandPlant") then
            local pose, k = actor.loco.pose, if e.side == "L" then "_L" else "_R"
            local cf = pose[(if e.name == "KneePlant" then "Shin" elseif e.move == "Stomp" then "Foot" else "Hand") .. k] or pose.Torso
            local wet = wetAt(cf.Position * V(1, 0, 1))
            local y = wet or actor.loco.floor.x
            self.at = self.at % #self.spots + 1
            local s = self.spots[self.at]
            s.part.CFrame = F(cf.X, y + 0.2, cf.Z)
            local many = (if self.less then 0.4 else 1) * (if e.name == "GroundSlam" then 2 else 1)
            s[if wet then "spray" else "dust"]:Emit(math.floor(22 * many))
            self:wave(V(cf.X, y + 0.1, cf.Z), if e.name == "GroundSlam" then 34 else 20)
            shake = math.max(shake, 1.8)
        elseif e.kind == "contact" and not quiet then
            local pose, k = actor.loco.pose, if e.side == "L" then "_L" else "_R"
            local hand = pose["Hand" .. k]
            if hand then
                self.at = self.at % #self.spots + 1
                local s = self.spots[self.at]
                s.part.CFrame = F(hand.Position)
                s.spark:Emit(if self.less then 8 else 26)
                s.dust:Emit(5)
                s.sound.PlaybackSpeed, s.sound.Volume = 0.8 + math.random() * 0.1, 0.6
                s.sound:Play()
            end
            shake = math.max(shake, 1.6)
        end
    end
    return shake
end

function Fx:wave(at: Vector3, far: number)
    local wet = wetAt(at)
    if wet and self.water then
        self.water:ring(V(at.X, wet, at.Z), far)
        return
    end
    self.ring = self.ring % #self.rings + 1
    local r = self.rings[self.ring]
    r.t, r.long, r.far, r.at = 0, if wet then 1.5 else 0.7, far, if wet then V(at.X, wet + 0.06, at.Z) else at
end
-- A blow that the server confirmed. what: MechImpact.attacks. A cut throws its sparks along the blade, a blow back along its own way.
function Fx:impact(e: any, what: any)
    self.at = self.at % #self.spots + 1
    local s = self.spots[self.at]
    local out = e.ContactNormal
    local way = if what.cut and e.RelativeVelocity then (e.RelativeVelocity.Unit + out).Unit else out
    s.part.CFrame = F(e.ContactPosition, e.ContactPosition + way) * CFrame.Angles(-math.pi / 2, 0, 0) -- the emitters throw along the top side
    local many = (if self.less then 0.4 else 1) * (0.5 + e.ImpactStrength)
    s.spark:Emit(math.floor((if e.MaterialType == "Metal" or what.cut then 30 else 10) * many))
    s.dust:Emit(math.floor(6 * many))
    if e.MaterialType == "Flesh" then s.spray:Emit(math.floor(5 * many)) end
end

function Fx:step(dt: number)
    for _, r in self.rings do
        if r.t < r.long then
            r.t += dt
            local k = math.clamp(r.t / r.long, 0, 1)
            if r.t >= r.long then
                r.part.CFrame, r.part.Transparency = F(0, -90, 0), 1
            elseif r.t > 0 then
                local d = 3 + r.far * (1 - (1 - k) ^ 2)
                r.part.Size = V(0.06, d, d)
                r.part.CFrame = F(r.at) * CFrame.Angles(0, 0, math.pi / 2)
                r.part.Transparency = 0.72 + 0.28 * k
            end
        end
    end
end
function Fx:Destroy()
    self.folder:Destroy()
end
return Fx
