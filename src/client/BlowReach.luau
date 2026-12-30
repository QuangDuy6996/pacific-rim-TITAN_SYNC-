--!strict
-- A blow meets the body it was meant for. The server lets a punch land from 38 studs; an arm is 11 long. So the machine steps in while it winds up,
-- and the fist, the blade or the sole goes to the nearest place of the other body as it is drawn. Only the picture moves: the server's places stay. No engine types but Vector3.
local R = {}
local V, A = Vector3.new, CFrame.Angles
local ARM = { "Torso", "Head", "Waist", "Shoulder_L", "Shoulder_R", "Pelvis" }
local LEG = { "Pelvis", "Waist", "Torso", "Thigh_L", "Thigh_R", "Head" }

local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
-- What strikes, in the pose the body has now.
function R.edge(loco: any, move: any, side: string): Vector3
    local t, pose = "_" .. side, loco.pose
    if move.limb == "Knee" then return pose["Shin" .. t].Position end
    if move.limb == "Foot" then
        for _, q in ipairs(loco.limbs) do
            if (q.side < 0) == (side == "L") then return pose[q.foot] * (V(0, 0, q.ball.Z) - q.ankle) end
        end
    end
    if move.body then return pose["Shoulder" .. t].Position end
    if move.limb == "Elbow" then return pose["Forearm" .. t].Position end
    return pose["Hand" .. t] * V(0, if move.blade and loco.rest["Blade" .. t] then -5 else -1.2, 0)
end
-- Where it is at the contact and the joint it hangs from, seen from the middle of the body, had the body been alone: played once for each move and kept.
function R.tip(loco: any, move: any, side: string): (Vector3, Vector3)
    loco.tips = loco.tips or {}
    local at = loco.tips[move.name]
    if not at then
        local one = loco.new(loco.spec, loco.style, loco.scale, 0, 0, 0)
        one:step(1 / 60, { x = 0, z = 0, yaw = 0 })
        one:play(move, nil, "R", nil, math.max(0, move.contact - 0.5))
        for _ = 1, 30 do one:step(1 / 60, { x = 0, z = 0, yaw = 0 }) end
        local tip = R.edge(one, move, "R")
        local root = tip -- the whole body strikes: nothing swings
        if move.limb == "Foot" or move.limb == "Knee" then root = one.pose.Thigh_R.Position elseif not move.body then root = one.pose.UpperArm_R.Position end
        at = { tip, root }
        loco.tips[move.name] = at
    end
    local m = V(if side == "L" then -1 else 1, 1, 1)
    return at[1] * m, at[2] * m
end
-- The place of a cloud's hull nearest to p, in the space of the cloud (Frank and Wolfe: walk to the corner that lies most that way).
function R.nearest(list: { Vector3 }, p: Vector3): Vector3
    local x = V(0, 0, 0)
    for _, q in ipairs(list) do x += q / #list end
    for _ = 1, 16 do
        local way = p - x
        local far, best = -math.huge, x
        for _, q in ipairs(list) do
            local d = way:Dot(q)
            if d > far then far, best = d, q end
        end
        local go = best - x
        local long = go:Dot(go)
        if long < 1e-6 then break end
        local k = math.clamp(way:Dot(go) / long, 0, 1)
        if k < 1e-3 then break end
        x += go * k
    end
    return x
end
function R.new(): any
    return { act = nil, off = V(0, 0, 0), from = V(0, 0, 0), back = 0, going = false }
end
-- A blow has begun: loco.action is the new move, foe the other body (HeavyLocomotion) or nil. short: a hurt leg does not leap.
function R.aim(r: any, loco: any, foe: any?, short: boolean?)
    local a = loco.action
    r.act = nil
    if not a or not a.move.contact or not foe or not foe.pose.Torso then return end
    r.tip, r.root = R.tip(loco, a.move, a.side)
    r.long = (r.tip - r.root).Magnitude
    if not a.move.limb and not a.move.body then r.long = math.max(r.long, 0.75 * loco.leg) end -- a bent arm opens as far as it must
    r.near = if a.move.limb or a.move.body then 0.5 else 2.5 -- rather a little close: an elbow can bend, an arm cannot grow
    r.down = a.move.ground == true
    local p = CFrame.new(loco.at) * A(0, loco.yaw, 0) * r.tip + V(0, if r.down then 8 else 0, 0) -- what lies is met from above
    local joints = if a.move.limb == "Foot" or a.move.limb == "Knee" then LEG else ARM
    if r.down then -- and any part of it will do
        joints = {}
        for j in foe.hull do table.insert(joints, j) end
    end
    local look = A(0, loco.yaw, 0).LookVector
    local best = math.huge
    for _ = 1, 3 do -- what is nearest once it has stepped in, not from where it stands
        best = math.huge
        for _, j in ipairs(joints) do
            local list, cf = foe.hull[j], foe.pose[j]
            if list and #list > 0 and cf then
                local q = R.nearest(list, cf:PointToObjectSpace(p))
                local far = (cf * q - p).Magnitude
                if far < best then best, r.joint, r.at = far, j, q end
            end
        end
        if best == math.huge then return end
        p += look * math.clamp((foe.pose[r.joint] * r.at - p):Dot(look), 0, 20)
    end
    -- step and arm together reach 28 studs from where it stood: the server counts a blow from 38, and the other body is some 10 deep
    r.act, r.from, r.most, r.going = a, r.off, if short then 4 else math.clamp(28 + r.tip.Z, 10, 20), true
    -- Nobody within reach: one step into the blow. A leap of 20 studs at the empty air is the jump of something light.
    local gap = foe.pose[r.joint] * r.at - loco.at
    r.void = math.sqrt(gap.X * gap.X + gap.Z * gap.Z) + r.root.Z > r.most + r.long + 6
    if r.void then r.most = math.min(r.most, 5) end
end
-- Returns how far the body is drawn from its place, and leaves the target in loco.target. x, z, yaw: where the server has it.
function R.step(r: any, dt: number, loco: any, foe: any?, x: number, z: number, yaw: number): (number, number)
    local a = r.act
    if a and (loco.action ~= a or not foe or not foe.pose[r.joint]) then a, r.act = nil, nil end
    local late = if a then a.t - a.move.contact else 1
    local goal = if a then foe.pose[r.joint] * r.at else nil
    loco.target = if late < 0.45 and not (a and r.void) then goal else nil
    if goal and late < 0.2 then
        local turn = A(0, yaw, 0)
        local d = turn:VectorToObjectSpace(goal - V(x, 0, z)) - r.root
        local need = -d.Z + r.near - math.sqrt(math.max(r.long * r.long - d.X * d.X - d.Y * d.Y, 0.12 * r.long * r.long)) -- what goes up or aside does not go forward
        local aside = if r.down then math.clamp(d.X, -7, 7) else 0 -- a body that lies may lie beside the line
        r.off = r.from:Lerp(turn:VectorToWorldSpace(V(aside, 0, -math.clamp(need, 0, r.most))), smooth(a.t / a.move.contact / 0.86)) -- there a moment before the arm: the hips follow the feet late
        return r.off.X, r.off.Z
    end
    if r.going then r.going, r.from, r.back = false, r.off, 0 end -- and it walks back to where it stands
    r.back += dt
    r.off = r.from * (1 - smooth(r.back / (0.45 + r.from.Magnitude / 16)))
    return r.off.X, r.off.Z
end
return R
