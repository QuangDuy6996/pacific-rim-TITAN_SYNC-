-- The six models' motion without the engine: planted feet, joints, frame rates, blows on time, the bay. lune run tests/mech050_motion [part]
local process, rb = require("@lune/process"), require("@lune/roblox")
local Lib = require("../tools/mech_run050")
local V = rb.Vector3.new
local part, fails, count = process.args[1] or "all", 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        print("FAIL", what)
    end
end
local MECHS, FOES = { "Gipsy", "Striker", "Atlas", "Hunter" }, { "Leatherback", "Otachi" }
local function clean(name, script, rate, tag)
    local r = Lib.measure(name, script, rate)
    local at = `{name} {script} {tag or rate}`
    check(not r.nan, at .. ": not a number")
    check(r.slide < 0.02, `{at}: foot slides {r.slide} ({r.where})`)
    check(r.under < 0.02, `{at}: sole under the ground {r.under}`)
    check(r.knee > -0.01, `{at}: knee bends the wrong way {r.knee}`)
    check(r.stretch < 0.01, `{at}: limb changes length {r.stretch}`)
    check(r.peak < 260, `{at}: a joint jumps, {r.peak} studs/s ({r.who})`)
    return r
end
if part == "all" or part == "proof" then
    -- the very first frame has no time in it, and a pause has none either
    local Loco = Lib.load("HeavyLocomotion")
    local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
    for name, style in Styles do
        local ok, why = pcall(function()
            local L = Loco.new(Lib.spec(name), style, Lib.scale, 3, 4, 1)
            local a = L:step(0, { x = 3, z = 4, yaw = 1 }).Head.Position
            local b = L:step(0, { x = 3, z = 4, yaw = 1 }).Head.Position
            assert((a - b).Magnitude < 1e-3, "a pause moves the body")
        end)
        check(ok, `{name}: first frame without time: {why}`)
    end
end
if part == "all" or part == "mechs" then
    for _, name in MECHS do
        for _, script in { "show", "fast", "turns" } do
            clean(name, script, 60)
        end
    end
end
if part == "all" or part == "foes" then
    for _, name in FOES do
        for _, script in { "beast", "fast", "turns", "moves" } do
            clean(name, script, 60)
        end
    end
    clean("Otachi", "fly", 60)
end
for _, name in { "Gipsy", "Leatherback" } do
    if part == "all" or part == "rates" or part == "rates" .. name then
        local script, ends = if name == "Gipsy" then "show" else "beast", {}
        local uneven = 0
        local rates = { [15] = 15, [30] = 30, [45] = 45, [60] = 60, [120] = 120, spikes = function() uneven += 1 return if uneven % 37 == 0 then 0.24 elseif uneven % 5 == 0 then 1 / 24 else 1 / 60 end }
        for tag, rate in rates do
            local seen, last = 0, nil
            Lib.run(name, script, rate, function(t, L, pose)
                for _, e in L.events do if e.kind == "step" then seen += 1 end end
                last = { pose = {}, t = t }
                for j, cf in pose do last.pose[j] = cf end
            end)
            ends[tag] = { steps = seen, pose = last.pose }
            if tag ~= "spikes" then clean(name, script, rate) end
        end
        for tag, e in ends do
            local far, who = 0, ""
            for j, cf in e.pose do
                if not string.find(j, "Turbine") and (cf.Position - ends[120].pose[j].Position).Magnitude > far then far, who = (cf.Position - ends[120].pose[j].Position).Magnitude, j end
            end
            check(math.abs(e.steps - ends[120].steps) <= 2, `{name} at {tag}: {e.steps} steps, {ends[120].steps} at 120`)
            -- with frames of 0.24 s the pilot's path itself is coarser, so a foot may stand elsewhere: up to a quarter of a stride
            check(far < (if tag == "spikes" then 2.5 else 1.6), `{name} at {tag}: {who} ends {far} studs away from the pose at 120`)
        end
    end
end
if part == "all" or part == "blows" then
    -- the caller says when the server's hit lands; the event and the straight arm come then, at any rate
    local Loco = Lib.load("HeavyLocomotion")
    local Creature = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco })
    local Moves, Kaiju, Styles = Lib.load("MechMoves"), Lib.load("KaijuMoves"), Lib.load("MechStyles", { CreatureLocomotion = Creature })
    local function try(name, move, wait, rate)
        local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
        for _ = 1, 30 do L:step(1 / 60, { x = 0, z = 0, yaw = 0 }) end
        table.clear(L.events)
        L:play(move, wait)
        local at, hits, t = nil, 0, 0
        while t < move.long + 1 do
            t += 1 / rate
            local pose = L:step(1 / rate, { x = 0, z = 0, yaw = 0 })
            for _, e in L.events do
                if e.kind == "contact" then at = t hits += 1 end
            end
            for j, cf in pose do
                if cf.X ~= cf.X then check(false, `{name} {move.name} {j} not a number`) return end
            end
            table.clear(L.events)
        end
        if move.contact then
            check(hits == 1 and math.abs(at - (wait or move.contact)) <= 1.01 / rate, `{name} {move.name} at {rate}: contact {at}, wanted {wait or move.contact}, {hits} times`)
        end
        check(move.stay or L.action == nil, `{name} {move.name}: the move ends`)
    end
    for name, move in Moves do
        for _, rate in { 30, 60 } do
            try("Gipsy", move, nil, rate)
            if move.contact then try("Striker", move, 0.45, rate) end
        end
    end
    for name, move in Kaiju do
        try("Leatherback", move, nil, 60)
        try("Otachi", move, if move.contact then 0.8 else nil, 30)
    end
end
if part == "all" or part == "bay" then
    local Maint = Lib.maint()
    -- every clip on Gipsy at an even and an uneven rate; the other three, which share the engine, at a coarse one
    for _, name in MECHS do
        for clip in Maint.clips do
            if not Lib.fits(name, clip) then continue end
            local n = 0
            for _, rate in if name ~= "Gipsy" then { 15 } else { 30, function() n += 1 return if n % 11 == 0 then 0.4 else 0.02 end } do
                local worst, last = 0, nil
                local list, L, bay = Lib.bay(name, clip, rate, function(_, _, pose, b)
                    for j, cf in pose do
                        if cf.X ~= cf.X then worst = 1e9 end
                    end
                    if b.reactor ~= b.reactor or b.reactor < 0 then worst = 1e9 end
                    last = b.camera or last
                end)
                check(worst == 0, `{name} {clip}: not a number`)
                check(#list == #Maint.clips[clip].events + 1 and list[#list][1] == "Cleanup", `{name} {clip}: {#list} events, wanted {#Maint.clips[clip].events + 1}`)
                for i, e in Maint.clips[clip].events do
                    check(list[i] and list[i][1] == e[2], `{name} {clip}: event {i} is {list[i] and list[i][1]}, wanted {e[2]}`)
                end
                check(last ~= nil and Maint.cameras[last] ~= nil, `{name} {clip}: has a camera`)
                check(Maint.clips[clip].stay or next(L.panels) == nil, `{name} {clip}: armour is back`)
                bay:Destroy()
            end
        end
    end
end
if part == "all" or part == "skip" then
    local Maint = Lib.maint()
    -- skip at many moments, twice
    local Loco = Lib.load("HeavyLocomotion")
    local Styles = Lib.load("MechStyles", { CreatureLocomotion = {} })
    for clip, c in Maint.clips do
        local who = string.match(clip, "^(%a+)_") or "Gipsy"
        for k = 0, 10 do
            local list = {}
            local L = Loco.new(Lib.spec(who), Styles[who], Lib.scale, 0, 0, 0)
            local bay = Maint.new(L, function(e) table.insert(list, e) end)
            bay:play(clip)
            local stop = c.long * k / 11
            while bay.t < stop do
                bay:step(1 / 10)
                L:step(1 / 10, { x = 0, z = 0, yaw = 0 })
            end
            bay:Skip()
            bay:Skip()
            check(list[#list] == "Cleanup" and list[#list - 1] == "Skip" and bay.clip == nil, `{clip} skipped at {stop}: ends {list[#list - 1]}, {list[#list]}`)
            local before = #list
            for _ = 1, 6 do bay:step(1 / 5) L:step(1 / 5, { x = 0, z = 0, yaw = 0 }) end
            check(#list == before, `{clip} skipped at {stop}: silent afterwards`)
            bay:Reset()
            check(next(L.panels) == nil and L.action == nil and bay.reactor == 1, `{clip} skipped at {stop}: reset`)
        end
    end
    -- hurt parts: a limp still plants its feet
    local r = { slide = 0 }
    local function limp(_, L) L.hurt.R, L.hurt.ArmR = 1, 1 end
    r = Lib.measure("Gipsy", "walk", 60, nil, limp)
    -- 7 s on the way; since 0.9.0 a wounded leg takes 1.3 to 1.8 s a step (directive 04), so four or five and never the six of a sound one
    check(r.slide < 0.02 and not r.nan and r.steps >= 4 and r.steps <= 5, `limp: slide {r.slide}, steps {r.steps}`)
    -- the count alone would pass a leg that rushes two steps and then stands: each step has its own time.
    -- Whole steps only, from one landing to the next: the first landing has no beginning, and the last one is cut short by the end of the walk.
    local function whole(at)
        local gaps, odd = {}, nil
        for i = 2, #at - 1 do
            local long = at[i] - at[i - 1]
            table.insert(gaps, long)
            if long < 1.2 or long > 1.9 then odd = long end -- 1.3 to 1.8 s, and a tenth for the frame it is seen in
        end
        return gaps, odd
    end
    local gaps, odd = whole(r.stepAt)
    check(#gaps >= 2 and not odd, `limp: a step of {odd} s among {#gaps}`)
    local _, rush = whole({ 1, 1.3, 4, 5.5, 7 }) -- five steps as well: the count alone lets this one through
    check(rush ~= nil, "limp: a leg that rushes and then stands is not seen")
    if #gaps > 0 then print("limp, seconds a step: " .. table.concat((function() local l = {} for i, v in gaps do l[i] = string.format("%.2f", v) end return l end)(), " ")) end
end
if part == "all" or part == "proof" then
    -- broken on purpose: each measure has to see its own fault
    local r = Lib.measure("Gipsy", "walk", 60, nil, function(_, L, pose) for _, q in L.limbs do pose[q.foot] = pose[q.foot] + V(L.clock % 1 * 0.2, 0, 0) end end)
    check(r.slide > 0.05, "proof: a sliding foot is seen")
    r = Lib.measure("Gipsy", "walk", 60, nil, function(_, L, pose) for _, q in L.limbs do pose[q.foot] = pose[q.foot] - V(0, 0.3, 0) end end)
    check(r.under > 0.2, "proof: a sole under the ground is seen")
    r = Lib.measure("Gipsy", "walk", 60, nil, function(_, L, pose) for _, q in L.limbs do pose[q.knee] = pose[q.knee] + pose.Pelvis.LookVector * -6 end end)
    check(r.knee < -0.5 and r.stretch > 0.5, "proof: a knee the wrong way and a longer leg are seen")
    r = Lib.measure("Gipsy", "walk", 60, nil, function(t, _, pose) if t > 3 and t < 3.02 then pose.Hand_L = pose.Hand_L + V(0, 9, 0) end end)
    check(r.peak > 300, "proof: a jump of one frame is seen")
end
print(`mech050 motion {part}: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
