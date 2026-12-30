-- Progress: experience, weekly tasks, achievements, crafting, research, repair quotes. luau tests/economy/progress.luau
local C = require("../../src/shared/Config")
local I = require("../../src/server/Inventory")
local Rec = require("../../src/server/Record")(C, I)
local G = require("../../src/server/Progress")(I)
local BD = require("../../src/server/BattleDamage")(require("../../src/shared/MechParts"))
local function show(v: any): string -- the whole value as text, keys in order
    if type(v) ~= "table" then return type(v) .. ":" .. tostring(v) end
    local keys = {}
    for k in v do table.insert(keys, k) end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for i, k in keys do keys[i] = tostring(k) .. "=" .. show(v[k]) end
    return "{" .. table.concat(keys, ",") .. "}"
end
local MONDAY = 1798416000 -- 2026-12-28 00:00:00 UTC
local function match(id, at, patch: any?)
    local e: any = { id = id, at = at, kind = "Progress", win = true, side = false, seconds = 600, tier = 1, breaks = 4, parries = 2, aid = 1 }
    for k, v in patch or {} do e[k] = v end
    return e
end
local n = 0
local function test(name, fn) fn() n += 1 print("PASS " .. name) end

test("week turns on Monday 00:00 UTC, in both directions of the clock", function()
    assert(os.date("!%A %H:%M", MONDAY) == "Monday 00:00")
    local w = G.weekOf(MONDAY)
    assert(G.weekOf(MONDAY - 1) == w - 1 and G.weekOf(MONDAY + 604799) == w and G.weekOf(MONDAY + 604800) == w + 1)
    for k = w, w + 11 do
        local seen = {}
        for _, t in G.open(k) do assert(not seen[t[1]]) seen[t[1]] = true end
    end
    local p = I.new()
    assert(G.apply(p, match("a", MONDAY - 1)) and p.progress.weekly.matches == 1)
    assert(G.apply(p, match("b", MONDAY)) and p.progress.weekly.matches == 1 and p.progress.week == w and p.progress.total.matches == 2)
    assert(G.apply(p, match("late", MONDAY - 5)) and p.progress.weekly.matches == 1 and p.progress.week == w, "a late result must not touch the new week")
end)
test("a result counts once: same event, lost response, another payload", function()
    local p = I.new()
    assert(G.apply(p, match("m/1", MONDAY)))
    local before = show(p)
    for _, e in { match("m/1", MONDAY), match("m/1", MONDAY + 9, { breaks = 1000 }) } do
        local ok, why = G.apply(p, e)
        assert(not ok and why == "Đã xử lý" and show(p) == before)
    end
    assert(p.credits == 0 and p.scrap == 0, "experience never touches the pay of the match")
end)
test("weekly tasks and achievements pay once", function()
    local p, w = I.new(), G.weekOf(MONDAY)
    for i = 1, 40 do assert(G.apply(p, match("m/" .. i, MONDAY + i, { breaks = 5 }))) end
    local want = 40 * G.xp(match("", 0))
    for _, t in G.open(w) do assert(p.progress.claimed[t[1]], t[1]) want += t[4] end
    for _, f in G.feats do if p.progress.total[f[2]] >= f[3] then assert(p.progress.feats[f[1]]) want += f[4] end end
    assert(p.progress.xp == want, p.progress.xp .. " / " .. want)
end)
test("levels: borders and the top", function()
    assert(G.level(0) == 1 and G.level(199) == 1 and G.level(200) == 2 and G.level(439) == 2 and G.level(440) == 3)
    local last = 0
    for xp = 0, 70000, 50 do local l = G.level(xp) assert(l >= last and l <= G.top) last = l end
    assert(last == G.top and G.level(1e12) == G.top)
    assert(G.xp(match("", 0, { seconds = 7200 })) == G.xp(match("", 0, { seconds = 1200 })), "standing still past 20 minutes earns nothing")
end)
test("crafting and research: exact price, short by one, cancel gives back once", function()
    local p = I.new()
    assert(G.apply(p, match("m", MONDAY)))
    local g = p.progress
    p.credits, p.scrap, g.materials.Alloy, g.materials.Plasma = 240, 30, 12, 3
    local before = show(p)
    assert(not G.apply(p, { id = "c", at = MONDAY, kind = "Make", key = "EpicCore" }) and show(p) == before)
    g.materials.Plasma = 4
    assert(G.apply(p, { id = "c", at = MONDAY, kind = "Make", key = "EpicCore" }))
    assert(p.credits == 0 and p.scrap == 0 and g.materials.Alloy == 0 and g.materials.Plasma == 0 and #p.items == 1 and p.items[1].origin == "Bound")
    assert(Rec.check(p) == nil)
    p.credits, g.materials.Alloy = 150, 8
    before = show({ p.credits, g.materials })
    assert(G.apply(p, { id = "s1", at = MONDAY, kind = "Study", key = "MarkingsA" }) and p.credits == 0 and g.materials.Alloy == 0)
    assert(G.apply(p, { id = "x1", at = MONDAY, kind = "Cancel", key = "MarkingsA" }) and show({ p.credits, g.materials }) == before)
    assert(not G.apply(p, { id = "x2", at = MONDAY, kind = "Cancel", key = "MarkingsA" }) and show({ p.credits, g.materials }) == before)
    assert(G.apply(p, { id = "s2", at = MONDAY, kind = "Study", key = "MarkingsA" }))
    assert(not G.apply(p, { id = "s3", at = MONDAY, kind = "Study", key = "KaijuFiles" }), "one at a time")
    for i = 1, 3 do assert(G.apply(p, match("r" .. i, MONDAY))) end
    assert(g.research.MarkingsA.left == 0 and not G.apply(p, { id = "x3", at = MONDAY, kind = "Cancel", key = "MarkingsA" }))
    while #p.items < 80 do table.insert(p.items, table.clone(p.items[1])) end
    p.credits, p.scrap, g.materials.Alloy, g.materials.Plasma = 999, 999, 99, 99
    before = show(p)
    assert(not G.apply(p, { id = "full", at = MONDAY, kind = "Make", key = "EpicCore" }) and show(p) == before)
end)
test("20 000 broken events: refused and nothing changed", function()
    local p = I.new()
    math.randomseed(90)
    assert(G.apply(p, match("m", MONDAY)))
    p.credits, p.scrap = 5000, 5000
    local junk: { any } = { 0 / 0, math.huge, -math.huge, -1, 0.5, "x", "", {}, false, 1e300, "__index", "scrap" }
    local keys = { "id", "at", "kind", "win", "side", "seconds", "tier", "breaks", "parries", "aid", "key" }
    local good = 0
    for i = 1, 20000 do
        local e = match("f/" .. i, MONDAY + i)
        e.kind = ({ "Progress", "Make", "Study", "Cancel" })[math.random(4)]
        e.key = ({ "EpicCore", "Plasma", "MarkingsA", "nothing" })[math.random(4)]
        for _ = 1, math.random(3) do e[keys[math.random(#keys)]] = junk[math.random(#junk)] end
        local before = show(p)
        local ok = G.apply(p, e)
        if ok then good += 1 else assert(show(p) == before, "half written " .. i) end
        assert(p.credits >= 0 and p.scrap >= 0 and G.read(p), "broken record " .. i)
        for _, m in G.materials do assert(p.progress.materials[m] >= 0) end
    end
    assert(good > 100 and good < 19000, good)
    for _, e in { false, 5, "x", {} } :: { any } do assert(not G.apply(p, e)) end
end)
test("one write with the pay of the match: stored together or not at all", function()
    local db, now = Rec.memory(), MONDAY
    assert(Rec.open(db, 5, "A", "t1", now))
    local pay = { id = "m/5", at = now, kind = "Result", win = true, week = 1, frame = 1, bonus = 0, cap = 30, foe = 1, route = "Rail", wave = 5, item = { uid = "i", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 } }
    local function both(p, fail)
        local why = I.apply(p, pay)
        G.apply(p, match("m/5", now))
        if fail then error("the server stops here") end
        return why
    end
    local before = show(db.mem["pilot:5"])
    assert(not pcall(function() Rec.change(db, 5, "t1", now, function(p) return both(p, true) end) end) and show(db.mem["pilot:5"]) == before, "rollback")
    for _ = 1, 3 do Rec.change(db, 5, "t1", now, function(p) return both(p, false) end) end
    local p = db.mem["pilot:5"]
    assert(p.credits == 120 and p.wins == 1 and p.progress.total.matches == 1)
    Rec.close(db, 5, "t1", {})
    local again = Rec.open(db, 5, "B", "t2", now + 1) -- another server
    assert(again and show(again.progress) == show(p.progress), "lost on reopening")
    assert(Rec.change(db, 5, "t1", now + 2, function(q) return both(q, false) end) == nil, "the old lease writes no more")
end)
test("old, newer and broken records", function()
    local old = Rec.migrate({ schemaVersion = 1, credits = 70, scrap = 5, wins = 2, solo = 1, weekly = 0, week = 0, items = {}, bonds = {}, mastery = { 1, 0, 0, 0, 0, 0 }, codex = {}, receipts = { a = true }, legacy = {} })
    assert(old and old.progress == nil and G.apply(old, match("n", MONDAY)) and old.credits == 70 and old.progress.total.matches == 1)
    for _, bad in { { version = 2 }, { version = "1" }, { version = 1 }, 7 } :: { any } do
        local p = I.new()
        p.progress = bad
        local before = show(p)
        assert(not G.apply(p, match("n", MONDAY)) and show(p) == before)
    end
    local p = I.new() -- the receipts stay bounded and a forgotten one is never paid again
    for i = 1, 260 do G.apply(p, match("k" .. i, MONDAY + i)) end
    local c = 0
    for _ in p.progress.receipts do c += 1 end
    assert(c == I.receipts and select(2, G.apply(p, match("k1", MONDAY + 1))) == "Yêu cầu quá cũ")
end)
test("a quote follows the damage and charges nothing", function()
    local meta = { MatchId = "q", MechId = 1, PilotIds = { 1 }, MissionId = 1, MapId = "Shanghai", MatchResult = "Win" }
    local last = -1
    for hits = 0, 12, 4 do
        local book = BD.new(7)
        for _ = 1, hits do BD.hit(book, { amount = 90, max = 600, group = "chest", attack = "Rush", x = 0, z = 9, mx = 0, mz = 0, yaw = 0 }) end
        local q = G.quote(BD.snapshot(book, meta))
        assert(q.due == 0 and q.credits >= last and (hits > 0 or q.credits == 0), hits .. ": " .. q.credits)
        last = q.credits
    end
    assert(last > 0)
end)
print("RESULT progress " .. n .. " PASS")
