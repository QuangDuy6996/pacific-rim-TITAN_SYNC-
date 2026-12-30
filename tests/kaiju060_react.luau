-- Every reaction of the foes: nothing under the ground, no joint that jumps, no two alike, every fall has a way up. lune run tests/kaiju060_react [model ...]
local Lib, rb, process = require("../tools/mech_run050"), require("@lune/roblox"), require("@lune/process")
local React = Lib.load("KaijuReact")
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local models = if #process.args > 0 then process.args else { "Leatherback", "Otachi" }
local fails, count, show = 0, 0, process.env.SHOW
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local BODY = { "Pelvis", "Waist", "Torso", "Head", "Shoulder_L", "Shoulder_R", "UpperArm_L", "UpperArm_R", "Forearm_L", "Forearm_R", "Hand_L", "Hand_R", "Thigh_L", "Thigh_R", "Shin_L", "Shin_R" }
local FROM = { KRiseSide = "KFallSide" }
local HOME = { x = 0, z = 0, yaw = 0 }
for _, name in models do
    local spec, shapes = Lib.spec(name), {}
    for _, move in React.names do
        if move == "KTailJerk" and not spec.joints.Tail1 then continue end
        local L = Loco.new(spec, Styles[name], Lib.scale, 0, 0, 0)
        local m, before = React.moves[move], FROM[move]
        local t, low, lowAt, fast, fastAt, bad, last = 0, 0, "", 0, "", false, nil
        local seq = {}
        if before then table.insert(seq, React.moves[before]) end
        table.insert(seq, m)
        for _ = 1, 24 do L:step(1 / 60, HOME) end
        local shape = {}
        for k, one in seq do
            L:play(one)
            for i = 1, math.ceil(one.long * 60) do
                t += 1 / 60
                local pose = L:step(1 / 60, HOME)
                for j, cf in pose do
                    local p = cf.Position
                    if p.X ~= p.X or p.Magnitude > 200 then bad = true end
                    if last and last[j] then
                        local v = (p - last[j]).Magnitude * 60
                        if v > fast then fast, fastAt = v, `{j} at {math.round(i / 6) / 10}` end
                    end
                end
                last = {}
                for j, cf in pose do last[j] = cf.Position end
                for _, j in BODY do
                    local y = L:lowest(pose, { j })
                    if y < low then low, lowAt = y, `{j} at {math.round(i / 6) / 10} of {one.name}` end
                end
                if k == #seq and i % 6 == 0 then
                    for _, j in { "Head", "Pelvis", "Hand_L", "Hand_R", "Foot_L", "Foot_R" } do table.insert(shape, (pose[j] * (if j == "Head" then rb.CFrame.new(0, 0, -7) else rb.CFrame.new())).Position) end
                end
            end
        end
        shapes[move] = shape
        local final = L:step(1 / 60, HOME)
        if show then print(string.format("%-10s %-20s low %6.2f %-34s fast %6.1f %-22s head %5.1f", name, move, low, lowAt, fast, fastAt, final.Head.Y)) end
        check(not bad, `{name} {move}: a number out of range`)
        check(low > (if m.lay and string.find(lowAt, "[Aa]rm_") then -5.9 elseif m.lay then -2.8 else -1.4), -- flesh gives where it lies, and the spikes of the lower forearm go into the ground
             `{name} {move}: {math.round(low * 100) / 100} under the ground, {lowAt}`)
        check(fast < 260, `{name} {move}: a joint at {math.round(fast)}, {fastAt}`)
        local rest = Loco.new(spec, Styles[name], Lib.scale, 0, 0, 0):step(1 / 60, HOME).Head.Y
        if m.group == "Fall" then check(final.Head.Y < 9, `{name} {move}: lies down, head at {final.Head.Y}`) end
        if m.group == "GetUp" then
            for _ = 1, 40 do final = L:step(1 / 60, HOME) end
            check(final.Head.Y > rest * 0.9, `{name} {move}: stands, head at {final.Head.Y} of {rest}`)
        end
    end
    -- no two alike: the middle difference of six points over the whole motion
    for i, a in React.names do
        for k = i + 1, #React.names do
            local b = React.names[k]
            local x, y, sum = shapes[a], shapes[b], 0
            if not x or not y then continue end
            local n = math.min(#x, #y)
            for q = 1, n do sum += (x[q] - y[q]).Magnitude end
            check(sum / n > 0.35, `{name}: {a} and {b} look the same ({math.round(sum / n * 100) / 100})`)
        end
    end
end
do -- how much further back a long snout is drawn: only when it faces the machine, only as far as it needs, never past it
    local A = Lib.load("AnimMath")
    for deg = 0, 345, 15 do
        local a = math.rad(deg)
        local fx, fz = math.sin(a), -math.cos(a) -- it looks this way, the machine stands there
        for _, far in { 16, 20, 24, 27, 40 } do
            local x, z = A.standOff(5, -3, a, 5 + fx * far, -3 + fz * far, 27)
            local gap = math.sqrt((5 + x - 5 - fx * far) ^ 2 + (z - fz * far) ^ 2)
            check(math.abs(gap - math.max(27, far)) < 0.001, `stand off at {far}: {gap}`)
            local bx, bz = A.standOff(5, -3, a + math.pi, 5 + fx * far, -3 + fz * far, 27)
            check(math.abs(bx) + math.abs(bz) < 0.001, "its back makes no room")
        end
    end
end
do -- thrown over a head, belly to the sky: the body turns about its chest and stays over the place it was thrown from
    local Throw = Lib.load("ThrowMoves")
    for _, name in models do
        local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
        for _ = 1, 24 do L:step(1 / 60, HOME) end
        local away = 0
        L:play(Throw.moves.KHurlOver)
        for _ = 1, 48 do
            local p = L:step(1 / 60, HOME).Torso.Position
            away = math.max(away, math.sqrt(p.X ^ 2 + p.Z ^ 2))
        end
        check(away < 7, `{name}: over the head the chest swings {math.round(away * 10) / 10} studs off its place`)
    end
end
print(`kaiju060 react {table.concat(models, " ")}: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
