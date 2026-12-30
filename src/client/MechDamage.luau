--!strict
-- What the damage of each part looks like. The numbers come from the server (MechParts); here they only become loose and lost plates, wounds, sparks, smoke, limps and lamps.
-- Every part has its own level. A level is left again only when the part is clearly better, so it does not flicker at the edge.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local D = {}
D.__index = D
D.parts = {
    "Head", "Visor", "Chest", "Reactor", "Back", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForearm", "RightForearm", "LeftHand", "RightHand",
    "Pelvis", "LeftLeg", "RightLeg", "LeftKnee", "RightKnee", "LeftFoot", "RightFoot", "WeaponLeft", "WeaponRight", "CoolingSystem", "HydraulicSystem",
}
D.states = { "INTACT", "SCRATCHED", "DAMAGED", "HEAVY_DAMAGE", "CRITICAL", "DISABLED" }
local EDGE = { 0.9, 0.7, 0.45, 0.2, 0 } -- integrity at which the next level begins, as MechParts.level
-- plates that hang loose from DAMAGED on: joint, largest turn (x, y, z)
local LOOSE = {
    LeftForearm = { { "PanelC_L", 0.1, 0.05, -0.22 } }, RightForearm = { { "PanelC_R", 0.1, -0.05, 0.22 } }, LeftShoulder = { { "Plate_L", 0.05, 0, -0.16 } }, RightShoulder = { { "Plate_R", 0.05, 0, 0.16 } },
    Chest = { { "Chest_L", 0.03, 0.07, 0.06 } },
} :: { [string]: any }
local SPOT = { -- where sparks and smoke leave a part without measured points
    Head = "Head", Visor = "Head", Chest = "Torso", Reactor = "Turbine", Back = "Torso", LeftShoulder = "UpperArm_L", RightShoulder = "UpperArm_R", LeftArm = "UpperArm_L", RightArm = "UpperArm_R", LeftForearm = "Forearm_L", RightForearm = "Forearm_R",
    LeftHand = "Hand_L", RightHand = "Hand_R", Pelvis = "Pelvis", LeftLeg = "Thigh_L", RightLeg = "Thigh_R", LeftKnee = "Shin_L", RightKnee = "Shin_R", LeftFoot = "Foot_L", RightFoot = "Foot_R", WeaponLeft = "Forearm_L", WeaponRight = "Forearm_R",
    CoolingSystem = "Torso", HydraulicSystem = "Pelvis",
} :: { [string]: string }
D.spot = SPOT
local FLUID = { LeftArm = true, RightArm = true, LeftForearm = true, RightForearm = true, LeftLeg = true, RightLeg = true, LeftKnee = true, RightKnee = true, HydraulicSystem = true, Pelvis = true }
local BURNS = { Reactor = true, Chest = true, Back = true, CoolingSystem = true }

function D.new(loco: any): any
    local self: any = setmetatable({ loco = loco, level = {}, health = {}, clock = 0, next = {}, sources = {}, lame = 0, hot = 0, steam = 0, visor = 1, reactor = 1, lamps = 1, gone = {}, seat = {}, sites = {} }, D)
    for _, p in D.parts do
        self.level[p], self.health[p], self.next[p] = 1, 1, 0
    end
    for part, rows in loco.spec.wounds or {} do -- measured points: tools/mech_wounds050.py
        local mine = {}
        for _, r in rows do
            if loco.rest[r[1]] then
                local at, out = V(r[2], r[3], r[4]) * loco.scale - loco.rest[r[1]], V(r[5], r[6], r[7]).Unit
                local up = if math.abs(out.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0)
                table.insert(mine, { joint = r[1], off = CFrame.lookAt(at, at + out, up), free = r[8] * loco.scale })
            end
        end
        self.sites[part] = mine
    end
    return self
end
function D.levelOf(now: number, health: number): number
    local want = 1
    for i, e in EDGE do
        if health <= e then
            want = i + 1
        end
    end
    if want < now and health < (EDGE[now - 1] or 0) + 0.04 then
        return now
    end
    return want
end
-- health: { Head = 0..1, ... }, only the parts that changed. Returns the parts whose state is new.
function D:set(health: { [string]: number }): { any }
    local new = {}
    for part, v in health do
        if self.level[part] and v == v then
            v = math.clamp(v, 0, 1)
            self.health[part] = v
            local was, now = self.level[part], D.levelOf(self.level[part], v)
            if was ~= now then
                self.level[part] = now
                table.insert(new, { part = part, state = D.states[now], worse = now > was })
            end
        end
    end
    return new
end
-- told: MechParts.unpack of the server's text. quiet: the machine came like this, so its plates are already gone. Returns the changes, worst fall first.
function D:read(told: any, quiet: boolean?): { any }
    local fall = {}
    local health = {}
    for part, v in told.parts do
        health[part] = v / 100
        fall[part] = (self.health[part] or 1) - v / 100
    end
    local list = self:set(health)
    for _, c in list do c.fall = fall[c.part] end
    table.sort(list, function(a, b) return a.fall > b.fall end)
    self.dirt = told.dirt
    for _, plate in table.clone(self.lost or {}) do
        if not told.missing[plate] then self:mount(plate) end
    end
    self.lost = {}
    for plate in told.missing do
        table.insert(self.lost, plate)
        if self.loco.rest[plate] and not self.gone[plate] then self:drop(plate, quiet == true) end
    end
    return list, fall
end
function D:state(part: string): string
    return D.states[self.level[part]]
end
-- The bolts give: the plate leaves with a push outward, turns in the air and stays where it falls for a while.
function D:drop(plate: string, quiet: boolean?)
    self.gone[plate] = if quiet then { t = 99 } else { t = 0 }
end
function D:mount(plate: string)
    self.gone[plate] = nil
    self.seat[plate] = nil
end
-- After the engine: puts lost plates where they are now. seat[plate] = a world CFrame holds it on a crane instead.
function D:pose(pose: any, dt: number)
    local loco = self.loco
    for plate, g in self.gone do
        local home = pose[plate]
        if not home then continue end
        if self.seat[plate] then
            pose[plate] = self.seat[plate]
            continue
        end
        if g.t == 0 then
            local body = pose.Torso
            local out = (home.Position - body.Position) * V(1, 0, 1)
            local way = if out.Magnitude > 0.5 then out.Unit else body.LookVector
            g.cf, g.v, g.y = home, way * 13 + V(0, 7, 0), loco.ground(home.X, home.Z) + 0.6
            g.axis = V(way.Z, 0.35, -way.X).Unit
        end
        g.t += math.max(dt, 1e-4)
        if g.t < 9 and g.cf then
            if g.cf.Y > g.y or g.v.Y > 0 then
                g.v -= V(0, 34 * dt, 0)
                g.cf = (CFrame.fromAxisAngle(g.axis, 2.4 * dt) * g.cf.Rotation) + g.cf.Position + g.v * dt
                if g.cf.Y <= g.y then
                    g.cf = g.cf.Rotation + V(g.cf.X, g.y, g.cf.Z)
                    if g.v.Y < -12 then
                        g.v = V(g.v.X * 0.45, -g.v.Y * 0.22, g.v.Z * 0.45)
                        g.landed = g.cf.Position
                    else
                        g.v = V(0, 0, 0)
                    end
                end
            end
            pose[plate] = g.cf
        else
            pose[plate] = home.Rotation + V(home.X, -400, home.Z)
        end
    end
end
-- One plate that came down since the last call, for dust and sound.
function D:fallen(): Vector3?
    for _, g in self.gone do
        if g.landed then
            local at = g.landed
            g.landed = nil
            return at
        end
    end
    return nil
end
function D:where(part: string, i: number): (string, CFrame)
    local list = self.sites[part]
    if list and #list > 0 then
        local s = list[(i - 1) % #list + 1]
        if not self.gone[s.joint] then return s.joint, s.off end
        for _, other in list do
            if not self.gone[other.joint] then return other.joint, other.off end
        end
    end
    local j = SPOT[part]
    return if self.loco.rest[j] then j else "Torso", F()
end
-- Returns what the effects shall show this frame: { {joint, off, kind = "Spark" | "Smoke" | "Fluid" | "Fire", strength, part}, ... }
function D:step(dt: number): { any }
    self.clock += dt
    local t, loco, level = self.clock, self.loco, self.level
    local hurt = loco.hurt
    local function bad(...: string): number
        local worst = 0
        for _, part in { ... } do worst = math.max(worst, level[part]) end
        return math.clamp((worst - 3) / 3, 0, 1)
    end
    local k = 1 - math.exp(-3 * dt)
    hurt.L += (math.max(self.lame, bad("LeftLeg", "LeftKnee", "LeftFoot")) - hurt.L) * k -- lame: a creature whose legs have lost their plate
    hurt.R += (bad("RightLeg", "RightKnee", "RightFoot") - hurt.R) * k
    hurt.ArmL += (bad("LeftShoulder", "LeftArm", "LeftForearm") - hurt.ArmL) * k
    hurt.ArmR += (bad("RightShoulder", "RightArm", "RightForearm") - hurt.ArmR) * k
    for t2, side in { L = "Left", R = "Right" } do -- a broken forearm no longer holds its hand
        local n = math.max(level[side .. "Forearm"], level[side .. "Hand"])
        loco.wristHurt[t2] += ((if n >= 6 then 1 elseif n == 5 then 0.4 else 0) - loco.wristHurt[t2]) * k
    end
    for part, list in LOOSE do
        local n = level[part]
        for _, l in list do
            local on = n >= 3 and not self.gone[l[1]]
            if on then -- the plate shakes with the steps and swings on what still holds it
                local far = math.min(1, (n - 2) / 2.5)
                local rock = loco.plate.x * 0.05 + math.sin(t * 5.1 + n) * 0.012 * far
                loco.panels[l[1]] = A(l[2] * far + rock, l[3] * far, l[4] * far + rock * 0.6)
            elseif self.sources[l[1]] then
                loco.panels[l[1]] = nil
            end
            self.sources[l[1]] = on
        end
    end
    -- lamps and the visor fail in short fits, not all the time
    local head, core = math.max(level.Head, level.Visor), level.Reactor
    local fit = math.max(0, math.sin(t * 1.7) + math.sin(t * 2.9) - 1.15)
    self.visor = if level.Visor >= 6 then 0 elseif head >= 4 then 1 - math.clamp(fit * 2.2 * (0.6 + 0.4 * math.sin(t * 47)), 0, 0.9) else 1
    self.reactor = if core >= 6 then 0.12 elseif core >= 4 then 0.72 + 0.16 * math.sin(t * 3.1) - math.clamp(fit * 1.2, 0, 0.45) else 1
    self.lamps = if core >= 5 then math.max(0.15, 1 - math.clamp(fit * 2, 0, 0.85)) else 1
    local out = {}
    for _, part in D.parts do
        local n = level[part]
        if n >= 3 and t >= self.next[part] then
            self.next[part] = t + ({ 0, 0, 3.4, 1.5, 0.7, 2 })[n] * (0.6 + 0.8 * math.random())
            local joint, off = self:where(part, math.random(1, 5))
            local function add(kind: string, strength: number)
                table.insert(out, { joint = joint, off = off, kind = kind, strength = strength, part = part })
            end
            add("Spark", (n - 2) / 4)
            if n >= 4 then add("Smoke", (n - 3) / 3) end
            if n >= 4 and FLUID[part] then add("Fluid", (n - 3) / 3) end
            if n >= 5 and BURNS[part] then add("Fire", (n - 4) / 2) end
        end
    end
    if self.hot > 0.8 and t >= self.steam then -- too hot: it steams at the cooler
        self.steam = t + 0.5
        local joint, off = self:where("CoolingSystem", math.random(1, 5))
        table.insert(out, { joint = joint, off = off, kind = "Smoke", strength = (self.hot - 0.6) * 1.5, part = "CoolingSystem" })
    end
    return out
end
function D:reset()
    for _, list in LOOSE do
        for _, l in list do self.loco.panels[l[1]] = nil end
    end
    local h = self.loco.hurt
    h.L, h.R, h.ArmL, h.ArmR = 0, 0, 0, 0
    self.loco.wristHurt.L, self.loco.wristHurt.R, self.lame, self.hot, self.steam = 0, 0, 0, 0, 0
    for _, p in D.parts do
        self.level[p], self.health[p], self.next[p] = 1, 1, 0
    end
    table.clear(self.gone)
    table.clear(self.seat)
    self.lost, self.dirt = {}, nil
    self.visor, self.reactor, self.lamps = 1, 1, 1
end
return D
