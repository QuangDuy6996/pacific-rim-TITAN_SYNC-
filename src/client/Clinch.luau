--!strict
-- Hands on the other body. Two machines of flesh and steel that hold each other are two drawings; this tells each of them where the other one is,
-- so that a claw lies on a shoulder, a forearm in the jaws and a coil round the waist, whatever the size of the two. No engine types but Vector3; decides nothing.
local C = {}
local V = Vector3.new
local GRAB, LET = 0.3, 0.2
local SLOW = { TailWrap = { 0.55, 0.55 } } :: { [string]: { number } } -- a tail is long: it needs time to close and to open
local OTHER = { L = "R", R = "L" }

-- One side of a hold as it is drawn. w: how much it holds, tug: the last pull against it, dying away.
function C.new(): any
    return { last = {} :: { [string]: any }, w = 0, kind = "", side = "R", tug = 0, pulls = 0, turn = 1, id = "" }
end
local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
-- want: { kind, side, pulls, id } or nil. Returns how much of the hold there is now.
function C.ease(c: any, want: any?, dt: number, heavy: boolean?): number
    if want and (want.id == c.id or c.w <= 0) then
        if want.id ~= c.id then c.pulls, c.tug = want.pulls or 0, 0 end
        c.id, c.kind, c.side = want.id, want.kind, want.side
        c.w = math.min(1, c.w + dt / (if SLOW[c.kind] then SLOW[c.kind][1] else GRAB))
        if (want.pulls or 0) > c.pulls then
            c.pulls = want.pulls
            c.tug = 1
        end
    else
        c.w = math.max(0, c.w - dt / (if heavy and SLOW[c.kind] then SLOW[c.kind][2] else LET))
    end
    c.tug = math.max(0, c.tug - dt / 0.3)
    return smooth(c.w)
end
local function between(pose: any, a: string, b: string, k: number): Vector3
    return pose[a].Position:Lerp(pose[b].Position, k)
end
local function wide(loco: any, joint: string, axis: string, far: number): number
    local most = 0
    for _, p in ipairs(loco.hull[joint] or {}) do most = math.max(most, math.abs((p :: any)[axis])) end
    return if most > 0 then most else far
end
local WINGED = "WingA_L"

-- Where the hands of the machine go. mech, foe: the two bodies (HeavyLocomotion), as last drawn.
function C.mech(c: any, want: any?, dt: number, mech: any, foe: any?)
    local w = C.ease(c, want, dt)
    mech.grips.L, mech.grips.R = nil, nil
    if w <= 0 or not foe or not foe.pose.Head or not mech.pose.Torso then return end
    local pose, torso = foe.pose, mech.pose.Torso
    if not want or want.id ~= c.id then -- it lets go: the hands leave from where they were and do not run after the other body
        for k, g in c.last do
            if not (mech.missing and mech.missing["Arm" .. k]) then mech.grips[k] = { at = torso * g.at, w = g.w * w, close = 0.3 } end
        end
        return
    end
    local before = table.clone(c.last)
    table.clear(c.last)
    local size = foe.scale / mech.scale
    local tug = math.sin(math.pi * (1 - c.tug)) * (if c.tug > 0 then 1 else 0)
    local odd = c.pulls % 2 == 1
    local kind = c.kind
    local function put(k: string, at: Vector3, close: number, less: number?)
        if mech.missing and mech.missing["Arm" .. k] then return end
        if kind == "TailWrap" or kind == "Hug" then -- the coil slides under the hand: the hand follows it, it does not hop from one piece to the next
            local was = if before[k] then torso * before[k].at else mech.pose["Hand_" .. k].Position
            at = was:Lerp(at, 1 - math.exp((if kind == "Hug" then -6 else -9) * dt))
        end
        local rest = mech.rest
        local long = (rest["Forearm_" .. k] - rest["UpperArm_" .. k]).Magnitude + (rest["Hand_" .. k] - rest["Forearm_" .. k]).Magnitude + 1.5
        local far = (at - mech.pose["UpperArm_" .. k].Position).Magnitude - long -- what is out of reach is only reached for
        local much = (less or 1) * (if k == c.side and (kind == "BiteArm" or kind == "Throat") then 1 else math.clamp(1 - far / 4, 0.25, 1))
        if before[k] and (kind == "TailWrap" or kind == "Hug") then much = before[k].w + (much - before[k].w) * (1 - math.exp(-9 * dt)) end
        mech.grips[k] = { at = at, w = w * much, close = close }
        c.last[k] = { at = torso:PointToObjectSpace(at), w = much }
    end
    if kind == "Clamp" and not foe.rest[WINGED] then -- each hand has the wrist that lies on that shoulder, and pushes it up and out
        for _, k in ipairs({ "L", "R" }) do
            local far = OTHER[k]
            local s = if k == "L" then -1 else 1
            local heave = if (k == "L") == odd then tug else tug * 0.25
            put(k, between(pose, "Forearm_" .. far, "Hand_" .. far, 0.8) + torso:VectorToWorldSpace(V(s * 1.6 * heave, 1.8 * heave, -0.8 * heave)), 0.95)
        end
    elseif kind == "Clamp" or kind == "BiteArm" then
        local held = if kind == "Clamp" then nil else c.side
        for _, k in ipairs({ "L", "R" }) do
            local s = if k == "L" then -1 else 1
            if k == held then
                local mouth = foe:mouth()
                local from = mech.pose["UpperArm_" .. k].Position
                put(k, mouth + (mouth - from).Unit * 1.4 + torso:VectorToWorldSpace(V(0, 0.8 * tug, 2.2 * tug)), 1.1)
            else -- flat against the snout, from its own side
                put(k, pose.Head * V(-s * 1.7 * size, 1.5 * size, -2.6 * size) + torso:VectorToWorldSpace(V(0, 0, -1.4 * tug)), 0.12)
            end
        end
    elseif kind == "TailWrap" and pose.Tail4 then
        local waist = mech.pose.Waist or torso
        for _, k in ipairs({ "L", "R" }) do -- where the coil passes nearest to that hand, in front of the body
            local s = if k == "L" then -1 else 1
            local hand = waist * V(s * 3.4, 0.4, -3.2)
            local best, at = math.huge, hand
            for i = 1, 4 do
                local a, b = pose["Tail" .. i].Position, if i < 4 then pose["Tail" .. i + 1].Position else pose.Tail4 * (V(0, -0.1, 1) * (foe.rest.Tail4 - foe.rest.Tail3).Magnitude)
                local ab = b - a
                local p = a + ab * math.clamp((hand - a):Dot(ab) / ab:Dot(ab), 0, 1)
                if (p - hand).Magnitude < best then best, at = (p - hand).Magnitude, p end
            end
            put(k, at + V(0, 1.1 * size, 0) + torso:VectorToWorldSpace(V(s * 0.9 * tug, 0, -0.9 * tug)), 0.8, math.clamp((8 - best) / 3, 0, 1) * smooth((c.w - 0.4) / 0.6))
        end
    elseif kind == "Hug" then -- both arms round it, as far down the body as they reach: hips, breast, or only the root of the neck
        for _, k in ipairs({ "L", "R" }) do
            local s, rest = if k == "L" then -1 else 1, mech.rest
            local root = mech.pose["UpperArm_" .. k].Position
            local long = (rest["Forearm_" .. k] - rest["UpperArm_" .. k]).Magnitude + (rest["Hand_" .. k] - rest["Forearm_" .. k]).Magnitude + 0.5
            local at, near = root, math.huge
            for i = 0, 6 do
                local body = if i < 3 then between(pose, "Pelvis", "Torso", i / 3) else between(pose, "Torso", "Head", (i - 3) / 3.2)
                local p = body + pose.Torso:VectorToWorldSpace(V(-s * (if i < 4 then wide(foe, "Torso", "X", 3) * 0.8 else 1.7 * size), -0.7 * size, 0))
                local far = (p - root).Magnitude
                if far < near then at, near = p, far end
                if far <= long then break end
            end
            put(k, at, 1)
        end
    elseif kind == "CatchClaw" then
        local claw = pose["Hand_" .. c.side].Position
        put("L", claw + torso:VectorToWorldSpace(V(-1.1, -0.7, 0.2)), 1)
        put("R", claw + torso:VectorToWorldSpace(V(1.1, 0.9, 0.2)), 1)
    elseif kind == "JawLock" then
        local mouth = foe:mouth()
        put("R", mouth + pose.Head:VectorToWorldSpace(V(-0.8, 2.0, 0.4) * size), 0.9)
        put("L", mouth + pose.Head:VectorToWorldSpace(V(0.8, -1.3, 0.6) * size), 0.9)
    elseif kind == "Throat" then -- the free hand while the cannon works
        put("L", pose.Head * V(0.6 * size, -1.6 * size, -0.4 * size), 1)
        put("R", between(pose, "Head", "Torso", 0.7) - V(0, 1.2 * size, 0), 0.02, 0.9) -- the barrel looks into the breast: what leaves it goes through the whole body
    elseif kind == "ShoulderHold" then
        for _, k in ipairs({ "L", "R" }) do
            local s = if k == "L" then -1 else 1 -- its shoulders lie behind the skull: the hands close round the head and hold the neck down
            put(k, pose.Head * V(-s * 2.3 * size, -0.4 * size, 0.2 * size), 0.8)
        end
    end
end

-- Where the claws, the jaws and the tail of the foe go.
function C.foe(c: any, want: any?, dt: number, mech: any?, foe: any)
    local w = C.ease(c, want, dt, true)
    foe.grips.L, foe.grips.R, foe.bite, foe.coil = nil, nil, nil, nil
    if w <= 0 or not mech or not mech.pose.Torso or not foe.pose.Head then return end
    local pose, torso = mech.pose, mech.pose.Torso
    local tug = math.sin(math.pi * (1 - c.tug)) * (if c.tug > 0 then 1 else 0)
    local odd = c.pulls % 2 == 1
    local kind = c.kind
    if kind == "Clamp" and not foe.rest[WINGED] then
        for _, k in ipairs({ "L", "R" }) do
            local far = OTHER[k]
            local s = if far == "L" then -1 else 1
            local heave = if (far == "L") == odd then tug else tug * 0.25
            foe.grips[k] = { at = pose["Shoulder_" .. far].Position + torso:VectorToWorldSpace(V(s * (0.9 + 2 * heave), 2.6 + 2.2 * heave, -0.4 - heave)), w = w }
        end
    elseif kind == "Clamp" then -- jaws on the shoulder that has no arm any more
        local k = if mech.missing and mech.missing.ArmL then "L" else "R"
        foe.bite = { at = pose["Shoulder_" .. k].Position + V(0, 1.2 + 1.5 * tug, 0), w = w }
    elseif kind == "BiteArm" then
        foe.bite = { at = torso * V((if c.side == "L" then -1 else 1) * (2.4 - tug), 0.4 + 0.8 * tug, -4.7), w = w }
    elseif kind == "TailWrap" and foe.rest.Tail4 then
        local waist = pose.Waist or torso
        local thick = wide(foe, "Tail3", "X", 1.5)
        foe.coil = { at = waist.Position - V(0, 0.6, 0), turn = if c.side == "L" then -1 else 1, clear = wide(mech, "Pelvis", "X", 2.5) * 0.9 + thick * 0.7 + 1.6 * tug, w = w }
    elseif kind == "CatchClaw" then
        foe.grips[c.side] = { at = torso * V(if c.side == "L" then 0.6 else -0.6, 3.4, -5.6) + V(0, 0.5 * math.sin(foe.clock * 9) - foe.rest["Hand_" .. c.side].Y, 0), w = w } -- told for the sole, meant for the wrist
    elseif kind == "JawLock" then
        foe.bite = { at = torso * V(0.8 * math.sin(foe.clock * 5), 1.0, -4.6), w = w }
    end
end
return C
