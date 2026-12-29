-- The weapons' states without the engine: deploy, fire, overheat, broken arm, no energy, stun at every moment. lune run tests/mech050_weapons
local Lib = require("../tools/mech_run050")
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Moves, Weapons = Lib.load("MechMoves"), Lib.load("MechWeapons")
local HOME = { x = 0, z = 0, yaw = 0 }
local function rig(name)
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local seen, marks = {}, {}
    local W = Weapons.new(L, Moves, name, function(e, d) if e == "WeaponState" then table.insert(seen, d.state) end end)
    local worst, last = 0, nil
    local function run(seconds, rate, state)
        rate = rate or 60
        for _ = 1, math.ceil(seconds * rate) do
            local pose = L:step(1 / rate, HOME)
            W:step(1 / rate, state)
            for _, e in L.events do if e.kind == "mark" then table.insert(marks, e.name) end end
            table.clear(L.events)
            for j, cf in pose do
                if cf.X ~= cf.X then check(false, `{name}: {j} not a number`) return end
                -- plates seen from their arm: how fast they move there
                if last and (string.find(j, "Palm") or string.find(j, "Panel") or string.find(j, "Caster") or string.find(j, "Engine") or string.find(j, "Chest_") or string.find(j, "Rack")) then
                    local up = if string.find(j, "Palm") then "Hand" elseif string.find(j, "Chest_") or string.find(j, "Rack") then "Torso" else "Forearm"
                    if up ~= "Torso" then up ..= string.sub(j, -2) end
                    local a, b = last[up]:PointToObjectSpace(last[j].Position), pose[up]:PointToObjectSpace(cf.Position)
                    worst = math.max(worst, (a - b).Magnitude * rate)
                end
            end
            last = table.clone(pose)
        end
    end
    local function shut()
        local g = L.gear
        return g.L.caster + g.R.caster + g.L.rocket + g.R.rocket + g.chest + g.rack + g.L.thrust + g.R.thrust + g.L.beam + g.R.beam + g.L.charge + g.R.charge < 1e-6
    end
    return L, W, run, seen, marks, shut, function() return worst end
end
local function has(list, what) return table.find(list, what) ~= nil end
-- plasma: the whole way round, twice, then too hot
do
    local L, W, run, seen, marks, shut, worst = rig("Gipsy")
    run(0.5)
    check(W:want("Plasma"), "plasma can be asked for")
    check(not W:fire(), "it does not fire while the plates move")
    run(1.0) check(W.state == "Deploy" and L.gear.R.beam == 0, `still opening after 1 s: {W.state}`)
    run(1.2) check(W.state == "Aim", `aims after 2.2 s: {W.state}`)
    check(W:fire(), "fires when charged")
    check(not W:fire(), "one shot at a time")
    run(1.7) check(W.state == "Charge" or W.state == "Aim", `charges again: {W.state}`)
    run(1.4) check(W:fire(), "second shot") run(2.7)
    check(W:fire(), "third shot")
    run(2.0) check(has(seen, "Overheat"), "three quick shots are too hot") check(has(marks, "Vent"), "it vents")
    check(not W:want("Rocket"), "no other weapon while this one is open")
    run(5) check(W.state == "Stowed" and shut(), `closed at the end: {W.state}`)
    check(worst() < 45, `no plate jumps: {worst()} studs/s`)
    check(L.gear.L.caster == 0, "the other arm stays shut")
end
-- every weapon broken off at every moment closes again, and nothing burns on
for _, order in { "Plasma", "Rocket", "Missiles", "Blade" } do
    for at = 1, 28 do
        local _, W, run, seen, _, shut, worst = rig("Gipsy")
        run(0.2)
        W:want(order)
        run(at * 0.1)
        W:stun(1)
        local open = W.state
        run(2.6)
        check(order == "Blade" and (W.state == "Hold" or W.state == "Stowed") or W.state == "Stowed" and shut(), `{order} stunned at {at * 0.1}: {open}, ends {W.state}`)
        check(worst() < 45, `{order} stunned at {at * 0.1}: a plate jumps, {worst()} studs/s`)
    end
end
do
    local L, W, run, seen, marks, shut = rig("Gipsy")
    local ok, why = W:want("Shield") check(not ok and why == "NotFitted", "only what is fitted")
    run(0.2, 60, { energy = 0.05 }) ok, why = W:want("Plasma") check(not ok and why == "NoEnergy", `no energy: {why}`)
    run(0.2, 60, { energy = 1, hurtR = 0.9 }) ok, why = W:want("Rocket") check(not ok and why == "ArmBroken" and W.state == "Failed", `a broken arm: {why}`)
    run(2, 60, { energy = 1, hurtR = 0.9 }) check(has(marks, "Jam") and not has(marks, "ThrustFire") and W.state == "Stowed" and shut(), "it jams and closes")
    ok = W:want("Rocket", "L") check(ok, "the sound arm still works")
    run(3, 60, { energy = 1, hurtR = 0.9 }) check(has(marks, "ThrustFire") and shut(), "and fires")
    ok, why = W:want("Rocket", "L") check(not ok and why == "Cooldown", `cooldown: {why}`)
    W:want("Blade") check(W.state == "Failed", "no blade from a broken arm")
end
for name, set in Weapons.loadout do -- all that a loadout names exists and plays on that mech, at a low and a high rate
    local list = table.clone(set.arms)
    table.insert(list, set.chest)
    table.insert(list, set.shoulder)
    for _, kind in list do
        local k = Weapons.kinds[kind]
        check(k ~= nil and (Moves[k.move or k.ready] ~= nil), `{name}: {kind} has a move`)
        for _, rate in { 20, 60 } do
            local _, W, run, _, _, shut = rig(name)
            run(0.2, rate) check(W:want(kind, "R"), `{name}: {kind} starts`)
            run(4.2, rate)
            W:stow() run(3, rate)
            if Moves[k.move or k.ready].stay then W.loco:stop() run(1, rate) end
            check(shut() and (W.state == "Stowed"), `{name} {kind} at {rate}: ends {W.state}`)
        end
    end
end
print(`mech050 weapons: {count - fails} of {count} right`)
if fails > 0 then require("@lune/process").exit(1) end
