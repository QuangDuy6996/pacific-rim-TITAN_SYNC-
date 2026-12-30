--!strict
-- Walks, turns, stops and strikes with a body that weighs something. One engine for two-legged mechs and four-legged foes.
-- It only reads where the server says the body is. It decides nothing about hits, speed or position.
--
-- A joint of a rig has no rotation at rest, so pose[joint] = F(position) * rotation puts a point p of the mesh at
-- position + rotation * (p - rest[joint]). Yaw 0 faces -Z, right is +X, lengths are studs, angles radians.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local ZERO, UP = Vector3.new(0, 0, 0), Vector3.new(0, 1, 0)
local TAU = math.pi * 2

local Loco = {}
Loco.__index = Loco

local function clamp(x: number, a: number, b: number): number
    return if x < a then a elseif x > b then b else x
end
local function smooth(x: number): number
    x = clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function lerp(a: number, b: number, t: number): number
    return a + (b - a) * t
end
local function wrap(a: number): number
    return (a + math.pi) % TAU - math.pi
end
local function yawed(yaw: number, v: Vector3): Vector3
    local c, s = math.cos(yaw), math.sin(yaw)
    return V(v.X * c + v.Z * s, v.Y, -v.X * s + v.Z * c)
end
-- Damped spring. Stable for the step lengths used here, whatever the frame rate.
local function spring(s: any, goal: number, hertz: number, damp: number, h: number): number
    local w = hertz * TAU
    s.v += (w * w * (goal - s.x) - 2 * damp * w * s.v) * h
    s.x += s.v * h
    return s.x
end
local function rest0(): any
    return { x = 0, v = 0 }
end
local function basis(at: Vector3, along: Vector3, hinge: Vector3): CFrame
    local y = -along.Unit
    local x = (hinge - y * hinge:Dot(y)).Unit
    return CFrame.fromMatrix(at, x, y, x:Cross(y))
end
local function tilt(n: Vector3): CFrame
    local x = (V(1, 0, 0) - n * n.X).Unit
    return CFrame.fromMatrix(ZERO, x, n, x:Cross(n))
end
Loco.spring, Loco.smooth, Loco.wrap, Loco.yawed = spring, smooth, wrap, yawed

local BODY = { "Pelvis", "Spine", "Waist", "Torso", "Neck", "Neck2", "Head" }
local FINGERS = { "Index", "Middle", "Ring", "Pinky" }

-- spec: the joints of one model in its own units. style: see MechStyles. scale: studs per unit.
function Loco.new(spec: any, style: any, scale: number, x: number, z: number, yaw: number): any
    local rest: { [string]: Vector3 } = {}
    for name, p in pairs(spec.joints) do
        rest[name] = V(p[1], p[2], p[3]) * scale
    end
    local self: any = setmetatable({
        rest = rest, style = style, scale = scale, spec = spec, hull = {} :: { [string]: { Vector3 } },
        at = V(x, 0, z), yaw = yaw, vel = ZERO, turn = 0, acc = ZERO, fresh = true,
        phase = 0, walking = false, clock = 0, limbs = {}, pose = {}, events = {},
        hipX = rest0(), hipZ = rest0(), hipY = rest0(), thud = rest0(), floor = rest0(), pitch = rest0(), roll = rest0(),
        twist = rest0(), counter = rest0(), headYaw = rest0(), headPitch = rest0(), swingL = rest0(), swingR = rest0(), nose = rest0(), haunch = rest0(), high = rest0(), wing = 0, fly = 0, beat = 0, crawl = 0, tailTurn = { rest0(), rest0(), rest0(), rest0() }, hitP = rest0(), hitY = rest0(), hitR = rest0(), plate = rest0(),
        stance = 0, stanceSide = 1, wade = 0, pace = 0, guard = 0, proud = 0, spin = 0, panels = {}, hurt = { L = 0, R = 0, ArmL = 0, ArmR = 0 }, wristHurt = { L = 0, R = 0 }, limp = rest0(), deploy = { L = 0, R = 0 }, action = nil, jaw = 0, sway = 0,
        gear = { L = { caster = 0, rocket = 0, ring = 0, thrust = 0, charge = 0, beam = 0, hot = 0 }, R = { caster = 0, rocket = 0, ring = 0, thrust = 0, charge = 0, beam = 0, hot = 0 }, chest = 0, rack = 0, tube = 0 }, keep = { L = {}, R = {} } :: any, clips = {}, target = nil,
        snapP = rest0(), snapY = rest0(), snapR = rest0(), slack = rest0(), wave = {} :: { any }, joltL = rest0(), joltR = rest0(), jostle = rest0(), kick = { L = 0, R = 0 },
        ground = function(_: number, _: number): (number, Vector3) return 0, UP end,
        grips = {} :: { [string]: any }, bite = nil :: any, coil = nil :: any,
    }, Loco)
    -- the limbs that carry weight
    for i, l in ipairs(style.limbs) do
        local root, knee, ankle, toe = rest[l[1]], rest[l[2]], rest[l[3]], rest[l[4]]
        local side = if ankle.X < 0 then -1 else 1
        local hinge = V(1, 0, 0)
        local a, b = knee - root, ankle - knee
        local heel, ball = l.heel and l.heel * scale, l.ball
        local sole = spec.soles[if side < 0 then "_L" else "_R"]
        if not heel and sole then
            heel = sole.heel * scale - ankle.Z
        end
        if l.bend then -- an arm that carries: its own elbow plane, so that the skin does not twist
            local line = (ankle - root).Unit
            local out = a - line * a:Dot(line)
            hinge = line:Cross(out.Unit) * -(l.pole or -1)
        end
        local spotAt = if l.at then V(side * l.at[1], 0, l.at[2]) * scale else V(ankle.X * (l.wide or style.wide or 1), 0, ankle.Z + (l.ahead or 0) * scale)
        ball = if ball then ball * scale elseif toe then toe.Z - ankle.Z else -1
        self.limbs[i] = {
            root = l[1], knee = l[2], foot = l[3], toe = l[4], side = side, off = l.phase, front = l.front, pole = l.pole or -1,
            a = a.Magnitude, b = b.Magnitude, undoA = basis(ZERO, a, hinge):Inverse(), undoB = basis(ZERO, b, hinge):Inverse(),
            ankle = V(0, if l.tall then l.tall * scale else ankle.Y, 0), bend = l.bend, set = l.set, heel = V(0, 0, (heel or 1)), ball = V(0, if toe then math.max(0, toe.Y) else 0, ball),
            spot = spotAt, rootOff = root - rest[if l.front then "Torso" else "Pelvis"],
            pos = ZERO, facing = 0, up = 0, flat = UP, swing = false, u = 0, long = 1, from = ZERO, fromYaw = 0, to = ZERO, toYaw = 0, load = 1 / #style.limbs, tip = 0, tipFrom = 0,
        }
    end
    self.leg = self.limbs[1].a + self.limbs[1].b
    -- how the plates of the arms travel when a weapon comes out: measured on the source rig, see tools/mech_caster050.py
    for name, parts in pairs(spec.clips or {}) do
        local clip = {}
        for joint, rows in pairs(parts) do
            local left, right = {}, {}
            for i, c in ipairs(rows) do
                left[i] = CFrame.new(c[1] * scale, c[2] * scale, c[3] * scale, c[4], c[5], c[6], c[7])
                right[i] = CFrame.new(-c[1] * scale, c[2] * scale, c[3] * scale, c[4], -c[5], -c[6], c[7])
            end
            local base = string.sub(joint, 1, -3)
            clip[base .. "_L"], clip[base .. "_R"] = left, right
        end
        self.clips[name] = clip
    end
    self.hipHalf = math.abs(rest[style.limbs[1][1]].X)
    for joint, list in pairs(spec.hull or {}) do -- measured outside of each joint: tools/mech_hull060.py
        local mine = {}
        for i, p in ipairs(list) do mine[i] = V(p[1], p[2], p[3]) * scale end
        self.hull[joint] = mine
    end
    -- how thick the limbs are round their bones, so that a lying one rests on its side and not on its axis
    self.raise, self.flat = 0, {} :: { [string]: Vector3 }
    self.fat = {} :: { [string]: number }
    for _, j in ipairs({ "Thigh_L", "Thigh_R", "Shin_L", "Shin_R", "UpperArm_L", "UpperArm_R", "Forearm_L", "Forearm_R", "Hand_L", "Hand_R" }) do
        local most = 0
        for _, p in ipairs(self.hull[j] or {}) do most = math.max(most, math.min(math.abs(p.X), math.abs(p.Z)), 0.72 * math.max(math.abs(p.X), math.abs(p.Z))) end
        self.fat[j] = if most > 0 then most else 0.08 * self.leg
    end
    self:place(x, z, yaw)
    return self
end

-- Puts the body somewhere at once: spawn, replay, a teleport.
function Loco:place(x: number, z: number, yaw: number)
    self.at, self.yaw, self.vel, self.acc, self.turn = V(x, 0, z), yaw, ZERO, ZERO, 0
    self.walking, self.phase, self.facing, self.swing = false, 0, yaw, 0
    for _, q in ipairs(self.limbs) do
        local p = self.at + yawed(yaw, q.spot)
        local y, n = self.ground(p.X, p.Z)
        q.pos, q.facing, q.flat = V(p.X, y, p.Z), yaw, n
        q.swing, q.u, q.up, q.tip, q.load = false, 0, 0, 0, 1 / #self.limbs
    end
    local y = self.ground(x, z)
    self.floor.x, self.floor.v = y, 0
    for _, k in ipairs({ "hipX", "hipZ", "hipY", "thud", "pitch", "roll", "twist", "counter", "swingL", "swingR", "hitP", "hitY", "hitR", "joltL", "joltR", "jostle", "snapP", "snapY", "snapR", "slack" }) do
        self[k].x, self[k].v = 0, 0
    end
end

-- The same pose told from the other side: near becomes far, and what turns to the right turns to the left.
local PAIRS = { { "near", "far" }, { "legN", "legF" }, { "wristN", "wristF" }, { "tapN", "tapF" }, { "pawN", "pawF" }, { "heelN", "heelF" }, { "propN", "propF" } }
local SIDED = { hip = { 1, 4 }, chest = { 1, 3 }, head = { 1 }, tilt = { 2 }, tail = { 1 }, lay = { 2, 5 } }
local function mirror(c: any)
    for _, p in ipairs(PAIRS) do
        c[p[1]], c[p[2]] = c[p[2]], c[p[1]]
    end
    for name, list in pairs(SIDED) do
        for _, i in ipairs(list) do
            c[name][i] = -(c[name][i] or 0)
        end
    end
end
-- What a blow carries on past its contact. heft: 0 a probing jab, 1 the heaviest. Only the picture: the server's times stay.
-- channel -> { how far it may overrun, how much of that is left when the blow meets a body, how far it runs ahead of the arm before the contact (part of the time to the contact) }
local CARRY = { hip = { 0.2, 0.6, 0.11 }, chest = { 0.26, 0.5, 0.055 }, tilt = { 0.08, 0.6, 0.08 }, near = { 0.34, 0.12, 0 }, far = { 0.2, 0.6, 0 }, shrug = { 0.4, 0.3, 0.03 } } :: { [string]: { number } }
-- How fast each joint of a running blow goes, a second: an arm on its way does not stand still because something else is ordered.
local function way(self: any): any?
    local was = self.action
    if not was or not was.blow or self.fade or was.t <= 0.03 then return nil end
    local now, d = self:sample(), 0.015
    was.t -= d * was.rate
    was.since -= d
    local drift = self:sample()
    was.t += d * was.rate
    was.since += d
    for name in pairs(CARRY) do
        for i, v in ipairs(drift[name]) do
            drift[name][i] = clamp((now[name][i] - v) / d, -5, 5)
        end
    end
    return drift
end
-- Starts a move. keys: see MechMoves. contact: seconds from now until the server's hit lands, or nil for the move's own time.
-- rate: how fast, where no contact sets it. from: seconds into the move the body already is.
function Loco:play(move: any, contact: number?, side: string?, rate: number?, from: number?)
    local was = self.action
    if was and (was.move ~= move or was.blow) then
        local drift = way(self)
        self.last = self:channels()
        self.fade, self.ease, self.drift = 0, move.ease or 0.18, drift
        if self.last.side and self.last.side ~= (side or move.side or "R") then
            mirror(self.last)
            if drift then mirror(drift) end
        end
    end
    self.action = { move = move, t = from or 0, rate = if contact and contact > 0.05 and move.contact then move.contact / contact else rate or 1, side = side or move.side or "R", hit = false, stop = 0, debt = 0, mark = 1, since = 0, age = 0, kept = 1, met = false }
    local act = self.action
    if move.contact and not (move.gun or move.grab or move.defend or move.stay or self.style.solve) then
        act.blow = true
        act.heft = clamp((move.contact - 0.3) / 0.6, 0, 1)
        act.mass = self.style.mass or 1
        if contact and contact > 0.05 then act.due, act.even = contact, clamp((act.rate - 1) * 0.32, 0, 0.4) end
    end
end
-- The server says the blow landed. The fist stops for a moment and the shock runs back into the shoulder; only this picture waits, the clock of the move catches up.
-- armour: it met a whole plate. The fist goes no further, and more of the blow comes back.
function Loco:impact(strength: number, side: string?, armour: boolean?)
    local act = self.action
    local k = side or (if act then act.side else "R")
    if act and (not act.blow or act.hit or act.move.contact - act.t < 0.1 * act.rate) then -- else it is the word on the blow before
        act.stop = clamp(0.03 + 0.05 * strength, 0, 0.1)
        if act.blow and not act.met then -- the other body pushes back: chest and hips give, the knees take the rest
            act.met = true
            act.hard = armour == true
            local k2 = strength * (0.45 + 0.75 * act.heft) / act.mass * (if armour then 1.6 else 1)
            self.hitP.v += 1.5 * k2
            self.hipZ.v += 10 * k2
            self.thud.v -= 2.5 * k2
        end
    end
    local j = if k == "L" then self.joltL else self.joltR
    j.v += 5.5 * strength * (if armour then 1.5 else 1)
    self.jostle.v += (if k == "L" then -1 else 1) * 1.5 * strength
    self.plate.v += 3 * strength
end
function Loco:stop()
    if self.action then
        self.drift = way(self)
        self.last, self.fade, self.ease = self:channels(), 0, 0.18
        self.action = nil
    end
end
-- A blow from direction (world, unit) with strength 0..1.
function Loco:hit(dir: Vector3, strength: number)
    local d = yawed(-self.yaw, dir)
    self.hitP.v += d.Z * 3.4 * strength
    self.hitR.v -= d.X * 2.6 * strength
    self.hitY.v += d.X * 2.2 * strength
    self.hipZ.v += d.Z * 9 * strength * self.style.give
    self.hipX.v += d.X * 7 * strength * self.style.give
    self.thud.v -= 5 * strength * self.style.give
end

-- A blow on one part: that part goes first, the others are pulled after it. zone: see MechReact. dir: world, unit. strength: 0..2.
-- { spring, how much of it, seconds later }
local WAVE = {
    Head = { { "snap", 1, 0 }, { "body", 0.45, 0.07 }, { "hips", 0.35, 0.15 }, { "drop", 0.3, 0.22 } },
    Neck = { { "snap", 0.7, 0 }, { "body", 0.6, 0.05 }, { "hips", 0.4, 0.13 }, { "drop", 0.3, 0.2 } },
    Torso = { { "body", 1, 0 }, { "snap", -0.35, 0.02 }, { "snap", 0.4, 0.14 }, { "hips", 0.6, 0.07 }, { "drop", 0.4, 0.14 } },
    Hips = { { "hips", 1, 0 }, { "drop", 0.6, 0.03 }, { "body", -0.4, 0.05 }, { "snap", -0.2, 0.1 } },
    ArmL = { { "armL", 1, 0 }, { "body", 0.5, 0.05 }, { "hips", 0.3, 0.12 } }, ArmR = { { "armR", 1, 0 }, { "body", 0.5, 0.05 }, { "hips", 0.3, 0.12 } },
    LegL = { { "drop", 1.3, 0 }, { "hips", 0.7, 0.02 }, { "body", -0.5, 0.08 }, { "snap", -0.2, 0.14 } }, LegR = { { "drop", 1.3, 0 }, { "hips", 0.7, 0.02 }, { "body", -0.5, 0.08 }, { "snap", -0.2, 0.14 } },
    Tail = { { "hips", 0.4, 0 }, { "body", 0.15, 0.1 } },
} :: { [string]: any }
function Loco:struck(zone: string, dir: Vector3, strength: number)
    local d = yawed(-self.yaw, dir)
    for _, w in ipairs(WAVE[zone] or WAVE.Torso) do
        table.insert(self.wave, { w[1], d, w[2] * strength, w[3] })
    end
    if strength > 0.75 and #self.limbs == 2 and self.high.x < 0.1 then -- off its balance: the feet are driven over the ground
        local way = V(dir.X, 0, dir.Z)
        if way.Magnitude > 0.2 then
            for _, q in ipairs(self.limbs) do self.skid(self, q, way.Unit * math.min(9 * (strength - 0.4), 9) * (if q.load > 0.6 then 0.6 else 1)) end
        end
    end
    self.plate.v += 4 * strength
end
local function push(self: any, kind: string, d: Vector3, s: number)
    local give = self.style.give
    if kind == "snap" then
        self.snapP.v += (d.Z * 6.5 + d.Y * 6) * s
        self.snapY.v -= d.X * 5 * s
        self.snapR.v -= d.X * 5.5 * s
        self.slack.v += 5 * math.abs(s)
    elseif kind == "body" then
        self.hitP.v += (d.Z * 3.6 + d.Y * 2) * s
        self.hitR.v -= d.X * 2.9 * s
        self.hitY.v -= d.X * 2.4 * s
    elseif kind == "hips" then
        self.hipZ.v += d.Z * 10 * s * give
        self.hipX.v += d.X * 8 * s * give
    elseif kind == "drop" then
        self.thud.v -= 6.5 * math.abs(s) * give * (1 - 0.7 * d.Y)
    elseif kind == "armL" then
        self.joltL.v += 7 * s
    elseif kind == "armR" then
        self.joltR.v += 7 * s
    end
end

-- One channel of a move: { {time, value, value, ...}, ... }. A key with "snap" is reached with growing speed, one with "thrown" at once and then ever slower: what a blow does.
local function read(keys: any, t: number, out: { number })
    local n = #keys
    local a, b = keys[1], keys[1]
    for i = 1, n do
        if keys[i][1] <= t then
            a, b = keys[i], keys[math.min(i + 1, n)]
        end
    end
    local span = b[1] - a[1]
    local k = if span > 0 then clamp((t - a[1]) / span, 0, 1) else 1
    if b.snap then
        k = k ^ b.snap
    elseif b.thrown then
        k = 1 - (1 - k) ^ b.thrown
    else
        k = smooth(k)
    end
    for i = 2, #a do
        out[i - 1] = lerp(a[i], b[i], k)
    end
end
local SCRATCH = table.create(5, 0)
local CHANNELS = { hip = 4, chest = 3, near = 5, far = 5, head = 2, jaw = 1, tail = 2, tilt = 2, legN = 5, legF = 5, pawN = 4, pawF = 4, wing = 1, tapN = 5, tapF = 5, wristN = 2, wristF = 2, shrug = 1, heelN = 1, heelF = 1, propN = 1, propF = 1, lay = 5 }
Loco.read = read
function Loco:sample(): any
    local act, out = self.action, {}
    for name, n in pairs(CHANNELS) do
        out[name] = table.create(n, 0)
        if act and act.move[name] then
            local c = if act.blow then CARRY[name] else nil
            read(act.move[name], act.t + (if c then c[3] * (if act.move.blade then 0 else 1) * act.move.contact * smooth(act.t / act.move.contact * 2) else 0), out[name])
            local v = if c and act.push then act.push[name] else nil
            if c and v then -- each joint runs on the way it was going, brakes, and comes back
                local long = act.long
                local on = math.max(0, act.since - 0.02) -- the frame of the contact itself is where the move puts it
                local k = on * math.exp(-on / long) * lerp(if act.hard then 0.35 * c[2] else c[2], if act.near then 0.5 else 1, act.kept)
                local most = c[1] * math.exp(1) / long
                for i = 1, math.min(n, 4) do out[name][i] += clamp(v[i], -most, most) * k end
                if n == 5 then out[name][4] = math.max(out[name][4], 0.04) end -- an elbow does not bend backward
            end
        end
    end
    out.hold = 0
    if act then
        out.hold = smooth(act.t / 0.16) * (if act.move.stay then 1 else 1 - smooth((act.t - act.move.long + 0.4) / 0.4))
        out.side = act.side
    end
    return out
end
local function over(p: number, r: number, y: number): CFrame
    return CFrame.Angles(p, 0, 0) * CFrame.Angles(0, 0, r) * CFrame.Angles(0, y, 0)
end
local function between(a: any, b: any, k: number): (number, number, number)
    local cf = over(a[1], a[2], a[5]):Lerp(over(b[1], b[2], b[5]), k)
    local _, _, _, r00, r01, r02, _, r11, _, _, r21 = cf:GetComponents()
    return math.atan2(r21, r11), math.asin(clamp(-r01, -1, 1)), math.atan2(r02, r00)
end
function Loco:channels(): any
    local now = self:sample()
    if self.fade then -- from one move into the next
        local k, last = smooth(self.fade / self.ease), self.last
        local lies = table.clone(now.lay)
        for name, n in pairs(CHANNELS) do
            for i = 1, n do
                local from = last[name][i]
                if self.drift and CARRY[name] and i < 5 then from += self.drift[name][i] * 0.07 * (1 - math.exp(-self.fade / 0.07)) end
                now[name][i] = lerp(from, now[name][i], k)
            end
        end
        if last.lay[3] > 0.5 and lies[3] > 0.5 then -- from lying to lying: over the shoulder, never by way of standing
            local w = now.lay
            w[1], w[2], w[5] = between(last.lay, lies, k)
        end
        now.hold = if self.action then lerp(last.hold, math.max(now.hold, last.hold * (1 - smooth(self.action.t - 0.5))), k) else last.hold * (1 - k)
        now.side = now.side or last.side
    end
    return now
end

-- ---- where the feet go ------------------------------------------------------------------------------------------------
local function lift(self: any, q: any, long: number, pre: number)
    q.swing, q.u, q.long, q.pre, q.wait = true, 0, long, pre, pre
    q.from, q.fromYaw, q.tipFrom, q.fromFlat = q.pos, q.facing, math.min(q.tip, q.shown or 0), q.flat -- with the heel as high as it was drawn: else the hips fall to reach a flat foot
    q.to, q.toYaw = q.pos, q.facing
    q.led, q.lag = nil, ZERO
end
local function land(self: any, q: any, force: number)
    q.swing, q.u, q.up = false, 0, 0
    local y, n = self.ground(q.pos.X, q.pos.Z)
    q.pos, q.flat = V(q.pos.X, y, q.pos.Z), n
    local s = self.style
    local soft = 1 - 0.45 * self.wade -- water takes a part of it
    self.thud.v -= s.stomp * force * soft
    self.plate.v += 2.2 * force * soft
    table.insert(self.events, { kind = "step", at = q.pos, side = q.side, force = force, limb = q.foot, front = q.front })
end

-- A planted foot that cannot hold the mass: it scrapes over the ground, ever slower, and never comes off it.
local GRIP = 5.5 -- a second
local function skid(self: any, q: any, way: Vector3)
    if q.swing or q.front or q.skid then return end
    q.skid = way
    table.insert(self.events, { kind = "skid", at = q.pos, side = q.side, force = clamp(way.Magnitude / 9, 0.2, 1), limb = q.foot })
end

Loco.skid = skid
function Loco:feet(h: number)
    local s, limbs = self.style, self.limbs
    local n = #limbs
    local speed = self.vel.Magnitude
    local heading = yawed(self.yaw, V(0, 0, -1))
    local ahead = if speed > 0.1 then self.vel:Dot(heading) / speed else 1
    -- Longer and quicker steps with speed. When the legs would have to reach too far the rhythm rises instead.
    local m = clamp((speed - s.slow) / (s.fast - s.slow), 0, 1)
    local T = lerp(s.stepSlow, s.stepFast, m)
    -- Above its walking speed the body runs: longer strides and a moment with no foot on the ground, instead of ever quicker little steps.
    local run = if n == 2 then smooth((speed - s.fast) / (s.fast * 0.75)) else 0
    self.run = run
    local reach = lerp(s.reach, s.runReach or s.reach, run) * self.leg * (if math.abs(ahead) > 0.5 then 1 else 0.62 + 0.13 * run)
    T *= 1 + 0.22 * self.wade -- a leg in water comes forward later
    T = math.max(T, math.min(1.8, T * (1 + 0.4 * math.max(self.hurt.L, self.hurt.R)))) -- so does a wounded one
    if speed * T > reach then
        T = reach / speed
    end
    -- stopped harder than the soles can hold: what stands ahead goes on a little
    if n == 2 then
        self.pace = math.max(speed, self.pace - 30 * h)
        if self.pace > 0.85 * s.fast and speed < 0.6 * self.pace and speed > 0.5 then
            local way = self.vel.Unit * math.min(0.24 * self.pace, 9)
            for _, q in ipairs(limbs) do
                if (q.pos - self.at):Dot(way) > 0 or q.load > 0.7 then skid(self, q, way) end
            end
            self.pace = speed
        end
    end
    local duty = lerp(lerp(s.dutySlow, s.dutyFast, m), s.dutyRun or s.dutyFast, run)
    self.T, self.duty, self.stepLen = T, duty, speed * T
    self.gait = clamp(speed * T / (reach * 0.55), 0, 1)

    local busy = 0
    for _, q in ipairs(limbs) do
        busy += if q.swing then 1 else 0
    end
    if not self.walking and speed > s.go then
        self.walking = true
        if busy == 0 then
            -- the trailing foot goes first, after the weight has left it; in a turn the inner one
            local best, pick = -math.huge, limbs[1]
            for _, q in ipairs(limbs) do
                local back = -(q.pos - self.at - yawed(self.yaw, q.spot)):Dot(self.vel.Unit) + self.turn * -q.side * 0.6 + (if q.front then -0.3 else 0)
                if back > best then
                    best, pick = back, q
                end
            end
            self.phase = (duty - s.shift / (2 * T) - pick.off) % 1
        else
            for _, q in ipairs(limbs) do
                if q.swing then
                    self.phase = (duty + math.max(0, q.u) * (1 - duty) - q.off) % 1
                end
            end
        end
        for _, q in ipairs(limbs) do -- a foot already in the air goes on from where it is
            q.off0 = if q.swing then clamp(((self.phase + q.off) % 1 - q.u) / math.max(0.05, 1 - q.u), 0, 0.95) else nil
        end
    elseif self.walking and speed < s.go * 0.55 then
        self.walking = false
        for _, q in ipairs(limbs) do
            if q.swing then
                q.long = math.max(0.25, (1 - duty) * 2 * T)
            end
        end
    end

    if self.walking then
        self.phase = (self.phase + h / (2 * T)) % 1
        local all = 0
        for _, q in ipairs(limbs) do
            local f = (self.phase + q.off) % 1
            local duty = duty - 0.1 * (if q.side < 0 then self.hurt.L else self.hurt.R) -- a hurt leg is left early
            q.f = f
            -- a hard start outruns a foot that was set down at walking pace: it leaves early, else the hips would have to follow it to the ground
            local left = n == 2 and not q.swing and speed > s.go and (self.at + yawed(self.yaw, q.spot) - q.pos):Dot(self.vel) / speed > 0.6 * self.leg
            if not q.swing and (f >= duty or left) then -- also when the duty itself fell past this foot's phase in a hard start
                lift(self, q, (1 - f) * 2 * T, 0)
                q.off0 = f
            end
            if q.swing then
                local start = q.off0 or duty
                if f < start and f < 0.5 then
                    q.u = 1
                elseif f >= start then
                    q.u = math.max(q.u, (f - start) / math.max(0.05, 1 - start))
                end
                local left = (1 - clamp(q.u, 0, 1)) * (1 - start) * 2 * T
                local yaw = self.yaw + self.turn * left
                q.to = self.at + self.vel * left + yawed(yaw, q.spot) + self.vel * (duty * T)
                q.toYaw = yaw + self.turn * duty * T * 0.5
            end
            -- how much of the body stands on this limb
            local over = math.max(0.04, duty - (1 - 1 / (n / (n / 2))))
            local w = if q.swing then 0 elseif f < over then smooth(f / over) elseif f > duty - over then 1 - smooth((f - duty + over) / over) else 1
            q.want = w
            all += w
        end
        for _, q in ipairs(limbs) do
            q.want = if all > 0.01 then q.want / all else 1 / n
        end
    else
        -- Standing: a foot that is too far from its place, or points the wrong way, is picked up and put down again.
        local lead = self.stance
        local quick = if self.action then 0.36 else s.adjust
        local kneel = self.action and self.action.move.kneel and self.action.t < self.action.move.kneel -- the knee is down: that foot stays far behind
        for _, q in ipairs(limbs) do
            local spot = q.spot
            if lead ~= 0 and n == 2 then
                local front = if q.side == -self.stanceSide then 1 else -1
                spot = V(spot.X * (1 + 0.16 * lead), 0, spot.Z - (if front > 0 then s.lunge * 1.7 * lead * self.leg elseif kneel then -0.46 * self.leg else 0)) -- only the front foot steps, the back one stays and pushes
            end
            local ahead2 = clamp(self.turn * (quick + 0.15), -0.7, 0.7)
            local yaw = self.yaw + ahead2
            q.goal, q.goalYaw = self.at + self.vel * quick * 0.8 + yawed(self.yaw + ahead2, spot), yaw
        end
        local walks = true -- four legs may move a second foot once the first is well on its way
        for _, q in ipairs(limbs) do
            if q.swing and q.u < 0.45 then walks = false end
        end
        if busy == 0 or (n == 4 and busy == 1 and walks) then
            local act = self.action
            local locked = act and not act.move.steps and (kneel and act.t > 0.4 or act.t > (act.move.contact or 0.4) - 0.3 and act.t < act.move.long - 0.5) -- no shuffling while a blow lands
            local worst, pick = if locked then 4 else 1, nil
            for _, q in ipairs(limbs) do
                local d = V(q.goal.X - q.pos.X, 0, q.goal.Z - q.pos.Z).Magnitude
                local cost = if q.swing then 0 else d / (0.075 * self.leg) + math.abs(wrap(q.goalYaw - q.facing)) / 0.22
                if cost > worst then
                    worst, pick = cost, q
                end
            end
            if pick then
                lift(self, pick, quick, if self.action then 0.05 else s.shift * 0.7)
            end
        end
        for _, q in ipairs(limbs) do
            if q.swing then
                q.to, q.toYaw = q.goal, q.goalYaw
                if q.wait and q.wait > 0 then
                    q.wait -= h
                else
                    q.u += h / q.long
                end
            end
        end
        local free = 0
        for _, q in ipairs(limbs) do
            free += if q.swing then 1 else 0
        end
        for _, q in ipairs(limbs) do
            local kick = if q.side < 0 then self.kick.L else self.kick.R
            local other = if q.side < 0 then self.kick.R else self.kick.L
            q.want = if n == 2 and (kick > 0 or other > 0) then clamp(0.5 - 0.5 * kick + 0.5 * other, 0, 1) elseif free > 0 then (if q.swing then (if q.u > 0.75 then smooth((q.u - 0.75) * 4) * 0.4 else 0) else 1 / math.max(1, n - free)) else 1 / n
            q.f = nil
        end
    end

    for _, q in ipairs(limbs) do
        if q.skid then
            local p = q.pos + q.skid * h
            local y, normal = self.ground(p.X, p.Z)
            q.pos, q.flat = V(p.X, y, p.Z), normal
            q.skid *= math.exp(-GRIP * h)
            if q.swing or q.skid.Magnitude < 0.25 then q.skid = nil end
        end
        q.load += (q.want - q.load) * (1 - math.exp(-(if self.walking then 26 else 9) * h))
        if q.swing then
            local u = clamp(q.u, 0, 1)
            local led = q.led or q.to -- walking and standing want a foot in different places: one that is in the air when that changes is led over, not thrown
            if (q.to - led).Magnitude > 0.03 * self.leg then q.lag += led - q.to end
            q.led = q.to
            q.lag *= math.exp(-7 * h)
            q.to += q.lag
            local far = V(q.to.X - q.from.X, 0, q.to.Z - q.from.Z).Magnitude
            local e = lerp(smooth(u), u * u * u * (u * (u * 6 - 15) + 10), 0.35)
            e = lerp(e, e * math.sqrt(e), 0.7 * self.wade)
            local gy = self.ground(q.to.X, q.to.Z)
            local flat = q.from:Lerp(V(q.to.X, gy, q.to.Z), e)
            local high = s.lift * self.leg * clamp(0.45 + far / (0.8 * self.leg), 0.45, 1) * (if q.front then (s.liftFront or 1) else 1)
            high *= (1 - 0.55 * (if q.side < 0 then self.hurt.L else self.hurt.R)) * (1 - 0.35 * self.wade)
            high = math.max(high, math.abs(gy - q.from.Y) * 0.6 + 0.3 * high)
            -- up early, held, then dropped: it still moves down when it meets the ground
            q.up = if q.wait and q.wait > 0 then 0 elseif u < 0.42 then high * smooth(u / 0.42) else high * (1 - ((u - 0.42) / 0.58) ^ 2.1)
            local mid = self.ground(flat.X, flat.Z)
            q.pos = V(flat.X, math.max(flat.Y, mid), flat.Z)
            q.facing = q.fromYaw + wrap(q.toYaw - q.fromYaw) * e
            local up = if self.walking then s.heel * self.gait * ahead else 0.1 * clamp(far / self.leg, 0, 1)
            q.tip = if u < 0.3 then q.tipFrom * (1 - smooth(u / 0.3) * 0.75) elseif u < 0.8 then lerp(q.tipFrom * 0.25, up, smooth((u - 0.3) / 0.5)) else up
            local _, normal = self.ground(q.to.X, q.to.Z)
            q.flat = q.fromFlat:Lerp(normal, e).Unit
            if u >= 1 then
                land(self, q, clamp(0.35 + 0.65 * (if self.walking then self.gait else far / (0.5 * self.leg)), 0.3, 1.2) * (1 + 0.25 * m))
                if self.action and not self.walking then
                    q.load = math.max(q.load, 0.4)
                end
            end
        elseif self.walking and q.f then
            local k = q.f / duty
            if k < 0.2 then -- heel first, then the sole slaps down
                q.tip = s.heel * self.gait * ahead * (1 - smooth(k / 0.17))
            elseif k > 0.6 then
                q.tip = -s.toe * self.gait * ahead * ((k - 0.6) / 0.4) ^ 1.7
            else
                q.tip = 0
            end
        else
            q.tip *= math.exp(-9 * h)
        end
    end
end

-- ---- the body ----------------------------------------------------------------------------------------------------------
local function sole(self: any, q: any, tip: number): (CFrame, CFrame)
    local flat = F(q.pos + V(0, q.up, 0) + (q.drawn or ZERO)) * tilt(q.flat) * A(0, q.facing, 0)
    local pivot = if tip < 0 then V(0, 0, q.ball.Z) else q.heel
    return flat * F(pivot) * A(tip, 0, 0) * F(-pivot), flat
end

function Loco:step(dt: number, input: any): any
    if self.fresh or dt > 0.6 or (V(input.x, 0, input.z) - self.at).Magnitude > 30 then
        self.fresh = false
        self:place(input.x, input.z, input.yaw)
    end
    local n = math.max(1, math.ceil(dt * 120 - 1e-6))
    local h = dt / n
    self.dt = dt
    if dt > 0 then
        local goal, yaw = V(input.x, 0, input.z), wrap(input.yaw - self.yaw)
        local from, fromYaw = self.at, self.yaw
        local vel, turn = (goal - from) / dt, yaw / dt
        for i = 1, n do
            local k = 1 - math.exp(-14 * h)
            local was = self.vel
            self.vel += (vel - self.vel) * k
            self.turn += (turn - self.turn) * k
            self.acc += ((self.vel - was) / h - self.acc) * (1 - math.exp(-9 * h))
            self.at, self.yaw = from:Lerp(goal, i / n), fromYaw + yaw * i / n
            self:tick(h, input)
        end
    end
    return self:solve()
end

function Loco:tick(h: number, input: any)
    local s = self.style
    self.clock += h
    if self.fade then
        self.fade += h
        if self.fade > self.ease + 0.02 then
            self.fade, self.last = nil, nil
        end
    end
    local act = self.action
    if act then
        local rate = act.rate
        if act.due and not act.hit then -- a hurried blow loads quickly and swings slower than it loaded; it arrives at the same time
            act.age += h
            rate *= 1 + act.even * (1 - 2 * math.min(1, (act.age - 0.5 * h) / act.due))
        end
        if act.hit and act.blow then
            act.since += h
            act.kept += ((if act.met then 0 else 1) - act.kept) * (1 - math.exp(-24 * h))
            if not act.met and not act.lost and act.since > 0.09 then -- nothing there: the mass goes on without a body to stop it
                act.lost = true
                self.hipZ.v -= 16 * (0.3 + act.heft) * act.mass
                self.hitP.v -= 1.5 * (0.3 + act.heft) * act.mass
                self.thud.v -= 2 * act.heft * act.mass
            end
        end
        if act.stop > 0 and (act.hit or not act.blow) then -- the word of the server may come a frame before the fist
            act.stop -= h
            act.debt += h * rate * 0.92
            rate *= 0.08
        elseif act.debt > 0 then
            local back = math.min(act.debt, h * rate * 0.35)
            act.debt -= back
            act.t += back
        end
        act.t += h * rate
        if act.hit then -- hurried or held for the server's hit; what follows takes its own time again, a heavy arm more of it, and a blow in the air a beat longer. Only where the server keeps the time: a chain without one opens by this clock
            local own = if act.due and act.since < 0.5 then (if act.met then 0.92 else 0.72) - 0.14 * act.heft * act.mass else 1
            act.rate += (own - act.rate) * (1 - math.exp(-(if act.blow then 16 else 9) * h))
        end
        if act.move.contact and not act.hit and act.t >= act.move.contact then
            act.hit = true
            if act.blow then -- how fast every joint goes at this moment
                local hand = self.pose["Hand_" .. act.side]
                act.near = self.target ~= nil and hand ~= nil and (self.target - hand.Position).Magnitude < 6 -- a body is there: the arm cannot run on through it
                act.long = (0.085 + 0.05 * act.heft) * act.mass
                local d, now = 0.02, self:sample()
                act.t -= d
                local before = self:sample()
                act.t += d
                act.push = {}
                for name in pairs(CARRY) do
                    act.push[name] = table.create(5, 0)
                    for i, v in ipairs(before[name]) do act.push[name][i] = (now[name][i] - v) / d * rate end
                end
            end
            table.insert(self.events, { kind = "contact", move = act.move.name, side = act.side })
        end
        local marks = act.move.marks
        while marks and marks[act.mark] and act.t >= marks[act.mark][1] do
            table.insert(self.events, { kind = "mark", name = marks[act.mark][2], move = act.move.name, side = act.side })
            act.mark += 1
        end
        if act.t >= act.move.long then
            if act.move.stay then
                act.t = act.move.long - 0.41
            else
                self.action = nil
            end
        end
    end
    -- wary: a foe is near. The arms come half up, the chest stays high and one foot goes ahead; the real guard is still clearly more than that.
    local wary = if input.guard or not s.guardPose then 0 else (input.wary or 0)
    self.wade += ((input.wade or 0) - self.wade) * (1 - math.exp(-2.5 * h)) -- 0 dry, 1 water up to the knees
    local wantGuard = if input.guard then 1 else math.max(0.55 * wary, if s.guardPose then 0.2 * self.wade else 0) -- the arms are carried out of the water
    self.guard += (wantGuard - self.guard) * (1 - math.exp(-(if input.guard then 7 else 3.2) * h))
    self.proud += ((if act then 0 else 0.085 * wary) - self.proud) * (1 - math.exp(-3 * h))
    local wantStance = if act and (act.move.stay or act.t < act.move.long - 0.55) then (act.move.stance or 0) elseif input.guard then 0.55 else 0.4 * wary
    self.stance = wantStance
    self.stanceSide = (if act and act.side == "L" then -1 else 1) * (if act and act.move.lead then -1 else 1)
    if (input.high or 0) > 0.4 and not s.solve then -- carried or falling: the marks of the feet stay under the body, no steps
        self.walking, self.phase, self.gait = false, 0, 0
        for _, q in ipairs(self.limbs) do
            local p = self.at + yawed(self.yaw, q.spot)
            local y, n = self.ground(p.X, p.Z)
            q.pos, q.facing, q.flat = V(p.X, y, p.Z), self.yaw, n
            q.swing, q.u, q.up, q.tip, q.load, q.off0 = false, 0, 0, 0, 1 / #self.limbs, nil
        end
        self.floor.x, self.floor.v = self.ground(self.at.X, self.at.Z), 0
    else
        self.kick.L, self.kick.R = 0, 0
        if act and (act.move.legN or act.move.legF) then
            for i, name in ipairs({ "legN", "legF" }) do
                if act.move[name] then
                    read(act.move[name], act.t + 0.24 * act.rate, SCRATCH)
                    local soon = SCRATCH[5]
                    read(act.move[name], act.t, SCRATCH)
                    local k = if (act.side == "L") == (i == 1) then "L" else "R"
                    self.kick[k] = clamp(math.max(soon, SCRATCH[5]), 0, 1)
                    if SCRATCH[5] > 0.5 then -- it comes down where the kick leaves it, not where it stood
                        for _, q in ipairs(self.limbs) do
                            if (q.side < 0) == (k == "L") then
                                local p = self.at + yawed(self.yaw, q.spot + V(q.side * SCRATCH[3], 0, -SCRATCH[1]) * self.leg)
                                local y, n = self.ground(p.X, p.Z)
                                q.pos, q.facing, q.flat, q.tip, q.swing, q.u, q.up = V(p.X, y, p.Z), self.yaw, n, 0, false, 0, 0
                            end
                        end
                    end
                end
            end
        end
        self:feet(h)
    end

    -- what the body does with it
    local limbs = self.limbs
    local x, z, wr, wl, hind, base, wsum = 0, 0, 0, 0, 0, 0, 0
    local aheadL, aheadR = 0, 0
    local c, si = 0, 0
    for _, q in ipairs(limbs) do
        local d = yawed(-self.yaw, q.pos - self.at)
        if not q.front then
            x += q.load * d.X
            hind += q.load
            if q.side < 0 then wl += q.load aheadL = -d.Z + q.spot.Z else wr += q.load aheadR = -d.Z + q.spot.Z end
        end
        base += q.pos.Y * math.max(q.load, 0.05)
        wsum += math.max(q.load, 0.05)
        c += math.cos(q.facing)
        si += math.sin(q.facing)
    end
    if s.solve then
        s.tick(self, h, input)
    end
    if hind > 0.05 then
        x, wl, wr = x / hind, wl / hind, wr / hind
    end
    local gait = if self.walking then self.gait else 0
    local hurt = self.hurt
    local shy = hurt.R - hurt.L -- the hips keep away from the bad leg and give when it has to carry
    spring(self.hipX, clamp(x, -self.hipHalf * 1.4, self.hipHalf * 1.4) * (if self.walking then s.shiftHip else s.shiftHip * 1.25) - shy * 0.45 * self.hipHalf, 2.6, 0.95, h)
    spring(self.limp, (wl * hurt.L + wr * hurt.R) * 0.055 * self.leg, 2.4, 0.8, h)
    if not s.solve then
        self.high.x = input.high or 0
        self.tilt = input.tilt
    end
    spring(self.floor, base / math.max(wsum, 0.01), 2.2, 1, h)
    spring(self.thud, 0, s.thudHertz, 0.42, h)
    self.thud.x = clamp(self.thud.x, -0.12 * self.leg, 0.05 * self.leg)
    local forward = yawed(-self.yaw, self.acc)
    local speed = yawed(-self.yaw, self.vel)
    spring(self.hipZ, clamp(-forward.Z * 0.045, -0.09, 0.09) * self.leg * s.give, 1.5, 0.75, h) -- the mass keeps going when the feet stop
    spring(self.pitch, clamp(speed.Z * s.lean * (1 + 0.8 * self.wade) / s.fast, -0.2 - 0.08 * self.wade, 0.12) + clamp(forward.Z * 0.011 * s.give, -0.13, 0.16), 1.5, 0.62, h)
    spring(self.roll, (wr - wl) * s.roll * (0.35 + 0.65 * gait) + shy * 0.05 - self.turn * speed.Z * 0.0035, 2.2, 0.7, h)
    local swing = clamp((aheadR - aheadL) / (2 * self.leg), -0.5, 0.5)
    self.swing = swing
    spring(self.counter, -swing * s.counter, s.upper, 0.62, h)
    local facing = math.atan2(si, c)
    self.facing = facing + clamp(wrap(self.yaw - facing), -0.5, 0.5) * 0.65
    spring(self.twist, clamp(wrap(self.yaw - self.facing), -0.8, 0.8), 1.7, 0.85, h)
    spring(self.swingL, swing * s.arms, s.upper * 0.92, 0.5, h)
    spring(self.swingR, -swing * s.arms, s.upper * 0.92, 0.5, h)
    spring(self.hitP, 0, 1.5, 0.45, h)
    spring(self.hitY, 0, 1.4, 0.5, h)
    spring(self.hitR, 0, 1.5, 0.5, h)
    spring(self.plate, 0, 4.5, 0.25, h)
    spring(self.joltL, 0, 3.1, 0.34, h)
    spring(self.joltR, 0, 3.1, 0.34, h)
    spring(self.jostle, 0, 2.2, 0.4, h)
    for i = #self.wave, 1, -1 do
        local w = self.wave[i]
        w[4] -= h
        if w[4] <= 0 then
            push(self, w[1], w[2], w[3])
            table.remove(self.wave, i)
        end
    end
    spring(self.snapP, 0, 1.9, 0.38, h)
    spring(self.snapY, 0, 1.7, 0.42, h)
    spring(self.snapR, 0, 1.8, 0.4, h)
    spring(self.slack, 0, 2.6, 0.7, h)
    for _, k in ipairs({ "snapP", "snapY", "snapR" }) do -- a neck has an end
        local s = self[k]
        if math.abs(s.x) > 0.7 then
            s.x, s.v = clamp(s.x, -0.7, 0.7), -s.v * 0.25
        end
    end
    -- the head keeps looking where the pilot looks, a little ahead of a turn
    self.sway += h
    local scan = if gait < 0.05 and not act and self.guard < 0.1 then math.sin(self.sway * 0.31) * math.max(0, math.sin(self.sway * 0.13)) * 0.28 else 0
    spring(self.headYaw, scan + clamp(self.turn * 0.22, -0.3, 0.3), 1.6, 0.9, h)
    spring(self.headPitch, -self.pitch.x * 0.8 - self.hitP.x * 0.5, 2.4, 0.8, h)
    self.spin = (self.spin + h * (input.spin or 2.2 + (input.power or 0) * 14)) % TAU
    self:machines(h, act)
    for _, k in ipairs({ "L", "R" }) do
        local drawn = act and act.move.blade and (act.side == k or act.move.both)
        local want = if input.blade == true or input.blade == k or drawn or self.keep[k].blade then 1 else 0
        self.deploy[k] += clamp(want - self.deploy[k], -h / 0.62, h / 0.5)
    end
end

-- How far the machines of the arms and the chest stand open. A move leads them with its tracks; without one they go back to what keep asks for.
-- No part moves faster than its cylinder can, so a weapon that is broken off closes from where it is.
local SPEED = { rocket = 5, thrust = 14, caster = 2.2, ring = 6, charge = 4, beam = 14, hot = 1.2, chest = 2.6, rack = 4, tube = 12 }
local ONE = table.create(1, 0)
function Loco:machines(h: number, act: any)
    local tracks = act and act.move.tracks
    local quick = if act then math.max(1, act.rate) else 1
    local function follow(gear: any, name: string, keep: number, own: boolean)
        local want = keep
        if own and tracks and tracks[name] then
            read(tracks[name], act.t, ONE)
            want = ONE[1]
        end
        local d = SPEED[name] * h * quick
        gear[name] += clamp(want - gear[name], if name == "hot" then -0.3 * h else -d, d)
    end
    for _, k in ipairs({ "L", "R" }) do
        for name in pairs(self.gear[k]) do
            follow(self.gear[k], name, self.keep[k][name] or 0, act and (act.side == k or act.move.both))
        end
    end
    for _, name in ipairs({ "chest", "rack", "tube" }) do
        follow(self.gear, name, self.keep[name] or 0, true)
    end
end

-- A turn (axis * angle) that something forces on a limb, taken up quickly but never in one jump.
function Loco:give(key: string, want: Vector3): CFrame
    local now = self.flat[key] or want
    local same = want:Dot(now) > 0.7 * want.Magnitude * now.Magnitude -- the same way, only further: at once; round to another side: slowly
    local step = (want - now) * (1 - math.exp(-(self.dt or 1 / 60) * (if same then 90 else 26)))
    local most = 8 * (self.dt or 1 / 60)
    if not same and step.Magnitude > most then step = step.Unit * most end
    now += step
    self.flat[key] = now
    return if now.Magnitude > 1e-3 then CFrame.fromAxisAngle(now.Unit, now.Magnitude) else CFrame.new()
end

-- How low the lowest measured point of these joints lies.
local TRUNK = { "Pelvis", "Waist", "Torso", "Head", "Shoulder_L", "Shoulder_R" }
local LEGS = { "Thigh_L", "Thigh_R", "Shin_L", "Shin_R" }
function Loco:lowest(pose: any, joints: { string }?): number
    local y = math.huge
    for _, j in ipairs(joints or TRUNK) do
        local cf, list = pose[j], self.hull[j]
        if cf and list then
            local up = V(cf.RightVector.Y, cf.UpVector.Y, -cf.LookVector.Y) -- only the height is wanted: one product a point
            local least = math.huge
            for _, p in ipairs(list) do least = math.min(least, up:Dot(p)) end
            y = math.min(y, cf.Y + least)
        elseif cf then
            y = math.min(y, cf.Y - 0.1 * self.leg)
        end
    end
    return y
end

-- Joint positions and rotations for the current state.
function Loco:solve(): any
    if self.style.solve then
        return self.style.solve(self)
    end
    local s, rest, pose, limbs, leg = self.style, self.rest, self.pose, self.limbs, self.leg
    local ch = self:channels()
    local side = if ch.side == "L" then -1 else 1
    local hold = ch.hold
    local gait = if self.walking then self.gait else 0
    local still = 1 - gait
    local breath = math.sin(self.sway * 1.25) * still
    local idle = math.sin(self.sway * 0.47 + 1) * still * (1 - hold)
    local hip, chest = ch.hip, ch.chest
    local guard = self.guard * (1 - hold)

    -- pelvis: over the foot that carries, lowest just after a landing, highest over the straight leg
    local bob = 0
    if self.walking then
        bob = -math.cos(TAU * 2 * (self.phase - 0.06)) * s.bob * leg * gait
    end
    local drop = s.crouch * leg * (0.5 + 0.5 * gait) + hip[3] * leg + 0.045 * leg * guard - self.thud.x - bob * 0.5 - breath * 0.0035 * leg + self.limp.x - self.high.x
    local air = smooth(self.high.x / 2) -- hanging or falling: no ground under the feet
    local low = yawed(self.yaw, V(self.hipX.x + (hip[4] or 0) * side * leg + idle * 0.012 * leg, 0, self.hipZ.x - (hip[2] + s.fore * (0.6 + 0.4 * gait)) * leg))
    local hipYaw = self.facing + self.swing * s.hipYaw + hip[1] * side
    local lean = self.pitch.x + self.hitP.x * 0.35
    -- lay: the whole body over: pitch (minus is on the face), roll, how much of its weight the ground has instead of the feet, height over the ground (leg), turn about its own length
    local lay = ch.lay
    local down = clamp(lay[3], 0, 1)
    local over = A(lay[1], 0, 0) * A(0, 0, lay[2] * side) * A(0, lay[5] * side, 0)
    local pelvisTurn = A(0, hipYaw, 0) * over * A(lean * 0.45 + ch.tilt[1], 0, self.roll.x + self.hitR.x * 0.3 + ch.tilt[2] * side)
    if self.tilt and air > 0 then
        pelvisTurn = pelvisTurn * self.tilt
    end
    local pelvis = F(self.at + low + V(0, self.floor.x + rest.Pelvis.Y - drop, 0) + yawed(self.yaw, V(0, 0, rest.Pelvis.Z))) * pelvisTurn

    -- chest: arrives later than the hips and works against them
    local torsoYaw = self.facing + self.twist.x + self.counter.x + chest[1] * side + self.hitY.x - self.jostle.x * 0.35
    local torsoTurn = A(0, torsoYaw, 0) * over * A(lean + chest[2] - 0.05 * guard + self.proud + breath * 0.004, 0, -self.roll.x * s.torsoRoll + self.hitR.x + (chest[3] or 0) * side)
    if self.tilt and air > 0 then
        torsoTurn = torsoTurn * self.tilt
    end
    local headYaw = self.yaw + self.headYaw.x + ch.head[1] * side
    if down > 0 then headYaw = lerp(headYaw, torsoYaw + ch.head[1] * side, down) end
    local headTurn = A(0, headYaw + self.snapY.x, 0) * over * A(lean + self.headPitch.x + ch.head[2] - 0.05 * guard + self.proud * 1.2 + self.snapP.x, 0, self.hitR.x * 0.5 + self.snapR.x)

    -- reach: a trailing heel comes up first, only then do the hips come down
    local sink = 0
    for _, q in ipairs(limbs) do -- a foot in the air is carried along by the body; it does not pull the hips down to where it was left
        q.drawn = nil
        if q.swing and #limbs == 2 and air < 0.02 then
            local gap = sole(self, q, q.tip) * q.ankle - pelvis * q.rootOff
            local flat, most = math.sqrt(gap.X * gap.X + gap.Z * gap.Z), (q.a + q.b) * lerp(0.95, 0.66, smooth(q.u / 0.4))
            if flat > most then q.drawn = V(gap.X, 0, gap.Z) * (most / flat - 1) end
        end
    end
    for pass = 1, 2 do
        for _, q in ipairs(limbs) do
            local kick = if q.side == side then ch.legN else ch.legF
            q.kicked = if air < 0.02 and not q.front then clamp(math.max(kick[5], down * 1.6), 0, 1) else 0
            local act = self.action
            if self.target and act and act.move.ground and act.move.limb and q.side == side and air < 0.02 then -- a stomp rests on what it met instead of going through it
                local late = act.t - act.move.contact
                if late > -0.2 then q.kicked = math.max(q.kicked, 1 - smooth((late - 0.14) / 0.3)) end
            end
            if air < 0.02 and q.kicked < 0.6 then
                local root = pelvis * q.rootOff - V(0, sink, 0)
                local far = (q.a + q.b) * 0.992
                local tip = q.tip
                if not q.swing and q.side == side and hip[1] > 0 then
                    tip = math.min(tip, -1.1 * hip[1] * hold) -- the back heel turns up with the hip
                end
                local raised = (if q.side == side then ch.heelN else ch.heelF)[1] * hold -- a knee that goes down needs its heel up
                if raised > 0 then tip = math.min(tip, -raised) end
                local ankle = sole(self, q, tip) * q.ankle
                if (ankle - root).Magnitude > far and not q.swing and yawed(-q.facing, ankle - root).Z > 0 then
                    local a, b = math.min(tip, 0), -0.95
                    for _ = 1, 9 do
                        local mid = (a + b) / 2
                        if ((sole(self, q, mid) * q.ankle) - root).Magnitude > far then a = mid else b = mid end
                    end
                    tip = b
                    ankle = sole(self, q, tip) * q.ankle
                end
                q.used = tip
                local gap = ankle - root
                local flat = gap.X * gap.X + gap.Z * gap.Z
                local room = math.sqrt(math.max(1, far * far - flat))
                sink += math.max(0, -gap.Y - room)
            end
        end
    end
    for _, q in ipairs(limbs) do -- the hips never come lower for a far foot than the knee of the near one can fold: that foot would go through the ground
        if sink > 0 and not q.swing and air < 0.02 and q.kicked < 0.6 then
            local gap = sole(self, q, q.used or q.tip) * q.ankle - pelvis * q.rootOff
            local near = math.abs(q.a - q.b) + 0.06 * (q.a + q.b)
            sink = clamp(-gap.Y - math.sqrt(math.max(0, near * near - gap.X * gap.X - gap.Z * gap.Z)), 0, sink)
        end
    end
    pelvis -= V(0, sink, 0)
    pose.Pelvis = pelvis

    -- spine
    local function chain(up: string, name: string, turn: CFrame): CFrame
        local parent = pose[up]
        local cf = turn + parent * (rest[name] - rest[up])
        pose[name] = cf
        return cf
    end
    local pr, tr = pelvis.Rotation, torsoTurn
    local last = "Pelvis"
    if rest.Spine then chain(last, "Spine", pr:Lerp(tr, 0.3)) last = "Spine" end
    if rest.Waist then chain(last, "Waist", pr:Lerp(tr, if rest.Spine then 0.65 else 0.5)) last = "Waist" end
    chain(last, "Torso", tr)
    if rest.Neck then
        chain("Torso", "Neck", tr:Lerp(headTurn, 0.4))
        if rest.Neck2 then chain("Neck", "Neck2", tr:Lerp(headTurn, 0.7)) end
        chain(if rest.Neck2 then "Neck2" else "Neck", "Head", headTurn)
    end
    if down > 0 then -- the ground takes the body: never under it, and at the end resting on it with what really is lowest
        pose.Shoulder_L, pose.Shoulder_R = tr + pose.Torso * (rest.Shoulder_L - rest.Torso), tr + pose.Torso * (rest.Shoulder_R - rest.Torso)
        local gap = self.ground(pelvis.X, pelvis.Z) + lay[4] * leg - self:lowest(pose)
        local shift = V(0, lerp(math.max(0, gap), gap, smooth(down)) + self.raise * down, 0)
        for _, j in ipairs({ "Pelvis", "Spine", "Waist", "Torso", "Neck", "Neck2", "Head" }) do
            if pose[j] and rest[j] then pose[j] += shift end
        end
        pelvis = pose.Pelvis
    end
    if rest.Jaw then
        chain("Head", "Jaw", headTurn * A(-(self.jaw + ch.jaw[1]), 0, 0))
    end

    -- limbs that stand
    for _, q in ipairs(limbs) do
        local parent = if q.front then pose.Torso else pelvis
        local foot, flat = sole(self, q, q.used or q.tip)
        q.shown = q.used or q.tip
        q.used = nil
        local root = parent * q.rootOff
        local ankle = foot * q.ankle
        q.lifted = air > 0 or q.kicked > 0
        if q.kicked > 0 then -- a knee, a kick, a raised stomp: the foot is led from the hip
            local kick = if q.side == side then ch.legN else ch.legF
            local frame = A(0, hipYaw, 0)
            if down > 0 then frame = frame:Lerp(pelvis.Rotation, down) end -- a leg that carries nothing goes with the hips
            local at = root + frame:VectorToWorldSpace(V(q.side * kick[3], kick[2] - 1, -kick[1]) * leg)
            local k = smooth(q.kicked)
            ankle = ankle:Lerp(at, k)
            ankle = V(ankle.X, math.max(ankle.Y, lerp(q.pos.Y + q.ankle.Y, self.ground(ankle.X, ankle.Z) + 0.07 * leg, down)), ankle.Z)
            foot = foot:Lerp(F(ankle) * frame * A(kick[4], 0, 0), k)
            foot = foot.Rotation + ankle
            local act = self.action
            if self.target and act and act.move.limb and q.side == side then -- the sole, or the knee, goes to the body that is really there
                local late = act.t - act.move.contact
                local w = smooth((late + 0.24) / 0.2) * (1 - smooth((late - 0.14) / 0.3)) * k
                local miss = self.target - (if act.move.limb == "Foot" then foot * (V(0, 0, q.ball.Z) - q.ankle) else ankle + V(0, q.b, 0))
                local much = 0.45 * leg
                if miss.Magnitude > much then miss = miss.Unit * much end
                ankle += miss * w
                foot += miss * w
            end
            local under = 0
            for _, p in ipairs({ q.heel, V(0, 0, q.ball.Z) }) do
                under = math.max(under, q.pos.Y - (ankle + foot:VectorToWorldSpace(p - q.ankle)).Y)
            end
            ankle += V(0, under, 0)
            foot += V(0, under, 0)
        end
        if air > 0 then -- the legs hang, one a little behind the other, toes down
            local down = parent.Rotation * A(-0.05 + 0.09 * q.side * (0.6 + 0.4 * idle), 0, 0)
            ankle = ankle:Lerp(root + down * V(q.side * 0.03, -0.965 + self.thud.x / leg * 0.2, 0.05) * leg, air)
            foot = foot:Lerp(F(ankle) * down * A(-0.32, 0, 0), air)
            local under = 0 -- just before the landing the hanging toes must not dip into the ground: the knee gives
            for _, p in ipairs({ q.heel, V(0, 0, q.ball.Z) }) do
                under = math.max(under, q.pos.Y - (ankle + foot:VectorToWorldSpace(p - q.ankle)).Y)
            end
            ankle += V(0, under, 0)
        end
        local line = ankle - root
        local d = clamp(line.Magnitude, math.abs(q.a - q.b) + 0.05, (q.a + q.b) * 0.998)
        local dir = line.Unit
        local face = parent.LookVector + flat.LookVector * (1 - down)
        local bend = face * -q.pole
        bend = bend - dir * bend:Dot(dir)
        bend = if bend.Magnitude > 0.02 then bend.Unit else flat.LookVector
        local along = (q.a * q.a - q.b * q.b + d * d) / (2 * d)
        local reach = math.sqrt(math.max(0, q.a * q.a - along * along))
        local knee = root + dir * along + bend * reach
        if down > 0 then -- a knee does not go through the ground: the leg turns about its own line until it is clear, and never in one jump
            local up = UP - dir * dir.Y
            local most = up.Magnitude
            if most > 0.03 and reach > 0.01 then
                up = up / most
                local across = dir:Cross(up)
                local was = q.bend or bend
                local free = math.acos(clamp((self.ground(knee.X, knee.Z) + self.fat[q.knee] * 0.95 - root.Y - dir.Y * along) / (reach * most), -1, 1))
                local own, old = math.atan2(bend:Dot(across), bend:Dot(up)), math.atan2(was:Dot(across), was:Dot(up))
                local goal = own
                if math.abs(own) > free then goal = (if math.abs(own) > 2.2 then (if old < 0 then -1 else 1) elseif own < 0 then -1 else 1) * free end
                local now = old + wrap(goal - old) * (1 - math.exp(-(self.dt or 1 / 60) * 18))
                bend = up * math.cos(now) + across * math.sin(now)
                knee = root + dir * along + bend * reach
            end
        end
        q.bend = bend
        local hinge = dir:Cross(bend) * -q.pole
        pose[q.root] = basis(root, knee - root, hinge) * q.undoA
        pose[q.knee] = basis(knee, ankle - knee, hinge) * q.undoB
        pose[q.foot] = foot.Rotation + (knee + (ankle - knee).Unit * q.b)
        if q.toe then
            local tip = if q.shown < 0 and not q.swing then 1 else 0
            local t = foot.Rotation:Lerp(flat.Rotation, if q.swing then 0.35 else tip)
            pose[q.toe] = t + pose[q.foot] * (rest[q.toe] - rest[q.foot])
        end
    end

    if down > 0 then -- a folded leg under the body lifts it: what the legs lack this moment the hips give the next
        local least = self.ground(pelvis.X, pelvis.Z) - self:lowest(pose, LEGS)
        self.raise = clamp(math.max(self.raise * math.exp(-(self.dt or 1 / 60) * 5), self.raise + least), 0, 0.3 * leg)
    else
        self.raise = 0
        if next(self.flat) then table.clear(self.flat) end
    end
    self:arms(ch, side, hold, guard, breath)
    -- parts that only follow, or turn about one axis
    if rest.Turbine then
        pose.Turbine = pose.Torso * F(rest.Turbine - rest.Torso) * A(0, 0, self.spin)
    end
    return pose
end

local function along(rows: { CFrame }, u: number): CFrame
    local at = clamp(u, 0, 1) * (#rows - 1)
    local i = math.min(math.floor(at), #rows - 2)
    return rows[i + 1]:Lerp(rows[i + 2], at - i)
end
local ROCKET = { PanelA = 0.9, PanelB = 1, EngineA = 1, EngineB = 1 } -- the plates that open for the thruster, and how far
-- Where a machine part stands, seen from its closed place: nil when it is closed.
function Loco:moved(base: string, t: string, k: number): CFrame?
    local gear = if k < 0 then self.gear.L else self.gear.R
    if base == "Chest" then
        local u = self.gear.chest
        if u <= 0 then return nil end
        -- the plate comes off its seat, then swings out on its outer edge like a door, clear of the tubes and of the shoulder
        local free, swing = smooth(u / 0.3), smooth((u - 0.18) / 0.82)
        local look, run = V(k * 0.16, 0.27, -0.95), V(k * 0.828, 0.331, -0.437)
        return F((look * 1.1 + run * 0.9) * (free * self.scale)) * CFrame.fromAxisAngle((-run):Cross(look).Unit, 1.85 * swing)
    elseif base == "Rack" then
        return F(V(k * 0.16, 0.27, -0.95) * ((4.3 * self.gear.rack - 1.7) * self.scale)) -- at rest behind the plate
    end
    local caster, out = gear.caster, if k < 0 then self.deploy.L else self.deploy.R
    local open = (ROCKET[base] or 0) * gear.rocket
    local clip = self.clips.caster
    if clip and clip[base .. t] and (caster > 0 or open > 0) then
        return along(clip[base .. t], math.max(caster, open))
    end
    clip = self.clips.sword
    if clip and out > 0 and clip[base .. t] and base ~= "Sword" then
        return along(clip[base .. t], out * 5)
    end
    return nil
end

-- Two bones to a point: the elbow stays on the side it is on. Returns the turns of both and where elbow and wrist come to lie.
local function reach(from: Vector3, upper: CFrame, fore: CFrame, toFore: Vector3, toHand: Vector3, goal: Vector3, aside: Vector3, own: number?): (CFrame, CFrame, Vector3, Vector3)
    local elbow = from + upper:VectorToWorldSpace(toFore)
    local a, b = toFore.Magnitude, toHand.Magnitude
    local line = goal - from
    local d = clamp(line.Magnitude, math.abs(a - b) + 0.05, (a + b) * 0.995)
    local dir = line.Unit
    local out = elbow - from
    out = out - dir * out:Dot(dir)
    out = if out.Magnitude > 0.02 then out.Unit else aside
    if own and own > 0 then -- the elbow is led to a side of its own, so that it never has to jump over the line
        out = out:Lerp(aside, own)
        out -= dir * out:Dot(dir)
        out = if out.Magnitude > 0.02 then out.Unit else aside
    end
    local along = (a * a - b * b + d * d) / (2 * d)
    local e2 = from + dir * along + out * math.sqrt(math.max(0, a * a - along * along))
    local h2 = from + dir * d
    local function turnTo(p0: Vector3, p1: Vector3): CFrame
        local axis = p0:Cross(p1)
        return if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, p0:Dot(p1))) else CFrame.new()
    end
    return turnTo((elbow - from).Unit, (e2 - from).Unit) * upper, turnTo(fore:VectorToWorldSpace(toHand).Unit, (h2 - e2).Unit) * fore, e2, h2
end

-- Something holds on to this body, or it holds on to something (Clinch):
-- grips.L / grips.R = { at = the point in the world the palm lies on, w = how much, close = how far the fingers are shut }
-- bite = { at, w }: the jaws go there. coil = { at, turn = 1 or -1, clear, w }: the tail lies round that point.
function Loco:mouth(): Vector3
    local head, hull, jaw = self.pose.Head, self.hull.Head, self.rest.Jaw
    if not self.mouthAt then
        local far = 0
        for _, p in ipairs(hull or {}) do far = math.min(far, p.Z) end
        self.mouthAt = V(0, if jaw then (jaw.Y - self.rest.Head.Y) * 0.9 else 0, far * 0.66)
    end
    return head * self.mouthAt
end

function Loco:arms(ch: any, side: number, hold: number, guard: number, breath: number)
    local s, rest, pose = self.style, self.rest, self.pose
    local torso = pose.Torso
    local g = s.guardPose
    for _, k in ipairs({ -1, 1 }) do
        local t = if k < 0 then "_L" else "_R"
        local swing = if k < 0 then self.swingL.x else self.swingR.x
        local near = if k == side then ch.near else ch.far
        -- hanging: a heavy pendulum with a bent elbow that opens on the way back
        local bad = if k < 0 then self.hurt.ArmL else self.hurt.ArmR
        local p = s.hang[1] + swing * (1 - 0.8 * bad) + self.hitP.x * -0.5
        local o = s.hang[2] + breath * 0.006 + math.abs(swing) * 0.06
        local w = s.hang[3]
        local e = s.hang[4] + math.max(0, swing) * 0.55 + breath * 0.008
        local c = s.hang[5]
        p, o, w, e, c = lerp(p, g[1], guard), lerp(o, g[2], guard), lerp(w, g[3], guard), lerp(e, g[4], guard), lerp(c, 1.25, guard)
        p, o, w, e, c = lerp(p, near[1], hold), lerp(o, near[2], hold), lerp(w, near[3], hold), lerp(e, near[4], hold), lerp(c, near[5], hold)
        if bad > 0 then -- hangs low, and a joint that skips now and then
            local skip = math.max(0, math.sin(self.sway * 2.3) - 0.86) * 6 * math.sin(self.sway * 47)
            p, o, w, e = lerp(p, 0.1, bad * 0.75) + skip * 0.06 * bad, lerp(o, 0.03, bad), lerp(w, 0, bad), lerp(e, 0.08, bad * 0.8) + skip * 0.1 * bad
        end
        local jolt = if k < 0 then self.joltL.x else self.joltR.x -- the shock of a blow: the elbow gives, the shoulder goes back
        p -= jolt * 0.16
        e += math.abs(jolt) * 0.3
        local gear = if k < 0 then self.gear.L else self.gear.R
        local claw = 1 - smooth(gear.caster * 5) -- the hand opens flat before it parts
        c *= claw
        local shrug, wrist, tap = ch.shrug[1], (if k == side then ch.wristN else ch.wristF), if k == side then ch.tapN else ch.tapF
        local upper = torso.Rotation * A(p, 0, 0) * A(0, 0, k * o) * A(0, -k * w, 0) -- a minus twist brings the forearm in front of the chest
        local shoulder = torso.Rotation:Lerp(upper, 0.22) * A(0, 0, k * shrug * 0.1)
        local sh, up, fo, ha = "Shoulder" .. t, "UpperArm" .. t, "Forearm" .. t, "Hand" .. t
        pose[sh] = shoulder + torso * (rest[sh] - rest.Torso + V(0, shrug * 0.035 * self.leg, 0))
        pose[up] = upper + pose[sh] * (rest[up] - rest[sh])
        local fore = upper * A(e, 0, 0)
        local act = self.action
        local limb = act and act.move.limb
        if self.target and act and act.move.contact and hold > 0 and (k == side or act.move.both) and not act.move.body and (not limb or limb == "Elbow") then
            -- the blow goes to where the body it hits really is, as far as the arm allows
            local late = act.t - act.move.contact
            local w = smooth((late + 0.24) / 0.2) * (1 - smooth((late - 0.14) / 0.3)) * hold
            if w > 0.001 then
                local from = pose[up].Position
                local toFore, toHand = rest[fo] - rest[up], rest[ha] - rest[fo]
                local goal = self.target + torso.RightVector * (if k == side then 0 else 0.12 * k * self.leg)
                local wristAt = from + upper:VectorToWorldSpace(toFore) + fore:VectorToWorldSpace(toHand)
                if limb or act.move.blade then -- the point of the elbow, and a long blade: the whole arm turns
                    local a, b = (if limb then upper:VectorToWorldSpace(toFore) else wristAt - from).Unit, (goal - from).Unit
                    local axis = a:Cross(b)
                    if axis.Magnitude > 1e-3 then
                        local turn = CFrame.fromAxisAngle(axis.Unit, clamp(math.atan2(axis.Magnitude, a:Dot(b)), 0, 0.6) * w)
                        upper, fore = turn * upper, turn * fore
                    end
                else
                    local miss = goal - (wristAt + fore:VectorToWorldSpace(toHand).Unit * 1.2)
                    local most = 0.45 * self.leg
                    if miss.Magnitude > most then miss = miss.Unit * most end
                    local line = wristAt + miss * w - from
                    local least = 0.55 * (wristAt - from).Magnitude -- an arm folds only so far
                    if line.Magnitude < least then line = line.Unit * least end
                    upper, fore = reach(from, upper, fore, toFore, toHand, from + line, (torso.RightVector * k * 0.5 - UP).Unit, 0.4 * w)
                end
                pose[up] = upper + from
            end
        end
        local grip = self.grips[if k < 0 then "L" else "R"]
        if grip and grip.w > 0.001 then -- the palm lies on the other body: the wrist stops short of it
            local from = pose[up].Position
            local toFore, toHand = rest[fo] - rest[up], rest[ha] - rest[fo]
            local wristAt = from + upper:VectorToWorldSpace(toFore) + fore:VectorToWorldSpace(toHand)
            local palm = if rest["Index1" .. t] then (rest["Index1" .. t] - rest[ha]).Magnitude * 0.7 else 0.07 * self.leg
            local line = grip.at - from
            upper, fore = reach(from, upper, fore, toFore, toHand, wristAt:Lerp(grip.at - (if line.Magnitude > palm + 1 then line.Unit * palm else ZERO), grip.w), (torso.RightVector * k * 0.8 - torso.UpVector * 0.6), math.min(1, grip.w * 1.5))
            c = lerp(c, grip.close or 0.9, grip.w * claw)
            pose[up] = upper + from
        end
        local prop = (if k == side then ch.propN else ch.propF)[1] * hold
        if prop > 0.001 then -- the fist carries weight: elbow and shoulder find the ground wherever it is
            local from = pose[up].Position
            local toFore, toHand = rest[fo] - rest[up], rest[ha] - rest[fo]
            local wristAt = from + upper:VectorToWorldSpace(toFore) + fore:VectorToWorldSpace(toHand)
            local knuckle = if rest["Index1" .. t] then (rest["Index1" .. t] - rest[ha]).Magnitude else 0.1 * self.leg
            local y = self.ground(wristAt.X, wristAt.Z)
            local tall = knuckle * 1.25
            for _ = 1, 2 do
                local e2, h2
                upper, fore, e2, h2 = reach(from, upper, fore, toFore, toHand, wristAt:Lerp(V(wristAt.X, y + tall, wristAt.Z), prop), torso.RightVector * k)
                wristAt = V(h2.X, wristAt.Y, h2.Z)
                tall = knuckle * (0.35 + 0.9 * math.abs((h2 - e2).Unit.Y))
            end
            pose[up] = upper + from
        end
        if ch.lay[3] > 0 then -- on the ground: neither elbow nor fist goes under it
            local function clear(key: string, turn: CFrame, from: Vector3, arm: Vector3, least: number): CFrame
                local tip = turn:VectorToWorldSpace(arm)
                local long = arm.Magnitude
                local y = clamp(least - from.Y, -long, long)
                local want = V(0, 0, 0)
                if tip.Y < y then
                    -- the deeper it would go, the more it gives way outward and forward: no moment where the side is in doubt
                    local flat = V(tip.X, 0, tip.Z) + (torso.RightVector * k + torso.LookVector * 0.4 + torso.UpVector * 0.3) * V(1, 0, 1) * (y - tip.Y) * 1.2
                    flat = if flat.Magnitude > 0.02 then flat.Unit else V(0, 0, -1)
                    local goal = flat * math.sqrt(math.max(0.01, long * long - y * y)) + V(0, y, 0)
                    local axis = tip:Cross(goal)
                    if axis.Magnitude > 1e-4 then want = axis.Unit * math.atan2(axis.Magnitude, tip:Dot(goal)) end
                end
                return self:give(key, want) * turn
            end
            local from = pose[up].Position
            local g = self.ground(from.X, from.Z)
            local was = upper
            upper = clear(up, upper, from, rest[fo] - rest[up], g + self.fat[fo])
            fore = upper * was:Inverse() * fore
            fore = clear(fo, fore, from + upper:VectorToWorldSpace(rest[fo] - rest[up]), rest[ha] - rest[fo], g + math.max(self.fat[ha], self.fat[fo] * 0.9))
            pose[up] = upper + from
        end
        pose[fo] = fore + pose[up] * (rest[fo] - rest[up])
        local loose = self.wristHurt[if k < 0 then "L" else "R"] * (0.55 + 0.12 * math.sin(self.sway * 3.1) + self.plate.x * 0.2) -- the forearm is broken: the hand hangs and swings
        local hand = fore * A((-math.max(0, e - 0.3) * 0.12 + wrist[1]) * claw - loose, 0, 0) * A(0, k * (wrist[2] * claw), 0)
        pose[ha] = hand + pose[fo] * (rest[ha] - rest[fo])
        if ch.lay[3] > 0 then -- the hand lies on the ground instead of digging into it
            local at = pose[ha].Position
            local deep = self.ground(at.X, at.Z) + 0.05 - self:lowest(pose, { ha })
            local axis = (-hand.UpVector):Cross(UP)
            local want = if deep > 0 and axis.Magnitude > 0.02 then axis.Unit * math.asin(clamp(deep / (0.11 * self.leg), 0, 1)) else V(0, 0, 0)
            hand = self:give(ha, want) * hand
            pose[ha] = hand + at
        end
        local palm = ha
        if rest["HandCore" .. t] then
            palm = "HandCore" .. t
            local at = hand + pose[ha] * (rest[palm] - rest[ha])
            local m = self:moved("HandCore", t, k)
            pose[palm] = if m then at * m else at
        end
        if rest["Index1" .. t] then
            local knuckles = (rest["Index1" .. t] - (rest["Pinky1" .. t] or rest["Ring1" .. t])).Unit
            for f, name in ipairs(FINGERS) do
                local turn, up2 = pose[palm].Rotation, palm
                local c = c + tap[f] * claw
                for i = 1, 3 do
                    local j = name .. i .. t
                    if not rest[j] then break end
                    turn = turn * CFrame.fromAxisAngle(knuckles, c * k * (if i == 1 then 0.9 else 1.05))
                    pose[j] = turn + pose[up2] * (rest[j] - rest[up2])
                    local m = if i == 1 then self:moved(name .. "1", t, k) else nil
                    if m then
                        pose[j] = pose[j] * m
                        turn = pose[j].Rotation
                    end
                    up2 = j
                end
            end
            local turn, up2 = pose[palm].Rotation, palm
            for i = 1, 3 do
                local j = "Thumb" .. i .. t
                if not rest[j] then break end
                turn = turn * CFrame.fromAxisAngle(knuckles, (c + tap[5] * claw) * k * 0.35)
                pose[j] = turn + pose[up2] * (rest[j] - rest[up2])
                local m = if i == 1 then self:moved("Thumb1", t, k) else nil
                if m then
                    pose[j] = pose[j] * m
                    turn = pose[j].Rotation
                end
                up2 = j
            end
        end
        for _, name in ipairs({ "Sword", "Blade" }) do -- folds out of the forearm
            local j = name .. t
            if rest[j] and rest[name .. "1" .. t] then -- a blade in pieces: they leave the forearm as one pack, each stops at its place, then all close up
                local out = if k < 0 then self.deploy.L else self.deploy.R
                local n = 1
                while rest[name .. (n + 1) .. t] do n += 1 end
                local last = name .. n .. t
                local line = rest[last] - rest[j]
                local far, d = line.Magnitude, line.Unit
                local gap = 1 + 0.07 * (1 - smooth((out - 0.9) / 0.1))
                local run = smooth(clamp((out - 0.12) / 0.74, 0, 1) ^ 0.8) * (far * 1.08 + 3.4 * self.scale)
                for i = 0, n do
                    local q = if i == 0 then j else name .. i .. t
                    if rest[q] then
                        local own = (rest[q] - rest[j]):Dot(d)
                        local at = math.min(own * gap, run - 3.4 * self.scale)
                        pose[q] = fore + pose[fo] * (rest[q] + d * (at - own) - rest[fo])
                    end
                end
            elseif rest[j] then
                local out = smooth(if k < 0 then self.deploy.L else self.deploy.R)
                pose[j] = fore * A((1 - out) * -2.9, 0, 0) + pose[fo] * (rest[j] - rest[fo])
            end
        end
        for name, up2 in pairs(s.follow) do
            local j = name .. t
            if rest[j] then
                local parent = pose[up2] or pose[up2 .. t]
                pose[j] = parent.Rotation * A(self.plate.x * 0.012, 0, 0) + parent * (rest[j] - (rest[up2] or rest[up2 .. t]))
                if self.panels[j] then
                    pose[j] = pose[j] * self.panels[j]
                end
                local m = self:moved(name, t, k)
                if m then
                    pose[j] = pose[j] * m
                end
                if name == "Caster" and gear.ring ~= 0 then -- the barrel turns into its lock
                    pose[j] = pose[j] * A(0, k * gear.ring, 0)
                end
            end
        end
        for _, p in ipairs(s.pistons) do -- two halves that slide in each other: each points at the other's foot
            local a, b = p[1] .. t, p[3] .. t
            if rest[a] and rest[b] then
                local base, plate = pose[p[2]], pose[p[4] .. t]
                local from = base * (rest[a] - rest[p[2]])
                local to = plate * (rest[b] - rest[p[4] .. t])
                local was, now = base:VectorToWorldSpace(rest[b] - rest[a]).Unit, (to - from).Unit
                local axis = was:Cross(now)
                local turn = base.Rotation
                if axis.Magnitude > 1e-4 then
                    turn = CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, was:Dot(now))) * turn
                end
                pose[a], pose[b] = turn + from, turn + to
            end
        end
    end
    for j, up in pairs(s.fixed) do
        if rest[j] then
            pose[j] = pose[up].Rotation + pose[up] * (rest[j] - rest[up])
            if self.panels[j] then
                pose[j] = pose[j] * self.panels[j]
            end
        end
    end
end

Loco.sole, Loco.basis = sole, basis
return Loco
