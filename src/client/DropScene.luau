--!strict
-- The last part of the full film before a match: the machine hangs under the helicopters over the city, falls, gets up, and the pilot has it.
-- Deployment owns that scene; this file fits it into the preparation (data.prep) and holds the picture until the others are ready.
local P = script.Parent
local Rep = game:GetService("ReplicatedStorage")
local Prep = require(Rep:WaitForChild("Titan").PrepPlan) :: any
local Deployment, Air = require(P.Deployment) :: any, require(P.DropAir) :: any
local V = Vector3.new
local FILL = Color3.fromRGB(196, 206, 226)
local D = {}
D.__index = D
D.Z = 47 -- where the server starts every machine

-- ctx: cam(cf, fov), camera(at) -> CFrame of the game, map(id), sound() -> MechSound or nil
function D.new(ctx: any): any
    return setmetatable({ ctx = ctx, id = nil, at = 0, run = nil, on = false }, D)
end
-- Name of the phase now and the seconds in it; the server's clock, smoothed.
function D:phase(d: any, dt: number): (string, number)
    local prep = d.prep
    if self.id ~= prep.id then self.id, self.at = prep.id, prep.at end
    self.at += dt
    if math.abs(self.at - prep.at) > 0.6 then self.at = prep.at end
    local name, _, sec = Prep.at(prep.kind, d.frame, self.at)
    return name, sec
end
function D:wants(d: any, actor: any, dt: number): boolean
    if not d.prep then return false end
    local name = self:phase(d, dt)
    return d.prep.kind == "Full" and (name == "Drop" or (name == "Done" and self.on)) and actor ~= nil and actor.ready == true
end
function D:step(d: any, actor: any, dt: number, o: any): any
    local name, _, sec = Prep.at(d.prep.kind, d.frame, self.at)
    if name == "Done" then sec = 99 end
    local x = d.prep.x or 0
    if not self.run then
        self.on = true
        self.ctx.map(d.prep.map)
        local loco = actor.loco
        loco:stop()
        table.clear(loco.panels)
        loco:place(x, D.Z, 0)
        self.clock, self.dark, self.pose = 0, 1, nil
        self.run = Deployment.new({
            map = d.prep.map, quality = if o.less then "Lite" else "Cinema", reduceFx = o.less, from = Prep.CARRY, waterY = Air.sea and Air.sea() or 0, yaw = 0, mine = 1, fov = 61, env = Air.new(o.less),
            gameCamera = function() return self.ctx.camera(V(x, 0, D.Z)) end,
            robots = { { id = 1, model = actor.name, loco = loco, spot = V(x, 0, D.Z) } },
            on = function(event: string, e: any)
                local sound = self.ctx.sound()
                if not sound then return end
                if event == "GroundContact" then
                    sound:play("GroundSlam", e.at, 1)
                    sound:play("Step", e.at, 1.2)
                elseif event == "Release" then
                    sound:play("Lock", actor.loco.at + V(0, 24, 0), 0.9, 0.8)
                end
            end,
        })
        self.run:Start()
        local L = game:GetService("Lighting")
        self.base = { L.Ambient, L.OutdoorAmbient }
        self.signs = {} -- the signs for the pilot do not belong in the picture
        for _, x in workspace:GetDescendants() do
            if x:IsA("BillboardGui") and x.Enabled then
                x.Enabled = false
                table.insert(self.signs, x)
            end
        end
    end
    -- the map took a moment to appear: the scene runs a little faster until it is where the server is
    local h = dt * (1 + math.clamp((sec - self.clock) * 0.4, -0.2, 0.5))
    self.clock += h
    local out = self.run:Update(h)
    local r = self.run.robots[1]
    if out.control or not r or not r.pose then
        self.pose = actor.loco:step(dt, { x = x, z = D.Z, yaw = 0, spin = 9 })
        actor.show(self.pose, V(x, 0, D.Z), dt, { 1, 1, 1, 0 })
    else
        actor.show(r.pose, r.at, dt, { r.light.reactor, r.light.visor, r.light.lamps, 0 })
    end
    if out.camera then self.ctx.cam(out.camera, out.fov) else self.ctx.cam(self.ctx.camera(V(x, 0, D.Z)), 61) end
    self.dark = math.max(0, self.dark - dt / 0.8)
    self:fill(1 - math.clamp((self.clock - 1.8) / 0.8, 0, 1))
    self.where = if r then r.at else V(x, 0, D.Z)
    return { state = "Prep", phase = name, k = math.clamp(sec / 10.35, 0, 1), prep = d.prep, at = self.at, dark = self.dark }
end
-- After the jump from the bay the engine needs about two seconds to work out the lamps of the new place; until then the sky lends its light, or the machine is a black shape.
function D:fill(k: number)
    if not self.base or self.lent == k then return end
    self.lent = k
    local L = game:GetService("Lighting")
    L.Ambient, L.OutdoorAmbient = self.base[1]:Lerp(FILL, k), self.base[2]:Lerp(FILL, k)
end
-- Match, cancel or skip: nothing of the scene stays.
function D:stop()
    self:fill(0)
    self.base, self.lent = nil, nil
    if self.run then
        self.run:Skip()
        self.run = nil
        for _, x in self.signs or {} do x.Enabled = true end
        self.signs = nil
    end
    self.on, self.id = false, nil
end
return D
