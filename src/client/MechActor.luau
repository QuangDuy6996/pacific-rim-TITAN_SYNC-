--!strict
-- One body of the game: a converted model where the place holds one (ReplicatedStorage.MechData, local copies only), else the block body of Rig.
-- It has the same face as Rig, so Play, Effects, WaterFx and CameraRig need to know nothing: root, key, tint, x, z, yaw, inside, size, lights, gait, draw, destroy.
-- While the model is being built the block body stands in; nobody waits for it. The server decides everything; here its words become motion.
local Rep = game:GetService("ReplicatedStorage")
local P = script.Parent
local Titan = Rep:WaitForChild("Titan")
local rig = require(P.Rig) :: any
local City = require(P.CityLife) :: any
local AnimMath, Acts, Parts = require(P.AnimMath) :: any, require(P.MechActs) :: any, require(Titan.MechParts) :: any
local Body, Loco, Styles, Moves = require(P.MechBody) :: any, require(P.HeavyLocomotion) :: any, require(P.MechStyles) :: any, require(P.MechMoves) :: any
local Gear, Damage, Wounds, Fx, Sound, Maint = require(P.MechGear) :: any, require(P.MechDamage) :: any, require(P.MechWounds) :: any, require(P.MechFx) :: any, require(P.MechSound) :: any, require(P.MechMaintenance) :: any
local BodyWater = require(P.BodyWater) :: any
local React, Kaiju, Answer, WaterFx = require(P.ReactMoves) :: any, require(P.KaijuReact) :: any, require(P.MechAnswer) :: any, require(P.WaterFx) :: any
local World = require(P.CombatWorld) :: any -- what the fight tells the streets
local Limb, Hide = require(P.LimbDrop) :: any, require(P.KaijuWounds) :: any
local Clinch, Pairs = require(P.Clinch) :: any, require(P.ClinchMoves) :: any -- hands on the other body
local Throw, Clash = require(P.ThrowMoves) :: any, require(P.Clash) :: any -- out of a hold, through the air, into a wall
local Reach = require(P.BlowReach) :: any -- the step into a blow, and where it lands
local Contact = (require(Titan.Impact) :: any)(require(Titan.Config)) -- the line the server writes for every blow
Moves = table.clone(Moves)
for _, more in { require(P.KaijuMoves) :: any, React.moves, Kaiju.moves, Pairs.moves, Throw.moves } do
    for k, m in more do Moves[k] = m end
end
Moves.KDieHeld = Pairs.late(Moves.KDieSide)
Kaiju.rise.KHurlSide, Kaiju.rise.KHurlOver = Kaiju.rise.KFallSide, Kaiju.rise.KFallSide -- both end on the flank
local LET = { Throw = true, Over = true, Ram = true, Shove = true, Topple = true } :: { [string]: boolean } -- how a hold of a machine ends
local HANDS = { Clamp = "HeldClamp", BiteArm = "HeldArm", TailWrap = "HeldTail", CatchClaw = "CatchClaw", JawLock = "JawLock" } :: { [string]: string }
local CLAWS = { Clamp = { "KClamp", "KClampThrow" }, BiteArm = { "KBiteHold", "KBiteThrow" }, TailWrap = { "KTailHold", "KTailThrow" } } :: { [string]: { string } }
local HANGS = { Plasma = true, Blade = true, Rocket = true, DualPilot = true } :: { [string]: boolean } -- these endings keep the foe on its feet until they are over
-- What a pilot holds: "number;kind;until", as the server writes it.
local function caught(text: string?): (string?, string, number)
    local n, kind, till = string.match(text or "", "^(%d+);(%a+);([%d%.]+)$")
    return n, kind or "", tonumber(till) or 0
end
local V = Vector3.new
local SCALE = 27 / 79.299
local FOE_SCALE = SCALE

local M = { scale = SCALE, failed = {} :: { [string]: string }, live = {} :: { any }, queue = 0 }
function M.data(foe: boolean, keyId: number): (Instance?, string?)
    local name = (if foe then Acts.foes else Acts.mechs)[keyId]
    local all = Rep:FindFirstChild("MechData")
    return if all and name and Styles[name] then all:FindFirstChild(name) else nil, name
end
local fx: any, sound: any, water: any -- one set for the whole client
M.level = function(_x: number, _z: number, _match: any): number? return nil end -- how high the water stands at a point, nil on dry land; Play tells
local function shared()
    if not fx then
        fx, sound, water = Fx.new(workspace), Sound.new(workspace, 0.7), BodyWater.new(workspace)
        fx.water = water
    end
    return fx, sound
end
-- What broke in the city since the last frame, heard where it broke.
function M.hear(list: { any })
    if #list == 0 then return end
    local _, s = shared()
    for i, e in list do
        if i <= 4 then s:play(e[1], e[2], e[3], e[4]) end
    end
    table.clear(list)
end
function M.sound(): any
    shared()
    return sound
end
-- A house that still stands close behind somebody who is pushed that way.
local function wall(x: number, z: number, dx: number, dz: number): boolean
    local town = City.active
    if not town then return false end
    for _, h in town.houses do
        if (h.state or 0) < 4 then
            for far = 8, 20, 6 do
                if math.abs(x + dx * far - h.x) < h.w / 2 + 2 and math.abs(z + dz * far - h.z) < h.d / 2 + 2 then return true end
            end
        end
    end
    return false
end
local told = 0
function M.step(dt: number, lite: boolean?)
    if fx then
        told += dt
        if told > 1 then -- a test place shows what was told
            told = 0
            local gate = workspace:FindFirstChild("WorldQA")
            if gate then
                local list = {}
                for k, n in World.counts do table.insert(list, `{k} {n}`) end
                table.sort(list)
                gate:SetAttribute("Told", table.concat(list, ", "))
            end
        end
        fx:step(dt)
        sound:step(dt)
        water.less = lite == true
        water:step(dt, M.live, M.level)
        for _, e in water.events do
            local who = nil
            for _, a in M.live do if a.loco == e.who then who = a end end
            World.tell(e.kind, { sourceId = if who then who.id() else "world", position = e.at, normal = V(0, 1, 0), velocity = V(0, -(e.speed or 0), 0), direction = V(0, if e.kind == "WaterEntry" then -1 else 1, 0), massClass = World.heavy(who and who.name, who and who.size),
                impactClass = World.class(e.force), radius = 4 + 6 * e.force, material = "Water", force = e.force, name = who and who.name })
            if e.kind == "WaterEntry" and e.force > 0.35 then sound:play("StepWet", e.at, math.min(1.3, e.force), 1.1 - 0.2 * math.min(1.5, e.force)) end
        end
    end
end

-- level: 0 for the pilot's own machine, 1 for a foe, 2 for a partner: the engine's budget for local meshes holds no more
function M.new(foe: boolean, keyId: number, tint: number?, level: number?): any
    local block = rig(foe, keyId, tint)
    local data, name = M.data(foe, keyId)
    block.name = name
    if not data or not name or M.failed[name] then
        return block
    end
    local size = if foe then FOE_SCALE * (Acts.grow[keyId] or 1) else SCALE
    local gone = false
    local self: any = { root = block.root, key = keyId, tint = tint, lights = {}, gait = block.gait, x = 0, z = 0, yaw = 0, inside = false, hero = true, size = 1, name = name, foe = foe, ready = false, block = block, tall = 27 }
    local track, trail = AnimMath.trackNew(), AnimMath.trailNew()
    local lastAct, lastHit, lastImpact, lastHp, lastDmg, wait, shown = "", nil :: any, nil :: any, nil :: number?, nil :: string?, nil :: any, false
    local jam = nil :: string? -- the side of the arm that has just fired
    local gunUntil, downed, vented, dashing, clock = -1, false, false, false, 0
    local lastBlow, lastMove = nil :: string?, nil :: string?
    local coming, puffs = 0, 0 -- how long a foe has been on its way without a body
    local fallen, wreck = nil :: any, false -- how this body lies: { name, side }; and whether it lay there as a wreck
    local guarded = false
    local kneeling, knee = nil :: string?, "" -- the side of a broken knee while the body rests on it
    local reach, lastDodge = Reach.new(), nil :: number?
    local clinch, hold, own, ends = Clinch.new(), nil :: any, nil :: any, nil :: any -- hold: a foe has a machine; own: a pilot has a foe; ends: the last blow and what the free hand does meanwhile
    local lastCatch, twist, spin = "", 0, 0 -- twist: how far a foe has turned its back while its tail holds
    local gait: any = { falls = 0, fallX = 0, fallZ = 0, fallPower = 0, fallSide = 1, pace = 0, phase = 0, dirX = 0, dirZ = -1, moving = false, air = false, feet = { [-1] = { x = 0, z = 0, lift = 0 }, [1] = { x = 0, z = 0, lift = 0 } } }

    task.spawn(function()
        M.queue += 1
        local turn = M.queue
        local began = os.clock()
        local ok, body
        local small = not foe and (level or 0) > 0 -- the machines of the others wear smaller pictures
        local try, waited = level or 0, 0
        while try <= 2 do
            ok, body = pcall(Body.build, data, size, try, function() return gone end, if foe and keyId == 3 then Color3.new(0.6, 0.47, 0.5) elseif not foe then Acts.paint[keyId] else nil, small)
            if ok or gone then break end
            warn(`TITAN model {name} level {try}: {body} | held: {Body.held()}`)
            if not small and string.find(tostring(body), "picture") then small = true else try += 1 end -- no room for large pictures: smaller ones, the same shape
            if try > 2 and string.find(tostring(body), "budget") and waited < 40 then -- the bay it comes from has not given its room back yet: a full budget is never the end
                waited += 2
                task.wait(2)
                if gone then break end
                try = level or 0
            end
        end
        if gone or not ok or not body then
            if ok == false and not gone then
                if string.find(tostring(body), "budget") then warn("TITAN model " .. name .. ": no room after " .. waited .. " s") else M.failed[name] = tostring(body) end -- the next match tries again
            end
            self.failed = not ok -- the block body stays after all
            if ok and body then body:Destroy() end
            return
        end
        local loco = Loco.new(body.spec, Styles[name], size, block.x, block.z, -block.yaw)
        body.model.Name = `Titan_{name}`
        self.body, self.loco = body, loco
        self.gear = Gear.new(workspace, loco, false)
        self.damage = Damage.new(loco)
        self.limbs = Limb.new(loco)
        self.hide = if foe and body.spec.skin then Hide.new(workspace, loco, if body.level == 0 then 16 else 9) else nil
        if not foe and loco.rest.Torso then -- what the reactor throws on the chest around it
            local p = Instance.new("Part")
            p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size, p.Parent = true, false, false, false, false, 1, V(0.2, 0.2, 0.2), body.model
            local l = Instance.new("PointLight")
            l.Range, l.Shadows, l.Brightness, l.Parent = 9 * size / SCALE, false, 0, p
            self.core = { p = p, l = l }
        end
        self.wounds = if foe then nil else Wounds.new(workspace, self.damage, if body.level == 0 then 26 else 10)
        if not foe and body.level == 0 then -- water runs off the plates for a while after the sea
            local p, e = Instance.new("Part"), Instance.new("ParticleEmitter")
            p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = "Drip", true, false, false, false, false, 1, V(11, 9, 5) * (size / SCALE)
            e.Texture, e.Color, e.LightEmission, e.Rate = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(Color3.new(0.74, 0.84, 0.88)), 0.1, 0
            e.Size, e.Transparency = NumberSequence.new(0.2, 0.08), NumberSequence.new(0.25, 0.6)
            e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.6, 1), NumberRange.new(0, 1), V(0, -44, 0)
            e.Parent, p.Parent = p, body.model
            self.drip = { p = p, e = e }
        end
        self.bay = Maint.new(loco, function(event: string, d: any) if self.onBay then self.onBay(event, d) end end)
        self.tall = body.spec.high[2] * size
        self.size = self.tall / 27
        self.took = os.clock() - began
        self.turn = turn
        self.gait = gait
        self.root = body.model
        self.ready = true
        table.insert(M.live, self)
        print(string.format("TITAN model %s level %d in %.1f s, %d triangles", name, body.level, self.took, body.triangles))
    end)

    local function play(move: string?, contact: number?, side: string?, rate: number?, from: number?)
        if move and Moves[move] then self.loco:play(Moves[move], contact, side, rate, from) end
    end
    -- The way a blow pushed, in the world: x to the right of the body, z ahead of it, as the server tells it.
    local function toward(b: any): Vector3
        local v = CFrame.Angles(0, self.loco.yaw, 0) * V(b.px, b.py, -b.pz)
        return if v.Magnitude > 0.05 then v.Unit else V(0, -1, 0)
    end
    self.play = play
    -- Who this is for the world: "foe", "mech1", "mech2". A body in the bay fights nobody.
    local fights = false
    function self.id(): string return if foe then "foe" else "mech" .. (self.index or 1) end
    local function tell(kind: string, at: Vector3, way: Vector3, force: number, radius: number, more: any?)
        if not fights then return end -- in the bay nobody listens
        local d: any = { sourceId = self.id(), position = at, direction = way, velocity = way * 14 * force, massClass = World.heavy(name, self.size), impactClass = World.class(force), radius = radius * self.size, force = force, name = name }
        for k, v in more or {} do d[k] = v end
        World.tell(kind, d)
    end
    local lifted = {} :: { [any]: boolean }
    -- Everything after the pose, for a match and for the hangar alike. at: where it stands. light: { reactor, visor, lamps }
    function self.show(pose: any, at: Vector3, dt: number, light: { number }, heal: { [string]: number }?)
        local body, loco, damage = self.body, self.loco, self.damage
        self.gear:hurt(damage:step(dt))
        damage:pose(pose, dt)
        self.limbs:pose(pose, dt)
        body:wound(next(self.limbs.gone) ~= nil)
        body:light(light[1] * damage.reactor, light[2] * damage.visor, light[3] * damage.lamps, light[4])
        local core = self.core
        if core then
            local level = light[1] * damage.reactor
            local heat = Color3.new(Maint.heatColor(level))
            core.p.CFrame = (pose.Turbine or pose.Torso) * CFrame.new(0, 0, -1.6 * size / SCALE)
            core.l.Color = heat:Lerp(Color3.new(0.32, 0.78, 1), math.clamp(light[4] or 0, 0, 1))
            core.l.Brightness = math.clamp(level * level * 3.2, 0, 7)
        end
        body:weapon(math.max(loco.deploy.L, loco.deploy.R))
        self.gear:step(dt)
        self.gear:lamps(body)
        body:show(pose, at)
        if self.wounds then self.wounds:step(pose, dt, heal) end
        if not foe then
            local keep = 1
            if heal then -- in the bay: washed part by part
                local n, sum = 0, 0
                for _, v in heal do n, sum = n + 1, sum + v end
                if n > 0 then keep = 1 - sum / n end
            end
            body:soil(damage.dirt, keep)
            local drip = self.drip
            if drip then
                local wet = if damage.dirt then (damage.dirt.Water or 0) * keep else 0
                drip.p.CFrame = pose.Torso
                local rate = if wet > 0.12 then math.floor(wet * 46) else 0
                if drip.e.Rate ~= rate then drip.e.Rate = rate end
            end
        end
        if not shown then
            shown = true
            body.model.Parent = workspace
            block.root.Parent = nil
        end
        local f, s = shared()
        local down = damage:fallen()
        if down then
            f:wave(down, 16)
            s:play("HitMetal", down, 0.8, 1.2)
        end
        for _, e in self.limbs:events() do
            if e.kind == "tear" then
                s:play(if foe then "TearFlesh" else "TearMetal", e.at, 1, if foe then 1.2 else 1)
                if self.hide then self.hide:tear(e.name) else self.gear:torn(e.name, 9) end
            else
                s:play(if foe then "KaijuFall" else "MechFall", e.at, 0.55 * e.force, 1.3)
                f:wave(e.at, 12 + 14 * e.force)
                if City.active and not World.owned then City.active:hit(V(e.at.X, 2, e.at.Z), V(0, -1, 0), 0.5 * e.force, 5) end
                tell("DetachedPartImpact", e.at, V(0, -1, 0), e.force, 5, { attackType = e.name, material = if foe then "Flesh" else "Metal" })
            end
        end
        if self.hide then
            self.hide.less = self.gear.less
            self.hide.sore.joint = self.sore
            self.hide:step(pose, dt, self.limbs)
        end
        for _, e in loco.events do
            if e.kind == "mark" and e.name == "NextContact" then -- the second and the third of one blow: heard, seen, and felt by the body that takes them
                local hand = pose[if e.side == "L" then "Hand_L" else "Hand_R"].Position
                local to = self.partner and self.partner()
                s:play("HitMetal", hand, 0.7, 1.1)
                f:impact({ ContactPosition = hand, ContactNormal = -(CFrame.Angles(0, loco.yaw, 0).LookVector), ImpactStrength = 1, MaterialType = "Flesh" }, {})
                if to then to:struck("Torso", CFrame.Angles(0, loco.yaw, 0).LookVector, 0.9) end
            elseif e.kind == "mark" then
                s:play(e.name, self.gear:mark(e), 1, if foe then 1.4 else 1)
                if (e.name == "MechFall" or e.name == "KaijuFall") and not Clash.fell(self.match, if foe then "E" else "M" .. (self.index or 1), World.now) then -- the server has not told it itself
                    tell(e.name, V(pose.Torso.Position.X, loco.ground(self.x, self.z), pose.Torso.Position.Z), V(0, -1, 0), 1.2, 12)
                elseif e.name == "WallHit" then
                    tell("WallImpact", pose.Torso.Position, (pose.Torso.Position - V(self.x, pose.Torso.Position.Y, self.z)) + CFrame.Angles(0, loco.yaw, 0).LookVector * -0.2, 1.1, 9)
                elseif e.name == "Scrape" and fallen then
                    local p = pose.Torso.Position
                    local way = V(p.X - self.x, 0, p.Z - self.z)
                    if way.Magnitude > 0.3 then tell("GroundSlide", V(p.X, loco.ground(p.X, p.Z), p.Z), way.Unit, 0.8, 7, { stop = p + way.Unit * 9 }) end
                end
                if City.active and not World.owned and (e.name == "MechFall" or e.name == "KaijuFall" or e.name == "WallHit") then -- the street and the houses feel the weight
                    local p = pose.Torso.Position
                    City.active:hit(V(p.X, math.min(p.Y, 9), p.Z), pose.Torso.Position - V(self.x, p.Y, self.z), if e.name == "KaijuFall" then 1.1 else 0.8, 9 * self.size)
                end
            elseif e.kind == "step" then
                gait.falls += 1
                gait.fallX, gait.fallZ, gait.fallPower, gait.fallSide = e.at.X, e.at.Z, math.clamp(e.force, 0, 1.2), if e.side == -1 then -1 else 1
                s:play("Step", e.at, e.force * (if foe then 0.7 else 0.8))
                if City.active and not World.owned then City.active:tread(e.at.X, e.at.Z, 2.6 * size / SCALE) end
                tell(if e.force > 0.92 then "HeavyStomp" else "FootPlant", e.at, V(0, -1, 0), e.force, 3.4 + 3 * e.force, { eventId = `s{self.id()}:{gait.falls}`, attackType = if gait.air then "Dash" else "Walk" })
            end
        end
        f:events(loco.events, self, true)
        table.clear(loco.events)
        for i = 1, math.min(2, #loco.limbs) do
            local q = loco.limbs[i]
            local g = gait.feet[q.side]
            if q.swing and not lifted[i] then tell("FootLift", q.pos, V(0, 1, 0), 0.3, 3) end
            lifted[i] = q.swing
            g.x, g.z, g.lift = q.pos.X, q.pos.Z, q.up
        end
    end
    function self.reset()
        lastAct, lastHit, lastImpact, lastHp, lastDmg, wait, downed, vented, dashing = "", nil, nil, nil, nil, nil, false, false, false
        lastBlow, lastMove, fallen, wreck, guarded, kneeling, knee, jam = nil, nil, nil, false, false, nil, "", nil
        reach, lastDodge = Reach.new(), nil
        clinch, hold, own, ends, lastCatch, twist, spin = Clinch.new(), nil, nil, nil, "", 0, 0
        if self.ready then
            self.limbs:reset()
            if self.hide then self.hide:reset() end
            self.loco.grips, self.loco.bite, self.loco.coil = {}, nil, nil
            self.loco:stop()
            self.loco.keep.L, self.loco.keep.R = {}, {}
            self.bay:Reset()
        end
    end
    -- told: text from the server (MechParts), or nil. quiet: the state it came with, not a new blow.
    function self.told(text: string?, quiet: boolean): { [string]: number }?
        if text == lastDmg or not self.ready then return nil end
        lastDmg = text
        local t = Parts.unpack(text)
        if not t then return nil end
        local _, fall = self.damage:read(t, quiet)
        return fall
    end

    -- The body this one has to do with: the foe of the match for a machine, the machine it holds for a foe.
    function self.partner(): any?
        local i = if foe then (if hold then hold.i elseif own then own.i else nil) else nil
        for _, a in M.live do
            if a ~= self and a.ready and a.foe ~= foe and (if foe then a.index == i else a.main) then return a.loco end
        end
        return nil
    end
    local function letGoMove() -- a pose that only makes sense with the other body
        local a = self.loco.action
        if a and a.move.held then self.loco:stop() end
    end
    local function strain(at: Vector3)
        local _, s = shared()
        s:play("Strain", at, 1)
        s:play("Scrape", at, 0.8)
    end
    -- A foe has this machine. Returns true in the frame it closes: the blow that came with it is this motion and no other.
    local function heldBy(t: number): boolean
        local e = self.match and self.match.enemy
        local h = if e then Contact.readHold(e.grip) else nil
        local mine = h and h.i == self.index
        if mine and h.state == "HOLD" and (not hold or hold.id ~= "h" .. h.n) and not fallen then
            hold = { id = "h" .. h.n, kind = h.kind, side = if h.side == "" then "R" else h.side, pulls = h.pulls, i = h.i }
            own, kneeling = nil, nil
            play(HANDS[h.kind], nil, hold.side)
            return true
        end
        if hold then
            local state = if mine and "h" .. h.n == hold.id then h.state else "CUT"
            if state == "HOLD" then
                if h.pulls > hold.pulls then
                    hold.pulls = h.pulls
                    self.loco:impact(0.5, if h.pulls % 2 == 1 then "L" else "R")
                    strain(self.loco.pose.Torso.Position)
                end
            else
                hold = nil
                if state == "BROKEN" then play("BreakFree") elseif state == "REVERSED" then play("Reversal", nil, clinch.side) elseif state == "CUT" then letGoMove() end
            end
        end
        return false
    end
    -- This machine has the foe.
    local function holds(m: any, t: number, quiet: boolean)
        if (m.catch or "") ~= lastCatch then
            lastCatch = m.catch or ""
            local n, kind, till = caught(m.catch)
            if n and not quiet and t < till and not LET[kind] then
                own = { id = "c" .. n, kind = kind, side = "R", till = till }
                if HANDS[kind] then play(HANDS[kind]) end
            end
        end
        if own then
            local a, e = self.loco.action, self.match and self.match.enemy
            local other = a and a.move.contact and (not a.move.grab or a.t > (a.move.letgo or math.huge)) -- the hands have something else to do
            if t > own.till or other or m.hp <= 0 or not e or e.hp <= 0 or (e.stun or 0) <= t or fallen or hold then
                own = nil
                letGoMove()
            end
        end
    end

    local function deep(x: number, z: number): number -- how high the water stands over this body's ground
        local sea = Fx.sea and Fx.sea()
        return math.max(WaterFx.waterDepthAt(self.match, x, z), if sea then sea - self.loco.floor.x else 0)
    end
    local function strike(m: any, t: number)
        local act = m.action or ""
        local key = if act == "" then "" else `{act}{m.start}`
        if key ~= lastAct then
            local fresh = act ~= "" and t < (m.when or 0) + 0.12
            if act == "" and lastAct ~= "" and self.loco.action and not self.loco.action.hit and m.pending ~= true and (m.guard or 0) > t then
                self.loco:stop() -- a feint: the server took the blow back
            end
            lastAct = key
            if fresh then
                local move, side = Acts.act(name, act, m.chain, m.lost)
                if act == "Finish" then move, side = Acts.finish(name, m.finish, m.lost) end
                if act == "Pull" and Throw.robot[m.toss or ""] then -- the server has said with the key how this one ends
                    local r = CFrame.Angles(0, self.loco.yaw, 0).RightVector
                    move, side = Throw.robot[m.toss], if (m.tossX or 0) * r.X + (m.tossZ or 0) * r.Z > 0 then "L" else "R"
                    if own then own.kind, own.till = "Hug", (m.when or t) + 0.8 end
                end
                if act == "Gun" and hold and name == "Gipsy" then move = "PointBlank" end
                local form = m.form or "" -- the server has seen how the two stand: a run, a counter, a clinch, a foe on the ground
                if form ~= "" and Moves[form] and (act == "Left" or act == "Right") and not (Contact.legs[form] and deep(m.x, m.z) > 3) then
                    move, side = form, if act == "Left" then "L" else "R"
                end
                local left = (m.when or t) - t
                if act == "Gun" and name == "Gipsy" and self.loco.gear[side or "R"].caster > 0.6 then
                    move = "PlasmaShot" -- the arm is still open from the last one
                end
                if name == "Striker" and (act == "Left" or act == "Right") then
                    self.loco.keep.L.blade, self.loco.keep.R.blade = true, true
                end
                if act == "Gun" then gunUntil, jam = t + 2.4, side or "R" end
                if kneeling then -- from the broken knee
                    if act == "Left" or act == "Right" or act == "Gun" then
                        local arm = if act == "Left" then "L" else "R"
                        if (m.lost or "") == "Arm" .. arm then arm = if arm == "L" then "R" else "L" end
                        move, side = if arm == kneeling then "KneelSwingNear" else "KneelSwingFar", kneeling
                    end
                end
                if fallen then move, side = Answer.ground(fallen.name, act), if act == "Left" then "L" else "R" end
                if move then
                    play(move, Acts.lands(left, Moves[move].contact), side)
                    if (act == "Left" or act == "Right") and not fallen and not kneeling then
                        Reach.aim(reach, self.loco, self.partner(), (m.leg or 100) < 40 or (m.knee or "") ~= "")
                    end
                end
            end
        end
        if gunUntil > 0 and t > gunUntil then
            gunUntil = -1
            local a = self.loco.action
            if a and a.move.name == "PlasmaShot" then play("PlasmaStow", nil, a.side) end
        end
    end
    -- Through the air: the motion that fits the way it flies, and lands when the server's flight ends.
    local function flown(e: any): (string, string, number)
        local look = CFrame.Angles(0, self.loco.yaw, 0)
        local way = V(e.vx, 0, e.vz)
        local name, side, lands = Throw[if foe then "foe" else "mech"](way:Dot(look.RightVector), way:Dot(look.LookVector))
        return name, side, math.clamp((lands or Moves[name].lands) / math.max(0.2, e.air), 0.7, 1.8)
    end
    -- A wall met this body, and the server says where. normal: out of the wall.
    function self.crash(at: Vector3, normal: Vector3, force: number)
        if not self.ready then return end
        local f, s = shared()
        self.loco:struck("Torso", normal, math.min(1.7, 0.6 + 0.8 * force))
        f:wave(V(at.X, 1, at.Z) + normal * 2, 14 + 9 * math.min(force, 1.5))
        s:play(if foe then "KaijuFall" else "WallHit", at, math.min(1, 0.6 + 0.3 * force), if foe then 1.2 else 1)
    end
    local function drawMech(m: any, t: number, dt: number, stamp: number)
        local loco = self.loco
        World.now = t
        if AnimMath.trackStep(track, m.x, m.z, m.yaw, m.step or 0, stamp, t, dt, 15, m.vx, m.vz) then
            loco:place(track.x, track.z, -track.yaw)
        end
        self.x, self.z, self.yaw = track.x, track.z, track.yaw
        local fresh = lastHp == nil
        self.told(m.dmg, fresh)
        local b = if not fresh and m.blow ~= lastBlow then Contact.read(m.blow) else nil
        lastBlow, lastHit, lastHp = m.blow or "", m.hit or 0, m.hp
        self.limbs:tell(m.lost, if b then toward(b) else nil, fresh)
        local stand = m.stand or "STABLE"
        local down = m.hp <= 0 or stand == "FALLING" or stand == "GROUNDED"
        local closes = heldBy(t)
        holds(m, t, fresh)
        local thrown = if down then Clash.last(self.match, "M" .. (self.index or 1), "GrappleThrow", t, 0.5) else nil
        if b then -- one blow: the part that was met goes first, then the motion that fits the way, the strength and the feet
            local way = toward(b)
            local e = self.match and self.match.enemy
            World.blow(b, way, { id = "foe", name = e and Acts.foes[e.kind], size = e and Acts.grow[e.kind] }, { id = self.id(), foe = false })
            local power = math.clamp(b.force / 46, 0.35, 1.5)
            if fallen or stand == "RECOVERING" then
                loco:struck(Answer.zone(b.part), way, power * 0.35)
            else
                if down then b.class = "FALL" end
                local len = math.max(0.05, math.sqrt(way.X ^ 2 + way.Z ^ 2))
                local name, side, soak = Answer.pick(b, {
                    leg = m.leg, last = lastMove, busy = m.pending == true and not down,
                    wet = WaterFx.waterDepthAt(self.match, m.x, m.z) > 1.5, wall = wall(m.x, m.z, way.X / len, way.Z / len),
                })
                if not down and m.knee ~= knee and (m.knee or "") ~= "" then name, side = "KneeBroken", m.knee end
                if (closes or hold) and not down then name = nil end -- it is held: the grip has the body, only the springs answer
                if kneeling and not down and name ~= "KneeBroken" then name = nil end -- it is as low as it gets: only the springs answer
                local rate, from = nil :: number?, nil :: number?
                if name == "Parry" then
                    if m.frame == 2 and (m.lost or "") == "" then name = "BladeParry" end
                    from = Moves[name].contact - 0.06 -- the two arms meet now
                end
                if thrown and down then
                    name, side, rate = flown(thrown)
                    soak = 0.3
                end
                if name then
                    lastMove = name
                    play(name, nil, side, rate, from)
                    kneeling = if name == "KneeBroken" then side else nil
                end
                if down and name then fallen = { name = name, side = side } end
                loco:struck(Answer.zone(b.part), way, power * soak)
            end
        end
        if down and not fallen then -- the state came without its blow: somebody joined late, or two blows in one tick
            local way, side, rate = "FallBackward", "R", nil :: number?
            if thrown and not fresh then way, side, rate = flown(thrown) end
            fallen = { name = way, side = side }
            play(way, nil, side, rate, if fresh or stand == "GROUNDED" and not thrown then Moves[way].long - 0.42 else nil)
        elseif fallen and not down then
            local way, side, from = Answer.rise(fallen.name, fallen.side, { quick = m.quick == true, helped = wreck, armL = (m.lost or "") == "ArmL" or loco.hurt.ArmL > 0.85, armR = (m.lost or "") == "ArmR" or loco.hurt.ArmR > 0.85, leg = m.leg, hp = m.hp / math.max(1, m.max or m.hp) })
            local left = if stand == "RECOVERING" then math.max(0.35, (m.standBy or t) - t) else 0.8
            play(way, nil, side, math.clamp((Moves[way].long - from) / (left + 0.3), 0.9, 2.6), from) -- on its feet when the server gives the controls back
            fallen, lastMove = nil, way
            lastAct = `{m.action}{m.start}`
        end
        if down or m.hp <= 0 then kneeling = nil end
        if kneeling and stand ~= "KNEEL" then
            play("KneeLockRise", nil, kneeling)
            kneeling, lastAct = nil, `{m.action}{m.start}`
        end
        knee = m.knee or ""
        wreck = m.hp <= 0
        if m.hp > 0 then
            strike(m, t)
            if lastImpact ~= nil and m.impact ~= lastImpact and (m.impact or 0) > 0 then
                local b = Contact.read(self.match and self.match.enemy.blow)
                loco:impact(0.9, nil, b ~= nil and b.armor == "WHOLE")
            end
            local guard = (m.guard or 0) > t
            if fallen and guard and not guarded then play(Answer.ground(fallen.name, "Guard"), nil, "R") end
            guarded = guard
            local dash = (m.dash or 0) > t
            if dash and not dashing and stand ~= "RECOVERING" then play("Dash") end
            dashing = dash
            if lastDodge and (m.dodgeAt or 0) ~= lastDodge and not m.pending and not fallen then -- it went past: the body bends out of its way, the eyes stay on the foe
                local r = CFrame.Angles(0, loco.yaw, 0).RightVector
                play("Evade", nil, if (m.vx or 0) * r.X + (m.vz or 0) * r.Z >= 0 then "R" else "L")
            end
            lastDodge = m.dodgeAt or 0
            if m.mode == "Vent" and not vented and not loco.action then play("Vent") end
            self.damage.hot = if (m.od or 0) > t or m.mode == "Vent" then 0 else (m.heat or 0) / 100
            if jam and not loco.action then -- the caster of a broken arm does not close at once after its shot
                if m.pending ~= true and not fallen and not kneeling and self.damage.level[if jam == "L" then "WeaponLeft" else "WeaponRight"] >= 5 then play("WeaponJam", nil, jam) end
                jam = nil
            end
            vented = m.mode == "Vent"
        end
        lastImpact = m.impact or 0
        local speed = math.sqrt(track.vx ^ 2 + track.vz ^ 2)
        gait.pace = math.clamp(speed / 26, 0, 1)
        gait.moving, gait.air = loco.walking, dashing
        if speed > 0.5 then gait.dirX, gait.dirZ = track.vx / speed, track.vz / speed end
        gait.phase = loco.phase * 2 * math.pi
        local want = hold or own
        local act = loco.action
        if not want and act and act.move.finish and act.t > act.move.contact - 0.22 and act.t < act.move.contact + 1.5 and (act.move.name == "PlasmaFinisher" or act.move.name == "OceanFinisher") then
            want = { id = `f{m.start}`, kind = if act.move.name == "PlasmaFinisher" then "Throat" else "ShoulderHold", side = "R" }
        end
        Clinch.mech(clinch, if down then nil else want, dt, loco, self.partner())
        local stepX, stepZ = Reach.step(reach, dt, loco, self.partner(), track.x, track.z, -track.yaw)
        local pose = loco:step(dt, { x = track.x + stepX, z = track.z + stepZ, yaw = -track.yaw, wade = math.clamp(deep(track.x, track.z) / (0.4 * loco.leg), 0, 1), guard = (m.guard or 0) > t and m.hp > 0 and not fallen, wary = if m.hp > 0 and not fallen and (self.near or 999) < 64 then 1 else 0, high = if dashing then 1.3 else Throw.push(loco.action), power = if m.mode == "Critical" or (m.od or 0) > t then 1 else 0 })
        local cell = math.clamp((m.energy or 100) / 100, 0, 1)
        local core = if m.hp <= 0 then 0.12 elseif m.mode == "Critical" or (m.od or 0) > t then 1.35 elseif m.mode == "Lock" then 0.45 else 0.78 + 0.22 * cell
        fights = true
        self.show(pose, V(track.x + stepX, 0, track.z + stepZ), dt, { core, if m.hp <= 0 then 0.1 else 1, if m.hp <= 0 or cell < 0.08 then 0 else 1 })
        fights = false
    end
    local snout: number?, offX: number, offZ: number = nil, 0, 0
    local aloft, rammed, tossed = 0, 0, false
    local lie: Vector3?, settle = nil, 0
    local heading = 0 -- the way it is drawn to face: the server turns a foe in one step, a body of this mass takes its time
    local hurled = false -- thrown through the air: it lies, and gets up, where the server has it and not a body length beyond
    local function drawFoe(e: any, t: number, dt: number, stamp: number)
        local loco = self.loco
        World.now = t
        local ox, oz = trail.x, trail.z
        AnimMath.trailStep(trail, e.x, e.z, e.yaw, e.step or 0, stamp, t, dt)
        if not shown or (trail.x - ox) ^ 2 + (trail.z - oz) ^ 2 > 45 * 45 then
            loco:place(trail.x, trail.z, -trail.yaw)
            offX, offZ, heading = 0, 0, trail.yaw
        end
        local turn = (if hurled then 1.6 elseif settle > 0 then 2.4 else 4.5) * dt
        heading += math.clamp(AnimMath.wrapAngle(trail.yaw - heading), -turn, turn)
        do -- a long snout goes to the armour, not through it; in a hold the server has already made the room
            local x, z, best, pull = 0, 0, math.huge, 7
            local doing = loco.action and loco.action.move.name
            hurled = hurled and (doing == "KHurlSide" or doing == "KHurlOver" or fallen ~= nil or doing == lastMove) and e.hp > 0
            if hurled and loco.pose.Torso then
                if (e.stun or 0) > t + 0.1 or not lie then lie = V(trail.x, 0, trail.z) end -- the server lets it walk before it stands: it gets up first
                x, z, pull, settle = self.x - loco.pose.Torso.X + (lie :: Vector3).X - trail.x, self.z - loco.pose.Torso.Z + (lie :: Vector3).Z - trail.z, 16, 1.6
            elseif not (hold or own or fallen) and e.hp > 0 and e.state ~= "Dive" then
                for _, m in (if self.match then self.match.mechs else {}) :: { any } do
                    local far = (m.x - trail.x) ^ 2 + (m.z - trail.z) ^ 2
                    if m.hp > 0 and far < best then
                        best = far
                        x, z = AnimMath.standOff(trail.x, trail.z, heading, m.x, m.z, snout or 0)
                    end
                end
            elseif fallen or e.hp <= 0 then x, z = offX, offZ end -- it lies where it fell
            local k = 1 - math.exp(-pull * dt)
            local goX, goZ = (x - offX) * k, (z - offZ) * k
            if not hurled then
                lie, settle = nil, if hold or own then 0 else settle - dt
                local slow = if settle > 0 then math.min(1, 9 * dt / math.max(1e-3, math.sqrt(goX * goX + goZ * goZ))) else 1 -- then it walks to its place
                goX, goZ = goX * slow, goZ * slow
            end
            offX += goX
            offZ += goZ
        end
        local atX, atZ = trail.x + offX, trail.z + offZ
        self.x, self.z, self.yaw = atX, atZ, heading
        local fresh = lastHp == nil
        local b = if not fresh and e.blow ~= lastBlow then Contact.read(e.blow) else nil
        lastBlow, lastHit, lastHp = e.blow or "", e.hit or 0, e.hp
        self.limbs:tell(e.lost, if b then toward(b) else nil, fresh)
        if fresh and coming > 0 and e.state == "Chase" and e.hp > 0 then -- here it is
            play("Roar")
            local f, s = shared()
            f:wave(V(atX, 0.2, atZ), 34)
            s:play("MechFall", V(atX, 1, atZ), 0.8, 0.8)
        end
        if b and self.hide and loco.pose.Torso then
            local p = CFrame.new(self.x, 0, self.z) * CFrame.Angles(0, loco.yaw, 0) * V(b.lx * self.size, b.ly * self.size, -b.lz * self.size)
            self.hide:hit(b, loco.pose, p, toward(b))
        end
        local stunned = (e.stun or 0) > t
        do -- it has a machine
            local h = Contact.readHold(e.grip)
            if h and h.state == "HOLD" and (not hold or hold.id ~= "h" .. h.n) and not fallen and not fresh then
                local act = loco.action
                hold = { id = "h" .. h.n, kind = h.kind, side = if h.side ~= "" then h.side elseif act then act.side else "R", pulls = h.pulls, i = h.i, by = h.by }
                own, wait = nil, nil
                play(CLAWS[h.kind][1], nil, hold.side)
            elseif hold then
                local state = if h and "h" .. h.n == hold.id then h.state else "CUT"
                if state == "HOLD" then
                    if h.pulls > hold.pulls then
                        hold.pulls = h.pulls
                        loco:struck("Torso", CFrame.Angles(0, loco.yaw, 0).LookVector * -1, 0.45)
                    end
                    local last = CLAWS[hold.kind][2]
                    if hold.by - t <= Moves[last].contact and not hold.ends then
                        hold.ends = true
                        play(last, math.max(0.06, hold.by - t), hold.side)
                    end
                else
                    hold = nil
                    if state == "BROKEN" or state == "SHOT" then play("KTornOff")
                    elseif state == "REVERSED" then
                        play("KChinPlough")
                        dashing = true -- this is the stagger: no other
                    elseif state == "CUT" then letGoMove() end
                end
            end
            -- or a machine has it
            local n, by, kind, till = nil :: string?, 0, "", 0
            for i, m in (if self.match then self.match.mechs else {}) :: { any } do
                local a, b, c = caught(m.catch)
                if m.action == "Pull" and LET[m.toss or ""] then c = math.max(c, m.when + 0.05) end -- on its way over
                if a and not LET[b] and t < c and stunned and m.hp > 0 then n, by, kind, till = `{i}c{a}`, i, b, c end
            end
            if n and not (own and own.id == n) and lastCatch ~= n and not fallen and not hold and not fresh then
                lastCatch = n
                own = { id = n, kind = kind, side = "R", i = by, till = till }
                play("KHeld")
                dashing = true
            elseif own and (n ~= own.id or fallen or e.hp <= 0 or not (loco.action and loco.action.move.held)) then
                own = nil
                letGoMove()
            end
        end
        do -- off the ground before it flies; or driven back by a shoulder
            local by = if own and self.match then self.match.mechs[own.i] else nil
            tossed = by ~= nil and by.action == "Pull" and LET[by.toss or ""] == true -- arms round its body: the claw it was held by is free
            local k = if by and by.action == "Pull" and (by.toss == "Throw" or by.toss == "Over") then math.clamp((t - by.when + 0.45) / 0.45, 0, 1) else 0
            if k > 0 then
                if loco.action and loco.action.move.name == "KHeld" then play("KLifted") end
                aloft = 0.5 + 5 * k * k
            else
                aloft = math.max(0, aloft - 22 * dt)
            end
            local driven = Clash.last(self.match, "E", "GrappleRelease", t, 0.4)
            if driven and driven.n ~= rammed then
                rammed = driven.n
                if (driven.state == "RAM" or driven.state == "SHOVE") and not fallen and e.hp > 0 and not fresh then
                    play("KDriven")
                    dashing = true
                end
            end
        end
        local thrown = if fallen then nil else Clash.last(self.match, "E", "GrappleThrow", t, 0.5)
        local feet = stunned and (e.fell or 0) > 0 and (e.fell or 0) <= t + 0.2 and (e.fell or 0) > t - 6 -- its balance was broken: this one is a fall
        if b then
            local way = toward(b)
            local by = self.match and self.match.mechs[b.by]
            World.blow(b, way, { id = "mech" .. b.by, name = by and Acts.mechs[by.frame] }, { id = "foe", foe = true }, by and by.lost)
            local power = math.clamp(b.force / 46, 0.35, 1.5)
            if fallen then
                loco:struck(Answer.zone(b.part), way, power * 0.3)
            else
                if b.class == "FALL" and not feet then b.class = "HEAVY" end
                local name, side, soak = Kaiju.pick(b, { last = lastMove, dead = e.hp <= 0, busy = hold ~= nil or wait ~= nil or (loco.action ~= nil and Moves[loco.action.move.name].contact ~= nil and not loco.action.hit) or (e.air or 0) > t })
                if hold and e.hp > 0 or own and b.class ~= "FALL" and b.kind == "Pin" then name = nil end -- both have their hands full
                if e.hp <= 0 and b.kind == "Finish" and self.match and self.match.mechs[b.by] and HANGS[self.match.mechs[b.by].finish] then name = "KDieHeld" end
                local rate = nil :: number?
                if b.class == "FALL" and thrown and e.hp > 0 then
                    name, side, rate = flown(thrown)
                    soak, hurled = 0.2, name == "KHurlSide" or name == "KHurlOver"
                elseif b.kind == "Pull" and loco.action and loco.action.move.name == "KDriven" then
                    name = nil
                end
                if name then
                    lastMove = name
                    wait = if e.hp <= 0 or stunned then nil else wait
                    play(name, nil, side, rate)
                    if e.hp <= 0 or b.class == "FALL" then fallen = { name = name, side = side } end
                    if stunned then dashing = true end
                end
                loco:struck(Answer.zone(b.part), way, power * soak)
            end
        end
        if e.hp <= 0 then
            if not downed then
                downed, wait = true, nil
                if not fallen then
                    fallen = { name = "KDieSide", side = "R" }
                    play("KDieSide", nil, "R", nil, if fresh then Moves.KDieSide.long - 0.42 else nil)
                end
            end
        else
            if downed then
                downed, fallen = false, nil
                loco:stop()
            end
            if stunned and not dashing then -- parried, or held: no blow was told, the arm that struck is thrown back
                dashing, wait = true, nil
                play("Reel", nil, if (loco.action and loco.action.side) == "L" then "R" else "L")
            elseif not stunned and dashing then
                dashing = false
            end
            if fallen and (e.stun or 0) - t < 0.9 then -- on its feet when it can fight again
                local rise = Kaiju.rise[fallen.name] or "Rise"
                play(rise, nil, fallen.side, math.clamp(Moves[rise].long / math.max(0.4, (e.stun or t) - t + 0.7), 1, 2.4))
                fallen, lastMove = nil, rise
            end
            local key = if e.state == "Wind" then `{e.attack}{math.floor((e.untilAt or 0) * 20)}` else ""
            if key ~= lastAct then
                lastAct, wait = key, nil
                if key ~= "" and not stunned then
                    local move = Acts.blow(name, e.attack)
                    if move then wait = { move = move, at = e.untilAt } end
                end
            end
            if wait then
                local later, sec = Acts.when(wait.at - t, Moves[wait.move].contact or 1)
                if later <= 0 then
                    play(wait.move, sec, if loco.sway % 2 > 1 then "L" else "R")
                    wait = nil
                end
            end
        end
        local back = if hold and hold.kind == "TailWrap" and not hold.ends then (if hold.side == "L" then 1.9 else -1.9) else 0
        spin += math.clamp(math.clamp((back - twist) * 7, -4, 4) - spin, -14 * dt, 14 * dt)
        twist = if back == 0 and math.abs(twist) < 0.01 and math.abs(spin) < 0.05 then 0 else twist + spin * dt
        Clinch.foe(clinch, if e.hp > 0 and not fallen then hold or (if tossed then nil else own) else nil, dt, self.partner(), loco)
        local pose = loco:step(dt, { x = atX, z = atZ, yaw = -heading + twist, wade = math.clamp(deep(atX, atZ) / (0.4 * loco.leg), 0, 1), fly = (e.air or 0) > t, high = if (e.air or 0) > t then 14 elseif aloft > 0 then aloft else nil })
        if not snout and pose.Head then -- measured once, with the pose of this very frame: the one before may have stood elsewhere
            local ahead = -(CFrame.new(atX, 0, atZ) * CFrame.Angles(0, loco.yaw, 0)):PointToObjectSpace(pose.Head.Position).Z
            local tip = 0
            for _, q in ipairs(loco.hull.Head or {}) do tip = math.max(tip, -q.Z) end
            snout = 2 + math.max(0, ahead) + tip
        end
        self.damage.reactor = 1
        self.damage.lame = if (e.limp or 0) > t then 0.8 else 0 -- the plates of its legs are gone: it drags one
        self.sore = if (e.tenderUntil or 0) > t and e.hp > 0 then (if e.tender == 3 then "Tail2" else "Shin_L") else nil
        fights = true
        self.show(pose, V(atX, if e.state == "Dive" then -18 else 0, atZ), dt, { 1, 1, if e.hp <= 0 then 0 else 1 })
        fights = false
    end
    -- m: the server's state of this body. t: match time as drawn. stamp: match time of m. Same call as Rig's.
    function self.draw(m: any, t: number, dt: number, lod: number, stamp: number?)
        if not self.ready then
            block.inside = self.inside
            block.draw(m, t, dt, lod, stamp)
            if foe then -- the next foe comes out of a cloud: nobody sees a stand-in, unless it would strike unseen
                coming += dt
                local veil = coming < 8 and not self.failed -- a blow is told by its rings and the warning even then
                local parent = if veil then nil else workspace
                if block.root.Parent ~= parent then block.root.Parent = parent end
                if veil and coming > puffs * 0.45 then
                    puffs += 1
                    shared():wave(V(block.x, 0.2, block.z), 14 + 7 * math.min(puffs, 4))
                end
            end
            self.x, self.z, self.yaw, self.gait, self.lights, self.size = block.x, block.z, block.yaw, block.gait, block.lights, block.size
            return
        end
        if t < clock - 0.5 then self.reset() end -- a replay, or the next match
        clock = t
        self.gear.less = lod >= 2
        if foe then drawFoe(m, t, dt, stamp or t) else drawMech(m, t, dt, stamp or t) end
        self.body:inside(self.inside == true)
    end
    function self.muzzle(action: string): Vector3?
        local own = Acts.beam[name]
        return if self.ready and own and own[action] then self.loco.pose[if self.limbs:has("ArmR") then "Hand_L" else "Hand_R"].Position else nil
    end
    function self.destroy()
        gone = true
        block.destroy()
        local at = table.find(M.live, self)
        if at then table.remove(M.live, at) end
        if self.ready then
            self.ready = false
            if self.wounds then self.wounds:Destroy() end
            if self.hide then self.hide:Destroy() end
            self.bay:Destroy()
            self.gear:Destroy()
            self.body:Destroy()
        end
    end
    return self
end
return M
