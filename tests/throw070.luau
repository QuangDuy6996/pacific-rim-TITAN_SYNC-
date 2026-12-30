-- From the hold to the ground, both ways, on the skeletons of the game: the arms lie round the body until it is let go, it goes up, flies and lands when the server says so,
-- no joint jumps, nothing goes under the ground. lune run tests/throw070 <machine>; SHOW=1 prints the numbers
local Lib, rb, process = require("../tools/mech_run050"), require("@lune/roblox"), require("@lune/process")
local V, A = rb.Vector3.new, rb.CFrame.Angles
local C = require("../src/shared/Config")
local T = C.tune.body
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Pairs, Throw, Clinch, React = Lib.load("ClinchMoves"), Lib.load("ThrowMoves"), Lib.load("Clinch"), Lib.load("ReactMoves")
local M = table.clone(Pairs.moves)
for _, more in { Throw.moves, React.moves } do for k, m in more do M[k] = m end end
local name, show = process.args[1] or "Gipsy", process.env.SHOW
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local BODY = { "Pelvis", "Waist", "Torso", "Head", "Shoulder_L", "Shoulder_R", "UpperArm_L", "UpperArm_R", "Forearm_L", "Forearm_R", "Hand_L", "Hand_R", "Thigh_L", "Thigh_R", "Shin_L", "Shin_R" }
local function watch(L)
    local w = { fast = 0, fastAt = "", low = 0, lowAt = "", top = 0 }
    function w.see(pose, t)
        for j, cf in pose do
            local p = cf.Position
            check(p.X == p.X and p.Magnitude < 300, `a number out of range at {j}`)
            if w.last and w.last[j] then
                local v = (p - w.last[j]).Magnitude * 60
                if v > w.fast and not string.find(j, "Tail") and not string.find(j, "Wing") then w.fast, w.fastAt = v, `{j} at {math.floor(t * 100) / 100}` end
            end
        end
        w.last = {}
        for j, cf in pose do w.last[j] = cf.Position end
        for _, j in BODY do
            if not pose[j] then continue end
            local y = L:lowest(pose, { j })
            if y < w.low then w.low, w.lowAt = y, `{j} at {math.floor(t * 100) / 100}` end
        end
        return L:lowest(pose)
    end
    return w
end
local FOES = { { "Leatherback", 1 }, { "Otachi", 1 }, { "Otachi", 1.38 } }
local GAP = { 16, 28, 35 }
local spec = Lib.spec(name)
-- ---- the machine throws ---------------------------------------------------------------------------------------------------------------------------------------
for word, way in { Throw = V(1, 0, 0), Over = V(0, 0, -1), Ram = V(0, 0, 1), Shove = V(0, 0, 1), Topple = V(0, 0, 0) } do
    for i, f in FOES do
        local gap = GAP[i]
        local mech = Loco.new(spec, Styles[name], Lib.scale, 0, -gap, math.pi) -- looks along +z, the foe looks back at it
        local foe = Loco.new(Lib.spec(f[1]), Styles[f[1]], Lib.scale * f[2], 0, 0, 0)
        local label = `{name} {word} {f[1]} {i}`
        local a, b = Clinch.new(), Clinch.new()
        local wm, wf = watch(mech), watch(foe)
        for _ = 1, 30 do mech:step(1 / 60, { x = 0, z = -gap, yaw = math.pi, wary = 1 }) foe:step(1 / 60, { x = 0, z = 0, yaw = 0 }) end
        local how = if i == 1 then "CatchClaw" else "JawLock"
        mech:play(M[how])
        foe:play(M.KHeld)
        local air = T.throwAir * (if word == "Over" then 1.45 else 1)
        local flying = word == "Throw" or word == "Over"
        local fx, fz, mz, worst, lift, height, landed, aloft = 0, 0, -gap, 0, 0, 0, nil, 0
        local from, thrown = 0.6, false -- the key
        for n = 1, 240 do
            local t = n / 60
            local after = t - from - T.throwWind
            if n == 36 then
                local move = M[Throw.robot[word]]
                mech:play(move, T.throwWind, "R")
            end
            local act = mech.action
            local holding = t < from or (act and act.move.letgo and act.t < act.move.letgo)
            Clinch.mech(a, if holding then { kind = if t < from then how else "Hug", side = "R", id = "1", pulls = 0 } else nil, 1 / 60, mech, foe)
            Clinch.foe(b, if t < from then { kind = how, side = "R", id = "1", pulls = 0 } else nil, 1 / 60, mech, foe) -- the claw it has caught lies on its breast
            local k = if flying and after < 0 then math.clamp((after + 0.45) / 0.45, 0, 1) else 0
            if k > 0 then
                if foe.action.move.name == "KHeld" then foe:play(M.KLifted) end
                aloft = 0.5 + 5 * k * k
            else aloft = math.max(0, aloft - 22 / 60) end
            if after >= -1e-6 and not thrown then
                thrown = true
                foe:stop()
                if flying then
                    local fall, side = Throw.foe(way.X, -way.Z)
                    check(fall == (if word == "Over" then "KHurlOver" else "KHurlSide"), `{label}: {fall}`)
                    foe:play(M[fall], nil, side, M[fall].lands / air)
                elseif word ~= "Topple" then foe:play(M.KDriven) end
            end
            local speed = if flying then 27 / air elseif word == "Ram" then 40 elseif word == "Shove" then 26 else 0
            if after >= 0 and after < (if flying then air else 0.6) then
                fx += way.X * speed / 60
                fz += way.Z * speed / 60
                if word == "Ram" then mz += speed / 60 end
            end
            local pose = mech:step(1 / 60, { x = 0, z = mz, yaw = math.pi, wary = 1, high = Throw.push(mech.action) })
            local other = foe:step(1 / 60, { x = fx, z = fz, yaw = 0, high = if aloft > 0 then aloft else nil })
            if t < from - 0.05 then continue end -- the catch itself: mech060_clinch
            wm.see(pose, t)
            local low = wf.see(other, t)
            if k > 0.8 then lift = math.max(lift, low) end
            if flying and after > 0 then
                height = math.max(height, low)
                if not landed and after > 0.2 and low < 0.6 then landed = after end
            end
            if t > from + 0.35 and after < -0.05 then
                for side, g in mech.grips do
                    if g.w > 0.9 then worst = math.max(worst, (pose[`Hand_{side}`].Position:Lerp(pose[`Index1_{side}`] and pose[`Index1_{side}`].Position or pose[`Hand_{side}`].Position, 0.7) - g.at).Magnitude) end
                end
            end
        end
        if show then print(string.format("%-26s hands %4.1f lift %4.1f high %4.1f lands %s of %.2f mech %4.0f %-18s low %5.2f %-14s foe %4.0f %-18s low %5.2f %s", label, worst, lift, height, tostring(landed and math.floor(landed * 100) / 100), air, wm.fast, wm.fastAt, wm.low, wm.lowAt, wf.fast, wf.fastAt, wf.low, wf.lowAt)) end
        check(worst < 3.2, `{label}: a hand is {worst} from the body it carries`)
        if flying then
            check(lift > 2, `{label}: it stays on the ground: {lift}`)
            check(height > 4 and landed and math.abs(landed - air) < 0.14, `{label}: {height} high, down after {landed}, the server says {air}`)
        end
        check(wm.fast < 380 and wf.fast < 480 + 700 * (f[2] - 1), `{label}: a joint at {math.floor(wm.fast)} {wm.fastAt}, {math.floor(wf.fast)} {wf.fastAt}`)
        check(wm.low > -1.6 and wf.low > -7.2 * f[2], -- a forearm under the body sinks in as far as in the plain falls of KaijuReact
            `{label}: under the ground {wm.low} {wm.lowAt}, {wf.low} {wf.lowAt}`)
    end
end
-- ---- the machine is thrown ------------------------------------------------------------------------------------------------------------------------------------
for _, row in { { 1, 0 }, { -1, 0.2 }, { 0, 1 }, { 0.2, -1 } } do
    local fall, side, lands = Throw.mech(row[1], row[2])
    local mech = Loco.new(spec, Styles[name], Lib.scale, 0, 0, 0)
    local w = watch(mech)
    for _ = 1, 30 do mech:step(1 / 60, { x = 0, z = 0, yaw = 0, wary = 1 }) end
    mech:play(M[fall], nil, side, lands / T.throwAir)
    local x, z, landed, height = 0, 0, nil, 0
    for n = 1, 150 do
        local t = n / 60
        if t < T.throwAir then x += row[1] * 50 / 60 z -= row[2] * 50 / 60 end
        local low = w.see(mech:step(1 / 60, { x = x, z = z, yaw = 0 }), t)
        height = math.max(height, low)
        if not landed and t > 0.25 and low < 1.2 then landed = t end
    end
    local label = `{name} thrown {fall} {side}`
    if show then print(string.format("%-34s high %4.1f lands %s fast %4.0f %s low %5.2f %s", label, height, tostring(landed), w.fast, w.fastAt, w.low, w.lowAt)) end
    local front = fall == "ChestFirstFall"
    check(mech:lowest(mech.pose) < 2.5 and (front or landed and math.abs(landed - T.throwAir) < 0.16), `{label}: down after {landed}, lies at {mech:lowest(mech.pose)}`)
    check(w.fast < (if front then 420 else 330) and w.low > -1.6, `{label}: {w.fast} {w.fastAt}, {w.low} {w.lowAt}`)
end
print(`{if fails == 0 then "PASS" else "FAIL"} throw070 {name} {count - fails}/{count}`)
if fails > 0 then process.exit(1) end
