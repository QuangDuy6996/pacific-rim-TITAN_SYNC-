-- Two bodies that hold each other: hands, jaws and coil lie where they should on every pair, nothing jumps, nothing goes into the ground; ten finishers, no two alike.
-- lune run tests/mech060_clinch <machine>; SHOW=1 prints the distances
local Lib, rb, process = require("../tools/mech_run050"), require("@lune/roblox"), require("@lune/process")
local V = rb.Vector3.new
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Moves, Clinch = Lib.load("ClinchMoves"), Lib.load("Clinch")
local Kaiju = Lib.load("KaijuReact")
local M = Moves.moves
local name, show = process.args[1] or "Gipsy", process.env.SHOW
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local BODY = { "Pelvis", "Waist", "Torso", "Head", "Shoulder_L", "Shoulder_R", "UpperArm_L", "UpperArm_R", "Forearm_L", "Forearm_R", "Hand_L", "Hand_R", "Thigh_L", "Thigh_R", "Shin_L", "Shin_R" }
local GAP = { Clamp = { 16, 24, 32 }, BiteArm = { 16, 28, 35 }, TailWrap = { 16, 18, 24 } }
local FOES = { { "Leatherback", 1 }, { "Otachi", 1 }, { "Otachi", 1.38 } }
local THEIRS = { Clamp = { "KClamp", "KClampThrow" }, BiteArm = { "KBiteHold", "KBiteThrow" }, TailWrap = { "KTailHold", "KTailThrow" }, CatchClaw = { "KHeld" }, JawLock = { "KHeld" }, ShoulderHold = { "KHeld" } }
local MINE = { Clamp = "HeldClamp", BiteArm = "HeldArm", TailWrap = "HeldTail", CatchClaw = "CatchClaw", JawLock = "JawLock" }
local TWIST = tonumber(process.env.TWIST) or 1.9 -- how far a foe turns its back for the tail: as in MechActor

local function watch(L, label) -- speed of the joints and depth under the ground
    local w = { last = nil, fast = 0, fastAt = "", low = 0, lowAt = "" }
    function w.see(pose, t)
        for j, cf in pose do
            local p = cf.Position
            check(p.X == p.X and p.Magnitude < 300, `{label}: a number out of range at {j}`)
            if w.last and w.last[j] then
                local v = (p - w.last[j]).Magnitude * 60
                if v > w.fast then w.fast, w.fastAt = v, `{j} at {math.floor(t * 100) / 100}` end
            end
        end
        w.last = {}
        for j, cf in pose do w.last[j] = cf.Position end
        for _, j in BODY do
            local y = L:lowest(pose, { j })
            if y < w.low then w.low, w.lowAt = y, `{j} at {math.floor(t * 100) / 100}` end
        end
    end
    return w
end
local spec = Lib.spec(name)
local rows = { { "Clamp", 1, "" }, { "BiteArm", 2, "L" }, { "BiteArm", 2, "R" }, { "BiteArm", 3, "L" }, { "TailWrap", 2, "R" }, { "TailWrap", 3, "L" }, { "Clamp", 2, "" }, { "CatchClaw", 1, "R" }, { "JawLock", 2, "" }, { "JawLock", 3, "" }, { "ShoulderHold", 1, "" } }
for _, row in rows do
    local kind, i, side = row[1], row[2], row[3]
    local f = FOES[i]
    local gap = if GAP[kind] then GAP[kind][i] else ({ 16, 28, 36 })[i]
    local mech = Loco.new(spec, Styles[name], Lib.scale, 0, -gap, math.pi)
    local foe = Loco.new(Lib.spec(f[1]), Styles[f[1]], Lib.scale * f[2], 0, 0, 0)
    if kind == "Clamp" and i > 1 then mech.missing = { ArmL = true } end
    local label = `{name} {kind} {f[1]} {i}{side}`
    local a, b = Clinch.new(), Clinch.new()
    local wm, wf = watch(mech, label .. " mech"), watch(foe, label .. " foe")
    local worst, reach, tail, twist, spin = 0, 0, 99, 0, 0
    local pose, other
    for n = 1, 30 do
        pose, other = mech:step(1 / 60, { x = 0, z = -gap, yaw = math.pi, wary = 1 }), foe:step(1 / 60, { x = 0, z = 0, yaw = 0 })
    end
    if MINE[kind] then mech:play(M[MINE[kind]], nil, if side == "" then "R" else side) end
    foe:play(M[THEIRS[kind][1]], nil, if side == "" then "R" else side)
    local ended = false
    for n = 1, 200 do
        local t = n / 60
        local on = t < 1.9
        local want = if on then { kind = kind, side = if side == "" then "R" else side, id = "1", pulls = if t > 1.5 then 2 elseif t > 1.1 then 1 else 0 } else nil
        if THEIRS[kind][2] and t > 1.4 and not ended then
            ended = true
            foe:play(M[THEIRS[kind][2]], 1.9 - t, if side == "" then "R" else side)
        end
        if t > 1.9 and mech.action and mech.action.move.held then mech:play(M.BreakFree) end
        if t > 1.9 and foe.action and foe.action.move.held then foe:play(M.KTornOff) end
        Clinch.mech(a, want, 1 / 60, mech, foe)
        Clinch.foe(b, want, 1 / 60, mech, foe)
        local turnTo = if kind == "TailWrap" and on then (if side == "L" then 1 else -1) * TWIST else 0
        spin += math.clamp(math.clamp((turnTo - twist) * 7, -4, 4) - spin, -14 / 60, 14 / 60)
        twist += spin / 60
        pose, other = mech:step(1 / 60, { x = 0, z = -gap, yaw = math.pi, wary = 1 }), foe:step(1 / 60, { x = 0, z = 0, yaw = twist })
        wm.see(pose, t)
        wf.see(other, t)
        if t > 0.5 and t < 1.05 then -- everything holds and nobody pulls: how far is each hand from what it holds
            for k, g in mech.grips do
                if g.w > 0.9 or kind == "BiteArm" and k == side then
                    local palm = pose[`Hand_{k}`].Position:Lerp(pose[`Index1_{k}`] and pose[`Index1_{k}`].Position or pose[`Hand_{k}`].Position, 0.7)
                    worst = math.max(worst, (palm - g.at).Magnitude)
                end
            end
            for k, g in foe.grips do reach = math.max(reach, (other[`Hand_{k}`].Position - g.at).Magnitude) end
            if foe.bite then reach = math.max(reach, (foe:mouth() - foe.bite.at).Magnitude) end
            if foe.coil then
                local waist = pose.Waist.Position
                for q = 3, 4 do
                    local p, e = other["Tail" .. q].Position, if q < 4 then other.Tail4.Position else other.Tail4 * (V(0, -0.1, 1) * (foe.rest.Tail4 - foe.rest.Tail3).Magnitude)
                    for u = 0, 1, 0.1 do
                        local x = p:Lerp(e, u)
                        local far = math.sqrt((x.X - waist.X) ^ 2 + (x.Z - waist.Z) ^ 2)
                        tail = math.min(tail, far)
                        if q == 4 and u == 1 then reach = math.max(reach, far) end
                    end
                end
            end
        end
    end
    if show then print(string.format("%-34s hands %4.1f  other %4.1f  coil %4.1f  mech %5.0f %-20s low %5.2f %-18s foe %5.0f %-20s low %5.2f %s", label, worst, reach, tail, wm.fast, wm.fastAt, wm.low, wm.lowAt, wf.fast, wf.fastAt, wf.low, wf.lowAt)) end
    check(worst < 3, `{label}: a hand is {math.floor(worst * 10) / 10} from what it holds`)
    if kind == "TailWrap" then
        check(tail > 2.4 and tail < 7.5 * f[2] and reach < 11 * f[2], `{label}: the coil passes at {tail}, its tip at {reach}`)
    elseif kind ~= "ShoulderHold" then
        check(reach < (if i == 1 then 9 else 4.5), `{label}: the claw or the jaws are {math.floor(reach * 10) / 10} away`)
    end
    -- the end of a tail forty studs long, let go at full speed, is the one thing allowed to be quicker
    check(wm.fast < 300 and wf.fast < (if kind == "TailWrap" then 420 else 330), `{label}: a joint at {math.floor(wm.fast)} {wm.fastAt}, {math.floor(wf.fast)} {wf.fastAt}`)
    check(wm.low > -1.4 and wf.low > -2.8, `{label}: under the ground {wm.low} {wm.lowAt}, {wf.low} {wf.lowAt}`)
end
-- the cannon at the throat: while the beam burns the forearm points into the breast
for i, f in FOES do
    local gap = ({ 16, 28, 36 })[i] - 2
    local mech, foe = Loco.new(spec, Styles[name], Lib.scale, 0, -gap, math.pi), Loco.new(Lib.spec(f[1]), Styles[f[1]], Lib.scale * f[2], 0, 0, 0)
    local a, label, worst = Clinch.new(), `{name} Throat {f[1]} {i}`, 0
    local w = watch(mech, label)
    for n = 1, 24 do mech:step(1 / 60, { x = 0, z = -gap, yaw = math.pi }) foe:step(1 / 60, { x = 0, z = 0, yaw = 0 }) end
    mech:play(M.PlasmaFinisher, 0.45)
    foe:play(M.KHeld)
    for n = 1, 200 do
        local act = mech.action
        local t = if act then act.t else 9
        local want = if t > 0.38 and t < 2.1 then { id = "f", kind = "Throat", side = "R" } else nil
        Clinch.mech(a, want, 1 / 60, mech, foe)
        local pose, other = mech:step(1 / 60, { x = 0, z = -gap, yaw = math.pi }), foe:step(1 / 60, { x = 0, z = 0, yaw = 0 })
        w.see(pose, t)
        if t > 0.75 and t < 2 then
            local from = pose.Forearm_R.Position
            local way = (pose.Hand_R.Position - from).Unit
            local to = other.Head.Position:Lerp(other.Torso.Position, 0.7) - from
            worst = math.max(worst, math.deg(math.acos(math.clamp(way:Dot(to.Unit), -1, 1))))
        end
    end
    if show then print(string.format("%-34s off the breast by %4.1f degrees, mech %5.0f %s low %5.2f", label, worst, w.fast, w.fastAt, w.low)) end
    check(worst < 24, `{label}: the cannon points {math.floor(worst)} degrees past it`)
    check(w.fast < 330 and w.low > -1.4, `{label}: a joint at {math.floor(w.fast)} {w.fastAt}, {w.low} under the ground`)
end
-- every move of the machine alone, and the finishers against each other
local shapes = {}
for key, m in M do
    if string.sub(key, 1, 1) == "K" then continue end
    local L = Loco.new(spec, Styles[name], Lib.scale, 0, 0, 0)
    for _ = 1, 24 do L:step(1 / 60, { x = 0, z = 0, yaw = 0 }) end
    L:play(m, if m.contact then 0.45 else nil)
    local w, shape = watch(L, `{name} {key}`), {}
    for n = 1, math.ceil(m.long * 60) + 20 do
        local pose = L:step(1 / 60, { x = 0, z = 0, yaw = 0 })
        w.see(pose, n / 60)
        if n % 6 == 0 then for _, j in { "Head", "Pelvis", "Hand_L", "Hand_R" } do table.insert(shape, pose[j].Position) end end
    end
    if show then print(string.format("%-10s %-16s fast %5.0f %-22s low %5.2f %s", name, key, w.fast, w.fastAt, w.low, w.lowAt)) end
    check(w.fast < 330, `{name} {key}: a joint at {math.floor(w.fast)}, {w.fastAt}`)
    check(w.low > -1.4, `{name} {key}: {w.low} under the ground, {w.lowAt}`)
    shapes[key] = shape
end
local names = {}
for key in shapes do table.insert(names, key) end
table.sort(names)
for i, a in names do
    for k = i + 1, #names do
        local x, y, sum = shapes[a], shapes[names[k]], 0
        local n = math.min(#x, #y)
        for q = 1, n do sum += (x[q] - y[q]).Magnitude end
        check(sum / n > 0.35, `{name}: {a} and {names[k]} look the same ({sum / n})`)
    end
end
if name == "Gipsy" then -- the late death of the foes, once
    for _, who in { "Leatherback", "Otachi" } do
        local L = Loco.new(Lib.spec(who), Styles[who], Lib.scale, 0, 0, 0)
        local held = Moves.late(Kaiju.moves.KDieSide)
        for _ = 1, 24 do L:step(1 / 60, { x = 0, z = 0, yaw = 0 }) end
        L:play(held)
        local w, up, pose = watch(L, who .. " KDieHeld"), 0, nil
        for n = 1, math.ceil(held.long * 60) do
            pose = L:step(1 / 60, { x = 0, z = 0, yaw = 0 })
            w.see(pose, n / 60)
            if n == 66 then up = pose.Head.Y end
        end
        check(up > 12 and pose.Head.Y < 9, `{who}: held up at {up}, lies at {pose.Head.Y}`)
        check(w.fast < 260 and w.low > -5.9, `{who} KDieHeld: {w.fast} {w.fastAt}, {w.low} {w.lowAt}`)
    end
end
print(`mech060 clinch {name}: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
