-- lune: the plan of a repair, the plan before a match, and the real Host with pilots who watch, skip, leave or never answer. Simulated, no network.
math.randomseed(11)
local Stage = require("./rc_stage")
local fs, luau = require("@lune/fs"), require("@lune/luau")
local good, bad = 0, 0
local function check(ok, what)
    if ok then good += 1 else bad += 1 print("WRONG  " .. what) end
end
local function load(path) return luau.load(luau.compile(fs.readFile(path)), { debugName = path, environment = { math = math, table = table, ipairs = ipairs, pairs = pairs, type = type } })() end
local Plan, Prep = load("src/client/RepairPlan.luau"), load("src/shared/PrepPlan.luau")
-- ---- the repair: each job has its six steps in order, a wound only heals, all is mended before the end ----
local works = { "ChestArmor", "Shoulder", "Arm", "Leg", "Reactor", "Cooling", "Weapon", "Head", "MissingPart", "Light" }
for _, w in works do
    local d = Plan.work[w]
    check(d and #d.steps == 6 and #d.crew == 2 and #d.act == 2, `{w}: a procedure with six steps and two people`)
end
for n = 1, 7 do
    local jobs, at = {}, 0
    for i = 1, n do
        local aside = i > 5
        table.insert(jobs, { Part = "P" .. i, Work = works[i], Severity = 2, Start = if aside then 0 else at, Seconds = if aside then 20 else 20 / math.min(n, 5), Aside = aside or nil })
        if not aside then at += 20 / math.min(n, 5) end
    end
    local snap = { RepairRequirements = { Jobs = jobs, Seconds = 20 }, PartDamage = {} }
    local seen, order, last = {}, 0, {}
    for t = -5, 21, 0.05 do
        local r = Plan.at(snap, t)
        if r.current then
            if not seen[r.index] then seen[r.index] = {} end
            check(r.index >= order, "jobs come one after the other")
            order = r.index
            local s = seen[r.index]
            if s[#s] ~= r.stepIndex then table.insert(s, r.stepIndex) end
        end
        for part, h in r.heal do
            if h < (last[part] or 0) - 1e-9 then check(false, `{part} got worse during the repair`) end
            last[part] = h
        end
        if t < 0 then check(next(r.heal) == nil, "nothing is mended before the crew begins") end
    end
    for i = 1, math.min(n, 5) do check(seen[i] and table.concat(seen[i]) == "123456", `job {i} of {n}: steps {seen[i] and table.concat(seen[i])}`) end
    for i = 1, n do check(last["P" .. i] == 1, `job {i} of {n} is whole at the end`) end
end
-- ---- the plan before a match ----
for frame = 1, 4 do
    local full, short, glance = Prep.long("Full", frame), Prep.long("Short", frame), Prep.long("Rematch", frame)
    check(full >= 22 and full <= 40 and short >= 8 and short <= 12 and glance >= 3 and glance <= 5, `frame {frame}: {full}, {short}, {glance} s`)
    for _, kind in { "Full", "Short", "Rematch" } do
        local was, t = "", 0
        while true do
            local name, k = Prep.at(kind, frame, t)
            check(k >= 0 and k <= 1, "share of a phase")
            if name ~= was then was = name end
            if name == "Done" then break end
            t += 0.05
        end
        check(math.abs(t - Prep.long(kind, frame)) < 0.06, `{kind} {frame} ends at {t}`)
    end
end
-- ---- the real server ----
local function world(ids)
    local S = Stage.server()
    local pilots = {}
    for _, id in ids do
        local p = S.join(id)
        p.receive = function(d) p.data = Stage.copy(d) end
        table.insert(pilots, p)
    end
    function S.run(seconds, each)
        for _ = 1, math.ceil(seconds * 30) do
            S.beat(1 / 30)
            if each then each() end
        end
    end
    S.run(0.5)
    return S, table.unpack(pilots)
end
do -- nobody asked: as ever
    local S, a = world({ 1 })
    S.send(a, "Join")
    S.run(1)
    check(a.data.s ~= nil and a.data.prep == nil, "an old client starts at once")
end
do -- the whole of it, then the match
    local S, a = world({ 1 })
    S.send(a, "Join", 3)
    S.run(3)
    local p = a.data.prep
    check(a.data.s == nil and p and p.kind == "Full" and p.robot == a.data.frame and p.map == S.C.map[a.data.contract] and p.mission == a.data.contract, "the plan names the real map, mission and machine")
    check(p and math.abs(p.at - 2.5) < 0.6 and p.of == 1 and p.partner == nil, "time runs on the server")
    S.run(Prep.long("Full", 1) - 4)
    check(a.data.s == nil, "not before its end")
    S.run(3)
    check(a.data.s ~= nil and a.data.prep == nil, "then the match")
end
do -- skip, and cancel
    local S, a = world({ 1 })
    S.send(a, "Join", 3)
    S.run(1.5)
    S.send(a, "Prep", 1)
    S.run(0.5)
    check(a.data.s ~= nil, "skip starts the match")
    local T, b = world({ 1 })
    T.send(b, "Join", 3)
    T.run(1.5)
    T.send(b, "Unready")
    T.run(1.5)
    check(b.data.s == nil and b.data.prep == nil and not b.data.ready, "cancel brings back the lobby")
    T.send(b, "Frame")
    T.run(0.5)
    check(b.data.frame == 2, "and the lobby works")
    T.send(b, "Join", 2)
    T.run(2)
    check(b.data.prep and b.data.prep.kind == "Short" and b.data.prep.robot == 2, "a new start has a new plan")
end
do -- two pilots, two wishes: the one who skips waits, both start at the same moment
    local S, a, b = world({ 1, 2 })
    S.send(a, "Seat")
    S.send(b, "Seat")
    S.send(b, "Seat")
    S.run(0.3)
    S.send(a, "Join", 3)
    S.send(b, "Join", 3)
    S.run(8)
    check(a.data.prep and a.data.prep.partner ~= nil and a.data.prep.mate == "Sync", "the partner is known")
    S.send(b, "Prep", 1)
    S.run(0.5)
    check(b.data.s == nil and b.data.prep.wait == true and b.data.prep.done == 1 and b.data.prep.of == 2, "who skips waits for the other")
    check(a.data.prep.mate == "Done" and a.data.prep.wait == false, "the other sees it")
    local first = {}
    S.run(Prep.long("Full", 1), function()
        if a.data.s and not first.a then first.a = a.data.s.t end
        if b.data.s and not first.b then first.b = b.data.s.t end
    end)
    check(first.a and first.b and math.abs(first.a - first.b) < 0.01, "nobody fights earlier")
    check(a.data.dual == true or a.data.seat ~= "Solo", "and they share the machine")
end
do -- the partner goes away in the middle; the other is not held
    local S, a, b = world({ 1, 2 })
    S.send(a, "Seat")
    S.send(b, "Seat")
    S.send(b, "Seat")
    S.run(0.3)
    S.send(a, "Join", 2)
    S.send(b, "Join", 3)
    S.run(8)
    S.leave(b)
    S.run(0.4)
    check(a.data.prep and a.data.prep.mate == "Lost", "a lost partner is told")
    S.run(12)
    check(a.data.s ~= nil, "and the match starts all the same")
end
do -- broken values
    for _, v in { -1, 4, 1e9, 2.5 } do
        local S, a = world({ 1 })
        S.send(a, "Join", v)
        S.run(1.2)
        check(a.data.s ~= nil, `Join {v} starts like an old client`)
    end
    local N, n = world({ 1 })
    N.send(n, "Join", 0 / 0)
    N.run(1.2)
    check(n.data.s == nil and not n.data.ready, "a value that is no number is refused as every such packet is")
    local S, a = world({ 1 })
    S.send(a, "Prep", 1)
    S.run(0.5)
    check(a.data.s == nil and a.data.prep == nil, "Prep without a start does nothing")
end
print(`hangar050: {good} of {good + bad} right`)
if bad > 0 then require("@lune/process").exit(1) end
