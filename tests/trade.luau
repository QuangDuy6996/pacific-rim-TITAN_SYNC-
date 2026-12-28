-- Exchange safety: confirmation rules, crash at every write, two servers racing.
-- A model of the store, not proof about the live service. Trading stays off by default.
local C = require("../src/shared/Config")
local I = require("../src/server/Inventory")
local J = require("../src/server/Journal")
local Rec = require("../src/server/Record")(C, I)
local T = require("../src/server/Trade")(I, J)
assert(not T.enabled and not J.enabled)

local function item(uid, tier, origin)
    return { uid = uid, tier = tier, grade = 2, trait = false, origin = origin or "Earned", rerolls = 0, version = 1 }
end
-- Three pilots, five cores. Checks after every single write that no core is usable twice.
local function world()
    local db = Rec.memory()
    local w = { db = db, all = { "a1", "a2", "b1", "b2", "c1" }, writes = 0 }
    for id, uids in { { "a1", "a2" }, { "b1", "b2" }, { "c1" } } do
        local p = Rec.open(db, id, "S1", "S1-" .. id, 0)
        for i, uid in uids do
            p.items[i] = item(uid, id)
        end
        db.mem[Rec.key(id)] = p
    end
    function w.check(final)
        local usable, held = {}, {}
        for id = 1, 3 do
            for _, v in db.mem[Rec.key(id)].items do
                if v.lock then
                    held[v.uid] = (held[v.uid] or 0) + 1
                else
                    assert(not usable[v.uid], "core usable twice: " .. v.uid)
                    usable[v.uid] = id
                end
            end
        end
        if final then
            for _, uid in w.all do
                assert(usable[uid] and not held[uid], "core lost or stuck: " .. uid)
                local r = db.mem["item:" .. uid]
                assert(not r or (r.owner == usable[uid] and not r.lock), "vault disagrees about " .. uid)
            end
            for id = 1, 3 do
                assert(not next(db.mem[Rec.key(id)].trades), "trade left open")
            end
        end
        return usable
    end
    local real = db.update
    function db.update(k, fn)
        if w.before then
            w.before(k)
        end
        local v = real(k, fn)
        if v ~= nil then
            w.writes += 1
            w.check()
            if w.after then
                w.after(k)
            end
        end
        return v
    end
    function w.side(id, server)
        return {
            id = id,
            change = function(fn)
                return Rec.change(db, id, (server or "S1") .. "-" .. id, 0, fn) ~= nil
            end,
        }
    end
    function w.item(id, i)
        return db.mem[Rec.key(id)].items[i]
    end
    return w
end

do
    local s = T.session(0)
    assert(T.confirm(s, 1, s.rev, 0) == "Cần đủ hai món")
    T.offer(s, 1, item("a", 1), 0)
    T.offer(s, 2, item("b", 2), 0)
    local rev = s.rev
    T.confirm(s, 1, rev, 1)
    T.offer(s, 2, item("c", 1), 1)
    assert(not s.ok[1] and s.rev > rev and T.confirm(s, 2, rev, 1) == "Đề nghị đã thay đổi", "swapped item kept the old yes")
    rev = s.rev
    T.confirm(s, 1, rev, 2)
    assert(T.confirm(s, 1, rev, 2) == "Chờ người kia", "one pilot must not confirm for both")
    assert(T.confirm(s, 2, rev, 2) == "Kiểm tra lần cuối")
    assert(T.confirm(s, 1, rev, 3) == "Xem lại hai món", "countdown skipped")
    T.confirm(s, 1, rev, 5)
    assert(T.confirm(s, 2, rev, 5) == "Go" and T.confirm(s, 2, rev, 5) == "Đang xử lý" and T.offer(s, 1, nil, 5) ~= "")
    print("PASS two-sided confirmation, countdown, any change clears it")
end
do
    local w = world()
    assert(T.run(w.db, "t1", w.side(1), w.side(2), w.item(1, 1), w.item(2, 1), 0) == "Commit")
    local own = w.check(true)
    assert(own.a1 == 2 and own.b1 == 1 and w.item(1, 1).uid == "b1" and w.item(1, 1).tier == 2)
    -- The same request again changes nothing. A later trade of the received core works.
    local before = w.writes
    T.run(w.db, "t1", w.side(1), w.side(2), item("a1", 1), item("b1", 2), 0)
    own = w.check(true)
    assert(own.a1 == 2 and own.b1 == 1 and w.writes - before < 12)
    assert(T.run(w.db, "t2", w.side(3), w.side(2), w.item(3, 1), w.item(2, 1), 0) == "Commit")
    assert(w.check(true).a1 == 3)
    -- Used after the trade: version moves on and it can still be traded back.
    Rec.change(w.db, 3, "S1-3", 0, function(p)
        p.credits, p.scrap = 999, 999
        return I.apply(p, { id = "eq", kind = "Equip", idx = 1, uid = "a1", at = 1 })
    end)
    assert(T.blocked(w.db.mem["pilot:3"], "a1", nil, 0) == "Tháo món trước khi đổi")
    print("PASS trade swaps both cores once, received cores trade on")
end
do
    local w = world()
    local p = w.db.mem["pilot:1"]
    p.items[1].origin = "Bound"
    assert(T.blocked(p, "a1", nil, 0) and T.blocked(p, "zz", nil, 0) and T.blocked(p, "a2", 7, 0) and not T.blocked(p, "a2", 1, 0))
    p.traded = { day = 0, n = T.daily }
    assert(T.blocked(p, "a2", 1, 0) and not T.blocked(p, "a2", 1, 86400))
    p.traded = nil
    -- Offer turned bad between the last look and the exchange: nothing moves.
    assert(T.run(w.db, "t", w.side(1), w.side(2), w.item(1, 1), w.item(2, 1), 0) == "Abort")
    assert(w.check(true).b1 == 2)
    -- A copied UUID is frozen instead of traded.
    w = world()
    local fake = item("a2", 6)
    fake.version = 50
    w.db.mem["item:a2"] = { uid = "a2", owner = 1, version = 1, history = {} }
    w.db.mem["pilot:3"].items = { fake }
    w.db.mem["pilot:1"].items = {}
    assert(T.run(w.db, "t3", w.side(3), w.side(2), fake, w.item(2, 1), 0) == "Abort")
    assert(w.db.mem["pilot:3"].items[1].lock == "quarantine" and #w.db.mem["pilot:3"].items == 1)
    print("PASS bound, equipped, stale, over-limit and copied cores never move")
end

do
    -- The journal alone must refuse a core whose owner copy was never frozen.
    local function judge(held)
        local db = Rec.memory()
        for id, uid in { "a", "b" } do
            db.mem["item:" .. uid] = { uid = uid, owner = id, version = 1, origin = "Earned", held = if id == 1 then "t" else held }
        end
        J.prepare(db, "t", { uid = "item:a", owner = 1, version = 1 }, { uid = "item:b", owner = 2, version = 1 }, true)
        return J.resume(db, "t", false), db
    end
    assert(judge("t") == "Commit" and judge(nil) == "Abort" and judge("older") == "Abort")
    -- A lock left behind by a finished trade does not brick the core.
    local w = world()
    w.db.mem["dead"] = { decision = "Abort", done = true }
    w.db.mem["item:a1"] = { uid = "a1", owner = 1, version = 1, lock = "dead", held = "dead", history = {} }
    assert(T.run(w.db, "t", w.side(1), w.side(2), w.item(1, 1), w.item(2, 1), 0) == "Commit" and w.check(true).a1 == 2)
    w = world()
    w.db.mem["busy"] = { decision = "Preparing" }
    w.db.mem["item:a1"] = { uid = "a1", owner = 1, version = 1, lock = "busy", history = {} }
    assert(T.run(w.db, "t", w.side(1), w.side(2), w.item(1, 1), w.item(2, 1), 0) == "Abort")
    print("PASS unfrozen cores are refused, dead locks are reclaimed, live ones respected")
end

-- Crash at every write, before or after it lands. A new server then recovers, itself crashing once.
do
    local clean = world()
    T.run(clean.db, "t", clean.side(1), clean.side(2), clean.item(1, 1), clean.item(2, 1), 0)
    local cases, commits = 0, 0
    for n = 1, clean.writes do
        for _, landed in { true, false } do
            for again = 0, 6 do
                local w = world()
                local count, limit = 0, n
                local function trip()
                    count += 1
                    if count == limit then
                        error("crash")
                    end
                end
                w[if landed then "after" else "before"] = trip
                pcall(T.run, w.db, "t", w.side(1), w.side(2), w.item(1, 1), w.item(2, 1), 0)
                w.after, w.before = nil, nil
                -- Leases of the dead server run out, another one opens both records.
                for id = 1, 2 do
                    assert(Rec.open(w.db, id, "S2", "S2-" .. id, 1000))
                end
                if again > 0 then
                    count, limit = 0, again
                    w.after = trip
                    pcall(T.recover, w.db, w.side(2, "S2"), w.db.mem["pilot:2"].trades)
                    w.after = nil
                end
                for _, id in { 1, 2, 1 } do
                    assert(T.recover(w.db, w.side(id, "S2"), w.db.mem[Rec.key(id)].trades) == 0, "recovery stuck")
                end
                local own = w.check(true)
                assert((own.a1 == 2) == (own.b1 == 1), "half a trade went through")
                commits += if own.a1 == 2 then 1 else 0
                cases += 1
            end
        end
    end
    assert(commits > 0 and commits < cases)
    print("PASS " .. cases .. " crash points, every trade whole or undone", commits .. " completed")
end

-- Interleaving: every store call may switch to another actor. Overlapping offers of one core,
-- salvage in between, and a second server taking over while the first is still running.
do
    local seeds, done, moved = 1500, 0, 0
    for seed = 1, seeds do
        local w = world()
        local roll = seed * 7919 % 2147483646 + 1
        local function rnd(n)
            roll = roll * 48271 % 2147483647
            return roll % n + 1
        end
        w.before = function()
            coroutine.yield()
        end
        local a1, b1, c1 = table.clone(w.item(1, 1)), table.clone(w.item(2, 1)), table.clone(w.item(3, 1))
        local jobs = {
            function()
                T.run(w.db, "t1", w.side(1), w.side(2), a1, b1, 0)
            end,
            function()
                T.run(w.db, "t2", w.side(3), w.side(1), c1, a1, 0)
            end,
            function()
                Rec.change(w.db, 2, "S1-2", 0, function(p)
                    return I.apply(p, { id = "eq", kind = "Equip", idx = 1, uid = "b1", at = 1 })
                end)
            end,
        }
        if seed % 2 == 0 then
            -- Pilot 1 reconnects elsewhere while server one is mid-trade.
            table.insert(jobs, function()
                assert(Rec.open(w.db, 1, "S2", "S2-1", 1000))
                T.recover(w.db, w.side(1, "S2"), w.db.read("pilot:1").trades)
            end)
        end
        local live = {}
        for _, f in jobs do
            table.insert(live, coroutine.create(f))
        end
        local steps = 0
        while #live > 0 do
            local i = rnd(#live)
            local ok, why = coroutine.resume(live[i])
            assert(ok, why)
            if coroutine.status(live[i]) == "dead" then
                table.remove(live, i)
            end
            steps += 1
            assert(steps < 5000)
        end
        w.before = nil
        for id = 1, 3 do
            assert(Rec.open(w.db, id, "S3", "S3-" .. id, 9000))
        end
        for _ = 1, 2 do
            for id = 1, 3 do
                T.recover(w.db, w.side(id, "S3"), w.db.mem[Rec.key(id)].trades)
            end
        end
        local ok, why = pcall(w.check, true)
        assert(ok, "seed " .. seed .. ": " .. tostring(why))
        local own = w.check(true)
        moved += if own.a1 ~= 1 then 1 else 0
        assert(own.a1 == 1 or (own.a1 == 2 and own.b1 == 1) or (own.a1 == 3 and own.c1 == 1), "seed " .. seed)
        done += 1
    end
    assert(moved > 0 and moved < done)
    print("PASS " .. done .. " racing schedules keep one owner per core", moved .. " trades completed")
end
