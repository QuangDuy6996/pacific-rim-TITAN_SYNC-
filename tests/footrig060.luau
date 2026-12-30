-- The rigs under a pilot's boots: the boot and its shoe are one thing at every moment, no link stretches, the piston stays in its barrel, nothing goes through anything,
-- the foot that is up has its rig up, the one that lands is pressed and comes back, turning round makes no jump. Walks come from the real machine's legs.
-- lune run tests/footrig060
local Stage, Lib, rb = require("./rc_stage"), require("../tools/mech_run050"), require("@lune/roblox")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local W = Stage.new()
local Rig, Live, Pilot = W.load("FootRig"), W.load("CockpitLive"), W.load("PilotMoves")
local Loco, Styles = Lib.load("HeavyLocomotion"), Lib.load("MechStyles")
local D = Rig.data
local out, cups = { L = {}, R = {} }, {}
local stat = { least = 1, short = 9, long = 0, down = 0, up = 0, slip = 0, fast = 0 }
local function look(pose, label)
    for _, n in { "L", "R" } do
        local o = out[n]
        local away = V(if n == "L" then -0.33 else 0, 0, Rig.home[n])
        local free = Rig.solve(n, pose["Foot" .. n], pose["Toe" .. n], 1, o)
        stat.least = math.min(stat.least, free)
        check(free > 0, function() return `{label}: the links of {n} are at their limit` end)
        -- pins meet: hub and fork, fork and track link, toe joint, piston, connecting rod
        local function meet(a, b, what) check((a - b).Magnitude < 0.0015, function() return `{label}: {what} of {n} are {(a - b).Magnitude} apart` end) end
        meet(o.Hub * (D.hub), o.Fork * V(0, D.fork, 0), "hub and fork")
        meet(o.Fork.Position, o.Track * V(0, D.track, 0), "fork and track link")
        meet(o.Track.Position, D.pin + away, "track link and pedestal")
        check((o.Toe.Position - o.Hub * D.toe).Magnitude < 0.008, function() return `{label}: the shoe of {n} leaves its arm` end)
        meet(o.Rod.Position, o.Hub * (D.take), "piston and hub")
        meet(o.Con * V(0, D.con, 0), o.Slide.Position, "connecting rod and slide")
        -- the sole on its cup: the same point of the boot, measured in the boot's own frame
        local cup = pose["Foot" .. n]:PointToObjectSpace(o.Hub * (V(0, -0.098, 0.02)))
        cups[n] = cups[n] or cup
        stat.slip = math.max(stat.slip, (cup - cups[n]).Magnitude)
        local long = (o.Rod.Position - o.Barrel.Position).Magnitude
        stat.short, stat.long = math.min(stat.short, long), math.max(stat.long, long)
        check(long < D.barrel + D.rod - 0.06 and long > D.rod + 0.01, function() return `{label}: the piston of {n} is {long} long` end)
        -- clear of each other: the knee stays below the sole, off the walls and the floor of the pit
        local knee = o.Fork.Position
        local sole = pose["Foot" .. n].Position.Y - 0.098
        check(knee.Y < sole - 0.16 and knee.Y > -1.0 and knee.Z > -0.78 and knee.Z < 0.6, function() return `{label}: the knee of {n} is at {knee}, sole {sole}` end)
        check((o.Hub * (D.hub)).Y > -0.40, function() return `{label}: the hub of {n} sinks` end)
        check(math.abs(o.Slide.Position.Z - Rig.home[n]) < 0.30, function() return `{label}: the slide of {n} leaves its barrel` end)
    end
    -- the two rigs of one pilot: a piston and its pin are 48 mm wide
    local gap = math.min(out.R.Rod.Position.X - out.L.Rod.Position.X, out.R.Barrel.Position.X - out.L.Barrel.Position.X)
    check(gap > 0.055, function() return `{label}: the pistons are {gap} apart` end)
end
local names = { "Gipsy", "Striker", "Atlas", "Hunter" }
-- a machine that walks, runs, backs, goes sideways, turns on the spot and turns about at full speed
local function drive(name, label, seconds, plan)
    local loco = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local w, p = Pilot.new(), { x = 0, z = 0, yaw = 0, vx = 0, vz = 0 }
    local last, sides, right = nil, 0, 0
    for i = 1, seconds * 60 do
        local t = i / 60
        local vx, vz, turn = plan(t)
        local k = 1 - math.exp(-6 / 60)
        p.vx += (vx - p.vx) * k
        p.vz += (vz - p.vz) * k
        p.yaw += turn / 60
        local go = A(0, p.yaw, 0):VectorToWorldSpace(V(p.vx, 0, p.vz))
        p.x += go.X / 60
        p.z += go.Z / 60
        loco:step(1 / 60, { x = p.x, z = p.z, yaw = p.yaw, vx = go.X, vz = go.Z })
        local feet = Live.feet(loco)
        check(feet ~= nil, "the feet of the machine are known")
        local pose = w:step(1 / 60, { awake = 1, walk = if go.Magnitude > 0.5 then 0.8 else 0, run = math.clamp(go.Magnitude / 26, 0, 1), feet = feet, step = 0 })
        look(pose, `{name} {label} {string.format("%.2f", t)}`)
        for n, press in w.press do stat.down, stat.up = math.max(stat.down, press.x), math.min(stat.up, press.x) end
        if last then
            for _, n in { "L", "R" } do
                local v = (pose["Foot" .. n].Position - last[n]).Magnitude * 60
                stat.fast = math.max(stat.fast, v)
                check(v < 5, function() return `{name} {label} {t}: the {n} pedal jumps, {v} m/s` end)
            end
        end
        last = { L = pose.FootL.Position, R = pose.FootR.Position }
        local a, b = feet.R.Y - feet.L.Y, w.put.R.Y - w.put.L.Y
        if math.abs(a) > 0.05 then
            sides += 1
            if (a > 0) == (b > 0) then right += 1 end
            local up = if a > 0 then "R" else "L"
            if math.max(w.put.L.Y, w.put.R.Y) > 0.05 and math.min(w.put.L.Y, w.put.R.Y) < 0.015 and (a > 0) == (b > 0) then
                check(w.load[up] < 0.5, function() return `{name} {label} {t}: the foot in the air carries {w.load[up]}` end)
            end
        end
    end
    if sides > 20 then check(right / sides > 0.9, `{name} {label}: the same side is up in {right} of {sides} frames`) end
    return sides
end
for _, name in names do
    local steps = drive(name, "slow", 5, function(t) return 0, if t < 4 then -6 else 0, 0 end)
    check(steps > 40, `{name}: the machine lifts its feet ({steps} frames)`)
    drive(name, "run", 5, function(t) return 0, if t < 4 then -26 else 0, 0 end)
    drive(name, "back", 4, function(t) return 0, 9, 0 end)
    drive(name, "side", 4, function(t) return if t < 2 then 10 else -10, 0, 0 end)
    drive(name, "turn", 4, function(t) return 0, 0, if t < 2 then 1.4 else -1.4 end)
    drive(name, "about", 6, function(t) return 0, if t % 2 < 1 then -20 else 20, 0 end)
end
-- thrown down, back on the feet, a kick, a dash, a guard, a leg that is gone: the pedals go wherever the machine's feet go
local React, Moves = Lib.load("ReactMoves"), Lib.load("MechMoves")
local function ride(name, label, move, bad)
    local loco = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    if bad then loco.hurt[bad] = 1 end
    local w, last = Pilot.new(), nil
    if move then loco:play(move) end
    for i = 1, 60 * (if move then (move.long or 2) + 0.6 else 4) do
        local go = if bad or label == "dash" then -(if label == "dash" and i < 30 then 40 else 8) else 0
        loco:step(1 / 60, { x = 0, z = go * i / 60, yaw = 0, vx = 0, vz = go, guard = if label == "guard" then 1 else 0 })
        local pose = w:step(1 / 60, { awake = 1, walk = if go ~= 0 then 0.8 else 0, run = 0.2, feet = Live.feet(loco), guard = if label == "guard" then 1 else 0 })
        look(pose, `{name} {label} {i}`)
        if last then for _, n in { "L", "R" } do
            local v = (pose["Foot" .. n].Position - last[n]).Magnitude * 60
            check(v < 5, function() return `{name} {label} {i}: the {n} pedal jumps, {v} m/s` end)
        end end
        last = { L = pose.FootL.Position, R = pose.FootR.Position }
    end
end
local turn = 0
for _, m in React.names do -- every way to fall and to get up, the four machines in turn
    if React.groups[m] ~= "Light" then
        turn += 1
        ride(names[turn % 4 + 1], m, React.moves[m])
    end
end
for _, name in names do
    for _, m in { "Jab", "Heavy", "FrontKick", "Knee", "Stomp" } do if Moves[m] then ride(name, m, Moves[m]) end end
    ride(name, "guard") ride(name, "dash") ride(name, "left leg gone", nil, "L") ride(name, "right leg gone", nil, "R")
end

-- the moves of a pilot, over a machine that walks and one that is thrown about
local moves = {}
for name in Pilot.moves do table.insert(moves, name) end
table.sort(moves)
for _, name in moves do
    for _, side in { "L", "R" } do
        local w = Pilot.new()
        for _ = 1, 30 do w:step(1 / 60, { awake = 1 }) end
        w:play(name, side, if name == "Enter" then nil else 0.4)
        for i = 1, 200 do
            if i == 40 then w:hit(V(0.6, 0, 0.8), 1.2) end
            look(w:step(1 / 60, { awake = 1, walk = 1, run = 1, step = i * 0.14, tiltX = 0.4 * math.sin(i * 0.05), tiltZ = 0.4 * math.sin(i * 0.07) }), `{name} {side} {i}`)
        end
    end
end
-- landing: down, back up past the middle, and quiet again
local w = Pilot.new()
for _ = 1, 30 do w:step(1 / 60, { awake = 1 }) end
w:play("Land", "R")
local low, high, late = 0, 0, 0
for i = 1, 120 do
    w:step(1 / 60, { awake = 1 })
    local x = w.press.L.x
    if x > low then low = x end
    if low > 0.02 and i < 40 then high = math.min(high, x) end
    if i > 75 then late = math.max(late, math.abs(x)) end
end
check(low > 0.03 and low <= 0.05, `the fall presses the pedals {low}`)
check(high < -0.002, `the piston does not come back past the middle ({high})`)
check(late < 0.004, `it still swings after a second ({late})`)
print(string.format("links at least %.0f%% from their limit, piston %.2f to %.2f m, pressed %.0f mm, up to %.0f mm back, fastest pedal %.1f m/s, sole slips %.2f mm; a landing %.0f mm", stat.least * 100, stat.short, stat.long, stat.down * 1000, -stat.up * 1000, stat.fast, stat.slip * 1000, low * 1000))
print(string.format("footrig060: %d of %d right", count - fails, count))
if fails > 0 then error("footrig060 failed") end
