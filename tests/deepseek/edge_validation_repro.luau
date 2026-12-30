-- D1 regression suite for atomic reward validation.
-- Run from repo root: luau tests/deepseek/edge_validation_repro.luau
-- Each case states the safety contract wanted for malformed Result payloads. It passes only when
-- I.apply(p, event) refuses/returns without throwing and leaves p unchanged. Current defects are R1.
local I = require("../../src/server/Inventory")

local function item()
    return { uid = "item", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 }
end
local function event(patch, omit)
    local e = {
        id = "repro/1",
        kind = "Result",
        win = true,
        week = 1,
        frame = 1,
        bonus = 0,
        cap = 30,
        foe = 1,
        route = "Pump",
        wave = 5,
        item = item(),
        at = 100,
    }
    for k, v in patch or {} do
        e[k] = v
    end
    for _, k in omit or {} do
        e[k] = nil
    end
    return e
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
local function describe(p)
    return string.format("credits=%s scrap=%s wins=%s weekly=%s items=%d receipts=%d",
        tostring(p.credits), tostring(p.scrap), tostring(p.wins), tostring(p.weekly), #p.items, (function()
            local n = 0
            for _ in p.receipts do
                n += 1
            end
            return n
        end)())
end

local passed, bugs = 0, 0
local function expectRejected(name, patch, omit)
    local p = I.new()
    -- Deep snapshot of the fields I.apply may touch.
    local snap = { credits = p.credits, scrap = p.scrap, wins = p.wins, weekly = p.weekly, week = p.week, solo = p.solo, floor = p.floor }
    local function snapshotTable(t)
        local out = {}
        for k, v in t do
            out[k] = if type(v) == "table" then snapshotTable(v) else v
        end
        return out
    end
    snap.items, snap.receipts, snap.mastery, snap.codex, snap.legacy = snapshotTable(p.items), snapshotTable(p.receipts), snapshotTable(p.mastery), snapshotTable(p.codex), snapshotTable(p.legacy)
    local ok, result = pcall(I.apply, p, event(patch, omit))
    local unchanged = same(p.credits, snap.credits)
        and same(p.scrap, snap.scrap)
        and same(p.wins, snap.wins)
        and same(p.weekly, snap.weekly)
        and same(p.week, snap.week)
        and same(p.solo, snap.solo)
        and same(p.floor, snap.floor)
        and same(p.items, snap.items)
        and same(p.receipts, snap.receipts)
        and same(p.mastery, snap.mastery)
        and same(p.codex, snap.codex)
        and same(p.legacy, snap.legacy)
    if ok and unchanged then
        passed += 1
        print("SAFE " .. name .. " (refused or no-op)")
    else
        bugs += 1
        local why = if not ok then "THREW: " .. tostring(result) else "ACCEPTED with " .. tostring(result) .. " and CHANGED state"
        print("BUG-REPRO " .. name .. " => " .. why .. " [" .. describe(p) .. "]")
    end
end

-- Control: a valid Result must still pay once, so the harness is actually executing I.apply.
do
    local p = I.new()
    local msg = I.apply(p, event(nil, nil))
    if p.credits == 120 and p.scrap == 12 and p.wins == 1 and #p.items == 1 and msg == "+120 CR  /  Common  C" then
        passed += 1
        print("SAFE control valid Result pays 120 CR once")
    else
        bugs += 1
        print("BUG-REPRO control valid Result changed unexpectedly: " .. describe(p) .. " msg=" .. tostring(msg))
    end
end

-- Non-negative, finite, bounded integers from the server contract (Host.settle / Result event).
expectRejected("bonus = -100", { bonus = -100 })
expectRejected("cap = -100 with bonus = 100", { cap = -100, bonus = 100 })
expectRejected("bonus = NaN", { bonus = 0 / 0 })
expectRejected("cap = NaN", { cap = 0 / 0 })
expectRejected("bonus = +inf", { bonus = math.huge })
expectRejected("cap = +inf and bonus = +inf", { cap = math.huge, bonus = math.huge })
expectRejected("at = NaN", { at = 0 / 0 })
expectRejected("at = +inf", { at = math.huge })
expectRejected("week = NaN", { week = 0 / 0 })
expectRejected("week is string", { week = "week" })
expectRejected("frame = NaN", { frame = 0 / 0 })
expectRejected("frame = 0", { frame = 0 })
expectRejected("foe = +inf", { foe = math.huge })
expectRejected("foe = -1", { foe = -1 })
expectRejected("win is string", { win = "yes" })
expectRejected("missing id", {}, { "id" })
expectRejected("empty id", { id = "" })
expectRejected("missing item on win", {}, { "item" })
expectRejected("malformed item uid", { item = { uid = "", tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 } })

expectRejected("frame outside roster", {frame=7})
expectRejected("non-integer bonus", {bonus=0.5})
expectRejected("invalid partner", {partner={}})
expectRejected("invalid route", {route=false})
expectRejected("missing wave", {}, {"wave"})
local bad = item()
bad.grade = 0
expectRejected("invalid item grade", {item=bad})

print(string.format("RESULT edge_validation_repro: %d SAFE / %d BUG-REPRO", passed, bugs))
if bugs > 0 then
    error(string.format("known defects reproduced: %d case(s); see reports/deepseek/D1_REWARD_TESTS.md", bugs))
end
