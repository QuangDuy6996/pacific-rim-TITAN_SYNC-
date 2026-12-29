-- One event, one hit: doubles, late and broken events; which part answers, which way, how hard; states of damage. lune run tests/mech050_impact
local Lib, rb = require("../tools/mech_run050"), require("@lune/roblox")
local V = rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Moves = Lib.load("MechMoves")
for k, m in Lib.load("KaijuMoves") do
    check(Moves[k] == nil, `{k}: a foe's move must not take the place of a mech's`)
    Moves[k] = m
end
local Impact, React, Damage = Lib.load("MechImpact"), Lib.load("MechReact"), Lib.load("MechDamage")
local HOME = { x = 0, z = 0, yaw = 0 }
local function body(name)
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    for _ = 1, 60 do L:step(1 / 60, HOME) end
    return L
end
local n = 0
local function event(at, normal, strength, kind, more)
    n += 1
    local e = { EventId = n, AttackerId = 1, TargetId = 2, AttackType = kind or "Heavy", ContactPosition = at, ContactNormal = normal, ImpactStrength = strength, MaterialType = "Flesh", ArmorState = "Intact", ServerTimestamp = 10 }
    for k, v in more or {} do e[k] = v end
    return e
end
do -- doubles, order, age, rubbish
    local seen = {}
    local to = {}
    for _, k in { "attacker", "target", "camera", "effects", "sound", "hud", "damage", "world" } do to[k] = function() table.insert(seen, k) end end
    local hub = Impact.new(to)
    local e = event(V(0, 10, 0), V(0, 0, 1), 1)
    check(hub:receive(e, 10), "first time") check(not hub:receive(e, 10), "the same again") check(#seen == 8 and seen[1] == "attacker" and seen[8] == "world", `once, in order: {#seen}`)
    check(not hub:receive(event(V(0, 10, 0), V(0, 0, 1), 1, nil, { ServerTimestamp = 7 }), 10), "three seconds old")
    check(not hub:receive(event(V(0 / 0, 0, 0), V(0, 0, 1), 1), 10), "not a number") check(not hub:receive({}, 10) and not hub:receive(nil, 10) and not hub:receive(event("x", V(0, 0, 1), 1), 10), "rubbish")
    check(#seen == 8, "none of these is shown")
    for _ = 1, 3000 do hub:receive(event(V(0, 10, 0), V(0, 0, 1), 1), 10) end
    local kept = 0
    for _ in hub.seen do kept += 1 end
    check(kept == 256, `memory stays bounded: {kept}`)
    for name, m in Moves do
        if m.contact and not m.defend then check(Impact.attacks[name] ~= nil, `{name} has a strength`) end
    end
    check(Impact.world({}, Impact.attacks.Slash) == "BladeContact" and Impact.world({}, Impact.attacks.Rocket) == "RocketPunchImpact", "names for the world")
end
do -- the part that is hit answers first, in the direction of the blow
    for _, name in { "Gipsy", "Leatherback", "Otachi" } do
        for _, way in { V(0, 0, 1), V(1, 0, 0), V(-1, 0, 0) } do -- the blow goes backwards, right, left
            local L = body(name)
            local R = React.new(L, Moves, name)
            local head, hips = L.pose.Head, L.pose.Pelvis.Position
            local still = body(name)
            local did, zone = React.hit(R, event(head.Position, -way, 0.5), Impact.attacks.Jab)
            check(zone == "Head", `{name}: a blow at the head is one: {zone}`)
            local first, peak, side, back = nil, 0, 0, 0
            for i = 1, 60 do
                local a, b = L:step(1 / 60, HOME), still:step(1 / 60, HOME)
                local turn = (a.Head.Rotation:Inverse() * b.Head.Rotation)
                local _, angle = turn:ToAxisAngle()
                local moved = (a.Pelvis.Position - b.Pelvis.Position).Magnitude
                if angle > 0.03 and not first then first = i check(moved < 0.15, `{name}: the hips wait for the head, moved {moved}`) end
                if angle > peak then
                    peak = angle
                    side = a.Head.UpVector.X - b.Head.UpVector.X
                    back = a.Head.LookVector.Y - b.Head.LookVector.Y
                end
            end
            check(first and first <= 6 and peak > 0.08 and peak < 1.1, `{name} {way}: the head snaps, {peak} rad, first at frame {first}`)
            if way.X ~= 0 then check(side * way.X > 0, `{name}: it tips the way it was pushed, {side} for {way}`) else check(back > 0, `{name}: the chin goes up, {back}`) end
        end
    end
end
do -- balance, falling, getting up; heavy bodies stand longer
    local need = {}
    for _, name in { "Gipsy", "Otachi", "Leatherback" } do
        local L = body(name)
        local got = {}
        local R = React.new(L, Moves, name, function(k) got[k] = (got[k] or 0) + 1 end)
        local hits = 0
        repeat
            hits += 1
            React.hit(R, event(L.pose.Torso.Position + V(0, 0, -5), V(0, 0, -1), 1.3), Impact.attacks.Heavy)
            for _ = 1, 40 do L:step(1 / 60, HOME) React.step(R, 1 / 60) end
        until got.Knockdown or hits > 30
        need[name] = hits
        check(got.Knockdown == 1, `{name} falls after {hits}`)
        local low, falls = math.huge, 0
        for _ = 1, 60 * 7 do
            local pose = L:step(1 / 60, HOME)
            React.step(R, 1 / 60)
            low = math.min(low, pose.Head.Y)
            for _, e in L.events do if e.kind == "mark" and (e.name == "KaijuFall" or e.name == "HandPlant" or e.name == "KneePlant") then falls += 1 end end
            table.clear(L.events)
            for j, cf in pose do if cf.X ~= cf.X then check(false, `{name} {j}`) return end end
        end
        check(got.GetUp == 1 and L.action == nil and R.balance > 0.9, `{name} stands again`)
        check(low < L.pose.Head.Y * 0.8, `{name} was down: head {low} of {L.pose.Head.Y}`)
        check(falls >= 1, `{name}: more than one part reaches the ground, {falls}`)
    end
    check(need.Leatherback > need.Gipsy, `the heavy one stands longer: {need.Leatherback}, {need.Gipsy}`)
    -- a guard takes most of it
    local L = body("Gipsy")
    local R = React.new(L, Moves, "Gipsy")
    for _ = 1, 40 do L:step(1 / 60, { x = 0, z = 0, yaw = 0, guard = true }) end
    check(React.hit(R, event(L.pose.Torso.Position, V(0, 0, -1), 1.5), Impact.attacks.Heavy) == "Guarded" and R.balance == 1, "a guard holds the balance")
    -- thirty blows in a row must not add up to nonsense
    for _ = 1, 30 do React.hit(R, event(L.pose.Head.Position, V(1, 0, 0), 2), Impact.attacks.Rocket) L:step(1 / 60, HOME) end
    for j, cf in L:step(1 / 60, HOME) do check(cf.X == cf.X and cf.Position.Magnitude < 60, `thirty blows: {j} at {cf.Position}`) end
end
do -- damage
    local L = body("Gipsy")
    local D = Damage.new(L)
    check(D:state("RightForearm") == "INTACT" and #D:step(1) == 0, "whole")
    for i, v in { 0.85, 0.6, 0.4, 0.1, 0 } do
        local new = D:set({ RightForearm = v })
        check(#new == 1 and new[1].state == Damage.states[i + 1] and D:state("LeftForearm") == "INTACT", `at {v}: {D:state("RightForearm")}`)
    end
    check(#D:set({ RightForearm = 0 / 0, Nose = 1 }) == 0, "rubbish changes nothing")
    local kinds = {}
    for _ = 1, 400 do for _, s in D:step(1 / 60) do kinds[s.kind] = s.joint end L:step(1 / 60, HOME) end
    check(kinds.Spark == "Forearm_R" and kinds.Fluid == "Forearm_R" and L.hurt.ArmR > 0.95 and L.hurt.ArmL == 0 and L.panels.PanelC_R ~= nil and L.panels.PanelC_L == nil, "it shows on that arm alone")
    D:set({ Head = 0.21 }) D:set({ Head = 0.19 }) local a = D:state("Head") D:set({ Head = 0.21 }) check(a == D:state("Head"), "no flicker at an edge") D:set({ Head = 0.3 }) check(D:state("Head") ~= a, "repair shows")
    D:reset() check(D:state("RightForearm") == "INTACT" and L.hurt.ArmR == 0 and next(L.panels) == nil, "clean after a reset")
end
print(`mech050 impact: {count - fails} of {count} right`)
if fails > 0 then require("@lune/process").exit(1) end
