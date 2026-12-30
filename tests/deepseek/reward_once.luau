-- D1: reward exactly once through the real pure modules.
-- Run from repo root: luau tests/deepseek/reward_once.luau
-- The database is the in-memory fake shipped by Record.memory(); payloads use the same shape
-- Host.settle() builds at src/server/Host.server.luau:343-356. Host itself is not booted here.
local C = require("../../src/shared/Config")
local R = require("../../src/server/Reactor")(C)
local Battle = require("../../src/server/Battle")(C, R, require("../../src/server/Enemy"), require("../../src/server/Boss"), require("../../src/shared/Impact"), require("../../src/shared/Blocks"))
local I = require("../../src/server/Inventory")
local Rec = require("../../src/server/Record")(C, I)

local pass, fail = 0, 0
local function check(name, fn)
    local ok, err = xpcall(fn, debug.traceback)
    if ok then
        pass += 1
        print("PASS " .. name)
    else
        fail += 1
        print("FAIL " .. name .. "\n" .. tostring(err))
    end
end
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
local function item(uid)
    return { uid = uid, tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 }
end
local function result(id, patch)
    local e = {
        kind = "Result",
        id = id,
        win = true,
        week = 10,
        frame = 2,
        bonus = 2,
        cap = 30,
        foe = 3,
        route = "Pump",
        wave = 5,
        item = item("drop-" .. id),
    }
    for k, v in patch or {} do
        e[k] = v
    end
    return e
end
local function apply(db, pilot, token, event, now)
    return Rec.change(db, pilot, token, now, function(p)
        return I.apply(p, event)
    end)
end
local function receiptCount(p)
    local n = 0
    for _ in p.receipts do
        n += 1
    end
    return n
end
local function stable(p)
    local copy = Rec.deep(p)
    copy.session = nil
    return copy
end

check("cap thật từ Battle khớp công thức thưởng và chỉ trả một lần", function()
    local s = Battle.new({ { frame = 2, kit = 0 } }, 1, 123, 2)
    local cap = Battle.cap(s)
    assert(cap == 45, "cap thực tế phải là floor(30 * 1.5) = 45, nhận " .. tostring(cap))
    local db = Rec.memory()
    local token = "t1"
    local p = Rec.open(db, 42, "S1", token, 1000)
    assert(p and p.schemaVersion == I.schema)
    local e = result("match-A/42", { bonus = 3, cap = cap })
    local got, msg = apply(db, 42, token, e, 1005)
    assert(got and msg == "+150 CR  /  Common  C", "msg=" .. tostring(msg))
    assert(got.credits == 150 and got.scrap == 12 and got.wins == 1 and got.weekly == 1)
    assert(got.partner == nil and got.solo == 1 and got.mastery[2] == 1 and got.codex[3] == true)
    assert(#got.items == 1 and got.items[1].uid == e.item.uid)
    local snapshot = stable(got)
    for _ = 1, 25 do
        local again, why = apply(db, 42, token, e, 1006)
        assert(again and why == "Đã xử lý", "replay phải no-op: " .. tostring(why))
        assert(same(stable(again), snapshot))
    end
    assert(same(stable(db.mem["pilot:42"]), snapshot))
    assert(receiptCount(got) == 1)
end)

check("ghi thành công nhưng mất phản hồi: retry không trả lần hai", function()
    local db = Rec.memory()
    local token = "t-lost"
    assert(Rec.open(db, 7, "S1", token, 2000))
    local real = db.update
    local lose = true
    db.update = function(k, fn)
        local v = real(k, fn)
        if lose and k == "pilot:7" then
            lose = false
            error("injected timeout after write landed")
        end
        return v
    end
    local e = result("match-B/7", { bonus = 0, cap = 30 })
    local ok, err = pcall(apply, db, 7, token, e, 2004)
    assert(not ok and string.find(tostring(err), "injected timeout", 1, true), "phải ném lỗi sau khi ghi")
    assert(db.mem["pilot:7"].credits == 120, "lần ghi đầu đã thực sự vào DB giả")
    local got, why = apply(db, 7, token, e, 2005)
    assert(got and why == "Đã xử lý", "lần gửi lại phải nhận biết receipt: " .. tostring(why))
    assert(got.credits == 120 and got.scrap == 12 and got.wins == 1 and #got.items == 1)
    assert(receiptCount(got) == 1, "không được tạo receipt thứ hai")
    local again, why2 = apply(db, 7, token, e, 2006)
    assert(again and why2 == "Đã xử lý" and again.credits == 120 and same(stable(again), stable(got)))
end)

check("hồ sơ cũ được migrate, backup giữ nguyên và receipt cũ vẫn chặn", function()
    local old = {
        schemaVersion = 1,
        credits = 640,
        scrap = 51,
        wins = 4,
        solo = 3,
        weekly = 2,
        week = 2900,
        bonds = { ["77"] = 1 },
        mastery = { 1, 3, 0, 0, 0, 0 },
        codex = { true, true },
        receipts = { legacyWin = true },
        legacy = { { win = true, route = "Pump", wave = 5 } },
        items = {
            { uid = "a", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 },
            { uid = "b", tier = 3, grade = 5, trait = true, origin = "Bound", rerolls = 2, version = 4, equipped = true },
            { uid = "a", tier = 6, grade = 5, trait = true, origin = "Earned", rerolls = 0, version = 1 },
        },
        tint = 3,
    }
    local original = Rec.deep(old)
    local db = Rec.memory()
    db.mem["pilot:99"] = Rec.deep(old)
    local token = "t-old"
    local p = Rec.open(db, 99, "S1", token, 3000)
    assert(p and p.schemaVersion == I.schema and p.credits == 640 and #p.items == 2 and #p.aside == 1)
    assert(same(db.mem["backup:1:99"], original), "backup phải giữ bản cũ nguyên vẹn")
    assert(same(old, original), "migrate không được sửa bảng đầu vào")
    local oldPay = result("legacyWin", { at = 3001 })
    local unchanged, oldWhy = apply(db, 99, token, oldPay, 3001)
    assert(oldWhy == "Đã xử lý" and same(stable(unchanged), stable(p)), "receipt cũ phải chặn")
    local e = result("post-migrate/99", { at = 3002, bonus = 2 })
    local got, msg = apply(db, 99, token, e, 3002)
    assert(got and msg == "+140 CR  /  Common  C", "msg=" .. tostring(msg))
    assert(got.credits == 780 and got.scrap == 88, "640+140 CR; 51+12+25 mốc win thứ 3")
    assert(got.wins == 5 and got.weekly == 3 and got.solo == 4 and #got.items == 3)
    local dup, dupWhy = apply(db, 99, token, e, 3003)
    assert(dup and dupWhy == "Đã xử lý" and same(stable(dup), stable(got)))
    assert(same(db.mem["backup:1:99"], original))
end)

check("dữ liệu không đọc được hoặc schema mới hơn không bị ghi đè", function()
    for _, bad in { { schemaVersion = 99, credits = 5 }, { credits = 5 }, "not-a-table" } do
        local db = Rec.memory()
        db.mem["pilot:5"] = Rec.deep(bad)
        local before = Rec.deep(db.mem["pilot:5"])
        local p, why = Rec.open(db, 5, "S1", "t", 4000)
        assert(p == nil and type(why) == "string" and #why > 0)
        assert(same(db.mem["pilot:5"], before))
        local got = Rec.change(db, 5, "t", 4000, function(x)
            x.credits = 0
            return "hacked"
        end)
        assert(got == nil and same(db.mem["pilot:5"], before))
    end
end)

check("hai phiên tranh lease, phiên cũ bị khóa, reconnect không trả lại", function()
    local db = Rec.memory()
    assert(Rec.open(db, 7, "S1", "t1", 1000))
    local denied, why = Rec.open(db, 7, "S2", "t2", 1050)
    assert(denied == nil and why == "Hồ sơ đang mở ở máy chủ khác")
    local e1 = result("lease-1/7", { bonus = 0, cap = 30 })
    local p1, m1 = apply(db, 7, "t1", e1, 1050)
    assert(p1 and m1 == "+120 CR  /  Common  C" and p1.fence == 1)
    assert(Rec.open(db, 7, "S2", "t2", 1100) == nil, "S1 vừa gia hạn lease tới 1200")
    -- S1 im lặng quá 150 s. S2 tiếp quản, token đổi; S1 sống dậy với token cũ.
    local p2 = Rec.open(db, 7, "S2", "t2", 1201)
    assert(p2 and p2.fence == 2)
    local before = Rec.deep(db.mem["pilot:7"])
    local e2 = result("lease-2/7", { bonus = 1, cap = 30 })
    local zombie, zombieWhy = apply(db, 7, "t1", e2, 1202)
    assert(zombie == nil and zombieWhy == "Mất quyền ghi hồ sơ" and same(db.mem["pilot:7"], before))
    Rec.close(db, 7, "t1", {})
    assert(same(db.mem["pilot:7"], before), "token cũ không được đóng lease của S2")
    local paid, msg = apply(db, 7, "t2", e2, 1203)
    assert(paid and msg == "+130 CR  /  Common  C", "msg=" .. tostring(msg))
    local after = Rec.deep(paid)
    local dup, dupWhy = apply(db, 7, "t2", e2, 1204)
    assert(dup and dupWhy == "Đã xử lý" and same(stable(dup), stable(paid)))
    -- Đóng sạch rồi mở lại (reconnect) với lease/token mới.
    Rec.close(db, 7, "t2", {})
    local p3 = Rec.open(db, 7, "S3", "t3", 1210)
    assert(p3 and p3.fence == 3 and p3.credits == 250 and p3.session.token == "t3")
    local replay, replayWhy = apply(db, 7, "t3", e2, 1211)
    assert(replay and replayWhy == "Đã xử lý" and replay.credits == 250 and same(stable(replay), stable(p3)))
    local e3 = result("lease-3/7", { win = false, bonus = 9, cap = 30, week = 11 })
    local loss, lossMsg = apply(db, 7, "t3", e3, 1212)
    assert(loss and lossMsg == "+20 CR", "msg=" .. tostring(lossMsg))
    assert(loss.credits == 270 and loss.scrap == 27 and loss.wins == 2 and loss.weekly == 0 and loss.week == 11)
    assert(same(db.mem["pilot:7"], loss))
    assert(after.credits == 250)
end)

check("sai người chơi hoặc sai token không thể động vào hồ sơ khác", function()
    local db = Rec.memory()
    assert(Rec.open(db, 11, "S1", "t11", 5000))
    assert(Rec.open(db, 12, "S1", "t12", 5000))
    local p11 = apply(db, 11, "t11", result("mine/11", { bonus = 0, cap = 30 }), 5001)
    assert(p11 and p11.credits == 120)
    local before12 = Rec.deep(db.mem["pilot:12"])
    -- Token của pilot 11 gọi vào key pilot 12.
    local crossed, crossWhy = apply(db, 12, "t11", result("stolen/12", { bonus = 0, cap = 30 }), 5002)
    assert(crossed == nil and crossWhy == "Mất quyền ghi hồ sơ" and same(db.mem["pilot:12"], before12))
    -- Token của pilot 12 gọi vào key pilot 11.
    local before11 = Rec.deep(db.mem["pilot:11"])
    local reverse, reverseWhy = apply(db, 11, "t12", result("stolen/11", { bonus = 0, cap = 30 }), 5003)
    assert(reverse == nil and reverseWhy == "Mất quyền ghi hồ sơ" and same(db.mem["pilot:11"], before11))
    -- Token rác cũng không thể.
    local junk = apply(db, 11, "not-a-token", result("junk/11", { bonus = 0, cap = 30 }), 5004)
    assert(junk == nil and same(db.mem["pilot:11"], before11))
    -- Chỉ chủ sở hữu hợp lệ tiếp tục ghi được.
    local p12 = apply(db, 12, "t12", result("mine/12", { bonus = 0, cap = 30 }), 5005)
    assert(p12 and p12.credits == 120 and db.mem["pilot:11"].credits == 120)
end)

check("biên thưởng hợp lệ, thua, mốc tuần 3 và receipt trùng với payload khác", function()
    local db = Rec.memory()
    assert(Rec.open(db, 21, "S1", "t21", 6000))
    local p = Rec.open(db, 21, "S1", "t22", 6001) -- second token replaces session while same server
    assert(p and p.session.token == "t22")
    local function pay(e, now)
        return apply(db, 21, "t22", e, now)
    end
    local got, msg = pay(result("edge/1", { bonus = 4, cap = 40, item = item("x1") }), 6002)
    assert(got and msg == "+160 CR  /  Common  C" and got.credits == 160, "bonus chạm trần")
    got, msg = pay(result("edge/2", { bonus = 99, cap = 40, item = item("x2") }), 6003)
    assert(got and msg == "+160 CR  /  Common  C" and got.credits == 320, "bonus vượt trần bị kẹp")
    assert(got.scrap == 24 and got.weekly == 2)
    got, msg = pay(result("edge/3", { bonus = 0, cap = 30, item = item("x3") }), 6004)
    assert(got and got.credits == 440 and got.scrap == 61 and got.weekly == 3, "win 3 phải +12+25 scrap")
    got, msg = pay(result("edge/4", { bonus = 0, cap = 30, item = item("x4") }), 6005)
    assert(got and got.credits == 560 and got.scrap == 73 and got.weekly == 4, "win 4 không cộng lại mốc 3")
    assert(#got.items == 4)
    local before = stable(got)
    local dup, why = pay(result("edge/2", { bonus = 0, cap = 0, item = item("different") }), 6006)
    assert(dup and why == "Đã xử lý" and same(stable(dup), before), "receipt trùng phải chặn trước payload khác")
    local loss, lossMsg = pay(result("edge/5", { win = false, bonus = 9, cap = 30, week = 11 }), 6007)
    assert(loss and lossMsg == "+20 CR", "msg=" .. tostring(lossMsg))
    assert(loss.credits == 580 and loss.scrap == 76 and loss.wins == 4 and loss.weekly == 0 and loss.week == 11)
    assert(#loss.items == 4, "thua không thêm item")
end)

print(string.format("RESULT reward_once %d PASS / %d FAIL", pass, fail))
if fail > 0 then
    error(string.format("reward_once failed: %d", fail))
end
