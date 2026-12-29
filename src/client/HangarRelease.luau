--!strict
-- The bay lets go of the machine. Cables with weight hang between the towers and the armour, are pulled out one after the other and swing; bolts, covers, clamps
-- and bars that held it fall as far as the floor, bounce as their weight allows, slide and stay lying. Nothing vanishes.
-- Gravity is what it is at this size: 27 studs are the height of a tower block, so a cover needs two seconds to the floor.
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M, CYL = Enum.Material, Enum.PartType.Cylinder
local R = {}
R.__index = R
R.gravity = 11
local STEEL, DARK, YELLOW, RED = C3(118, 124, 130), C3(38, 42, 47), C3(184, 134, 36), C3(150, 42, 32)
-- name, size, colour, shape, how much of the fall comes back, how it slides, sound, weight 0..1
R.kinds = {
    Pin = { V(1.2, 0.3, 0.3), STEEL, CYL, 0.42, 0.72, 0.1 }, Bolt = { V(0.55, 0.42, 0.42), C3(150, 130, 90), CYL, 0.46, 0.7, 0.05 }, Cap = { V(0.32, 1.0, 1.0), YELLOW, CYL, 0.36, 0.6, 0.2 },
    Cover = { V(1.5, 0.12, 1.1), C3(88, 96, 106), nil, 0.2, 0.5, 0.45 }, Clamp = { V(0.8, 0.6, 1.7), RED, nil, 0.16, 0.4, 0.6 }, Bar = { V(0.26, 0.26, 3.8), YELLOW, nil, 0.24, 0.55, 0.5 }, Shield = { V(2.1, 0.16, 1.6), DARK, nil, 0.1, 0.36, 1 },
} :: { [string]: any }
local MIX = { "Cover", "Pin", "Clamp", "Bar", "Shield", "Cover", "Pin", "Cap", "Cover", "Bolt", "Clamp", "Cover", "Pin", "Bar" }

function R.new(set: any, many: number, ropes: number): any
    local self: any = setmetatable({ set = set, bits = {}, ropes = {}, clock = 0, on = false, landed = {} }, R)
    for i = 1, many do
        local kind = MIX[(i - 1) % #MIX + 1]
        local k = R.kinds[kind]
        local list: { any } = { { k[1], F(), k[2], M.Metal, k[3] } }
        if kind == "Cover" or kind == "Shield" then -- ribs, and the straps it hung on
            for _, s in { -1, 1 } do
                table.insert(list, { V(0.12, k[1].Y * 2, k[1].Z * 1.02), F(s * k[1].X * 0.32, 0.01, 0), if kind == "Shield" then YELLOW else STEEL, M.Metal })
                table.insert(list, { V(0.16, 0.16, 0.16), F(s * k[1].X * 0.44, k[1].Y * 0.6, k[1].Z * 0.36), DARK, M.Metal })
            end
        end
        set.mover("Bit" .. i, list)
        self.bits[i] = { name = "Bit" .. i, kind = kind, half = k[1] / 2, bounce = k[4], slide = k[5], heavy = k[6], state = "off" }
    end
    for i = 1, ropes do
        local n = 11
        local thick = if i % 3 == 0 then 0.34 else 0.2
        local list = {}
        for _ = 1, n - 1 do table.insert(list, { V(1, thick, thick), F(), if i % 3 == 1 then C3(150, 62, 34) else C3(24, 25, 28), M.Rubber, CYL }) end
        table.insert(list, { V(0.7, thick * 2.1, thick * 2.1), F(), YELLOW, M.Metal, CYL }) -- the plug
        set.mover("Wire" .. i, list)
        local r: any = { name = "Wire" .. i, n = n, p = table.create(n, V(0, 0, 0)), q = table.create(n, V(0, 0, 0)), free = true, fresh = true, long = 1, thick = thick }
        self.ropes[i] = r
    end
    return self
end

-- ---- cables --------------------------------------------------------------------------------------------------------------------------------------
-- a: where it hangs, b: the socket or nil when it hangs free. slack: how much longer than the way.
function R:wire(i: number, a: Vector3, b: Vector3?, slack: number, dt: number)
    local r = self.ropes[i]
    if not r then return end
    local n, p, q = r.n, r.p, r.q
    if r.fresh then
        local e = b or a - V(0, 7, 0)
        r.fresh, r.long = false, math.max(1, (e - a).Magnitude * slack) / (n - 1)
        for k = 1, n do
            local u = (k - 1) / (n - 1)
            p[k] = a:Lerp(e, u) - V(0, 4 * (slack - 1) * 4 * u * (1 - u), 0)
            q[k] = p[k]
        end
    end
    if b == nil and not r.free then -- pulled out: the end kicks back towards where it hangs
        local kick = (a - p[n]).Unit * 0.12 + V(0, 0.05, 0.03 * (i % 3 - 1))
        for k = n - 2, n do q[k] -= kick * ((k - n + 3) / 3) end
    end
    r.free = b == nil
    local h = math.min(dt, 1 / 30)
    local calm = math.exp(-0.55 * h)
    for k = 2, n do
        local v = (p[k] - q[k]) * calm
        q[k] = p[k]
        p[k] += v - V(0, R.gravity * h * h, 0)
    end
    for _ = 1, 7 do
        p[1] = a
        if b then p[n] = b end
        for k = 1, n - 1 do
            local d = p[k + 1] - p[k]
            local far = d.Magnitude
            if far > r.long then -- a rope pulls, it does not push
                local fix = d * ((far - r.long) / far)
                local w1, w2 = if k == 1 then 0 else 0.5, if k == n - 1 and b then 0 else 0.5
                if w1 + w2 > 0 then
                    p[k] += fix * (w1 / (w1 + w2))
                    p[k + 1] -= fix * (w2 / (w1 + w2))
                end
            end
        end
        for k = 2, n do if p[k].Y < 0.2 then p[k] = V(p[k].X, 0.2, p[k].Z) end end
    end
    local g = self.set.movers[r.name]
    for k = 1, n do
        local piece = g.parts[k]
        local from, to = p[math.min(k, n - 1)], p[math.min(k, n - 1) + 1]
        local d = to - from
        local far = math.max(d.Magnitude, 0.02)
        local cf = CFrame.lookAt(if k == n then to else (from + to) / 2, (if k == n then to else (from + to) / 2) + d / far, if math.abs(d.Y / far) > 0.98 then V(1, 0, 0) else V(0, 1, 0)) * A(0, math.pi / 2, 0)
        if k < n and math.abs(piece[1].Size.X - far - 0.06) > 0.04 then piece[1].Size = V(far + 0.06, r.thick, r.thick) end
        table.insert(self.set.from, piece[1])
        table.insert(self.set.to, self.set.home * cf)
    end
end

-- ---- what falls ----------------------------------------------------------------------------------------------------------------------------------
-- seats: { at (bay frame), out, joint, early }. Every piece gets a seat and a moment between 0 and 1 of the release. frame(joint): where that joint is.
function R:arm(seats: { any }, frame: (string) -> CFrame?)
    self.clock = 0
    for i, b in self.bits do
        local s = seats[(i - 1) % math.max(1, #seats) + 1]
        if not s then
            b.state = "off"
            continue
        end
        local out = s.out
        local side = V(-out.Z, 0, out.X)
        b.at = s.at + out * (b.half.Y + 0.12) + side * (if s.early then 0 else 0.5 * math.sin(i * 2.7))
        b.rot = CFrame.lookAt(V(0, 0, 0), side + V(0, 0.2 * math.sin(i), 0), out)
        b.out, b.state, b.when = out, "held", 0
        local turn = (i * 0.618) % 1 -- those on the front come down while everybody looks there, the others take longer
        b.when = if s.early then 0.01 + 0.6 * turn else 0.25 + 0.74 * turn
        local cf = frame(s.joint)
        b.joint = s.joint
        b.off = if cf then cf:Inverse() * F(b.at) * b.rot else nil
        self.set:put(b.name, F(b.at) * b.rot)
    end
    self.armed = true
end
-- What still holds goes where the armour goes: a machine that stands breathes.
function R:follow(frame: (string) -> CFrame?)
    for _, b in self.bits do
        local cf = b.state == "held" and b.off and frame(b.joint)
        if cf then
            local at = cf * b.off
            b.at, b.rot = at.Position, at.Rotation
            self.set:put(b.name, at)
        end
    end
end
function R:clear()
    self.armed = false
    for _, b in self.bits do
        b.state = "off"
        self.set:put(b.name, F(0, -300, 0))
    end
end
function R:drop(b: any, push: number)
    b.state, b.t = "fall", 0
    b.v = b.out * (1.6 + push * (1.4 - b.heavy)) + V(0, 0.9 * (1 - b.heavy), 0) + V(b.out.Z, 0, -b.out.X) * 0.8 * math.sin(b.when * 91)
    b.axis = V(math.sin(b.when * 37), 0.4 * math.cos(b.when * 53), math.cos(b.when * 29)).Unit
    b.spin = (2.6 - 1.7 * b.heavy) * (0.7 + 0.6 * math.abs(math.sin(b.when * 71)))
end
-- share: 0..1, how far the release is; what was due falls. feet: { Vector3 } things on the floor pieces roll off from. land(kind, at, speed, heavy) is called for each hit.
function R:step(dt: number, share: number, feet: { Vector3 }, land: (string, Vector3, number, number) -> ())
    self.clock += dt
    local set = self.set
    self.moving = 0
    for _, b in self.bits do
        if b.state == "held" and share >= b.when then self:drop(b, 2.2) end
        if b.state ~= "fall" then continue end
        self.moving += 1
        local left = math.min(dt, 0.1)
        while left > 1e-5 do
            local h = math.min(left, 1 / 90)
            left -= h
            b.t += h
            b.v -= V(0, R.gravity * h, 0)
            b.at += b.v * h
            b.rot = CFrame.fromAxisAngle(b.axis, b.spin * h) * b.rot
            for _, f in feet do -- a sole of the machine stands there
                local d = V(b.at.X - f.X, 0, b.at.Z - f.Z)
                if b.at.Y < 2.6 and d.Magnitude < 2.6 and d.Magnitude > 0.01 then
                    local n = d.Unit
                    b.at = V(f.X, b.at.Y, f.Z) + n * 2.6
                    local into = b.v:Dot(n)
                    if into < 0 then b.v -= n * into * 1.3 end
                end
            end
            -- the lowest corner
            local x, y, z = b.rot.XVector, b.rot.YVector, b.rot.ZVector
            local low = math.abs(x.Y) * b.half.X + math.abs(y.Y) * b.half.Y + math.abs(z.Y) * b.half.Z
            if b.at.Y - low < 0.04 then
                b.at = V(b.at.X, 0.04 + low, b.at.Z)
                local hit = -b.v.Y
                if hit > 0 then
                    local again = hit * b.bounce * (1 - 0.4 * math.min(1, hit / 20)) -- a hard blow bends something, less comes back
                    if hit > 1.2 then
                        land(b.kind, b.at - V(0, low, 0), hit, b.heavy)
                        b.v = V(b.v.X * 0.75, again, b.v.Z * 0.75)
                        b.spin = b.spin * 0.6 + hit * 0.16 * (1 - b.heavy)
                    else
                        b.v = V(b.v.X, 0, b.v.Z)
                    end
                end
                -- it slides, and topples onto its nearest flat side
                local keep = math.exp(-(1.2 + 4 * (1 - b.slide)) * h)
                local flatly = V(b.v.X, 0, b.v.Z) * keep
                local pace = flatly.Magnitude
                flatly = if pace > 1e-3 then flatly * (math.max(0, pace - 2.4 * (1 - b.slide) * h) / pace) else V(0, 0, 0)
                b.v = V(flatly.X, b.v.Y, flatly.Z)
                local flat, best = x, math.abs(x.Y) / math.max(b.half.X, 0.05) ^ 0.5
                for _, c in { { y, b.half.Y }, { z, b.half.Z } } :: { any } do
                    local q = math.abs(c[1].Y) / math.max(c[2], 0.05) ^ 0.5
                    if q > best then flat, best = c[1], q end
                end
                local up, goal = if flat.Y < 0 then -flat else flat, V(0, 1, 0)
                if R.kinds[b.kind][3] and b.half.X > b.half.Y then -- a pin lies on its side, whichever
                    up, goal = x, V(x.X, 0, x.Z + 1e-4).Unit
                end
                local turn = up:Cross(goal)
                local tilt = math.asin(math.clamp(turn.Magnitude, 0, 1))
                if tilt > 1e-3 then b.rot = CFrame.fromAxisAngle(turn.Unit, math.min(tilt, (3.4 * tilt + 0.5) * h)) * b.rot end
                b.spin *= math.exp(-5 * h)
                if tilt < 0.03 and b.v.Magnitude < 0.12 then
                    b.state = "lies"
                    break
                end
            end
        end
        set:put(b.name, F(b.at) * b.rot)
    end
end
return R
