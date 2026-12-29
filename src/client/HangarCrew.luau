--!strict
-- The people of the bay. Each has two legs, two arms, a trade and a clock of its own, so no two do the same thing at the same moment.
-- HangarLive says where a person is and what they do; the way from here to there, the turn, the start and the stop are made here.
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local U = 0.56 -- studs for a metre of a person; the machine is 27 studs tall
local C = {}
C.__index = C
-- trade: colours of helmet and vest, what is in the hand
C.trades = {
    Lead = { C3(236, 238, 240), C3(214, 120, 30), "Tablet" }, Welder = { C3(40, 42, 46), C3(92, 66, 40), "Torch" }, Hydraulic = { C3(222, 178, 36), C3(212, 92, 28), "Wrench" }, Reactor = { C3(236, 238, 240), C3(222, 224, 226), "Meter" },
    Electric = { C3(48, 96, 170), C3(212, 92, 28), "Wrench" }, Crane = { C3(222, 178, 36), C3(196, 200, 40), "Radio" }, Safety = { C3(190, 44, 36), C3(196, 200, 40), "Baton" }, Loader = { C3(222, 178, 36), C3(70, 82, 98), "None" },
} :: { [string]: any }
C.acts = { "Idle", "Walk", "Carry", "Tablet", "Weld", "Wrench", "Grind", "Signal", "Radio", "Lever", "Kneel", "Type", "Look", "Point", "Haul", "Wipe" }
local TOOL = { Tablet = { V(0.3, 0.02, 0.22), C3(90, 200, 225), Enum.Material.Neon }, Torch = { V(0.07, 0.07, 0.42), C3(150, 154, 158), Enum.Material.Metal }, Wrench = { V(0.08, 0.05, 0.5), C3(160, 164, 168), Enum.Material.Metal }, Meter = { V(0.2, 0.12, 0.26), C3(224, 190, 60), Enum.Material.SmoothPlastic },
    Radio = { V(0.08, 0.2, 0.06), C3(24, 24, 26), Enum.Material.SmoothPlastic }, Baton = { V(0.06, 0.06, 0.5), C3(255, 96, 40), Enum.Material.Neon } } :: { [string]: any }

local function wrap(a: number): number
    return math.atan2(math.sin(a), math.cos(a))
end
function C.new(parent: Instance, home: CFrame): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "HangarCrew", parent
    return setmetatable({ folder = folder, home = home, list = {}, parts = {}, frames = {}, clock = 0 }, C)
end
function C:add(trade: string, at: Vector3, yaw: number, act: string): any
    local look = C.trades[trade]
    local n = #self.list + 1
    local w: any = { trade = trade, at = at, yaw = yaw, act = act, bits = {}, pace = 0, step = n * 1.7, seed = n * 2.39, rate = 0.86 + 0.07 * (n * 5 % 5), tall = 0.95 + 0.025 * (n * 3 % 5), path = nil, mix = {}, wait = 0 }
    local skin, suit = C3(196, 150, 120):Lerp(C3(110, 76, 56), (n * 7 % 10) / 10), C3(44, 50, 60):Lerp(C3(70, 62, 50), (n * 3 % 7) / 7)
    local function bit(name: string, size: Vector3, color: Color3, mat: Enum.Material?, ball: boolean?)
        local p = Instance.new("Part")
        p.Name, p.Size, p.Color, p.Material, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = name, size * U * w.tall, color, mat or Enum.Material.Fabric, true, false, false, false, name == "Chest"
        if ball then p.Shape = Enum.PartType.Ball end
        p.Parent = self.folder
        w.bits[name] = p
    end
    bit("Hips", V(0.34, 0.2, 0.22), suit)
    bit("Chest", V(0.42, 0.46, 0.25), look[2])
    bit("Head", V(0.2, 0.24, 0.22), skin, Enum.Material.SmoothPlastic)
    bit("Helmet", V(0.31, 0.31, 0.31), look[1], Enum.Material.SmoothPlastic, true)
    for _, s in { "L", "R" } do
        bit("Upper" .. s, V(0.13, 0.32, 0.14), suit)
        bit("Fore" .. s, V(0.11, 0.32, 0.12), if trade == "Reactor" then look[2] else suit)
        bit("Thigh" .. s, V(0.17, 0.46, 0.18), suit)
        bit("Shin" .. s, V(0.15, 0.48, 0.17), if trade == "Reactor" then look[2] else suit:Lerp(C3(20, 20, 20), 0.4))
    end
    local tool = TOOL[look[3]]
    if tool then bit("Tool", tool[1] / w.tall, tool[2], tool[3]) end
    self.list[n] = w
    return w
end
-- Walks along points at speed (studs a second), then does `act` looking along yaw. A lift is only a point above another.
function C:go(w: any, points: { Vector3 }, speed: number, act: string, yaw: number)
    w.path, w.leg, w.speed, w.after, w.face = points, 1, speed, act, yaw
end
function C:stand(w: any, at: Vector3, yaw: number, act: string)
    w.path, w.at, w.face, w.after, w.act = nil, at, yaw, act, act
end
function C:busy(w: any): boolean
    return w.path ~= nil
end

-- shoulders forward, out, elbow; hips forward, knee: angles of this moment
local function pose(w: any, t: number, out: { number })
    local act = w.act
    local s = math.sin
    local lean, twist, nod, look, crouch, bob = 0, 0, 0, 0, 0, 0
    local lp, lo, le, rp, ro, re, lh, lk, rh, rk = 0.05, 0.08, 0.15, 0.05, 0.08, 0.15, 0, 0, 0, 0
    local breath = s(t * 1.6) * 0.02
    if act == "Walk" or act == "Carry" or act == "Haul" then
        local p = w.step
        local k = math.clamp(w.pace / 2.4, 0.25, 1.3)
        lh, rh = s(p) * 0.52 * k, -s(p) * 0.52 * k
        lk, rk = math.max(0, math.cos(p)) * 0.85 * k, math.max(0, -math.cos(p)) * 0.85 * k
        bob = math.abs(math.cos(p)) * 0.035 * k - 0.02
        lean, twist = 0.05 + 0.05 * k, s(p) * 0.07 * k
        if act == "Walk" then
            lp, rp, le, re = -s(p) * 0.45 * k, s(p) * 0.45 * k, 0.35, 0.35
        elseif act == "Carry" then
            lp, rp, le, re, lean = 0.55, 0.55, 1.05, 1.05, -0.04
        else
            rp, ro, re, lp, le, lean = 1.2, 0.15, 1.5, 0.4, 0.9, 0.2 -- the hose runs over the shoulder
        end
    elseif act == "Tablet" then
        lp, le, rp, re, nod = 0.55, 1.35, 0.6 + 0.04 * s(t * 5), 1.45 + 0.08 * s(t * 7.3), 0.42 + 0.3 * math.min(0, s(t * 0.43))
        look = 0.25 * s(t * 0.31)
    elseif act == "Weld" then
        lean, nod, rp, re, lp, le = 0.22, 0.24, 1.05 + 0.03 * s(t * 9), 0.7, 0.95, 0.95
        twist = 0.06 * s(t * 0.6)
        rh, rk, lh = -0.18, 0.12, 0.2
    elseif act == "Wrench" then
        local pull = s(t * 2.6)
        lean, twist, rp, re, lp, le, nod = 0.16 + 0.05 * pull, 0.22 * pull, 0.95 + 0.34 * pull, 0.75 - 0.3 * pull, 0.9 + 0.22 * pull, 0.8, 0.2
        lh, rh = 0.25, -0.25
    elseif act == "Grind" then
        lean, nod, rp, lp, re, le = 0.26, 0.3, 0.95 + 0.02 * s(t * 31), 0.9 + 0.02 * s(t * 29), 0.8 + 0.12 * s(t * 1.7), 0.85 + 0.12 * s(t * 1.7)
        lh, rh = 0.22, -0.2
    elseif act == "Signal" then
        rp, ro, re, lp, le = 2.5 + 0.35 * s(t * 3.4), 0.2 + 0.25 * s(t * 3.4), 0.35, 0.1, 0.2
        nod = -0.25
    elseif act == "Radio" then
        rp, re, nod, look, lp, le = 0.75, 2.1, -0.1, 0.4 * s(t * 0.5), 0.05, 0.9
    elseif act == "Lever" then
        local k = s(t * 0.9)
        lp, le, rp, re, nod = 0.75 + 0.18 * k, 0.8 - 0.2 * k, 0.7 - 0.18 * s(t * 0.7), 0.85, -0.18
        lean = 0.06
    elseif act == "Kneel" then
        crouch, lh, lk, rh, rk, lean, nod = 0.42, 1.35, 1.5, -0.15, 1.55, 0.2, 0.25
        rp, re, lp, le = 0.85 + 0.12 * s(t * 3.1), 0.7, 0.75, 0.8
    elseif act == "Type" then
        lp, rp, le, re, nod = 0.55 + 0.03 * s(t * 11), 0.55 + 0.03 * s(t * 9.1), 1.15, 1.15, 0.12
        look = 0.2 * s(t * 0.4)
    elseif act == "Look" then
        nod, look, lp, rp, le, re = -0.45 + 0.08 * s(t * 0.6), 0.3 * s(t * 0.37), 0.35, 0.35, 1.9, 1.9
        lo, ro = -0.1, -0.1
    elseif act == "Point" then
        rp, re, nod, look, lp, le = 1.75 + 0.08 * s(t * 1.9), 0.1, -0.25, 0, 0.1, 0.3
    elseif act == "Wipe" then
        rp, ro, re, lean, nod = 1.15 + 0.2 * s(t * 3.3), 0.15 + 0.3 * math.cos(t * 3.3), 0.5, 0.08, 0.05
    else
        look, nod = 0.35 * s(t * 0.33), 0.05 * s(t * 0.5)
        lh, rh = 0.04, -0.04
        twist = 0.05 * s(t * 0.27)
        if s(t * 0.21) > 0.4 then rp, re = 0.4, 1.7 end
    end
    out[1], out[2], out[3], out[4], out[5], out[6] = lean + breath, twist, nod, look, crouch, bob
    out[7], out[8], out[9], out[10], out[11], out[12] = lp, lo, le, rp, ro, re
    out[13], out[14], out[15], out[16] = lh, lk, rh, rk
end
local now = table.create(16, 0)
function C:step(dt: number)
    self.clock += dt
    local parts, frames = self.parts, self.frames
    table.clear(parts)
    table.clear(frames)
    local home = self.home
    for _, w in self.list do
        if w.path then
            local goal = w.path[w.leg]
            local d = goal - w.at
            local far = d.Magnitude
            local flat = V(d.X, 0, d.Z)
            local riding = flat.Magnitude < 0.05 and far > 0.05 -- the lift carries, the legs stand
            local last = w.leg == #w.path
            local want = if riding then 5 else w.speed * (if last then math.clamp(far / 1.2 + 0.25, 0.25, 1) else 1)
            w.pace += (want - w.pace) * (1 - math.exp(-6 * dt))
            local go = w.pace * dt
            if flat.Magnitude > 0.05 then
                local yaw = math.atan2(-flat.X, -flat.Z)
                w.yaw += math.clamp(wrap(yaw - w.yaw), -7 * dt, 7 * dt)
                w.act = if w.after == "Carry" or w.after == "Haul" then w.after else "Walk"
            else
                w.act = "Idle"
            end
            if far <= go + 0.02 then
                w.at = goal
                w.leg += 1
                if w.leg > #w.path then w.path, w.act = nil, w.after end
            else
                w.at += d.Unit * go
            end
            if not riding then w.step += go / (0.72 * U) * math.pi * 0.5 end
        else
            w.pace = 0
            if w.face then w.yaw += math.clamp(wrap(w.face - w.yaw), -5 * dt, 5 * dt) end
            if w.act ~= w.after and w.after then w.act = w.after end
        end
        pose(w, self.clock * w.rate + w.seed, now)
        local mix = w.mix
        local k = if #mix == 0 then 1 else 1 - math.exp(-9 * dt)
        for i = 1, 16 do mix[i] = (mix[i] or 0) + (now[i] - (mix[i] or 0)) * (if (w.act == "Walk" or w.act == "Carry" or w.act == "Haul") and i > 5 then math.min(1, k * 2.6) else k) end
        local u = U * w.tall
        local base = home * F(w.at) * A(0, w.yaw, 0)
        local hips = base * F(0, (0.93 - mix[5] + mix[6]) * u, 0)
        local chest = hips * A(-mix[1], mix[2], 0) * F(0, 0.32 * u, 0)
        local head = chest * F(0, 0.36 * u, 0) * A(-mix[3], mix[4], 0)
        local b = w.bits
        local function set(p: BasePart?, cf: CFrame)
            if p then
                table.insert(parts, p)
                table.insert(frames, cf)
            end
        end
        set(b.Hips, hips)
        set(b.Chest, chest)
        set(b.Head, head)
        set(b.Helmet, head * F(0, 0.1 * u, 0.01 * u))
        for side, s in { L = -1, R = 1 } do
            local o = if s < 0 then 7 else 10
            local shoulder = chest * F(s * 0.27 * u, 0.19 * u, 0) * A(mix[o], 0, s * mix[o + 1])
            local elbow = shoulder * F(0, -0.3 * u, 0) * A(mix[o + 2], 0, 0)
            set(b["Upper" .. side], shoulder * F(0, -0.15 * u, 0))
            set(b["Fore" .. side], elbow * F(0, -0.15 * u, 0))
            if s > 0 and b.Tool then set(b.Tool, elbow * F(0, -0.33 * u, -0.1 * u)) end
            local h = if s < 0 then 13 else 15
            local hip = hips * F(s * 0.1 * u, -0.05 * u, 0) * A(mix[h], 0, 0)
            local knee = hip * F(0, -0.45 * u, 0) * A(-mix[h + 1], 0, 0)
            set(b["Thigh" .. side], hip * F(0, -0.22 * u, 0))
            set(b["Shin" .. side], knee * F(0, -0.22 * u, 0))
        end
    end
    if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end
function C:Destroy()
    self.folder:Destroy()
end
return C
