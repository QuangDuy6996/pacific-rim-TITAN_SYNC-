-- Saved options, migration on sample data, session lease and bounded receipts.
local C = require("../src/shared/Config")
local I = require("../src/server/Inventory")
local Rec = require("../src/server/Record")(C, I)

local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in a do
        if not same(v, b[k]) then
            return false
        end
    end
    for k in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end
-- A record exactly as Alpha 0.2 wrote it.
local function sample()
    return {
        schemaVersion = 1, credits = 640, scrap = 51, wins = 4, solo = 3, weekly = 2, week = 2900,
        bonds = { ["77"] = 1 }, mastery = { 1, 3, 0, 0, 0, 0 }, codex = { true, true },
        receipts = { m1 = true, m2 = true },
        legacy = { { win = true, route = "Pump", wave = 5 } },
        items = {
            { uid = "a", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 },
            { uid = "b", tier = 3, grade = 5, trait = true, origin = "Bound", rerolls = 2, version = 4, equipped = true },
            { uid = "a", tier = 6, grade = 5, trait = true, origin = "Earned", rerolls = 0, version = 1 },
            { uid = "c", tier = 99, grade = 1, origin = "Earned", rerolls = 0, version = 1 },
        },
        tint = 3,
    }
end
do
    local old = sample()
    local p, why = Rec.migrate(old)
    assert(p and why == "" and same(old, sample()), "migration edited its input")
    assert(p.schemaVersion == I.schema and p.credits == 640 and p.mastery[2] == 3 and p.tint == 3)
    assert(#p.items == 2 and #p.aside == 2, "bad items must be set aside, not deleted")
    assert(same(Rec.migrate(p), p), "migrating twice changed something")
    -- A payment from before the conversion still cannot be repeated.
    assert(I.apply(p, { id = "m1", kind = "Recycle", idx = 1, uid = "a", at = 5 }) == "Đã xử lý" and #p.items == 2)
    for _, bad in { "text", 5, {}, { schemaVersion = "1" }, { schemaVersion = I.schema + 1 }, { schemaVersion = 0 } } do
        assert(Rec.migrate(bad) == nil)
    end
    local broken = Rec.migrate(sample())
    broken.credits = 0 / 0
    assert(Rec.migrate(broken) == nil)
    print("PASS migration keeps every value, sets bad items aside and is repeatable")
end
do
    -- Unreadable or newer data is never overwritten by a blank record.
    for _, bad in { { schemaVersion = 9, credits = 5 }, { credits = 5 } } do
        local db = Rec.memory()
        db.mem["pilot:1"] = Rec.deep(bad)
        local p = Rec.open(db, 1, "S1", "t1", 100)
        assert(p == nil and same(db.mem["pilot:1"], bad))
        assert(Rec.change(db, 1, "t1", 100, function(x)
            x.credits = 0
        end) == nil and same(db.mem["pilot:1"], bad))
    end
    local db = Rec.memory()
    db.mem["pilot:1"] = sample()
    assert(Rec.open(db, 1, "S1", "t1", 100))
    assert(same(db.mem["backup:1:1"], sample()), "old shape must be backed up first")
    db.mem["backup:1:1"].credits = 1
    Rec.open(db, 1, "S1", "t2", 101)
    assert(db.mem["backup:1:1"].credits == 1, "backup is written once")
    print("PASS unknown data stays untouched and old data is backed up")
end
do
    local db = Rec.memory()
    assert(Rec.open(db, 1, "S1", "t1", 100))
    local function pay(token, id, now)
        return Rec.change(db, 1, token, now, function(p)
            return I.apply(p, { id = id, kind = "Craft", at = now })
        end)
    end
    local p, why = Rec.open(db, 1, "S2", "t2", 150)
    assert(p == nil and why == "Hồ sơ đang mở ở máy chủ khác")
    assert(pay("t1", "x", 200), "owner renews by writing")
    assert(not Rec.open(db, 1, "S2", "t2", 340), "renewal must extend the lease")
    -- S1 dies. S2 takes over, then S1 wakes up with a slow clock and tries to write.
    assert(Rec.open(db, 1, "S2", "t2", 351))
    local before = db.read("pilot:1")
    assert(not pay("t1", "y", 201) and same(db.mem["pilot:1"], before), "zombie server wrote")
    Rec.close(db, 1, "t1", {})
    assert(same(db.mem["pilot:1"], before), "zombie server released a lease it lost")
    assert(before.fence == 2)
    Rec.close(db, 1, "t2", { role = 3 })
    local again = Rec.open(db, 1, "S3", "t3", 352)
    assert(again and again.prefs.role == 3, "clean close must free the record at once")
    print("PASS session lease: takeover, zombie server, clean handover")
end
do
    -- Write lands but the answer is lost, then the caller repeats it.
    local db = Rec.memory()
    Rec.open(db, 1, "S1", "t1", 0)
    local real, lose = db.update, true
    db.update = function(k, fn)
        local v = real(k, fn)
        if lose then
            lose = false
            error("timeout after write")
        end
        return v
    end
    local event = { kind = "Result", id = "m", at = 10, win = true, bonus = 1, week = 1, foe = 1, frame = 1, route = "", wave = 5,
        item = { uid = "i", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 } }
    local function pay()
        return Rec.change(db, 1, "t1", 10, function(p)
            return I.apply(p, event)
        end)
    end
    assert(not pcall(pay))
    local p = pay()
    assert(p.credits == 130 and #p.items == 1, "lost answer paid twice")
    print("PASS lost responses never pay twice")
end
do
    local p = I.new()
    p.credits, p.scrap = 1e6, 1e6
    for i = 1, 1000 do
        I.receipt(p, "r" .. i, i)
    end
    local n = 0
    for _ in p.receipts do
        n += 1
    end
    assert(n == I.receipts and p.floor == 1000 - I.receipts)
    -- Every one of the thousand is still refused, remembered or not.
    for i = 1, 1000 do
        I.apply(p, { id = "r" .. i, kind = "Craft", at = i })
    end
    assert(#p.items == 0)
    I.apply(p, { id = "new", kind = "Craft", at = 1001 })
    assert(#p.items == 1)
    local old = sample()
    for i = 1, 5000 do
        old.receipts["z" .. i] = true
    end
    n = 0
    for _ in Rec.migrate(old).receipts do
        n += 1
    end
    assert(n == I.receipts)
    print("PASS receipts stay bounded without reopening old payments")
end
do
    local d = Rec.prefs(nil)
    assert(#d.binds == 15 and d.subtitles == 1 and d.lite == 1 and d.scale == 2)
    assert(same(Rec.prefs(d), d))
    local x = Rec.prefs({ scale = 9, lang = 0 / 0, hold = "1", frame = 77, kit = 63, role = -1, pref = "Pilot", binds = { 1, 2 } })
    assert(same(x, d), "junk must fall back to defaults")
    assert(Rec.setOption(d, 6, 3) and d.scale == 3 and not Rec.setOption(d, 6, 4) and not Rec.setOption(d, 6, 0) and not Rec.setOption(d, 99, 1) and not Rec.setOption(d, 1, 0.5))
    assert(Rec.setBind(d, 1, 112) and d.binds[1] == 112)
    assert(Rec.setBind(d, 2, 112) and d.binds[2] == 112 and d.binds[1] == 304, "taken key should swap")
    assert(not Rec.setBind(d, 1, 103) and not Rec.setBind(d, 1.5, 112) and not Rec.setBind(d, 16, 112) and not Rec.setBind(d, 1, 1 / 0))
    assert(same(Rec.prefs(d).binds, d.binds))
    assert(Rec.setBind(d, 0, 0) and same(d.binds, Rec.binds))
    print("PASS saved options accept only known values")
end
