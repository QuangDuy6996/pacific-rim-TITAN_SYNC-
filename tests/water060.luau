-- Water round the bodies without the engine: the real motion of a machine and a foe through a sea of three depths.
-- Splashes when a foot goes in and not otherwise, wakes that lie on the surface, plates that run dry from the top down, nothing new after the first second.
-- lune run tests/water060        Logic only. How it looks is seen in Studio.
local Stage, Lib = require("./rc_stage"), require("../tools/mech_run050")
local V = Stage.rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 24 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local Creature = Lib.load("CreatureLocomotion")
local Loco, Styles = Lib.load("HeavyLocomotion"), Lib.load("MechStyles", { CreatureLocomotion = Creature })
local function size(root)
    return #root:GetDescendants()
end
local dt = 1 / 40
for _, name in { "Gipsy", "Leatherback", "Otachi" } do
    for _, sea in { 1.9, 6, 0 } do
        local W = Stage.new()
        local Water = W.load("BodyWater")
        local water = Water.new(W.workspace, false)
        local scale = Lib.scale * (if name == "Leatherback" or name == "Otachi" then 1.1 else 1)
        local L = Loco.new(Lib.spec(name), Styles[name], scale, 0, 0, 0)
        local a = { ready = true, loco = L, tall = 27, match = nil }
        local live = { a }
        local level = function(x) return if sea > 0 and x < 500 then sea else nil end
        local into, out, made, z, most = 0, 0, nil, 0, 0
        local function run(seconds, speed, each)
            for i = 1, math.floor(seconds / dt) do
                z -= speed * dt
                L:step(dt, { x = 0, z = z, yaw = 0 })
                water:step(dt, live, level)
                for _, e in water.events do
                    if e.kind == "WaterEntry" then into += 1 else out += 1 end
                    check(math.abs(e.at.Y - sea) < 1e-3, function() return `{name} sea {sea}: a splash at {e.at.Y}` end)
                    check(e.force > 0 and e.force < 5, function() return `{name}: force {e.force}` end)
                end
                local b = water.bodies[L]
                if b then
                    for k, l in b.kit.limbs do
                        if l.wake.on then
                            local p, q = l.wake.a.WorldPosition, l.wake.b.WorldPosition
                            check(math.abs(p.Y - sea) < 0.2 and math.abs(q.Y - sea) < 0.2, function() return `{name}: a wake at {p.Y}, sea {sea}` end)
                            check((p - q).Magnitude > 0.5 and (p - q).Magnitude < 8, function() return `{name}: a wake {(p - q).Magnitude} wide` end)
                        end
                    end
                    for _, d in b.kit.drips do
                        most = math.max(most, d.rate)
                        check(d.rate == d.rate and d.rate >= 0 and d.rate < 240, function() return `{name}: a drip of {d.rate}` end)
                    end
                    for _, w in b.wet do check(w >= 0 and w <= 1, function() return `wet {w}` end) end
                end
                if each then each(i * dt) end
            end
        end
        run(1.5, 0)
        made = size(W.workspace)
        run(6, 12)
        if sea == 0 then
            check(into == 0 and out == 0, `{name}: water on dry land`)
            check(size(W.workspace) == made, `{name}: made parts for water that is not there`)
            check(next(water.bodies) == nil, `{name}: a body in water that is not there`)
        else
            check(into >= 4 or sea >= 6, `{name} sea {sea}: {into} splashes in six seconds of walking`)
            check(into < 60, `{name} sea {sea}: {into} splashes in six seconds of walking`)
            local b = water.bodies[L]
            check(b ~= nil, `{name}: not in the water`)
            check(b.kit.wakes[1].on, `{name} sea {sea}: no wake behind the body`)
            run(3, 0)
            check(not b.kit.wakes[1].on, `{name}: a wake behind a body that stands`)
            -- out of the sea after it was under: top first, hands last
            for i in b.wet do b.wet[i] = 1 end
            local dry = {}
            local t = 0
            for i = 1, 30 * 30 do
                L:step(1 / 30, { x = 0, z = z, yaw = 0 })
                water:step(1 / 30, live, function() return nil end)
                t += 1 / 30
                for name2, n in b.index do
                    if not dry[name2] and b.wet[n] < 0.12 then dry[name2] = t end
                end
            end
            check(dry.ShoulderL and dry.HandL and dry.ShoulderL < dry.ArmL and dry.ArmL < dry.HandL, function() return `{name}: shoulder {dry.ShoulderL} arm {dry.ArmL} hand {dry.HandL}` end)
            check(dry.Chest and dry.Hips and dry.Chest < dry.Hips and dry.Hips < (dry.LegL or 99) + 3, function() return `{name}: chest {dry.Chest} hips {dry.Hips} legs {dry.LegL}` end)
            local left = 0
            for _, d in b.kit.drips do left += d.rate end
            check(left == 0, `{name}: still drips {left} after half a minute`)
            check(size(W.workspace) == made, `{name}: {size(W.workspace) - made} new things`)
            if name == "Gipsy" and sea == 1.9 then print(string.format("dry after: shoulders %.1f s, chest %.1f, arms %.1f, hips %.1f, hands %.1f; %d feet in, %d out, most drops %d a second", dry.ShoulderL, dry.Chest, dry.ArmL, dry.Hips, dry.HandL, into, out, most)) end
            -- gone: the kit is free for the next one
            water:step(dt, {}, level)
            check(next(water.bodies) == nil and not b.kit.used, `{name}: a body that left still holds its water`)
            for _, l in b.kit.limbs do check(not l.wake.on, "a wake without a body") end
        end
    end
end
-- a chest that comes down on the sea: one great splash, and the spray wets the rest
do
    local W = Stage.new()
    local water = W.load("BodyWater").new(W.workspace, true)
    local F = Stage.rb.CFrame.new
    local pose, y = {}, 20
    local L = { rest = { Foot_L = V(0, 1.5, 0), Foot_R = V(0, 1.5, 0) } }
    local a = { ready = true, loco = L, tall = 27 }
    local great = 0
    for i = 1, 240 do
        y = math.max(1, 20 - 12 * (i / 60) ^ 2)
        L.pose = { Torso = F(0, y, 0), Pelvis = F(0, y, 5), Head = F(0, y, -5), UpperArm_L = F(-3, y, 0), Forearm_L = F(-5, y, 0), Hand_L = F(-7, y, 0), Middle2_L = F(-8, y, 0) }
        water:step(1 / 60, { a }, function() return 2 end)
        for _, e in water.events do great = math.max(great, e.force) end
    end
    check(great > 1.2, `a fall of a whole body: {great}`)
    check(water:wetness(L) > 0.2, `wet {water:wetness(L)}`)
end
print(`water060: {count - fails} of {count} right`)
if fails > 0 then error("water060 failed") end
