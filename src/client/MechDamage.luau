--!strict
-- What the damage of each part looks like. The numbers come from the server; here they only become loose plates, sparks, smoke, limps and lamps.
-- Every part has its own state. A state is left again only when the part is clearly better, so it does not flicker at the edge.
local D = {}
D.__index = D
D.states = { "INTACT", "SCRATCHED", "DAMAGED", "HEAVY_DAMAGE", "CRITICAL", "DISABLED" }
local EDGE = { 0.92, 0.7, 0.45, 0.22, 0 } -- health below which the next state begins
D.parts = { "Head", "Chest", "ArmL", "ArmR", "LegL", "LegR", "Reactor", "Back" }
-- plates that hang loose from DAMAGED on: joint, largest turn (x, y, z)
local LOOSE = {
    ArmL = { { "PanelC_L", 0.1, 0.05, -0.22 }, { "Plate_L", 0.05, 0, -0.16 } }, ArmR = { { "PanelC_R", 0.1, -0.05, 0.22 }, { "Plate_R", 0.05, 0, 0.16 } },
    Chest = { { "Chest_L", 0.03, 0.07, 0.06 } },
} :: { [string]: any }
local FROM = { Head = "Head", Chest = "Torso", ArmL = "Forearm_L", ArmR = "Forearm_R", LegL = "Shin_L", LegR = "Shin_R", Reactor = "Turbine", Back = "Torso" } :: { [string]: string }

function D.new(loco: any): any
    local self: any = setmetatable({ loco = loco, level = {}, health = {}, clock = 0, next = {}, sources = {}, visor = 1, reactor = 1, lamps = 1 }, D)
    for _, p in D.parts do
        self.level[p], self.health[p], self.next[p] = 1, 1, 0
    end
    return self
end
function D.level(now: number, health: number): number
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
-- health: { ArmL = 0..1, ... }, only the parts that changed. Returns the parts whose state is new.
function D:set(health: { [string]: number }): { any }
    local new = {}
    for part, v in health do
        if self.level[part] and v == v then
            v = math.clamp(v, 0, 1)
            self.health[part] = v
            local was, now = self.level[part], D.level(self.level[part], v)
            if was ~= now then
                self.level[part] = now
                table.insert(new, { part = part, state = D.states[now], worse = now > was })
            end
        end
    end
    return new
end
function D:state(part: string): string
    return D.states[self.level[part]]
end
-- Returns what the effects shall show this frame: { {joint, kind = "Spark" | "Smoke" | "Fluid" | "Fire", strength}, ... }
function D:step(dt: number): { any }
    self.clock += dt
    local t, loco, level = self.clock, self.loco, self.level
    local hurt = loco.hurt
    local function bad(part: string): number
        return math.clamp((level[part] - 3) / 3, 0, 1)
    end
    local k = 1 - math.exp(-3 * dt)
    hurt.L += (bad("LegL") - hurt.L) * k
    hurt.R += (bad("LegR") - hurt.R) * k
    hurt.ArmL += (bad("ArmL") - hurt.ArmL) * k
    hurt.ArmR += (bad("ArmR") - hurt.ArmR) * k
    for part, list in LOOSE do
        local n = level[part]
        for _, l in list do
            if n >= 3 then -- the plate shakes with the steps and swings on what still holds it
                local far = math.min(1, (n - 2) / 2.5)
                local rock = loco.plate.x * 0.05 + math.sin(t * 5.1 + n) * 0.012 * far
                loco.panels[l[1]] = CFrame.Angles(l[2] * far + rock, l[3] * far, l[4] * far + rock * 0.6)
            elseif self.sources[l[1]] then
                loco.panels[l[1]] = nil
            end
            self.sources[l[1]] = n >= 3
        end
    end
    -- lamps and the visor fail in short fits, not all the time
    local head, core = level.Head, level.Reactor
    local fit = math.max(0, math.sin(t * 1.7) + math.sin(t * 2.9) - 1.15)
    self.visor = if head >= 6 then 0 elseif head >= 4 then 1 - math.clamp(fit * 2.2 * (0.6 + 0.4 * math.sin(t * 47)), 0, 0.9) else 1
    self.reactor = if core >= 6 then 0.12 elseif core >= 4 then 0.72 + 0.16 * math.sin(t * 3.1) - math.clamp(fit * 1.2, 0, 0.45) else 1
    self.lamps = if core >= 5 then math.max(0.15, 1 - math.clamp(fit * 2, 0, 0.85)) else 1
    local out = {}
    for _, part in D.parts do
        local n = level[part]
        if n >= 3 and t >= self.next[part] then
            self.next[part] = t + ({ 0, 0, 2.6, 1.1, 0.5, 1.6 })[n] * (0.6 + 0.8 * math.random())
            table.insert(out, { joint = FROM[part], kind = "Spark", strength = (n - 2) / 4 })
            if n >= 4 then table.insert(out, { joint = FROM[part], kind = "Smoke", strength = (n - 3) / 3 }) end
            if n >= 4 and (part == "ArmL" or part == "ArmR" or part == "LegL" or part == "LegR") then table.insert(out, { joint = FROM[part], kind = "Fluid", strength = (n - 3) / 3 }) end
            if n >= 5 and (part == "Reactor" or part == "Chest" or part == "Back") then table.insert(out, { joint = FROM[part], kind = "Fire", strength = (n - 4) / 2 }) end
        end
    end
    return out
end
function D:reset()
    for _, list in LOOSE do
        for _, l in list do self.loco.panels[l[1]] = nil end
    end
    local h = self.loco.hurt
    h.L, h.R, h.ArmL, h.ArmR = 0, 0, 0, 0
    for _, p in D.parts do
        self.level[p], self.health[p], self.next[p] = 1, 1, 0
    end
    self.visor, self.reactor, self.lamps = 1, 1, 1
end
return D
