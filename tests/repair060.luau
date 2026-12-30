-- A lost arm and a hurt core in the bay, without the engine: the server names one job for the arm, the crane brings it over the heads, nothing is
-- pushed through anything, it is let go exactly where it hung, and whoever skips the repair has a whole machine too.
-- lune run tests/repair060 [machine]        Logic only. How it looks is seen in Studio.
local Stage, Lib, process = require("./rc_stage"), require("../tools/mech_run050"), require("@lune/process")
local Parts = require("../src/shared/MechParts")
local Book = require("../src/server/BattleDamage")(Parts)
local V, F = Stage.rb.Vector3.new, Stage.rb.CFrame.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local Creature = Lib.load("CreatureLocomotion")
local Loco, Styles, Maint = Lib.load("HeavyLocomotion"), Lib.load("MechStyles", { CreatureLocomotion = Creature }), Lib.maint()
local Limb, Damage = Lib.load("LimbDrop"), Lib.load("MechDamage")
local Plan = Lib.load("RepairPlan")
local TORN = { ArmL = { "LeftArm", "LeftForearm", "LeftHand", "WeaponLeft" }, ArmR = { "RightArm", "RightForearm", "RightHand", "WeaponRight" } }
local function report(seed, lost, core)
    local r = Book.new(seed)
    for i = 1, 6 do Book.hit(r, { amount = 30 + 9 * i, max = 520, group = if i % 2 == 0 then "chest" else "leg", attack = "Rush", x = 10 * (i % 3 - 1), z = -20, mx = 0, mz = 0, yaw = 0 }) end
    if core then
        for _ = 1, 12 do Book.hit(r, { amount = 90, max = 520, group = "chest", attack = "Beam", x = 0, z = -20, mx = 0, mz = 0, yaw = 0 }) end
        r.parts.Reactor.Integrity, r.parts.Reactor.DamageSeverity, r.parts.Reactor.RepairState = 12, 4, "Needed"
    end
    if lost ~= "" then Book.tear(r, lost) end
    return Book.snapshot(r, { MatchId = "t" .. seed, MechId = 1, PilotIds = {}, MissionId = 1, MapId = "NewYork", MatchResult = "Lost" })
end
-- ---- the server's list
for seed = 1, 40 do
    for _, lost in { "", "ArmL", "ArmR" } do
        local snap = report(seed, lost, seed % 2 == 0)
        local need = snap.RepairRequirements
        check(snap.LostLimb == lost, "the report names the arm")
        local limb, with, sum = nil, 0, 0
        for i, j in need.Jobs do
            if j.Work == "Limb" then
                if j.Aside then with += 1 else limb = i end
                check(table.find(TORN[lost] or {}, j.Part) ~= nil, "only the arm comes new")
            elseif lost ~= "" then
                check(table.find(TORN[lost], j.Part) == nil, "nobody mends an arm that is not there")
            end
            if not j.Aside then sum += j.Seconds end
        end
        if lost == "" then check(limb == nil and with == 0, "no arm lost, no new arm") else check(limb == 1 and with == 3 and need.Jobs[1].Start == 0 and need.Jobs[1].Seconds >= 12, function() return `{lost}: job {limb}, with {with}, {need.Jobs[1].Seconds} s` end) end
        check(math.abs(sum - need.Seconds) < 0.6 and need.Seconds <= 45.01, function() return `jobs {sum} s of {need.Seconds}` end)
    end
end
do -- one broken knee is enough: it is brought in and held, however good the rest is
    local r = Book.new(3)
    local whole = Book.snapshot(r, { MatchId = "a", MechId = 1, PilotIds = {}, MissionId = 1, MapId = "NewYork", MatchResult = "Win" })
    check(not Plan.held(whole), "a whole machine walks in")
    r.parts.LeftKnee.Integrity, r.parts.LeftKnee.DamageSeverity, r.parts.LeftKnee.RepairState = 8, 4, "Needed" -- as a blow leaves it
    local knee = Book.snapshot(r, { MatchId = "b", MechId = 1, PilotIds = {}, MissionId = 1, MapId = "NewYork", MatchResult = "Win" })
    check(knee.Overall > 72 and Plan.held(knee), "it walks on a broken knee")
end
-- ---- the bay
local only = process.args[1]
for frame, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    if only and only ~= name then continue end
    for case, lost in { "ArmL", "ArmR", "" } do
        if case > 1 and name ~= "Gipsy" then continue end
        local W = Stage.new()
        local Live = W.load("HangarLive")
        local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
        local limbs, damage = Limb.new(L), Damage.new(L)
        local actor, seen = nil, nil
        actor = { ready = true, name = name, loco = L, limbs = limbs, damage = damage, gear = { torn = function() end }, body = { inside = function() end, ghost = function() end }, bay = Maint.new(L, function() end), reset = function() end,
            told = function(text) local t = Parts.unpack(text) if t then damage:read(t, true) end end,
            show = function(pose, _, dt)
                damage:step(dt)
                damage:pose(pose, dt)
                limbs:pose(pose, dt)
                seen = table.clone(pose)
            end }
        local heard = {}
        local bay = Live.new({ view = function() end, send = function() end, sound = function() return { play = function(_, n) heard[n] = (heard[n] or 0) + 1 end } end })
        local dt = 1 / 30
        local snap = report(case * 7, lost, true)
        snap.MechId = frame
        local need = snap.RepairRequirements
        local data = { frame = frame, bay = { snap = snap, rev = 1, at = 0, back = 5 }, prep = nil }
        local options = { less = true, lite = true, home = false }
        local cut = limbs.cuts[lost]
        local was, out, fast, near, jump, core, low = {}, false, 0, math.huge, 0, 0, math.huge
        local let = nil
        local body = {}
        for j in L.hull do if not cut or not table.find(cut.go, j) then table.insert(body, j) end end
        for i = 0, math.floor((need.Seconds + 9) / dt) do
            local t = i * dt - 5
            data.bay.at = t + 5
            local before = seen
            bay:step(data, actor, dt, options)
            if t > -4.4 and before then
                if cut then
                    local root = seen[cut.root].Position
                    local held = limbs:has(lost)
                    if held then
                        check(root.Y > -100, function() return `{name} {lost} {t}: the arm is not in the bay` end)
                        fast = math.max(fast, (root - before[cut.root].Position).Magnitude / dt)
                        local job = need.Jobs[1]
                        local u = t / job.Seconds
                        if i % 8 == 0 then
                            local pts, names, solid = {}, {}, {}
                            if u < 0.32 then
                                for _, j in body do for k, q in L.hull[j] do if k % 3 == 1 then table.insert(solid, seen[j] * q) end end end
                            end
                            for _, j in cut.go do
                                for _, q in L.hull[j] or {} do table.insert(pts, seen[j] * q) names[#pts] = j end
                            end
                            check(#pts > 6, "an arm without a hull")
                            for k, p in pts do
                                low = math.min(low, p.Y)
                                for _, c in bay.cradles do
                                    if not c.path then
                                        local q = bay.set.home:Inverse() * p
                                        local r = F(c.pos):ToObjectSpace(F(q)).Position
                                        check(not (math.abs(r.X) < 2.4 and math.abs(r.Z) < 1.2 and r.Y > -0.2 and r.Y < 1.8), function() return `{name} {lost} {t}: {names[k]} goes through deck {c.i}, u {u}, {r}` end)
                                    end
                                end
                                if k % 2 == 0 then
                                    local x, y, z = p.X, p.Y, p.Z
                                    for _, q in solid do
                                        local a, b, c = q.X - x, q.Y - y, q.Z - z
                                        local d = a * a + b * b + c * c
                                        if d < near then near = d end
                                    end
                                end
                            end
                        end
                    elseif not let then
                        let = t
                        for _, j in cut.go do jump = math.max(jump, (seen[j].Position - before[j].Position).Magnitude) end
                    end
                end
                if seen.Turbine then
                    local home = seen.Torso * F(L.rest.Turbine - L.rest.Torso)
                    core = math.max(core, (seen.Turbine.Position - home.Position).Magnitude)
                end
            end
        end
        near = math.sqrt(near)
        if cut then
            check(let and let > 0 and let < need.Jobs[1].Seconds, function() return `{name} {lost}: let go at {let}` end)
            check(jump < 0.12, function() return `{name} {lost}: the arm jumps {jump} when the hook lets go` end)
            check(fast < 30, function() return `{name} {lost}: the crane moves {fast} studs a second` end)
            check(near > 0.7, function() return `{name} {lost}: the arm comes as near as {near} to the machine on its way` end)
            check(low > 0 , function() return `{name} {lost}: the arm hangs in the floor, {low}` end)
            check((heard.LimbSeat or 0) == 1, `{name}: the seat is heard {heard.LimbSeat} times`)
        end
        if L.rest.Turbine and snap.PartDamage.Reactor then
            local shown = false
            for i, j in need.Jobs do if j.Part == "Reactor" and not j.Aside and j.Severity >= 3 then shown = true end end
            check(not shown or core > 15, `{name}: the core moves {core}`)
        end
        check(bay.state == "Check" or bay.state == "Ready" or bay.state == "Idle", `{name}: ends as {bay.state}`)
        check(next(limbs.gone) == nil and next(damage.gone) == nil and bay.slung == nil, function() return `{name} {lost}: something is still away after the repair: {next(limbs.gone)} {next(damage.gone)} {bay.slung}` end)
        for part, level in damage.level do check(level == 1, `{name}: {part} is still at {level}`) end
        print(string.format("%-8s %-5s repair %4.1f s, arm let go at %s, crane %.0f studs/s at most, %.1f studs clear of the machine, core drawn %.0f studs", name, lost, need.Seconds, tostring(let and math.floor(let * 10) / 10), fast, if near == math.huge then 0 else near, core))
        -- ---- skipped in the middle
        for _, share in { 0.05, 0.3, 0.5 } do
            local again = report(case * 7 + 1, lost, true)
            again.MechId = frame
            data.bay = { snap = again, rev = 2 + share * 100, at = 0, back = 5 }
            local stop = again.RepairRequirements.Seconds * share
            for i = 0, math.floor((stop + 5) / dt) do
                data.bay.at = i * dt
                bay:step(data, actor, dt, options)
            end
            check(lost == "" or stop > 0.75 * again.RepairRequirements.Jobs[1].Seconds or limbs:has(lost), "the arm is away in the second report too")
            data.bay.at = again.RepairRequirements.Seconds + 6
            for _ = 1, 30 do bay:step(data, actor, dt, options) end
            check(next(limbs.gone) == nil and next(damage.gone) == nil and bay.slung == nil, function() return `{name} {lost} skipped at {share}: {next(limbs.gone)} {next(damage.gone)} {bay.slung}` end)
        end
    end
end
print(string.format("%s repair060 %d/%d", if fails == 0 then "PASS" else "FAIL", count - fails, count))
if fails > 0 then process.exit(1) end
