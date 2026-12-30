-- D1: exercise the real Profiles adapter under Lune with fake Roblox services and a shared in-memory DB.
-- Run from repo root: lune run tests/economy/profiles_retry.luau
-- This is a simulation of the engine boundary, not a Studio/DataStore test.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local C = require("../../src/shared/Config")
local I = require("../../src/server/Inventory")
local RecFactory = require("../../src/server/Record")
local Rec = RecFactory(C, I)

local clock = { now = 1000 }
local guids = { n = 0 }
local services = {
    DataStoreService = {},
    ReplicatedStorage = { Titan = { Config = C } },
    HttpService = {
        GenerateGUID = function()
            guids.n += 1
            return "guid-" .. guids.n
        end,
    },
}
local game = {
    GameId = 0,
    GetService = function(_, name)
        return services[name]
    end,
}
local function loadProfiles()
    local env = {
        game = game,
        script = { Parent = { Inventory = I, Record = RecFactory } },
        task = {
            wait = function()
                error("memory-mode Profiles must not yield")
            end,
        },
        os = {
            time = function()
                return clock.now
            end,
        },
        require = function(item)
            return item
        end,
    }
    return luau.load(fs.readFile("src/server/Profiles.luau"), {
        debugName = "Profiles",
        environment = env,
        injectGlobals = true,
    })()
end

local shared = Rec.memory()
local function attach(P)
    -- Profiles keeps its local db upvalue; replacing methods on P.db reaches the same table.
    P.db.read = function(k)
        return shared.read(k)
    end
    P.db.update = function(k, fn)
        return shared.update(k, fn)
    end
    assert(P.persist == false, "Profiles must remain memory-only")
    return P
end
local P1, P2 = attach(loadProfiles()), attach(loadProfiles())

local pass, fail = 0, 0
local owner = { id = 42 }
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
local function item(uid)
    return { uid = uid, tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 }
end
local function event(id, patch)
    local e = {
        kind = "Result",
        id = id,
        win = true,
        week = 40,
        frame = 2,
        bonus = 2,
        cap = 30,
        foe = 2,
        route = "Rail",
        wave = 5,
        item = item("drop:" .. id),
    }
    for k, v in patch or {} do
        e[k] = v
    end
    return e
end
local function count(t)
    local n = 0
    for _ in t do
        n += 1
    end
    return n
end

check("Profiles thật: ghi mất phản hồi, retry trong cùng lời gọi, không trả hai lần", function()
    clock.now = 1000
    local u = owner
    P1.open(u)
    assert(u.loaded and not u.readonly and u.p and u.p.credits == 0, tostring(u.readonly))
    local real = shared.update
    local lose = true
    shared.update = function(k, fn)
        local v = real(k, fn)
        if lose and k == "pilot:42" then
            lose = false
            error("injected lost response after commit")
        end
        return v
    end
    clock.now = 1004
    local why = P1.write(u, event("profile-match/42"))
    assert(why == "Đã xử lý", "retry phải thấy receipt, nhận: " .. tostring(why))
    assert(not u.readonly, "retry thành công không được chuyển readonly")
    assert(u.p.credits == 140 and u.p.scrap == 12 and u.p.wins == 1 and #u.p.items == 1)
    assert(shared.mem["pilot:42"].credits == 140 and count(shared.mem["pilot:42"].receipts) == 1)
    -- Gửi lại cùng event từ phía client/người gọi: không trả thêm.
    local why2 = P1.write(u, event("profile-match/42"))
    assert(why2 == "Đã xử lý" and shared.mem["pilot:42"].credits == 140 and count(shared.mem["pilot:42"].receipts) == 1)
    -- Reconnect: đóng lease rồi mở lại trên cùng server, token mới, gửi lại vẫn no-op.
    P1.close(u)
    assert(shared.mem["pilot:42"].session == nil)
    clock.now = 1010
    local oldToken = u.token
    P1.open(u)
    assert(u.loaded and not u.readonly and u.token ~= oldToken and u.p.credits == 140)
    local why3 = P1.write(u, event("profile-match/42"))
    assert(why3 == "Đã xử lý" and shared.mem["pilot:42"].credits == 140 and #shared.mem["pilot:42"].items == 1)
end)

check("Profiles thật: server khác đang giữ lease không thể mở hay ghi", function()
    clock.now = 1100
    local thief = { id = 42 }
    P2.open(thief)
    assert(thief.loaded and thief.readonly == "Hồ sơ đang mở ở máy chủ khác" and thief.p == nil, tostring(thief.readonly))
    local before = Rec.deep(shared.mem["pilot:42"])
    local why = P2.write(thief, event("thief/42"))
    assert(why == "Chế độ tập", "phiên chưa có lease phải bị chặn: " .. tostring(why))
    assert(shared.mem["pilot:42"].credits == 140 and shared.mem["pilot:42"].wins == 1)
    assert(#shared.mem["pilot:42"].items == 1 and count(shared.mem["pilot:42"].receipts) == 1)
    -- Cùng lúc chủ sở hữu P1 vẫn ghi được một kết quả mới.
    local ownMsg = P1.write(owner, event("owner/42", { bonus = 0, cap = 30 }))
    assert(ownMsg == "+120 CR  /  Common  C", "nhận: " .. tostring(ownMsg))
    assert(shared.mem["pilot:42"].credits == 260 and shared.mem["pilot:42"].wins == 2)
    assert(#shared.mem["pilot:42"].items == 2 and count(shared.mem["pilot:42"].receipts) == 2)
    assert(shared.mem["pilot:42"].session.token == owner.token)
    assert(before.credits == 140)
end)

check("hai phiên thật tranh lease: hết hạn thì phiên mới tiếp quản, phiên cũ bị khóa", function()
    clock.now = 2000
    local first = { id = 77 }
    P1.open(first)
    assert(first.loaded and not first.readonly and shared.mem["pilot:77"].session.token == first.token)
    clock.now = 2050
    local second = { id = 77 }
    P2.open(second)
    assert(second.readonly == "Hồ sơ đang mở ở máy chủ khác" and second.p == nil)
    -- Gửi một kết quả từ phiên đầu tiên: được nhận và gia hạn lease tới 2200.
    local e1 = event("session/77-1", { bonus = 0, cap = 30 })
    assert(P1.write(first, e1) == "+120 CR  /  Common  C")
    assert(shared.mem["pilot:77"].credits == 120 and shared.mem["pilot:77"].session.untilAt == 2200)
    -- Lease còn hạn: S2 vẫn bị từ chối.
    clock.now = 2199
    local denied = { id = 77 }
    P2.open(denied)
    assert(denied.readonly == "Hồ sơ đang mở ở máy chủ khác")
    -- Quá 150 s kể từ lần ghi cuối: S2 tiếp quản.
    clock.now = 2201
    P2.open(second)
    assert(second.loaded and not second.readonly and second.p and second.p.credits == 120, tostring(second.readonly))
    local snapshot = Rec.deep(shared.mem["pilot:77"])
    local e2 = event("session/77-2", { bonus = 1, cap = 30 })
    -- S1 tỉnh dậy với token cũ và cố ghi: bị từ chối, DB không đổi.
    local blocked = P1.write(first, e2)
    assert(blocked == "Mất quyền ghi hồ sơ", "nhận: " .. tostring(blocked))
    assert(first.readonly == "Mất quyền ghi hồ sơ")
    assert(shared.mem["pilot:77"].credits == 120 and #shared.mem["pilot:77"].items == 1)
    assert(shared.mem["pilot:77"].session.token == snapshot.session.token)
    -- Lời gọi thứ hai của S1 bị chặn ở cổng readonly, không chạm DB.
    assert(P1.write(first, event("session/77-late")) == "Chế độ tập")
    -- S2 ghi đúng một lần rồi gửi lại vô hại.
    assert(P2.write(second, e2) == "+130 CR  /  Common  C")
    local stable = Rec.deep(shared.mem["pilot:77"])
    assert(stable.credits == 250 and stable.wins == 2 and #stable.items == 2 and count(stable.receipts) == 2)
    assert(P2.write(second, e2) == "Đã xử lý" and shared.mem["pilot:77"].credits == 250)
    assert(#shared.mem["pilot:77"].items == 2 and count(shared.mem["pilot:77"].receipts) == 2)
    -- Reconnect của S2: close phát lease, mở lại không nhận thêm.
    P2.close(second)
    clock.now = 2210
    P2.open(second)
    assert(second.loaded and not second.readonly and second.p.credits == 250)
    assert(P2.write(second, e2) == "Đã xử lý" and shared.mem["pilot:77"].credits == 250)
end)

check("Profiles thật với hồ sơ schema 1: backup, migrate, receipt cũ, trả mới đúng một lần", function()
    clock.now = 3000
    shared.mem["pilot:99"] = {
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
        receipts = { oldWin = true },
        legacy = { { win = true, route = "Pump", wave = 5 } },
        items = {
            { uid = "a", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 },
            { uid = "b", tier = 3, grade = 5, trait = true, origin = "Bound", rerolls = 2, version = 4, equipped = true },
            { uid = "a", tier = 6, grade = 5, trait = true, origin = "Earned", rerolls = 0, version = 1 },
        },
        tint = 3,
    }
    local original = Rec.deep(shared.mem["pilot:99"])
    local u = { id = 99 }
    P1.open(u)
    assert(u.loaded and not u.readonly and u.p and u.p.schemaVersion == I.schema, tostring(u.readonly))
    assert(shared.mem["pilot:99"].schemaVersion == 2)
    assert(shared.mem["backup:1:99"].credits == original.credits and #shared.mem["backup:1:99"].items == 3)
    assert(u.p.credits == 640 and #u.p.items == 2 and #u.p.aside == 1)
    -- Receipt trước migrate (at=0): gửi lại event cũ phải no-op.
    local oldMsg = P1.write(u, event("oldWin", { at = 2999 }))
    assert(oldMsg == "Đã xử lý" and shared.mem["pilot:99"].credits == 640)
    local msg = P1.write(u, event("new/99", { bonus = 2, cap = 30 }))
    assert(msg == "+140 CR  /  Common  C", "nhận: " .. tostring(msg))
    assert(shared.mem["pilot:99"].credits == 780 and shared.mem["pilot:99"].wins == 5)
    assert(shared.mem["pilot:99"].week == 2900 and shared.mem["pilot:99"].weekly == 3)
    -- Backup phải còn nguyên bản cũ sau khi ghi.
    local backup = shared.mem["backup:1:99"]
    assert(backup.credits == original.credits and backup.schemaVersion == 1 and #backup.items == 3)
    assert(P1.write(u, event("new/99", { bonus = 2, cap = 30 })) == "Đã xử lý")
    assert(shared.mem["pilot:99"].credits == 780 and #shared.mem["pilot:99"].items == 3)
end)

check("Kho lưu im lặng quá số lần thử: thưởng được nhớ và trả đúng một lần khi mở lại hoặc khi rời đi", function()
    for _, leaving in { false, true } do
        for _, landed in { false, true } do
            clock.now += 1000
            local u = { id = if leaving then (if landed then 71 else 72) else (if landed then 73 else 74) }
            P1.open(u)
            local real, silent = shared.update, true
            shared.update = function(k, fn)
                if silent and not landed then error("silent") end
                local v = real(k, fn)
                if silent then error("silent after the write") end
                return v
            end
            P1.write(u, event("owed/a/" .. u.id))
            P1.write(u, event("owed/b/" .. u.id))
            assert(u.readonly == (if landed then nil else "Tạm dừng ghi") or landed, tostring(u.readonly))
            silent = false
            if leaving then P1.close(u) else P1.open(u) end
            local p = shared.mem["pilot:" .. u.id]
            assert(p.credits == 280 and p.wins == 2 and count(p.receipts) == 2, "CR " .. p.credits)
            assert(#(u.owed or {}) == 0, "còn nợ")
            if leaving then assert(p.session == nil, "lease chưa trả") end
            P1.open(u)
            assert(shared.mem["pilot:" .. u.id].credits == 280, "trả hai lần")
            shared.update = real
        end
    end
end)
print(string.format("RESULT profiles_retry %d PASS / %d FAIL", pass, fail))
if fail > 0 then
    error(string.format("profiles_retry failed: %d", fail))
end
