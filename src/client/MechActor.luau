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
Moves = table.clone(Moves)
for k, m in require(P.KaijuMoves) :: any do Moves[k] = m end
local V = Vector3.new
local SCALE = 27 / 79.299
local FOE_SCALE = SCALE

local M = { scale = SCALE, failed = {} :: { [string]: string }, live = {} :: { any }, queue = 0 }
function M.data(foe: boolean, keyId: number): (Instance?, string?)
    local name = (if foe then Acts.foes else Acts.mechs)[keyId]
    local all = Rep:FindFirstChild("MechData")
    return if all and name and Styles[name] then all:FindFirstChild(name) else nil, name
end
local fx: any, sound: any -- one set for the whole client
local function shared()
    if not fx then
        fx, sound = Fx.new(workspace), Sound.new(workspace, 0.7)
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
function M.step(dt: number)
    if fx then
        fx:step(dt)
        sound:step(dt)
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
    local gunUntil, downed, vented, dashing, clock = -1, false, false, false, 0
    local fell = 0
    local gait: any = { falls = 0, fallX = 0, fallZ = 0, fallPower = 0, fallSide = 1, pace = 0, phase = 0, dirX = 0, dirZ = -1, moving = false, air = false, feet = { [-1] = { x = 0, z = 0, lift = 0 }, [1] = { x = 0, z = 0, lift = 0 } } }

    task.spawn(function()
        M.queue += 1
        local turn = M.queue
        local began = os.clock()
        local ok, body
        local small = not foe and (level or 0) > 0 -- the machines of the others wear smaller pictures
        for try = level or 0, 2 do
            ok, body = pcall(Body.build, data, size, try, function() return gone end, if foe and keyId == 3 then Color3.new(0.6, 0.47, 0.5) else nil, small)
            if ok or gone then break end
            warn(`TITAN model {name} level {try}: {body}`)
        end
        if gone or not body then
            if ok == false then M.failed[name] = tostring(body) end
            if ok and body then body:Destroy() end
            return
        end
        local loco = Loco.new(body.spec, Styles[name], size, block.x, block.z, -block.yaw)
        body.model.Name = `Titan_{name}`
        self.body, self.loco = body, loco
        self.gear = Gear.new(workspace, loco, false)
        self.damage = Damage.new(loco)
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

    local function play(move: string?, contact: number?, side: string?)
        if move and Moves[move] then self.loco:play(Moves[move], contact, side) end
    end
    self.play = play
    -- Everything after the pose, for a match and for the hangar alike. at: where it stands. light: { reactor, visor, lamps }
    function self.show(pose: any, at: Vector3, dt: number, light: { number }, heal: { [string]: number }?)
        local body, loco, damage = self.body, self.loco, self.damage
        self.gear:hurt(damage:step(dt))
        damage:pose(pose, dt)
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
        for _, e in loco.events do
            if e.kind == "mark" then
                s:play(e.name, self.gear:mark(e), 1, if foe then 1.4 else 1)
            elseif e.kind == "step" then
                gait.falls += 1
                gait.fallX, gait.fallZ, gait.fallPower, gait.fallSide = e.at.X, e.at.Z, math.clamp(e.force, 0, 1.2), if e.side == -1 then -1 else 1
                s:play("Step", e.at, e.force * (if foe then 0.7 else 0.8))
                if City.active then City.active:tread(e.at.X, e.at.Z, 2.6 * size / SCALE) end
            end
        end
        f:events(loco.events, self, true)
        table.clear(loco.events)
        for i = 1, math.min(2, #loco.limbs) do
            local q = loco.limbs[i]
            local g = gait.feet[q.side]
            g.x, g.z, g.lift = q.pos.X, q.pos.Z, q.up
        end
    end
    function self.reset()
        lastAct, lastHit, lastImpact, lastHp, lastDmg, wait, downed, vented, dashing = "", nil, nil, nil, nil, nil, false, false, false
        if self.ready then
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
                local move, side = Acts.act(name, act, m.chain)
                local left = (m.when or t) - t
                if act == "Gun" and name == "Gipsy" and self.loco.gear.R.caster > 0.6 then
                    move = "PlasmaShot" -- the arm is still open from the last one
                end
                if name == "Striker" and (act == "Left" or act == "Right") then
                    self.loco.keep.L.blade, self.loco.keep.R.blade = true, true
                end
                if act == "Gun" then gunUntil = t + 2.4 end
                if move then
                    local _, sec = Acts.when(left, Moves[move].contact or left)
                    play(move, math.max(0.06, if left < sec then left else sec), side)
                end
            end
        end
        if gunUntil > 0 and t > gunUntil then
            gunUntil = -1
            local a = self.loco.action
            if a and a.move.name == "PlasmaShot" then play("PlasmaStow", nil, a.side) end
        end
    end
    local function drawMech(m: any, t: number, dt: number, stamp: number)
        local loco = self.loco
        if AnimMath.trackStep(track, m.x, m.z, m.yaw, m.step or 0, stamp, t, dt, 15, m.vx, m.vz) then
            loco:place(track.x, track.z, -track.yaw)
        end
        self.x, self.z, self.yaw = track.x, track.z, track.yaw
        local fall = self.told(m.dmg, lastHp == nil)
        local hurt = lastHit ~= nil and m.hit ~= lastHit and (m.hit or 0) > 0
        local lost = math.max(0, (lastHp or m.hp) - m.hp)
        lastHit, lastHp = m.hit or 0, m.hp
        if m.hp <= 0 then
            if not downed then
                downed = true
                play("Knockdown")
            end
        elseif downed then
            downed, lastAct = false, `{m.action}{m.start}`
            play("GetUp")
        else
            if hurt then
                local zone, part = Acts.zone(fall)
                local side = if part and string.find(part, "Left") then 1 elseif part and string.find(part, "Right") then -1 else 0
                local power = math.clamp(0.3 + lost / 60, 0.3, 1.5) * (if (m.guard or 0) > t then 0.45 else 1)
                loco:struck(zone, (CFrame.Angles(0, loco.yaw, 0) * V(side * 0.5, -0.1, 1)).Unit, power)
                if power > 0.95 and not loco.action then play("Recover", nil, if side > 0 then "L" else "R") end
            end
            strike(m, t)
            if lastImpact ~= nil and m.impact ~= lastImpact and (m.impact or 0) > 0 then loco:impact(0.9) end
            local dash = (m.dash or 0) > t
            if dash and not dashing then play("Dash") end
            dashing = dash
            if m.mode == "Vent" and not vented and not loco.action then play("Vent") end
            vented = m.mode == "Vent"
        end
        lastImpact = m.impact or 0
        local speed = math.sqrt(track.vx ^ 2 + track.vz ^ 2)
        gait.pace = math.clamp(speed / 26, 0, 1)
        gait.moving, gait.air = loco.walking, dashing
        if speed > 0.5 then gait.dirX, gait.dirZ = track.vx / speed, track.vz / speed end
        gait.phase = loco.phase * 2 * math.pi
        local pose = loco:step(dt, { x = track.x, z = track.z, yaw = -track.yaw, guard = (m.guard or 0) > t and m.hp > 0, wary = if m.hp > 0 and (self.near or 999) < 64 then 1 else 0, high = if dashing then 1.3 else 0, power = if m.mode == "Critical" or (m.od or 0) > t then 1 else 0 })
        local cell = math.clamp((m.energy or 100) / 100, 0, 1)
        local core = if m.hp <= 0 then 0.12 elseif m.mode == "Critical" or (m.od or 0) > t then 1.35 elseif m.mode == "Lock" then 0.45 else 0.78 + 0.22 * cell
        self.show(pose, V(track.x, 0, track.z), dt, { core, if m.hp <= 0 then 0.1 else 1, if m.hp <= 0 or cell < 0.08 then 0 else 1 })
    end
    local function drawFoe(e: any, t: number, dt: number, stamp: number)
        local loco = self.loco
        local ox, oz = trail.x, trail.z
        AnimMath.trailStep(trail, e.x, e.z, e.yaw, e.step or 0, stamp, t, dt)
        if not shown or (trail.x - ox) ^ 2 + (trail.z - oz) ^ 2 > 45 * 45 then
            loco:place(trail.x, trail.z, -trail.yaw)
        end
        self.x, self.z, self.yaw = trail.x, trail.z, trail.yaw
        if lastHp ~= nil and e.hit ~= lastHit and (e.hit or 0) > 0 and e.hp > 0 then
            local lost = math.max(0, lastHp - e.hp)
            local power = math.clamp(0.35 + lost / 70, 0.35, 1.4)
            local side = if loco.sway % 2 > 1 then 0.6 else -0.6
            loco:struck(if e.target == 2 then "LegR" elseif loco.sway % 3 > 1.6 then "Head" else "Torso", (CFrame.Angles(0, loco.yaw, 0) * V(side, 0.1, 1)).Unit, power)
        end
        lastHit, lastHp = e.hit or 0, e.hp
        local stunned = (e.stun or 0) > t
        if e.hp <= 0 then
            if not downed then
                downed, fell = true, 0
                play("Collapse")
            end
        else
            if downed then
                downed = false
                loco:stop()
            end
            if stunned and not dashing then
                dashing, wait = true, nil
                play(if (e.stun or 0) - t > 1.7 then "Topple" else "Reel")
            elseif not stunned and dashing then
                dashing = false
                if loco.action and loco.action.move.name == "Topple" then play("Rise") end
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
        local pose = loco:step(dt, { x = trail.x, z = trail.z, yaw = -trail.yaw, fly = (e.air or 0) > t, high = if (e.air or 0) > t then 14 else nil })
        if downed then -- the legs give way, then the whole weight goes over on its side and does not get up
            local was = fell
            fell += dt
            local u = math.clamp((fell - 0.85) / 1.25, 0, 1)
            local late = fell - 2.1
            local roll = 1.42 * u ^ 2.4 - (if late > 0 then 0.09 * math.exp(-late * 4) * math.abs(math.sin(late * 9)) else 0)
            if roll > 0 then
                local turn = CFrame.new(trail.x, 0, trail.z) * CFrame.Angles(0, -trail.yaw, 0)
                local out = CFrame.new(5.2 * self.size, 0, 0)
                local move = turn * out * CFrame.Angles(0, 0, -roll) * out:Inverse() * turn:Inverse()
                for name, cf in pose do pose[name] = move * cf end
            end
            if was < 2.1 and fell >= 2.1 then
                local f, s = shared()
                local at = V(trail.x, 0.3, trail.z) + (CFrame.Angles(0, -trail.yaw, 0) * V(12 * self.size, 0, 0))
                f:wave(at, 34)
                s:play("Step", at, 1.3, 0.6)
                if City.active then City.active:hit(at, V(0, 0, 1), 1.1, 9) end
            end
        end
        self.damage.reactor = 1
        self.show(pose, V(trail.x, if e.state == "Dive" then -18 else 0, trail.z), dt, { 1, 1, if e.hp <= 0 then 0 else 1 })
    end
    -- m: the server's state of this body. t: match time as drawn. stamp: match time of m. Same call as Rig's.
    function self.draw(m: any, t: number, dt: number, lod: number, stamp: number?)
        if not self.ready then
            block.inside = self.inside
            block.draw(m, t, dt, lod, stamp)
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
        return if self.ready and own and own[action] then self.loco.pose.Hand_R.Position else nil
    end
    function self.destroy()
        gone = true
        block.destroy()
        local at = table.find(M.live, self)
        if at then table.remove(M.live, at) end
        if self.ready then
            self.ready = false
            if self.wounds then self.wounds:Destroy() end
            self.bay:Destroy()
            self.gear:Destroy()
            self.body:Destroy()
        end
    end
    return self
end
return M
