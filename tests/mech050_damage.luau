-- luau: which part takes which blow, what a match leaves behind, how long the bay needs. Run from the project folder.
local P = require("../src/shared/MechParts")
local D = require("../src/server/BattleDamage")(P)
local good, bad = 0, 0
local function check(ok, what)
    if ok then good += 1 else bad += 1 print("WRONG  " .. what) end
end
-- the text of a frame
local r = D.new(5)
check(#P.list == 24, "24 parts")
local s = D.pack(r)
local u = P.unpack(s)
check(#s < 40, "a frame carries under 40 letters per mech, has " .. #s)
for _, n in ipairs(P.list) do check(u.parts[n] == 100, "whole " .. n) end
for _, junk in ipairs({ "", 5, "x", string.rep("!", #s), string.sub(s, 2), {}, false }) do check(P.unpack(junk) == nil, "junk is refused") end
-- one blow at a time
local function blow(book, more)
    local h = { amount = 40, max = 520, group = "chest", attack = "Rush", x = 0, z = -20, mx = 0, mz = 0, yaw = 0 }
    for k, v in pairs(more or {}) do h[k] = v end
    return D.hit(book, h)
end
for i = 1, 200 do
    local b = D.new(i)
    local n = blow(b, { group = "arm", x = 20, z = 0 })
    check(string.find(n, "Right") ~= nil, "a blow from the right meets the right arm, got " .. n)
    n = blow(b, { group = "leg", x = -20, z = 0 })
    check(string.find(n, "Left") ~= nil or n == "Pelvis", "a blow from the left meets the left leg, got " .. n)
    n = blow(b, { x = 0, z = 20 })
    check(n == "Back" or n == "CoolingSystem", "a blow from behind meets the back, got " .. n)
    n = blow(b, { blocked = true })
    check(string.find(n, "Forearm") ~= nil, "a guarded blow meets the forearms, got " .. n)
end
local b = D.new(1)
blow(b, { amount = 60, attack = "Shock" })
local any = false
for _, p in pairs(b.parts) do any = any or p.ElectricalDamage > 0 end
check(any, "a shock leaves electrical damage")
for _, wrong in ipairs({ 0 / 0, 0, -5 }) do check(blow(D.new(1), { amount = wrong }) == "", "no damage from " .. tostring(wrong)) end
-- a whole fight: losing 100 %, 60 % and 15 % of the hull
local function fight(share, seed)
    local book, left, i = D.new(seed), share * 520, 0
    while left > 0 do
        i += 1
        local n = math.min(left, 24 + (i * seed) % 17)
        left -= n
        local a = (i * 2.1 + seed) % 6.28
        blow(book, { amount = n, group = ({ "arm", "leg", "chest" })[i % 3 + 1], attack = ({ "Rush", "Slam", "Shock", "Acid", "Crush" })[(i + seed) % 5 + 1], x = math.sin(a) * 9, z = -math.abs(math.cos(a)) * 20 - 4, blocked = i % 4 == 0, last = left <= 0 and share >= 1 })
    end
    return book
end
local function kinds(book)
    local c = { 0, 0, 0, 0, 0, 0 }
    for _, p in pairs(book.parts) do c[P.level(p.Integrity)] += 1 end
    return c
end
local meta = { MatchId = "m1", MechId = 1, PilotIds = { 11 }, MissionId = 1, MapId = "Shanghai", MatchResult = "Win" }
local differ = {}
local sum = { 0, 0, 0 }
for seed = 1, 60 do
    for k, share in ipairs({ 0.15, 0.6, 1 }) do
        local book = fight(share, seed)
        local snap = D.snapshot(book, meta)
        local c = kinds(book)
        sum[k] += snap.RepairRequirements.Seconds
        if k == 1 then check(c[5] + c[6] == 0, "a light fight leaves nothing critical, seed " .. seed) end
        if k == 3 then
            check(c[4] + c[5] + c[6] >= 1, "a lost fight leaves a heavy wound, seed " .. seed .. " " .. table.concat(c, " ") .. " " .. (function() local l = {} for n, p in pairs(book.parts) do if p.Integrity < 70 then table.insert(l, n .. math.floor(p.Integrity)) end end return table.concat(l, " ") end)())
            check(c[1] + c[2] >= 5, "it is still the same machine, seed " .. seed .. " " .. table.concat(c, " "))
            local which = ""
            for i = 1, 3 do which ..= snap.RepairRequirements.Jobs[i].Part end
            differ[which] = true
        end
        local jobs, long, shown = snap.RepairRequirements.Jobs, snap.RepairRequirements.Seconds, 0
        check(long <= 45, "never over 45 s")
        local at = 0
        for _, j in ipairs(jobs) do
            check(snap.PartDamage[j.Part] ~= nil, "work only on a damaged part: " .. j.Part)
            if not j.Aside then
                shown += 1
                check(math.abs(j.Start - at) < 0.3, "one after the other")
                at = j.Start + j.Seconds
            end
        end
        check(shown <= 5 and math.abs(at - long) < 0.6, "shown work fills the time")
        for n, p in pairs(snap.PartDamage) do
            check(p.Integrity >= 0 and p.Integrity <= 100 and p.ArmorIntegrity >= 0, "numbers in range")
            local live = P.unpack(snap.Packed).parts[n]
            check(math.abs(live - p.Integrity) < 1.7, "the frame's text says the same as the snapshot: " .. n .. " " .. live .. " " .. p.Integrity)
        end
    end
end
local n = 0
for _ in pairs(differ) do n += 1 end
check(n >= 20, "60 lost fights need different work, kinds: " .. n)
print(string.format("seconds in the bay: 15%% lost %.0f, 60%% lost %.0f, all lost %.0f; %d different orders of work in 60", sum[1] / 60, sum[2] / 60, sum[3] / 60, n))
-- nothing but plain values, a limited size, a copy
local function plain(x, depth)
    if type(x) == "table" then
        for k, v in pairs(x) do if not plain(k, depth + 1) or not plain(v, depth + 1) then return false end end
        return depth < 6
    end
    return type(x) == "number" and x == x or type(x) == "string" or type(x) == "boolean"
end
local function size(x)
    if type(x) ~= "table" then return #tostring(x) + 3 end
    local c = 2
    for k, v in pairs(x) do c += size(k) + size(v) end
    return c
end
local worst = 0
for seed = 1, 60 do worst = math.max(worst, size(D.snapshot(fight(1, seed), meta))) end
check(worst < 9000, "a snapshot stays small: " .. worst)
print("largest snapshot about " .. worst .. " letters")
local book = fight(1, 3)
local snap = D.snapshot(book, meta)
check(plain(snap, 0), "plain values only")
local was = snap.PartDamage[snap.RepairRequirements.Jobs[1].Part].Integrity
for _ = 1, 20 do blow(book) end
check(snap.PartDamage[snap.RepairRequirements.Jobs[1].Part].Integrity == was, "a snapshot does not change afterwards")
local whole = D.snapshot(D.new(9), meta)
check(whole.Overall == 100 and #whole.RepairRequirements.Jobs == 0 and whole.RepairRequirements.Seconds == 0, "nothing to do for a whole machine")
-- field repair, heat, dirt
book = fight(0.8, 4)
local m = { arm = 40, leg = 60, chest = 100, mode = "Normal", heat = 20, walk = 10 }
D.tick(book, m, 1 / 30, { wet = 0, city = true })
local before = D.snapshot(book, meta)
m.arm, m.leg = 100, 100
D.tick(book, m, 1 / 30, { wet = 0, city = true })
local after = D.snapshot(book, meta)
check(after.Overall > before.Overall and #after.MissingParts == #before.MissingParts, "a field repair closes wounds and brings no plate back")
m.mode = "Lock"
D.tick(book, m, 1 / 30, { wet = 0, city = true })
check(book.parts.CoolingSystem.HeatDamage > 0, "overheating hurts the cooling")
for _ = 1, 30 * 60 do D.tick(book, m, 1 / 30, { wet = 1, city = false }) end
check(book.dirt.Water > 0.9 and book.dirt.Dust < 0.1, "a minute in the bay of Ha Long: wet, not dusty")
print(string.format("mech050 damage: %d of %d right", good, good + bad))
if bad > 0 then error("damage books are wrong") end
