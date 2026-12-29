--!strict
-- A limb that came off: it leaves the way the blow went, turns over, strikes the ground, slides out and stays there. The stump stays closed.
-- The server only names what is lost (m.lost, e.lost: "ArmL", "Tail", several with a space between); everything here is a picture of it.
-- Foes are prepared by tools/mech_cut060.py (spec.cuts, spec.twins). A machine is made of rigid pieces, so its arm simply leaves the shoulder.
local V, F = Vector3.new, CFrame.new
local L = {}
L.__index = L
local STAY = { Shoulder = true, Plate = true, Chest = true, Thigh = true, Shin = true, Foot = true, Toe = true, Heel = true, Piston = true, Prop = true, Pelvis = true, Knee = true, Hip = true, Vent = true, Tube = true, Rack = true } :: { [string]: boolean }
local KEEP = 40 -- seconds before it sinks away

function L.cuts(spec: any): { [string]: any }
    if spec.cuts then return spec.cuts end
    local out = {} :: { [string]: any }
    for _, t in { "L", "R" } do
        if spec.joints["UpperArm_" .. t] then
            local go = {}
            for name in spec.joints do
                local base, side = string.match(name, "^(.-)%d*_([LR])$")
                if side == t and not STAY[base :: string] then table.insert(go, name) end
            end
            table.sort(go)
            out["Arm" .. t] = { root = "UpperArm_" .. t, stay = if spec.joints["Shoulder_" .. t] then "Shoulder_" .. t else "Torso", go = go }
        end
    end
    return out
end
local TIP = { Index = true, Middle = true, Ring = true, Pinky = true, Thumb = true, Wing = true, Tail = true } :: { [string]: boolean }
local function tip(j: string): boolean
    return TIP[string.match(j, "^(%u%l+)") or ""] == true
end
L.tip = tip
function L.new(loco: any): any
    local spec = loco.spec
    return setmetatable({ loco = loco, cuts = L.cuts(spec), twins = spec.twins or {}, gone = {}, told = "", heard = {}, dir = nil }, L)
end
function L:has(name: string): boolean
    return self.gone[name] ~= nil
end
-- text: what is lost, as the server says. dir: the way of the blow (world, unit). quiet: it was lost before this body was seen.
function L:tell(text: string?, dir: Vector3?, quiet: boolean?): { string }
    local fresh = {}
    text = text or ""
    if text == self.told then return fresh end
    self.told = text
    local now = {} :: { [string]: boolean }
    for name in string.gmatch(text :: string, "%a+") do
        now[name] = true
        if self.cuts[name] and not self.gone[name] then
            self.gone[name] = { t = if quiet then KEEP + 9 else 0, dir = dir or V(0, 0, 0) }
            table.insert(fresh, name)
        end
    end
    for name in self.gone do
        if not now[name] then self.gone[name] = nil end -- a new match, or the bay put it back
    end
    return fresh
end
-- The bay: a new arm on a hook. cf: the world frame of its first joint, or nil = put away. It keeps the bend the arm on the body would have, so nothing jumps
-- when it is let go at its seat with tell(""). seat(): where that joint belongs now. was(): where any joint of the lost limb would be.
function L:hang(name: string, cf: CFrame?)
    local g = self.gone[name]
    if g then g.held = cf end
end
function L:seat(name: string): CFrame?
    local g = self.gone[name]
    return if g and g.own then g.own[self.cuts[name].root] else nil
end
function L:was(joint: string): CFrame?
    for _, g in self.gone do
        if g.own and g.own[joint] then return g.own[joint] end
    end
    return nil
end
function L:reset()
    table.clear(self.gone)
    table.clear(self.heard)
    self.told = ""
end
-- What happened since the last call: { { name, kind = "tear" | "land", at, force } }
function L:events(): { any }
    local out = self.heard
    self.heard = {}
    return out
end

local function start(self: any, name: string, g: any, pose: any)
    local cut = self.cuts[name]
    local root = pose[cut.root]
    local body = (pose.Torso or pose.Pelvis) :: CFrame
    g.cf, g.rel, g.slack = root, {}, {}
    for _, j in cut.go do
        if pose[j] then g.rel[j] = root:ToObjectSpace(pose[j]) end
    end
    -- an arm: every piece belongs to the hand, the forearm or the upper arm, whichever it moves with
    local t = string.match(cut.root, "_[LR]$")
    if t and g.rel["Forearm" .. t] and g.rel["Hand" .. t] then
        local rest = self.loco.rest
        local names = { "Hand" .. t, "Forearm" .. t, "UpperArm" .. t }
        for j, rel in g.rel do
            local best, which = math.huge, names[3]
            for _, base in names do
                local off = (pose[base]:PointToObjectSpace(pose[j].Position) - (rest[j] - rest[base])).Magnitude
                if off < best - 0.02 then best, which = off, base end
            end
            if not table.find(names, j) then g.slack[j] = { which, g.rel[which]:ToObjectSpace(rel) } end
        end
        g.elbow, g.wrist = g.rel[names[2]], g.rel[names[2]]:ToObjectSpace(g.rel[names[1]])
        g.side = t
    end
    local away = (root.Position - body.Position) * V(1, 0, 1)
    away = if away.Magnitude > 0.3 then away.Unit else -body.LookVector
    local push = V(g.dir.X, 0, g.dir.Z)
    local way = away * 0.7 + push * 0.8
    way = if way.Magnitude > 0.1 then way.Unit else away
    g.v = way * 15 + V(0, 13, 0)
    -- the free end trails behind, so it turns over the way it flies
    g.spin = V(way.Z, 0, -way.X) * 2.7 + V(0, 1.1, 0)
    g.reach = {}
    local far = 0
    for j, rel in g.rel do
        if self.loco.hull[j] or tip(j) then
            table.insert(g.reach, j)
            far = math.max(far, rel.Position.Magnitude)
        end
    end
    g.far, g.floor = math.max(far, 1), self.loco.ground
    table.insert(self.heard, { name = name, kind = "tear", at = root.Position, force = 1 })
end
-- After the engine and after MechDamage: puts what is gone where it is now, and lets the twins of both wounds follow the right side.
function L:pose(pose: any, dt: number)
    local loco = self.loco
    for name, g in self.gone do
        local cut = self.cuts[name]
        if g.t == 0 or (not g.cf and g.t < KEEP) then start(self, name, g, pose) end
        g.t += math.max(dt, 1e-4)
        if g.t >= KEEP + 3 or not g.cf then
            local own = g.own or {}
            g.own = own
            local seat = pose[cut.root]
            for _, j in cut.go do
                local p = pose[j]
                if p then
                    own[j] = p
                    pose[j] = if g.held then g.held * seat:ToObjectSpace(p) else F(p.X, -400, p.Z)
                end
            end
            continue
        end
        if g.t < 1.1 then -- nothing holds the elbow and the fingers any more: they fall open
            local k = math.min(1, g.t)
            k = k * k * (3 - 2 * k)
            if g.side then
                local rel = g.rel
                rel["Forearm" .. g.side] = F(g.elbow.Position) * g.elbow.Rotation:Lerp(F(), 0.75 * k)
                rel["Hand" .. g.side] = rel["Forearm" .. g.side] * F(g.wrist.Position) * g.wrist.Rotation:Lerp(F(), 0.6 * k)
                for j, s in g.slack do rel[j] = rel[s[1]] * s[2] end
                g.far = 1
                for _, j in g.reach do g.far = math.max(g.far, rel[j].Position.Magnitude) end
            end
        end
        if not g.still then
            local h = math.min(dt, 1 / 20)
            g.v -= V(0, 42 * h, 0)
            local turn = g.spin.Magnitude
            local cf = F(g.cf.Position + g.v * h) * (if turn > 1e-3 then CFrame.fromAxisAngle(g.spin.Unit, turn * h) else F()) * g.cf.Rotation
            -- what lies lowest, and where along the limb it is
            local low, at = math.huge, cf.Position
            local put = {}
            for j, rel in g.rel do put[j] = cf * rel end
            for _, j in g.reach do
                local p = put[j].Position
                local y = (if loco.hull[j] then loco:lowest(put, { j }) else p.Y - 0.35) - loco.ground(p.X, p.Z)
                if y < low then low, at = y, put[j].Position end
            end
            if low < 0 then
                cf += V(0, -low, 0)
                local hard = -g.v.Y
                if hard > (if g.met then 9 else 5) then -- the first touch is always told, after that only a real bounce
                    g.met = true
                    table.insert(self.heard, { name = name, kind = "land", at = at, force = math.clamp(hard / 24, 0.2, 1.4) })
                end
                g.v = V(g.v.X * (1 - math.min(1, 3.4 * h)), if hard > 9 then hard * 0.2 else 0, g.v.Z * (1 - math.min(1, 3.4 * h)))
                -- the end that is up falls over the one that touches
                local middle = V(0, 0, 0)
                local mass = 0
                for _, j in g.reach do -- the weight is in the arm, not in the fingers
                    local m = if string.find(j, "^UpperArm") or string.find(j, "^Forearm") or string.find(j, "^Tail") then 1 elseif loco.hull[j] then 0.5 else 0.03
                    middle += put[j].Position * m
                    mass += m
                end
                middle /= mass
                local arm = middle - at
                local flat = V(arm.X, 0, arm.Z)
                if flat.Magnitude < 0.12 * math.abs(arm.Y) then flat = V(g.v.X, 0, g.v.Z) + V(0.01, 0, 0.02) end -- balanced on its end: it goes on the way it slid
                local steep = math.clamp(math.abs(arm.Y) / math.max(0.1, arm.Magnitude), 0, 1)
                g.spin = g.spin * (1 - math.min(1, (if steep < 0.3 then 7 else 2.4) * h)) + V(flat.Z, 0, -flat.X).Unit * ((3 + 15 * (1 - steep)) * h * math.clamp(arm.Y / g.far * 4, 0, 1))
                g.down = if steep < 0.45 then (g.down or 0) + h else 0
                if g.down > 1.6 or g.t > 7 then g.still = true end
            end
            g.cf = cf
        end
        local sink = if g.t > KEEP then (g.t - KEEP) * 3 else 0
        for j, rel in g.rel do pose[j] = g.cf * rel - V(0, sink, 0) end
        if string.sub(name, 1, 4) == "Tail" and g.t < 9 then -- it does not know yet that it is alone
            local k = math.exp(-g.t * 0.45) * math.sin(g.t * 9) * 0.5
            local before: CFrame? = nil
            for _, j in cut.go do
                if before and pose[j] then
                    local rel = before:ToObjectSpace(pose[j])
                    pose[j] = before * CFrame.Angles(0, k, 0) * rel
                end
                before = pose[j]
            end
        end
    end
    loco.missing = if next(self.gone) then self.gone else nil -- from the next frame on the body stands without it
    -- twins: with the limb on they are the joint itself, afterwards they belong to their own side of the wound
    local rest = loco.rest
    for twin, t in self.twins do
        local joint, which, side = t[1], t[2], t[3]
        local cut = self.cuts[which]
        if self.gone[which] and cut then
            local home = if side == "go" then cut.root else cut.stay
            pose[twin] = pose[home] * (F(-rest[home]) * F(rest[joint]))
        else
            pose[twin] = pose[joint]
        end
    end
end
-- Where the stump is and which way it looks, for what runs out of it.
function L:stump(name: string, pose: any): (CFrame?, Vector3?)
    local cut = self.cuts[name]
    if not cut or not pose[cut.stay] then return nil, nil end
    local rest = self.loco.rest
    local out = rest[cut.root] - rest[cut.stay]
    local at = if cut.at then V(cut.at[1], cut.at[2], cut.at[3]) * self.loco.scale else rest[cut.root]
    local cf = pose[cut.stay] * F(at - rest[cut.stay])
    return cf, if out.Magnitude > 0.01 then pose[cut.stay]:VectorToWorldSpace(out.Unit) else V(0, -1, 0)
end
return L
