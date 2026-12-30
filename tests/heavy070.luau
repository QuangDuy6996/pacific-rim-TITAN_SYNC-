-- The walk of a machine of thousands of tons: a sole that cannot hold it scrapes on, water holds the leg back, a foot in the air is never thrown.
-- lune run tests/heavy070
local process, rb = require("@lune/process"), require("@lune/roblox")
local Lib = require("../tools/mech_run050")
local V = rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", what) end
    end
end
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
-- drive(t) -> speed the body has at that moment, as the server moves it
local function run(name, long, drive, input, each)
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local z, H = 0, 1 / 60
    local o = { skids = 0, slip = 0, under = 0, foot = 0, high = 0, lean = 0, steps = 0, drop = 0 }
    local from, last, hips = {}, {}, nil
    for n = 1, math.floor(long / H) do
        local t = n * H
        z -= drive(t) * H
        local at = { x = 0, z = z, yaw = 0 }
        for k, v in input do at[k] = v end
        if each then each(L, t) end
        local pose = L:step(H, at)
        for _, e in L.events do
            if e.kind == "skid" then o.skids += 1 elseif e.kind == "step" then o.steps += 1 end
        end
        table.clear(L.events)
        for i, q in L.limbs do
            if q.skid and not from[i] then from[i] = q.pos end
            if from[i] and not q.swing then o.slip = math.max(o.slip, (q.pos - from[i]).Magnitude) end
            if q.swing then from[i] = nil o.high = math.max(o.high, q.up) end
            local foot = pose[q.foot]
            o.under = math.min(o.under, (foot * (V(0, 0, q.ball.Z) - q.ankle)).Y, (foot * (q.heel - q.ankle)).Y)
            if last[i] then o.foot = math.max(o.foot, (foot.Position - last[i]).Magnitude / H) end
            last[i] = foot.Position
        end
        if hips then o.drop = math.max(o.drop, math.abs(pose.Pelvis.Y - hips) / H) end
        hips = pose.Pelvis.Y
        o.lean = math.min(o.lean, pose.Torso.LookVector.Y)
    end
    return o
end
local function ramp(top, up, stop, down) -- speeds up over `up` seconds, stops at `stop` within `down`
    return function(t) return top * math.clamp(t / up, 0, 1) * (1 - math.clamp((t - stop) / down, 0, 1)) end
end
for _, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    for _, stop in { 2, 2.13, 2.27, 2.4, 2.55, 2.7 } do -- many places of the stride
        local hard = run(name, 4, ramp(28, 0.6, stop, 0.15), {})
        local soft = run(name, 6, ramp(10, 1, stop, 2), {})
        local at = `{name} stopped at {stop}`
        check(hard.skids > 0 and hard.slip > 0.3, `{at}: a dead stop from a run does not scrape, {hard.slip}`)
        check(hard.slip < 2.2, `{at}: slides {hard.slip}`)
        check(soft.skids == 0, `{at}: a slow stop scrapes`)
        for tag, o in { hard = hard, soft = soft } do
            check(o.under > -0.03, `{at} {tag}: a sole {o.under} under the ground`)
            check(o.foot < 150, `{at} {tag}: a foot is thrown, {o.foot}`)
            check(o.drop < 45, `{at} {tag}: the hips fall, {o.drop}`)
        end
    end
    local dry, wet = run(name, 12, ramp(8, 1, 19, 1), {}), run(name, 12, ramp(8, 1, 19, 1), { wade = 1 })
    check(wet.high < dry.high * 0.8, `{name}: lifts its feet {wet.high} in water, {dry.high} on land`)
    check(wet.steps < dry.steps, `{name}: {wet.steps} steps in water, {dry.steps} on land`)
    check(wet.lean < dry.lean - 0.005, `{name}: leans {wet.lean} against the water, {dry.lean} on land`)
    check(wet.under > -0.03 and wet.foot < 90, `{name}: in water {wet.under} {wet.foot}`)
    local light = run(name, 2, function() return 0 end, {}, function(L, t) if math.abs(t - 0.5) < 0.005 then L:struck("Torso", V(0, 0, 1), 0.5) end end)
    local heavy = run(name, 2, function() return 0 end, {}, function(L, t) if math.abs(t - 0.5) < 0.005 then L:struck("Torso", V(0, 0, 1), 1.5) end end)
    check(light.skids == 0, `{name}: a light blow moves its feet`)
    check(heavy.skids == 2 and heavy.slip > 0.5 and heavy.slip < 2, `{name}: a heavy blow drives its feet {heavy.slip}`)
end
print(`heavy070: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
