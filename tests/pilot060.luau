-- The pilot in the head: every move, both sides, with everything a fight can put on top. Limbs keep their length, feet stay on the pedals, hands never go through the body, nothing jumps.
-- lune run tests/pilot060; SHOW=1 prints the numbers of each move
local Lib, rb, process = require("../tools/mech_run050"), require("@lune/roblox"), require("@lune/process")
local V = rb.Vector3.new
local P = Lib.load("PilotMoves", { HeavyLocomotion = Lib.load("HeavyLocomotion") })
local fails, count = 0, 0
local function check(ok, what) -- what: words, or a function that makes them (only called when something is wrong)
    count += 1
    if not ok then
        fails += 1
        if fails < 40 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local LONG = {}
for j, up in P.parent do LONG[j] = (P.rest[j] - P.rest[up]).Magnitude end
local function good(pose, label)
    for j, cf in pose do
        local p = cf.Position
        check(p.X == p.X and math.abs(p.X) < 1.2 and p.Y > -0.02 and p.Y < 2.1 and math.abs(p.Z) < 1.1, function() return `{label}: {j} at {p}` end)
        local up = P.parent[j]
        if up then check(math.abs((p - pose[up].Position).Magnitude - LONG[j]) < 0.004, function() return `{label}: {up}-{j} is {(p - pose[up].Position).Magnitude}, not {LONG[j]}` end) end
        check(math.abs(cf.XVector:Dot(cf.YVector)) < 1e-3 and math.abs(cf.XVector.Magnitude - 1) < 1e-3, function() return `{label}: {j} is bent out of shape` end)
    end
end
local function through(pose, label) -- a hand or a forearm inside the trunk
    for _, n in { "L", "R" } do
        for _, u in { 0.55, 1 } do
            local p = pose.Chest:PointToObjectSpace(pose["Fore" .. n].Position:Lerp(pose["Hand" .. n].Position, u))
            local inside = math.max(math.abs(p.X) / 0.17, math.abs(p.Z) / 0.135)
            check(p.Y > 0.26 or p.Y < -0.34 or inside > 0.98, function() return `{label}: the {n} arm goes through the body at {p}` end)
        end
    end
    local gap = (pose.HandL.Position - pose.HandR.Position).Magnitude
    check(gap > 0.075, function() return `{label}: one hand inside the other, {gap}` end)
end
local names = {}
for name in P.moves do table.insert(names, name) end
table.sort(names)
for _, name in names do
    for _, side in { "R", "L" } do
        for _, left in { 0.18, 0.45, 0.9 } do
            local w = P.new()
            local label, last, fast, at, foot = `{name} {side} {left}`, nil, 0, "", 0
            for _ = 1, 40 do w:step(1 / 60, { awake = 1 }) end
            w:play(name, side, if name == "Enter" then nil else left)
            local reach, when = 0, 0
            for n = 1, 260 do
                local pose = w:step(1 / 60, { awake = 1 })
                good(pose, label)
                local f = w.face
                check(f.lid >= 0 and f.lid <= 1 and f.jaw >= 0 and f.jaw <= 1 and math.abs(f.brow) <= 1 and math.abs(f.yaw) < 0.3 and math.abs(f.pitch) < 0.3, function() return `{label}: a face nobody can make: {f.lid} {f.jaw} {f.brow} {f.yaw} {f.pitch}` end)
                through(pose, label)
                if last then
                    for j, p in last do
                        local v = (pose[j].Position - p).Magnitude * 60
                        if v > fast then fast, at = v, `{j} at {n / 60}` end
                    end
                end
                last = {}
                for j, cf in pose do last[j] = cf.Position end
                for _, h in { "L", "R" } do foot = math.max(foot, -(pose["Foot" .. h].Position.Y - 0.098) - math.max(0, w.press[h].x)) end -- the pedal gives way under the boot, and the boot no further than that
                local out = -pose.Chest:PointToObjectSpace(pose["Hand" .. side].Position).Z
                if name == "Punch" or name == "Finish" then
                    local f = -pose["Hand" .. side].Position.Z
                    if f > reach * 1.03 then reach, when = f, n / 60 end -- there, but for the last three in a hundred
                end
            end
            if process.env.SHOW then print(string.format("%-22s fast %5.1f m/s %-20s reach %.2f at %.2f", label, fast, at, reach, when)) end
            check(fast < (13), `{label}: {at} at {fast} metres a second`)
            check(foot < 0.004, `{label}: a foot goes {foot} through its pedal`)
            if (name == "Punch" or name == "Finish") and left > 0.2 and left < 0.8 then check(math.abs(when - left) < 0.14, `{label}: the fist arrives at {when}, the machine's at {left}`) end
        end
    end
end
-- a long fight: anything at any time
local seed = 7
local function dice()
    seed = (seed * 16807) % 2147483647
    return seed / 2147483647
end
local w, step = P.new(), 0
local input = { awake = 1, guard = 0, walk = 0, run = 0, step = 0, strain = 0, tired = 0, tiltX = 0, tiltZ = 0 }
local last
for n = 1, 60 * 90 do
    if n % 41 == 0 then
        if dice() < 0.55 then w:play(names[1 + math.floor(dice() * (#names - 0.001))], if dice() < 0.5 then "L" else "R", 0.15 + dice() * 0.7) end
        if dice() < 0.4 then w:hit(V(dice() * 2 - 1, 0, dice() * 2 - 1), dice()) end
        input.guard, input.walk, input.run = if dice() < 0.3 then 1 else 0, if dice() < 0.5 then 1 else 0, if dice() < 0.3 then 1 else 0
        input.strain, input.tired = if dice() < 0.2 then 1 else 0, dice()
        input.tiltX, input.tiltZ = (dice() - 0.5) * 0.5, (dice() - 0.5) * 0.5
    end
    step += (4 + 5 * input.run) / 60
    input.step = step
    local pose = w:step(1 / 60, input)
    good(pose, "long fight")
    if last then
        for _, j in { "HandL", "HandR", "Head", "FootL", "FootR" } do check((pose[j].Position - last[j]).Magnitude * 60 < 22, function() return `long fight {n}: {j} jumps` end) end
    end
    last = { HandL = pose.HandL.Position, HandR = pose.HandR.Position, Head = pose.Head.Position, FootL = pose.FootL.Position, FootR = pose.FootR.Position }
end
print(string.format("pilot060: %d of %d right", count - fails, count))
if fails > 0 then error("pilot060 failed") end
