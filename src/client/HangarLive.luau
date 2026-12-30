--!strict
-- The bay as a place where things happen: the machine comes home as the match left it, is looked at, mended where it is broken, tested, and goes out again.
-- What is broken and how far the crew is comes from the server (data.bay); what the pilots wait for before a match too (data.prep). Here it is only shown.
local P = script.Parent
local Rep = game:GetService("ReplicatedStorage")
local Titan = Rep:WaitForChild("Titan")
local Set, Crew, Plan = require(P.HangarSet) :: any, require(P.HangarCrew) :: any, require(P.RepairPlan) :: any
local Maint, Startup, Prep = require(P.MechMaintenance) :: any, require(P.MechStartup) :: any, require(Titan.PrepPlan) :: any
local Gantry, People, Release, Dress = require(P.HangarGantry) :: any, require(P.HangarPeople) :: any, require(P.HangarRelease) :: any, require(P.HangarDress) :: any
local Parts, Cockpit, Pilot = require(Titan.MechParts) :: any, require(P.CockpitSet) :: any, require(P.PilotActor) :: any
local Rig, Air, Deployment = require(P.FootRig) :: any, require(P.DropAir) :: any, require(P.Deployment) :: any
local Next, Fleet, XRay = require(P.HangarNext) :: any, require(P.MechActor) :: any, require(P.XRay) :: any
local Skin = require(P.HangarSkin) :: any
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local L = {}
L.__index = L
local RING = 15 -- the cradles go around the machine at this distance
local HIGH = 41 -- above everything that stands

local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function towards(a: number, b: number, k: number): number
    return a + (b - a) * k
end

-- ctx: view(pos, focus, fov, dt, fast), send(k, v), sound() -> MechSound or nil
function L.new(ctx: any): any
    local self: any = setmetatable({ ctx = ctx, on = false, did = {}, state = "Idle", clock = 0, rev = 0, done = 0, power = 0, alarm = 0, gate = 0, clamp = 1, link = 1, cradles = {}, arms = {}, focus = nil, shot = nil, shotAt = 0, carry = F(), local_ = 0 }, L)
    return self
end

-- o: what this device can carry; the number of loose pieces and cables is settled when the bay is built
function L:build(o: any)
    local set = Set.new(workspace)
    local crew = Crew.new(set.root, set.home)
    self.set, self.crew = set, crew
    local teams = { { "Welder", "Hydraulic" }, { "Reactor", "Electric" }, { "Welder", "Electric" }, { "Loader", "Lead" } }
    local rest = { { -0.75, 19 }, { 0.8, 16.5 }, { -1.2, 27 }, { 1.2, 25 } } -- the last two above the towers
    for i = 1, 4 do
        local c = { i = i, rest = rest[i], team = {}, trades = teams[i], pos = V(math.sin(rest[i][1]) * (RING + 3), rest[i][2], -math.cos(rest[i][1]) * (RING + 3)), face = V(0, 0, 1), path = nil :: any, job = nil :: any }
        for k, trade in teams[i] do c.team[k] = crew:add(trade, c.pos, 0, if k == 1 then "Look" else "Tablet") end
        self.cradles[i] = c
    end
    for i, s in { "L", "R" } do self.arms[i] = { s = s, k = if s == "L" then -1 else 1, tip = V((if s == "L" then -1 else 1) * 13, 9, -13), way = V(0, -0.6, 1), high = 4, job = nil } end
    self.hook = { x = -20, y = 38, z = 20, tx = -20, ty = 38, tz = 20 }
    Rig.prepare()
    self.gantry = Gantry.new(set)
    Dress.build(set)
    self.next = Next.build(set)
    self.people = People.new(crew, self.gantry, Crew)
    self.people:rank(self.cradles)
    self.rel = Release.new(set, if o.lite then 10 elseif o.less then 22 else 40, if o.lite then 2 elseif o.less then 4 else 6)
    self.rel:clear()
    self.xray = XRay.new(set.root)
    self.rise, self.burns = 1, {}
    task.spawn(Skin.dress, set.root, set.home)
end

-- ---- entering and leaving: the light of the place belongs to the place ------------------------------------------------------------------------------
local ROOM = F(0, 95, 0) -- the cockpit, just over the roof: from 420 up the engine lit everything afresh, and both the room and the bay after it stayed black for seconds
local PRESET = { ClockTime = 2, Brightness = 0, Ambient = Color3.fromRGB(94, 100, 110), OutdoorAmbient = Color3.fromRGB(72, 80, 92), FogColor = Color3.fromRGB(38, 48, 58), FogStart = 40, FogEnd = 260, ExposureCompensation = 0.1, EnvironmentSpecularScale = 0.55, EnvironmentDiffuseScale = 0.25 } :: { [string]: any }
function L:enter(o: any)
    if self.on then return end
    if not self.set then self:build(o) end
    self.on, self.set.root.Parent, self.fresh = true, workspace, true
    self.crew:wake()
    local light = game:GetService("Lighting") :: any
    self.kept = {}
    for k, v in PRESET do
        self.kept[k] = light[k]
        light[k] = v
    end
    self.asleep = {} -- the effects of the battlefield do not reach in here
    for _, e in light:GetChildren() do
        if e:IsA("PostEffect") or e:IsA("Atmosphere") then
            table.insert(self.asleep, e)
            e.Parent = nil
        end
    end
    if not self.grade then
        local bloom, tone = Instance.new("BloomEffect"), Instance.new("ColorCorrectionEffect")
        bloom.Intensity, bloom.Size, bloom.Threshold = 0.28, 20, 1.5
        tone.Brightness, tone.Contrast, tone.Saturation, tone.TintColor = 0, 0.08, -0.14, Color3.fromRGB(255, 250, 243)
        self.grade = { bloom, tone }
    end
    for _, e in self.grade do e.Parent = light end
end
function L:leave()
    if not self.on then return end
    self.on, self.set.root.Parent = false, nil
    self.xray:hide(self.actor)
    self.crew:rest()
    if self.inside then
        self.inside:Destroy()
        self.inside = nil
    end
    self:land()
    self.next:leave()
    Pilot.keep() -- before the foe takes the room the engine has for meshes
    local light = game:GetService("Lighting") :: any
    for k, v in self.kept do light[k] = v end
    for _, e in self.grade do e.Parent = nil end
    for _, e in self.asleep do e.Parent = light end
    self.actor, self.state, self.shot, self.prepId, self.carry = nil, "Idle", nil, nil, F()
    self.docked, self.docking, self.mode, self.freed, self.sockets = nil, nil, nil, nil, nil
    self.rel:clear()
end

-- ---- helpers of the place ---------------------------------------------------------------------------------------------------------------------------
function L:local3(p: Vector3): Vector3
    return self.set.home:PointToObjectSpace(p)
end
-- where a wound is now, in the bay's frame, and which way it looks
function L:site(part: string, i: number): (Vector3, Vector3)
    local joint, off = self.actor.damage:where(part, i)
    local loco, limbs = self.actor.loco, self.actor.limbs
    local was = limbs and limbs:was(joint) -- a lost arm: the place where it belongs
    local cf = self.set.home:Inverse() * ((was or loco.pose[joint] or (F(loco.at) * A(0, loco.yaw, 0) * F(loco.rest[joint]))) * off)
    local out = cf.LookVector
    local flat = V(out.X, 0, out.Z)
    if flat.Magnitude < 0.25 then
        flat = V(cf.X, 0, cf.Z)
        if flat.Magnitude < 0.5 then flat = V(0, 0, -1) end
    end
    if part == "Head" or part == "Visor" then flat = V(math.sign(cf.X) * 0.4, 0, -1) end -- between the shoulders there is only the way from the front
    return cf.Position, flat.Unit
end
local function angle(p: Vector3): number
    return math.atan2(p.X, -p.Z)
end
local function ring(a: number, r: number, y: number): Vector3
    return V(math.sin(a) * r, y, -math.cos(a) * r)
end
-- The way of a cradle that never goes through the machine or its frame: around the ring, or over the top when the frame is in between.
function L:way(c: any, goal: Vector3): { Vector3 }
    local list = { c.pos }
    local a, b = angle(c.pos), angle(goal)
    if math.abs(a) > 1.2 or math.abs(b) > 1.2 then -- the towers stand beside the machine
        table.insert(list, V(c.pos.X, HIGH, c.pos.Z))
        table.insert(list, V(goal.X, HIGH, goal.Z))
    else
        local n = math.max(1, math.ceil(math.abs(b - a) / 0.25))
        for i = 0, n do table.insert(list, ring(towards(a, b, i / n), RING, towards(c.pos.Y, goal.Y, i / n))) end
    end
    table.insert(list, goal)
    return list
end
function L:send(c: any, goal: Vector3, face: Vector3, long: number)
    if c.goal and (c.goal - goal).Magnitude < 0.15 then return end
    c.goal, c.faceTo = goal, face
    local list = self:way(c, goal)
    local sum, marks = 0, { 0 }
    for i = 2, #list do
        sum += (list[i] - list[i - 1]).Magnitude
        marks[i] = sum
    end
    c.path = { list = list, marks = marks, sum = sum, t = 0, long = math.max(long, sum / (if self.state == "Repair" then 26 else 12), 0.3) }
end
function L:cradle(c: any, dt: number)
    local p = c.path
    if p then
        p.t += dt
        local s = smooth(p.t / p.long) * p.sum
        local i = 2
        while i < #p.list and p.marks[i] < s do i += 1 end
        local seg = p.marks[i] - p.marks[i - 1]
        c.pos = p.list[i - 1]:Lerp(p.list[i], if seg > 0 then math.clamp((s - p.marks[i - 1]) / seg, 0, 1) else 1)
        if p.t >= p.long then c.path = nil end
    end
    local want = if c.goal and not c.path then c.faceTo else V(-c.pos.X, 0, -c.pos.Z).Unit
    c.face = (c.face:Lerp(want, 1 - math.exp(-5 * dt)) * V(1, 0, 1) + V(1e-4, 0, 0)).Unit
    local sway = if c.path then 0.02 * math.sin(self.clock * 3 + c.i) else 0.006 * math.sin(self.clock * 1.3 + c.i)
    local cf = CFrame.lookAt(c.pos, c.pos + c.face) * A(0, 0, sway)
    self.set:put("Cradle" .. c.i, cf)
    for k = 1, 2 do
        local x = if k == 1 then -2.2 else 2.2
        self.set:rope(`Rope{c.i}{k}`, (cf * F(x, 1.4, 0)).Position, (cf * F(x * 0.7, 0, 0)).Position * V(1, 0, 1) + V(0, 56, 0), 0.09)
    end
    local yaw = math.atan2(-c.face.X, -c.face.Z)
    for k, w in c.team do
        local act = if c.path then (if k == 1 then "Radio" else "Look") else (c.acts and c.acts[k]) or (if k == 1 then "Look" else "Tablet")
        w.path, w.at, w.yaw, w.face, w.after = nil, (cf * F(if k == 1 then -0.95 else 0.95, 0.11, -0.2)).Position, yaw, yaw, act
    end
end
function L:machineArm(a: any, dt: number)
    local home = V(a.k * 13, 9 + math.sin(self.clock * 0.3 + a.k) * 0.6, -13)
    local tip, way = a.goal or home, a.wayTo or V(-a.k * 0.3, -0.5, 1)
    local k = 1 - math.exp(-(if a.goal then 4.5 else 2) * dt)
    a.tip, a.way = a.tip:Lerp(tip, k), a.way:Lerp(way, k)
    a.high = towards(a.high, math.clamp(tip.Y - 6, 0.6, 24), 1 - math.exp(-2.5 * dt))
    local base = V(a.k * 16, a.high, -11)
    self.set:rope("Mast" .. a.s, V(base.X, 0.2, base.Z), base + V(0, 0.4, 0), 1.7)
    self.set:arm(a.s, base, a.tip, a.way)
end
function L:reach(a: any, p: Vector3): boolean
    return (p - V(a.k * 16, math.clamp(p.Y - 6, 0.6, 24) + 2.2, -11)).Magnitude < 15 and p.Z < 3
end

-- ---- what goes on all day ---------------------------------------------------------------------------------------------------------------------------
function L:life(dt: number)
    local set, t = self.set, self.clock
    -- lifts
    for i, s in { "L", "R" } do
        local u = (t * 0.045 + i * 0.5) % 1
        local y = 0.3 + 24.4 * (if u < 0.1 then 0 elseif u < 0.45 then smooth((u - 0.1) / 0.35) elseif u < 0.6 then 1 elseif u < 0.95 then 1 - smooth((u - 0.6) / 0.35) else 0)
        set:put("Lift" .. s, F((if i == 1 then -1 else 1) * 40, y, -32))
    end
    -- one forklift on its round, one that loads
    local u = (t * 0.028) % 1
    local z, yaw = 0, 0
    if u < 0.4 then z, yaw = towards(34, -44, smooth(u / 0.4)), 0
    elseif u < 0.5 then z, yaw = -44, math.pi * smooth((u - 0.4) / 0.1)
    elseif u < 0.9 then z, yaw = towards(-44, 34, smooth((u - 0.5) / 0.4)), math.pi
    else z, yaw = 34, math.pi * (1 + smooth((u - 0.9) / 0.1)) end
    set:put("ForkR", F(36, 0, z) * A(0, yaw, 0))
    set:put("ForkL", F(-34, 0, 14 + 2.2 * math.sin(t * 0.35)) * A(0, -math.pi / 2, 0))
    -- the crane
    local h = self.hook
    local k = 1 - math.exp(-(h.fast or 0.9) * dt)
    h.x, h.y, h.z = towards(h.x, h.tx, k), towards(h.y, h.ty, k), towards(h.z, h.tz, k)
    if not h.load then
        h.tx, h.tz, h.ty, h.fast = 26 * math.sin(t * 0.05), 24 + 14 * math.sin(t * 0.031), 38 + 3 * math.sin(t * 0.07), 0.6
    end
    set:put("Bridge", F(0, 51.3, h.z))
    set:put("Trolley", F(h.x, 52.2, h.z))
    set:put("Hook", F(h.x, h.y, h.z) * A(0, 0.3 * math.sin(t * 0.4), 0))
    for i = 1, 2 do set:rope("Fall" .. i, V(h.x + (i - 1.5) * 1.1, h.y + 1.3, h.z), V(h.x + (i - 1.5) * 1.1, 51.8, h.z), 0.12) end
    -- gate: first the inner pair, then the outer
    local g1, g2 = smooth(self.gate * 1.5), smooth(self.gate * 1.5 - 0.5)
    for i, s in { "L", "R" } do
        local d = if i == 1 then -1 else 1
        set:put("Inner" .. s, F(d * 24.5 * g1, 0, Set.gate + 1.4))
        set:put("Outer" .. s, F(d * 24.5 * g2, 0, Set.gate - 1.2))
    end
    set.gate = g2
end
-- ---- the way out: straight up through the roof ---------------------------------------------------------------------------------------------------------
-- s: seconds since "Launch" began. Everything follows from the plan, so two pilots of one machine, or one who comes back, see the same.
local ROPE = 56 -- the crews stay well over the roof
function L:ascend(kind: string, s: number, input: any, dt: number, less: boolean)
    local set, loco, h = self.set, self.actor.loco, self.hook
    local sky = Prep.sky[kind]
    local open, weight, high = Prep.roof(kind, s), Prep.weight(kind, s), Prep.high(kind, s)
    set:roof_(open, open > 0.98)
    h.load, h.tx, h.ty, h.tz, h.fast = true, -30, 44, 44, 1.1 -- the crane of the bay is out of the way
    local sound = self.ctx.sound and self.ctx.sound()
    local function once(name: string, at: number, what: string, where: Vector3, strength: number)
        if s >= at and not self.did[name] then
            self.did[name] = true
            if sound and s < at + 1 then sound:play(what, set.home * where, strength, 2) end
        end
    end
    once("roof", sky.roof[1], "TowerGo", V(0, 58, 0), 1)
    once("open", sky.roof[2] - 0.15, "TowerStop", V(0, 58, 0), 1)
    once("lock", sky.lock, "Lock", V(0, 26, 0), 1)
    once("free", sky.free, "TowerStop", V(0, 20, 4), 0.8)
    local first = sky.roof[1] + 0.4
    if s < first then return end
    if not self.air then -- the crews are there when the leaves are half way
        self.air = Air.new(less)
        self.air:Initialize(nil)
        self.air:come(math.max(1, sky.cable[1] - first), ROPE, { sky.cable[1] - first, sky.cable[2] - first })
        self.air:late(s - first)
    end
    self.air.slack = 1 - weight
    if s >= sky.lock then self.air:carry() end
    self.air.rope = ROPE - 24 * smooth((s - sky.lift[1]) / (sky.lift[2] - sky.lift[1])) -- the winches take in while the crews climb
    if high > 0 then
        if not self.did.hang then
            self.did.hang = true
            loco:play(Deployment.moves.Carried)
        end
        local t, k = s - sky.lift[1], math.min(1, high / 8)
        input.high = high
        input.tilt = A((math.sin(t * 1.5) * 0.022 - 0.03 * math.exp(-t * 0.8)) * k, 0, math.sin(t * 1.15 + 0.6) * 0.03 * k)
    end
end
-- Nothing of it stays: also when the pilot skips, leaves or is called back in the middle.
function L:land()
    if self.air then
        self.air:Destroy()
        self.air = nil
    end
    table.clear(self.did)
    if self.hook.load then self.hook.load = nil end
    self.set:roof_(0, false)
    local loco = self.actor and self.actor.loco
    if loco and loco.high and loco.high.x > 0 then
        loco:stop()
        loco.fade, loco.last = nil, nil
        loco.high.x, loco.tilt = 0, nil
    end
end
function L:hold(dt: number)
    local set, a = self.set, self.actor
    if not a or not a.ready then
        for _, s in { "L", "R" } do
            set:put("Clamp" .. s, F(if s == "L" then -9 else 9, 24, 9))
            set:put("FootLock" .. s, F(if s == "L" then -9 else 9, 0, 0))
        end
        return
    end
    local rest = a.loco.rest
    local lift = 0.5 * self.rise
    set:put("Plinth", F(0, 0.5 * (self.rise - 1) - 0.03, 0))
    local open = 1 - smooth(self.clamp)
    for i, s in { "L", "R" } do
        local d = if i == 1 then -1 else 1
        local up = rest["UpperArm_" .. s] or rest["Shoulder_" .. s]
        local at = up
        set:put("Clamp" .. s, F(d * (math.abs(at.X) + 0.4 + open * 3), at.Y + 0.4 + lift, at.Z + 3.4 + open * 5) * A(0, d * open * 0.25, 0))
        local foot = rest["Foot_" .. s]
        set:put("FootLock" .. s, F(d * (math.abs(foot.X) + 2.3 + open * 3.4), lift, foot.Z - 0.4))
        -- supply lines: held at the back while the machine is fed, else hanging at the tower
        local torso = rest.Torso
        local plug = V(d * 1.6, torso.Y + 1, torso.Z + 3.6)
        local free = V(d * 10.5, 9, 8.2)
        set:hose(i, V(d * 10.2, 30, 9), free:Lerp(plug, smooth(self.link)), 2.2 + 2 * (1 - self.link))
        set:hose(i + 2, V(d * 18.4, 1.4, 12.6), V(d * (math.abs(foot.X) + 1.4 + (1 - self.link) * 9), 1.0 + lift, foot.Z + 1.8 + (1 - self.link) * 8), 1.2)
    end
end

-- ---- the towers, the people on them, and what lets go of the machine ----------------------------------------------------------------------------------
function L:frame(joint: string): CFrame?
    local a = self.actor
    local cf = a and a.ready and a.loco.pose[joint]
    return if cf then self.set.home:Inverse() * cf else nil
end
-- Measures the machine that stands there and gives everybody a place on it. A few milliseconds a frame; until then the flaps stay up.
function L:dock(actor: any, arm: boolean)
    local token = {}
    self.docking = token
    local points = {}
    for joint, hull in actor.loco.hull do
        local cf = self:frame(joint)
        if cf then
            local mine = table.create(#hull)
            for i, p in hull do mine[i] = cf * p end
            points[joint] = mine
        end
    end
    task.spawn(function()
        local since = os.clock()
        local places, front = self.gantry:fit(points, function()
            if os.clock() - since > 0.004 then
                task.wait()
                since = os.clock()
            end
        end)
        if self.docking ~= token or self.actor ~= actor or not self.on then return end
        self.docking, self.docked = nil, actor
        self.sockets = {}
        for _, p in places do
            local cf = self:frame(p.joint)
            p.off = if cf then cf:PointToObjectSpace(p.at) else p.at
            if p.half == 1 and p.k > 1 then table.insert(self.sockets, p) end
        end
        table.sort(self.sockets, function(a, b) return if a.k ~= b.k then a.k > b.k else a.side < b.side end) -- the highest cables first
        if self.gantry.open.L < 0.01 then self.gantry:set_(false) end -- first look at it: the flaps are down and everybody is at work
        self.people:fit(places, self.cradles)
        if arm then
            self.front = front
            self.rel:arm(self:seats(places), function(j) return self:frame(j) end)
            for _, r in self.rel.ropes do r.fresh = true end
        end
        self.wired = if arm then #self.rel.ropes else 0
    end)
end
-- where loose pieces sit: in turn on the front, which everybody sees, and beside the people on the decks
function L:seats(places: { any }): { any }
    local list = {}
    for i = 1, math.max(#places, #self.front) do
        for _, from in { self.front, places } do
            local p = from[(i * 5) % math.max(1, #from) + 1]
            if p then table.insert(list, { at = p.at, out = p.out, joint = p.joint, early = from == self.front }) end
        end
    end
    return list
end
-- Seconds of the release: flaps, bridge, towers, cables (first, and one after the other), loose pieces (from, how long).
local LOOSE = {
    Full = { fold = 1.5, out = 2.2, roll = 3.3, wire = 1.2, gap = 0.36, bits = 2.7, long = 2.9, fast = 1 },
    Short = { fold = 0.7, out = 0.5, roll = 1.4, wire = 0.4, gap = 0.16, bits = 1.5, long = 2, fast = 1.6 },
} :: { [string]: any }
function L:loose(kind: string, at: number, woke: number): string
    local g, rel = self.gantry, self.rel
    local plan = LOOSE[kind]
    if not plan then -- a rematch: it is already free
        if not self.freed then
            self.freed = true
            g:set_(true)
            for _, r in self.rel.ropes do r.fresh = true end
            self.people:reset("clear")
            rel:clear()
            self.wired = 0
        end
        return "clear"
    end
    g.goal.fold = if at > plan.fold then 1 else 0
    g.goal.out = if at > plan.out then 1 else 0
    local n = if at > plan.roll then 1 else 0
    g.goal.L, g.goal.R = n, if at > plan.roll + 0.5 then 1 else 0 -- not like one machine: two crews
    self.wired = math.clamp(#rel.ropes - math.floor((at - plan.wire) / plan.gap) - 1, 0, #rel.ropes)
    self.share = math.clamp((at - plan.bits) / plan.long, 0, 1) * 0.8 + math.clamp(woke / 2.6, 0, 1) * 0.3 -- the last ones come off when the shoulders are let go
    return "clear"
end
function L:service(dt: number, fast: number)
    local set, g, rel = self.set, self.gantry, self.rel
    local home = set.home
    local sound = self.ctx.sound and self.ctx.sound()
    local function say(name: string, at: Vector3, strength: number, size: number?)
        if sound then sound:play(name, home * at, strength, size) end
    end
    local before = g.fold
    g:step(dt * fast, function(what, at) say(if what == "start" then "TowerGo" else "TowerStop", at, 1, 2) end)
    if g.fold > before then -- every deck is heard on its own
        for k, y in g.levels do
            local when = 0.1 + (7 - k) * 0.077
            if before < when and g.fold >= when then say("FlapUp", V(if k % 2 == 0 then 9 else -9, y, 1), 0.7, 1.2) end
        end
    end
    local function frame(joint: string): CFrame? return self:frame(joint) end
    -- cables from the towers to the armour: heavy, and when they are pulled off they swing
    local wired = self.wired or 0
    for i = 1, #rel.ropes do
        local side = if i % 2 == 1 then "L" else "R"
        local s = if side == "L" then -1 else 1
        local k = 7 - (i - 1) // 2
        local a = V(s * (g.inner + 0.05), g.levels[k] - 0.4, g.front + 1.2 + (i % 3) * 0.5) + g:shift(side)
        local p = self.sockets and self.sockets[i]
        local cf = p and i <= wired and frame(p.joint)
        local b = if cf then cf * p.off else nil
        local r = rel.ropes[i]
        if b == nil and not r.free and not r.fresh then
            local at = r.p[r.n]
            say("WireOff", at, 0.8)
            set:puff(7 + i % 2, CFrame.lookAt(at, at + V(s, 0.3, -0.4)), 8)
        end
        rel:wire(i, a, b, if p then 1.22 else 1.05, dt)
    end
    if rel.armed then
        rel:follow(frame)
        local feet = {}
        if self.actor and self.actor.ready then
            for _, j in { "Foot_L", "Foot_R" } do
                local cf = frame(j)
                if cf and cf.Y < 4 then table.insert(feet, cf.Position) end
            end
        end
        rel:step(dt, self.share or 0, feet, function(_, at, speed, heavy)
            local force = math.clamp(speed / 14, 0.1, 1)
            say(if heavy > 0.4 then "BitHeavy" else "BitLight", at, force * (0.5 + heavy), 0.4 + heavy)
            self.spot_ = (self.spot_ or 0) % 6 + 1
            if speed > 5 and heavy < 0.7 then set:burst(8 + self.spot_, CFrame.lookAt(at, at + V(0, 1, 0.3)), math.floor(3 + 5 * force)) end
            if heavy > 0.4 and speed > 4 then set:puff(7 + self.spot_ % 2, CFrame.lookAt(at, at + V(0, 1, 0.2)), math.floor(3 + 5 * heavy)) end
        end)
    end
    -- who stands where
    self.people:step(dt, self.mode or "clear", frame, function(flap)
        if flap.long <= 0 then return false end
        for _, c in self.cradles do
            for _, at in { c.pos, c.goal or c.pos } do
                if math.abs(at.Y - flap.y) < 1.9 and at.X * flap.s > g.inner - flap.long - 2.4 and math.abs(at.X) < g.inner + 2 and math.abs(at.Z - (flap.zed or flap.z)) < 3 then return true end
            end
        end
        return false
    end)
    self.people:burning(self.burns)
    for i = 9, 14 do
        local b = self.burns[i - 8]
        local on = if b then 0.5 + 0.5 * math.sin(self.clock * (1.1 + i * 0.13) + i) else 0 -- a seam, a look, the next seam
        set:spark(i, if b and on > 0.25 then CFrame.lookAt(b[1], b[1] + b[2] + V(0, 0.3, 0)) else nil, if on > 0.25 then on * (if b and b[3] == "Weld" then 0.8 else 0.5) else 0)
    end
end
-- Is this place inside a tower that stands at the machine?
function L:caged(p: Vector3): boolean
    local g = self.gantry
    return g.open.L < 0.6 and math.abs(p.X) > g.inner - g.reach and math.abs(p.X) < g.outer + 0.8 and p.Z > g.front - 0.8 and p.Z < g.back + 0.8 and p.Y < 29.5
end

-- ---- cameras of the place. A shot: from, to (bay frame), lens, drift ----------------------------------------------------------------------------------
function L:look(key: string, from: Vector3, at: Vector3, fov: number, dt: number, drift: Vector3?)
    if self.panel then -- the report covers the left third: what matters stands in the middle of the rest
        local d = at - from
        local right = V(-d.Z, 0, d.X)
        if right.Magnitude > 0.1 then at -= right.Unit * d.Magnitude * math.tan(math.rad(fov / 2)) * 0.42 end
    end
    local cut = self.shot ~= key
    if cut then self.shot, self.shotAt = key, self.clock end
    local t = self.clock - self.shotAt
    local p = from + (drift or V(0, 0, 0)) * (t / (t + 5))
    p = V(math.clamp(p.X, -41, 41), math.clamp(p.Y, 1.2, 46), math.clamp(p.Z, Set.gate + 4, 48))
    self.ctx.view(self.set.home * p, self.set.home * at, fov, dt, cut)
end
-- As look, for the shots that belong over the roof.
function L:sight(key: string, from: Vector3, at: Vector3, fov: number, dt: number, drift: Vector3?)
    local cut = self.shot ~= key
    if cut then self.shot, self.shotAt = key, self.clock end
    local t = self.clock - self.shotAt
    self.ctx.view(self.set.home * (from + (drift or V(0, 0, 0)) * (t / (t + 3))), self.set.home * at, fov, dt, cut)
end
function L:lens(dt: number)
    local bay = self.actor.bay
    if not bay.camera then return false end
    local cf, fov = Maint.lens(bay.camera, self.actor.loco, bay.cameraAt)
    if self:caged(self:local3(cf.Position)) then return false end
    local cut = self.shot ~= bay.camera
    self.shot = bay.camera
    self.ctx.view(cf.Position, cf.Position + cf.LookVector * 10, fov, dt, cut)
    return true
end
function L:close(part: string, i: number, dt: number, key: string)
    local p, out = self:site(part, i)
    -- From the side, so that the people, the tool and the wound stand next to each other; of the two sides the one nearer to the gate, where the light is.
    local side = V(-out.Z, 0, out.X)
    local s = if side.Z <= 0 then 1 else -1
    local from = p + out * 6.5 + side * s * 10.5 + V(0, if p.Y > 20 then 2.6 elseif p.Y < 6 then 2.8 else 1.6, 0)
    local flat = V(from.X, 0, from.Z)
    if flat.Magnitude < 15 then flat = flat.Unit * 15 end -- outside of arms and shoulders
    if flat.Z > 5 and math.abs(flat.X) > 4 then flat = V(math.sign(flat.X) * 5, 0, 15.5) -- behind: between the fixed towers
    elseif math.abs(flat.X) > 7.5 and flat.Z > -5.6 then flat = V(math.sign(flat.X) * 11.2, 0, -7.6) end -- beside: the service towers stand there
    if math.abs(flat.X) > 11.5 and flat.Z < -6 and flat.Z > -16 then flat = V(flat.X * 0.72, 0, -16.5) end -- and there the machine arms
    self:look(key, V(flat.X, from.Y, flat.Z), p + out * 0.7 + V(0, 0.2, 0), 40, dt, side * s * -1.8 + V(0, 0.6, 0))
end

-- ---- a part so heavy that only the crane carries it ----------------------------------------------------------------------------------------------------
local FAR = F(0, -60, 0)
local LIFT = 44 -- how high the hook crosses the bay: whatever hangs on it passes over the heads
-- Hangs `cf` (bay frame) on the hook with two slings.
function L:sling(cf: CFrame, top: number, wide: number)
    local h, set = self.hook, self.set
    local at = V(cf.X, math.min(cf.Y + top, 49.5), cf.Z)
    h.load, h.fast, h.x, h.y, h.z, h.tx, h.ty, h.tz = true, 60, at.X, at.Y, at.Z, at.X, at.Y, at.Z
    for i = 1, 2 do set:rope("Sling" .. i, at - V(0, 0.5, 0), cf.Position + V(if i == 1 then -wide else wide, 0.1, 0), 0.16) end
    self.slung = true
end
function L:unsling()
    if self.slung then
        self.slung = nil
        self.set:put("Sling1", FAR)
        self.set:put("Sling2", FAR)
    end
end
-- The new arm: from the store over the heads to the outside of the shoulder, in from the side, held until its bolts are in. t: seconds of the repair;
-- it leaves the store while the machine still comes home. Everything follows from t, so a client that comes late sees the same.
local LEAVE = -4.6
function L:newArm(t: number, dt: number): boolean
    local job, a, set = self.limb, self.actor, self.set
    if not job or not a.limbs or not a.limbs:has(job.name) then return false end
    local seat = a.limbs:seat(job.name)
    if not seat then return true end
    local u = (t - job.at) / job.long
    if u >= 0.8 then -- let go: it is the arm of this machine now
        a.limbs:hang(job.name, nil)
        a.limbs:tell("", nil, true)
        self:unsling()
        self.hook.load = nil
        return false
    end
    if t < LEAVE then return true end
    if not job.new then -- what hangs there is new
        job.new = true
        local whole = {}
        for _, part in job.parts do
            whole[part] = 1
            local d = self.snap.PartDamage[part]
            for _, plate in d and d.MissingPanels or {} do a.damage:mount(plate) end
        end
        a.damage:set(whole)
    end
    seat = set.home:Inverse() * seat
    job.seat = seat.Position
    local side = if seat.X < 0 then -1 else 1
    local s = math.clamp((t - LEAVE) / (job.at + 0.27 * job.long - LEAVE), 0, 1)
    local store = V(Dress.store.arm.X, math.max(Dress.store.arm.Y, seat.Y * 0.62), 36.6)
    local out = V(side * (math.abs(seat.X) + 5), seat.Y + 0.4, seat.Z)
    local at = store:Lerp(V(store.X, LIFT, store.Z), smooth(s / 0.32))
    at = at:Lerp(V(out.X, LIFT, out.Z), smooth((s - 0.28) / 0.46))
    at = V(at.X, towards(at.Y, out.Y, smooth((s - 0.7) / 0.3)), at.Z)
    local slide = smooth((u - 0.33) / 0.12)
    -- it swings behind the hook and is still before it touches
    local h = math.clamp(dt, 1e-3, 1 / 20)
    local w = job.swing or { last = at, v = V(0, 0, 0), x = V(0, 0, 0), vx = V(0, 0, 0) }
    job.swing = w
    local v = (at - w.last) / h
    v = if v.Magnitude > 40 then w.v else v
    local push = (v - w.v) / h
    w.last, w.v = at, w.v:Lerp(v, 0.35)
    w.vx += (-w.x * 4.4 - w.vx * 1.5 - push * 0.35 / 12) * h
    w.x += w.vx * h
    if w.x.Magnitude > 0.22 then w.x = w.x.Unit * 0.22 end
    local calm = 1 - smooth((u - 0.24) / 0.09)
    local turn = A(w.x.Z * calm, side * 1.5 * (1 - smooth((s - 0.35) / 0.6)), -w.x.X * calm)
    local hang = F(at + V(0, 3, 0)) * turn * F(0, -3, 0) * seat.Rotation
    local cf = if slide > 0 then hang:Lerp(seat, slide) else hang
    a.limbs:hang(job.name, set.home * cf)
    if slide >= 1 and not job.home then
        job.home = true
        local sound = self.ctx.sound and self.ctx.sound()
        if u < 0.6 and sound then
            sound:play("LimbSeat", set.home * seat.Position, 1, 2)
            set:puff(8, CFrame.lookAt(seat.Position, seat.Position + V(side, 0.4, -0.6)), 12)
        end
    end
    self:sling(cf, 3.6, 0.9)
    return true
end
-- The core of the reactor: drawn out along its axis, taken up by the crane, and the other one the same way back.
function L:newCore(u: number): boolean
    local a, set = self.actor, self.set
    local loco = a.loco
    local rest = loco.rest
    if not rest.Turbine or not loco.pose.Torso then return false end
    if u < 0.29 or u >= 0.76 then
        if a.damage.seat.Turbine then
            a.damage:mount("Turbine")
            self:unsling()
        end
        return false
    end
    local seat = set.home:Inverse() * (loco.pose.Torso * F(rest.Turbine - rest.Torso))
    local way = seat.LookVector
    local pull = smooth((u - 0.29) / 0.1) * (1 - smooth((u - 0.64) / 0.1))
    local up = smooth((u - 0.4) / 0.08) * (1 - smooth((u - 0.54) / 0.1))
    local at = seat.Position + way * 5.6 * pull + V(0, (LIFT - 3 - seat.Y) * up, 0)
    local cf = F(at) * seat.Rotation * A(0, 0, u * 9)
    a.damage.gone.Turbine = a.damage.gone.Turbine or { t = 99 }
    a.damage.seat.Turbine = set.home * cf
    if pull > 0.15 then self:sling(F(at), 4.2, 1.5) else self:unsling() end
    return true
end

-- ---- the repair -----------------------------------------------------------------------------------------------------------------------------------------
local OPENS = {
    Chest = { { "Chest_L", "Chest", 0.55 }, { "Chest_R", "Chest", 0.55 }, { "ChestCollar", "Chest", -0.3 } },
    Plate = { { "Plate", "Plate", 0.4 } }, Panels = { { "PanelA", "PanelA", 0.6 }, { "PanelB", "PanelB", 0.5 }, { "PanelC", "PanelC", 0.4 } },
} :: { [string]: any }
-- armour that swings aside for the work; only joints this machine has
function L:open(kind: string, part: string, k: number)
    local loco = self.actor.loco
    local list = OPENS[kind]
    if not list then return end
    local side = if string.find(part, "Left") then "_L" elseif string.find(part, "Right") then "_R" else nil
    for _, o in list do
        for _, s in { "", "_L", "_R" } do
            local j = o[1] .. s
            if loco.rest[j] and (s == "" or side == nil or s == side) then
                local d = if string.sub(j, -2) == "_L" then -1 elseif string.sub(j, -2) == "_R" then 1 else 0
                loco.panels[j] = if k < 1e-3 then nil else Maint.hinge(o[2], d, o[3] * k)
            end
        end
    end
end
function L:fit(work: any, used: { [any]: boolean }): any
    local need = work.crew
    local best, most = nil, -1
    for _, c in self.cradles do
        if not used[c] then
            local n = 0
            for _, trade in need do if table.find(c.trades, trade) then n += 1 end end
            if n > most then best, most = c, n end
        end
    end
    return best
end
-- who does what is settled once, when the report arrives
function L:assign(snap: any)
    self.snap, self.roster, self.plates, self.work, self.limb = snap, {}, {}, {}, nil
    local last = nil
    local loco = self.actor.loco
    local function has(what: string): boolean
        if what == "Plasma" then return loco ~= nil and loco.clips ~= nil and loco.clips.caster ~= nil end
        return self.actor.name == "Gipsy" or self.actor.name == "Striker"
    end
    for i, j in snap.RepairRequirements.Jobs do
        self.work[i] = Plan.of(j, has)
        if j.Work == "Limb" then
            self.limb = self.limb or { name = snap.LostLimb, at = j.Start, long = math.max(0.5, j.Seconds), parts = {} }
            table.insert(self.limb.parts, j.Part)
        end
        local c = nil
        if not j.Aside then
            c = self:fit(self.work[i], if last then { [last] = true } else {})
            last = c
        end
        self.roster[i] = c
        local d = snap.PartDamage[j.Part]
        self.plates[i] = d and d.MissingPanels or {}
    end
end
function L:dim()
    self.set.flood.Brightness, self.set.flood.Range = 0, 30
    self.set:put("Flood", F(0, -60, 0))
end
function L:repair(t: number, dt: number): any
    local a, snap, set = self.actor, self.snap, self.set
    local now = Plan.at(snap, t)
    local jobs = snap.RepairRequirements.Jobs
    local health = {}
    for i, j in jobs do
        if j.Work == "Limb" then continue end -- the new arm brings its own
        local h = now.heal[j.Part] or 0
        health[j.Part] = Plan.health(snap, j.Part, if h >= 1 then 1 elseif h > 0.55 then 0.5 else 0)
        for _, plate in self.plates[i] do
            if h >= 1 and a.damage.gone[plate] then a.damage:mount(plate) end
        end
    end
    a.damage:set(health)
    for i = 1, 8 do set:spark(i, nil, 0) end
    for _, arm in self.arms do arm.goal, arm.wayTo = nil, nil end
    self.hook.load = nil
    self:dim()
    local cur = now.current
    now.arm = self:newArm(t, dt)
    if not now.arm and not (cur and cur.Part == "Reactor") then
        self:unsling()
        if a.damage.seat.Turbine then a.damage:mount("Turbine") end
    end
    if cur then
        local w = self.work[now.index]
        now.work = w
        local c = self.roster[now.index]
        local p, out = self:site(cur.Part, 1)
        local swing = w.crane and #self.plates[now.index] > 0 and now.u < 0.52 -- a plate comes in on the hook: the platform waits below it
        local deck = V(p.X, math.max(0.35, p.Y - (if swing then 4.6 else 0.75)), p.Z) + out * (if swing then 3 else 1.35)
        local limb = cur.Work == "Limb"
        local core = cur.Part == "Reactor" and cur.Severity >= 3 and self:newCore(now.u)
        if limb then -- before the shoulder: the arm comes down beside it
            local k = if p.X < 0 then -1 else 1
            local q = self.limb.seat or p -- as high as the joint: the forearm hangs below the deck
            deck, out = V(q.X + k * 1.2, q.Y - 1, q.Z - 4.5), V(0, 0, -1)
        elseif core then -- beside the way of the core
            deck, out = V(p.X + 5.6, p.Y - 1.6, p.Z - 4.6), V(0.8, 0, -0.6)
        end
        c.acts = if now.step == "Work" then w.act elseif now.step == "Inspect" then { "Point", "Tablet" } elseif now.step == "Test" then { "Signal", "Tablet" } else { "Wrench", "Wrench" }
        self:send(c, deck, -out, cur.Seconds * 0.15)
        local along = V(-out.Z, 0, out.X)
        if along.Z > 0 then along = -along end
        if limb then
            local q = self.limb.seat or p
            set:put("Flood", CFrame.lookAt(q + V((if q.X < 0 then -1 else 1) * 8, 4.5, -5.5), q - V(0, 1.5, 0)))
        else
            set:put("Flood", CFrame.lookAt(p + out * 5.5 + along * 5.4 + V(0, 2.8, 0), p))
        end
        set.flood.Brightness = 3.6
        -- the next team is already on its way
        for i = now.index + 1, #jobs do
            if not jobs[i].Aside then
                local n = self.roster[i]
                if n ~= c and not (limb and now.u < 0.8) then
                    local q, way = self:site(jobs[i].Part, 1)
                    n.acts = { "Look", "Tablet" }
                    self:send(n, V(q.X, math.max(0.35, q.Y - 0.75), q.Z) + way * 6, -way, cur.Seconds * 0.8)
                end
                break
            end
        end
        local opened = if now.step == "Open" then smooth(now.k) elseif now.step == "Work" then 1 elseif now.step == "Close" then 1 - smooth(now.k) else 0
        self:open(w.open, cur.Part, opened)
        local work = now.step == "Work"
        if (work or now.step == "Close") and w.tool ~= "Wipe" and not limb and not core then
            for _, arm in self.arms do
                local tip = p + out * 0.35 + V(math.sin(self.clock * 1.3) * 0.5, math.cos(self.clock * 0.9) * 0.4, 0)
                if arm.k * (p.X + 0.01) > 0 and self:reach(arm, tip) then
                    arm.goal, arm.wayTo = tip, -out
                    if work and (arm.tip - tip).Magnitude < 0.8 then set:spark(arm.k + 2, CFrame.lookAt(arm.tip, arm.tip + out + V(0, 0.4, 0)), if w.tool == "Grind" then 0.5 else 0.8) end
                end
            end
            if work and (table.find(w.act, "Weld") or table.find(w.act, "Grind")) then
                local q = p + V(-out.Z, 0, out.X) * 0.7
                set:spark(4, CFrame.lookAt(q + out * 0.2, q + out + V(0, 0.5, 0)), 0.55 + 0.45 * math.sin(self.clock * 1.7))
            end
        end
        if limb and work and now.u > 0.47 and self.limb.seat then -- the two on the deck weld round the joint; the machine arm would stand before it
            local q = self.limb.seat
            local k = if q.X < 0 then -1 else 1
            local a1 = self.clock * 0.55
            for i, on in { 0.75, 0.6 } do
                local b = a1 + i * 2.4
                local at = q + V(k * (0.7 + 0.5 * math.sin(b)), 1.1 * math.cos(b), -1.7)
                set:spark(i + 2, CFrame.lookAt(at, at + V(k * 0.5, 0.4, -1)), on * (0.55 + 0.45 * math.sin(self.clock * (1.3 + i * 0.4) + i)))
            end
        end
        if w.open == "Vent" and now.step == "Open" then
            self.vented = (self.vented or 0) - dt
            if self.vented <= 0 then
                self.vented = 0.35
                set:puff(8, CFrame.lookAt(p, p + out + V(0, 0.5, 0)), 9)
            end
        end
        local gun = opened > 0.3
        for _, k in { "L", "R" } do
            local mine = gun and (k == "L") == (string.find(cur.Part, "Left") ~= nil)
            a.loco.keep[k].blade = if mine and (w.open == "Weapon" or w.open == "Blade") then true else nil
            a.loco.keep[k].caster = if mine and w.open == "Plasma" then 1 else nil
        end
        -- a lost plate comes on the hook and is held there until its bolts are in
        local plate = self.plates[now.index][1]
        if plate and self.free and self.free[plate] and a.damage.gone[plate] then
            local seat = set.home:Inverse() * self.free[plate]
            local u = now.u
            local from = V(-32, 9, 24)
            local over = V(seat.X, 38, seat.Z) + out * 7
            local at = if u < 0.12 then from:Lerp(V(from.X, 40, from.Z), smooth(u / 0.12)) elseif u < 0.26 then V(from.X, 40, from.Z):Lerp(over, smooth((u - 0.12) / 0.14)) elseif u < 0.36 then over:Lerp(seat.Position + out * 6, smooth((u - 0.26) / 0.1)) else (seat.Position + out * 6):Lerp(seat.Position, smooth((u - 0.36) / 0.14))
            a.damage.seat[plate] = set.home * (F(at) * seat.Rotation * A(0, 0.5 * (1 - smooth((u - 0.2) / 0.25)), 0))
            local h = self.hook
            h.load, h.fast, h.x, h.y, h.z = true, 60, at.X, at.Y + 3.2, at.Z
            h.tx, h.ty, h.tz = at.X, at.Y + 3.2, at.Z
        end
    end
    -- what is done beside: small repairs in turn, by whoever hangs free
    local aside = {}
    for _, j in jobs do
        if j.Aside and j.Work ~= "Limb" then
            local q = self:site(j.Part, 1)
            if not (now.arm and self.limb.seat and q.X * self.limb.seat.X > 3) then table.insert(aside, j) end -- nobody hangs where the arm comes in
        end
    end
    if #aside > 0 and not now.done then
        local j = aside[math.min(#aside, math.floor(t / now.total * #aside) + 1)]
        for _, c in self.cradles do
            if not table.find(self.roster, c) then
                local q, way = self:site(j.Part, 1)
                c.acts = { "Wipe", "Wrench" }
                self:send(c, V(q.X, math.max(0.35, q.Y - 0.75), q.Z) + way * 1.35, -way, 1.6)
                break
            end
        end
    end
    return now
end
function L:rest(long: number, far: number?)
    for _, c in self.cradles do
        c.acts = nil
        self:send(c, ring(c.rest[1], RING + 3 + (far or 0), if far then c.rest[2] + 14 else c.rest[2]), V(0, 0, 1), long)
    end
    for _, arm in self.arms do arm.goal, arm.wayTo = nil, nil end
    for i = 1, 8 do self.set:spark(i, nil, 0) end
    self:dim()
    self.hook.load = nil
    self:unsling()
end

-- ---- one frame of the bay -------------------------------------------------------------------------------------------------------------------------------
-- d: the server's data. actor: the pilot's machine (MechActor). free: the player only looks around. Returns what the panel shows.
function L:step(d: any, actor: any, dt: number, o: any): any
    self:enter(o)
    self.crew.most = if o.lite then 16 elseif o.less then 32 else 99
    self.clock += dt
    local set, home = self.set, self.set.home
    local new = self.actor ~= actor
    self.actor = actor
    local ready = actor.ready
    if new or self.fresh or (ready and not self.placed) then
        self.fresh, self.placed, self.standing = false, ready, nil
        self.docked, self.docking, self.freed = nil, nil, nil
        self.gantry:set_(false)
        for _, r in self.rel.ropes do r.fresh = true end
        self.gantry.fold = 1 -- nothing to stand at yet
        self.people:empty()
        for _, flap in self.gantry.flaps do flap.long, flap.up = 0, 1 end
        self.rel:clear()
        self.wired, self.share = 0, 0
        if ready then
            actor.reset()
            actor.loco:place(home.X, home.Z, 0)
            actor.bay:play(Startup.profiles[actor.name].bay)
            self.standing, self.stoodAt = "Bay", self.clock
        end
    end
    local bay = d.bay
    if bay and bay.snap and bay.rev ~= self.rev then
        self.rev, self.report, self.checked, self.asked = bay.rev, bay.snap, false, nil
        self:assign(bay.snap)
        self.local_, self.told = -(bay.back or 0), false
    elseif bay and not bay.snap and bay.rev ~= self.rev and (self.asked or -9) < self.clock - 2 then
        self.asked = self.clock
        self.ctx.send("Bay", 0)
    end
    local view: any = { state = "Idle", snap = nil }
    self.panel = false
    local light, heal = { 1, 1, 1, 0 }, nil
    local power, alarm, gate, clamp, link = if ready then 1 else 0.25, 0, 0, 1, 1
    local own = self.report and actor.name and bay and bay.rev == self.rev and self.report.MechId == d.frame
    local input = { x = home.X, z = home.Z, yaw = 0 }
    local carry = F()
    local sled = false
    local shot: (() -> ())? = nil
    local prep = d.prep
    local mode, fast, rise = "work", 1, 1
    local g = self.gantry
    local closed = true -- do the towers belong at the machine now
    if ready and own and not self.told then -- the machine as the match left it, also for a client that came back later
        self.told = true
        self:assign(self.report)
        actor.told(self.report.Packed, true)
        if self.limb and actor.limbs then
            actor.limbs:tell(self.report.LostLimb, nil, true)
            if actor.gear.torn then actor.gear:torn(self.report.LostLimb, 8) end -- the stump still spits
        end
        actor.damage:set((function()
            local list = {}
            for part, p in self.report.PartDamage do list[part] = p.Integrity / math.max(1, p.MaximumIntegrity) end
            return list
        end)())
    end
    local function stand(clip: string, tag: string)
        if self.standing ~= tag then
            self.standing, self.stoodAt = tag, self.clock
            actor.bay:play(clip)
        end
    end

    if self.viewed and not (prep or o.photo and ready and self.state == "Idle") then -- the towers come back, and measure it again
        self.viewed, self.docked, self.docking, self.standing = nil, nil, nil, nil
        if ready then actor.loco:stop() end
    end
    if self.inside and not (ready and prep) then -- called off while the pilots were joining
        self.inside:Destroy()
        self.inside = nil
    end
    if ready and prep then
        -- ---- before a match: the bay lets go, the machine wakes in its own way, the gate opens -----------------------------------------------------------
        self.state = "Prep"
        if self.prepId ~= prep.id then self.prepId, self.prepAt, self.standing = prep.id, prep.at, nil end
        self.prepAt += dt
        if math.abs(self.prepAt - prep.at) > 0.6 then self.prepAt = prep.at end
        local phase, k, sec = Prep.at(prep.kind, d.frame, self.prepAt)
        view = { state = "Prep", phase = phase, k = k, prep = prep, at = self.prepAt }
        if not self.cleared then
            self.cleared = true
            for part in actor.damage.level do actor.damage:set({ [part] = 1 }) end
            for plate in table.clone(actor.damage.gone) do actor.damage:mount(plate) end
            table.clear(actor.loco.panels)
            self:rest(if prep.kind == "Full" then 4 else 1.6, 9)
        end
        fast = if LOOSE[prep.kind] then LOOSE[prep.kind].fast else 1
        mode = self:loose(if self.viewed then "Free" else prep.kind, self.prepAt, if phase == "Startup" then sec elseif phase == "Launch" or phase == "Drop" or phase == "Done" then 9 else 0)
        rise = if (phase == "Clear" and sec > 4) or not (phase == "Found" or phase == "Clear") then 0 else 1
        if prep.kind == "Full" and (phase == "Found" or phase == "Clear" or phase == "Sync") then Pilot.let() elseif not self.inside then Pilot.keep() end
        local woke = phase == "Startup" or phase == "Launch" or phase == "Drop" or phase == "Done"
        local before = phase == "Found" or phase == "Clear" or phase == "Sync"
        if before then
            stand(Startup.profiles[actor.name].bay, "Bay")
            link = if phase == "Found" then 1 elseif phase == "Clear" then 1 - k else 0
            clamp = if phase == "Clear" and k > 0.75 then 1 - (k - 0.75) * 1.2 elseif phase == "Sync" then 0.7 else 1
            power = if phase == "Sync" then 0.55 else 1
        elseif woke then
            link, clamp = 0, if prep.kind == "Full" then 0.7 else 0.4
            stand(Startup.clip(actor.name, if prep.kind == "Full" then "full" elseif prep.kind == "Short" then "short" else "emergency"), "Up")
            alarm = 0.6
            if actor.bay.clip == nil or phase ~= "Startup" then clamp = 0 end
        end
        -- it stays where it stands until the crews have it: no step out of the bay
        local sky = Prep.sky[prep.kind]
        local out = self.prepAt - Prep.from(prep.kind, d.frame, "Launch")
        view.sky = Prep.state(prep.kind, d.frame, self.prepAt)
        if sky then
            if out > sky.cable[1] then clamp = if out < sky.free then 1 else 0 end -- the clamps hold it once more until the cables do
            if out > sky.roof[1] - 3 then self:ascend(prep.kind, out, input, dt, o.less == true) end
            view.dark = smooth((out - sky.lift[2] + 0.4) / 0.4)
        elseif phase == "Launch" or phase == "Done" then
            view.dark = if phase == "Done" then 1 else smooth((k - 0.4) / 0.6)
        end
        if prep.kind == "Full" and phase == "Clear" and k > 0.15 and not self.inside then -- the pilots need a moment to be made: the room stands ready before the lens goes in
            self.inside = Cockpit.new(self.set.home * ROOM, prep.partner ~= nil, o.less == true, { paint = Pilot.paint[Pilot.crew[actor.name] or "Slate"], look = Pilot.faces[actor.name] })
        end
        if self.inside and phase ~= "Clear" and (phase ~= "Sync" or sec >= Cockpit.long) then
            self.inside:Destroy()
            self.inside = nil
        end
        if phase == "Clear" and prep.kind == "Full" and sec > 2 then -- light where the pieces land
            set:put("Flood", CFrame.lookAt(V(-8.5, 5.5, -15), V(0.5, 1.5, 0)))
            set.flood.Brightness = 5
        elseif prep.kind == "Full" and phase == "Launch" and out < 1.6 then -- an edge of light on the signaller
            set:put("Flood", CFrame.lookAt(V(19.4, 4.2, -20.6), V(13.8, 0.6, -17.5)))
            set.flood.Brightness = 4
        elseif set.flood.Brightness > 0 then
            self:dim()
        end
        shot = function()
            if phase == "Found" then
                self:look("found", V(12, 3, -27), V(0, 13, 0), 56, dt, V(-4, 1.5, 4))
            elseif phase == "Clear" then
                if prep.kind ~= "Full" then self:look("clear", V(11, 4, -22), V(1, 13, 0), 56, dt, V(-4, 2, 2)) -- short: one picture is enough
                elseif sec < 1.9 then self:look("clear1", V(-4, 20.5, -20), V(-7.5, 17, 0), 44, dt, V(2, -2.5, 3)) -- they run, the decks fold behind them, the cables jump off
                elseif sec < 3.6 then self:look("clear2", V(9.5, 2, -15.5), V(1.5, 13.5, 0), 62, dt, V(-3.5, 0.6, 1.5)) -- what held it comes down, the towers part
                else self:look("clear3", V(-9.6, 1.2, -11.5), V(-1.5, 2.6, 0), 52, dt, V(3, 0.2, 1)) end -- and hits the floor beside its feet
            elseif phase == "Sync" and prep.kind == "Full" and sec < Cockpit.long then -- inside first, then the head from outside as the eyes wake
                self.inside = self.inside or Cockpit.new(self.set.home * ROOM, prep.partner ~= nil, o.less == true, { paint = Pilot.paint[Pilot.crew[actor.name] or "Slate"], look = Pilot.faces[actor.name] })
                local p, at, fov = self.inside:step(sec)
                self.ctx.view(p, at, fov, dt, true)
                self.shot = "cockpit"
            elseif phase == "Sync" then
                self:look("sync", V(4.6, 25, -13), V(0, 22.6, 0), 42, dt, V(-4.4, -0.4, 5))
            elseif phase == "Startup" and self:lens(dt) then
                return
            elseif sky then
                local h = input.high or 0
                local full = prep.kind == "Full"
                local torso = self:local3(actor.loco.pose.Torso.Position)
                if full and out < 1.6 then -- the eyes of a technician behind the signaller, who is one stud tall: the whole machine stands over both of them
                    self:sight("eyes", V(16.16, 0.55, -18.72), V(1.5, 11.6, 0), 70, dt, V(-0.12, 0.05, 0.12))
                elseif out < 0 then -- low beside its foot: the leaves part, the light runs down the chest
                    self:sight("roof", V(-11, 3.2, -21), V(1.5, 33, 1), 72, dt, V(2.5, 0.6, 1.5))
                elseif full and out < 2.4 then -- on the roof, under the crews: the cables go down
                    self:sight("crews", V(17, 63.4, -43), V(0, 74, 0), 66, dt, V(-3, 0.4, 2))
                elseif out < sky.free + 0.25 then -- at the shoulder: the hooks go in, the cables draw tight, the clamps let go
                    self:sight("hooks", V(9.5, torso.Y + 10.5, -10.5), V(0, torso.Y + 4.5, 0.6), 54, dt, V(-1, 1.2, -0.5))
                elseif h < 13 then -- the feet leave the base
                    self:sight("feet", V(-8.5, 1.8, -13), V(0, 3 + h * 0.75, 0), 58, dt)
                elseif h < 34 then -- from below against the open sky
                    self:sight("under", V(3.5, 4.5, -17), V(0, 14 + h, 0), 68, dt)
                else -- over the roof: first the head, then all of it comes out of the hole
                    self:sight("over", V(-17, 64.6, -45), V(0, math.max(63, h + 13), 0), 62, dt, V(3, 1, 3))
                end
            else
                self:look("again", V(8, 6, -26), V(0, 15, 0), 54, dt, V(-2, 1, 1))
            end
        end
    elseif ready and own and not self.checked then
        -- ---- home from a match -----------------------------------------------------------------------------------------------------------------------------
        self.cleared = false
        local snap = self.report
        self.local_ += dt
        local truth = if bay.at < 0 then -(bay.back or 0) else bay.at - (bay.back or 0)
        if math.abs(self.local_ - truth) > 0.7 then self.local_ = truth end
        local t = self.local_
        local bad = Plan.held(snap)
        local back = 1 + t / 5 -- 0 at the gate, 1 in place
        view = { state = "Repair", snap = snap }
        self.panel = not o.home and not o.photo
        if t < 0 then
            self.state, view.state = "Return", "Return"
            if self.gone_ ~= self.rev then
                self.gone_ = self.rev
                g:set_(true)
            for _, r in self.rel.ropes do r.fresh = true end
            self.people:reset("clear")
                self.rel:clear()
                self.wired, self.docked, self.docking = 0, nil, nil
            end
            mode, closed, rise = "clear", false, 0
            gate, alarm = 1 - smooth((back - 0.55) / 0.3), if bad then 1 else 0.35
            link, clamp = 0, smooth((back - 0.88) / 0.12)
            if bad then -- it cannot walk: the sled brings it, held upright, its back to the bay
                stand("HeldHeavy", "Held")
                sled = true
                local z = -46 * (1 - smooth(back / 0.82))
                carry = F(0, 0.7 * (1 - smooth((back - 0.82) / 0.1)), z)
                set:put("Sled", F(0, -0.7 * smooth((back - 0.82) / 0.1), z))
            else -- it walks in and the floor turns it round
                stand(Startup.profiles[actor.name].bay, "Walk")
                actor.bay:Skip()
                actor.loco:stop()
                local z = -44 * (1 - math.min(1, back / 0.6)) ^ 1.3
                input.z, input.yaw = home.Z + z, math.pi
                carry = A(0, -math.pi * smooth((back - 0.64) / 0.3), 0)
                if back > 0.98 then
                    actor.loco:place(home.X, home.Z, 0)
                    input.z, input.yaw, carry, self.standing = home.Z, 0, F(), nil
                end
                if self.fresher ~= self.rev then
                    self.fresher = self.rev
                    actor.loco:place(home.X, input.z, math.pi)
                end
            end
            self:rest(2.5, 5)
            self:newArm(t, dt)
            local z = if bad then carry.Z else input.z - home.Z
            set:put("Flood", CFrame.lookAt(V(-12, 6, z + 19), V(0, 17, z))) -- the gate is the darkest place of the bay, and the cameras look out of it
            set.flood.Brightness, set.flood.Range = 7, 52
            shot = function()
                local z = if bad then carry.Z else input.z - home.Z
                if back < 0.5 then self:look("back1", V(14, 3.2, -17), V(0, 14, z), 56, dt, V(-2, 0, 3)) else self:look("back2", V(-18, 9, -31), V(0, 15, z * 0.6), 50, dt, V(5, 4, 3)) end
            end
        else
            self.state = "Repair"
            local now = self:repair(t, dt)
            heal = now.heal
            view.now = now
            local share = t / math.max(1, now.total)
            if bad and share < 0.6 then stand("HeldHeavy", "Held") else stand("HeldLight", "HeldLight") end
            alarm = if bad and share < 0.15 then 0.8 * (1 - share / 0.15) else 0
            if bad and share < 0.6 and self.docked == nil then closed = false end -- held in the air on hooks: the towers come when it stands
            if now.done then
                self.checked, self.checkAt = true, self.clock
                self:rest(2.4)
                for part in actor.damage.level do actor.damage:set({ [part] = 1 }) end
                for plate in table.clone(actor.damage.gone) do actor.damage:mount(plate) end
                for kind in OPENS do self:open(kind, "", 0) end
                for _, k in { "L", "R" } do actor.loco.keep[k].blade, actor.loco.keep[k].caster = nil, nil end
                if actor.limbs then actor.limbs:tell("", nil, true) end
                self.state, self.standing = "Check", "Check"
                local main = snap.RepairRequirements.Jobs[1]
                actor.bay:play(Startup.after(actor.name, if main then main.Part else "Chest"))
            end
            shot = function()
                if o.focus and snap.PartDamage[o.focus] then
                    self:close(o.focus, 1, dt, "focus" .. o.focus)
                elseif now.arm and now.current and now.current.Work == "Limb" and now.u < 0.47 then
                    local k = if snap.LostLimb == "ArmL" then -1 else 1
                    if now.u < 0.2 then self:look("crane", V(-k * 13, 8, -33), V(k * 5, 27, 8), 58, dt, V(k * 3, 1, 1)) else self:look("seat", V(k * 17, 23, -21), V(k * 6.5, 21, 0), 46, dt, V(-k * 2, 0.6, 1.5)) end
                elseif now.current and now.current.Work == "Limb" and self.limb and self.limb.seat then -- from the side, past the deck, into the joint
                    local q = self.limb.seat
                    local k = if q.X < 0 then -1 else 1
                    self:look("joint", V(k * 16.5, q.Y + 2.4, -8.5), q + V(k * 0.6, -1.6, 0), 40, dt, V(k * -1.6, -0.5, -0.5))
                elseif now.current and now.current.Part == "Reactor" and now.current.Severity >= 3 and actor.loco.rest.Turbine and now.u > 0.24 and now.u < 0.8 then
                    local y = self:site("Reactor", 1).Y
                    self:look("core", V(12, y + 2.5, -20), V(-0.5, y + 0.6, -5), 46, dt, V(-2, -0.6, 1))
                elseif now.current and not (now.stepIndex == 1 and now.index % 2 == 0) then
                    self:close(now.current.Part, 1, dt, "job" .. now.index .. (if now.stepIndex >= 4 then "b" else "a"))
                else
                    self:look("wide" .. (now.index or 0), V(-24, 12, -30), V(0, 15, 0), 50, dt, V(6, 5, 2))
                end
            end
        end
    else
        self.cleared = false
        if self.state == "Check" and ready then
            view = { state = "Check", snap = self.report, left = 0 }
            shot = function() if not self:lens(dt) then self:look("ready", V(-11, 6, -34), V(0, 15, 0), 50, dt) end end
            if actor.bay.clip == nil or self.clock - self.checkAt > 5 then self.state = "Ready" self.readyAt = self.clock end
        elseif self.state == "Ready" and self.clock - self.readyAt < 2.6 then
            view = { state = "Ready", snap = self.report }
            shot = function() self:look("ready", V(-11, 6, -34), V(0, 15, 0), 50, dt, V(3, 1, -2)) end
        else
            self.state = "Idle"
            if ready then stand(Startup.profiles[actor.name].bay, "Bay") end
            if o.photo and ready then -- the viewer: the bay lets go, so that the machine can be looked at from everywhere and can move
                self.viewed = (self.viewed or 0) + dt
                mode, rise, fast = self:loose("Short", self.viewed, 0), 0, LOOSE.Short.fast
                if self.viewed > 3.6 then clamp, link = 0, 0 end
                view.free = self.viewed > 4.6 and g.open.L == 1 and g.open.R == 1
                if o.motion and o.motion ~= self.motion and view.free then
                    self.motion = o.motion
                    actor.play(o.motion[1], nil, o.motion[2])
                end
            end
            if self.wasBusy then self:rest(3) end
            if not self.viewed then self:chores() end
            if ready and self.docked and not self.viewed and not self.rel.armed and g.fold < 0.02 and self.clock - (self.stoodAt or 0) > 1.5 then self:dress() end
        end
    end
    self.wasBusy = self.state ~= "Idle"
    if self.state ~= "Prep" and self.air then self:land() end -- called off
    if self.viewed and self.state ~= "Prep" then
        Pilot.let()
    elseif self.state ~= "Prep" then
        Pilot.let()
        local n = if closed then 0 else 1
        g.goal.L, g.goal.R, g.goal.out, g.goal.fold = n, n, n, if closed and self.docked then 0 else 1
        self.share = 0
        self.freed = nil
        if ready and closed and not self.docked and not self.docking and self.clock - (self.stoodAt or 0) > 0.6 then self:dock(actor, self.state == "Idle") end
    end
    self.mode = mode
    -- ---- everything goes to where it should be -------------------------------------------------------------------------------------------------------------
    local function ease(name: string, goal: number, rate: number) self[name] += math.clamp(goal - self[name], -rate * dt, rate * dt) end
    ease("power", power, 1.4)
    ease("alarm", alarm, 1.5)
    ease("gate", gate, 0.75)
    ease("clamp", clamp, 1.2)
    ease("link", link, 0.8)
    ease("rise", rise, 0.8)
    if ready and not sled and self.rise > 0 and carry == F() then carry = F(0, 0.5 * self.rise, 0) end
    if not sled and set.movers.Sled.cf ~= F(0, -9, 0) then set:put("Sled", F(0, -9, 0)) end
    if ready then
        local more = actor.bay:step(dt)
        local b = actor.bay
        input.spin, input.blade = more.spin, more.blade
        local pose = actor.loco:step(dt, input)
        if carry ~= F() then
            local T = home * carry * home:Inverse()
            for j, cf in pose do pose[j] = T * cf end
        end
        self.free = {}
        for plate in actor.damage.gone do self.free[plate] = pose[plate] end
        light = { b.reactor, b.visor, b.lamps, b.blue }
        actor.inside = false
        actor.x, actor.z = input.x, input.z
        actor.gear.less = o.less
        actor.show(pose, V(home.X, 0, home.Z), dt, light, heal)
        self.xray:step(o.xray == true and (o.photo or self.state == "Repair"), actor, dt)
        if self.air then self.air:fly(dt, Deployment.hooks(actor.name, pose.Torso, actor.loco.scale), home.Y, home.LookVector) end
        actor.body:inside(false)
    elseif actor.block and not actor.failed and Rep:FindFirstChild("MechData") then
        actor.block.root.Parent = nil -- the lamps stay low until the real one stands there
    else
        actor.draw({ x = home.X, z = home.Z, yaw = 0, hp = 100, step = 0, walk = 0, hit = 0, action = "", aim = 0, guard = 0 }, self.clock, dt, if o.less then 2 else 0)
    end
    for _, c in self.cradles do self:cradle(c, dt) end
    for _, a in self.arms do self:machineArm(a, dt) end
    self:life(dt)
    self:hold(dt)
    self:service(dt, fast)
    do -- another machine of the fleet stands next door, for as long as nothing goes on here
        local key = d.frame % 4 + 1
        local data, name = Fleet.data(false, key)
        self.next:step(dt, ready and self.state == "Idle" and not o.lite, name, data)
    end
    local cam = workspace.CurrentCamera
    local eye = if self.eye then self.eye else cam and cam.CFrame.Position
    self.crew:step(dt, eye, cam and cam.CFrame.LookVector)
    set:step(dt, self.power, self.alarm, o.less)
    if shot and not o.home then
        shot()
    else
        if o.photo and o.lens then
            local at = V(0, 13.4, 0)
            self:look("photo", at + o.lens, at, 50, dt)
        else
            local theta = -0.24 + math.sin(self.clock * 0.11) * 0.2
            local at = V(7.5, 13.4, 0)
            self:look("home", at + V(-math.sin(theta) * 36, -5.5 + 2.4 * math.sin(self.clock * 0.07), -math.cos(theta) * 36), at, 50, dt)
        end
    end
    view.home = o.home or shot == nil
    return view
end
-- the small things that hold the armour while the bay has it: bolted on again when nobody looks at them
function L:dress()
    local list = {}
    for _, h in self.people.hands do
        if h.place then
            local cf = self:frame(h.place.joint)
            if cf then table.insert(list, { at = cf * h.place.off, out = h.place.out, joint = h.place.joint }) end
        end
    end
    self.rel:arm(self:seats(list), function(j) return self:frame(j) end)
    for _, r in self.rel.ropes do r.fresh = true end
    self.wired = #self.rel.ropes
end
-- light work on a machine that has nothing wrong: one team at the shoulder, one at the core, changing places now and then
function L:chores()
    if (self.choreAt or 0) > self.clock or not self.actor.ready then return end
    self.chore = (self.chore or 0) % 4 + 1
    self.choreAt = self.clock + 9
    local list = { { 1, "LeftShoulder", { "Wrench", "Tablet" } }, { 2, "Reactor", { "Lever", "Tablet" } }, { 3, "LeftForearm", { "Weld", "Wrench" } }, { 4, "RightShoulder", { "Wipe", "Look" } } }
    local j = list[self.chore]
    local c = self.cradles[j[1]]
    local p, out = self:site(j[2], 1)
    for i, o in self.cradles do
        if o ~= c and self.chore % 2 == 1 and i % 2 == 0 then
            o.acts = nil
            self:send(o, ring(o.rest[1], RING + 3, o.rest[2]), V(0, 0, 1), 4)
        end
    end
    c.acts = j[3]
    self:send(c, V(p.X, p.Y - 0.75, p.Z) + out * 1.4, -out, 4)
end
return L
